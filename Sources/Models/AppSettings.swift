import Cocoa
import Carbon.HIToolbox

enum PopupPosition: String, CaseIterable {
    case bottomRight
    case cursor
    case center

    var displayName: String {
        L10n.popupPositionName(self)
    }
}

struct HotKeyConfig: Equatable {
    var keyCode: UInt32
    var carbonModifiers: UInt32

    /// Default shortcut: Command + Shift + V (⌘⇧V)
    static let defaultShortcut = HotKeyConfig(
        keyCode: UInt32(kVK_ANSI_V),
        carbonModifiers: UInt32(cmdKey | shiftKey)
    )

    var displayString: String {
        var parts = ""
        if (carbonModifiers & UInt32(controlKey)) != 0 { parts += "⌃" }
        if (carbonModifiers & UInt32(optionKey)) != 0 { parts += "⌥" }
        if (carbonModifiers & UInt32(shiftKey)) != 0 { parts += "⇧" }
        if (carbonModifiers & UInt32(cmdKey)) != 0 { parts += "⌘" }
        parts += KeyCodeMapper.symbol(for: keyCode)
        return parts
    }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var result: UInt32 = 0
        if flags.contains(.command) { result |= UInt32(cmdKey) }
        if flags.contains(.option) { result |= UInt32(optionKey) }
        if flags.contains(.shift) { result |= UInt32(shiftKey) }
        if flags.contains(.control) { result |= UInt32(controlKey) }
        return result
    }
}

enum KeyCodeMapper {
    static func symbol(for keyCode: UInt32) -> String {
        let map: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D",
            kVK_ANSI_E: "E", kVK_ANSI_F: "F", kVK_ANSI_G: "G", kVK_ANSI_H: "H",
            kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
            kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P",
            kVK_ANSI_Q: "Q", kVK_ANSI_R: "R", kVK_ANSI_S: "S", kVK_ANSI_T: "T",
            kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
            kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z",
            kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3",
            kVK_ANSI_4: "4", kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7",
            kVK_ANSI_8: "8", kVK_ANSI_9: "9",
            kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=",
            kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]",
            kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'",
            kVK_ANSI_Comma: ",", kVK_ANSI_Period: ".", kVK_ANSI_Slash: "/",
            kVK_ANSI_Backslash: "\\", kVK_ANSI_Grave: "`",
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥",
            kVK_Delete: "⌫", kVK_Escape: "⎋",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
            kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
            kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12"
        ]
        return map[Int(keyCode)] ?? "Key(\(keyCode))"
    }
}

final class AppSettings {
    static let shared = AppSettings()

    static let didChangeNotification = Notification.Name("ClipboardForMacOS.AppSettingsDidChange")

    private enum Keys {
        static let hotKeyCode = "hotKeyCode"
        static let hotKeyModifiers = "hotKeyModifiers"
        static let popupPosition = "popupPosition"
        static let autoPaste = "autoPaste"
        static let autoShowOnImage = "autoShowOnImage"
        static let maxItems = "maxItems"
        static let language = "language"
        static let screenshotSaveFolderPath = "screenshotSaveFolderPath"
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
    }

    private let defaults = UserDefaults.standard

    static var defaultSaveFolderPath: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop", isDirectory: true)
            .path
    }

    private init() {
        defaults.register(defaults: [
            Keys.hotKeyCode: Int(HotKeyConfig.defaultShortcut.keyCode),
            Keys.hotKeyModifiers: Int(HotKeyConfig.defaultShortcut.carbonModifiers),
            Keys.popupPosition: PopupPosition.bottomRight.rawValue,
            Keys.autoPaste: true,
            Keys.autoShowOnImage: true,
            Keys.maxItems: 50,
            Keys.language: AppLanguage.systemDefault.rawValue,
            Keys.screenshotSaveFolderPath: AppSettings.defaultSaveFolderPath,
            Keys.hasCompletedOnboarding: false
        ])
    }

    var hotKey: HotKeyConfig {
        get {
            let code = UInt32(defaults.integer(forKey: Keys.hotKeyCode))
            let mods = UInt32(defaults.integer(forKey: Keys.hotKeyModifiers))
            if mods == 0 {
                return .defaultShortcut
            }
            return HotKeyConfig(keyCode: code, carbonModifiers: mods)
        }
        set {
            defaults.set(Int(newValue.keyCode), forKey: Keys.hotKeyCode)
            defaults.set(Int(newValue.carbonModifiers), forKey: Keys.hotKeyModifiers)
            notifyChanged()
        }
    }

    var popupPosition: PopupPosition {
        get {
            let raw = defaults.string(forKey: Keys.popupPosition) ?? PopupPosition.bottomRight.rawValue
            return PopupPosition(rawValue: raw) ?? .bottomRight
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.popupPosition)
            notifyChanged()
        }
    }

    var autoPaste: Bool {
        get { defaults.bool(forKey: Keys.autoPaste) }
        set {
            defaults.set(newValue, forKey: Keys.autoPaste)
            notifyChanged()
        }
    }

    var autoShowOnImage: Bool {
        get { defaults.bool(forKey: Keys.autoShowOnImage) }
        set {
            defaults.set(newValue, forKey: Keys.autoShowOnImage)
            notifyChanged()
        }
    }

    var maxItems: Int {
        get {
            let value = defaults.integer(forKey: Keys.maxItems)
            return max(10, min(500, value == 0 ? 50 : value))
        }
        set {
            defaults.set(max(10, min(500, newValue)), forKey: Keys.maxItems)
            notifyChanged()
        }
    }

    var language: AppLanguage {
        get {
            let raw = defaults.string(forKey: Keys.language) ?? AppLanguage.systemDefault.rawValue
            return AppLanguage(rawValue: raw) ?? .systemDefault
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.language)
            notifyChanged()
        }
    }

    var screenshotSaveFolderPath: String {
        get {
            let path = defaults.string(forKey: Keys.screenshotSaveFolderPath) ?? AppSettings.defaultSaveFolderPath
            return path.isEmpty ? AppSettings.defaultSaveFolderPath : path
        }
        set {
            defaults.set(newValue, forKey: Keys.screenshotSaveFolderPath)
            notifyChanged()
        }
    }

    var screenshotSaveFolderURL: URL {
        URL(fileURLWithPath: screenshotSaveFolderPath, isDirectory: true)
    }

    var screenshotSaveFolderDisplayName: String {
        (screenshotSaveFolderPath as NSString).abbreviatingWithTildeInPath
    }

    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }

    private func notifyChanged() {
        NotificationCenter.default.post(name: AppSettings.didChangeNotification, object: self)
    }
}
