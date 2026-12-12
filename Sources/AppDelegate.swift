import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var openMenuItem: NSMenuItem?
    private var launchAtLoginMenuItem: NSMenuItem?

    private let store = ClipboardStore()
    private let hotKeyManager = HotKeyManager()
    private lazy var popupController = ClipboardPopupController(store: store)
    private lazy var preferencesController = PreferencesWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupEditMenu()
        setupStatusItem()
        setupPopupAndPreferences()
        setupHotKey()
        store.startMonitoring()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChanged),
            name: AppSettings.didChangeNotification,
            object: nil
        )
    }

    private func setupEditMenu() {
        let mainMenu = NSMenu()
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)

        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.unregister()
        store.stopMonitoring()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = IconFactory.menuBarIcon()
            button.toolTip = "Clipboard for macOS — 클립보드 기록"
        }

        let menu = NSMenu()

        let openItem = NSMenuItem(title: openMenuTitle(), action: #selector(togglePopup), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)
        self.openMenuItem = openItem

        menu.addItem(NSMenuItem.separator())

        let prefsItem = NSMenuItem(title: "설정...", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)

        let clearItem = NSMenuItem(title: "기록 비우기 (고정 항목 유지)", action: #selector(clearUnpinnedHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)

        let clearAllItem = NSMenuItem(title: "모든 기록 지우기", action: #selector(clearAllHistory), keyEquivalent: "")
        clearAllItem.target = self
        menu.addItem(clearAllItem)

        menu.addItem(NSMenuItem.separator())

        let loginItem = NSMenuItem(title: "로그인 시 자동 실행", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = LoginItemService.isEnabled ? .on : .off
        menu.addItem(loginItem)
        self.launchAtLoginMenuItem = loginItem

        let accessItem = NSMenuItem(title: "손쉬운 사용 권한 설정...", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessItem.target = self
        menu.addItem(accessItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Clipboard for macOS 종료", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func setupPopupAndPreferences() {
        popupController.onOpenSettings = { [weak self] in
            self?.openPreferences()
        }

        preferencesController.onHotKeyChanged = { [weak self] config in
            self?.hotKeyManager.register(config)
            self?.updateMenuLabels()
        }

        preferencesController.onRecordingStateChanged = { [weak self] isRecording in
            if isRecording {
                self?.hotKeyManager.unregister()
            } else {
                self?.hotKeyManager.register(AppSettings.shared.hotKey)
            }
        }
    }

    private func setupHotKey() {
        hotKeyManager.onHotKeyPressed = { [weak self] in
            self?.popupController.toggle()
        }
        hotKeyManager.register(AppSettings.shared.hotKey)
    }

    private func openMenuTitle() -> String {
        "클립보드 열기 (\(AppSettings.shared.hotKey.displayString))"
    }

    private func updateMenuLabels() {
        openMenuItem?.title = openMenuTitle()
        launchAtLoginMenuItem?.state = LoginItemService.isEnabled ? .on : .off
    }

    @objc private func handleSettingsChanged() {
        updateMenuLabels()
    }

    @objc private func togglePopup() {
        popupController.toggle()
    }

    @objc private func openPreferences() {
        preferencesController.showPreferences()
    }

    @objc private func clearUnpinnedHistory() {
        store.clearHistory(keepPinned: true)
    }

    @objc private func clearAllHistory() {
        store.clearHistory(keepPinned: false)
    }

    @objc private func toggleLaunchAtLogin() {
        let next = !LoginItemService.isEnabled
        LoginItemService.setEnabled(next)
        updateMenuLabels()
    }

    @objc private func openAccessibilitySettings() {
        PasteService.openAccessibilitySettings()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
