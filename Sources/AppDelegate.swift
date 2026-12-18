import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var openMenuItem: NSMenuItem?
    private var onboardingMenuItem: NSMenuItem?
    private var prefsMenuItem: NSMenuItem?
    private var clearUnpinnedMenuItem: NSMenuItem?
    private var clearAllMenuItem: NSMenuItem?
    private var launchAtLoginMenuItem: NSMenuItem?
    private var accessibilityMenuItem: NSMenuItem?
    private var supportMenuItem: NSMenuItem?
    private var versionMenuItem: NSMenuItem?
    private var quitMenuItem: NSMenuItem?

    private let store = ClipboardStore()
    private let hotKeyManager = HotKeyManager()
    private lazy var popupController = ClipboardPopupController(store: store)
    private lazy var preferencesController = PreferencesWindowController()
    private lazy var onboardingController = OnboardingWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if AppMover.promptToMoveIfNeeded() {
            NSApp.terminate(nil)
            return
        }

        if isAnotherInstanceRunning() {
            NSApp.terminate(nil)
            return
        }

        setupEditMenu()
        setupStatusItem()
        setupControllers()
        setupHotKey()
        store.startMonitoring()
        LoginItemService.refreshIfEnabled()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChanged),
            name: AppSettings.didChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleImageCaptured),
            name: ClipboardStore.didCaptureImageNotification,
            object: nil
        )

        // Show first-run setup guide explaining macOS screenshot clipboard setting
        if !AppSettings.shared.hasCompletedOnboarding {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.onboardingController.showOnboarding()
            }
        }
    }

    private func isAnotherInstanceRunning() -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier else { return false }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        let currentPID = ProcessInfo.processInfo.processIdentifier
        return running.contains(where: { $0.processIdentifier != currentPID })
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
            button.toolTip = L10n.appTooltip
        }

        let menu = NSMenu()

        let openItem = NSMenuItem(title: "", action: #selector(togglePopup), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)
        self.openMenuItem = openItem

        menu.addItem(NSMenuItem.separator())

        let guideItem = NSMenuItem(title: "", action: #selector(openOnboarding), keyEquivalent: "")
        guideItem.target = self
        menu.addItem(guideItem)
        self.onboardingMenuItem = guideItem

        let prefsItem = NSMenuItem(title: "", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)
        self.prefsMenuItem = prefsItem

        let clearItem = NSMenuItem(title: "", action: #selector(clearUnpinnedHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)
        self.clearUnpinnedMenuItem = clearItem

        let clearAllItem = NSMenuItem(title: "", action: #selector(clearAllHistory), keyEquivalent: "")
        clearAllItem.target = self
        menu.addItem(clearAllItem)
        self.clearAllMenuItem = clearAllItem

        menu.addItem(NSMenuItem.separator())

        let loginItem = NSMenuItem(title: "", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItem.target = self
        menu.addItem(loginItem)
        self.launchAtLoginMenuItem = loginItem

        let accessItem = NSMenuItem(title: "", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessItem.target = self
        menu.addItem(accessItem)
        self.accessibilityMenuItem = accessItem

        menu.addItem(NSMenuItem.separator())

        let supportItem = NSMenuItem(title: "", action: #selector(openBuyMeACoffee), keyEquivalent: "")
        supportItem.target = self
        menu.addItem(supportItem)
        self.supportMenuItem = supportItem

        let versionItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        versionItem.isEnabled = false
        menu.addItem(versionItem)
        self.versionMenuItem = versionItem

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        self.quitMenuItem = quitItem

        statusItem.menu = menu
        updateMenuLabels()
    }

    private func setupControllers() {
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

        preferencesController.onOpenSetupGuide = { [weak self] in
            self?.openOnboarding()
        }
    }

    private func setupHotKey() {
        hotKeyManager.onHotKeyPressed = { [weak self] in
            self?.popupController.toggle()
        }
        hotKeyManager.register(AppSettings.shared.hotKey)
    }

    private func updateMenuLabels() {
        statusItem.button?.toolTip = L10n.appTooltip
        openMenuItem?.title = L10n.openClipboard(AppSettings.shared.hotKey.displayString)
        onboardingMenuItem?.title = L10n.onboardingMenu
        prefsMenuItem?.title = L10n.settingsMenu
        clearUnpinnedMenuItem?.title = L10n.clearUnpinnedMenu
        clearAllMenuItem?.title = L10n.clearAllMenu
        launchAtLoginMenuItem?.title = L10n.launchAtLoginMenu
        launchAtLoginMenuItem?.state = LoginItemService.isEnabled ? .on : .off
        accessibilityMenuItem?.title = L10n.accessibilityMenu
        supportMenuItem?.title = L10n.supportMenu
        versionMenuItem?.title = L10n.versionMenu
        quitMenuItem?.title = L10n.quitMenu
    }

    @objc private func handleSettingsChanged() {
        updateMenuLabels()
    }

    @objc private func handleImageCaptured() {
        guard AppSettings.shared.autoShowOnImage else { return }
        DispatchQueue.main.async { [weak self] in
            self?.popupController.show(focusSearch: false)
        }
    }

    @objc private func togglePopup() {
        popupController.toggle()
    }

    @objc private func openOnboarding() {
        onboardingController.showOnboarding()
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

    @objc private func openBuyMeACoffee() {
        NSWorkspace.shared.open(AppLinks.buyMeACoffee)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
