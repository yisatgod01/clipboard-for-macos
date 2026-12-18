import Cocoa

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class ClipboardPopupController: NSObject, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    private let store: ClipboardStore
    private let panel: FloatingPanel
    private let searchField = NSSearchField()
    private let selectSaveButton = NSButton(title: "", target: nil, action: nil)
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

    private let selectionBar = NSView()
    private let folderPathLabel = NSTextField(labelWithString: "")
    private let changeFolderButton = NSButton(title: "", target: nil, action: nil)
    private let saveSelectedButton = NSButton(title: "", target: nil, action: nil)
    private var selectionBarHeightConstraint: NSLayoutConstraint?

    private let toastBanner = NSView()
    private let toastButton = NSButton(title: "", target: nil, action: nil)
    private var toastHeightConstraint: NSLayoutConstraint?
    private var toastTimer: Timer?
    private var lastSavedRevealURL: URL?

    private var displayedItems: [ClipboardItem] = []
    private var isSelectionMode = false
    private var selectedForSaveIDs = Set<UUID>()
    private var isChoosingFolder = false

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
            contentRect: NSRect(x: 0, y: 0, width: 386, height: 500),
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
        toastTimer?.invalidate()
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

        selectSaveButton.target = self
        selectSaveButton.action = #selector(toggleSelectionModeClicked)
        selectSaveButton.bezelStyle = .rounded
        selectSaveButton.controlSize = .small
        selectSaveButton.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        selectSaveButton.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(selectSaveButton)

        configureHeaderButton(clearButton, symbol: "trash", fallback: L10n.clearFallback, tooltip: L10n.clearTooltip, action: #selector(clearClicked))
        configureHeaderButton(settingsButton, symbol: "gearshape", fallback: L10n.settingsFallback, tooltip: L10n.settingsTooltip, action: #selector(settingsClicked))
        headerView.addSubview(clearButton)
        headerView.addSubview(settingsButton)

        // Accessibility warning banner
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

        // Toast feedback banner (shown briefly after saving images)
        toastBanner.wantsLayer = true
        toastBanner.layer?.backgroundColor = NSColor.systemGreen.withAlphaComponent(0.18).cgColor
        toastBanner.translatesAutoresizingMaskIntoConstraints = false
        toastBanner.isHidden = true
        root.addSubview(toastBanner)

        toastButton.isBordered = false
        toastButton.target = self
        toastButton.action = #selector(toastClicked)
        toastButton.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        toastButton.contentTintColor = .systemGreen
        toastButton.alignment = .center
        toastButton.translatesAutoresizingMaskIntoConstraints = false
        toastBanner.addSubview(toastButton)

        NSLayoutConstraint.activate([
            toastButton.leadingAnchor.constraint(equalTo: toastBanner.leadingAnchor, constant: 10),
            toastButton.trailingAnchor.constraint(equalTo: toastBanner.trailingAnchor, constant: -10),
            toastButton.centerYAnchor.constraint(equalTo: toastBanner.centerYAnchor)
        ])

        let toastHeight = toastBanner.heightAnchor.constraint(equalToConstant: 0)
        self.toastHeightConstraint = toastHeight

        // Multi-select screenshot save bar
        selectionBar.wantsLayer = true
        selectionBar.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.10).cgColor
        selectionBar.translatesAutoresizingMaskIntoConstraints = false
        selectionBar.isHidden = true
        root.addSubview(selectionBar)

        folderPathLabel.font = NSFont.systemFont(ofSize: 11)
        folderPathLabel.textColor = .secondaryLabelColor
        folderPathLabel.lineBreakMode = .byTruncatingMiddle
        folderPathLabel.translatesAutoresizingMaskIntoConstraints = false
        selectionBar.addSubview(folderPathLabel)

        changeFolderButton.target = self
        changeFolderButton.action = #selector(changeFolderClicked)
        changeFolderButton.bezelStyle = .rounded
        changeFolderButton.controlSize = .small
        changeFolderButton.font = NSFont.systemFont(ofSize: 10.5)
        changeFolderButton.translatesAutoresizingMaskIntoConstraints = false
        selectionBar.addSubview(changeFolderButton)

        saveSelectedButton.target = self
        saveSelectedButton.action = #selector(saveSelectedClicked)
        saveSelectedButton.bezelStyle = .rounded
        saveSelectedButton.controlSize = .small
        saveSelectedButton.font = NSFont.systemFont(ofSize: 11, weight: .semibold)
        saveSelectedButton.translatesAutoresizingMaskIntoConstraints = false
        selectionBar.addSubview(saveSelectedButton)

        NSLayoutConstraint.activate([
            folderPathLabel.leadingAnchor.constraint(equalTo: selectionBar.leadingAnchor, constant: 10),
            folderPathLabel.centerYAnchor.constraint(equalTo: selectionBar.centerYAnchor),
            folderPathLabel.trailingAnchor.constraint(lessThanOrEqualTo: changeFolderButton.leadingAnchor, constant: -6),

            changeFolderButton.trailingAnchor.constraint(equalTo: saveSelectedButton.leadingAnchor, constant: -6),
            changeFolderButton.centerYAnchor.constraint(equalTo: selectionBar.centerYAnchor),

            saveSelectedButton.trailingAnchor.constraint(equalTo: selectionBar.trailingAnchor, constant: -10),
            saveSelectedButton.centerYAnchor.constraint(equalTo: selectionBar.centerYAnchor)
        ])

        let selBarHeight = selectionBar.heightAnchor.constraint(equalToConstant: 0)
        self.selectionBarHeightConstraint = selBarHeight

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
            searchField.trailingAnchor.constraint(equalTo: selectSaveButton.leadingAnchor, constant: -6),

            selectSaveButton.trailingAnchor.constraint(equalTo: clearButton.leadingAnchor, constant: -4),
            selectSaveButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            clearButton.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -4),
            clearButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            clearButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 24),
            clearButton.heightAnchor.constraint(equalToConstant: 26),

            settingsButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -10),
            settingsButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            settingsButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 24),
            settingsButton.heightAnchor.constraint(equalToConstant: 26),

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
            scrollView.bottomAnchor.constraint(equalTo: toastBanner.topAnchor, constant: -4),

            emptyLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: root.leadingAnchor, constant: 24),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: root.trailingAnchor, constant: -24),

            toastBanner.bottomAnchor.constraint(equalTo: selectionBar.topAnchor),
            toastBanner.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            toastBanner.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            toastHeight,

            selectionBar.bottomAnchor.constraint(equalTo: bottomDivider.topAnchor),
            selectionBar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            selectionBar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            selBarHeight,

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
        selectSaveButton.title = isSelectionMode ? L10n.selectSaveDone : L10n.selectSaveButton
        selectSaveButton.toolTip = L10n.selectSaveTooltip
        clearButton.toolTip = L10n.clearTooltip
        settingsButton.toolTip = L10n.settingsTooltip
        if clearButton.image == nil { clearButton.title = L10n.clearFallback }
        if settingsButton.image == nil { settingsButton.title = L10n.settingsFallback }
        bannerLabel.stringValue = L10n.accessBannerText
        grantButton.title = L10n.openPermissionButton
        emptyLabel.stringValue = L10n.emptyStateText
        footerHintLabel.stringValue = isSelectionMode ? L10n.selectModeHint : L10n.footerHint
        countLabel.stringValue = L10n.itemCount(displayedItems.count)
        updateSelectionBarUI()
    }

    private func updateSelectionBarUI() {
        selectionBar.isHidden = !isSelectionMode
        selectionBarHeightConstraint?.constant = isSelectionMode ? 40 : 0
        folderPathLabel.stringValue = "📁 \(AppSettings.shared.screenshotSaveFolderDisplayName)"
        changeFolderButton.title = L10n.changeFolderButton
        saveSelectedButton.title = L10n.saveSelectedButton(selectedForSaveIDs.count)
        saveSelectedButton.isEnabled = !selectedForSaveIDs.isEmpty
        selectSaveButton.title = isSelectionMode ? L10n.selectSaveDone : L10n.selectSaveButton
        footerHintLabel.stringValue = isSelectionMode ? L10n.selectModeHint : L10n.footerHint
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
            show(focusSearch: true)
        }
    }

    func show(focusSearch: Bool = true) {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }

        if !focusSearch && panel.isVisible {
            // Already open (e.g., taking consecutive screenshots): refresh seamlessly
            applyLocalization()
            updateAccessibilityBanner()
            reloadData(selectFirst: true)
            return
        }

        isSelectionMode = false
        selectedForSaveIDs.removeAll()
        searchField.stringValue = ""
        applyLocalization()
        updateAccessibilityBanner()
        reloadData(selectFirst: true)
        positionPanel()

        if NSApp.isHidden {
            NSApp.unhideWithoutActivation()
        }
        panel.orderFrontRegardless()
        if focusSearch {
            // Non-activating panel becomes key without deactivating the user's current app/window.
            // Closing the panel immediately returns key focus to the exact same window and text field.
            panel.makeKey()
            panel.makeFirstResponder(searchField)
        }

        installMonitors()
    }

    func hide() {
        isSelectionMode = false
        selectedForSaveIDs.removeAll()
        hideToast()
        removeMonitors()
        panel.orderOut(nil)
    }

    private func updateAccessibilityBanner() {
        let needsPermission = AppSettings.shared.autoPaste && !PasteService.isAccessibilityTrusted(prompt: false)
        accessibilityBanner.isHidden = !needsPermission
        bannerHeightConstraint?.constant = needsPermission ? 32 : 0
    }

    private func showToast(message: String, isError: Bool = false, revealURL: URL? = nil) {
        toastTimer?.invalidate()
        lastSavedRevealURL = revealURL
        toastBanner.layer?.backgroundColor = (isError ? NSColor.systemRed : NSColor.systemGreen).withAlphaComponent(0.18).cgColor
        toastButton.contentTintColor = isError ? .systemRed : .systemGreen
        toastButton.title = message
        toastBanner.isHidden = false
        toastHeightConstraint?.constant = 30

        toastTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: false) { [weak self] _ in
            self?.hideToast()
        }
    }

    private func hideToast() {
        toastTimer?.invalidate()
        toastTimer = nil
        toastBanner.isHidden = true
        toastHeightConstraint?.constant = 0
        lastSavedRevealURL = nil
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

        let validImageIDs = Set(displayedItems.filter { $0.kind == .image }.map { $0.id })
        selectedForSaveIDs = selectedForSaveIDs.intersection(validImageIDs)

        let hasAnyImage = displayedItems.contains(where: { $0.kind == .image })
        selectSaveButton.isEnabled = hasAnyImage || isSelectionMode

        tableView.reloadData()

        emptyLabel.isHidden = !displayedItems.isEmpty
        countLabel.stringValue = L10n.itemCount(displayedItems.count)
        updateSelectionBarUI()

        if !displayedItems.isEmpty && !isSelectionMode {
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
                cell.setSelected(!isSelectionMode && row == selected)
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

    private func saveSingleImage(id: UUID) {
        let folder = AppSettings.shared.screenshotSaveFolderURL
        if let savedURL = store.saveImage(id: id, to: folder) {
            showToast(message: L10n.savedSingleToast(savedURL.lastPathComponent), revealURL: savedURL)
        } else {
            showToast(message: L10n.saveFailedToast, isError: true)
        }
    }

    private func toggleCheckForSave(at row: Int) {
        guard row >= 0, row < displayedItems.count else { return }
        let item = displayedItems[row]
        guard item.kind == .image else { return }

        if selectedForSaveIDs.contains(item.id) {
            selectedForSaveIDs.remove(item.id)
        } else {
            selectedForSaveIDs.insert(item.id)
        }
        tableView.reloadData(forRowIndexes: IndexSet(integer: row), columnIndexes: IndexSet(integer: 0))
        updateSelectionBarUI()
    }

    private func installMonitors() {
        removeMonitors()

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.panel.isVisible else { return event }
            return self.handleLocalKeyEvent(event)
        }

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self = self, self.panel.isVisible, !self.isChoosingFolder else { return }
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

        if event.keyCode == 53 { // Escape
            if isSelectionMode {
                isSelectionMode = false
                selectedForSaveIDs.removeAll()
                reloadData(selectFirst: false)
                return nil
            }
            hide()
            return nil
        }

        if isSelectionMode {
            if event.keyCode == 36 || event.keyCode == 76 { // Return saves selected
                if !selectedForSaveIDs.isEmpty {
                    saveSelectedClicked()
                    return nil
                }
            }
            return event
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
        if isSelectionMode {
            toggleCheckForSave(at: clicked)
        } else {
            pasteItem(at: clicked)
        }
    }

    @objc private func toggleSelectionModeClicked() {
        isSelectionMode.toggle()
        selectedForSaveIDs.removeAll()
        if isSelectionMode {
            // Pre-select the newest screenshot for convenience
            if let firstImage = displayedItems.first(where: { $0.kind == .image }) {
                selectedForSaveIDs.insert(firstImage.id)
            }
        }
        reloadData(selectFirst: false)
    }

    @objc private func changeFolderClicked() {
        isChoosingFolder = true
        NSApp.activate(ignoringOtherApps: true)

        let openPanel = NSOpenPanel()
        openPanel.message = L10n.chooseFolderPrompt
        openPanel.prompt = L10n.chooseFolderAction
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.allowsMultipleSelection = false
        openPanel.directoryURL = AppSettings.shared.screenshotSaveFolderURL

        let response = openPanel.runModal()
        isChoosingFolder = false

        if response == .OK, let url = openPanel.url {
            AppSettings.shared.screenshotSaveFolderPath = url.path
            updateSelectionBarUI()
        }
        panel.makeKeyAndOrderFront(nil)
    }

    @objc private func saveSelectedClicked() {
        let orderedIDs = displayedItems
            .filter { $0.kind == .image && selectedForSaveIDs.contains($0.id) }
            .map { $0.id }
        guard !orderedIDs.isEmpty else { return }

        let folder = AppSettings.shared.screenshotSaveFolderURL
        let savedURLs = store.saveImages(ids: orderedIDs, to: folder)

        isSelectionMode = false
        selectedForSaveIDs.removeAll()
        reloadData(selectFirst: false)

        if savedURLs.isEmpty {
            showToast(message: L10n.saveFailedToast, isError: true)
        } else if savedURLs.count == 1, let single = savedURLs.first {
            showToast(message: L10n.savedSingleToast(single.lastPathComponent), revealURL: single)
        } else {
            showToast(message: L10n.savedMultipleToast(savedURLs.count), revealURL: folder)
        }
    }

    @objc private func toastClicked() {
        guard let url = lastSavedRevealURL else { return }
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) {
            if isDir.boolValue {
                NSWorkspace.shared.open(url)
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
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
        if panel.isVisible && !isChoosingFolder {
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
            if isSelectionMode {
                saveSelectedClicked()
            } else {
                let row = tableView.selectedRow >= 0 ? tableView.selectedRow : 0
                pasteItem(at: row)
            }
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            if isSelectionMode {
                isSelectionMode = false
                selectedForSaveIDs.removeAll()
                reloadData(selectFirst: false)
            } else {
                hide()
            }
            return true
        }
        return false
    }

    // MARK: - NSTableViewDataSource & NSTableViewDelegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        displayedItems.count
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        guard row >= 0, row < displayedItems.count else { return 66 }
        return displayedItems[row].kind == .image ? 104 : 66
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
            isSelected: !isSelectionMode && row == tableView.selectedRow,
            isSelectionMode: isSelectionMode,
            isCheckedForSave: selectedForSaveIDs.contains(item.id)
        )
        rowView.onSaveImage = { [weak self] id in
            self?.saveSingleImage(id: id)
        }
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
