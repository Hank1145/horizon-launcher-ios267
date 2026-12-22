import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @Environment(LauncherStore.self) private var store
    @Binding var tab: Int
    @State private var playPressed = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("HORIZON").font(.system(size: 40, weight: .heavy, design: .rounded))
                            Text("Minecraft, rewritten in Rust.").foregroundStyle(.secondary)
                            HStack {
                                if let a = store.activeAccount {
                                    Label(a.username, systemImage: "person.crop.circle.fill")
                                    Text("expires \(a.expiresAt.formatted(date: .abbreviated, time: .omitted))")
                                        .font(.caption).foregroundStyle(.secondary)
                                } else {
                                    Label("No account — create a guest", systemImage: "person.crop.circle.badge.plus")
                                }
                                Spacer()
                                Text(store.settings.minecraftVersion)
                                    .font(.caption.monospaced()).padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(.thinMaterial, in: Capsule())
                            }
                            Text(store.status).font(.footnote).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { playPressed.toggle() }
                        store.log(store.activeAccount == nil
                            ? "Play: create a guest in Accounts first"
                            : "Play: install Ferrite (About) to play on iOS, or grab a desktop build in Versions")
                    } label: {
                        Text("PLAY").font(.title2.bold()).frame(maxWidth: .infinity).padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .scaleEffect(playPressed ? 0.96 : 1)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Quick actions").font(.headline)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                quick("Downloads", "arrow.down.circle", 2)
                                quick("Servers", "globe", 4)
                                quick("Mods", "puzzlepiece.extension", 3)
                                quick("Skins", "paintpalette", 5)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("Honest note: Horizon has no official iOS/iPadOS engine build yet, so this launcher manages accounts, downloads, mods, servers and settings — the game itself runs via the Ferrite community port (About).")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding()
            }.navigationTitle("Horizon Launcher")
        }
    }
    private func quick(_ title: String, _ icon: String, _ target: Int) -> some View {
        Button { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { tab = target } }
            label: { Label(title, systemImage: icon).frame(maxWidth: .infinity) }
            .buttonStyle(.bordered)
    }
}

