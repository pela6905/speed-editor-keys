// What a key can do, the built-in catalogue of Resolve functions, and the saved profile.
import Foundation

/// A keyboard key as macOS virtual key code plus modifiers. Used only for keys that mean the
/// same on every layout (arrows, space, J/K/L, Esc); everything else goes through Resolve's menus.
public struct KeyStroke: Codable, Hashable, Sendable {
    public var keyCode: UInt16
    public var shift = false
    public var command = false
    public var option = false
    public var control = false

    public init(_ keyCode: UInt16, shift: Bool = false, command: Bool = false, option: Bool = false, control: Bool = false) {
        self.keyCode = keyCode; self.shift = shift; self.command = command; self.option = option; self.control = control
    }

    public static let left = KeyStroke(123), right = KeyStroke(124), up = KeyStroke(126), down = KeyStroke(125)
    public static let space = KeyStroke(49), escape = KeyStroke(53)
    public static let j = KeyStroke(38), k = KeyStroke(40), l = KeyStroke(37)
}

public enum ActionKind: Codable, Hashable, Sendable {
    case none
    /// A Resolve menu item, e.g. ["Timeline", "Razor"]. Pressed through Accessibility.
    case menu([String])
    case keystroke(KeyStroke)
    case wheelMode(WheelMode)
}

public struct Action: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var kind: ActionKind
    /// While the key is held, turning the wheel nudges the selected edit one frame per step.
    public var nudgeWithWheel: Bool

    public init(id: String, title: String, kind: ActionKind, nudgeWithWheel: Bool = false) {
        self.id = id; self.title = title; self.kind = kind; self.nudgeWithWheel = nudgeWithWheel
    }

    public static let unassigned = Action(id: "none", title: L("No function"), kind: .none)

    /// Any Resolve menu item picked from the live list.
    public static func resolveMenu(_ path: [String]) -> Action {
        Action(id: "menu:" + path.joined(separator: " > "), title: path.joined(separator: " › "), kind: .menu(path))
    }

    public var menuPath: [String]? { if case .menu(let p) = kind { p } else { nil } }

    /// The title to show: from the built-in list when the action comes from there (so it follows the
    /// user's language), otherwise the saved title (a Resolve menu path).
    public var displayTitle: String {
        if id == Action.unassigned.id { return Action.unassigned.title }
        return Catalog.all.first { $0.id == id }?.title ?? title
    }

    /// Same function, whatever language the saved title is in, and whether it came from the
    /// built-in list or was picked from Resolve's menus: two menu actions with the same menu path
    /// are the same function.
    public func isSameFunction(as other: Action) -> Bool {
        if let a = menuPath, let b = other.menuPath { return a == b }
        return id == other.id && kind == other.kind
    }
}

public struct ActionCategory: Sendable, Identifiable {
    public var id: String { name }
    public let name: String
    public let actions: [Action]
}

public enum Catalog {
    private static func m(_ id: String, _ title: String, _ path: String, nudge: Bool = false) -> Action {
        Action(id: id, title: title, kind: .menu(path.components(separatedBy: " > ")), nudgeWithWheel: nudge)
    }
    private static func k(_ id: String, _ title: String, _ stroke: KeyStroke) -> Action {
        Action(id: id, title: title, kind: .keystroke(stroke))
    }

