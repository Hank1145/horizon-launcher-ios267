import Foundation

struct GuestAccount: Codable, Identifiable, Equatable {
    var id = UUID()
    var username: String = "Guest\(Int.random(in: 1000...9999))"
    var createdAt = Date()
    var expiresAt = Date().addingTimeInterval(7 * 24 * 3600)
    var isExpired: Bool { Date() > expiresAt }
    var offlineUUID: String {
        var h: UInt64 = 1469598103934665603
        for b in username.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return String(format: "%08x-0000-3000-8000-%012llx", UInt32(h >> 32), h & 0xffffffffffff)
    }
}

enum Channel: String, Codable, CaseIterable { case nightly, release }
enum AppTheme: String, Codable, CaseIterable { case system, dark, light }
enum BackgroundStyle: String, Codable, CaseIterable { case aurora, stars, grid, waves, solid }

struct LauncherSettings: Codable {
    var theme: AppTheme = .dark
    var accentHex: String = "#22d3ee"
    var background: BackgroundStyle = .aurora
    var channel: Channel = .nightly
    var ramGB: Double = 4
    var resolutionWidth: Int = 1920
    var resolutionHeight: Int = 1080
    var javaPath: String = ""
    var minecraftVersion: String = "26.3"
    var launchArguments: String = ""
    var animationsEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var onboarded: Bool = false
}

struct HorizonRelease: Identifiable, Codable {
    var id: String { tag }
    var tag: String
    var name: String
    var publishedAt: String
    var isPrerelease: Bool = false
    var assets: [Asset]
    struct Asset: Identifiable, Codable {
        var id: String { name }
        var name: String
        var size: Int64
        var downloadURL: URL
    }
    func assets(matching kind: String) -> [Asset] {
        kind == "all" ? assets : assets.filter { $0.name.lowercased().contains(kind) }
    }
}

struct DownloadRecord: Identifiable, Codable {
    var id = UUID()
    var fileName: String
    var bytes: Int64
    var finishedAt = Date()
    var localPath: String
}

struct ModItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var detail: String = ""
    var enabled: Bool = true
}

struct ServerEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var address: String
    var reachable: Bool? = nil
    var pingMS: Int? = nil
}
