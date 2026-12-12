import Cocoa

final class PreferencesWindowController: NSWindowController, NSWindowDelegate {
    private let shortcutRecorder = ShortcutRecorderView()
    private let positionPopup = NSPopUpButton()
    private let maxItemsPopup = NSPopUpButton()
    private let autoPasteCheckbox = NSButton(checkboxWithTitle: "항목 선택 시 바로 붙여넣기 (Cmd+V 자동 입력)", target: nil, action: nil)
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "맥북 로그인 시 자동으로 Clipboard for macOS 실행", target: nil, action: nil)
    private let accessibilityStatusLabel = NSTextField(labelWithString: "")

    var onHotKeyChanged: ((HotKeyConfig) -> Void)?
    var onRecordingStateChanged: ((Bool) -> Void)?

    private let maxItemChoices = [30, 50, 100, 200]

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 370),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Clipboard for macOS 설정"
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

        // 1. Shortcut row
        let shortcutRow = makeLabeledRow(title: "호출 단축키")
        shortcutRecorder.translatesAutoresizingMaskIntoConstraints = false
        shortcutRecorder.widthAnchor.constraint(equalToConstant: 210).isActive = true
        shortcutRecorder.heightAnchor.constraint(equalToConstant: 28).isActive = true
        shortcutRecorder.onChange = { [weak self] config in
            AppSettings.shared.hotKey = config
            self?.onHotKeyChanged?(config)
        }
        shortcutRecorder.onRecordingStateChanged = { [weak self] recording in
            self?.onRecordingStateChanged?(recording)
        }

        let resetButton = NSButton(title: "기본값", target: self, action: #selector(resetShortcutClicked))
        resetButton.bezelStyle = .rounded
        resetButton.controlSize = .regular

        shortcutRow.addArrangedSubview(shortcutRecorder)
        shortcutRow.addArrangedSubview(resetButton)
        stack.addArrangedSubview(shortcutRow)

        let shortcutHint = NSTextField(labelWithString: "단축키 박스를 클릭한 뒤 원하는 조합(예: ⌥⇧V, ⌃⇧V, ⌘⇧S)을 누르세요.")
        shortcutHint.font = NSFont.systemFont(ofSize: 11)
        shortcutHint.textColor = .secondaryLabelColor
        stack.addArrangedSubview(shortcutHint)

        // 2. Popup position row
        let positionRow = makeLabeledRow(title: "팝업 위치")
        for pos in PopupPosition.allCases {
            positionPopup.addItem(withTitle: pos.displayName)
        }
        positionPopup.target = self
        positionPopup.action = #selector(positionChanged)
        positionPopup.widthAnchor.constraint(equalToConstant: 210).isActive = true
        positionRow.addArrangedSubview(positionPopup)
        stack.addArrangedSubview(positionRow)

        // 3. Max items row
        let maxRow = makeLabeledRow(title: "최대 저장 개수")
        for count in maxItemChoices {
            maxItemsPopup.addItem(withTitle: "\(count)개")
        }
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
        let openAccessButton = NSButton(title: "손쉬운 사용 설정 열기", target: self, action: #selector(openAccessibilityClicked))
        openAccessButton.bezelStyle = .rounded
        openAccessButton.controlSize = .small

        let refreshButton = NSButton(title: "새로고침", target: self, action: #selector(refreshAccessibilityClicked))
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
        let tipLabel = NSTextField(wrappingLabelWithString: "💡 스크린샷 여러 장을 클립보드에 바로 저장하려면:\n⌘⇧5 → 옵션 → 저장 위치를 '클립보드'로 바꾸거나, ⌃⌘⇧4 로 캡처하세요.")
        tipLabel.font = NSFont.systemFont(ofSize: 11.5)
        tipLabel.textColor = .secondaryLabelColor
        tipLabel.preferredMaxLayoutWidth = 406
        stack.addArrangedSubview(tipLabel)
    }

    private func makeLabeledRow(title: String) -> NSStackView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        let label = NSTextField(labelWithString: title)
        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.alignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 96).isActive = true

        row.addArrangedSubview(label)
        return row
    }

    func showPreferences() {
        syncFromSettings()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func syncFromSettings() {
        shortcutRecorder.hotKey = AppSettings.shared.hotKey

        if let posIdx = PopupPosition.allCases.firstIndex(of: AppSettings.shared.popupPosition) {
            positionPopup.selectItem(at: posIdx)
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
            accessibilityStatusLabel.stringValue = "손쉬운 사용 권한: 허용됨 ✓"
            accessibilityStatusLabel.textColor = .systemGreen
        } else {
            accessibilityStatusLabel.stringValue = "손쉬운 사용 권한: 필요함"
            accessibilityStatusLabel.textColor = .systemOrange
        }
    }

    func windowWillClose(_ notification: Notification) {
        shortcutRecorder.stopRecording()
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
