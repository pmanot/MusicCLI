import Foundation

struct Track: Codable {
    let id: Int
    let name: String
    let artist: String
    let album: String
    let duration: Double
    let genre: String?
    let year: Int?
    let playedCount: Int?
    let rating: Int?
    let trackNumber: Int?
    let discNumber: Int?

    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

struct NowPlaying: Codable {
    let track: Track
    let position: Double
    let state: String // "playing", "paused", "stopped"

    var formattedPosition: String {
        let minutes = Int(position) / 60
        let seconds = Int(position) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
