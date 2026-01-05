import Foundation
import AppKit

struct ASCIIArt {
    // ASCII characters from darkest to lightest
    static let chars = " .:-=+*#%@"

    /// Convert an image file to ASCII art
    static func convert(imagePath: String, width: Int = 40, height: Int = 20) -> String? {
        guard let image = NSImage(contentsOfFile: imagePath) else { return nil }
        guard let bitmap = image.representations.first as? NSBitmapImageRep ??
              NSBitmapImageRep(data: image.tiffRepresentation ?? Data()) else { return nil }

        let imgWidth = bitmap.pixelsWide
        let imgHeight = bitmap.pixelsHigh

        guard imgWidth > 0 && imgHeight > 0 else { return nil }

        var result = ""
        let scaleX = Double(imgWidth) / Double(width)
        let scaleY = Double(imgHeight) / Double(height)

        for y in 0..<height {
            for x in 0..<width {
                let sampleX = Int(Double(x) * scaleX)
                let sampleY = Int(Double(y) * scaleY)

                guard let color = bitmap.colorAt(x: sampleX, y: sampleY) else {
                    result += " "
                    continue
                }

                // Convert to grayscale (luminance)
                let gray = 0.299 * color.redComponent +
                           0.587 * color.greenComponent +
                           0.114 * color.blueComponent

                // Map to ASCII character
                let index = Int(gray * Double(chars.count - 1))
                let safeIndex = max(0, min(chars.count - 1, index))
                let char = chars[chars.index(chars.startIndex, offsetBy: safeIndex)]
                result += String(char)
            }
            result += "\n"
        }

        return result
    }

    /// Convert image to block art using half-block characters for better resolution
    static func convertBlocks(imagePath: String, width: Int = 40, height: Int = 40) -> String? {
        guard let image = NSImage(contentsOfFile: imagePath) else { return nil }
        guard let bitmap = image.representations.first as? NSBitmapImageRep ??
              NSBitmapImageRep(data: image.tiffRepresentation ?? Data()) else { return nil }

        let imgWidth = bitmap.pixelsWide
        let imgHeight = bitmap.pixelsHigh

        guard imgWidth > 0 && imgHeight > 0 else { return nil }

        var result = ""
        let scaleX = Double(imgWidth) / Double(width)
        let scaleY = Double(imgHeight) / Double(height)

        // Use half blocks - each character represents 2 vertical pixels
        for y in stride(from: 0, to: height, by: 2) {
            for x in 0..<width {
                let sampleX = Int(Double(x) * scaleX)
                let sampleY1 = Int(Double(y) * scaleY)
                let sampleY2 = Int(Double(y + 1) * scaleY)

                let color1 = bitmap.colorAt(x: sampleX, y: sampleY1)
                let color2 = bitmap.colorAt(x: sampleX, y: sampleY2)

                // Convert to 256-color ANSI
                if let c1 = color1, let c2 = color2 {
                    let r1 = Int(c1.redComponent * 255)
                    let g1 = Int(c1.greenComponent * 255)
                    let b1 = Int(c1.blueComponent * 255)
                    let r2 = Int(c2.redComponent * 255)
                    let g2 = Int(c2.greenComponent * 255)
                    let b2 = Int(c2.blueComponent * 255)

                    // Upper half block with top color as foreground, bottom as background
                    result += "\u{001B}[38;2;\(r1);\(g1);\(b1)m\u{001B}[48;2;\(r2);\(g2);\(b2)m\u{2580}"
                } else {
                    result += " "
                }
            }
            result += "\u{001B}[0m\n" // Reset colors at end of line
        }

        return result
    }
}
