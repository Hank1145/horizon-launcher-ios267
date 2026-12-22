import Foundation
import Observation

@Observable @MainActor
final class LauncherStore {
    var accounts: [GuestAccount] = []
    var activeAccountID: UUID?
    var settings = LauncherSettings()
    var releases: [HorizonRelease] = []
    var downloads: [DownloadRecord] = []
    var mods: [ModItem] = []
    var servers: [ServerEntry] = []
    var skinPixels: [String?] = Array(repeating: nil, count: 256)
    var downloadProgress: Double?
    var downloadLabel = ""
    var status = "Ready"
    var logs: [String] = []

    var activeAccount: GuestAccount? {
        accounts.first { $0.id == activeAccountID } ?? accounts.first
    }

    private let defaults = UserDefaults.standard
    init() { load() }

    func log(_ s: String) {
        logs.append("[\(Date().formatted(date: .omitted, time: .standard))] \(s)")
        logs = Array(logs.suffix(200)); status = s; save()
    }

    // MARK: Accounts (offline guests, temporary, no Microsoft login)
    func createGuest(username: String? = nil, days: Int = 7) {
        var g = GuestAccount()
        if let username, !username.isEmpty { g.username = username }
        g.expiresAt = Date().addingTimeInterval(Double(days) * 24 * 3600)
        guard !accounts.contains(where: { $0.username == g.username }) else {
            log("Name already exists"); return
        }
        accounts.append(g); activeAccountID = g.id; save()
        log("Guest created: \(g.username) (expires in \(days) days)")
    }
    func deleteAccount(_ account: GuestAccount) {
        accounts.removeAll { $0.id == account.id }
        if activeAccountID == account.id { activeAccountID = accounts.first?.id }
        save(); log("Deleted \(account.username)")
    }
    func setActive(_ account: GuestAccount) {
        activeAccountID = account.id; save(); log("Active account: \(account.username)")
    }

