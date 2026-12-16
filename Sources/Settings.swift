import ScreenSaver

struct Settings {
    /// Must match CFBundleIdentifier in Info.plist.
    static let moduleName = "local.nsclock.StationClock"

    var showFrame = true
    var showLogo = false
    var inverted = false
    var motion: MotionMode = .stopToGo

    var style: ClockStyle {
        ClockStyle(showFrame: showFrame, showLogo: showLogo, inverted: inverted)
    }

    private enum Key {
        static let showFrame = "showFrame"
        static let showLogo = "showLogo"
        static let inverted = "inverted"
        static let motion = "motion"
    }

    private static var defaults: ScreenSaverDefaults? {
        ScreenSaverDefaults(forModuleWithName: moduleName)
    }

    static func load() -> Settings {
        var s = Settings()
        guard let d = defaults else { return s }
        d.register(defaults: [
            Key.showFrame: s.showFrame,
            Key.showLogo: s.showLogo,
            Key.inverted: s.inverted,
            Key.motion: s.motion.rawValue,
        ])
        s.showFrame = d.bool(forKey: Key.showFrame)
        s.showLogo = d.bool(forKey: Key.showLogo)
        s.inverted = d.bool(forKey: Key.inverted)
        s.motion = MotionMode(rawValue: d.integer(forKey: Key.motion)) ?? .stopToGo
        return s
    }

    func save() {
        guard let d = Settings.defaults else { return }
        d.set(showFrame, forKey: Key.showFrame)
        d.set(showLogo, forKey: Key.showLogo)
        d.set(inverted, forKey: Key.inverted)
        d.set(motion.rawValue, forKey: Key.motion)
        d.synchronize()
    }
}
