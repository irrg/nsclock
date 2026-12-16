import Foundation

/// How the hands move.
enum MotionMode: Int, CaseIterable {
    /// NS / Swiss station clock: the second hand sweeps round in 58 s, waits at
    /// 12 for the "mother clock" pulse, then the minute hand jumps.
    case stopToGo = 0
    /// Everything moves continuously.
    case smooth = 1
    /// Quartz-style one-second ticks, minute hand jumps.
    case ticking = 2

    var title: String {
        switch self {
        case .stopToGo: return "Stop-to-go (NS)"
        case .smooth: return "Smooth sweep"
        case .ticking: return "Ticking"
        }
    }
}

/// Hand angles in degrees, clockwise from 12 o'clock.
struct HandAngles {
    var hour: Double
    var minute: Double
    var second: Double
}

enum ClockTime {
    /// Time the second hand takes for one revolution in stop-to-go mode.
    static let sweepDuration = 58.0
    /// Duration of the minute hand's jump (with a little overshoot).
    static let jumpDuration = 0.22
    /// Duration of a single second tick in ticking mode.
    static let tickDuration = 0.09

    static func angles(at date: Date, mode: MotionMode, calendar: Calendar = .current) -> HandAngles {
        let c = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        let s = Double(c.second ?? 0) + Double(c.nanosecond ?? 0) / 1e9
        let m = Double(c.minute ?? 0)
        let h = Double((c.hour ?? 0) % 12)

        switch mode {
        case .smooth:
            let minutes = m + s / 60
            return HandAngles(hour: (h * 60 + minutes) * 0.5,
                              minute: minutes * 6,
                              second: s * 6)

        case .stopToGo, .ticking:
            // The minute hand animates from the previous minute to the current
            // one during the first fraction of a second of each minute.
            let jump = ease(s / jumpDuration)
            let minutes = m - 1 + jump
            let second: Double
            if mode == .stopToGo {
                second = s < sweepDuration ? s / sweepDuration * 360 : 0
            } else {
                let whole = floor(s)
                second = (whole - 1 + ease((s - whole) / tickDuration)) * 6
            }
            return HandAngles(hour: (h * 60 + minutes) * 0.5,
                              minute: minutes * 6,
                              second: second)
        }
    }

    /// Ease-out with a small overshoot, like a stepper-driven hand settling.
    /// Input is clamped to 0...1; returns 1 for p >= 1.
    static func ease(_ p: Double) -> Double {
        guard p < 1 else { return 1 }
        guard p > 0 else { return 0 }
        let c1 = 1.0
        let c3 = c1 + 1
        let q = p - 1
        return 1 + c3 * q * q * q + c1 * q * q
    }
}
