import Foundation

struct MusicController {
    // MARK: - Query Normalization

    /// Normalizes a search query for better fuzzy matching
    private static func normalizeQuery(_ query: String) -> String {
        var normalized = query
        // Normalize different apostrophe types to standard
        let apostrophes = ["'", "'", "ʼ", "`", "´"]
        for apos in apostrophes {
            normalized = normalized.replacingOccurrences(of: apos, with: "'")
        }
        // Escape for JXA
        normalized = normalized.replacingOccurrences(of: "'", with: "\\'")
        return normalized
    }

    /// Creates search variations for fuzzy matching
    private static func searchVariations(_ query: String) -> [String] {
        let base = query.lowercased()
        var variations = [query] // Original first

        // Version without apostrophes
        let noApostrophes = base
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "ʼ", with: "")
        if noApostrophes != base {
            variations.append(noApostrophes)
        }

        // Version with standard apostrophe
        let withApostrophe = base
            .replacingOccurrences(of: "'", with: "'")
            .replacingOccurrences(of: "ʼ", with: "'")
        if withApostrophe != base && !variations.contains(withApostrophe) {
            variations.append(withApostrophe)
        }

        return variations
    }

    /// Score how well a track matches a query (higher = better)
    static func scoreMatch(track: Track, query: String) -> Int {
        let q = query.lowercased()
        let name = track.name.lowercased()
        let artist = track.artist.lowercased()
        let album = track.album.lowercased()

        var score = 0

        // Exact title match
        if name == q { score += 1000 }
        // Title starts with query
        else if name.hasPrefix(q) { score += 500 }
        // Title contains query as word
        else if name.contains(q) { score += 200 }

        // Artist match
        if artist.contains(q) { score += 150 }

        // Album match
        if album.contains(q) { score += 50 }

        // Bonus for shorter titles (more likely to be the "main" track)
        if name.count < 30 { score += 20 }

        // Bonus for higher play count (user preference)
        if let plays = track.playedCount, plays > 0 {
            score += min(plays, 50)
        }

        return score
    }

    /// Search and sort by relevance
    static func searchRanked(query: String, limit: Int = 10) throws -> [Track] {
        let results = try search(query: query, limit: 50)
        let scored = results.map { (track: $0, score: scoreMatch(track: $0, query: query)) }
        let sorted = scored.sorted { $0.score > $1.score }
        return Array(sorted.prefix(limit).map { $0.track })
    }

    // MARK: - Search

    static func search(query: String, limit: Int = 50) throws -> [Track] {
        let escapedQuery = normalizeQuery(query)
        let script = """
        var app = Application('Music');
        var library = app.libraryPlaylists[0];
        var results = app.search(library, {for: '\(escapedQuery)'});
        var tracks = results.slice(0, \(limit));
        JSON.stringify(tracks.map(function(t) {
            return {
                id: t.databaseID(),
                name: t.name(),
                artist: t.artist(),
                album: t.album(),
                duration: t.duration(),
                genre: t.genre(),
                year: t.year(),
                playedCount: t.playedCount(),
                rating: t.rating(),
                trackNumber: t.trackNumber(),
                discNumber: t.discNumber()
            };
        }));
        """
        return try JXABridge.executeJSON(script, as: [Track].self)
    }

    // MARK: - Now Playing

    static func nowPlaying() throws -> NowPlaying? {
        let script = """
        var app = Application('Music');
        var state = app.playerState();
        if (state === 'stopped') {
            JSON.stringify(null);
        } else {
            try {
                var t = app.currentTrack();
                JSON.stringify({
                    track: {
                        id: t.databaseID(),
                        name: t.name(),
                        artist: t.artist(),
                        album: t.album(),
                        duration: t.duration(),
                        genre: t.genre(),
                        year: t.year(),
                        playedCount: t.playedCount(),
                        rating: t.rating(),
                        trackNumber: t.trackNumber(),
                        discNumber: t.discNumber()
                    },
                    position: app.playerPosition(),
                    state: state
                });
            } catch (e) {
                JSON.stringify(null);
            }
        }
        """
        let output = try JXABridge.execute(script)
        if output == "null" { return nil }
        guard let data = output.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(NowPlaying.self, from: data)
    }

    // MARK: - Track Details

    static func getTrack(byID id: Int) throws -> Track? {
        let script = """
        var app = Application('Music');
        var library = app.libraryPlaylists[0];
        var tracks = library.tracks.whose({databaseID: \(id)})();
        if (tracks.length === 0) {
            JSON.stringify(null);
        } else {
            var t = tracks[0];
            JSON.stringify({
                id: t.databaseID(),
                name: t.name(),
                artist: t.artist(),
                album: t.album(),
                duration: t.duration(),
                genre: t.genre(),
                year: t.year(),
                playedCount: t.playedCount(),
                rating: t.rating(),
                trackNumber: t.trackNumber(),
                discNumber: t.discNumber()
            });
        }
        """
        let output = try JXABridge.execute(script)
        if output == "null" { return nil }
        guard let data = output.data(using: .utf8) else { return nil }
        return try JSONDecoder().decode(Track.self, from: data)
    }

    // MARK: - Playback Control

    static func play(trackID: Int) throws {
        let script = """
        var app = Application('Music');
        var library = app.libraryPlaylists[0];
        var tracks = library.tracks.whose({databaseID: \(trackID)})();
        if (tracks.length > 0) {
            app.play(tracks[0]);
        }
        """
        _ = try JXABridge.execute(script)
    }

    static func playByQuery(_ query: String) throws {
        // Try multiple search variations for fuzzy matching
        for variation in searchVariations(query) {
            let escapedQuery = normalizeQuery(variation)
            let script = """
            var app = Application('Music');
            var library = app.libraryPlaylists[0];
            var results = app.search(library, {for: '\(escapedQuery)'});
            if (results.length > 0) {
                app.play(results[0]);
                'found';
            } else {
                'notfound';
            }
            """
            let result = try JXABridge.execute(script)
            if result == "found" { return }
        }
    }

    static func pause() throws {
        _ = try JXABridge.execute("Application('Music').pause()")
    }

    static func resume() throws {
        _ = try JXABridge.execute("Application('Music').play()")
    }

    static func playPause() throws {
        _ = try JXABridge.execute("Application('Music').playpause()")
    }

    static func next() throws {
        _ = try JXABridge.execute("Application('Music').nextTrack()")
    }

    static func previous() throws {
        _ = try JXABridge.execute("Application('Music').previousTrack()")
    }

    static func seek(to seconds: Double) throws {
        _ = try JXABridge.execute("Application('Music').playerPosition = \(seconds)")
    }

    static func setVolume(_ volume: Int) throws {
        let clampedVolume = max(0, min(100, volume))
        _ = try JXABridge.execute("Application('Music').soundVolume = \(clampedVolume)")
    }

    static func getVolume() throws -> Int {
        let output = try JXABridge.execute("Application('Music').soundVolume()")
        return Int(output) ?? 50
    }

    // MARK: - Artwork

    /// Save current track's artwork to a temp file, returns path or nil
    static func saveArtwork(to path: String = "/tmp/music_cli_artwork.jpg") throws -> String? {
        // Use AppleScript (not JXA) for binary data handling
        let script = """
        tell application "Music"
            set theTrack to current track
            if (count of artworks of theTrack) > 0 then
                set theArtwork to data of artwork 1 of theTrack
            else
                return "none"
            end if
        end tell
        set thePath to "\(path)"
        set theFile to open for access thePath with write permission
        set eof theFile to 0
        write theArtwork to theFile
        close access theFile
        return thePath
        """

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = FileHandle.nullDevice

        try process.run()
        process.waitUntilExit()

        let output = String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if output == "none" || output?.isEmpty == true {
            return nil
        }
        return output
    }
}
