import Foundation

struct TableFormatter {
    static func formatTracks(_ tracks: [Track], columns: [String] = ["id", "name", "artist", "album", "duration"]) -> String {
        guard !tracks.isEmpty else {
            return "No tracks found"
        }

        var rows: [[String]] = []
        var headers: [String] = []

        // Build headers and data
        for col in columns {
            switch col {
            case "id": headers.append("ID")
            case "name": headers.append("Title")
            case "artist": headers.append("Artist")
            case "album": headers.append("Album")
            case "duration": headers.append("Duration")
            case "genre": headers.append("Genre")
            case "year": headers.append("Year")
            case "plays": headers.append("Plays")
            case "rating": headers.append("Rating")
            default: headers.append(col)
            }
        }

        for track in tracks {
            var row: [String] = []
            for col in columns {
                switch col {
                case "id": row.append(String(track.id))
                case "name": row.append(truncate(track.name, maxLength: 40))
                case "artist": row.append(truncate(track.artist, maxLength: 25))
                case "album": row.append(truncate(track.album, maxLength: 30))
                case "duration": row.append(track.formattedDuration)
                case "genre": row.append(track.genre ?? "-")
                case "year": row.append(track.year.map(String.init) ?? "-")
                case "plays": row.append(track.playedCount.map(String.init) ?? "-")
                case "rating": row.append(formatRating(track.rating))
                default: row.append("-")
                }
            }
            rows.append(row)
        }

        return formatTable(headers: headers, rows: rows)
    }

    static func formatNowPlaying(_ np: NowPlaying) -> String {
        let t = np.track
        var lines: [String] = []

        let stateIcon = np.state == "playing" ? "▶" : "⏸"
        lines.append("\(stateIcon)  \(t.name)")
        lines.append("   \(t.artist) — \(t.album)")
        lines.append("   \(np.formattedPosition) / \(t.formattedDuration)")

        if let genre = t.genre, !genre.isEmpty {
            var meta: [String] = [genre]
            if let year = t.year { meta.append(String(year)) }
            lines.append("   \(meta.joined(separator: " • "))")
        }

        return lines.joined(separator: "\n")
    }

    static func formatTrackDetails(_ track: Track) -> String {
        var lines: [String] = []

        lines.append("Title:    \(track.name)")
        lines.append("Artist:   \(track.artist)")
        lines.append("Album:    \(track.album)")
        lines.append("Duration: \(track.formattedDuration)")

        if let genre = track.genre, !genre.isEmpty {
            lines.append("Genre:    \(genre)")
        }
        if let year = track.year {
            lines.append("Year:     \(year)")
        }
        if let plays = track.playedCount {
            lines.append("Plays:    \(plays)")
        }
        if let rating = track.rating, rating > 0 {
            lines.append("Rating:   \(formatRating(rating))")
        }
        if let trackNum = track.trackNumber {
            var trackInfo = "Track \(trackNum)"
            if let discNum = track.discNumber, discNum > 1 {
                trackInfo += " (Disc \(discNum))"
            }
            lines.append("Track:    \(trackInfo)")
        }
        lines.append("ID:       \(track.id)")

        return lines.joined(separator: "\n")
    }

    // MARK: - Private Helpers

    private static func truncate(_ string: String, maxLength: Int) -> String {
        if string.count <= maxLength { return string }
        return String(string.prefix(maxLength - 1)) + "…"
    }

    private static func formatRating(_ rating: Int?) -> String {
        guard let r = rating, r > 0 else { return "-" }
        let stars = r / 20 // Rating is 0-100, 20 per star
        return String(repeating: "★", count: stars) + String(repeating: "☆", count: 5 - stars)
    }

    private static func formatTable(headers: [String], rows: [[String]]) -> String {
        var colWidths = headers.map { $0.count }
        for row in rows {
            for (i, cell) in row.enumerated() {
                colWidths[i] = max(colWidths[i], cell.count)
            }
        }

        var result = ""

        // Header
        let headerLine = headers.enumerated().map { i, h in
            h.padding(toLength: colWidths[i], withPad: " ", startingAt: 0)
        }.joined(separator: "  ")
        result += headerLine + "\n"

        // Separator
        let separator = colWidths.map { String(repeating: "─", count: $0) }.joined(separator: "──")
        result += separator + "\n"

        // Rows
        for row in rows {
            let rowLine = row.enumerated().map { i, cell in
                cell.padding(toLength: colWidths[i], withPad: " ", startingAt: 0)
            }.joined(separator: "  ")
            result += rowLine + "\n"
        }

        return result
    }
}
