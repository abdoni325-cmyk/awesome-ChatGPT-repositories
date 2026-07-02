import ActivityKit
import Foundation

/// Attributes for the real-time lyrics Live Activity.
/// Shared between the app target (which starts/updates the activity)
/// and the widget extension (which renders it).
struct LyricsActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var songTitle: String
        var artistName: String
        var currentLine: String
        var nextLine: String?
        var isPlaying: Bool
    }

    /// When the activity was started; used only for display.
    var startedAt: Date
}
