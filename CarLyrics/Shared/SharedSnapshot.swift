import Foundation

/// Last-known now-playing state, written by the app and read by the
/// home-screen widget through the shared App Group container.
struct SharedSnapshot: Codable {
    var songTitle: String
    var artistName: String
    var currentLine: String
    var nextLine: String?
    var isPlaying: Bool
    var updatedAt: Date

    static let appGroupID = "group.com.example.carlyrics"
    private static let key = "carlyrics.snapshot"

    static func load() -> SharedSnapshot? {
        guard
            let defaults = UserDefaults(suiteName: appGroupID),
            let data = defaults.data(forKey: key)
        else { return nil }
        return try? JSONDecoder().decode(SharedSnapshot.self, from: data)
    }

    func save() {
        guard
            let defaults = UserDefaults(suiteName: Self.appGroupID),
            let data = try? JSONEncoder().encode(self)
        else { return }
        defaults.set(data, forKey: Self.key)
    }
}
