// Turns raw wheel reports into steps, the way Resolve does it.
// Figures measured by koosoli (SpeedEditorStudio, docs/FINDINGS.md) on Resolve 21.1:
// JOG ≈ 20 500 units per frame in device mode 2; SHTL reports a position of ±4096.

public enum WheelOutput: Equatable, Sendable {
    /// Move the playhead (or nudge the selected edit) this many frames. Negative = left.
    case frames(Int)
    /// Move this many seconds (SCRL). Negative = left.
    case seconds(Int)
    /// New shuttle speed step: 0 stop, 1…5 forward (1×, 2×, 4×, 8×, 16×), −1…−5 reverse.
    case shuttle(Int)
}

public struct WheelEngine: Sendable {
    public var mode: WheelMode = .jog { didSet { reset() } }
    public var sensitivity: Double = 1.0

    public static let jogUnitsPerFrame = 20_500.0
    public static let scrollUnitsPerSecond = 16_000.0
    /// A pause this long drops the part of a step not yet reached, as Resolve seems to.
    public static let pauseSeconds = 0.25
    /// Upper bound per report so a hard spin can't queue a flood of key presses.
    public static let maxStepsPerReport = 12

    private var accumulator = 0.0
    private var lastTime: Double?
    public private(set) var shuttleLevel = 0

    public init() {}

    public mutating func reset() {
        accumulator = 0; lastTime = nil; shuttleLevel = 0
    }

    /// `time` in seconds, any monotonic clock.
    public mutating func feed(_ value: Int32, at time: Double) -> WheelOutput? {
        switch mode {
        case .jog, .scroll:
            if let last = lastTime, time - last > Self.pauseSeconds { accumulator = 0 }
            lastTime = time
            accumulator += Double(value)
            let unit = mode == .jog ? Self.jogUnitsPerFrame / max(sensitivity, 0.1) : Self.scrollUnitsPerSecond
            let whole = Int(accumulator / unit)   // truncates toward zero
            guard whole != 0 else { return nil }
            accumulator -= Double(whole) * unit
            let capped = max(-Self.maxStepsPerReport, min(Self.maxStepsPerReport, whole))
            return mode == .jog ? .frames(capped) : .seconds(capped)
        case .shuttle:
            let level = Self.shuttleLevel(position: Int(value))
            guard level != shuttleLevel else { return nil }
            shuttleLevel = level
            return .shuttle(level)
        }
    }

    public static func shuttleLevel(position: Int) -> Int {
        let p = Double(min(abs(position), 4096)) / 4096
        let step: Int
        switch p {
        case ..<0.06: step = 0
        case ..<0.25: step = 1
        case ..<0.45: step = 2
        case ..<0.65: step = 3
        case ..<0.85: step = 4
        default: step = 5
        }
        return position < 0 ? -step : step
    }
}
