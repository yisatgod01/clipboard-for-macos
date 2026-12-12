import Cocoa
import ServiceManagement

enum LoginItemService {
    private static let label = "com.yisatgod01.ClipboardForMacOS"
    private static let appBundleName = "Clipboard for macOS.app"

    private static var plistURL: URL {
        let launchAgents = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        return launchAgents.appendingPathComponent("\(label).plist")
    }

    static var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            if SMAppService.mainApp.status == .enabled {
                return true
            }
        }
        return FileManager.default.fileExists(atPath: plistURL.path)
    }

    /// Resolves a stable, non-translocated `.app` bundle path for LaunchAgent startup.
    static func resolvedAppBundlePath() -> String? {
        let fm = FileManager.default
        let currentBundle = Bundle.main.bundlePath
        let standardAppsPath = "/Applications/\(appBundleName)"
        let userAppsPath = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications/\(appBundleName)").path

        let isTranslocated = currentBundle.contains("/AppTranslocation/") ||
            currentBundle.hasPrefix("/private/var/folders/")

        if !isTranslocated, currentBundle.hasSuffix(".app"), fm.fileExists(atPath: currentBundle) {
            // If running from Downloads while already installed in /Applications, prefer /Applications
            if currentBundle.contains("/Downloads/"), fm.fileExists(atPath: standardAppsPath) {
                return standardAppsPath
            }
            return currentBundle
        }

        if fm.fileExists(atPath: standardAppsPath) {
            return standardAppsPath
        }
        if fm.fileExists(atPath: userAppsPath) {
            return userAppsPath
        }
        return nil
    }

    /// Re-writes the LaunchAgent plist on startup if enabled, repairing stale or translocated paths.
    static func refreshIfEnabled() {
        if #available(macOS 13.0, *) {
            // Migrate legacy LaunchAgent plist to SMAppService on macOS 13+
            if FileManager.default.fileExists(atPath: plistURL.path) {
                if SMAppService.mainApp.status != .enabled {
                    try? SMAppService.mainApp.register()
                }
                if SMAppService.mainApp.status == .enabled {
                    try? FileManager.default.removeItem(at: plistURL)
                }
            }
            return
        }

        if FileManager.default.fileExists(atPath: plistURL.path) {
            _ = writeLaunchAgentPlist()
        }
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        if #available(macOS 13.0, *) {
            if enabled {
                try? FileManager.default.removeItem(at: plistURL)
                do {
                    try SMAppService.mainApp.register()
                    if SMAppService.mainApp.status == .enabled {
                        return true
                    }
                } catch {
                    // Fallback to LaunchAgent plist if SMAppService registration fails
                }
                return writeLaunchAgentPlist()
            } else {
                try? SMAppService.mainApp.unregister()
                removeLaunchAgentPlist()
                return true
            }
        }

        if enabled {
            return writeLaunchAgentPlist()
        } else {
            removeLaunchAgentPlist()
            return true
        }
    }

    @discardableResult
    private static func writeLaunchAgentPlist() -> Bool {
        guard let bundlePath = resolvedAppBundlePath() else {
            return false
        }

        let fm = FileManager.default
        let dir = plistURL.deletingLastPathComponent()
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": ["/usr/bin/open", bundlePath],
            "RunAtLoad": true,
            "LimitLoadToSessionType": "Aqua",
            "ProcessType": "Interactive",
            "AssociatedBundleIdentifiers": [label]
        ]

        do {
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try data.write(to: plistURL, options: .atomic)
            try? fm.setAttributes([.posixPermissions: 0o644], ofItemAtPath: plistURL.path)
            return true
        } catch {
            return false
        }
    }

    private static func removeLaunchAgentPlist() {
        if FileManager.default.fileExists(atPath: plistURL.path) {
            try? FileManager.default.removeItem(at: plistURL)
        }
    }
}
