import Cocoa

final class PreferencesWindowController: NSWindowController, NSWindowDelegate {
    private let languageControl = NSSegmentedControl()
    private let shortcutRecorder = ShortcutRecorderView()
    private let positionPopup = NSPopUpButton()
    private let maxItemsPopup = NSPopUpButton()
    private let saveFolderPathLabel = NSTextField(labelWithString: "")
    private let chooseFolderButton = NSButton(title: "", target: nil, action: nil)
    private let openFolderButton = NSButton(title: "", target: nil, action: nil)
    private let autoShowImageCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let autoPasteCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let accessibilityStatusLabel = NSTextField(labelWithString: "")
    private let macOSScreenshotStatusLabel = NSTextField(labelWithString: "")
    private let toggleScreenshotTargetButton = NSButton(title: "", target: nil, action: nil)
    private let openGuideButton = NSButton(title: "", target: nil, action: nil)
    private let supportButton = NSButton(title: "", target: nil, action: nil)
    private let versionLabel = NSTextField(labelWithString: "")
    private let supportHintLabel = NSTextField(labelWithString: "")

    private let languageRowLabel = NSTextField(labelWithString: "")
    private let shortcutRowLabel = NSTextField(labelWithString: "")
    private let resetButton = NSButton(title: "", target: nil, action: nil)
    private let shortcutHint = NSTextField(labelWithString: "")
    private let positionRowLabel = NSTextField(labelWithString: "")
    private let maxRowLabel = NSTextField(labelWithString: "")
    private let saveFolderRowLabel = NSTextField(labelWithString: "")
    private let openAccessButton = NSButton(title: "", target: nil, action: nil)
    private let refreshButton = NSButton(title: "", target: nil, action: nil)

    var onHotKeyChanged: ((HotKeyConfig) -> Void)?
    var onRecordingStateChanged: ((Bool) -> Void)?
    var onOpenSetupGuide: (() -> Void)?

