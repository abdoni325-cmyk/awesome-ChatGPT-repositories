import SwiftUI
import WidgetKit

@main
struct CarLyricsWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LyricsLiveActivity()
        NowPlayingLyricWidget()
    }
}
