import Cocoa

enum AppMover {
    private static let appBundleName = "Clipboard for macOS.app"

    /// Checks whether the app is running from a DMG volume, Downloads, or AppTranslocation,
    /// and offers a one-click move to `/Applications`. Returns `true` if the app is relaunching
    /// from `/Applications` and the current instance should terminate.
    static func promptToMoveIfNeeded() -> Bool {
        let bundlePath = Bundle.main.bundlePath
        guard bundlePath.hasSuffix(".app") else { return false }

        // Already installed in /Applications or ~/Applications
        if isInApplicationsFolder(bundlePath) {
            return false
        }

        // Skip during local development builds
        if bundlePath.contains("/build/") || bundlePath.contains("/DerivedData/") {
            return false
        }

        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = L10n.t(
            "응용 프로그램(Applications) 폴더로 이동할까요?",
            "Move to Applications Folder?"
        )
        alert.informativeText = L10n.t(
            "현재 임시 위치(DMG 또는 다운로드 폴더)에서 실행 중입니다.\n응용 프로그램 폴더로 이동하면 재부팅 시 자동 실행과 설정이 안정적으로 유지됩니다.",
            "Clipboard for macOS is currently running from a temporary location (DMG or Downloads).\nMoving it to the Applications folder ensures Launch at Login and permissions work reliably."
        )
        alert.alertStyle = .informational
        alert.addButton(withTitle: L10n.t("응용 프로그램 폴더로 이동", "Move to Applications"))
        alert.addButton(withTitle: L10n.t("지금 위치에서 실행", "Do Not Move"))

        let response = alert.runModal()
        guard response == .alertFirstButtonReturn else {
            return false
        }

        return installAndRelaunch(from: bundlePath)
    }

    private static func isInApplicationsFolder(_ path: String) -> Bool {
        let userApps = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications").path
        return path.hasPrefix("/Applications/") || path.hasPrefix(userApps + "/")
    }

    private static func preferredDestinationPath() -> String {
        let fm = FileManager.default
        if fm.isWritableFile(atPath: "/Applications") {
            return "/Applications/\(appBundleName)"
        }
        let userAppsDir = fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
        try? fm.createDirectory(at: userAppsDir, withIntermediateDirectories: true)
        return userAppsDir.appendingPathComponent(appBundleName).path
    }

    private static func installAndRelaunch(from sourcePath: String) -> Bool {
        let fm = FileManager.default
        let destinationPath = preferredDestinationPath()

        do {
            // Terminate any older running instance at the destination before replacing
            if let bundleID = Bundle.main.bundleIdentifier {
                let currentPID = ProcessInfo.processInfo.processIdentifier
                for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                where app.processIdentifier != currentPID {
                    app.terminate()
                }
            }

            if fm.fileExists(atPath: destinationPath) {
                try fm.removeItem(atPath: destinationPath)
            }
            try fm.copyItem(atPath: sourcePath, toPath: destinationPath)

            // Launch the newly installed copy after a short delay so this process exits cleanly first
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", "sleep 0.5 && /usr/bin/open -n \"$1\"", "_", destinationPath]
            try process.run()

            return true
        } catch {
            let errAlert = NSAlert()
            errAlert.messageText = L10n.t("이동에 실패했습니다", "Could Not Move App")
            errAlert.informativeText = L10n.t(
                "Finder에서 직접 'Clipboard for macOS.app'을 '응용 프로그램' 폴더로 드래그해 주세요.\n(\(error.localizedDescription))",
                "Please drag 'Clipboard for macOS.app' into your Applications folder manually.\n(\(error.localizedDescription))"
            )
            errAlert.alertStyle = .warning
            errAlert.runModal()
            return false
        }
    }
}
