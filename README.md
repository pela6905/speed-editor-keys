# Speed Editor Keys

Give the nine camera keys (CAM 1-9) on your **DaVinci Resolve Speed Editor** real functions in DaVinci Resolve, on the Mac.

Resolve uses CAM 1-9 only for multicam editing, and Blackmagic does not let you change them. This menu bar app does: pick a trim, blade, zoom or page switch for each key and it runs the matching Resolve menu item when you press the key.

![The window where you choose a function for each key](docs/images/window.png)

> **Unofficial.** Not made, supported or endorsed by Blackmagic Design. DaVinci Resolve and Speed Editor are trademarks of Blackmagic Design.

## What it does

- Takes **CAM 1-9** over **USB or Bluetooth** and handles the Speed Editor's handshake. Out of the box they are: ripple start to playhead, blade, ripple end to playhead, trim start, trim end, go to Edit page, zoom in, zoom out, go to Cut page. Change any of them in a window: click the key (or press it), pick a function.
- **Every other key and the jog wheel are left alone.** Resolve reads them itself, even while the app runs, so they do what they always did. You can still give them a function in the app, but then both Resolve's function and yours run.
- Runs Resolve's functions through its **menus** (via macOS Accessibility), so it works with any keyboard layout and needs no shortcuts.
- Survives sleep, cable unplugging and Bluetooth switching; renews the handshake every nine minutes.
- English and Swedish user interface; more languages welcome.

![The default layout](docs/images/tangentbord.png)

## Requirements

- macOS 14 Sonoma or later. Release builds run on Apple silicon and Intel; only Apple silicon has been tested.
- DaVinci Resolve or Resolve Studio 20 or 21 (developed with Resolve Studio 21.2), with its **interface language set to English**. The app finds functions by their English menu names.
- A DaVinci Resolve Speed Editor.

## Install

Download `Speed Editor Keys.zip` from [Releases](../../releases), unzip it and move the app to Applications. Or with Homebrew:

```bash
brew tap pela6905/tap
brew trust --cask pela6905/tap/speed-editor-keys
brew install --cask pela6905/tap/speed-editor-keys
```

Recent Homebrew versions refuse casks from third-party taps until you trust them, which is what the `brew trust` line does.

On first start, allow the app under **System Settings › Privacy & Security › Accessibility**. It turns on *Open at login* by itself, because it has to start **before** Resolve (see below).

The full manual, with pictures, every key and a searchable index of all functions: [docs/manual.html](docs/manual.html) (also as [Word](docs/manual.docx)).

## How it works, and its limits

Resolve reads the Speed Editor even when another app holds it, so ordinary keys and the wheel reach Resolve either way. The camera keys are different: Resolve does nothing with them, so the app does. macOS does not let an ordinary app create a virtual Speed Editor, so the app has to be the one that talks to the device. For that it must be **running before Resolve starts**.

| Situation | What happens |
|---|---|
| Resolve starts before the app | Resolve gets the device and the camera keys do nothing. The app offers to restart Resolve, and then takes over. |
| You plug the USB cable in while Resolve runs | Resolve always wins that race (by about 30 ms). Same restart offer. Leave the cable in, or use only Bluetooth. |
| You want the Speed Editor exactly as from the factory for a while | Menu > *Hand Speed Editor to Resolve*. Resolve restarts and takes it. *Take back* restarts it again. |
| Pressing the jog wheel | Sends nothing; cannot be used. |
| Resolve in another language | Menu names differ, so functions are not found. The window lists what is missing. |

Tested on one Mac (Apple silicon, macOS 27) with one Speed Editor (firmware 1.5.2) and Resolve Studio 21.2. Reports from other set-ups are welcome.

## Build from source

Needs Xcode 16 or later.

```bash
./build.sh              # builds dist/Speed Editor Keys.app (tests run first)
./build.sh --install    # also copies it to /Applications and starts it
./docs/build.sh         # rebuilds the manual from the source (needs Node.js)
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for how the code is laid out, how to add a language and how to test without pressing keys.

## Credits

- The Speed Editor's authentication algorithm and its key and LED tables were reverse engineered and published by **Sylvain Munaut** ([blackmagic-misc](https://github.com/smunaut/blackmagic-misc), Apache-2.0). This app re-implements them; see [NOTICE](NOTICE).
- The wheel figures (about 20,500 units per frame in JOG) come from measurements published by Olivier Koos in [SpeedEditorStudio](https://github.com/koosoli/SpeedEditorStudio). No code was taken from it.

## Licence

[MIT](LICENSE). Use it, change it, share it.
