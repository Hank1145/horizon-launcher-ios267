import SwiftUI

struct ContentView: View {
    @Environment(LauncherStore.self) private var store
    @State private var tab = 0
    @State private var showOnboarding = false
    var body: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab).tabItem { Label("Play", systemImage: "play.circle.fill") }.tag(0)
            AccountsView().tabItem { Label("Accounts", systemImage: "person.crop.circle") }.tag(1)
            VersionsView().tabItem { Label("Versions", systemImage: "arrow.down.circle") }.tag(2)
            ModsView().tabItem { Label("Mods", systemImage: "puzzlepiece.extension") }.tag(3)
            ServersView().tabItem { Label("Servers", systemImage: "globe") }.tag(4)
            SkinsView().tabItem { Label("Skins", systemImage: "paintpalette") }.tag(5)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(6)
            LogsView().tabItem { Label("Logs", systemImage: "terminal") }.tag(7)
            AboutView(showOnboarding: $showOnboarding)
                .tabItem { Label("About", systemImage: "info.circle") }.tag(8)
        }
        .background(AnimatedBackground(style: store.settings.background,
                                       accent: Color(hex: store.settings.accentHex)))
        .preferredColorScheme(store.settings.theme == .system ? nil
                              : store.settings.theme == .dark ? .dark : .light)
        .tint(Color(hex: store.settings.accentHex))
        .sheet(isPresented: $showOnboarding) { OnboardingView() }
        .onAppear { if !store.settings.onboarded { showOnboarding = true } }
    }
}

struct GlassCard<Content: View>: View {
    @Environment(LauncherStore.self) private var store
    @ViewBuilder var content: Content
    @State private var appeared = false
    var body: some View {
        content.padding(18)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.14)))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .scaleEffect(appeared ? 1 : 0.94).opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 14)
            .onAppear {
                if store.settings.animationsEnabled {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { appeared = true }
                } else { appeared = true }
            }
    }
}

struct AnimatedBackground: View {
    var style: BackgroundStyle
    var accent: Color
    @State private var phase = false
    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.07).ignoresSafeArea()
            if style == .aurora || style == .waves {
                Circle().fill(accent.opacity(0.28)).frame(width: 420).blur(radius: 90)
                    .offset(x: phase ? 90 : -90, y: -260)
                Circle().fill(.purple.opacity(0.22)).frame(width: 380).blur(radius: 100)
                    .offset(x: phase ? -110 : 110, y: 300)
            } else if style == .stars {
                ForEach(0..<70, id: \.self) { i in
                    Circle().fill(.white.opacity(0.5)).frame(width: 2)
                        .position(x: CGFloat((i * 53) % 400), y: CGFloat((i * 97) % 800))
                        .opacity(phase ? 0.25 : 0.8)
                }
            } else if style == .grid {
                GridPattern().stroke(.white.opacity(0.06), lineWidth: 1).ignoresSafeArea()
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { phase = true } }
    }
}

struct GridPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(); let step: CGFloat = 36
        stride(from: rect.minX, through: rect.maxX, by: step).forEach {
            p.move(to: CGPoint(x: $0, y: rect.minY)); p.addLine(to: CGPoint(x: $0, y: rect.maxY))
        }
        stride(from: rect.minY, through: rect.maxY, by: step).forEach {
            p.move(to: CGPoint(x: rect.minX, y: $0)); p.addLine(to: CGPoint(x: rect.maxX, y: $0))
        }
        return p
    }
}

struct OnboardingView: View {
    @Environment(LauncherStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    private let pages: [(String, String, String)] = [
        ("Welcome to Horizon", "Minecraft rewritten in Rust, with a launcher that feels like your NAS homepage: liquid glass, springs, aurora.", "sparkles"),
        ("Guest account", "Create a temporary offline guest in Accounts. No Microsoft login, expires when you say.", "person.crop.circle.badge.clock"),
        ("Downloads, mods, servers", "Pull real Horizon releases with progress, toggle mods, save servers, paint a skin.", "arrow.down.circle"),
        ("Playing on iOS", "The game itself runs via the Ferrite community port — link in About. This launcher is your control panel.", "gamecontroller"),
    ]
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: pages[page].2).font(.system(size: 64))
                .foregroundStyle(Color(hex: store.settings.accentHex))
                .symbolEffect(.bounce, value: page)
            Text(pages[page].0).font(.title.bold()).multilineTextAlignment(.center)
            Text(pages[page].1).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .padding(.horizontal)
            HStack(spacing: 6) {
                ForEach(pages.indices, id: \.self) { i in
                    Capsule().fill(i == page ? Color(hex: store.settings.accentHex) : .gray.opacity(0.4))
                        .frame(width: i == page ? 24 : 8, height: 8)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                }
            }
            Spacer()
            HStack {
                Button("Skip") { finish() }.buttonStyle(.bordered)
                Button(page == pages.count - 1 ? "Start" : "Next") {
                    if page == pages.count - 1 { finish() }
                    else { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { page += 1 } }
                }.buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
            }
        }.padding(24).interactiveDismissDisabled()
    }
    private func finish() {
        store.settings.onboarded = true; store.saveSettings(); dismiss()
    }
}

extension Color {
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 255) / 255,
                  green: Double((v >> 8) & 255) / 255,
                  blue: Double(v & 255) / 255)
    }
    var hexString: String {
        let c = UIColor(self).cgColor.components ?? [0, 0, 0]
        return String(format: "#%02x%02x%02x",
                      Int((c.first ?? 0) * 255), Int((c.dropFirst().first ?? 0) * 255),
                      Int((c.dropFirst(2).first ?? 0) * 255))
    }
}
