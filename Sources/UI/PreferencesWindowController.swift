import Cocoa

final class PreferencesWindowController: NSWindowController, NSWindowDelegate {
    private let languageControl = NSSegmentedControl()
    private let shortcutRecorder = ShortcutRecorderView()
    private let positionPopup = NSPopUpButton()
    private let maxItemsPopup = NSPopUpButton()
    private let autoPasteCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let accessibilityStatusLabel = NSTextField(labelWithString: "")

    private let languageRowLabel = NSTextField(labelWithString: "")
    private let shortcutRowLabel = NSTextField(labelWithString: "")
    private let resetButton = NSButton(title: "", target: nil, action: nil)
    private let shortcutHint = NSTextField(labelWithString: "")
    private let positionRowLabel = NSTextField(labelWithString: "")
    private let maxRowLabel = NSTextField(labelWithString: "")
    private let openAccessButton = NSButton(title: "", target: nil, action: nil)
    private let refreshButton = NSButton(title: "", target: nil, action: nil)
    private let tipLabel = NSTextField(wrappingLabelWithString: "")

    var onHotKeyChanged: ((HotKeyConfig) -> Void)?
    var onRecordingStateChanged: ((Bool) -> Void)?

    private let maxItemChoices = [30, 50, 100, 200]

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 470, height: 410),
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
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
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

        // Divider
        let divider1 = NSBox()
        divider1.boxType = .separator
        divider1.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(divider1)
        divider1.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        // 4. Auto-paste + Accessibility status
        autoPasteCheckbox.target = self
        autoPasteCheckbox.action = #selector(autoPasteChanged)
        stack.addArrangedSubview(autoPasteCheckbox)

        let accessRow = NSStackView()
        accessRow.orientation = .horizontal
        accessRow.alignment = .centerY
        accessRow.spacing = 10

        accessibilityStatusLabel.font = NSFont.systemFont(ofSize: 11.5)
        openAccessButton.target = self
        openAccessButton.action = #selector(openAccessibilityClicked)
        openAccessButton.bezelStyle = .rounded
        openAccessButton.controlSize = .small

        refreshButton.target = self
        refreshButton.action = #selector(refreshAccessibilityClicked)
        refreshButton.bezelStyle = .rounded
        refreshButton.controlSize = .small

        accessRow.addArrangedSubview(accessibilityStatusLabel)
        accessRow.addArrangedSubview(openAccessButton)
        accessRow.addArrangedSubview(refreshButton)
        stack.addArrangedSubview(accessRow)

        // 5. Launch at login
        launchAtLoginCheckbox.target = self
        launchAtLoginCheckbox.action = #selector(launchAtLoginChanged)
        stack.addArrangedSubview(launchAtLoginCheckbox)

        // Divider
        let divider2 = NSBox()
        divider2.boxType = .separator
        divider2.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(divider2)
        divider2.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        // 6. Screenshot tip box
        tipLabel.font = NSFont.systemFont(ofSize: 11.5)
        tipLabel.textColor = .secondaryLabelColor
        tipLabel.preferredMaxLayoutWidth = 426
        stack.addArrangedSubview(tipLabel)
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
        autoPasteCheckbox.title = L10n.autoPasteCheckbox
        launchAtLoginCheckbox.title = L10n.launchAtLoginCheckbox
        openAccessButton.title = L10n.openAccessButton
        refreshButton.title = L10n.refreshButton
        tipLabel.stringValue = L10n.screenshotTip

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
            maxItemsPopup.selectItem(at: 1) // 50
        }

        autoPasteCheckbox.state = AppSettings.shared.autoPaste ? .on : .off
        launchAtLoginCheckbox.state = LoginItemService.isEnabled ? .on : .off
        refreshAccessibilityStatus()
    }

    private func refreshAccessibilityStatus() {
        let trusted = PasteService.isAccessibilityTrusted(prompt: false)
        if trusted {
            accessibilityStatusLabel.stringValue = L10n.accessGranted
            accessibilityStatusLabel.textColor = .systemGreen
        } else {
            accessibilityStatusLabel.stringValue = L10n.accessNeeded
            accessibilityStatusLabel.textColor = .systemOrange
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

    @objc private func autoPasteChanged() {
        let enabled = autoPasteCheckbox.state == .on
        AppSettings.shared.autoPaste = enabled
        if enabled && !PasteService.isAccessibilityTrusted(prompt: false) {
            _ = PasteService.isAccessibilityTrusted(prompt: true)
        }
        refreshAccessibilityStatus()
    }

    @objc private func launchAtLoginChanged() {
        let enabled = launchAtLoginCheckbox.state == .on
        LoginItemService.setEnabled(enabled)
    }

    @objc private func openAccessibilityClicked() {
        PasteService.openAccessibilitySettings()
    }

    @objc private func refreshAccessibilityClicked() {
        refreshAccessibilityStatus()
    }
}
