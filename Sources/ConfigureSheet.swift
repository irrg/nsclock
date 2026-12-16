import AppKit

/// The "Options…" sheet shown from System Settings.
final class ConfigureSheetController: NSObject {
    let window: NSWindow
    var onSave: ((Settings) -> Void)?

    private let frameBox = NSButton(checkboxWithTitle: "Show blue housing", target: nil, action: nil)
    private let logoBox = NSButton(checkboxWithTitle: "Show TN mark", target: nil, action: nil)
    private let invertBox = NSButton(checkboxWithTitle: "Inverted (black face)", target: nil, action: nil)
    private let motionPopup = NSPopUpButton(frame: .zero, pullsDown: false)

    init(settings: Settings) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 200),
                          styleMask: [.titled], backing: .buffered, defer: true)
        super.init()

        for mode in MotionMode.allCases {
            motionPopup.addItem(withTitle: mode.title)
        }
        apply(settings)

        let motionLabel = NSTextField(labelWithString: "Second hand:")
        let motionRow = NSStackView(views: [motionLabel, motionPopup])
        motionRow.spacing = 8

        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancel(_:)))
        cancel.keyEquivalent = "\u{1b}"
        let ok = NSButton(title: "OK", target: self, action: #selector(ok(_:)))
        ok.keyEquivalent = "\r"
        let buttons = NSStackView(views: [NSView(), cancel, ok])
        buttons.spacing = 8

        let stack = NSStackView(views: [frameBox, logoBox, invertBox, motionRow, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.setCustomSpacing(18, after: motionRow)
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false
        buttons.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            buttons.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40),
        ])
        window.contentView = content
    }

    private func apply(_ s: Settings) {
        frameBox.state = s.showFrame ? .on : .off
        logoBox.state = s.showLogo ? .on : .off
        invertBox.state = s.inverted ? .on : .off
        motionPopup.selectItem(at: s.motion.rawValue)
    }

    private var current: Settings {
        var s = Settings()
        s.showFrame = frameBox.state == .on
        s.showLogo = logoBox.state == .on
        s.inverted = invertBox.state == .on
        s.motion = MotionMode(rawValue: motionPopup.indexOfSelectedItem) ?? .stopToGo
        return s
    }

    @objc private func ok(_ sender: Any?) {
        let s = current
        s.save()
        onSave?(s)
        close()
    }

    @objc private func cancel(_ sender: Any?) {
        close()
    }

    private func close() {
        if let parent = window.sheetParent {
            parent.endSheet(window)
        } else {
            window.close()
        }
    }
}
