import Foundation

enum SystemScreenshotService {
    /// Checks whether macOS screencapture target is currently set to "clipboard".
    static func isSavingToClipboard() -> Bool {
        if let domain = UserDefaults(suiteName: "com.apple.screencapture"),
           let target = domain.string(forKey: "target") {
            return target.lowercased() == "clipboard"
        }

        let output = runCommand("/usr/bin/defaults", arguments: ["read", "com.apple.screencapture", "target"])
        return output?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "clipboard"
    }

    /// Sets macOS screencapture target to "clipboard" (true) or "file" (false) and reloads SystemUIServer.
    @discardableResult
    static func setSaveToClipboard(_ enabled: Bool) -> Bool {
        let value = enabled ? "clipboard" : "file"
        let ok = runStatus("/usr/bin/defaults", arguments: ["write", "com.apple.screencapture", "target", value])
        _ = runStatus("/usr/bin/killall", arguments: ["SystemUIServer"])
        return ok
    }

    private static func runCommand(_ launchPath: String, arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }

    private static func runStatus(_ launchPath: String, arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        process.standardOutput = Pipe()
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}
