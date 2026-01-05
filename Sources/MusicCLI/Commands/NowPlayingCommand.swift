import ArgumentParser
import Foundation

struct NowPlayingCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "now",
        abstract: "Show currently playing track"
    )

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() throws {
        guard let np = try MusicController.nowPlaying() else {
            print("Nothing playing")
            return
        }

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(np)
            print(String(data: data, encoding: .utf8) ?? "{}")
        } else {
            print(TableFormatter.formatNowPlaying(np))
        }
    }
}

struct DetailsCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "details",
        abstract: "Show track details"
    )

    @Argument(help: "Track database ID")
    var id: Int

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() throws {
        guard let track = try MusicController.getTrack(byID: id) else {
            print("Track not found with ID: \(id)")
            throw ExitCode.failure
        }

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(track)
            print(String(data: data, encoding: .utf8) ?? "{}")
        } else {
            print(TableFormatter.formatTrackDetails(track))
        }
    }
}
