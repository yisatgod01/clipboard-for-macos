import Cocoa
import Carbon.HIToolbox

final class ShortcutRecorderView: NSView {
    private let label = NSTextField(labelWithString: "")
    private var isRecording = false
    private var keyMonitor: Any?

    var hotKey: HotKeyConfig = .defaultShortcut {
        didSet { updateDisplay() }
    }

    var onChange: ((HotKeyConfig) -> Void)?
    var onRecordingStateChanged: ((Bool) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopRecording()
    }

    private func setupUI() {
        wantsLayer = true
        layer?.cornerRadius = 7
        layer?.borderWidth = 1

        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        updateDisplay()
    }

    override func mouseDown(with event: NSEvent) {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        onRecordingStateChanged?(true)
        updateDisplay()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isRecording else { return event }

            // Escape cancels recording
            if event.keyCode == UInt16(kVK_Escape) {
                self.stopRecording()
                return nil
            }

            let flags = event.modifierFlags.intersection([.command, .option, .shift, .control])
            let carbonMods = HotKeyConfig.carbonModifiers(from: flags)

            // Require at least one modifier key (Cmd / Opt / Ctrl / Shift)
            guard carbonMods != 0 else {
                NSSound.beep()
                return nil
            }

            // Ignore bare modifier keys
            let modifierKeyCodes: Set<UInt16> = [54, 55, 56, 57, 58, 59, 60, 61, 62, 63]
            guard !modifierKeyCodes.contains(event.keyCode) else {
                return nil
            }

            let newConfig = HotKeyConfig(
                keyCode: UInt32(event.keyCode),
                carbonModifiers: carbonMods
            )
            self.hotKey = newConfig
            self.stopRecording()
            self.onChange?(newConfig)
            return nil
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        onRecordingStateChanged?(false)
        updateDisplay()
    }

    private func updateDisplay() {
        if isRecording {
            label.stringValue = "원하는 단축키를 누르세요 (Esc 취소)"
            label.textColor = .controlAccentColor
            layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.12).cgColor
            layer?.borderColor = NSColor.controlAccentColor.cgColor
        } else {
            label.stringValue = hotKey.displayString
            label.textColor = .labelColor
            layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
            layer?.borderColor = NSColor.separatorColor.cgColor
        }
    }
}
