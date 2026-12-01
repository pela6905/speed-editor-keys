// The manual's chapters as blocks. **bold** is marked with double asterisks.
const { catalog, keyLabels, standard } = require('./lasin');
const { forklaring, friKnapp, resolveEgen, layout, felsokning } = require('./innehall');
const { fonsterForklaring } = require('./bilder');

function funktionsIndex() {
  const std = standard(), labels = keyLabels();
  const knapparFor = {};
  for (const [k, id] of Object.entries(std)) (knapparFor[id] = knapparFor[id] || []).push(labels[k]);
  const rader = [];
  for (const cat of catalog()) {
    for (const f of cat.funktioner) {
      if (!forklaring[f.id]) throw new Error('Explanation missing for ' + f.id);
      const hur = f.typ === 'meny' ? f.vag.join(' › ') : f.typ === 'tangent' ? 'Key: ' + ({ space: 'space bar', left: 'left arrow', right: 'right arrow', up: 'up arrow', down: 'down arrow', escape: 'Esc' }[f.tangent] || f.tangent) : 'The app\'s own wheel mode';
      rader.push({ kategori: cat.namn, titel: f.titel, text: forklaring[f.id], hur, knapp: (knapparFor[f.id] || []).join(', '), hjulTrim: !!f.hjulTrim });
    }
  }
  return rader;
}

function knappTabell() {
  const std = standard(), labels = keyLabels();
  const titel = {};
  for (const c of catalog()) for (const f of c.funktioner) titel[f.id] = f.titel;
  const grupp = (namn, rows) => ({
    namn,
    rader: rows.flat().map((k) => {
      const id = std[k];
      return id ? [labels[k], titel[id], forklaring[id]] : [labels[k], 'Resolve\'s own', friKnapp[k] || resolveEgen];
    }),
  });
  return [
    grupp('Left section: editing in and trimming', layout.vanster),
    grupp('Middle: the camera keys and the most used ones', layout.mitten),
    grupp('Right section: the viewer and the wheel modes', layout.hoger),
  ];
}

