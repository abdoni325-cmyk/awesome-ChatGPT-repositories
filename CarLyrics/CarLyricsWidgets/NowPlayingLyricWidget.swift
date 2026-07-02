import SwiftUI
import WidgetKit

/// Home-screen widget showing the last-known song and lyric line.
///
/// Home-screen widgets cannot update in real time (iOS refreshes them on a
/// budgeted timeline); the truly live surface is the Live Activity. This
/// widget shows the latest snapshot the app wrote to the App Group.
struct NowPlayingLyricWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NowPlayingLyricWidget", provider: SnapshotProvider()) { entry in
            NowPlayingLyricView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Now Playing Lyric")
        .description("The current Apple Music track and its latest lyric line.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: SharedSnapshot?
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: Date(), snapshot: SharedSnapshot.load() ?? .preview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let entry = SnapshotEntry(date: Date(), snapshot: SharedSnapshot.load())
        // Ask for a refresh in a few minutes; iOS decides the actual cadence.
        let next = Date().addingTimeInterval(5 * 60)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct NowPlayingLyricView: View {
    let entry: SnapshotEntry

    var body: some View {
        if let snapshot = entry.snapshot {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: snapshot.isPlaying ? "music.note" : "pause.fill")
                        .font(.caption2)
                    Text(snapshot.songTitle)
                        .font(.caption.bold())
                        .lineLimit(1)
                }
                Text(snapshot.artistName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(snapshot.currentLine)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(3)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            VStack(spacing: 6) {
                Image(systemName: "music.note")
                    .foregroundStyle(.secondary)
                Text("Play something in Apple Music")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

extension SharedSnapshot {
    static let preview = SharedSnapshot(
        songTitle: "Song Title",
        artistName: "Artist",
        currentLine: "And the lyrics appear right here in time",
        nextLine: "With the next line waiting below",
        isPlaying: true,
        updatedAt: Date()
    )
}
