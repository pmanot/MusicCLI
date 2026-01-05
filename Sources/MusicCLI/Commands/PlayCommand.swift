import ArgumentParser
import Foundation

struct PlayCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "play",
        abstract: "Resume playback, or play a track by ID/search query"
    )

    @Argument(help: "Track ID (number) or search query (text)")
    var target: String?

    @Flag(name: .shortAndLong, help: "Interactive mode - pick from matches")
    var interactive: Bool = false

    func run() throws {
        if let target = target {
            // Check if target is a numeric ID
            if let id = Int(target) {
                try MusicController.play(trackID: id)
                showNowPlaying()
            } else {
                // Search and play best match
                let matches = try MusicController.searchRanked(query: target, limit: 5)

                guard !matches.isEmpty else {
                    print("No matches found for: \(target)")
                    return
                }

                if interactive && matches.count > 1 {
                    // Show options and let user pick
                    playInteractive(matches: matches)
                } else {
                    // Play best match, show alternatives
                    try MusicController.play(trackID: matches[0].id)
                    showNowPlaying()

                    if matches.count > 1 {
                        print()
                        print("\u{001B}[90mOther matches:\u{001B}[0m")
                        for (i, track) in matches.dropFirst().prefix(3).enumerated() {
                            print("  \u{001B}[90m\(i + 2). \(track.name) — \(track.artist)\u{001B}[0m")
                        }
                        print("\u{001B}[90mUse 'music play -i \"\(target)\"' to pick\u{001B}[0m")
                    }
                }
            }
        } else {
            // No target = resume current track
            try MusicController.resume()
            showNowPlaying()
        }
    }

    private func showNowPlaying() {
        usleep(300_000)
        if let np = try? MusicController.nowPlaying() {
            print("▶ \(np.track.name) — \(np.track.artist)")
        }
    }

    private func playInteractive(matches: [Track]) {
        print("Pick a track:")
        print()
        for (i, track) in matches.enumerated() {
            let duration = formatDuration(track.duration)
            print("  \(i + 1). \(track.name)")
            print("     \u{001B}[90m\(track.artist) — \(track.album) (\(duration))\u{001B}[0m")
        }
        print()
        print("Enter number (1-\(matches.count)): ", terminator: "")
        fflush(stdout)

        if let input = readLine(), let choice = Int(input), choice >= 1 && choice <= matches.count {
            let selected = matches[choice - 1]
            try? MusicController.play(trackID: selected.id)
            usleep(300_000)
            print()
            print("▶ \(selected.name) — \(selected.artist)")
        } else {
            print("Invalid choice")
        }
    }

    private func formatDuration(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
