import Foundation

enum AppLanguage: String, CaseIterable {
    case korean = "ko"
    case english = "en"

    var displayName: String {
        switch self {
        case .korean: return "한국어"
        case .english: return "English"
        }
    }

    static var systemDefault: AppLanguage {
        if let first = Locale.preferredLanguages.first, first.lowercased().hasPrefix("ko") {
            return .korean
        }
        return .english
    }
}

enum L10n {
    private static var lang: AppLanguage { AppSettings.shared.language }

    static func t(_ ko: String, _ en: String) -> String {
        lang == .korean ? ko : en
    }

    static var appTooltip: String {
        t("Clipboard for macOS — 클립보드 기록", "Clipboard for macOS — Clipboard History")
    }

    static func openClipboard(_ shortcut: String) -> String {
        t("클립보드 열기 (\(shortcut))", "Open Clipboard (\(shortcut))")
    }

    static var settingsMenu: String { t("설정...", "Settings...") }
    static var clearUnpinnedMenu: String { t("기록 비우기 (고정 항목 유지)", "Clear History (Keep Pinned)") }
    static var clearAllMenu: String { t("모든 기록 지우기", "Clear All History") }
    static var launchAtLoginMenu: String { t("로그인 시 자동 실행", "Launch at Login") }
    static var accessibilityMenu: String { t("손쉬운 사용 권한 설정...", "Accessibility Permissions...") }
    static var quitMenu: String { t("Clipboard for macOS 종료", "Quit Clipboard for macOS") }

    static var searchPlaceholder: String { t("검색... (텍스트 / 이미지)", "Search... (Text / Image)") }
    static var clearTooltip: String { t("고정되지 않은 기록 모두 지우기", "Clear unpinned history") }
    static var clearFallback: String { t("비우기", "Clear") }
    static var settingsTooltip: String { t("Clipboard for macOS 설정", "Clipboard for macOS Settings") }
    static var settingsFallback: String { t("설정", "Settings") }
    static var accessBannerText: String {
        t("자동 붙여넣기를 위해 손쉬운 사용 권한이 필요합니다", "Accessibility permission required for auto-paste")
    }
    static var openPermissionButton: String { t("권한 열기", "Grant") }
    static var emptyStateText: String {
        t(
            "복사한 텍스트나 스크린샷이\n여기에 표시됩니다\n\n팁: ⌘⇧5 → 옵션 → 클립보드",
            "Copied text and screenshots\nwill appear here\n\nTip: ⌘⇧5 → Options → Clipboard"
        )
    }
    static var footerHint: String {
        t("클릭 / ↵ 붙여넣기 · ⌘1~9 빠른 입력 · Esc 닫기", "Click / ↵ Paste · ⌘1-9 Quick · Esc Close")
    }
    static func itemCount(_ count: Int) -> String {
        t("\(count)개", "\(count) items")
    }

    static var emptyTextPreview: String { t("(공백 텍스트)", "(Empty text)") }
    static var screenshotPreview: String { t("스크린샷 / 이미지", "Screenshot / Image") }
    static func imageDimensions(_ w: Int, _ h: Int) -> String {
        t("이미지 · \(w) × \(h)", "Image · \(w) × \(h)")
    }
    static var pinnedPrefix: String { t("고정됨 · ", "Pinned · ") }
    static var pinTooltip: String { t("고정 / 해제 (⌘P)", "Pin / Unpin (⌘P)") }
    static var deleteTooltip: String { t("삭제 (⌘⌫)", "Delete (⌘⌫)") }

    static func relativeTime(seconds: Int) -> String {
        if seconds < 10 {
            return t("방금", "Just now")
        } else if seconds < 60 {
            return t("\(seconds)초 전", "\(seconds)s ago")
        } else if seconds < 3600 {
            return t("\(seconds / 60)분 전", "\(seconds / 60)m ago")
        } else if seconds < 86400 {
            return t("\(seconds / 3600)시간 전", "\(seconds / 3600)h ago")
        } else {
            return t("\(seconds / 86400)일 전", "\(seconds / 86400)d ago")
        }
    }

    // Preferences
    static var prefsTitle: String { t("Clipboard for macOS 설정", "Clipboard for macOS Settings") }
    static var languageLabel: String { t("언어 / Language", "Language / 언어") }
    static var shortcutLabel: String { t("호출 단축키", "Shortcut") }
    static var resetDefaultButton: String { t("기본값", "Default") }
    static var shortcutHint: String {
        t(
            "단축키 박스를 클릭한 뒤 원하는 조합(예: ⌘⇧V, ⌥⇧V, ⌃⇧V)을 누르세요.",
            "Click the box and press your shortcut (e.g., ⌘⇧V, ⌥⇧V, ⌃⇧V)."
        )
    }
    static var recordingPrompt: String {
        t("원하는 단축키를 누르세요 (Esc 취소)", "Press new shortcut (Esc to cancel)")
    }
    static var positionLabel: String { t("팝업 위치", "Popup Position") }
    static var maxItemsLabel: String { t("최대 저장 개수", "History Limit") }
    static var autoPasteCheckbox: String {
        t("항목 선택 시 바로 붙여넣기 (Cmd+V 자동 입력)", "Auto-paste on select (simulate Cmd+V)")
    }
    static var launchAtLoginCheckbox: String {
        t("맥북 로그인 시 자동으로 Clipboard for macOS 실행", "Launch Clipboard for macOS at login")
    }
    static var accessGranted: String { t("손쉬운 사용 권한: 허용됨 ✓", "Accessibility: Granted ✓") }
    static var accessNeeded: String { t("손쉬운 사용 권한: 필요함", "Accessibility: Required") }
    static var openAccessButton: String { t("손쉬운 사용 설정 열기", "Open Accessibility") }
    static var refreshButton: String { t("새로고침", "Refresh") }
    static var screenshotTip: String {
        t(
            "💡 스크린샷 여러 장을 클립보드에 바로 저장하려면:\n⌘⇧5 → 옵션 → 저장 위치를 '클립보드'로 바꾸거나, ⌃⌘⇧4 로 캡처하세요.",
            "💡 To save multiple screenshots directly to clipboard:\nPress ⌘⇧5 → Options → Save to Clipboard, or capture with ⌃⌘⇧4."
        )
    }

    static func popupPositionName(_ pos: PopupPosition) -> String {
        switch pos {
        case .bottomRight: return t("우측 하단 (기본)", "Bottom Right (Default)")
        case .cursor: return t("마우스 커서 근처", "Near Mouse Cursor")
        case .center: return t("화면 중앙", "Screen Center")
        }
    }
}
