import ArgumentParser
import Foundation
import Darwin

struct StatusCommand: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Live status view with artwork and progress"
    )

    @Flag(name: .long, help: "Use ASCII art instead of color blocks")
    var ascii: Bool = false

    @Option(name: .long, help: "Artwork size (width in characters)")
    var size: Int = 28

    func run() throws {
        let terminal = TerminalUI()
        terminal.run(asciiMode: ascii, artworkSize: size)
    }
}

// MARK: - Terminal UI Controller

class TerminalUI {
    private var originalTermios: termios?
    private var lastTrackID: Int? = nil
    private var cachedArtwork: String? = nil
    private var termWidth: Int = 80
    private var termHeight: Int = 24
    private var running = true

    func run(asciiMode: Bool, artworkSize: Int) {
        setupTerminal()
        defer { restoreTerminal() }

        updateTerminalSize()

        // Main loop
        while running {
            // Check for input (non-blocking)
            handleInput()

            // Clear and redraw
            print("\u{001B}[2J\u{001B}[H", terminator: "")

            if let np = try? MusicController.nowPlaying() {
                // Check if track changed
                if np.track.id != lastTrackID {
                    lastTrackID = np.track.id
                    cachedArtwork = nil

                    if let artPath = try? MusicController.saveArtwork() {
                        if asciiMode {
                            cachedArtwork = ASCIIArt.convert(imagePath: artPath, width: artworkSize, height: artworkSize / 2)
                        } else {
                            cachedArtwork = ASCIIArt.convertBlocks(imagePath: artPath, width: artworkSize, height: artworkSize)
                        }
                    }
                }
                renderStatus(np: np, artwork: cachedArtwork)
            } else {
                renderNoMusic()
            }

            fflush(stdout)
            usleep(200_000) // 200ms refresh
        }
    }

    private func setupTerminal() {
        // Hide cursor
        print("\u{001B}[?25l", terminator: "")

        // Enable raw mode for keyboard input
        var raw = termios()
        tcgetattr(STDIN_FILENO, &raw)
        originalTermios = raw

        raw.c_lflag &= ~UInt(ICANON | ECHO)
        raw.c_cc.16 = 0  // VMIN
        raw.c_cc.17 = 1  // VTIME (0.1s timeout)
        tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw)

        // Handle signals
        signal(SIGINT) { _ in
            // Will be caught in main loop
        }
        signal(SIGWINCH) { _ in
            // Terminal resized - handled in loop
        }
    }

    private func restoreTerminal() {
        // Restore terminal
        if var original = originalTermios {
            tcsetattr(STDIN_FILENO, TCSAFLUSH, &original)
        }
        print("\u{001B}[?25h") // Show cursor
        print("\u{001B}[2J\u{001B}[H", terminator: "") // Clear
        fflush(stdout)
    }

    private func updateTerminalSize() {
        var ws = winsize()
        if ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0 {
            termWidth = Int(ws.ws_col)
            termHeight = Int(ws.ws_row)
        }
    }

    private func handleInput() {
        var buf = [UInt8](repeating: 0, count: 3)
        let n = read(STDIN_FILENO, &buf, 3)

        if n > 0 {
            if buf[0] == 0x1B && n >= 3 { // Escape sequence
                if buf[1] == 0x5B { // [
                    switch buf[2] {
                    case 0x44: // Left arrow
                        scrub(by: -10)
                    case 0x43: // Right arrow
                        scrub(by: 10)
                    case 0x41: // Up arrow
                        scrub(by: 30)
                    case 0x42: // Down arrow
                        scrub(by: -30)
                    default:
                        break
                    }
                }
            } else {
                switch buf[0] {
                case 0x20, 0x70, 0x50: // Space, p, P
                    togglePlayPause()
                case 0x71, 0x51, 0x03: // q, Q, Ctrl+C
                    running = false
                case 0x6E, 0x4E: // n, N
                    try? MusicController.next()
                case 0x62, 0x42: // b, B (back)
                    try? MusicController.previous()
                case 0x2C: // , (comma) - small seek back
                    scrub(by: -5)
                case 0x2E: // . (period) - small seek forward
                    scrub(by: 5)
                default:
                    break
                }
            }
        }

        // Update size on each loop (catches resize)
        updateTerminalSize()
    }

    private func togglePlayPause() {
        try? MusicController.playPause()
    }

    private func scrub(by seconds: Double) {
        if let np = try? MusicController.nowPlaying() {
            let newPos = max(0, min(np.track.duration, np.position + seconds))
            try? MusicController.seek(to: newPos)
        }
    }

    private func renderStatus(np: NowPlaying, artwork: String?) {
        let t = np.track
        let isPlaying = np.state == "playing"

        // Artwork
        if let art = artwork {
            print(art)
        }

        // Song title (bold, truncated to terminal width)
        let title = String(t.name.prefix(termWidth - 4))
        print("\u{001B}[1m\(title)\u{001B}[0m")

        // Artist - Album (dim)
        let subtitle = "\(t.artist) — \(t.album)"
        let truncatedSubtitle = String(subtitle.prefix(termWidth - 4))
        print("\u{001B}[90m\(truncatedSubtitle)\u{001B}[0m")
        print()

        // Progress bar
        let barWidth = min(50, termWidth - 16)
        let progress = t.duration > 0 ? np.position / t.duration : 0
        let progressBar = renderProgressBar(progress: progress, width: barWidth, playing: isPlaying)
        let timeStr = "\(formatTime(np.position)) / \(formatTime(t.duration))"
        print("\(progressBar)  \(timeStr)")
        print()

        // Shortcuts help
        print("\u{001B}[90m[space] play/pause  [←→] ±10s  [↑↓] ±30s  [n]ext  [b]ack  [q]uit\u{001B}[0m")
    }

    private func renderNoMusic() {
        print()
        print("  \u{001B}[90m♪ Nothing playing\u{001B}[0m")
        print()
        print("  \u{001B}[90mRun: music play <query>\u{001B}[0m")
        print()
        print("\u{001B}[90m[q] quit\u{001B}[0m")
    }

    private func renderProgressBar(progress: Double, width: Int, playing: Bool) -> String {
        let filled = Int(progress * Double(width))
        let icon = playing ? "▶" : "⏸"

        var bar = "\(icon) "
        for i in 0..<width {
            if i < filled {
                bar += "\u{001B}[36m━\u{001B}[0m" // Cyan
            } else if i == filled {
                bar += "\u{001B}[1;36m●\u{001B}[0m" // Bright cyan dot
            } else {
                bar += "\u{001B}[90m─\u{001B}[0m" // Dim
            }
        }
        return bar
    }

    private func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
