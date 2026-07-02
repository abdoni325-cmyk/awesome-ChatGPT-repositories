import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var engine: LyricsSyncEngine

    var body: some View {
        NavigationStack {
            Group {
                if engine.monitor.isAuthorized {
                    LyricsView()
                } else {
                    AuthorizationView()
                }
            }
            .navigationTitle("CarLyrics")
        }
    }
}

private struct AuthorizationView: View {
    @EnvironmentObject private var engine: LyricsSyncEngine

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("CarLyrics shows time-synced lyrics for whatever is playing in Apple Music — on your phone, on CarPlay, and in a Live Activity.")
                .multilineTextAlignment(.center)
            Button("Allow Access to Apple Music") {
                Task { await engine.monitor.requestAuthorization() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }
}
