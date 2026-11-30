// Sends key presses to Resolve one at a time, with a short wait between press and release.
import Foundation

/// Resolve throws away a key whose release arrives in the same instant as its press: nothing
/// happens, not even for space or the arrows. Tried 2026-11-30: no wait between press and
/// release did nothing, 1 ms and 5 ms worked, and presses may follow each other without a wait.
///
/// The pacer holds every release back by `releaseDelay` and keeps presses in order, so a K sent
/// before an L is released before the L is pressed. It never sleeps: the wait is handed to
/// `after`, so the main run loop (and the Speed Editor on it) keeps running.
public final class KeyPacer {
    public struct Event: Equatable, Sendable {
        public let stroke: KeyStroke
        public let down: Bool
        public init(_ stroke: KeyStroke, down: Bool) { self.stroke = stroke; self.down = down }
    }

    public static let releaseDelay: TimeInterval = 0.005

    private let post: (Event) -> Void
    private let after: (TimeInterval, @escaping () -> Void) -> Void
    private var pending: [Event] = []
    private var waiting = false

    /// `post` sends one event; `after` runs its block once the given time has passed.
    public init(post: @escaping (Event) -> Void, after: @escaping (TimeInterval, @escaping () -> Void) -> Void) {
        self.post = post
        self.after = after
    }

    public func send(_ stroke: KeyStroke, times: Int = 1) {
        for _ in 0..<max(1, times) {
            pending.append(Event(stroke, down: true))
            pending.append(Event(stroke, down: false))
        }
        pump()
    }

    private func pump() {
        while !waiting, !pending.isEmpty {
            let e = pending.removeFirst()
            post(e)
            if e.down {
                waiting = true
                after(Self.releaseDelay) { [weak self] in
                    guard let self else { return }
                    self.waiting = false
                    self.pump()
                }
            }
        }
    }
}
