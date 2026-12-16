// Hosts the built NSClock.saver in an ordinary window so it can be watched,
// resized and screenshotted. ⌘, opens the screen saver's Options sheet.
//
//   preview [path/to/NSClock.saver]
import AppKit
import ScreenSaver

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var saver: ScreenSaverView!
    var timer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        let args = CommandLine.arguments
        let path = args.count > 1 ? args[1]
            : (NSHomeDirectory() as NSString).appendingPathComponent("Library/Screen Savers/NSClock.saver")
        guard let bundle = Bundle(path: path), bundle.load(),
              let cls = bundle.principalClass as? ScreenSaverView.Type else {
            fputs("Could not load screen saver at \(path)\n", stderr)
            exit(1)
        }

        let frame = NSRect(x: 0, y: 0, width: 1280, height: 800)
        saver = cls.init(frame: frame, isPreview: true)
        saver.autoresizingMask = [.width, .height]

        window = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
        window.title = "NS Clock Preview — ⌘, for Options"
        window.contentView = saver
        window.center()
        window.makeKeyAndOrderFront(nil)

        timer = Timer(timeInterval: saver.animationTimeInterval, repeats: true) { [weak self] _ in
            self?.saver.animateOneFrame()
        }
        RunLoop.main.add(timer!, forMode: .common)

        let menu = NSMenu()
        let appItem = NSMenuItem()
        menu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Options…", action: #selector(showOptions), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        NSApp.mainMenu = menu
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func showOptions() {
        guard let sheet = saver.configureSheet else { return }
        window.beginSheet(sheet) { _ in }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