struct AccountsView: View {
    @Environment(LauncherStore.self) private var store
    @State private var guestName = ""
    @State private var days = 7
    var body: some View {
        NavigationStack {
            List {
                Section("Accounts") {
                    if store.accounts.isEmpty { Text("No accounts yet.").foregroundStyle(.secondary) }
                    ForEach(store.accounts) { a in
                        HStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(hex: store.settings.accentHex)).frame(width: 44, height: 44)
                                Text(String(a.username.prefix(1)).uppercased()).bold()
                                    .foregroundStyle(.black.opacity(0.7))
                            }
                            VStack(alignment: .leading) {
                                HStack { Text(a.username).bold()
                                    if store.activeAccount?.id == a.id {
                                        Text("active").font(.caption2).padding(.horizontal, 6)
                                            .background(.thinMaterial, in: Capsule())
                                    } }
                                Text(a.offlineUUID).font(.caption2.monospaced()).foregroundStyle(.secondary)
                                Text("expires \(a.expiresAt.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Use") { store.setActive(a) }.buttonStyle(.bordered)
                        }
                        .swipeActions { Button("Delete", role: .destructive) { store.deleteAccount(a) } }
                    }
                }
                Section("Add guest") {
                    TextField("Guest name (optional)", text: $guestName)
                    Picker("Expires after", selection: $days) {
                        Text("1 day").tag(1); Text("7 days").tag(7); Text("30 days").tag(30)
                    }
                    Button("Create temporary guest") {
                        store.createGuest(username: guestName, days: days); guestName = ""
                    }.buttonStyle(.borderedProminent)
                    Text("Offline only. Deterministic offline UUID, no Microsoft login, nothing leaves this device. Guests can't join online-mode servers.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Microsoft account") {
                    Text("Horizon on iOS can't sign in to Microsoft yet (Ferrite handles that in-game). No password fields here, ever.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }.navigationTitle("Accounts")
        }
    }
}

struct VersionsView: View {
    @Environment(LauncherStore.self) private var store
    @State private var kind = "linux"
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Asset", selection: $kind) {
                        Text("Linux").tag("linux"); Text("Windows").tag("windows")
                        Text("macOS").tag("macos"); Text("All").tag("all")
                    }.pickerStyle(.segmented)
                    Button("Check releases") { Task { await store.fetchReleases() } }
                    if let p = store.downloadProgress {
                        VStack(alignment: .leading) {
                            ProgressView(value: p)
                            Text("\(store.downloadLabel) — \(Int(p * 100))%").font(.caption)
                        }
                    }
                }
                if store.releases.isEmpty { Text("No releases loaded. Pull to refresh.") }
                ForEach(store.releases) { r in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack { Text(r.name).font(.headline)
                            if r.isPrerelease { Text("prerelease").font(.caption2)
                                .padding(.horizontal, 6).background(.thinMaterial, in: Capsule()) } }
                        Text("\(r.tag) · \(String(r.publishedAt.prefix(10)))")
                            .font(.caption.monospaced()).foregroundStyle(.secondary)
                        ForEach(r.assets(matching: kind)) { a in
                            Button("⬇ \(a.name) (\(a.size / 1_000_000) MB)") {
                                Task { await store.download(a) }
                            }.font(.callout)
                        }
                        if r.assets(matching: kind).isEmpty {
                            Text("no \(kind) asset").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if !store.downloads.isEmpty {
                    Section("Downloaded") {
                        ForEach(store.downloads) { d in
                            VStack(alignment: .leading) {
                                Text(d.fileName).font(.caption)
                                Text("\(d.finishedAt.formatted()) · \(d.bytes / 1_000_000) MB")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        Button("Clear history", role: .destructive) { store.clearDownloads() }
                    }
                }
            }
            .navigationTitle("Versions")
            .refreshable { await store.fetchReleases() }
            .task { if store.releases.isEmpty { await store.fetchReleases() } }
        }
    }
}

struct ModsView: View {
    @Environment(LauncherStore.self) private var store
    @State private var name = ""
    @State private var detail = ""
    var body: some View {
        @Bindable var store = store
        NavigationStack {
            List {
                Section {
                    Text("Horizon mods are Rust→WebAssembly. Toggle here; entries export with your profile.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach($store.mods) { $mod in
                        Toggle(isOn: $mod.enabled) {
                            VStack(alignment: .leading) {
                                Text(mod.name).bold()
                                if !mod.detail.isEmpty {
                                    Text(mod.detail).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onChange(of: mod.enabled) { store.save(); store.log("Mod \(mod.name) \(mod.enabled ? "on" : "off")") }
                    }
                    .onDelete { store.mods.remove(atOffsets: $0); store.save() }
                }
                Section("Add mod") {
                    TextField("Mod name", text: $name)
                    TextField("What it does", text: $detail)
                    Button("Add mod") {
                        guard !name.isEmpty else { return }
                        store.addMod(name: name, detail: detail); name = ""; detail = ""
                    }.buttonStyle(.borderedProminent)
                }
            }.navigationTitle("Mods")
        }
    }
}

struct ServersView: View {
    @Environment(LauncherStore.self) private var store
    @State private var name = ""
    @State private var address = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Servers") {
                    ForEach(store.servers) { s in
                        HStack {
                            Circle().fill(s.reachable == true ? .green : .gray)
                                .frame(width: 10, height: 10)
                                .shadow(color: s.reachable == true ? .green : .clear, radius: 5)
                            VStack(alignment: .leading) {
                                Text(s.name).bold()
                                Text(s.address).font(.caption.monospaced()).foregroundStyle(.secondary)
                                if let ms = s.pingMS {
                                    Text("\(ms) ms").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button("Ping") { Task { await store.ping(s) } }.buttonStyle(.bordered)
                            Button("Join") {
                                store.log("Join \(s.name): open Ferrite/Horizon and add \(s.address)")
                            }.buttonStyle(.borderedProminent)
                        }
                    }
                    .onDelete { store.servers.remove(atOffsets: $0); store.save() }
                    Text("Ping is an HTTPS reachability check — grey can just mean no web server on that host.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Add server") {
                    TextField("Name", text: $name)
                    TextField("play.example.com:25565", text: $address)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Add server") {
                        guard !name.isEmpty, !address.isEmpty else { return }
                        store.addServer(name: name, address: address); name = ""; address = ""
                    }.buttonStyle(.borderedProminent)
                }
            }.navigationTitle("Servers")
        }
    }
}

struct SkinsView: View {
    @Environment(LauncherStore.self) private var store
    @State private var paint = Color(hex: "#22d3ee")
    @State private var exported: URL?
    private let presets: [(String, String)] = [("Steve-ish", "#c68642"), ("Creeper", "#4ade80"),
        ("Ender", "#7c3aed"), ("Gold", "#fbbf24"), ("Ice", "#a5f3fc")]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Skin studio").font(.headline)
                            HStack {
                                ForEach(presets, id: \.0) { preset in
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(LinearGradient(colors: [Color(hex: preset.1), .black],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 52, height: 52)
                                        .onTapGesture { applyPreset(preset.1) }
                                }
                            }
                            HStack {
                                ColorPicker("Paint", selection: $paint).labelsHidden()
                                Button("Clear") {
                                    store.skinPixels = Array(repeating: nil, count: 256); store.save()
                                }.buttonStyle(.bordered)
                                Button("Randomize") { randomize() }.buttonStyle(.bordered)
                                Button("Export PNG") { exportPNG() }.buttonStyle(.borderedProminent)
                            }
                            skinGrid
                            Text("16×16 face painter. Export saves a PNG to Files.")
                                .font(.caption).foregroundStyle(.secondary)
                            if let exported {
                                ShareLink(item: exported) { Label("Share skin PNG", systemImage: "square.and.arrow.up") }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }.padding()
            }.navigationTitle("Skins")
        }
    }
    private var skinGrid: some View {
        GeometryReader { geo in
            let cell = geo.size.width / 16
            Canvas { ctx, _ in
                for i in 0..<256 {
                    let rect = CGRect(x: CGFloat(i % 16) * cell, y: CGFloat(i / 16) * cell,
                                      width: cell, height: cell)
                    if let hex = store.skinPixels[i] { ctx.fill(Path(rect), with: .color(Color(hex: hex))) }
                    ctx.stroke(Path(rect), with: .color(.gray.opacity(0.25)), lineWidth: 0.5)
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                let x = Int(v.location.x / cell), y = Int(v.location.y / cell)
                guard (0..<16).contains(x), (0..<16).contains(y) else { return }
                store.skinPixels[y * 16 + x] = paint.hexString
            }.onEnded { _ in store.save() })
        }.aspectRatio(1, contentMode: .fit)
    }
    private func applyPreset(_ hex: String) {
        store.skinPixels = (0..<256).map { i in
            let x = i % 16, y = i / 16
            if y > 11 { return "#111827" }
            if (x == 3 || x == 4 || x == 11 || x == 12) && y == 6 { return "#ffffff" }
            if (6...9).contains(x) && y == 10 { return "#111827" }
            return hex
        }
        store.save(); store.log("Skin preset applied")
    }
    private func randomize() {
        let pal = ["#22d3ee", "#7c3aed", "#4ade80", "#f472b6", "#fbbf24", "#f5f5f7", "#111827"]
        store.skinPixels = (0..<256).map { _ in Bool.random() && Bool.random() ? pal.randomElement() : nil }
        store.save(); store.log("Random skin generated")
    }
    private func exportPNG() {
        let size = 256, cell = size / 16
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let img = renderer.image { c in
            for i in 0..<256 {
                guard let hex = store.skinPixels[i] else { continue }
                UIColor(Color(hex: hex)).setFill()
                c.fill(CGRect(x: (i % 16) * cell, y: (i / 16) * cell, width: cell, height: cell))
            }
        }
        guard let data = img.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("horizon-skin-face.png")
        try? data.write(to: url); exported = url; store.log("Skin PNG exported")
    }
}

