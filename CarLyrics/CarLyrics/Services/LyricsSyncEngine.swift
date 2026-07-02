import Combine
import Foundation

/// Central state machine: watches the now-playing track, fetches lyrics
/// for it, and maps the live playback position onto the current lyric line.
///
/// The phone UI, the CarPlay scene, the Live Activity, and the widget
/// snapshot all observe this one object.
@MainActor
final class LyricsSyncEngine: ObservableObject {
    enum LyricsState {
        case idle
        case loading
        case synced(SyncedLyrics)
        case plain(String)
        case instrumental
        case unavailable
    }

    @Published private(set) var state: LyricsState = .idle
    @Published private(set) var currentLineIndex: Int?

    let monitor: NowPlayingMonitor

    private let lyricsService = LRCLIBService()
    private let liveActivity = LiveActivityManager()
    private var cancellables: Set<AnyCancellable> = []
    private var fetchTask: Task<Void, Never>?

    init(monitor: NowPlayingMonitor = NowPlayingMonitor()) {
        self.monitor = monitor

        // The monitor is a nested ObservableObject; forward its changes so
        // views observing the engine re-render on track/time/auth updates.
        monitor.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        monitor.$track
            .removeDuplicates()
            .sink { [weak self] track in self?.trackChanged(track) }
            .store(in: &cancellables)

        monitor.$playbackTime
            .sink { [weak self] time in self?.playbackTimeChanged(time) }
            .store(in: &cancellables)

        monitor.$isPlaying
            .removeDuplicates()
            .sink { [weak self] _ in self?.publishState() }
            .store(in: &cancellables)
    }

    // MARK: - Derived display values

    var currentLine: LyricLine? {
        guard case .synced(let lyrics) = state, let index = currentLineIndex,
              lyrics.lines.indices.contains(index) else { return nil }
        return lyrics.lines[index]
    }

    var nextLine: LyricLine? {
        guard case .synced(let lyrics) = state else { return nil }
        let next = (currentLineIndex ?? -1) + 1
        guard lyrics.lines.indices.contains(next) else { return nil }
        return lyrics.lines[next]
    }

    // MARK: - Reactions

    private func trackChanged(_ track: NowPlayingTrack?) {
        fetchTask?.cancel()
        currentLineIndex = nil

        guard let track else {
            state = .idle
            liveActivity.end()
            publishState()
            return
        }

        state = .loading
        fetchTask = Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await self.lyricsService.fetchLyrics(for: track)
                guard !Task.isCancelled else { return }
                switch result {
                case .synced(let lyrics): self.state = .synced(lyrics)
                case .plain(let text): self.state = .plain(text)
                case .instrumental: self.state = .instrumental
                case .notFound: self.state = .unavailable
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.state = .unavailable
            }
            self.playbackTimeChanged(self.monitor.playbackTime)
            self.liveActivity.startIfNeeded()
            self.publishState()
        }
    }

    private func playbackTimeChanged(_ time: TimeInterval) {
        guard case .synced(let lyrics) = state else { return }
        let index = lyrics.indexOfLine(at: time)
        if index != currentLineIndex {
            currentLineIndex = index
            publishState()
        }
    }

    /// Pushes the current line to the Live Activity and to the shared
    /// App Group snapshot the home-screen widget reads.
    private func publishState() {
        guard let track = monitor.track else { return }

        let current: String
        switch state {
        case .synced: current = currentLine?.text ?? "…"
        case .plain: current = "Lyrics available (not time-synced)"
        case .instrumental: current = "Instrumental"
        case .loading: current = "Looking for lyrics…"
        case .unavailable, .idle: current = "No lyrics found"
        }

        let contentState = LyricsActivityAttributes.ContentState(
            songTitle: track.title,
            artistName: track.artist,
            currentLine: current,
            nextLine: nextLine?.text,
            isPlaying: monitor.isPlaying
        )
        liveActivity.update(contentState)

        SharedSnapshot(
            songTitle: track.title,
            artistName: track.artist,
            currentLine: current,
            nextLine: nextLine?.text,
            isPlaying: monitor.isPlaying,
            updatedAt: Date()
        ).save()
    }
}