function kapitel() {
  const index = funktionsIndex();
  return [
    { id: 'what', titel: 'What the app does', block: [
      { p: 'Speed Editor Keys is a small app in the macOS menu bar. It lets you decide what each key on your DaVinci Resolve Speed Editor does. It is most useful for the camera keys CAM 1 to CAM 9, which Resolve otherwise only uses for multicam editing.' },
      { bild: 'flode', text: 'How a key press travels from the Speed Editor to Resolve.' },
      { p: 'When you press a key, the app reads which key it was, looks up the function you gave it, and then clicks the matching menu item in Resolve. It is the same as clicking in Resolve\'s menus yourself, only faster.' },
      { p: 'Resolve reads all of the Speed Editor\'s ordinary keys itself, even while the app runs. So the app only touches the camera keys CAM 1 to CAM 9, which Resolve does nothing with. Every other key and the wheel do what they have always done in Resolve.' },
      { not: 'This is an unofficial app. It is not made, supported or endorsed by Blackmagic Design. DaVinci Resolve and Speed Editor are trademarks of Blackmagic Design.' },
    ]},
    { id: 'requirements', titel: 'Requirements', block: [
      { punkter: [
        'A Mac with Apple silicon or Intel and macOS 14 Sonoma or later.',
        'DaVinci Resolve or DaVinci Resolve Studio, version 20 or 21 (built and tested with Resolve Studio 21.2).',
        'Resolve\'s interface language set to **English**. The app finds functions by their English menu names.',
        'A DaVinci Resolve Speed Editor, over USB or paired over Bluetooth.',
      ]},
    ]},
    { id: 'quickstart', titel: 'Quick start', block: [
      { steg: [
        'Plug in the Speed Editor\'s USB cable, or switch it on and use Bluetooth.',
        'Start Speed Editor Keys before Resolve. Check that the menu bar icon is a **filled dial**: the app is connected.',
        'Start DaVinci Resolve and open a project on the Edit page.',
        'Click in the Resolve window so it is in front. Press the keys.',
        'To change what a key does: click the icon and choose **Edit keys…**.',
      ]},
      { not: 'The app must be running **before** Resolve starts. With "Open at login" turned on, that takes care of itself.' },
    ]},
    { id: 'setup', titel: 'First-time setup', block: [
      { h3: 'Install' },
      { p: 'Put **Speed Editor Keys** in your Applications folder (or install it with Homebrew, see the README). It has no Dock icon, only an icon in the menu bar at the top right.' },
      { h3: 'Give the app the Accessibility permission' },
      { p: 'Without it the app cannot click Resolve\'s menu items. You do this once.' },
      { steg: [
        'Open **System Settings**.',
        'Choose **Privacy & Security** and then **Accessibility**.',
        'Turn on **Speed Editor Keys**. If it is not in the list: click the plus sign, choose Applications and then Speed Editor Keys.',
      ]},
      { h3: 'Open at login' },
      { p: 'The app turns on **Open at login** the first time it starts. You can check it in the icon menu. This makes the app start before Resolve every time you log in, which is what makes the keys work. macOS may ask you to approve it.' },
      { h3: 'Bluetooth' },
      { p: 'Pair the Speed Editor with your Mac in System Settings › Bluetooth (see Blackmagic\'s manual for the pairing steps). When the cable is plugged in, the Speed Editor turns its Bluetooth off and uses the cable. If the cable is pulled, the app switches to Bluetooth on its own within a few seconds.' },
    ]},
    { id: 'start', titel: 'Starting, stopping and the window', block: [
      { tabell: { rubriker: ['You want to', 'Do this'], rader: [
        ['Start the app', 'It starts at login. Otherwise: open Applications and double-click Speed Editor Keys.'],
        ['Open the window where you change functions', 'Click the menu bar icon and choose **Edit keys…**. Or double-click the app in Applications.'],
        ['Close the window', 'Click the red dot at the top left. The app keeps running in the menu bar.'],
        ['Work on the Cut page with Resolve\'s own keys', 'Click the icon and choose **Hand Speed Editor to Resolve (restarts Resolve)…**. Resolve restarts and takes over the Speed Editor.'],
        ['Go back to your own functions', 'Click the icon and choose **Take back Speed Editor (restarts Resolve)…**. If you quit Resolve, the app takes the Speed Editor back by itself.'],
        ['Stop the app completely', 'Click the icon and choose **Quit Speed Editor Keys**. If Resolve is running, the app offers to restart Resolve, because Resolve only picks up the Speed Editor when it is plugged in or when Resolve starts.'],
      ]}},
    ]},
    { id: 'icon', titel: 'The menu bar icon', block: [
      { bild: 'ikoner', text: 'The icon shows how things are.' },
      { p: 'Clicking the icon shows a menu with:' },
      { punkter: [
        'The status line, for example "Connected via USB", and the battery level when the Speed Editor reports it.',
        '**Hand Speed Editor to Resolve (restarts Resolve)…** when the app is connected and Resolve is running.',
        '**Take back Speed Editor (restarts Resolve)…** when Resolve has the device.',
        '**Edit keys…** opens the window.',
        '**Open at login** turns starting at login on or off.',
        '**Quit Speed Editor Keys** quits the app.',
      ]},
    ]},
    { id: 'startorder', titel: 'Why the app must start before Resolve', block: [
      { bild: 'startordning', text: 'Whoever starts first gets the Speed Editor.' },
      { p: 'Resolve locks the Speed Editor for itself as soon as it sees it. If Resolve gets there first, the app cannot reach it, and the keys do Resolve\'s own things instead of yours. The icon then becomes a warning triangle.' },
      { p: 'Resolve gets there first in two situations:' },
      { punkter: [
        'Resolve was started before the app. Happens if "Open at login" is off, or if you start Resolve very quickly after logging in.',
        'You plugged in the USB cable while Resolve was running. Resolve always wins that race. Leave the cable plugged in, or use only Bluetooth.',
      ]},
      { p: 'In both cases a dialog asks whether to restart Resolve. If you answer **Restart Resolve**, Resolve quits (asking you to save first), the app takes the Speed Editor and Resolve starts again. If you answered **Not now**, you can do the same later from the icon menu.' },
    ]},
    { id: 'cutpage', titel: 'The Cut page and the Edit page', block: [
      { p: 'Resolve\'s own keys, including the six that only belong to the Cut page (Close Up, Smooth Cut, Live Overwrite, transition duration, Cut and Sync Bin), work as usual on both pages, because the app does not touch them. The camera keys do what you chose, on either page.' },
      { p: 'If you want the Speed Editor exactly as from the factory for a while, camera keys included, hand it to Resolve. That needs a restart of Resolve, because Resolve only picks up the Speed Editor when it is plugged in or when Resolve starts.' },
      { steg: [
        'Click the icon and choose **Hand Speed Editor to Resolve (restarts Resolve)…**. Resolve asks you to save and restarts. The icon becomes a pause symbol.',
        'Work on the Cut page. The Speed Editor now does exactly what Resolve decides.',
        'To get your own functions back: click the icon and choose **Take back Speed Editor (restarts Resolve)…**.',
      ]},
      { not: 'If you quit Resolve while the Speed Editor is handed over, the app takes it back by itself. Your functions apply the next time you start Resolve.' },
    ]},
    { id: 'change', titel: 'Changing what a key does', block: [
      { bild: 'fonster', text: 'The window where you change functions.' },
      { numrerad: fonsterForklaring },
      { h3: 'Step by step' },
      { steg: [
        'Click the menu bar icon and choose **Edit keys…**.',
        'Click the key you want to change in the picture. You can also press it on the Speed Editor while the window is in front.',
        'Search or browse the list on the right and click the function you want. It applies at once; there is nothing to save.',
        'Click **Try in Resolve** to see what it does. Resolve comes to the front and runs the function once.',
        'Go to Resolve and press the key.',
      ]},
      { punkter: [
        'Keys you have changed turn teal in the picture. Below the function name you see the default, with a **Reset** button next to it.',
        '**No function** makes the key do nothing.',
        '**Reset all keys…** at the bottom gives every key its default function back. It asks first.',
        'Everything is saved by itself in **profile.json** (see Good to know).',
      ]},
    ]},
    { id: 'keys', titel: 'All keys and what they do by default', block: [
      { bild: 'tangentbord', text: 'The default functions. Orange: the camera keys. Grey with a dashed border: Resolve\'s own keys.' },
      { p: 'The tables show what each key does when the app is new. The camera keys have functions from the app. All other keys are "Resolve\'s own": the app leaves them alone, so Resolve does what it always does. You can still give such a key a function in the app, but then both Resolve\'s function and yours run when you press it.' },
      { knapptabeller: knappTabell() },
    ]},
    { id: 'wheel', titel: 'The wheel', block: [
      { p: 'The wheel and the keys JOG, SHTL and SCRL are Resolve\'s own. The app leaves them alone, so the wheel does what it always has in Resolve. The description below only applies if you give a key a wheel mode in the app (the "Wheel" list), and then both Resolve and the app drive the wheel.' },
      { bild: 'hjulet', text: 'The three wheel modes. Press JOG, SHTL or SCRL to switch. The light shows which mode is on.' },
      { punkter: [
        '**JOG** moves the playhead one frame at a time. Turn faster to move more frames.',
        '**SHTL** shuttles. Turn right for forward and left for backward. The further you turn, the faster: 1, 2, 4, 8 and 16 times. Let it return to the middle to stop.',
        '**SCRL** jumps one second at a time. Good for getting through a long film quickly.',
      ]},
      { h3: 'Trimming with the wheel' },
      { p: 'Hold **TRIM IN**, **TRIM OUT**, **ROLL**, **SLIP SRC** or **SLIP DEST** and turn the wheel. The wheel then moves the clip edge or the clip one frame per step instead of the playhead. Let go of the key when you are done.' },
      { h3: 'Changing the wheel speed' },
      { p: 'The window has a **Wheel speed in JOG** slider. 0.5 is the default. Drag left for slower and right for faster.' },
      { not: 'Pressing the wheel itself sends nothing to the computer. That click cannot be used.' },
    ]},
    { id: 'troubleshooting', titel: 'Troubleshooting', block: [
      { p: 'Find what you see in the left column.' },
      { tabell: { rubriker: ['This happens', 'Because', 'Do this'], rader: felsokning } },
      { h3: 'When nothing helps' },
      { steg: [
        'Quit Resolve.',
        'Quit the app from the icon menu.',
        'Unplug the cable and plug it in again.',
        'Start the app from Applications and wait until the icon is a filled dial.',
        'Start Resolve.',
      ]},
      { p: 'If it still does not work, open an issue on GitHub and attach the log. It is at **~/Library/Logs/Speed Editor Keys.log** and contains only key names and events.' },
    ]},
    { id: 'good', titel: 'Good to know', block: [
      { punkter: [
        'The keys only do something when Resolve is in front. In other apps nothing happens.',
        'A key\'s light is on while you hold it down. It shows the app received the press.',
        'Your key choices are saved in **~/Library/Application Support/Speed Editor Keys/profile.json**. Copy the file to keep a backup.',
        'If the file is damaged, the app moves it aside as **profile (unreadable).json** and starts over with the defaults.',
        'The list "All menu items in Resolve" at the bottom of the window has more than a thousand items. Almost everything Resolve can do from a menu is there.',
        'The Speed Editor needs a new handshake (a kind of login) every ten minutes. The app does it by itself.',
        'The app\'s own texts follow your Mac\'s language. English and Swedish are included; more languages are welcome on GitHub.',
        'Remove the app: quit it, drag **Speed Editor Keys** from Applications to the Trash, and turn it off under Accessibility.',
      ]},
    ]},
    { id: 'index', titel: 'Index of all functions', block: [
      { p: 'Every function in the app\'s list, with an explanation, where it is in Resolve\'s menus, and which key has it by default.' },
      { index },
    ]},
  ];
}

module.exports = { kapitel, funktionsIndex, knappTabell };