struct SettingsView: View {
    @Environment(LauncherStore.self) private var store
    @State private var confirmReset = false
    @State private var exportURL: URL?
    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $store.settings.theme) {
                        ForEach(AppTheme.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    Picker("Background", selection: $store.settings.background) {
                        ForEach(BackgroundStyle.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    HStack { Text("Accent")
                        ForEach(["#22d3ee", "#a78bfa", "#4ade80", "#f472b6", "#fbbf24", "#fb923c", "#f87171", "#ffffff"], id: \.self) { hex in
                            Circle().fill(Color(hex: hex)).frame(width: 26)
                                .overlay(Circle().strokeBorder(.primary,
                                    lineWidth: store.settings.accentHex == hex ? 2 : 0))
                                .scaleEffect(store.settings.accentHex == hex ? 1.18 : 1)
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                                        store.settings.accentHex = hex; store.saveSettings()
                                    }
                                }
                        }
                    }
                    Toggle("Animations", isOn: $store.settings.animationsEnabled)
                    Toggle("Haptics", isOn: $store.settings.hapticsEnabled)
                }
                Section("Game") {
                    Picker("Channel", selection: $store.settings.channel) {
                        ForEach(Channel.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    TextField("Minecraft version (26.x / 27.x)", text: $store.settings.minecraftVersion)
                    Stepper("RAM \(store.settings.ramGB, specifier: "%.0f") GB",
                            value: $store.settings.ramGB, in: 1...16)
                    HStack { Text("Resolution")
                        TextField("W", value: $store.settings.resolutionWidth, format: .number)
                            .keyboardType(.numberPad)
                        Text("×")
                        TextField("H", value: $store.settings.resolutionHeight, format: .number)
                            .keyboardType(.numberPad)
                    }
                    TextField("Java path (desktop prepare)", text: $store.settings.javaPath)
                    TextField("Launch arguments", text: $store.settings.launchArguments)
                }
                Section("Profile") {
                    Button("Save settings") { store.saveSettings(); store.log("Settings saved") }
                    Button("Export profile JSON") {
                        if let data = store.exportProfile() {
                            let url = FileManager.default.temporaryDirectory
                                .appendingPathComponent("horizon-profile.json")
                            try? data.write(to: url); exportURL = url
                        }
                    }
                    if let exportURL {
                        ShareLink(item: exportURL) { Label("Share profile", systemImage: "square.and.arrow.up") }
                    }
                    Button("Reset everything", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Reset accounts, settings, mods, servers?",
                                isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset", role: .destructive) { store.resetEverything() }
            }
        }
    }
}

struct LogsView: View {
    @Environment(LauncherStore.self) private var store
    var body: some View {
        NavigationStack {
            List(store.logs.reversed(), id: \.self) { Text($0).font(.caption.monospaced()) }
                .navigationTitle("Logs")
                .toolbar {
                    Button("Copy") { UIPasteboard.general.string = store.logs.joined(separator: "\n") }
                    Button("Clear", role: .destructive) { store.logs = []; store.save() }
                }
        }
    }
}

struct AboutView: View {
    @Environment(LauncherStore.self) private var store
    @Binding var showOnboarding: Bool
    private let ferriteSource = "https://raw.githubusercontent.com/razlua/horizon-ios/ios-port/altstore-source.json"
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About").font(.headline)
                            Text("Horizon Launcher (rook build) for iOS / iPadOS 26 & 27. Horizon is Minecraft: Java Edition rewritten in Rust — unofficial, not affiliated with Mojang/Microsoft. You need your own copy of Minecraft.")
                                .font(.callout).foregroundStyle(.secondary)
                            HStack {
                                chip("Launcher 2.0"); chip("Guest offline"); chip("PWA + SwiftUI")
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Play Horizon on iPhone today").font(.headline)
                            Text("Ferrite (razlua/horizon-ios): native Rust engine, Metal, touch controls, iOS 16+. Install via AltStore/SideStore source:")
                                .font(.callout).foregroundStyle(.secondary)
                            Text(ferriteSource).font(.caption2.monospaced())
                            HStack {
                                Button("Copy source URL") { UIPasteboard.general.string = ferriteSource }
                                    .buttonStyle(.bordered)
                                Link("playhorizon.dev", destination: URL(string: "https://playhorizon.dev")!)
                                    .buttonStyle(.bordered)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Native app (.ipa)").font(.headline)
                            Text("The project zip ships this SwiftUI source plus a GitHub Actions workflow that builds a real unsigned IPA on a macOS runner. AltStore/SideStore/Sideloadly re-sign it with your Apple ID. See IPA.md in the zip.")
                                .font(.callout).foregroundStyle(.secondary)
                            Button("Replay onboarding") { showOnboarding = true }.buttonStyle(.bordered)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }.padding()
            }.navigationTitle("About")
        }
    }
    private func chip(_ s: String) -> some View {
        Text(s).font(.caption).padding(.horizontal, 8).padding(.vertical, 3)
            .background(.thinMaterial, in: Capsule())
    }
}
