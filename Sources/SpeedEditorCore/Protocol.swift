// The Speed Editor's HID protocol: authentication and report parsing.
//
// The authentication algorithm was reverse engineered by Sylvain Munaut
// (https://github.com/smunaut/blackmagic-misc, bmd.py, Apache-2.0) and is
// re-implemented here from his description.

public enum SpeedEditorProtocol {
    public static let vendorID = 0x1edb
    public static let productID = 0xda0e

    /// Feature report 6 carries the handshake.
    public static let authReportID: UInt8 = 6

    private static let evenTable: [UInt64] = [
        0x3ae1206f97c10bc8, 0x2a9ab32bebf244c6, 0x20a6f8b8df9adf0a, 0xaf80ece52cfc1719,
        0xec2ee2f7414fd151, 0xb055adfd73344a15, 0xa63d2e3059001187, 0x751bf623f42e0dde,
    ]
    private static let oddTable: [UInt64] = [
        0x3e22b34f502e7fde, 0x24656b981875ab1c, 0xa17f3456df7bf8c3, 0x6df72e1941aef698,
        0x72226f011e66ab94, 0x3831a3c606296b42, 0xfd7ff81881332c89, 0x61a3f6474ff236c6,
    ]
    private static let mask: UInt64 = 0xa79a63f585d37bf0

    @inline(__always) private static func rotateRight8(_ v: UInt64) -> UInt64 { (v << 56) | (v >> 8) }

    /// The host's answer to the device's challenge.
    public static func authResponse(to challenge: UInt64) -> UInt64 {
        let n = Int(challenge & 7)
        var v = challenge
        for _ in 0..<n { v = rotateRight8(v) }
        let k: UInt64
        if (v & 1) == ((0x78 >> UInt64(n)) & 1) {
            k = evenTable[n]
        } else {
            v ^= rotateRight8(v)
            k = oddTable[n]
        }
        return v ^ (rotateRight8(v) & mask) ^ k
    }

    // MARK: Feature report payloads (report id first, 10 bytes)

    public static func authReset() -> [UInt8] { [6, 0, 0, 0, 0, 0, 0, 0, 0, 0] }
    public static func authHostChallenge() -> [UInt8] { [6, 1, 0, 0, 0, 0, 0, 0, 0, 0] }
    public static func authHostResponse(_ value: UInt64) -> [UInt8] { [6, 3] + littleEndian(value) }

    // MARK: Output reports

    public static func keyLEDs(_ bits: UInt32) -> [UInt8] {
        [2, UInt8(bits & 0xff), UInt8((bits >> 8) & 0xff), UInt8((bits >> 16) & 0xff), UInt8((bits >> 24) & 0xff)]
    }
    public static func wheelMode(_ mode: WheelMode) -> [UInt8] { [3, mode.deviceMode, 0, 0, 0, 0, 255] }
    public static func wheelLEDs(_ mode: WheelMode) -> [UInt8] { [4, mode.ledBit] }

    public static func littleEndian(_ v: UInt64) -> [UInt8] { (0..<8).map { UInt8((v >> (8 * UInt64($0))) & 0xff) } }
    public static func readUInt64(_ b: ArraySlice<UInt8>) -> UInt64 {
        var v: UInt64 = 0
        for (i, byte) in b.prefix(8).enumerated() { v |= UInt64(byte) << (8 * UInt64(i)) }
        return v
    }
}

/// One input report from the device, already decoded.
public enum SpeedEditorReport: Equatable, Sendable {
    /// Wheel turned. `value` is a delta in modes 0/2 and a position in modes 1/3.
    case wheel(deviceMode: UInt8, value: Int32)
    /// The full set of keys held down right now (up to six).
    case keys(Set<SpeedEditorKey>)
    case battery(charging: Bool, percent: Int)
    case unknown(id: UInt8)

    /// `bytes` starts with the report id.
    public static func parse(_ bytes: [UInt8]) -> SpeedEditorReport? {
        guard let id = bytes.first else { return nil }
        switch id {
        case 3:
            guard bytes.count >= 6 else { return nil }
            let raw = UInt32(bytes[2]) | UInt32(bytes[3]) << 8 | UInt32(bytes[4]) << 16 | UInt32(bytes[5]) << 24
            return .wheel(deviceMode: bytes[1], value: Int32(bitPattern: raw))
        case 4:
            guard bytes.count >= 13 else { return nil }
            var keys = Set<SpeedEditorKey>()
            for i in 0..<6 {
                let code = UInt16(bytes[1 + 2 * i]) | UInt16(bytes[2 + 2 * i]) << 8
                if code != 0, let k = SpeedEditorKey(rawValue: code) { keys.insert(k) }
            }
            return .keys(keys)
        case 7:
            guard bytes.count >= 3 else { return nil }
            return .battery(charging: bytes[1] != 0, percent: Int(bytes[2]))
        default:
            return .unknown(id: id)
        }
    }
}
