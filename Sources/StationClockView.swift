import AppKit
import ScreenSaver

@objc(StationClockView)
final class StationClockView: ScreenSaverView {
    private var settings = Settings.load()
    private var sheet: ConfigureSheetController?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        animationTimeInterval = 1.0 / 60.0
        // Since macOS 14 the legacyScreenSaver host keeps running (and keeps
        // stacking up instances) after the screen saver is dismissed. Quitting
        // on "willstop" is the established workaround.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(screenSaverWillStop(_:)),
            name: Notification.Name("com.apple.screensaver.willstop"), object: nil)
    }

    @objc private func screenSaverWillStop(_ note: Notification) {
        if !isPreview {
            exit(0)
        }
    }

    override var isOpaque: Bool { true }

    override func draw(_ rect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let angles = ClockTime.angles(at: Date(), mode: settings.motion)
        ClockRenderer.draw(in: ctx, bounds: bounds, layout: layoutRect, angles: angles, style: settings.style)
    }

    /// On MacBooks with a camera notch the screen saver covers the full
    /// display, including the strip beside the notch. Centre the clock in the
    /// area below it so it doesn't look pushed up.
    private var layoutRect: CGRect {
        guard !isPreview, let screen = window?.screen else { return bounds }
        let notch = screen.safeAreaInsets.top
        // Only when our view really spans the notch strip.
        guard notch > 0, bounds.height >= screen.frame.height - 1 else { return bounds }
        var r = bounds
        r.size.height -= notch   // y-up: the notch strip is at the top (maxY)
        return r
    }

    override func animateOneFrame() {
        needsDisplay = true
    }

    override var hasConfigureSheet: Bool { true }

    override var configureSheet: NSWindow? {
        let controller = ConfigureSheetController(settings: Settings.load())
        controller.onSave = { [weak self] new in
            self?.settings = new
            self?.needsDisplay = true
        }
        sheet = controller
        return controller.window
    }
}
