import Foundation

/// Fetches time-synced lyrics from LRCLIB (https://lrclib.net), a free and
/// open synced-lyrics database.
///
/// Apple Music's own lyrics are not available through any public API, so
/// lyrics are matched by track title, artist, album, and duration instead.
struct LRCLIBService {
    struct Response: Decodable {
        let syncedLyrics: String?
        let plainLyrics: String?
        let instrumental: Bool?
    }

    enum LyricsResult {
        case synced(SyncedLyrics)
        case plain(String)
        case instrumental
        case notFound
    }

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchLyrics(for track: NowPlayingTrack) async throws -> LyricsResult {
        var components = URLComponents(string: "https://lrclib.net/api/get")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist),
            URLQueryItem(name: "album_name", value: track.album),
            URLQueryItem(name: "duration", value: String(Int(track.duration.rounded()))),
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("CarLyrics/1.0 (https://github.com/example/carlyrics)",
                         forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { return .notFound }
        if http.statusCode == 404 { return .notFound }
        guard (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let payload = try JSONDecoder().decode(Response.self, from: data)
        if payload.instrumental == true { return .instrumental }
        if let lrc = payload.syncedLyrics, !lrc.isEmpty {
            let parsed = LRCParser.parse(lrc)
            if !parsed.lines.isEmpty { return .synced(parsed) }
        }
        if let plain = payload.plainLyrics, !plain.isEmpty { return .plain(plain) }
        return .notFound
    }
}
