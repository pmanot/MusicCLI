import Foundation

enum JXAError: Error, LocalizedError {
    case executionFailed(String)
    case invalidJSON(String)
    case musicAppNotRunning

    var errorDescription: String? {
        switch self {
        case .executionFailed(let message):
            return "JXA execution failed: \(message)"
        case .invalidJSON(let raw):
            return "Invalid JSON response: \(raw.prefix(100))..."
        case .musicAppNotRunning:
            return "Music.app is not running"
        }
    }
}

struct JXABridge {
    static func execute(_ script: String) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", script]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        if process.terminationStatus != 0 {
            let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            throw JXAError.executionFailed(errorMessage)
        }

        return String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static func executeJSON<T: Decodable>(_ script: String, as type: T.Type) throws -> T {
        let output = try execute(script)
        guard let data = output.data(using: .utf8) else {
            throw JXAError.invalidJSON(output)
        }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw JXAError.invalidJSON(output)
        }
    }
}
