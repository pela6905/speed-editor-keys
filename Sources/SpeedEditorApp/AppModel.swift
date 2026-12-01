import AppKit
import ServiceManagement
import SpeedEditorCore

/// Connects the device to Resolve through the user's profile, and holds what the UI shows.
@MainActor
final class AppModel: ObservableObject {
    @Published var profile: Profile
    @Published var status: SpeedEditorDevice.Status = .searching
    @Published var battery: (charging: Bool, percent: Int)?
    @Published var heldKeys: Set<SpeedEditorKey> = []
    @Published var selectedKey: SpeedEditorKey? = .cam1
    @Published var lastEvent = ""
    @Published var wheelMode: WheelMode = .jog
    @Published var resolveMenuItems: [[String]] = []
    @Published var missingMenus: [[String]] = []
    @Published var menuCheck = L("Menus not checked yet")
    /// Kept up to date from NSWorkspace, so menus that depend on Resolve redraw when it starts or quits.
    @Published var resolveRunning = Resolve.isRunning

    let device = SpeedEditorDevice()
    var showWindow: (() -> Void)?
    var renderWindow: ((String) -> Void)?
    private var wheel = WheelEngine()
    private var restartingResolve = false
    private var askedAboutResolve = false

    static let supportDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Speed Editor Keys")
    static let profileURL = supportDir.appendingPathComponent("profile.json")

    init() {
        profile = Self.loadProfile()
        if Self.upgradedOnLoad { saveProfile() }
        wheel.sensitivity = profile.jogSensitivity
    }

