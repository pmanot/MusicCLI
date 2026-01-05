import ArgumentParser
import Foundation

struct PauseCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "pause",
        abstract: "Pause playback"
    )

    func run() throws {
        try MusicController.pause()
        if let np = try MusicController.nowPlaying() {
            print("⏸ Paused: \(np.track.name) — \(np.track.artist)")
        }
    }
}

struct NextCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "next",
        abstract: "Skip to next track"
    )

    func run() throws {
        try MusicController.next()
        // Small delay to let Music.app update
        usleep(200_000) // 0.2 seconds
        if let np = try MusicController.nowPlaying() {
            print("▶ \(np.track.name) — \(np.track.artist)")
        }
    }
}

struct PrevCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "prev",
        abstract: "Go to previous track"
    )

    func run() throws {
        try MusicController.previous()
        usleep(200_000)
        if let np = try MusicController.nowPlaying() {
            print("▶ \(np.track.name) — \(np.track.artist)")
        }
    }
}

struct SeekCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "seek",
        abstract: "Seek to position in seconds"
    )

    @Argument(help: "Position in seconds")
    var seconds: Double

    func run() throws {
        try MusicController.seek(to: seconds)
        if let np = try MusicController.nowPlaying() {
            print("⏩ \(np.formattedPosition) / \(np.track.formattedDuration)")
        }
    }
}

struct VolumeCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "volume",
        abstract: "Get or set volume (0-100)"
    )

    @Argument(help: "Volume level (0-100)")
    var level: Int?

    func run() throws {
        if let level = level {
            try MusicController.setVolume(level)
            print("🔊 Volume: \(level)%")
        } else {
            let current = try MusicController.getVolume()
            print("🔊 Volume: \(current)%")
        }
    }
}
