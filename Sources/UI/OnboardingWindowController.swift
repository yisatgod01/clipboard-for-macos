import Cocoa

final class OnboardingWindowController: NSWindowController {
    private let languageControl = NSSegmentedControl()
    private let headingLabel = NSTextField(wrappingLabelWithString: "")
    private let subtitleLabel = NSTextField(wrappingLabelWithString: "")

    private let step1Title = NSTextField(labelWithString: "")
    private let step1Desc = NSTextField(wrappingLabelWithString: "")
    private let screenshotStatusLabel = NSTextField(labelWithString: "")
    private let switchToClipboardButton = NSButton(title: "", target: nil, action: nil)
    private let restoreFileButton = NSButton(title: "", target: nil, action: nil)

    private let step2Title = NSTextField(labelWithString: "")
    private let step2Desc = NSTextField(wrappingLabelWithString: "")
    private let folderPathLabel = NSTextField(labelWithString: "")
    private let chooseFolderButton = NSButton(title: "", target: nil, action: nil)

    private let step3Title = NSTextField(labelWithString: "")
    private let step3Desc = NSTextField(wrappingLabelWithString: "")
    private let accessStatusLabel = NSTextField(labelWithString: "")
    private let openAccessButton = NSButton(title: "", target: nil, action: nil)
    private let refreshAccessButton = NSButton(title: "", target: nil, action: nil)

    private let startButton = NSButton(title: "", target: nil, action: nil)