    private let maxItemChoices = [30, 50, 100, 200]

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 495, height: 496),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.prefsTitle
        window.center()
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        buildUI()
        syncFromSettings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -22)
        ])

        // 0. Language toggle (한국어 / English)
        let languageRow = makeLabeledRow(label: languageRowLabel)
        languageControl.segmentCount = AppLanguage.allCases.count
        for (idx, lang) in AppLanguage.allCases.enumerated() {
            languageControl.setLabel(lang.displayName, forSegment: idx)
            languageControl.setWidth(95, forSegment: idx)
        }
        languageControl.segmentStyle = .rounded
        languageControl.target = self
        languageControl.action = #selector(languageChanged)
        languageRow.addArrangedSubview(languageControl)
        stack.addArrangedSubview(languageRow)

        // 1. Shortcut row
        let shortcutRow = makeLabeledRow(label: shortcutRowLabel)
        shortcutRecorder.translatesAutoresizingMaskIntoConstraints = false
        shortcutRecorder.widthAnchor.constraint(equalToConstant: 215).isActive = true
        shortcutRecorder.heightAnchor.constraint(equalToConstant: 28).isActive = true
        shortcutRecorder.onChange = { [weak self] config in
            AppSettings.shared.hotKey = config
            self?.onHotKeyChanged?(config)
        }
        shortcutRecorder.onRecordingStateChanged = { [weak self] recording in
            self?.onRecordingStateChanged?(recording)
        }

        resetButton.target = self
        resetButton.action = #selector(resetShortcutClicked)
        resetButton.bezelStyle = .rounded
        resetButton.controlSize = .regular

        shortcutRow.addArrangedSubview(shortcutRecorder)
        shortcutRow.addArrangedSubview(resetButton)
        stack.addArrangedSubview(shortcutRow)

        shortcutHint.font = NSFont.systemFont(ofSize: 11)
        shortcutHint.textColor = .secondaryLabelColor
        stack.addArrangedSubview(shortcutHint)

        // 2. Popup position row
        let positionRow = makeLabeledRow(label: positionRowLabel)
        positionPopup.target = self
        positionPopup.action = #selector(positionChanged)
        positionPopup.widthAnchor.constraint(equalToConstant: 215).isActive = true
        positionRow.addArrangedSubview(positionPopup)
        stack.addArrangedSubview(positionRow)

        // 3. Max items row
        let maxRow = makeLabeledRow(label: maxRowLabel)
        maxItemsPopup.target = self
        maxItemsPopup.action = #selector(maxItemsChanged)
        maxItemsPopup.widthAnchor.constraint(equalToConstant: 120).isActive = true
        maxRow.addArrangedSubview(maxItemsPopup)
        stack.addArrangedSubview(maxRow)

        // 4. Screenshot Save Folder row
        let folderRow = makeLabeledRow(label: saveFolderRowLabel)
        saveFolderPathLabel.font = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)
        saveFolderPathLabel.textColor = .secondaryLabelColor
        saveFolderPathLabel.lineBreakMode = .byTruncatingMiddle
        saveFolderPathLabel.translatesAutoresizingMaskIntoConstraints = false
        saveFolderPathLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 180).isActive = true

        chooseFolderButton.target = self
        chooseFolderButton.action = #selector(chooseFolderClicked)
        chooseFolderButton.bezelStyle = .rounded
        chooseFolderButton.controlSize = .small

        openFolderButton.target = self
        openFolderButton.action = #selector(openFolderClicked)
        openFolderButton.bezelStyle = .rounded
        openFolderButton.controlSize = .small

        folderRow.addArrangedSubview(saveFolderPathLabel)
        folderRow.addArrangedSubview(chooseFolderButton)
        folderRow.addArrangedSubview(openFolderButton)
        stack.addArrangedSubview(folderRow)

        // Divider
        let divider1 = NSBox()
        divider1.boxType = .separator
        divider1.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(divider1)
        divider1.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        // 5. Auto-show on image + Auto-paste + Login
        autoShowImageCheckbox.target = self
        autoShowImageCheckbox.action = #selector(autoShowImageChanged)
        stack.addArrangedSubview(autoShowImageCheckbox)

        autoPasteCheckbox.target = self
        autoPasteCheckbox.action = #selector(autoPasteChanged)
        stack.addArrangedSubview(autoPasteCheckbox)

        let accessRow = NSStackView()
        accessRow.orientation = .horizontal
        accessRow.alignment = .centerY
        accessRow.spacing = 8

        accessibilityStatusLabel.font = NSFont.systemFont(ofSize: 11.5)
        openAccessButton.target = self
        openAccessButton.action = #selector(openAccessibilityClicked)
        openAccessButton.bezelStyle = .rounded
        openAccessButton.controlSize = .small

        refreshButton.target = self
        refreshButton.action = #selector(refreshStatusClicked)
        refreshButton.bezelStyle = .rounded
        refreshButton.controlSize = .small

        accessRow.addArrangedSubview(accessibilityStatusLabel)
        accessRow.addArrangedSubview(openAccessButton)
        accessRow.addArrangedSubview(refreshButton)
        stack.addArrangedSubview(accessRow)

        launchAtLoginCheckbox.target = self
        launchAtLoginCheckbox.action = #selector(launchAtLoginChanged)
        stack.addArrangedSubview(launchAtLoginCheckbox)

        // Divider
        let divider2 = NSBox()
        divider2.boxType = .separator
        divider2.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(divider2)
        divider2.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        // 6. macOS Screenshot target status + Setup Guide button
        let sysScreenshotRow = NSStackView()
        sysScreenshotRow.orientation = .horizontal
        sysScreenshotRow.alignment = .centerY
        sysScreenshotRow.spacing = 8

        macOSScreenshotStatusLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        toggleScreenshotTargetButton.target = self
        toggleScreenshotTargetButton.action = #selector(toggleScreenshotTargetClicked)
        toggleScreenshotTargetButton.bezelStyle = .rounded
        toggleScreenshotTargetButton.controlSize = .small

        openGuideButton.target = self
        openGuideButton.action = #selector(openGuideClicked)
        openGuideButton.bezelStyle = .rounded
        openGuideButton.controlSize = .small

        let bottomActionRow = NSStackView()
        bottomActionRow.orientation = .horizontal
        bottomActionRow.alignment = .centerY
        bottomActionRow.spacing = 8
        bottomActionRow.translatesAutoresizingMaskIntoConstraints = false

        supportButton.target = self
        supportButton.action = #selector(openSupportClicked)
        supportButton.bezelStyle = .rounded
        supportButton.controlSize = .small

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        versionLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.alignment = .right

        bottomActionRow.addArrangedSubview(openGuideButton)
        bottomActionRow.addArrangedSubview(supportButton)
        bottomActionRow.addArrangedSubview(spacer)
        bottomActionRow.addArrangedSubview(versionLabel)

        sysScreenshotRow.addArrangedSubview(macOSScreenshotStatusLabel)
        sysScreenshotRow.addArrangedSubview(toggleScreenshotTargetButton)
        stack.addArrangedSubview(sysScreenshotRow)
        stack.addArrangedSubview(bottomActionRow)
        bottomActionRow.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        supportHintLabel.font = NSFont.systemFont(ofSize: 11)
        supportHintLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(supportHintLabel)
    }

    private func makeLabeledRow(label: NSTextField) -> NSStackView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.alignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 112).isActive = true

        row.addArrangedSubview(label)
        return row
    }

    func showPreferences() {
        syncFromSettings()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func syncFromSettings() {
        window?.title = L10n.prefsTitle
        languageRowLabel.stringValue = L10n.languageLabel
        shortcutRowLabel.stringValue = L10n.shortcutLabel
        resetButton.title = L10n.resetDefaultButton
        shortcutHint.stringValue = L10n.shortcutHint
        positionRowLabel.stringValue = L10n.positionLabel
        maxRowLabel.stringValue = L10n.maxItemsLabel
        saveFolderRowLabel.stringValue = L10n.saveFolderLabel
        saveFolderPathLabel.stringValue = AppSettings.shared.screenshotSaveFolderDisplayName
        chooseFolderButton.title = L10n.chooseFolderButton
        openFolderButton.title = L10n.openFolderButton
        autoShowImageCheckbox.title = L10n.autoShowImageCheckbox
        autoPasteCheckbox.title = L10n.autoPasteCheckbox
        launchAtLoginCheckbox.title = L10n.launchAtLoginCheckbox
        openAccessButton.title = L10n.openAccessButton
        refreshButton.title = L10n.refreshButton
        openGuideButton.title = L10n.openSetupGuideButton
        supportButton.title = L10n.supportButton
        versionLabel.stringValue = L10n.versionLabel
        supportHintLabel.stringValue = L10n.supportHint

        if let langIdx = AppLanguage.allCases.firstIndex(of: AppSettings.shared.language) {
            languageControl.selectedSegment = langIdx
        }

        shortcutRecorder.hotKey = AppSettings.shared.hotKey

        positionPopup.removeAllItems()
        for pos in PopupPosition.allCases {
            positionPopup.addItem(withTitle: pos.displayName)
        }
        if let posIdx = PopupPosition.allCases.firstIndex(of: AppSettings.shared.popupPosition) {
            positionPopup.selectItem(at: posIdx)
        }

        maxItemsPopup.removeAllItems()
        for count in maxItemChoices {
            maxItemsPopup.addItem(withTitle: L10n.itemCount(count))
        }
        if let maxIdx = maxItemChoices.firstIndex(of: AppSettings.shared.maxItems) {
            maxItemsPopup.selectItem(at: maxIdx)
        } else {
            maxItemsPopup.selectItem(at: 1)
        }

        autoShowImageCheckbox.state = AppSettings.shared.autoShowOnImage ? .on : .off
        autoPasteCheckbox.state = AppSettings.shared.autoPaste ? .on : .off
        launchAtLoginCheckbox.state = LoginItemService.isEnabled ? .on : .off
        refreshStatuses()
    }

    private func refreshStatuses() {
        let trusted = PasteService.isAccessibilityTrusted(prompt: false)
        if trusted {
            accessibilityStatusLabel.stringValue = L10n.accessGranted
            accessibilityStatusLabel.textColor = .systemGreen
        } else {
            accessibilityStatusLabel.stringValue = L10n.accessNeeded
            accessibilityStatusLabel.textColor = .systemOrange
        }

        let isClipboard = SystemScreenshotService.isSavingToClipboard()
        if isClipboard {
            macOSScreenshotStatusLabel.stringValue = L10n.macOSScreenshotStatusClipboard
            macOSScreenshotStatusLabel.textColor = .systemGreen
            toggleScreenshotTargetButton.title = L10n.restoreToFileButton
        } else {
            macOSScreenshotStatusLabel.stringValue = L10n.macOSScreenshotStatusFile
            macOSScreenshotStatusLabel.textColor = .systemOrange
            toggleScreenshotTargetButton.title = L10n.switchToClipboardButton
        }
    }

    func windowWillClose(_ notification: Notification) {
        shortcutRecorder.stopRecording()
    }

    @objc private func languageChanged() {
        let idx = languageControl.selectedSegment
        if idx >= 0, idx < AppLanguage.allCases.count {
            AppSettings.shared.language = AppLanguage.allCases[idx]
            syncFromSettings()
        }
    }

    @objc private func resetShortcutClicked() {
        shortcutRecorder.stopRecording()
        let def = HotKeyConfig.defaultShortcut
        shortcutRecorder.hotKey = def
        AppSettings.shared.hotKey = def
        onHotKeyChanged?(def)
    }

    @objc private func positionChanged() {
        let idx = positionPopup.indexOfSelectedItem
        if idx >= 0, idx < PopupPosition.allCases.count {
            AppSettings.shared.popupPosition = PopupPosition.allCases[idx]
        }
    }

    @objc private func maxItemsChanged() {
        let idx = maxItemsPopup.indexOfSelectedItem
        if idx >= 0, idx < maxItemChoices.count {
            AppSettings.shared.maxItems = maxItemChoices[idx]
        }
    }

    @objc private func chooseFolderClicked() {
        let panel = NSOpenPanel()
        panel.message = L10n.chooseFolderPrompt
        panel.prompt = L10n.chooseFolderAction
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = AppSettings.shared.screenshotSaveFolderURL

        if panel.runModal() == .OK, let url = panel.url {
            AppSettings.shared.screenshotSaveFolderPath = url.path
            syncFromSettings()
        }
    }

    @objc private func openFolderClicked() {
        let url = AppSettings.shared.screenshotSaveFolderURL
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

    @objc private func autoShowImageChanged() {
        AppSettings.shared.autoShowOnImage = (autoShowImageCheckbox.state == .on)
    }

    @objc private func autoPasteChanged() {
        let enabled = autoPasteCheckbox.state == .on
        AppSettings.shared.autoPaste = enabled
        if enabled && !PasteService.isAccessibilityTrusted(prompt: false) {
            _ = PasteService.isAccessibilityTrusted(prompt: true)
        }
        refreshStatuses()
    }

    @objc private func launchAtLoginChanged() {
        let enabled = launchAtLoginCheckbox.state == .on
        let ok = LoginItemService.setEnabled(enabled)
        launchAtLoginCheckbox.state = LoginItemService.isEnabled ? .on : .off
        if enabled && !ok {
            let alert = NSAlert()
            alert.messageText = L10n.t("자동 실행 설정 불가", "Cannot Enable Launch at Login")
            alert.informativeText = L10n.t(
                "Clipboard for macOS.app을 먼저 '응용 프로그램(Applications)' 폴더로 옮긴 뒤 실행해 주세요.",
                "Please move Clipboard for macOS.app into your /Applications folder and relaunch it first."
            )
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    @objc private func openAccessibilityClicked() {
        PasteService.openAccessibilitySettings()
    }

    @objc private func refreshStatusClicked() {
        refreshStatuses()
    }

    @objc private func toggleScreenshotTargetClicked() {
        let currentlyClipboard = SystemScreenshotService.isSavingToClipboard()
        SystemScreenshotService.setSaveToClipboard(!currentlyClipboard)
        refreshStatuses()
    }

    @objc private func openGuideClicked() {
        onOpenSetupGuide?()
    }

    @objc private func openSupportClicked() {
        NSWorkspace.shared.open(AppLinks.buyMeACoffee)
    }
}
