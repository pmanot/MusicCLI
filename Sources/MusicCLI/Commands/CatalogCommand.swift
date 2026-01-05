import ArgumentParser
import Foundation

// Note: Catalog search requires MusicKit which needs App Store Connect registration.
// For now, use the 'search' command to search your library.
// Catalog search can be added once an App ID with MusicKit capability is registered.

struct CatalogCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "catalog",
        abstract: "Search Apple Music catalog (requires MusicKit setup)"
    )

    @Argument(help: "Search query")
    var query: String

    func run() throws {
        print("Apple Music catalog search is not yet available.")
        print()
        print("This feature requires MusicKit which needs:")
        print("  1. An App ID registered in App Store Connect")
        print("  2. MusicKit capability enabled for that App ID")
        print("  3. Code signing with proper entitlements")
        print()
        print("For now, use 'music search <query>' to search your library.")
        print()
        print("Alternatively, you can search Apple Music in your browser:")
        print("  https://music.apple.com/search?term=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)")
    }
}
