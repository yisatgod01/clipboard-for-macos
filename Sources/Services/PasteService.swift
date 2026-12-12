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

        if let app = previousApp, !app.isTerminated {
            if #available(macOS 14.0, *) {
                app.activate(options: [])
            } else {
                app.activate(options: [.activateIgnoringOtherApps])
            }
        }

        guard AppSettings.shared.autoPaste else { return }
        guard isAccessibilityTrusted(prompt: false) else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            sendCommandV()
        }
    }

    private static func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKeyCode = CGKeyCode(kVK_ANSI_V)

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false) else {
            return
        }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand

        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
}