    public static let categories: [ActionCategory] = [
        ActionCategory(name: L("Edit"), actions: [
            m("blade", L("Blade at playhead"), "Timeline > Razor"),
            m("rippleDelete", L("Ripple delete (remove, close gap)"), "Edit > Ripple Delete"),
            m("rippleCut", L("Ripple cut (cut, close gap)"), "Edit > Ripple Cut"),
            m("deleteSelected", L("Delete (leave gap)"), "Edit > Delete Selected"),
            m("insert", L("Insert"), "Edit > Insert"),
            m("overwrite", L("Overwrite"), "Edit > Overwrite"),
            m("replace", L("Replace"), "Edit > Replace"),
            m("placeOnTop", L("Place on top"), "Edit > Place on Top"),
            m("rippleOverwrite", L("Ripple overwrite"), "Edit > Ripple Overwrite"),
            m("append", L("Append to end of timeline"), "Edit > Append to End of Timeline"),
            m("addTransition", L("Add transition"), "Timeline > Add Transition"),
            m("swapLeft", L("Swap with clip on the left"), "Edit > Swap Clips Towards Left"),
            m("swapRight", L("Swap with clip on the right"), "Edit > Swap Clips Towards Right"),
            m("freezeFrame", L("Freeze frame"), "Clip > Clip Speed > Freeze Frame"),
            m("undo", L("Undo"), "Edit > Undo"),
            m("redo", L("Redo"), "Edit > Redo"),
        ]),
        ActionCategory(name: L("Trim"), actions: [
            m("trimStart", L("Trim start to playhead"), "Trim > Trim Start"),
            m("trimEnd", L("Trim end to playhead"), "Trim > Trim End"),
            m("rippleStartToPlayhead", L("Ripple start to playhead"), "Trim > Ripple > Start to Playhead"),
            m("rippleEndToPlayhead", L("Ripple end to playhead"), "Trim > Ripple > End to Playhead"),
            m("selectRippleIn", L("Select nearest in point, trim with wheel"), "Trim > Select Nearest Edit To > Ripple In", nudge: true),
            m("selectRippleOut", L("Select nearest out point, trim with wheel"), "Trim > Select Nearest Edit To > Ripple Out", nudge: true),
            m("selectRoll", L("Roll: select nearest edit, move with wheel"), "Trim > Select Nearest Edit To > Roll", nudge: true),
            m("selectSlip", L("Slip: select nearest clip, move with wheel"), "Trim > Select Nearest Clip To > Slip", nudge: true),
            m("selectSlide", L("Slide: select nearest clip, move with wheel"), "Trim > Select Nearest Clip To > Slide", nudge: true),
            m("nudgeLeft", L("Nudge one frame left"), "Trim > Nudge > One Frame Left"),
            m("nudgeRight", L("Nudge one frame right"), "Trim > Nudge > One Frame Right"),
            m("normalMode", L("Selection tool"), "Trim > Normal Edit Mode"),
            m("trimMode", L("Trim tool"), "Trim > Trim Mode"),
            m("bladeMode", L("Blade tool"), "Trim > Blade Edit Mode"),
        ]),
        ActionCategory(name: L("Mark"), actions: [
            m("markIn", L("Mark in"), "Mark > Mark In"),
            m("markOut", L("Mark out"), "Mark > Mark Out"),
            m("clearInOut", L("Clear in and out"), "Mark > Clear In and Out"),
            m("addMarker", L("Add marker (blue)"), "Mark > Add Marker > Blue"),
            m("addMarkerRed", L("Add marker (red)"), "Mark > Add Marker > Red"),
            m("deleteMarker", L("Delete marker"), "Mark > Delete Marker"),
            m("selectAll", L("Select all"), "Edit > Select All"),
            m("deselectAll", L("Deselect all"), "Edit > Deselect All"),
            m("linkedSelection", L("Linked selection on/off"), "Timeline > Linked Selection"),
            m("videoOnly", L("Video only for edits (audio tracks on/off)"), "Timeline > Source Track Selector > Select/Deselect All Audio Tracks"),
            m("audioOnly", L("Audio only for edits (video tracks on/off)"), "Timeline > Source Track Selector > Select/Deselect All Video Tracks"),
        ]),
        ActionCategory(name: L("Playback"), actions: [
            k("playStop", L("Play / stop"), .space),
            m("stop", L("Stop"), "Playback > Stop"),
            m("playReverse", L("Play reverse"), "Playback > Play Reverse"),
            m("playAround", L("Play around playhead"), "Playback > Play Around/To > Play Around Current Frame"),
            k("frameBack", L("One frame back"), .left),
            k("frameForward", L("One frame forward"), .right),
            k("previousEdit", L("Previous edit"), .up),
            k("nextEdit", L("Next edit"), .down),
            k("escape", L("Esc"), .escape),
        ]),
        ActionCategory(name: L("Pages"), actions: [
            m("pageMedia", L("Go to Media page"), "Workspace > Switch to Page > Media"),
            m("pageCut", L("Go to Cut page"), "Workspace > Switch to Page > Cut"),
            m("pageEdit", L("Go to Edit page"), "Workspace > Switch to Page > Edit"),
            m("pageFusion", L("Go to Fusion page"), "Workspace > Switch to Page > Fusion"),
            m("pageColor", L("Go to Color page"), "Workspace > Switch to Page > Color"),
            m("pageFairlight", L("Go to Fairlight page"), "Workspace > Switch to Page > Fairlight"),
            m("pageDeliver", L("Go to Deliver page"), "Workspace > Switch to Page > Deliver"),
        ]),
        ActionCategory(name: L("View"), actions: [
            m("cinemaViewer", L("Full-screen viewer"), "Workspace > Viewer Mode > Cinema Viewer"),
            m("sourceTimelineViewer", L("Toggle source / timeline viewer"), "View > Source/Timeline Viewer"),
            m("sourceClipTape", L("Toggle source clip / source tape"), "View > Source Clip/Source Tape"),
            m("snapping", L("Snapping on/off"), "Timeline > Snapping"),
            m("zoomFit", L("Zoom timeline to fit"), "View > Zoom > Zoom to Fit"),
            m("zoomIn", L("Zoom timeline in"), "View > Zoom > Zoom In"),
            m("zoomOut", L("Zoom timeline out"), "View > Zoom > Zoom Out"),
            m("matchFrame", L("Match frame"), "Timeline > Match Frame"),
        ]),
        ActionCategory(name: L("Wheel"), actions: [
            Action(id: "wheelJog", title: L("Wheel: JOG (frame by frame)"), kind: .wheelMode(.jog)),
            Action(id: "wheelShuttle", title: L("Wheel: SHTL (shuttle)"), kind: .wheelMode(.shuttle)),
            Action(id: "wheelScroll", title: L("Wheel: SCRL (fast, second by second)"), kind: .wheelMode(.scroll)),
        ]),
    ]

