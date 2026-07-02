import SwiftUI

@main
struct CarLyricsApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(AppModel.shared.engine)
        }
    }
}

/// Process-wide model shared by the phone UI and the CarPlay scene.
/// CarPlay scenes are created by UIKit from Info.plist, so they reach
/// the engine through this singleton rather than SwiftUI's environment.
@MainActor
final class AppModel {
    static let shared = AppModel()
    let engine = LyricsSyncEngine()

    private init() {
        if engine.monitor.isAuthorized {
            engine.monitor.start()
        }
    }
}