    var onCompleted: (() -> Void)?

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.onboardingTitle
        window.center()
        window.isReleasedWhenClosed = false
        super.init(window: window)
        buildUI()
        refreshUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 14
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            root.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -20)
        ])

        // Top row: Heading + EN/KO toggle
        let topRow = NSStackView()
        topRow.orientation = .horizontal
        topRow.alignment = .centerY
        topRow.spacing = 10
        topRow.translatesAutoresizingMaskIntoConstraints = false

        headingLabel.font = NSFont.systemFont(ofSize: 16, weight: .bold)
        headingLabel.textColor = .labelColor
        headingLabel.preferredMaxLayoutWidth = 320

        languageControl.segmentCount = AppLanguage.allCases.count
        for (idx, lang) in AppLanguage.allCases.enumerated() {
            languageControl.setLabel(lang.displayName, forSegment: idx)
            languageControl.setWidth(66, forSegment: idx)
        }
        languageControl.segmentStyle = .rounded
        languageControl.controlSize = .small
        languageControl.target = self
        languageControl.action = #selector(languageChanged)

        topRow.addArrangedSubview(headingLabel)
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        topRow.addArrangedSubview(spacer)
        topRow.addArrangedSubview(languageControl)
        root.addArrangedSubview(topRow)
        topRow.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        subtitleLabel.font = NSFont.systemFont(ofSize: 12)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.preferredMaxLayoutWidth = 470
        root.addArrangedSubview(subtitleLabel)

        // Step 1 Card: macOS Screenshot Target
        let card1 = makeCard()
        step1Title.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        step1Desc.font = NSFont.systemFont(ofSize: 11.5)
        step1Desc.textColor = .secondaryLabelColor
        step1Desc.preferredMaxLayoutWidth = 442

        screenshotStatusLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        switchToClipboardButton.target = self
        switchToClipboardButton.action = #selector(switchToClipboardClicked)
        switchToClipboardButton.bezelStyle = .rounded
        switchToClipboardButton.controlSize = .small

        restoreFileButton.target = self
        restoreFileButton.action = #selector(restoreFileClicked)
        restoreFileButton.bezelStyle = .rounded
        restoreFileButton.controlSize = .small

        let step1Actions = NSStackView(views: [screenshotStatusLabel, switchToClipboardButton, restoreFileButton])
        step1Actions.orientation = .horizontal
        step1Actions.alignment = .centerY
        step1Actions.spacing = 8

        let card1Stack = NSStackView(views: [step1Title, step1Desc, step1Actions])
        card1Stack.orientation = .vertical
        card1Stack.alignment = .leading
        card1Stack.spacing = 6
        embed(card1Stack, in: card1)
        root.addArrangedSubview(card1)
        card1.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        // Step 2 Card: Save Folder
        let card2 = makeCard()
        step2Title.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        step2Desc.font = NSFont.systemFont(ofSize: 11.5)
        step2Desc.textColor = .secondaryLabelColor
        step2Desc.preferredMaxLayoutWidth = 442

        folderPathLabel.font = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .regular)
        folderPathLabel.textColor = .labelColor
        folderPathLabel.lineBreakMode = .byTruncatingMiddle

        chooseFolderButton.target = self
        chooseFolderButton.action = #selector(chooseFolderClicked)
        chooseFolderButton.bezelStyle = .rounded
        chooseFolderButton.controlSize = .small

        let step2Actions = NSStackView(views: [folderPathLabel, chooseFolderButton])
        step2Actions.orientation = .horizontal
        step2Actions.alignment = .centerY
        step2Actions.spacing = 10

        let card2Stack = NSStackView(views: [step2Title, step2Desc, step2Actions])
        card2Stack.orientation = .vertical
        card2Stack.alignment = .leading
        card2Stack.spacing = 6
        embed(card2Stack, in: card2)
        root.addArrangedSubview(card2)
        card2.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        // Step 3 Card: Accessibility Permission
        let card3 = makeCard()
        step3Title.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        step3Desc.font = NSFont.systemFont(ofSize: 11.5)
        step3Desc.textColor = .secondaryLabelColor
        step3Desc.preferredMaxLayoutWidth = 442

        accessStatusLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        openAccessButton.target = self
        openAccessButton.action = #selector(openAccessClicked)
        openAccessButton.bezelStyle = .rounded
        openAccessButton.controlSize = .small

        refreshAccessButton.target = self
        refreshAccessButton.action = #selector(refreshClicked)
        refreshAccessButton.bezelStyle = .rounded
        refreshAccessButton.controlSize = .small

        let step3Actions = NSStackView(views: [accessStatusLabel, openAccessButton, refreshAccessButton])
        step3Actions.orientation = .horizontal
        step3Actions.alignment = .centerY
        step3Actions.spacing = 8

        let card3Stack = NSStackView(views: [step3Title, step3Desc, step3Actions])
        card3Stack.orientation = .vertical
        card3Stack.alignment = .leading
        card3Stack.spacing = 6
        embed(card3Stack, in: card3)
        root.addArrangedSubview(card3)
        card3.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        // Footer Start button
        let bottomRow = NSStackView()
        bottomRow.orientation = .horizontal
        bottomRow.alignment = .centerY
        let leftSpacer = NSView()
        leftSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        startButton.target = self
        startButton.action = #selector(startClicked)
        startButton.bezelStyle = .rounded
        startButton.keyEquivalent = "\r"
        startButton.controlSize = .regular

        bottomRow.addArrangedSubview(leftSpacer)
        bottomRow.addArrangedSubview(startButton)
        root.addArrangedSubview(bottomRow)
        bottomRow.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true
    }

    private func makeCard() -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.cornerRadius = 10
        view.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.045).cgColor
        view.layer?.borderWidth = 0.5
        view.layer?.borderColor = NSColor.separatorColor.cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    private func embed(_ child: NSView, in container: NSView) {
        child.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(child)
        NSLayoutConstraint.activate([
            child.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            child.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
            child.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            child.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14)
        ])
    }

    func showOnboarding() {
        refreshUI()
        NSApp.activate(ignoringOtherApps: true)
        window?.center()
        window?.makeKeyAndOrderFront(nil)
    }

    private func refreshUI() {
        window?.title = L10n.onboardingTitle
        if let idx = AppLanguage.allCases.firstIndex(of: AppSettings.shared.language) {
            languageControl.selectedSegment = idx
        }

        headingLabel.stringValue = L10n.onboardingHeading
        subtitleLabel.stringValue = L10n.onboardingSubtitle

        step1Title.stringValue = L10n.onboardingStep1Title
        step1Desc.stringValue = L10n.onboardingStep1Desc
        switchToClipboardButton.title = L10n.switchToClipboardButton
        restoreFileButton.title = L10n.restoreToFileButton

        let isClipboard = SystemScreenshotService.isSavingToClipboard()
        if isClipboard {
            screenshotStatusLabel.stringValue = L10n.macOSScreenshotStatusClipboard
            screenshotStatusLabel.textColor = .systemGreen
            switchToClipboardButton.isEnabled = false
            restoreFileButton.isEnabled = true
        } else {
            screenshotStatusLabel.stringValue = L10n.macOSScreenshotStatusFile
            screenshotStatusLabel.textColor = .systemOrange
            switchToClipboardButton.isEnabled = true
            restoreFileButton.isEnabled = false
        }

        step2Title.stringValue = L10n.onboardingStep2Title
        step2Desc.stringValue = L10n.onboardingStep2Desc
        folderPathLabel.stringValue = "📁 \(AppSettings.shared.screenshotSaveFolderDisplayName)"
        chooseFolderButton.title = L10n.chooseFolderButton

        step3Title.stringValue = L10n.onboardingStep3Title
        step3Desc.stringValue = L10n.onboardingStep3Desc
        openAccessButton.title = L10n.openAccessButton
        refreshAccessButton.title = L10n.refreshButton

        let trusted = PasteService.isAccessibilityTrusted(prompt: false)
        if trusted {
            accessStatusLabel.stringValue = L10n.accessGranted
            accessStatusLabel.textColor = .systemGreen
        } else {
            accessStatusLabel.stringValue = L10n.accessNeeded
            accessStatusLabel.textColor = .systemOrange
        }

        startButton.title = L10n.onboardingStartButton
    }

    @objc private func languageChanged() {
        let idx = languageControl.selectedSegment
        if idx >= 0, idx < AppLanguage.allCases.count {
            AppSettings.shared.language = AppLanguage.allCases[idx]
            refreshUI()
        }
    }

    @objc private func switchToClipboardClicked() {
        SystemScreenshotService.setSaveToClipboard(true)
        refreshUI()
    }

    @objc private func restoreFileClicked() {
        SystemScreenshotService.setSaveToClipboard(false)
        refreshUI()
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
            refreshUI()
        }
    }

    @objc private func openAccessClicked() {
        PasteService.openAccessibilitySettings()
    }

    @objc private func refreshClicked() {
        refreshUI()
    }

    @objc private func startClicked() {
        AppSettings.shared.hasCompletedOnboarding = true
        window?.close()
        onCompleted?()
    }
}
