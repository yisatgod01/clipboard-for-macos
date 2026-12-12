import Cocoa

private final class PassthroughImageView: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

final class ClipboardRowView: NSView {
    private let cardView = NSView()
    private let indexBadgeLabel = NSTextField(labelWithString: "")
    private let titleLabel = NSTextField(wrappingLabelWithString: "")
    private let metaLabel = NSTextField(labelWithString: "")
    private let thumbnailView = PassthroughImageView()
    private let saveButton = NSButton()
    private let pinButton = NSButton()
    private let deleteButton = NSButton()

    private var itemID: UUID?
    private var itemKind: ClipboardItemKind = .text
    private var isPinnedItem = false
    private var isSelectedRow = false
    private var isHovered = false
    private var isSelectionMode = false
    private var isCheckedForSave = false
    private var trackingAreaRef: NSTrackingArea?

    private var textConstraints: [NSLayoutConstraint] = []
    private var imageConstraints: [NSLayoutConstraint] = []

    var onSaveImage: ((UUID) -> Void)?
    var onPinToggle: ((UUID) -> Void)?
    var onDelete: ((UUID) -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingAreaRef {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        updateAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateAppearance()
    }

    private func setupUI() {
        wantsLayer = true

        cardView.wantsLayer = true
        cardView.layer?.cornerRadius = 9
        cardView.layer?.masksToBounds = true
        cardView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(cardView)

        indexBadgeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .semibold)
        indexBadgeLabel.textColor = .secondaryLabelColor
        indexBadgeLabel.alignment = .center
        indexBadgeLabel.wantsLayer = true
        indexBadgeLabel.layer?.cornerRadius = 4
        indexBadgeLabel.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
        indexBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(indexBadgeLabel)

        titleLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .regular)
        titleLabel.textColor = .labelColor
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 2
        titleLabel.cell?.truncatesLastVisibleLine = true
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(titleLabel)

        metaLabel.font = NSFont.systemFont(ofSize: 10.5, weight: .regular)
        metaLabel.textColor = .tertiaryLabelColor
        metaLabel.lineBreakMode = .byTruncatingTail
        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(metaLabel)

        thumbnailView.imageScaling = .scaleProportionallyUpOrDown
        thumbnailView.wantsLayer = true
        thumbnailView.layer?.cornerRadius = 6
        thumbnailView.layer?.masksToBounds = true
        thumbnailView.layer?.borderWidth = 0.5
        thumbnailView.layer?.borderColor = NSColor.separatorColor.cgColor
        thumbnailView.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(thumbnailView)

        configureActionButton(saveButton, symbol: "square.and.arrow.down", fallback: "↓", tooltip: L10n.saveTooltip, action: #selector(saveClicked))
        configureActionButton(pinButton, symbol: "pin", fallback: "📌", tooltip: L10n.pinTooltip, action: #selector(pinClicked))
        configureActionButton(deleteButton, symbol: "trash", fallback: "✕", tooltip: L10n.deleteTooltip, action: #selector(deleteClicked))
        cardView.addSubview(saveButton)
        cardView.addSubview(pinButton)
        cardView.addSubview(deleteButton)

        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            cardView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            cardView.topAnchor.constraint(equalTo: topAnchor, constant: 3),
            cardView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),

            indexBadgeLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 8),
            indexBadgeLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 9),
            indexBadgeLabel.widthAnchor.constraint(equalToConstant: 18),
            indexBadgeLabel.heightAnchor.constraint(equalToConstant: 18),

            deleteButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -6),
            deleteButton.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 6),
            deleteButton.widthAnchor.constraint(equalToConstant: 22),
            deleteButton.heightAnchor.constraint(equalToConstant: 22),

            pinButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -2),
            pinButton.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 6),
            pinButton.widthAnchor.constraint(equalToConstant: 22),
            pinButton.heightAnchor.constraint(equalToConstant: 22),

            saveButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -6),
            saveButton.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -7),
            saveButton.widthAnchor.constraint(equalToConstant: 24),
            saveButton.heightAnchor.constraint(equalToConstant: 24)
        ])

        textConstraints = [
            titleLabel.leadingAnchor.constraint(equalTo: indexBadgeLabel.trailingAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(equalTo: pinButton.leadingAnchor, constant: -6),
            titleLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 8),

            metaLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            metaLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -10),
            metaLabel.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -7)
        ]

        imageConstraints = [
            thumbnailView.leadingAnchor.constraint(equalTo: indexBadgeLabel.trailingAnchor, constant: 8),
            thumbnailView.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 8),
            thumbnailView.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -8),
            thumbnailView.widthAnchor.constraint(equalToConstant: 124),

            titleLabel.leadingAnchor.constraint(equalTo: thumbnailView.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: pinButton.leadingAnchor, constant: -6),
            titleLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),

            metaLabel.leadingAnchor.constraint(equalTo: thumbnailView.trailingAnchor, constant: 10),
            metaLabel.trailingAnchor.constraint(equalTo: saveButton.leadingAnchor, constant: -6),
            metaLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6)
        ]
    }

    private func configureActionButton(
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
        button.translatesAutoresizingMaskIntoConstraints = false
        if let img = IconFactory.symbolImage(name: symbol, fallbackText: fallback) {
            button.image = img
            button.title = ""
        } else {
            button.title = fallback
            button.font = NSFont.systemFont(ofSize: 11)
        }
    }

    func configure(
        item: ClipboardItem,
        index: Int,
        thumbnail: NSImage?,
        isSelected: Bool,
        isSelectionMode: Bool,
        isCheckedForSave: Bool
    ) {
        self.itemID = item.id
        self.itemKind = item.kind
        self.isPinnedItem = item.isPinned
        self.isSelectedRow = isSelected
        self.isSelectionMode = isSelectionMode
        self.isCheckedForSave = isCheckedForSave

        if isSelectionMode && item.kind == .image {
            indexBadgeLabel.stringValue = isCheckedForSave ? "✓" : ""
            indexBadgeLabel.layer?.cornerRadius = 9
        } else {
            indexBadgeLabel.stringValue = index < 9 ? "\(index + 1)" : "·"
            indexBadgeLabel.layer?.cornerRadius = 4
        }

        let pinPrefix = item.isPinned ? L10n.pinnedPrefix : ""
        metaLabel.stringValue = "\(pinPrefix)\(item.relativeTimeString)"
        saveButton.toolTip = L10n.saveTooltip
        pinButton.toolTip = L10n.pinTooltip
        deleteButton.toolTip = L10n.deleteTooltip

        if let pinImg = IconFactory.symbolImage(name: item.isPinned ? "pin.fill" : "pin", fallbackText: "📌") {
            pinButton.image = pinImg
            pinButton.title = ""
        } else {
            pinButton.title = item.isPinned ? "★" : "☆"
        }
        saveButton.contentTintColor = .controlAccentColor
        pinButton.contentTintColor = item.isPinned ? .controlAccentColor : .secondaryLabelColor
        deleteButton.contentTintColor = .secondaryLabelColor

        NSLayoutConstraint.deactivate(textConstraints)
        NSLayoutConstraint.deactivate(imageConstraints)

        switch item.kind {
        case .text:
            thumbnailView.isHidden = true
            thumbnailView.image = nil
            titleLabel.stringValue = item.previewText
            titleLabel.maximumNumberOfLines = 2
            NSLayoutConstraint.activate(textConstraints)
        case .image:
            thumbnailView.isHidden = false
            thumbnailView.image = thumbnail
            titleLabel.stringValue = item.previewText
            titleLabel.maximumNumberOfLines = 1
            NSLayoutConstraint.activate(imageConstraints)
        }

        updateAppearance()
    }

    func setSelected(_ selected: Bool) {
        isSelectedRow = selected
        updateAppearance()
    }

    private func updateAppearance() {
        if isSelectionMode {
            saveButton.isHidden = true
            pinButton.isHidden = true
            deleteButton.isHidden = true

            if itemKind == .image {
                cardView.alphaValue = 1.0
                if isCheckedForSave {
                    indexBadgeLabel.textColor = .white
                    indexBadgeLabel.layer?.backgroundColor = NSColor.controlAccentColor.cgColor
                    indexBadgeLabel.layer?.borderWidth = 0
                    cardView.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.22).cgColor
                    cardView.layer?.borderWidth = 1.5
                    cardView.layer?.borderColor = NSColor.controlAccentColor.cgColor
                } else {
                    indexBadgeLabel.textColor = .secondaryLabelColor
                    indexBadgeLabel.layer?.backgroundColor = NSColor.clear.cgColor
                    indexBadgeLabel.layer?.borderWidth = 1.2
                    indexBadgeLabel.layer?.borderColor = NSColor.secondaryLabelColor.cgColor
                    cardView.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(isHovered ? 0.08 : 0.03).cgColor
                    cardView.layer?.borderWidth = 0
                }
            } else {
                cardView.alphaValue = 0.42
                indexBadgeLabel.textColor = .secondaryLabelColor
                indexBadgeLabel.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
                indexBadgeLabel.layer?.borderWidth = 0
                cardView.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.02).cgColor
                cardView.layer?.borderWidth = 0
            }
            return
        }

        cardView.alphaValue = 1.0
        indexBadgeLabel.textColor = .secondaryLabelColor
        indexBadgeLabel.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
        indexBadgeLabel.layer?.borderWidth = 0

        let showPin = isHovered || isSelectedRow || isPinnedItem
        saveButton.isHidden = (itemKind != .image)
        pinButton.isHidden = !showPin
        deleteButton.isHidden = !(isHovered || isSelectedRow)

        if isSelectedRow {
            cardView.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
            cardView.layer?.borderWidth = 1
            cardView.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.45).cgColor
        } else if isHovered {
            cardView.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.07).cgColor
            cardView.layer?.borderWidth = 0
        } else {
            cardView.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.03).cgColor
            cardView.layer?.borderWidth = 0
        }
    }

    @objc private func saveClicked() {
        if let id = itemID {
            onSaveImage?(id)
        }
    }

    @objc private func pinClicked() {
        if let id = itemID {
            onPinToggle?(id)
        }
    }

    @objc private func deleteClicked() {
        if let id = itemID {
            onDelete?(id)
        }
    }
}
