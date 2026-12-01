import Foundation
import Testing
@testable import SpeedEditorCore

// Reference values from an independent Python port of Sylvain Munaut's algorithm.
@Test func authMatchesReference() {
    let vectors: [(UInt64, UInt64)] = [
        (0x0000000000000000, 0x3ae1206f97c10bc8),
        (0x0000000000000001, 0x2b9ab32bebf244c6),
        (0x0123456789abcdef, 0xe5c7b689e9967608),
        (0xfedcba9876543210, 0xc4a7da4761c769e8),
        (0xb3b7b10bdb52eaf8, 0x29c4b2d54d40b3d0),
        (0xffffffffffffffff, 0x61a3f6474ff236c6),
        (0x0000000000000007, 0x751bf623f42e0ade),
    ]
    for (challenge, expected) in vectors {
        #expect(SpeedEditorProtocol.authResponse(to: challenge) == expected)
    }
}

@Test func parsesKeyReport() {
    // IN and CAM 1 held.
    let r = SpeedEditorReport.parse([4, 0x07, 0, 0x33, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    #expect(r == .keys([.markIn, .cam1]))
    #expect(SpeedEditorReport.parse([4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) == .keys([]))
}

@Test func parsesWheelAndBattery() {
    #expect(SpeedEditorReport.parse([3, 2, 0x98, 0xfe, 0xff, 0xff, 0xff]) == .wheel(deviceMode: 2, value: -360))
    #expect(SpeedEditorReport.parse([7, 1, 63]) == .battery(charging: true, percent: 63))
    #expect(SpeedEditorReport.parse([3, 2]) == nil)
}

@Test func jogCountsFramesAndDropsRemainderAfterPause() {
    var w = WheelEngine()
    #expect(w.feed(20_000, at: 0) == nil)
    #expect(w.feed(1_000, at: 0.01) == .frames(1))
    #expect(w.feed(-41_000, at: 0.02) == .frames(-1))   // 500 left, -41000 → -40500 → -1 frame, -20000 left
    #expect(w.feed(-20_000, at: 1.0) == nil)            // pause: remainder dropped, -20000 alone is < 1 frame
    #expect(w.feed(10_000_000, at: 1.01) == .frames(WheelEngine.maxStepsPerReport))
}

@Test func shuttleStepsOnlyWhenLevelChanges() {
    var w = WheelEngine()
    w.mode = .shuttle
    #expect(w.feed(100, at: 0) == nil)
    #expect(w.feed(600, at: 0) == .shuttle(1))
    #expect(w.feed(700, at: 0) == nil)
    #expect(w.feed(-4096, at: 0) == .shuttle(-5))
    #expect(w.feed(0, at: 0) == .shuttle(0))
}

@Test func standardProfileCoversEveryKeyAndRoundTrips() throws {
    let p = Profile.standard
    #expect(p.keys.count == SpeedEditorKey.allCases.count, "\(p.keys.count) vs \(SpeedEditorKey.allCases.count)")
    #expect(p.action(for: .cam1).id == "rippleStartToPlayhead")
    #expect(p.action(for: .cam9).id == "pageCut")
    #expect(p.action(for: .cam2).id == "blade")
    let data = try JSONEncoder().encode(p)
    #expect(try JSONDecoder().decode(Profile.self, from: data) == p)
}

@Test func catalogIdsAreUniqueAndDefaultsExist() {
    let ids = Catalog.all.map(\.id)
    #expect(Set(ids).count == ids.count)
    for (_, id) in Catalog.defaultAssignments { #expect(ids.contains(id), "missing \(id)") }
}

@Test func standardProfileOnlyHoldsTheCamKeys() {
    let p = Profile.standard
    for key in SpeedEditorKey.allCases {
        let isCam = [SpeedEditorKey.cam1, .cam2, .cam3, .cam4, .cam5, .cam6, .cam7, .cam8, .cam9].contains(key)
        #expect((p.action(for: key).id != Action.unassigned.id) == isCam, "\(key.label)")
    }
}

@Test func upgradeEmptiesOldStandardKeysAndKeepsTheUsersOwn() {
    var p = Profile.standard
    p.version = 2
    for (key, id) in Catalog.version2Assignments { p.set(Catalog.action(id), for: key) }
    p.set(Catalog.action("pageFusion"), for: .cam9)   // the user's own choice
    p.set(Catalog.action("undo"), for: .closeUp)      // the user's own choice
    p.upgrade()
    #expect(p.action(for: .markIn).id == Action.unassigned.id)
    #expect(p.action(for: .jog).id == Action.unassigned.id)
    #expect(p.action(for: .cam9).id == "pageFusion")
    #expect(p.action(for: .closeUp).id == "undo")
    #expect(p.version == 3)
}

// Resolve ignores a key whose release comes in the same instant as its press (2026-11-30).
@Test func keyPacerWaitsBeforeEveryReleaseAndKeepsOrder() {
    var log: [String] = []
    var timers: [() -> Void] = []
    let pacer = KeyPacer(
        post: { log.append("\($0.down ? "down" : "up") \($0.stroke.keyCode)") },
        after: { delay, block in
            #expect(delay >= 0.001)
            log.append("wait")
            timers.append(block)
        })
    pacer.send(.k)
    pacer.send(.l, times: 2)
    // Nothing more may go out until the first wait is over.
    #expect(log == ["down 40", "wait"])
    while !timers.isEmpty { timers.removeFirst()() }
    #expect(log == ["down 40", "wait", "up 40",
                    "down 37", "wait", "up 37",
                    "down 37", "wait", "up 37"])
}

@Test func aMenuPickedFromTheListCountsAsTheStandardFunctionWithTheSameMenuPath() {
    let picked = Action.resolveMenu(["Trim", "Ripple", "Start to Playhead"])
    let standard = Catalog.action("rippleStartToPlayhead")
    #expect(standard.menuPath != nil, "catalogue action has no menu path")
    #expect(picked.id != standard.id)
    #expect(picked.isSameFunction(as: standard))
    #expect(!picked.isSameFunction(as: Catalog.action("rippleEndToPlayhead")))
    #expect(!Action.unassigned.isSameFunction(as: standard))
}
