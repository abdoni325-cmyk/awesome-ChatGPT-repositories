import Combine
import MediaPlayer

/// The track currently playing in the system (Apple) Music player.
struct NowPlayingTrack: Equatable {
    let persistentID: MPMediaEntityPersistentID
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
}

/// Observes the system music player (the Apple Music app) and publishes
/// the current track, playback state, and playback position.
///
/// There is no continuous playback-time callback in MediaPlayer, so the
/// position is polled on a short timer while something is playing.
@MainActor
final class NowPlayingMonitor: ObservableObject {
    @Published private(set) var track: NowPlayingTrack?
    @Published private(set) var playbackTime: TimeInterval = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var isAuthorized = false

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var pollTimer: Timer?

    init() {
        isAuthorized = MPMediaLibrary.authorizationStatus() == .authorized
    }

    func requestAuthorization() async {
        let status = await MPMediaLibrary.requestAuthorization()
        isAuthorized = status == .authorized
        if isAuthorized { start() }
    }

    func start() {
        guard isAuthorized else { return }
        player.beginGeneratingPlaybackNotifications()

        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(nowPlayingChanged),
            name: .MPMusicPlayerControllerNowPlayingItemDidChange,
            object: player
        )
        center.addObserver(
            self,
            selector: #selector(playbackStateChanged),
            name: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player
        )

        refreshTrack()
        refreshPlaybackState()
        startPolling()
    }

    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
        player.endGeneratingPlaybackNotifications()
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func nowPlayingChanged() {
        Task { @MainActor in self.refreshTrack() }
    }

    @objc private func playbackStateChanged() {
        Task { @MainActor in self.refreshPlaybackState() }
    }

    private func refreshTrack() {
        guard let item = player.nowPlayingItem else {
            track = nil
            return
        }
        track = NowPlayingTrack(
            persistentID: item.persistentID,
            title: item.title ?? "Unknown Title",
            artist: item.artist ?? "Unknown Artist",
            album: item.albumTitle ?? "",
            duration: item.playbackDuration
        )
        playbackTime = player.currentPlaybackTime
    }

    private func refreshPlaybackState() {
        isPlaying = player.playbackState == .playing
    }

    private func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let time = self.player.currentPlaybackTime
                if time.isFinite, abs(time - self.playbackTime) > 0.05 {
                    self.playbackTime = time
                }
            }
        }
    }
}
