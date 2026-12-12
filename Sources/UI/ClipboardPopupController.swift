import Cocoa

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class ClipboardPopupController: NSObject, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    private let store: ClipboardStore
    private let panel: FloatingPanel
    private let searchField = NSSearchField()
    private let settingsButton = NSButton()
    private let clearButton = NSButton()
    private let tableView = NSTableView()
    private let scrollView = NSScrollView()
    private let emptyLabel = NSTextField(wrappingLabelWithString: "")
    private let footerHintLabel = NSTextField(labelWithString: "")
    private let countLabel = NSTextField(labelWithString: "")
    private let accessibilityBanner = NSView()
    private let bannerLabel = NSTextField(labelWithString: "")
    private let grantButton = NSButton(title: "", target: nil, action: nil)
    private var bannerHeightConstraint: NSLayoutConstraint?

    private var displayedItems: [ClipboardItem] = []
    private var previousApp: NSRunningApplication?
    private var localKeyMonitor: Any?
    private var globalMouseMonitor: Any?

    var onOpenSettings: (() -> Void)?

    var isVisible: Bool {
        panel.isVisible
    }

    init(store: ClipboardStore) {
        self.store = store
        self.panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 370, height: 480),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        super.init()
        configurePanel()
        buildUI()
        applyLocalization()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleStoreChanged),
            name: ClipboardStore.didChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsChanged),
            name: AppSettings.didChangeNotification,
            object: nil
        )
    }

    deinit {
        removeMonitors()
        NotificationCenter.default.removeObserver(self)
    }

    private func configurePanel() {
        panel.delegate = self
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isMovableByWindowBackground = false
    }

    private func buildUI() {
        let root = NSVisualEffectView()
        root.material = .popover
        root.blendingMode = .behindWindow
        root.state = .active
        root.wantsLayer = true
        root.layer?.cornerRadius = 14
        root.layer?.masksToBounds = true
        root.layer?.borderWidth = 1
        root.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.6).cgColor
        panel.contentView = root

        // Header bar
        let headerView = NSView()
        headerView.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(headerView)

        searchField.delegate = self
        searchField.focusRingType = .none
        searchField.font = NSFont.systemFont(ofSize: 13)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(searchField)

        configureHeaderButton(clearButton, symbol: "trash", fallback: L10n.clearFallback, tooltip: L10n.clearTooltip, action: #selector(clearClicked))
        configureHeaderButton(settingsButton, symbol: "gearshape", fallback: L10n.settingsFallback, tooltip: L10n.settingsTooltip, action: #selector(settingsClicked))
        headerView.addSubview(clearButton)
        headerView.addSubview(settingsButton)

        // Accessibility warning banner (hidden once permission is granted)
        accessibilityBanner.wantsLayer = true
        accessibilityBanner.layer?.backgroundColor = NSColor.systemOrange.withAlphaComponent(0.16).cgColor
        accessibilityBanner.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(accessibilityBanner)

        bannerLabel.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        bannerLabel.textColor = .labelColor
        bannerLabel.lineBreakMode = .byTruncatingTail
        bannerLabel.translatesAutoresizingMaskIntoConstraints = false
        accessibilityBanner.addSubview(bannerLabel)

        grantButton.target = self
        grantButton.action = #selector(openAccessibilityClicked)
        grantButton.bezelStyle = .rounded
        grantButton.controlSize = .small
        grantButton.font = NSFont.systemFont(ofSize: 10.5, weight: .semibold)
        grantButton.translatesAutoresizingMaskIntoConstraints = false
        accessibilityBanner.addSubview(grantButton)

        NSLayoutConstraint.activate([
            bannerLabel.leadingAnchor.constraint(equalTo: accessibilityBanner.leadingAnchor, constant: 12),
            bannerLabel.centerYAnchor.constraint(equalTo: accessibilityBanner.centerYAnchor),
            bannerLabel.trailingAnchor.constraint(lessThanOrEqualTo: grantButton.leadingAnchor, constant: -8),

            grantButton.trailingAnchor.constraint(equalTo: accessibilityBanner.trailingAnchor, constant: -10),
            grantButton.centerYAnchor.constraint(equalTo: accessibilityBanner.centerYAnchor)
        ])

        let bannerHeight = accessibilityBanner.heightAnchor.constraint(equalToConstant: 0)
        self.bannerHeightConstraint = bannerHeight

        // Separator under header
        let topDivider = NSBox()
        topDivider.boxType = .separator
        topDivider.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(topDivider)

        // TableView inside ScrollView
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("ClipColumn"))
        column.resizingMask = .autoresizingMask
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.backgroundColor = .clear
        tableView.selectionHighlightStyle = .none
        tableView.intercellSpacing = NSSize(width: 0, height: 0)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.action = #selector(tableRowClicked)
        if #available(macOS 11.0, *) {
            tableView.style = .plain
        }

        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(scrollView)

        // Empty state label
        emptyLabel.alignment = .center
        emptyLabel.font = NSFont.systemFont(ofSize: 12.5)
        emptyLabel.textColor = .secondaryLabelColor
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(emptyLabel)

        // Bottom separator & footer
        let bottomDivider = NSBox()
        bottomDivider.boxType = .separator
        bottomDivider.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(bottomDivider)

        let footerView = NSView()
        footerView.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(footerView)

        footerHintLabel.font = NSFont.systemFont(ofSize: 10.5)
        footerHintLabel.textColor = .tertiaryLabelColor
        footerHintLabel.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(footerHintLabel)

        countLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
        countLabel.textColor = .secondaryLabelColor
        countLabel.alignment = .right
        countLabel.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(countLabel)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: root.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            headerView.heightAnchor.constraint(equalToConstant: 46),

            searchField.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 12),
            searchField.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            searchField.trailingAnchor.constraint(equalTo: clearButton.leadingAnchor, constant: -8),

            settingsButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -10),
            settingsButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            settingsButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 26),
            settingsButton.heightAnchor.constraint(equalToConstant: 26),

            clearButton.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -4),
            clearButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            clearButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 26),
            clearButton.heightAnchor.constraint(equalToConstant: 26),

            topDivider.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            topDivider.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            topDivider.trailingAnchor.constraint(equalTo: root.trailingAnchor),

            accessibilityBanner.topAnchor.constraint(equalTo: topDivider.bottomAnchor),
            accessibilityBanner.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            accessibilityBanner.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            bannerHeight,

            scrollView.topAnchor.constraint(equalTo: accessibilityBanner.bottomAnchor, constant: 4),
            scrollView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomDivider.topAnchor, constant: -4),

            emptyLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: root.leadingAnchor, constant: 24),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: root.trailingAnchor, constant: -24),

            bottomDivider.bottomAnchor.constraint(equalTo: footerView.topAnchor),
            bottomDivider.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            bottomDivider.trailingAnchor.constraint(equalTo: root.trailingAnchor),

            footerView.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            footerView.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            footerView.heightAnchor.constraint(equalToConstant: 30),

            footerHintLabel.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: 12),
            footerHintLabel.centerYAnchor.constraint(equalTo: footerView.centerYAnchor),

            countLabel.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -12),
            countLabel.centerYAnchor.constraint(equalTo: footerView.centerYAnchor),
            countLabel.leadingAnchor.constraint(greaterThanOrEqualTo: footerHintLabel.trailingAnchor, constant: 6)
        ])
    }

    private func applyLocalization() {
        searchField.placeholderString = L10n.searchPlaceholder
        clearButton.toolTip = L10n.clearTooltip
        settingsButton.toolTip = L10n.settingsTooltip
        if clearButton.image == nil { clearButton.title = L10n.clearFallback }
        if settingsButton.image == nil { settingsButton.title = L10n.settingsFallback }
        bannerLabel.stringValue = L10n.accessBannerText
        grantButton.title = L10n.openPermissionButton
        emptyLabel.stringValue = L10n.emptyStateText
        footerHintLabel.stringValue = L10n.footerHint
        countLabel.stringValue = L10n.itemCount(displayedItems.count)
    }

    @objc private func handleSettingsChanged() {
        applyLocalization()
        if panel.isVisible {
            reloadData(selectFirst: false)
        }
    }

    private func configureHeaderButton(
        _ button: NSButton,
        symbol: String,
        fallback: String,
        tooltip: String,
        action: Selector
    ) {
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.target = self
        button.action = action
        button.toolTip = tooltip
        button.contentTintColor = .secondaryLabelColor
        button.translatesAutoresizingMaskIntoConstraints = false
        if let img = IconFactory.symbolImage(name: symbol, fallbackText: fallback) {
            button.image = img
            button.title = ""
        } else {
            button.title = fallback
            button.font = NSFont.systemFont(ofSize: 11)
        }
    }

    func toggle() {
        if panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }

        searchField.stringValue = ""
        applyLocalization()
        updateAccessibilityBanner()
        reloadData(selectFirst: true)
        positionPanel()

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(searchField)

        installMonitors()
    }

    func hide() {
        removeMonitors()
        panel.orderOut(nil)
    }

    private func updateAccessibilityBanner() {
        let needsPermission = AppSettings.shared.autoPaste && !PasteService.isAccessibilityTrusted(prompt: false)
        accessibilityBanner.isHidden = !needsPermission
        bannerHeightConstraint?.constant = needsPermission ? 32 : 0
    }

    private func positionPanel() {
        let mouseLocation = NSEvent.mouseLocation
        let activeScreen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens.first

        guard let screen = activeScreen else { return }

        let visible = screen.visibleFrame
        let size = panel.frame.size
        let margin: CGFloat = 16

        var origin: NSPoint
        switch AppSettings.shared.popupPosition {
        case .bottomRight:
            origin = NSPoint(
                x: visible.maxX - size.width - margin,
                y: visible.minY + margin
            )
        case .cursor:
            var x = mouseLocation.x - size.width / 2
            var y = mouseLocation.y - size.height - 12
            x = max(visible.minX + margin, min(x, visible.maxX - size.width - margin))
            y = max(visible.minY + margin, min(y, visible.maxY - size.height - margin))
            origin = NSPoint(x: x, y: y)
        case .center:
            origin = NSPoint(
                x: visible.midX - size.width / 2,
                y: visible.midY - size.height / 2
            )
        }

        panel.setFrameOrigin(origin)
    }

    private func reloadData(selectFirst: Bool = false) {
        let previousSelectedRow = tableView.selectedRow
        displayedItems = store.filteredItems(query: searchField.stringValue)
        tableView.reloadData()

        emptyLabel.isHidden = !displayedItems.isEmpty
        countLabel.stringValue = L10n.itemCount(displayedItems.count)

        if !displayedItems.isEmpty {
            let targetRow: Int
            if selectFirst {
                targetRow = 0
            } else {
                targetRow = max(0, min(previousSelectedRow, displayedItems.count - 1))
            }
            selectRow(targetRow, scrollToVisible: selectFirst)
        }
    }

    private func selectRow(_ row: Int, scrollToVisible: Bool = true) {
        guard row >= 0, row < displayedItems.count else { return }
        tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        if scrollToVisible {
            tableView.scrollRowToVisible(row)
        }
        refreshRowSelectionStates()
    }

    private func refreshRowSelectionStates() {
        let selected = tableView.selectedRow
        for row in 0..<tableView.numberOfRows {
            if let cell = tableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? ClipboardRowView {
                cell.setSelected(row == selected)
            }
        }
    }

    private func pasteItem(at row: Int) {
        guard row >= 0, row < displayedItems.count else { return }
        let item = displayedItems[row]
        let targetApp = previousApp
        hide()
        PasteService.paste(item: item, into: targetApp, store: store)
    }

    private func installMonitors() {
        removeMonitors()

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.panel.isVisible else { return event }
            return self.handleLocalKeyEvent(event)
        }

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self = self, self.panel.isVisible else { return }
            let location = NSEvent.mouseLocation
            if !NSPointInRect(location, self.panel.frame) {
                self.hide()
            }
        }
    }

    private func removeMonitors() {
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            localKeyMonitor = nil
        }
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }
    }

    private func handleLocalKeyEvent(_ event: NSEvent) -> NSEvent? {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        // Escape closes popup
        if event.keyCode == 53 {
            hide()
            return nil
        }

        // Cmd + 1..9 quick paste
        if flags == .command, let chars = event.charactersIgnoringModifiers,
           let number = Int(chars), number >= 1, number <= 9 {
            let idx = number - 1
            if idx < displayedItems.count {
                pasteItem(at: idx)
                return nil
            }
        }

        // Cmd + P toggles pin on selected item
        if flags == .command, event.charactersIgnoringModifiers?.lowercased() == "p" {
            let row = tableView.selectedRow
            if row >= 0, row < displayedItems.count {
                store.togglePin(id: displayedItems[row].id)
                return nil
            }
        }

        // Cmd + Backspace deletes selected item
        if flags == .command, event.keyCode == 51 {
            let row = tableView.selectedRow
            if row >= 0, row < displayedItems.count {
                store.delete(id: displayedItems[row].id)
                return nil
            }
        }

        // Arrow Up / Down / Return
        if event.keyCode == 126 { // Up
            moveSelection(delta: -1)
            return nil
        }
        if event.keyCode == 125 { // Down
            moveSelection(delta: 1)
            return nil
        }
        if event.keyCode == 36 || event.keyCode == 76 { // Return / Enter
            let row = tableView.selectedRow >= 0 ? tableView.selectedRow : 0
            pasteItem(at: row)
            return nil
        }

        return event
    }

    private func moveSelection(delta: Int) {
        guard !displayedItems.isEmpty else { return }
        let current = tableView.selectedRow
        let next: Int
        if current < 0 {
            next = 0
        } else {
            next = max(0, min(displayedItems.count - 1, current + delta))
        }
        selectRow(next)
    }

    // MARK: - Actions

    @objc private func handleStoreChanged() {
        if panel.isVisible {
            reloadData(selectFirst: false)
        }
    }

    @objc private func tableRowClicked() {
        let clicked = tableView.clickedRow
        guard clicked >= 0, clicked < displayedItems.count else { return }
        pasteItem(at: clicked)
    }

    @objc private func clearClicked() {
        store.clearHistory(keepPinned: true)
    }

    @objc private func settingsClicked() {
        hide()
        onOpenSettings?()
    }

    @objc private func openAccessibilityClicked() {
        hide()
        PasteService.openAccessibilitySettings()
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        if panel.isVisible {
            hide()
        }
    }

    // MARK: - NSSearchFieldDelegate

    func controlTextDidChange(_ obj: Notification) {
        reloadData(selectFirst: true)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.moveUp(_:)) {
            moveSelection(delta: -1)
            return true
        }
        if commandSelector == #selector(NSResponder.moveDown(_:)) {
            moveSelection(delta: 1)
            return true
        }
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            let row = tableView.selectedRow >= 0 ? tableView.selectedRow : 0
            pasteItem(at: row)
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            hide()
            return true
        }
        return false
    }

    // MARK: - NSTableViewDataSource & NSTableViewDelegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        displayedItems.count
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        guard row >= 0, row < displayedItems.count else { return 64 }
        return displayedItems[row].kind == .image ? 102 : 66
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row >= 0, row < displayedItems.count else { return nil }
        let item = displayedItems[row]
        let identifier = NSUserInterfaceItemIdentifier("ClipboardRowView")
        let rowView = (tableView.makeView(withIdentifier: identifier, owner: self) as? ClipboardRowView)
            ?? ClipboardRowView()
        rowView.identifier = identifier

        let thumb = item.kind == .image ? store.thumbnail(for: item) : nil
        rowView.configure(
            item: item,
            index: row,
            thumbnail: thumb,
            isSelected: row == tableView.selectedRow
        )
        rowView.onPinToggle = { [weak self] id in
            self?.store.togglePin(id: id)
        }
        rowView.onDelete = { [weak self] id in
            self?.store.delete(id: id)
        }
        return rowView
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        refreshRowSelectionStates()
    }
}