    // MARK: Releases + downloading with progress
    func fetchReleases() async {
        log("Checking Horizon releases…")
        let url = URL(string: "https://api.github.com/repos/horizon-rust/horizon/releases?per_page=20")!
        var req = URLRequest(url: url); req.setValue("HorizonLauncher-iOS", forHTTPHeaderField: "User-Agent")
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            struct GH: Decodable { let tag_name: String; let name: String?; let published_at: String
                let prerelease: Bool; let assets: [A]
                struct A: Decodable { let name: String; let size: Int64; let browser_download_url: URL } }
            let gh = try JSONDecoder().decode([GH].self, from: data)
            releases = gh.map { HorizonRelease(tag: $0.tag_name, name: $0.name ?? $0.tag_name,
                publishedAt: $0.published_at, isPrerelease: $0.prerelease,
                assets: $0.assets.map { .init(name: $0.name, size: $0.size, downloadURL: $0.browser_download_url) }) }
            log("Found \(releases.count) releases")
        } catch { log("Release check failed: \(error.localizedDescription)") }
    }

    func download(_ asset: HorizonRelease.Asset) async {
        log("Downloading \(asset.name)…"); downloadProgress = 0; downloadLabel = asset.name
        do {
            let (bytes, response) = try await URLSession.shared.bytes(from: asset.downloadURL)
            let total = response.expectedContentLength > 0 ? response.expectedContentLength : asset.size
            var data = Data(); data.reserveCapacity(Int(min(total, 512_000_000)))
            for try await byte in bytes {
                data.append(byte)
                if data.count % 262_144 == 0, total > 0 {
                    downloadProgress = Double(data.count) / Double(total)
                }
            }
            let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("HorizonDownloads", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(asset.name)
            try data.write(to: dest, options: .atomic)
            downloads.insert(DownloadRecord(fileName: asset.name, bytes: Int64(data.count),
                                            localPath: dest.path), at: 0)
            save(); log("Saved \(asset.name) to Files > HorizonDownloads")
        } catch { log("Download failed: \(error.localizedDescription)") }
        downloadProgress = nil; downloadLabel = ""
    }
    func clearDownloads() { downloads = []; save(); log("Download history cleared") }

    // MARK: Mods / servers / skin
    func addMod(name: String, detail: String) {
        mods.append(ModItem(name: name, detail: detail)); save(); log("Mod added: \(name)")
    }
    func addServer(name: String, address: String) {
        servers.append(ServerEntry(name: name, address: address)); save(); log("Server added: \(name)")
    }
    func ping(_ server: ServerEntry) async {
        guard let idx = servers.firstIndex(where: { $0.id == server.id }) else { return }
        let host = server.address.split(separator: ":").first.map(String.init) ?? server.address
        guard let url = URL(string: "https://\(host)") else { return }
        let start = Date(); log("Pinging \(host)…")
        var req = URLRequest(url: url); req.timeoutInterval = 4
        do {
            _ = try await URLSession.shared.data(for: req)
            servers[idx].reachable = true
            servers[idx].pingMS = Int(Date().timeIntervalSince(start) * 1000)
            log("\(server.name) reachable (\(servers[idx].pingMS ?? 0) ms)")
        } catch {
            servers[idx].reachable = false; servers[idx].pingMS = nil
            log("\(server.name): no HTTPS response (game port may still work)")
        }
        save()
    }

    // MARK: Profile export / reset
    func exportProfile() -> Data? {
        struct Profile: Codable { var settings: LauncherSettings; var accounts: [GuestAccount]
            var mods: [ModItem]; var servers: [ServerEntry]; var downloads: [DownloadRecord] }
        let p = Profile(settings: settings, accounts: accounts, mods: mods,
                        servers: servers, downloads: downloads)
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? enc.encode(p)
    }
    func resetEverything() {
        accounts = []; activeAccountID = nil; settings = LauncherSettings()
        downloads = []; mods = Self.defaultMods; servers = Self.defaultServers
        skinPixels = Array(repeating: nil, count: 256); logs = []
        save(); log("Reset everything")
    }

    static let defaultMods = [
        ModItem(name: "Sodium-style renderer tweaks", detail: "Performance profile for Horizon"),
        ModItem(name: "Minimap", detail: "Corner minimap with waypoints", enabled: false),
        ModItem(name: "Voice chat", detail: "Proximity voice (desktop)", enabled: false),
    ]
    static let defaultServers = [
        ServerEntry(name: "Local / LAN", address: "localhost:25565"),
        ServerEntry(name: "Hypixel (Java)", address: "mc.hypixel.net"),
    ]

    // MARK: Persistence
    func save() {
        let enc = JSONEncoder()
        func put<T: Encodable>(_ v: T, _ k: String) {
            if let d = try? enc.encode(v) { defaults.set(d, forKey: k) }
        }
        put(settings, "settings"); put(accounts, "accounts"); put(downloads, "downloads")
        put(mods, "mods"); put(servers, "servers"); put(skinPixels, "skin"); put(logs, "logs")
        defaults.set(activeAccountID?.uuidString, forKey: "activeAccountID")
    }
    func saveSettings() { save() }
    private func load() {
        let dec = JSONDecoder()
        func get<T: Decodable>(_ k: String) -> T? {
            defaults.data(forKey: k).flatMap { try? dec.decode(T.self, from: $0) }
        }
        if let s: LauncherSettings = get("settings") { settings = s }
        if let a: [GuestAccount] = get("accounts") { accounts = a.filter { !$0.isExpired } }
        if let id = defaults.string(forKey: "activeAccountID") { activeAccountID = UUID(uuidString: id) }
        if let d: [DownloadRecord] = get("downloads") { downloads = d }
        mods = get("mods") ?? Self.defaultMods
        servers = get("servers") ?? Self.defaultServers
        if let sk: [String?] = get("skin"), sk.count == 256 { skinPixels = sk }
        if let l: [String] = get("logs") { logs = l }
    }
}
