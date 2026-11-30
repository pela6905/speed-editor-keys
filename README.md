# Speed Editor Keys

Choose what every key on your **DaVinci Resolve Speed Editor** does in DaVinci Resolve, on the Mac.

The nine camera keys (CAM 1–9) only matter when you edit multicam. This menu bar app lets you give them, and every other key, the functions you actually use: blade, ripple delete, trim to playhead, switch page, markers, any of Resolve's thousand-plus menu items.

![The window where you choose a function for each key](docs/images/window.png)

> **Unofficial.** Not made, supported or endorsed by Blackmagic Design. DaVinci Resolve and Speed Editor are trademarks of Blackmagic Design.

## What it does

- Takes over the Speed Editor over **USB or Bluetooth** and handles its handshake.
- Out of the box the keys do roughly what they do in Resolve, tuned for the **Edit page**. Change any key in a window: click it (or press it), pick a function.
- The jog wheel works in **JOG**, **SHTL** and **SCRL**. Hold TRIM IN, TRIM OUT, ROLL, SLIP SRC or SLIP DEST and the wheel trims or slips one frame per step.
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
brew install --cask pela6905/tap/speed-editor-keys
```

On first start, allow the app under **System Settings › Privacy & Security › Accessibility**. It turns on *Open at login* by itself, because it has to start **before** Resolve (see below).

The full manual, with pictures, every key and a searchable index of all functions: [docs/manual.html](docs/manual.html) (also as [Word](docs/manual.docx)).

## How it works, and its limits

Resolve opens the Speed Editor **exclusively**: while Resolve has it, no other app can even listen to it. And macOS does not let an ordinary app create a virtual Speed Editor to pass keys on to Resolve (that needs a special Apple entitlement). So this app takes the whole device before Resolve does, and does every key's job itself through Resolve's menus.

That has consequences:

| Situation | What happens |
|---|---|
| Resolve starts before the app | Resolve gets the device. The app offers to restart Resolve, and then takes over. |
| You plug the USB cable in while Resolve runs | Resolve always wins that race (by about 30 ms). Same restart offer. Leave the cable in, or use only Bluetooth. |
| You want Resolve's own Speed Editor functions (for example on the Cut page) | Menu › *Hand Speed Editor to Resolve*. Resolve restarts and takes it. *Take back* restarts it again. Resolve only picks up a Speed Editor when it is plugged in or when Resolve starts. |
| Six Cut page functions (Close Up, Smooth Cut, Live Overwrite, transition duration, Cut, Sync Bin) | Not reachable: they are only buttons on the Cut page, with no menu item or keyboard command. These keys start out free for your own functions. |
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
