import Cocoa
import ApplicationServices
import Carbon.HIToolbox

enum PasteService {
    static func isAccessibilityTrusted(prompt: Bool = false) -> Bool {
        let options = ["AXTrustedCheckOptionPrompt": prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func paste(
        item: ClipboardItem,
        into previousApp: NSRunningApplication?,
        store: ClipboardStore
    ) {
        store.writeToPasteboard(item)

        // When using a non-activating panel, NSApp is never activated and the user's
        // exact target window stays active the whole time. Calling app.activate() in
        // that state can raise a different window (e.g., another browser window).
        // Only hand focus back if our app somehow became active (e.g., from Settings).
        let needsDeactivate = NSApp.isActive
        if needsDeactivate {
            NSApp.hide(nil)
        }

        guard AppSettings.shared.autoPaste else { return }
        guard isAccessibilityTrusted(prompt: false) else { return }

        let delay: TimeInterval = needsDeactivate ? 0.14 : 0.08
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            sendCommandV()
        }
    }

    private static func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        // Prevent lingering modifier keys (e.g. Shift from Cmd+Shift+V) from altering Cmd+V.
        source?.setLocalEventsFilterDuringSuppressionState(
            [.permitLocalMouseEvents, .permitSystemDefinedEvents],
            state: .eventSuppressionStateSuppressionInterval
        )

        let vKeyCode = CGKeyCode(kVK_ANSI_V)
        // Include left-Command device flag (0x000008) for Chromium / Electron / web apps.
        let cmdFlag = CGEventFlags(rawValue: CGEventFlags.maskCommand.rawValue | 0x000008)

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false) else {
            return
        }

        keyDown.flags = cmdFlag
        keyUp.flags = cmdFlag

        keyDown.post(tap: .cgSessionEventTap)
        keyUp.post(tap: .cgSessionEventTap)
    }
}