    public static let all: [Action] = categories.flatMap(\.actions)
    public static func action(_ id: String) -> Action { all.first { $0.id == id } ?? .unassigned }

    /// Every menu path the catalogue relies on, for the startup check against Resolve's live menus.
    public static var menuPaths: [[String]] { all.compactMap(\.menuPath) }

    /// The key layout the app starts with. Native keys keep (close to) their Resolve meaning,
    /// the CAM keys get a suggested Edit-page set.
    public static let defaultAssignments: [SpeedEditorKey: String] = [
        .cam1: "rippleStartToPlayhead", .cam2: "blade", .cam3: "rippleEndToPlayhead",
        .cam4: "trimStart", .cam5: "trimEnd",
        .cam6: "pageEdit", .cam7: "zoomIn", .cam8: "zoomOut", .cam9: "pageCut",
    ]

    /// The layout of versions 1 and 2, when the app also took keys Resolve handles itself.
    /// Only used to recognise those old defaults when a saved profile is upgraded.
    static let version2Assignments: [SpeedEditorKey: String] = [
        .smartInsert: "insert", .append: "append", .rippleOverwrite: "rippleOverwrite",
        .placeOnTop: "placeOnTop", .sourceOverwrite: "overwrite",
        .markIn: "markIn", .markOut: "markOut",
        .trimIn: "selectRippleIn", .trimOut: "selectRippleOut", .roll: "selectRoll",
        .slipSource: "selectSlip", .slipDestination: "selectSlide",
        .dissolve: "addTransition", .transition: "addTransition",
        .source: "sourceClipTape", .timeline: "sourceTimelineViewer",
        .shuttle: "wheelShuttle", .jog: "wheelJog", .scroll: "wheelScroll",
        .escape: "undo", .audioLevel: "addMarker", .fullView: "cinemaViewer",
        .split: "blade", .snap: "snapping", .rippleDelete: "rippleDelete",
        .stopPlay: "playStop", .videoOnly: "videoOnly", .audioOnly: "audioOnly",
    ]
}

/// The user's key layout. Saved as JSON; unknown keys in the file are ignored.
public struct Profile: Codable, Equatable, Sendable {
    /// 2: VIDEO ONLY and AUDIO ONLY got standard functions (2026-11-30).
    /// 3: Resolve reads the Speed Editor itself, so the app only keeps the CAM keys (2026-12-01).
    public static let currentVersion = 3
    public var version = Profile.currentVersion
    public var keys: [String: Action]
    /// 1.0 = Resolve's own JOG speed (as measured by koosoli). Default 0.5 felt right in use.
    public var jogSensitivity: Double = 0.5

    public init(keys: [String: Action], jogSensitivity: Double = 0.5) {
        self.keys = keys; self.jogSensitivity = jogSensitivity
    }

    public static var standard: Profile {
        var keys: [String: Action] = [:]
        for key in SpeedEditorKey.allCases {
            keys[key.storageName] = Catalog.defaultAssignments[key].map(Catalog.action) ?? .unassigned
        }
        return Profile(keys: keys)
    }

    /// Brings a profile saved by an older version up to date. Version 3 empties every key that still
    /// has its old standard function (Resolve does that itself); keys the user changed are left alone.
    public mutating func upgrade() {
        if version < 3 {
            for key in SpeedEditorKey.allCases {
                if let old = Catalog.version2Assignments[key], action(for: key).id == old { set(.unassigned, for: key) }
            }
        }
        version = Profile.currentVersion
    }

    public func action(for key: SpeedEditorKey) -> Action { keys[key.storageName] ?? .unassigned }
    public mutating func set(_ action: Action, for key: SpeedEditorKey) { keys[key.storageName] = action }
    public func standardAction(for key: SpeedEditorKey) -> Action { Catalog.defaultAssignments[key].map(Catalog.action) ?? .unassigned }
}
