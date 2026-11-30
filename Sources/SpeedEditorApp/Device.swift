import AppKit
import IOKit.hid
import SpeedEditorCore

/// Owns the Speed Editor. Everything runs on the main run loop: input reports, the handshake,
/// the renewal timer and LED writes, so two things never talk to the device at the same time.
@MainActor
final class SpeedEditorDevice {
    enum Status: Equatable {
        case searching
        /// Another program (normally Resolve) holds the device exclusively.
        case takenByOther
        /// The user handed the device to Resolve on purpose (to use the Cut page's own buttons).
        case handedToResolve
        case connected(transport: String)
        case failed(String)
    }

    var onStatus: ((Status) -> Void)?
    var onReport: ((SpeedEditorReport) -> Void)?
    private(set) var status: Status = .searching {
        didSet { if status != oldValue { Log.write("status: \(status)"); onStatus?(status) } }
    }

    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private var transport = ""
    private let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 64)
    private var renewTimer: Timer?
    private var retryTimer: Timer?
    private var wheelMode: WheelMode = .jog
    private var keyLEDBits: UInt32 = 0
    private(set) var authCount = 0
    /// While true the app leaves the device alone, so Resolve keeps it.
    private(set) var handedOver = false
    /// True while the app itself restarts Resolve after a hand-over: Resolve quitting then must not end it.
    var keepHandedOverThroughRestart = false

    func start() {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [
            kIOHIDVendorIDKey: SpeedEditorProtocol.vendorID,
            kIOHIDProductIDKey: SpeedEditorProtocol.productID,
        ] as CFDictionary)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, _, _, _ in
            let me = Unmanaged<SpeedEditorDevice>.fromOpaque(ctx!).takeUnretainedValue()
            MainActor.assumeIsolated { me.deviceAppeared() }
        }, ctx)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, dev in
            let me = Unmanaged<SpeedEditorDevice>.fromOpaque(ctx!).takeUnretainedValue()
            MainActor.assumeIsolated { me.deviceRemoved(dev) }
        }, ctx)
        // Common modes: keeps working while an alert or a menu is open.
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = m

        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.afterWake() }
        }
        ws.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            // Resolve (or another holder) quit: the device may be free now. A hand-over ends with Resolve.
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.handedOver, !Resolve.isRunning, !self.keepHandedOverThroughRestart { self.handedOver = false; Log.write("Resolve quit, taking the device back") }
                if self.device == nil { self.connect() }
            }
        }
        retryTimer = Self.commonTimer(2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { if self?.device == nil { self?.connect() } }
        }
        connect()
    }

    private static func commonTimer(_ interval: TimeInterval, repeats: Bool, _ block: @escaping @Sendable (Timer) -> Void) -> Timer {
        let t = Timer(timeInterval: interval, repeats: repeats, block: block)
        RunLoop.main.add(t, forMode: .common)
        return t
    }

    // MARK: Connecting

    private func candidates() -> [IOHIDDevice] {
        guard let m = manager, let set = IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice> else { return [] }
        // USB first: it is faster, and Bluetooth switches itself off while the cable is in.
        return set.sorted { transportOf($0) == "USB" && transportOf($1) != "USB" }
    }

    private func transportOf(_ d: IOHIDDevice) -> String {
        IOHIDDeviceGetProperty(d, kIOHIDTransportKey as CFString) as? String ?? "?"
    }

    private func deviceAppeared() {
        // A USB connection replaces a Bluetooth one.
        if device != nil, transport != "USB", candidates().contains(where: { transportOf($0) == "USB" }) {
            Log.write("USB appeared, leaving Bluetooth")
            disconnect()
        }
        if device == nil { connect() }
    }

    private func deviceRemoved(_ dev: IOHIDDevice) {
        // Compare the kernel objects: the early path and the manager hand out different wrappers.
        guard let current = device, IOHIDDeviceGetService(current) == IOHIDDeviceGetService(dev) else { return }
        Log.write("device removed (\(transport))")
        disconnect(closeDevice: false)
        status = .searching
        // Bluetooth may take over, or the cable comes back.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.connect() }
    }

    func connect() {
        guard device == nil, !handedOver else { return }
        let list = candidates()
        guard !list.isEmpty else { status = .searching; return }
        var sawExclusive = false
        for d in list {
            let r = IOHIDDeviceOpen(d, IOOptionBits(kIOHIDOptionsTypeSeizeDevice))
            if r == kIOReturnExclusiveAccess { sawExclusive = true; continue }
            guard r == kIOReturnSuccess else { Log.write(String(format: "open failed 0x%08x", r)); continue }
            adopt(d)
            return
        }
        status = sawExclusive ? .takenByOther : .searching
    }

    private func adopt(_ d: IOHIDDevice) {
            device = d
            transport = transportOf(d)
            IOHIDDeviceRegisterInputReportCallback(d, buffer, 64, { ctx, _, _, _, _, report, length in
                let me = Unmanaged<SpeedEditorDevice>.fromOpaque(ctx!).takeUnretainedValue()
                let bytes = Array(UnsafeBufferPointer(start: report, count: length))
                MainActor.assumeIsolated { me.handleInput(bytes) }
            }, Unmanaged.passUnretained(self).toOpaque())
            // From here on the device stays seized, even if the handshake fails: letting go
            // would hand it to Resolve. Failed handshakes are retried while we hold it.
            handshakeOrRetry()
    }

    private var handshakeRetries = 0
    private func handshakeOrRetry() {
        guard device != nil else { return }
        if authenticate() {
            handshakeRetries = 0
            applyOutputs()
            readBattery()
            status = .connected(transport: transport)
            return
        }
        handshakeRetries += 1
        status = .failed(L("The Speed Editor does not answer the handshake, trying again"))
        let delay = handshakeRetries < 10 ? 1.0 : 5.0
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.handshakeOrRetry() }
    }

    private func disconnect(closeDevice: Bool = true) {
        renewTimer?.invalidate(); renewTimer = nil
        if let d = device {
            IOHIDDeviceRegisterInputReportCallback(d, buffer, 64, nil, nil)
            if closeDevice { IOHIDDeviceClose(d, IOOptionBits(kIOHIDOptionsTypeNone)) }
        }
        device = nil
        transport = ""
    }

    /// Gives the device to Resolve until resume() or until Resolve quits.
    func handOver() {
        handedOver = true
        disconnect()
        status = .handedToResolve
    }

    /// Ends a hand-over. Getting the device back from a running Resolve still needs a restart of Resolve.
    func resume() {
        guard handedOver else { return }
        handedOver = false
        connect()
    }

    private func afterWake() {
        Log.write("woke from sleep")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self else { return }
            if self.device != nil { self.handshakeOrRetry() } else { self.connect() }
        }
    }

    // MARK: Handshake (feature report 6)

    private func setFeature(_ bytes: [UInt8]) -> Bool {
        guard let d = device else { return false }
        let r = IOHIDDeviceSetReport(d, kIOHIDReportTypeFeature, CFIndex(bytes[0]), bytes, bytes.count)
        if r != kIOReturnSuccess { Log.write(String(format: "handshake set step %d failed 0x%08x (%@)", bytes[1], r, transport)) }
        return r == kIOReturnSuccess
    }

    private func getFeature(step: UInt8) -> [UInt8]? {
        guard let d = device else { return nil }
        var buf = [UInt8](repeating: 0, count: 10)
        var len = CFIndex(buf.count)
        let r = IOHIDDeviceGetReport(d, kIOHIDReportTypeFeature, 6, &buf, &len)
        guard r == kIOReturnSuccess else {
            Log.write(String(format: "handshake get step %d failed 0x%08x (%@)", step, r, transport)); return nil
        }
        var b = Array(buf.prefix(len))
        if b.first != 6 { b.insert(6, at: 0) }   // some paths strip the report id
        guard b.count >= 10, b[1] == step else {
            Log.write("handshake get step \(step): unexpected header \(b.prefix(2).map { String($0) }) length \(len) (\(transport))")
            return nil
        }
        return b
    }

    /// Returns true when the device accepted us. Schedules its own renewal.
    @discardableResult
    func authenticate() -> Bool {
        guard setFeature(SpeedEditorProtocol.authReset()),
              let challenge = getFeature(step: 0),
              setFeature(SpeedEditorProtocol.authHostChallenge()),
              getFeature(step: 2) != nil,
              setFeature(SpeedEditorProtocol.authHostResponse(
                SpeedEditorProtocol.authResponse(to: SpeedEditorProtocol.readUInt64(challenge[2...])))),
              let answer = getFeature(step: 4)
        else {
            Log.write("handshake failed")
            return false
        }
        let seconds = Int(answer[2]) | Int(answer[3]) << 8
        authCount += 1
        Log.write("handshake ok (\(transport)), valid \(seconds) s, #\(authCount)")
        // Renew well before it runs out; the device goes quiet when it expires.
        let renewIn = Double(max(30, seconds - 60))
        renewTimer?.invalidate()
        renewTimer = Self.commonTimer(renewIn, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.device != nil else { return }
                if !self.authenticate() { self.handshakeOrRetry() }
            }
        }
        return true
    }

    // MARK: Reports

    private func handleInput(_ bytes: [UInt8]) {
        guard let report = SpeedEditorReport.parse(bytes) else { return }
        onReport?(report)
    }

    private func readBattery() {
        guard let d = device else { return }
        var buf = [UInt8](repeating: 0, count: 8)
        var len = CFIndex(buf.count)
        if IOHIDDeviceGetReport(d, kIOHIDReportTypeInput, 7, &buf, &len) == kIOReturnSuccess {
            var b = Array(buf.prefix(len))
            if b.first != 7 { b.insert(7, at: 0) }
            handleInput(b)
        }
    }

    // MARK: Outputs

    private func output(_ bytes: [UInt8]) {
        guard let d = device else { return }
        let r = IOHIDDeviceSetReport(d, kIOHIDReportTypeOutput, CFIndex(bytes[0]), bytes, bytes.count)
        if r != kIOReturnSuccess { Log.write(String(format: "output %d failed 0x%08x", bytes[0], r)) }
    }

    func setWheelMode(_ mode: WheelMode) {
        wheelMode = mode
        output(SpeedEditorProtocol.wheelMode(mode))
        output(SpeedEditorProtocol.wheelLEDs(mode))
    }

    func setKeyLEDs(_ bits: UInt32) {
        guard bits != keyLEDBits else { return }
        keyLEDBits = bits
        output(SpeedEditorProtocol.keyLEDs(bits))
    }

    private func applyOutputs() {
        output(SpeedEditorProtocol.wheelMode(wheelMode))
        output(SpeedEditorProtocol.wheelLEDs(wheelMode))
        output(SpeedEditorProtocol.keyLEDs(keyLEDBits))
    }
}

