import SwiftUI

/// Full-screen auto-scrolling lyrics for the phone.
struct LyricsView: View {
    @EnvironmentObject private var engine: LyricsSyncEngine

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
    }

    @ViewBuilder
    private var header: some View {
        if let track = engine.monitor.track {
            VStack(spacing: 2) {
                Text(track.title).font(.headline)
                Text(track.artist).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.vertical, 12)
        } else {
            Text("Play something in Apple Music to get started.")
                .foregroundStyle(.secondary)
                .padding(.vertical, 12)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch engine.state {
        case .idle:
            placeholder("music.note", "Nothing playing")
        case .loading:
            ProgressView("Looking for lyrics…")
                .frame(maxHeight: .infinity)
        case .instrumental:
            placeholder("pianokeys", "Instrumental track")
        case .unavailable:
            placeholder("text.magnifyingglass", "No lyrics found for this track")
        case .plain(let text):
            ScrollView {
                Text(text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        case .synced(let lyrics):
            syncedList(lyrics)
        }
    }

    private func syncedList(_ lyrics: SyncedLyrics) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(lyrics.lines.enumerated()), id: \.element.id) { index, line in
                        Text(line.text.isEmpty ? "♪" : line.text)
                            .font(.title3.weight(index == engine.currentLineIndex ? .bold : .regular))
                            .foregroundStyle(index == engine.currentLineIndex ? .primary : .secondary)
                            .id(line.id)
                    }
                }
                .padding(24)
            }
            .onChange(of: engine.currentLineIndex) { _, newIndex in
                guard let newIndex, lyrics.lines.indices.contains(newIndex) else { return }
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo(lyrics.lines[newIndex].id, anchor: .center)
                }
            }
        }
    }

    private func placeholder(_ symbol: String, _ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 44)).foregroundStyle(.secondary)
            Text(message).foregroundStyle(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
}
