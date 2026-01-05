import Foundation

struct ProgressBar {
    /// Render a progress bar
    /// - Parameters:
    ///   - progress: Value between 0.0 and 1.0
    ///   - width: Total width of the bar in characters
    ///   - filled: Character for filled portion
    ///   - empty: Character for empty portion
    static func render(
        progress: Double,
        width: Int = 40,
        filled: String = "█",
        empty: String = "░"
    ) -> String {
        let clampedProgress = max(0.0, min(1.0, progress))
        let filledCount = Int(clampedProgress * Double(width))
        let emptyCount = width - filledCount

        return String(repeating: filled, count: filledCount) +
               String(repeating: empty, count: emptyCount)
    }

    /// Render a progress bar with time labels
    static func renderWithTime(
        current: Double,
        total: Double,
        width: Int = 40
    ) -> String {
        let progress = total > 0 ? current / total : 0
        let bar = render(progress: progress, width: width)

        let currentStr = formatTime(current)
        let totalStr = formatTime(total)

        return "\(currentStr) \(bar) \(totalStr)"
    }

    /// Render a fancy progress bar with gradient effect
    static func renderFancy(
        progress: Double,
        width: Int = 40
    ) -> String {
        let clampedProgress = max(0.0, min(1.0, progress))
        let filledCount = Int(clampedProgress * Double(width))

        var result = ""
        for i in 0..<width {
            if i < filledCount {
                // Gradient from cyan to blue
                let ratio = Double(i) / Double(width)
                let r = Int(0 + ratio * 100)
                let g = Int(255 - ratio * 100)
                let b = 255
                result += "\u{001B}[38;2;\(r);\(g);\(b)m█\u{001B}[0m"
            } else if i == filledCount {
                // Playhead
                result += "\u{001B}[1m▶\u{001B}[0m"
            } else {
                result += "\u{001B}[90m─\u{001B}[0m" // Dim gray
            }
        }
        return result
    }

    private static func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
