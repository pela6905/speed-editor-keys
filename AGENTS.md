# AGENTS.md: Speed Editor Keys

What must never go wrong. Grows each time something goes wrong in a way that can happen again.

## Hard rules

- Everything that talks to the device runs on the main run loop: handshake, renewal, reports, LEDs. Another project renewed the handshake from a background thread and became unstable.
- The HID manager and timers are scheduled in `commonModes`, or the device stops while an alert or menu is open.
- Open the device with `kIOHIDOptionsTypeSeizeDevice`, and never release it on a failed handshake (`handshakeOrRetry()`), or Resolve takes it.
- Run Resolve's functions through its menus (Accessibility), not shortcuts. Characters such as `[` `]` differ between keyboard layouts.
- Every key goes through `KeyPacer`. Resolve drops a key that is released in the same instant it is pressed: space, arrows and J/K/L did nothing (found 2026-11-30). A 1 ms or 5 ms wait works, and the next press may follow at once. The wait is a timer in `commonModes`, never a `sleep` on the main thread. The test `keyPacerWaits…` has failed with the bug put back in.
- A comparison against Resolve's menus only counts if the menu list is non-empty (`missingMenuPaths` returns `nil` otherwise). Verified: without permission it says "could not read", not "0 missing".
- Compare actions with `isSameFunction(as:)`, never `==`: saved titles are in the language of the build that saved them.
- Tests that change something run in a throwaway Resolve project, never in a real one.
- Keep build output outside iCloud folders: iCloud adds file attributes that stop `codesign`.
- Sign with a Developer ID, not ad hoc, or macOS asks for Accessibility again after every build.

## Traps (found 2026-11-30)

- **Resolve only picks up a Speed Editor when it is plugged in or when Resolve starts.** Releasing it while Resolve runs leaves it dead in Resolve until reconnected. Hence hand-over and "Quit and restart Resolve" restart Resolve. Resolve's own log says "Keyboard connected." even while this app holds the device, so that line proves nothing.
- **The app takes only CAM 1-9 (decided 2026-12-01).** Resolve itself does IN, OUT, SPLIT, RIPL DEL, STOP/PLAY, CLOSE UP, DIS, PLACE ON TOP, CUT, TRANS, SRC O/WR and SYNC BIN. Never put a default function back on a key without first testing that Resolve does nothing with it. The app turns the wheel only if some key has a wheel mode.
- **Over Bluetooth, Resolve reads the Speed Editor itself even while this app holds it.** Found 2026-11-30: SYNC BIN (no function in the app) opened the Sync Bin on the Cut page. Every key then runs twice, in Resolve and in the app; STOP/PLAY cancels itself (play + stop). **Same over USB** (17:24): the app opened with `kIOHIDOptionsTypeSeizeDevice` without error, Resolve started afterwards, still has its own `IOHIDLibUserClient` on the device (see `ioreg`) and gets the keys. Seizing does not shut Resolve out when the app came first; it only shuts the app out when Resolve came first.
- **Plugging in USB while Resolve runs: Resolve wins** by 25–30 ms, also against an IOKit first-publish notification on a dedicated high-priority thread. Do not try again without new evidence; the fallback is the restart dialog.
- **Six keys cannot be reproduced** (CLOSE UP, SMTH CUT, LIVE O/WR, TRANS DUR, CUT, SYNC BIN): they are Cut page toolbar buttons (`btnSmoothCut`, `btnFirstCutToolbarCloseUp` …) without menu items or keyboard commands, and Resolve's window content is not exposed to Accessibility. VIDEO ONLY / AUDIO ONLY go through Timeline › Source Track Selector.
- `.none` on an `Action?` is Swift's "no value", not "no function"; hence `Action.unassigned`.
- Resolve lets go of the device before its process has ended; starting it again too early does nothing (`launchResolveWhenGone`).
- Over Bluetooth, reports sometimes pause for more than 200 ms; that is normal batching.

## Build and test

- `./build.sh` runs the tests, builds, signs. `--install` installs. `--universal` for release.
- `./docs/build.sh` rebuilds the manual; it stops if a function has no explanation.
- Test hooks: see CONTRIBUTING.md.
