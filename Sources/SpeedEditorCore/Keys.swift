import Foundation

// The Speed Editor's keys, LEDs and wheel modes.
// Key codes and LED bits as published by Sylvain Munaut (bmd.py, Apache-2.0) and
// confirmed by the key reports from this device.

public enum SpeedEditorKey: UInt16, CaseIterable, Codable, Sendable, Identifiable {
    case smartInsert = 0x01, append = 0x02, rippleOverwrite = 0x03, closeUp = 0x04
    case placeOnTop = 0x05, sourceOverwrite = 0x06
    case markIn = 0x07, markOut = 0x08, trimIn = 0x09, trimOut = 0x0a, roll = 0x0b
    case slipSource = 0x0c, slipDestination = 0x0d, transitionDuration = 0x0e
    case cut = 0x0f, dissolve = 0x10, smoothCut = 0x11
    case source = 0x1a, timeline = 0x1b
    case shuttle = 0x1c, jog = 0x1d, scroll = 0x1e
    case syncBin = 0x1f, transition = 0x22, videoOnly = 0x25, audioOnly = 0x26
    case rippleDelete = 0x2b, audioLevel = 0x2c, fullView = 0x2d, snap = 0x2e, split = 0x2f
    case liveOverwrite = 0x30, escape = 0x31
    case cam1 = 0x33, cam2 = 0x34, cam3 = 0x35, cam4 = 0x36, cam5 = 0x37
    case cam6 = 0x38, cam7 = 0x39, cam8 = 0x3a, cam9 = 0x3b
    case stopPlay = 0x3c

    public var id: UInt16 { rawValue }

    /// The text printed on the key.
    public var label: String {
        switch self {
        case .smartInsert: "SMART INSRT"
        case .append: "APPND"
        case .rippleOverwrite: "RIPL O/WR"
        case .closeUp: "CLOSE UP"
        case .placeOnTop: "PLACE ON TOP"
        case .sourceOverwrite: "SRC O/WR"
        case .markIn: "IN"
        case .markOut: "OUT"
        case .trimIn: "TRIM IN"
        case .trimOut: "TRIM OUT"
        case .roll: "ROLL"
        case .slipSource: "SLIP SRC"
        case .slipDestination: "SLIP DEST"
        case .transitionDuration: "TRANS DUR"
        case .cut: "CUT"
        case .dissolve: "DIS"
        case .smoothCut: "SMTH CUT"
        case .source: "SOURCE"
        case .timeline: "TIMELINE"
        case .shuttle: "SHTL"
        case .jog: "JOG"
        case .scroll: "SCRL"
        case .syncBin: "SYNC BIN"
        case .transition: "TRANS"
        case .videoOnly: "VIDEO ONLY"
        case .audioOnly: "AUDIO ONLY"
        case .rippleDelete: "RIPL DEL"
        case .audioLevel: "AUDIO LEVEL"
        case .fullView: "FULL VIEW"
        case .snap: "SNAP"
        case .split: "SPLIT"
        case .liveOverwrite: "LIVE O/WR"
        case .escape: "ESC"
        case .cam1: "CAM 1"
        case .cam2: "CAM 2"
        case .cam3: "CAM 3"
        case .cam4: "CAM 4"
        case .cam5: "CAM 5"
        case .cam6: "CAM 6"
        case .cam7: "CAM 7"
        case .cam8: "CAM 8"
        case .cam9: "CAM 9"
        case .stopPlay: "STOP/PLAY"
        }
    }

    /// Stable name used in the saved profile.
    public var storageName: String {
        label.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: "/", with: "_")
    }

    public init?(storageName: String) {
        guard let k = Self.allCases.first(where: { $0.storageName == storageName }) else { return nil }
        self = k
    }

    /// Bit in output report 2 that lights this key, if it has a lamp.
    public var ledBit: UInt32? {
        switch self {
        case .closeUp: 1 << 0
        case .cut: 1 << 1
        case .dissolve: 1 << 2
        case .smoothCut: 1 << 3
        case .transition: 1 << 4
        case .snap: 1 << 5
        case .cam7: 1 << 6
        case .cam8: 1 << 7
        case .cam9: 1 << 8
        case .liveOverwrite: 1 << 9
        case .cam4: 1 << 10
        case .cam5: 1 << 11
        case .cam6: 1 << 12
        case .videoOnly: 1 << 13
        case .cam1: 1 << 14
        case .cam2: 1 << 15
        case .cam3: 1 << 16
        case .audioOnly: 1 << 17
        default: nil
        }
    }
}

/// What the app does with the wheel. Matches the three mode keys.
public enum WheelMode: String, Codable, Sendable, CaseIterable {
    case jog, shuttle, scroll

    /// Device mode sent in output report 3. Resolve uses 2 for JOG and SCRL, 3 for SHTL.
    public var deviceMode: UInt8 { self == .shuttle ? 3 : 2 }

    /// Bit in output report 4 (the lamps on the three mode keys).
    public var ledBit: UInt8 {
        switch self {
        case .jog: 1 << 0
        case .shuttle: 1 << 1
        case .scroll: 1 << 2
        }
    }
}