    func start() {
        Log.write("app started, version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "?")")
        if !Resolve.hasAccessibility { Resolve.askForAccessibility() }
        device.onStatus = { [weak self] s in self?.statusChanged(s) }
        device.onReport = { [weak self] r in self?.handle(r) }
        device.start()
        status = device.status
        device.setWheelMode(.jog)
        listenForTestPresses()
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.resolveRunning = Resolve.isRunning }
            }
        }
        // The status shown must never drift from the device's real state (seen 2026-11-30:
        // the window said "Resolve has the Speed Editor" while the device was connected).
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.status != self.device.status else { return }
                Log.write("status mismatch: shown \(self.status), device \(self.device.status), corrected")
                self.statusChanged(self.device.status)
            }
        }
        RunLoop.main.add(t, forMode: .common)
    }

    // MARK: Profile

    private static var upgradedOnLoad = false

    /// Where builds before the public release kept the profile.
    private static let legacyProfileURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Speed Editor-knappar/profil.json")

    private static func loadProfile() -> Profile {
        let fm = FileManager.default
        if !fm.fileExists(atPath: profileURL.path), fm.fileExists(atPath: legacyProfileURL.path) {
            try? fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
            if (try? fm.copyItem(at: legacyProfileURL, to: profileURL)) != nil { Log.write("profile copied from the pre-release location") }
        }
        guard let data = try? Data(contentsOf: profileURL) else { return .standard }
        if var p = try? JSONDecoder().decode(Profile.self, from: data) {
            if p.version < Profile.currentVersion {
                Log.write("profile upgraded from version \(p.version)")
                p.upgrade()
                upgradedOnLoad = true
            }
            // Keys added in later versions get their standard function.
            for key in SpeedEditorKey.allCases where p.keys[key.storageName] == nil {
                p.set(p.standardAction(for: key), for: key)
            }
            return p
        }
        // Unreadable file: keep it for inspection, start from the standard layout.
        let broken = supportDir.appendingPathComponent("profile (unreadable).json")
        try? FileManager.default.removeItem(at: broken)
        try? FileManager.default.moveItem(at: profileURL, to: broken)
        Log.write("profile unreadable, moved aside")
        return .standard
    }

    func saveProfile() {
        do {
            try FileManager.default.createDirectory(at: Self.supportDir, withIntermediateDirectories: true)
            let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            try enc.encode(profile).write(to: Self.profileURL, options: .atomic)
        } catch {
            Log.write("save failed: \(error)")
            lastEvent = LF("Could not save: %@", error.localizedDescription)
        }
    }

    func assign(_ action: Action, to key: SpeedEditorKey) {
        profile.set(action, for: key)
        saveProfile()
        lastEvent = "\(key.label) → \(action.displayTitle)"
        Log.write("assigned \(key.storageName) = \(action.id)")
    }

    func setSensitivity(_ value: Double) {
        profile.jogSensitivity = value
        wheel.sensitivity = value
        saveProfile()
    }

    func resetAll() {
        profile = .standard
        wheel.sensitivity = profile.jogSensitivity
        saveProfile()
        lastEvent = L("All keys reset")
    }

    func refreshResolveMenus() {
        resolveMenuItems = Resolve.allMenuItems()
        guard let missing = Resolve.missingMenuPaths(Catalog.menuPaths) else {
            missingMenus = []
            menuCheck = Resolve.hasAccessibility ? L("Could not read Resolve's menus") : L("Could not read Resolve's menus: Accessibility permission missing")
            Log.write("menu check: could not read menus (accessibility \(Resolve.hasAccessibility))")
            return
        }
        missingMenus = missing
        menuCheck = missing.isEmpty ? LF("All %d menu items found in Resolve", Catalog.menuPaths.count) : LF("%d menu items missing", missing.count)
        Log.write("menu check: \(resolveMenuItems.count) items read, \(missing.count) of \(Catalog.menuPaths.count) missing \(missing.map { $0.joined(separator: " > ") })")
    }

    // MARK: Device events

    private func statusChanged(_ s: SpeedEditorDevice.Status) {
        if status != s { Log.write("shown status: \(s)") }
        status = s
        switch s {
        case .connected:
            askedAboutResolve = false
            device.setWheelMode(wheelMode)
            if restartingResolve {
                restartingResolve = false
                launchResolveWhenGone()
            }
        case .takenByOther:
            // After the current event, so start-up finishes before the alert waits for an answer.
            DispatchQueue.main.async { [weak self] in self?.offerResolveRestart() }
        default: break
        }
    }

    private func handle(_ report: SpeedEditorReport) {
        switch report {
        case .keys(let now):
            let pressed = now.subtracting(heldKeys)
            heldKeys = now
            updateKeyLEDs()
            for key in pressed.sorted(by: { $0.rawValue < $1.rawValue }) { keyPressed(key) }
        case .wheel(_, let value):
            wheelTurned(value)
        case .battery(let charging, let percent):
            battery = (charging, percent)
        case .unknown:
            break
        }
    }

    private func updateKeyLEDs() {
        var bits: UInt32 = 0
        for k in heldKeys { bits |= k.ledBit ?? 0 }
        device.setKeyLEDs(bits)
    }

    private func keyPressed(_ key: SpeedEditorKey) {
        // Every press is logged, also keys with no function, so a press can be matched against what Resolve did.
        Log.write("press \(key.label)")
        // With this app's own window in front, a key press picks that key for editing.
        if NSApp.isActive, NSApp.keyWindow != nil {
            selectedKey = key
            lastEvent = LF("%@ selected", key.label)
            return
        }
        let action = profile.action(for: key)
        if case .wheelMode(let mode) = action.kind {
            changeWheelMode(mode)
            return
        }
        guard Resolve.isFrontmost else {
            lastEvent = LF("%@: Resolve is not in front", key.label)
            return
        }
        perform(action, from: key)
    }

    func perform(_ action: Action, from key: SpeedEditorKey?) {
        let name = key?.label ?? L("test")
        switch action.kind {
        case .none:
            lastEvent = LF("%@: no function", name)
        case .menu(let path):
            let r = Resolve.pressMenu(path)
            switch r {
            case .ok: lastEvent = "\(name): \(action.displayTitle)"
            case .disabled: lastEvent = LF("%@: %@ is not available right now", name, action.displayTitle)
            case .notFound(let part): lastEvent = LF("%@: menu not found: %@", name, part)
            case .noResolve: lastEvent = LF("%@: Resolve is not running", name)
            case .noPermission: lastEvent = LF("%@: Accessibility permission missing", name)
            case .failed(let code): lastEvent = LF("%@: error %d", name, Int(code))
            }
            Log.write("key \(name) -> \(path.joined(separator: " > ")): \(r)")
        case .keystroke(let stroke):
            Resolve.send(stroke)
            lastEvent = "\(name): \(action.displayTitle)"
            Log.write("key \(name) -> keystroke \(stroke.keyCode)")
        case .wheelMode(let mode):
            changeWheelMode(mode)
        }
    }

    private func changeWheelMode(_ mode: WheelMode) {
        // Leaving shuttle while playing: stop first.
        if wheel.mode == .shuttle, wheel.shuttleLevel != 0, Resolve.isFrontmost { Resolve.send(.k) }
        wheelMode = mode
        wheel.mode = mode
        device.setWheelMode(mode)
        lastEvent = LF("Wheel: %@", mode.rawValue.uppercased())
    }

    private func wheelTurned(_ value: Int32) {
        // No key gives the wheel a mode: Resolve then runs the wheel alone, and the app must not turn it twice.
        guard profile.keys.values.contains(where: { if case .wheelMode = $0.kind { true } else { false } }) else { return }
        guard Resolve.isFrontmost else { return }
        // Holding a trim key: the wheel nudges the selected edit instead of moving the playhead.
        if heldKeys.contains(where: { profile.action(for: $0).nudgeWithWheel }) {
            nudgeEngine.sensitivity = profile.jogSensitivity
            if case .frames(let n)? = nudgeEngine.feed(value, at: ProcessInfo.processInfo.systemUptime) {
                let path = n < 0 ? ["Trim", "Nudge", "One Frame Left"] : ["Trim", "Nudge", "One Frame Right"]
                for _ in 0..<abs(n) { Resolve.pressMenu(path) }
                Log.write("nudge \(n)")
            }
            return
        }
        guard let out = wheel.feed(value, at: ProcessInfo.processInfo.systemUptime) else { return }
        switch out {
        case .frames(let n):
            Resolve.send(n < 0 ? .left : .right, times: abs(n))
        case .seconds(let n):
            Resolve.send(KeyStroke(n < 0 ? 123 : 124, shift: true), times: abs(n))
        case .shuttle(let level):
            // Resolve: K stops; each L (or J) press doubles the speed, starting at 1×.
            Resolve.send(.k)
            if level != 0 { Resolve.send(level > 0 ? .l : .j, times: abs(level)) }
        }
    }
    private var nudgeEngine = WheelEngine()

    // MARK: Resolve holds the device

        /// From the menu: let Resolve have the device, for working on the Cut page.
    /// Resolve only picks up a Speed Editor when it is plugged in or when Resolve starts (seen
    /// 2026-11-30: releasing it while Resolve ran left it dead until Bluetooth was toggled).
    /// So handing over means releasing the device and restarting Resolve.
    func handOverToResolve() {
        guard confirm(L("Hand the Speed Editor to Resolve?"),
                      L("Resolve restarts and takes over the Speed Editor with its own functions. If you have unsaved changes, Resolve asks you to save first."),
                      ok: L("Restart Resolve")) else { return }
        Log.write("handing the device to Resolve, restarting Resolve")
        device.handOver()
        device.keepHandedOverThroughRestart = true
        lastEvent = L("Handing the Speed Editor to Resolve")
        Resolve.quit()
        launchResolveWhenGone { [weak self] in
            // Resolve did not quit (Cancel in its save dialog): keep the device instead.
            guard let self else { return }
            self.device.keepHandedOverThroughRestart = false
            if !$0 { self.device.resume(); self.lastEvent = L("Resolve did not quit") }
        }
    }

    /// From the menu. Quitting while Resolve runs would leave the Speed Editor dead in Resolve until
    /// it is reconnected, so offer to restart Resolve on the way out.
    func quitApp() {
        guard Resolve.isRunning, case .connected = status else { NSApp.terminate(nil); return }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L("Quit Speed Editor Keys?")
        alert.informativeText = L("Resolve can only use the Speed Editor after Resolve restarts, or after the Speed Editor is reconnected.")
        alert.addButton(withTitle: L("Quit and restart Resolve"))
        alert.addButton(withTitle: L("Just quit"))
        alert.addButton(withTitle: L("Cancel"))
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            Log.write("quitting, restarting Resolve")
            device.handOver()
            device.keepHandedOverThroughRestart = true
            Resolve.quit()
            launchResolveWhenGone { _ in NSApp.terminate(nil) }
        case .alertSecondButtonReturn:
            NSApp.terminate(nil)
        default:
            break
        }
    }

    private func confirm(_ title: String, _ text: String, ok: String) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: ok)
        alert.addButton(withTitle: L("Cancel"))
        return alert.runModal() == .alertFirstButtonReturn
    }

    func takeBackFromResolve() {
        askedAboutResolve = true          // the restart question below is the only one
        device.resume()
        askedAboutResolve = false
        offerResolveRestart()
    }

    private func offerResolveRestart() {
        guard Resolve.isRunning, !askedAboutResolve, !restartingResolve else { return }
        askedAboutResolve = true
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L("Resolve has taken the Speed Editor")
        alert.informativeText = L("Resolve has the Speed Editor right now, so your own keys do not work.\n\nRestart Resolve and the keys take over. If you have unsaved changes, Resolve asks you to save first.")
        alert.addButton(withTitle: L("Restart Resolve"))
        alert.addButton(withTitle: L("Not now"))
        guard alert.runModal() == .alertFirstButtonReturn else {
            lastEvent = L("Resolve has the Speed Editor")
            return
        }
        restartingResolve = true
        Log.write("restarting Resolve to take the device")
        Resolve.quit()
        // If Resolve does not quit (for example Cancel in its save dialog), give up after a minute.
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
            guard let self, self.restartingResolve, Resolve.isRunning else { return }
            self.restartingResolve = false
            self.askedAboutResolve = false
            self.lastEvent = L("Resolve did not quit")
        }
    }

    /// Resolve lets go of the device before its process has ended. Starting it again while the
    /// old process is still shutting down does nothing, so wait until it is gone (at most 60 s).
    /// `done(true)` once Resolve has been started again, `done(false)` if it never quit.
    private func launchResolveWhenGone(attempt: Int = 0, done: ((Bool) -> Void)? = nil) {
        if Resolve.isRunning, attempt < 120 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.launchResolveWhenGone(attempt: attempt + 1, done: done) }
            return
        }
        if Resolve.isRunning { Log.write("Resolve did not quit"); done?(false); return }
        Log.write("starting Resolve again (waited \(Double(attempt) / 2) s)")
        Resolve.launch()
        lastEvent = L("Restarting Resolve")
        done?(true)
    }

    // MARK: Start at login

    var startsAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do { if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
            catch { lastEvent = LF("Open at login: %@", error.localizedDescription); Log.write("login item: \(error)") }
            objectWillChange.send()
        }
    }

    // MARK: Test hook

    /// For automated checks: `defaults write io.github.pela6905.speed-editor-keys allowTestPresses -bool true`, then post the
    /// distributed notification "io.github.pela6905.speed-editor-keys.press" with the key's storage name as object.
    private func listenForTestPresses() {
        guard UserDefaults.standard.bool(forKey: "allowTestPresses") else { return }
        Log.write("test presses enabled")
        DistributedNotificationCenter.default().addObserver(forName: .init("io.github.pela6905.speed-editor-keys.press"), object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated {
                guard let self, let name = note.object as? String else { return }
                if name == "CHECK_MENUS" { self.refreshResolveMenus(); return }
                if name == "OPEN_WINDOW" { self.showWindow?(); return }
                if name == "HAND_OVER" { self.handOverToResolve(); return }
                if name == "TAKE_BACK" { self.takeBackFromResolve(); return }
                if name.hasPrefix("RENDER:") { self.renderWindow?(String(name.dropFirst(7))); return }
                if name.hasPrefix("WHEEL:"), let v = Int32(name.dropFirst(6)) {
                    Log.write("test wheel \(v) in \(self.wheelMode.rawValue)")
                    self.wheelTurned(v)
                    return
                }
                guard let key = SpeedEditorKey(storageName: name) else { return }
                Log.write("test press \(name)")
                self.keyPressed(key)
            }
        }
    }
}
