import AppKit
import ApplicationServices
import SpeedEditorCore

/// Talks to DaVinci Resolve: its menus through Accessibility, a few layout-independent keys
/// through CGEvent, and quitting/starting it.
@MainActor
enum Resolve {
    static let bundleID = "com.blackmagic-design.DaVinciResolve"

    static var app: NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
    }
    static var isRunning: Bool { app != nil }
    static var isFrontmost: Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID }

    // MARK: Menus

    private static func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
    }
    private static func children(_ e: AXUIElement) -> [AXUIElement] {
        (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []
    }
    private static func title(_ e: AXUIElement) -> String { (attr(e, kAXTitleAttribute) as? String) ?? "" }

    private static func menuBar() -> AXUIElement? {
        guard let app else { return nil }
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        // Never let a busy Resolve freeze the app.
        AXUIElementSetMessagingTimeout(ax, 0.5)
        guard let bar = attr(ax, kAXMenuBarAttribute) else { return nil }
        return (bar as! AXUIElement)
    }

    /// Finds `name` among a menu element's items (looking through the AXMenu wrapper).
    private static func child(_ e: AXUIElement, named name: String) -> AXUIElement? {
        for c in children(e) {
            if title(c) == name { return c }
            if (attr(c, kAXRoleAttribute) as? String) == "AXMenu", let f = child(c, named: name) { return f }
        }
        return nil
    }

    enum MenuResult: Equatable { case ok, notFound(String), disabled, failed(Int32), noResolve, noPermission }

    /// Presses a menu item without opening the menu on screen. Looked up fresh every time,
    /// so a changed menu never leaves a stale reference behind.
    @discardableResult
    static func pressMenu(_ path: [String]) -> MenuResult {
        guard isRunning else { return .noResolve }
        guard hasAccessibility else { return .noPermission }
        guard var element = menuBar() else { return .failed(-1) }
        for part in path {
            guard let next = child(element, named: part) else { return .notFound(part) }
            element = next
        }
        if (attr(element, kAXEnabledAttribute) as? Bool) == false { return .disabled }
        let r = AXUIElementPerformAction(element, kAXPressAction as CFString)
        return r == .success ? .ok : .failed(r.rawValue)
    }

    /// Every clickable item in Resolve's menus (the Apple menu left out), for the key picker.
    static func allMenuItems() -> [[String]] {
        guard let bar = menuBar() else { return [] }
        var out: [[String]] = []
        func walk(_ e: AXUIElement, _ path: [String], depth: Int) {
            guard depth < 6 else { return }
            for c in children(e) {
                let role = (attr(c, kAXRoleAttribute) as? String) ?? ""
                guard role == "AXMenuItem" || role == "AXMenuBarItem" else { walk(c, path, depth: depth + 1); continue }
                let t = title(c)
                guard !t.isEmpty else { continue }
                let p = path + [t]
                let sub = children(c)
                if sub.isEmpty { out.append(p) } else { walk(c, p, depth: depth + 1) }
            }
        }
        for top in children(bar).dropFirst() { // skip the Apple menu
            let t = title(top)
            if t == "DaVinci Resolve" || t.isEmpty { continue }
            walk(top, [t], depth: 0)
        }
        return out
    }

    /// Menu paths from `paths` that Resolve's menus do not have, or nil when the menus could not be
    /// read at all (Resolve not running, no permission). An empty menu list never counts as "all present".
    static func missingMenuPaths(_ paths: [[String]]) -> [[String]]? {
        let existing = Set(allMenuItems().map { $0.joined(separator: " > ") })
        guard !existing.isEmpty, !paths.isEmpty else { return nil }
        return paths.filter { !existing.contains($0.joined(separator: " > ")) }
    }

    // MARK: Keys

    /// Resolve ignores a key released in the same instant it was pressed, so every key goes
    /// through the pacer. Its wait is a timer in common modes, like the device's own timers.
    private static let keySource = CGEventSource(stateID: .privateState)
    private static let pacer = KeyPacer(
        post: { event in
            var flags: CGEventFlags = []
            if event.stroke.shift { flags.insert(.maskShift) }
            if event.stroke.command { flags.insert(.maskCommand) }
            if event.stroke.option { flags.insert(.maskAlternate) }
            if event.stroke.control { flags.insert(.maskControl) }
            guard let e = CGEvent(keyboardEventSource: keySource, virtualKey: event.stroke.keyCode, keyDown: event.down) else { return }
            e.flags = flags
            e.post(tap: .cghidEventTap)
        },
        after: { delay, block in
            let t = Timer(timeInterval: delay, repeats: false) { _ in block() }
            RunLoop.main.add(t, forMode: .common)
        })

    static func send(_ stroke: KeyStroke, times: Int = 1) {
        pacer.send(stroke, times: times)
    }

    // MARK: Quit and start

    static func quit() { app?.terminate() }

    static func launch() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    // MARK: Permission

    static var hasAccessibility: Bool { AXIsProcessTrusted() }
    static func askForAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }
}
