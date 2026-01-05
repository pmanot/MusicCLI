import ArgumentParser
import Foundation

struct SearchCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "search",
        abstract: "Search your music library"
    )

    @Argument(help: "Search query")
    var query: String

    @Option(name: .shortAndLong, help: "Maximum number of results")
    var limit: Int = 25

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() throws {
        let tracks = try MusicController.search(query: query, limit: limit)

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(tracks)
            print(String(data: data, encoding: .utf8) ?? "[]")
        } else {
            print(TableFormatter.formatTracks(tracks))
        }
    }
}
