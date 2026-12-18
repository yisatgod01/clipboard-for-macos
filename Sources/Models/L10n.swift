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

enum AppLinks {
    static let buyMeACoffee = URL(string: "https://buymeacoffee.com/yisatgod01")!
}

enum AppInfo {
    static var versionString: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
        return "v\(short)"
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

    static var onboardingMenu: String { t("초기 설정 안내...", "Setup Guide...") }
    static var settingsMenu: String { t("설정...", "Settings...") }
    static var clearUnpinnedMenu: String { t("기록 비우기 (고정 항목 유지)", "Clear History (Keep Pinned)") }
    static var clearAllMenu: String { t("모든 기록 지우기", "Clear All History") }
    static var launchAtLoginMenu: String { t("로그인 시 자동 실행", "Launch at Login") }
    static var accessibilityMenu: String { t("손쉬운 사용 권한 설정...", "Accessibility Permissions...") }
    static var supportMenu: String { t("☕ 개발 후원하기 (Buy Me a Coffee)...", "☕ Buy Me a Coffee...") }
    static var quitMenu: String { t("Clipboard for macOS 종료", "Quit Clipboard for macOS") }

    static var searchPlaceholder: String { t("검색... (텍스트 / 이미지)", "Search... (Text / Image)") }
    static var selectSaveTooltip: String { t("원하는 스크린샷만 골라서 폴더에 저장", "Select screenshots to save to folder") }
    static var selectSaveButton: String { t("선택 저장", "Select") }
    static var selectSaveDone: String { t("취소", "Cancel") }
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
    static var selectModeHint: String {
        t("저장할 스크린샷을 클릭해 선택하세요", "Click screenshots to select for saving")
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
    static var saveTooltip: String { t("지정 폴더에 이미지 저장", "Save image to folder") }
    static var pinTooltip: String { t("고정 / 해제 (⌘P)", "Pin / Unpin (⌘P)") }
    static var deleteTooltip: String { t("삭제 (⌘⌫)", "Delete (⌘⌫)") }

    static var changeFolderButton: String { t("폴더 변경", "Folder") }
    static func saveSelectedButton(_ count: Int) -> String {
        t("선택한 \(count)장 저장", "Save \(count) Selected")
    }
    static func savedSingleToast(_ fileName: String) -> String {
        t("✓ 저장됨: \(fileName) (클릭해 열기)", "✓ Saved: \(fileName) (Click to open)")
    }
    static func savedMultipleToast(_ count: Int) -> String {
        t("✓ \(count)장 저장 완료! (클릭해 폴더 열기)", "✓ Saved \(count) screenshots! (Click to open)")
    }
    static var saveFailedToast: String {
        t("저장 실패 — 저장 폴더 권한을 확인하세요", "Save failed — check folder permissions")
    }
    static var chooseFolderPrompt: String {
        t("스크린샷을 저장할 폴더를 선택하세요", "Choose folder to save screenshots")
    }
    static var chooseFolderAction: String { t("이 폴더 사용", "Select Folder") }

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
    static var saveFolderLabel: String { t("스샷 저장 폴더", "Save Folder") }
    static var chooseFolderButton: String { t("폴더 선택...", "Choose...") }
    static var openFolderButton: String { t("열기", "Open") }
    static var autoShowImageCheckbox: String {
        t("스크린샷/이미지 복사 시 자동으로 팝업 띄우기", "Auto-show popup when a screenshot/image is copied")
    }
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
    static var macOSScreenshotStatusClipboard: String {
        t("macOS 기본 스샷 저장: 클립보드 ✓", "macOS Screenshot Target: Clipboard ✓")
    }
    static var macOSScreenshotStatusFile: String {
        t("macOS 기본 스샷 저장: 파일 (변경 권장)", "macOS Screenshot Target: File (Change recommended)")
    }
    static var switchToClipboardButton: String { t("클립보드로 변경", "Set to Clipboard") }
    static var restoreToFileButton: String { t("파일 저장으로 복원", "Restore File Save") }
    static var openSetupGuideButton: String { t("초기 설정 안내 보기", "Open Setup Guide") }
    static var supportButton: String { t("☕ 개발 후원하기", "☕ Buy Me a Coffee") }
    static var supportHint: String {
        t(
            "100% 무료 오픈소스 · Apple 공증(연 $99) 후원 목표",
            "Free & open-source · Supporting Apple Notarization ($99/yr)"
        )
    }
    static var versionLabel: String { t("버전 \(AppInfo.versionString)", "Version \(AppInfo.versionString)") }
    static var versionMenu: String { "Clipboard for macOS \(AppInfo.versionString)" }

    static func popupPositionName(_ pos: PopupPosition) -> String {
        switch pos {
        case .bottomRight: return t("우측 하단 (기본)", "Bottom Right (Default)")
        case .cursor: return t("마우스 커서 근처", "Near Mouse Cursor")
        case .center: return t("화면 중앙", "Screen Center")
        }
    }

    // Onboarding Window
    static var onboardingTitle: String {
        t("Clipboard for macOS 초기 설정 안내", "Welcome to Clipboard for macOS")
    }
    static var onboardingHeading: String {
        t("시작하기 전에 macOS 스크린샷 옵션을 확인하세요!", "One Quick Setup for macOS Screenshots")
    }
    static var onboardingSubtitle: String {
        t(
            "macOS는 기본적으로 스크린샷(⌘⇧3, ⌘⇧4)을 데스크톱 파일로만 저장하며 클립보드에 넣지 않습니다.\n아래 설정을 켜면 스샷을 찍자마자 우측에 클립보드 창이 뜨고, 원하는 스샷만 골라 폴더에 저장할 수 있습니다.",
            "By default, macOS saves screenshots (⌘⇧3, ⌘⇧4) as Desktop files without copying them to the clipboard.\nEnable clipboard saving below so screenshots pop up automatically and you can save only the ones you want."
        )
    }
    static var onboardingStep1Title: String {
        t("1. macOS 기본 스크린샷을 '클립보드'로 변경 (필수 권장)", "1. Set macOS Screenshots to 'Clipboard' (Recommended)")
    }
    static var onboardingStep1Desc: String {
        t(
            "아래 버튼을 누르면 ⌘⇧3 / ⌘⇧4 스샷이 바로 클립보드로 들어오도록 자동 설정됩니다.\n(수동 설정 방법: ⌘⇧5 → 옵션 → 저장 위치 '클립보드' 선택)",
            "Click below to automatically route ⌘⇧3 / ⌘⇧4 screenshots straight to the clipboard.\n(Manual method: press ⌘⇧5 → Options → Save to Clipboard)"
        )
    }
    static var onboardingStep2Title: String {
        t("2. 원하는 스샷을 저장할 기본 폴더 지정", "2. Choose Folder for Saved Screenshots")
    }
    static var onboardingStep2Desc: String {
        t(
            "팝업에서 원하는 스샷만 골라 저장할 때 쓰이는 폴더입니다. (언제든 변경 가능)",
            "Selected screenshots from the popup will be saved to this folder. (Changeable anytime)"
        )
    }
    static var onboardingStep3Title: String {
        t("3. 선택 즉시 자동 붙여넣기 권한 (권장)", "3. Accessibility Permission for Auto-Paste (Recommended)")
    }
    static var onboardingStep3Desc: String {
        t(
            "클립보드 항목을 클릭했을 때 바로 붙여넣기(⌘V)하려면 손쉬운 사용 권한이 필요합니다.",
            "Grant Accessibility access so clicking an item immediately pastes into your active app."
        )
    }
    static var onboardingStartButton: String {
        t("설정 완료 · 시작하기", "Done · Get Started")
    }
}
