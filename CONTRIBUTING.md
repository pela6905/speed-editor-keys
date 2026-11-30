# Contributing

Bug reports, translations and fixes are welcome. Please open an issue first for larger changes.

## Layout

| Path | What |
|---|---|
| `Sources/SpeedEditorCore` | The device protocol (handshake, keys, LEDs, wheel), the function list (`Catalog`), the saved profile and the wheel maths. No AppKit; covered by `swift test`. |
| `Sources/SpeedEditorApp` | The menu bar app: the device connection (`Device.swift`), Resolve control through its menus and a few keys (`Resolve.swift`), the window. |
| `Resources/<lang>.lproj` | Translations. The English text is the key. |
| `docs/` | The manual. `docs/build.sh` builds `manual.html` and `manual.docx` from the source. |
| `tools/` | Small helpers for the docs build. |
| `release.sh` | Signed, notarised release build and Homebrew cask. |

## Rules that keep it stable

- Everything that talks to the device runs on the main run loop, in common modes. No background thread touches `IOHIDDevice`.
- The device is opened with `kIOHIDOptionsTypeSeizeDevice` and never let go when a handshake fails (Resolve would take it).
- Resolve's functions go through its menus, not keyboard shortcuts: shortcuts break on non-US keyboard layouts. Keys are only used for arrows, space, J/K/L and Esc.
- A check against Resolve's menus only counts if the menu list was actually read (`missingMenuPaths` returns `nil` otherwise).
- More in [AGENTS.md](AGENTS.md).

## Adding a function

Add it to `Catalog` in `Sources/SpeedEditorCore/Actions.swift` with `L("English title")`, add the Swedish title to `Resources/sv.lproj/Localizable.strings`, and an explanation to `docs/build/innehall.js`. Then run `swift test` and `./docs/build.sh`; both stop if something is missing.

## Adding a language

Copy `Resources/sv.lproj` to `Resources/<code>.lproj`, translate the right-hand sides, and add the code to `CFBundleLocalizations` in `build.sh`. Note that the app finds Resolve's functions by their **English** menu names; supporting a non-English Resolve would need a table of menu names per language.

## Testing without pressing keys

`defaults write io.github.pela6905.speed-editor-keys allowTestPresses -bool true`, restart the app, then post the distributed notification `io.github.pela6905.speed-editor-keys.press` with a key name (`CAM_2`), `WHEEL:<value>`, `CHECK_MENUS`, `HAND_OVER` or `TAKE_BACK` as the object. The log is `~/Library/Logs/Speed Editor Keys.log`. Turn it off again with `-bool false`.
