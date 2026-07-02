import Foundation

/// A single time-stamped lyric line.
struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    /// Seconds from the start of the track at which this line begins.
    let time: TimeInterval
    let text: String
}

/// Time-synced lyrics for one track.
struct SyncedLyrics {
    let lines: [LyricLine]

    /// Index of the line that should be highlighted at `time`,
    /// or nil before the first line starts.
    func indexOfLine(at time: TimeInterval) -> Int? {
        // Lines are sorted by time; find the last line whose start <= time.
        var candidate: Int?
        for (i, line) in lines.enumerated() {
            if line.time <= time { candidate = i } else { break }
        }
        return candidate
    }
}

/// Parser for the LRC format used by LRCLIB and most lyric files:
/// `[mm:ss.xx] lyric text` (multiple timestamps per line are supported).
enum LRCParser {
    private static let timestamp = /\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]/

    static func parse(_ lrc: String) -> SyncedLyrics {
        var lines: [LyricLine] = []
        for rawLine in lrc.components(separatedBy: .newlines) {
            let matches = rawLine.matches(of: timestamp)
            guard !matches.isEmpty else { continue }
            let text = rawLine[matches.last!.range.upperBound...]
                .trimmingCharacters(in: .whitespaces)
            for match in matches {
                let minutes = Double(String(match.1)) ?? 0
                let seconds = Double(String(match.2)) ?? 0
                let fractionDigits = match.3.map(String.init) ?? "0"
                let fraction = (Double(fractionDigits) ?? 0)
                    / pow(10, Double(fractionDigits.count))
                lines.append(LyricLine(
                    time: minutes * 60 + seconds + fraction,
                    text: text
                ))
            }
        }
        return SyncedLyrics(lines: lines.sorted { $0.time < $1.time })
    }
}
