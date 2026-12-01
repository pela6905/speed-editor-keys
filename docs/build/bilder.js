// Draws the manual's pictures as SVG. The same pictures are used on the web page and (as PNG) in Word.
const fs = require('fs');
const path = require('path');
const { keyLabels, standard, catalog } = require('./lasin');
const { layout } = require('./innehall');

const C = {
  body: '#2A2D33', bodyEdge: '#1C1E22', key: '#ECEAE5', keyText: '#24262B', keySub: '#5E626B',
  cam: '#E58A2E', camText: '#2A1A08', free: '#4A4E57', freeText: '#B9BDC5', wheelKey: '#9CC3E6',
  ink: '#22252B', soft: '#6B7280', line: '#B8BCC4', paper: '#FFFFFF', ok: '#2E8B57', warn: '#D2452F', blue: '#2F6FB2',
};
const FONT = "font-family='Helvetica Neue, Helvetica, Arial, sans-serif'";

function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }

// Short text that fits on a drawn key (the full explanation is in the tables).
const kort = {
  insert: 'Insert', append: 'Append', rippleOverwrite: 'Ripple o/wr', placeOnTop: 'On top', overwrite: 'Overwrite',
  markIn: 'Mark in', markOut: 'Mark out', selectRippleIn: 'Trim start', selectRippleOut: 'Trim end', selectRoll: 'Roll',
  selectSlip: 'Slip', selectSlide: 'Slide', addTransition: 'Transition', sourceClipTape: 'Clip/tape',
  sourceTimelineViewer: 'Src/timeline', wheelShuttle: 'Shuttle', wheelJog: 'Frame', wheelScroll: 'Second',
  undo: 'Undo', addMarker: 'Marker', cinemaViewer: 'Full screen', blade: 'Blade', snapping: 'Snap', rippleDelete: 'Ripple del.',
  playStop: 'Play / stop', rippleCut: 'Ripple cut', videoOnly: 'Video only', audioOnly: 'Audio only', trimStart: 'Trim start', trimEnd: 'Trim end',
  pageMedia: 'Media', pageEdit: 'Edit', pageColor: 'Color', pageDeliver: 'Deliver',
};

function tangentbord() {
  const labels = keyLabels(), std = standard();
  const kw = 92, kh = 62, g = 10;
  let out = [];
  const blocks = [['vanster', 40], ['mitten', 40 + 3 * (kw + g) + 40], ['hoger', 40 + 7 * (kw + g) + 80]];
  for (const [name, x0] of blocks) {
    layout[name].forEach((row, r) => {
      row.forEach((k, i) => {
        const x = x0 + i * (kw + g), y = 60 + r * (kh + g);
        const wide = k === 'stopPlay';
        const w = wide ? 4 * kw + 3 * g : kw;
        const isCam = k.startsWith('cam');
        const isWheel = ['shuttle', 'jog', 'scroll'].includes(k);
        const fn = std[k];
        const fill = !fn ? C.free : isCam ? C.cam : isWheel ? C.wheelKey : C.key;
        const tc = !fn ? C.freeText : isCam ? C.camText : C.keyText;
        const sub = fn ? (kort[fn] || '') : 'Resolve';
        out.push(`<rect x='${x}' y='${y}' width='${w}' height='${kh}' rx='7' fill='${fill}'${!fn ? ` stroke='${C.freeText}' stroke-dasharray='4 3'` : ''}/>`);
        out.push(`<text x='${x + 8}' y='${y + 20}' font-size='${labels[k].length > 11 ? 10.5 : 12}' font-weight='700' fill='${tc}' ${FONT}>${esc(labels[k])}</text>`);
        out.push(`<text x='${x + 8}' y='${y + 44}' font-size='13' fill='${tc}' ${FONT} opacity='${fn ? 0.85 : 0.9}'>${esc(sub)}</text>`);
      });
    });
  }
  // The jog wheel
  const wx = blocks[2][1] + 1.5 * (kw + g) - g / 2, wy = 60 + 2 * (kh + g) + 150;
  out.push(`<circle cx='${wx}' cy='${wy}' r='128' fill='#3A3E46' stroke='${C.bodyEdge}' stroke-width='6'/>`);
  out.push(`<circle cx='${wx}' cy='${wy}' r='96' fill='#454A53'/>`);
  out.push(`<circle cx='${wx + 52}' cy='${wy - 52}' r='14' fill='#2A2D33'/>`);
  out.push(`<text x='${wx}' y='${wy + 6}' font-size='16' fill='#D5D8DE' text-anchor='middle' ${FONT}>Wheel</text>`);
  const W = blocks[2][1] + 3 * (kw + g) + 30, H = 60 + 6 * (kh + g) + 30;
  // Legend
  const lg = [[C.cam, 'Camera keys: your own functions'], [C.key, 'Usual Resolve functions'], [C.wheelKey, 'Wheel modes'], [C.free, 'Resolve\'s own keys']];
  let leg = '';
  lg.forEach(([c, t], i) => {
    const x = [40, 340, 590, 760][i];
    leg += `<rect x='${x}' y='${H + 12}' width='22' height='16' rx='3' fill='${c}'/><text x='${x + 30}' y='${H + 25}' font-size='14' fill='${C.ink}' ${FONT}>${esc(t)}</text>`;
  });
  return `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 ${W} ${H + 44}' width='${W}' height='${H + 44}' role='img' aria-label='Speed Editor with the default key functions'>
<rect x='0' y='0' width='${W}' height='${H + 44}' fill='${C.paper}'/>
<rect x='14' y='14' width='${W - 28}' height='${H - 14}' rx='22' fill='${C.body}' stroke='${C.bodyEdge}' stroke-width='3'/>
<text x='40' y='44' font-size='15' fill='#C9CCD3' font-weight='700' letter-spacing='2' ${FONT}>DAVINCI RESOLVE SPEED EDITOR</text>
${out.join('\n')}
${leg}
</svg>`;
}

function box(x, y, w, h, title, sub, fill, stroke) {
  return `<rect x='${x}' y='${y}' width='${w}' height='${h}' rx='12' fill='${fill}' stroke='${stroke}' stroke-width='2'/>
<text x='${x + w / 2}' y='${y + h / 2 - 4}' font-size='19' font-weight='700' fill='${C.ink}' text-anchor='middle' ${FONT}>${esc(title)}</text>
<text x='${x + w / 2}' y='${y + h / 2 + 20}' font-size='14' fill='${C.soft}' text-anchor='middle' ${FONT}>${esc(sub)}</text>`;
}
function arrow(x1, y, x2, label, color = C.ink) {
  return `<line x1='${x1}' y1='${y}' x2='${x2 - 10}' y2='${y}' stroke='${color}' stroke-width='3'/>
<polygon points='${x2},${y} ${x2 - 14},${y - 8} ${x2 - 14},${y + 8}' fill='${color}'/>
<text x='${(x1 + x2) / 2}' y='${y - 14}' font-size='14' fill='${C.soft}' text-anchor='middle' ${FONT}>${esc(label)}</text>`;
}

function flode() {
  return `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 980 200' width='980' height='200' role='img' aria-label='Speed Editor to the app to Resolve'>
<rect width='980' height='200' fill='${C.paper}'/>
${box(20, 50, 230, 100, 'Speed Editor', 'you press a key', '#F3F1EC', C.line)}
${arrow(250, 100, 370, 'USB or Bluetooth')}
${box(370, 50, 240, 100, 'Speed Editor Keys', 'the menu bar app', '#FCEBD8', C.cam)}
${arrow(610, 100, 730, 'menu item or key')}
${box(730, 50, 230, 100, 'DaVinci Resolve', 'does the function', '#E4EEF8', C.blue)}
<text x='490' y='185' font-size='14' fill='${C.soft}' text-anchor='middle' ${FONT}>The app reads the key, looks up the function you gave it and clicks the matching menu item in Resolve.</text>
</svg>`;
}

function startordning() {
  const row = (y, color, title, steps) => {
    let s = `<text x='20' y='${y - 18}' font-size='17' font-weight='700' fill='${color}' ${FONT}>${esc(title)}</text>`;
    steps.forEach((t, i) => {
      const x = 20 + i * 240;
      s += `<rect x='${x}' y='${y}' width='210' height='70' rx='10' fill='#F7F7F5' stroke='${color}' stroke-width='2'/>`;
      t.split('|').forEach((line, j) => { s += `<text x='${x + 105}' y='${y + 30 + j * 20}' font-size='14' fill='${C.ink}' text-anchor='middle' ${FONT}>${esc(line)}</text>`; });
      if (i < steps.length - 1) s += `<polygon points='${x + 228},${y + 35} ${x + 214},${y + 27} ${x + 214},${y + 43}' fill='${color}'/>`;
    });
    return s;
  };
  return `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 980 300' width='980' height='300' role='img' aria-label='Right and wrong start order'>
<rect width='980' height='300' fill='${C.paper}'/>
${row(50, C.ok, 'Right: the app starts first (at login)', ['You log in|to the Mac', 'The app starts and|takes the Speed Editor', 'You start|Resolve', 'The keys do|your functions'])}
${row(190, C.warn, 'Wrong: Resolve got there first', ['Resolve takes|the Speed Editor', 'The icon becomes a|warning triangle', 'Choose "Take back|Speed Editor"', 'Resolve restarts|and all works'])}
</svg>`;
}

function ikonRatt(cx, cy, filled) {
  return `<circle cx='${cx}' cy='${cy}' r='20' fill='${filled ? C.ink : 'none'}' stroke='${C.ink}' stroke-width='3'/>
<line x1='${cx}' y1='${cy}' x2='${cx + 10}' y2='${cy - 12}' stroke='${filled ? C.paper : C.ink}' stroke-width='3' stroke-linecap='round'/>`;
}
function ikoner() {
  const items = [
    [ikonRatt(60, 60, true), 'Filled dial', 'Connected. The keys work.'],
    [ikonRatt(60, 150, false), 'Empty dial', 'Looking for the Speed Editor.'],
    [`<polygon points='60,218 84,262 36,262' fill='none' stroke='${C.warn}' stroke-width='3' stroke-linejoin='round'/><text x='60' y='256' font-size='22' font-weight='700' fill='${C.warn}' text-anchor='middle' ${FONT}>!</text>`, 'Warning triangle', 'Resolve has the device, or something else is wrong.'],
    [`<circle cx='60' cy='340' r='20' fill='none' stroke='${C.blue}' stroke-width='3'/><rect x='52' y='330' width='5' height='20' fill='${C.blue}'/><rect x='63' y='330' width='5' height='20' fill='${C.blue}'/>`, 'Pause', 'Handed to Resolve, for the Cut page.'],
  ];
  let s = '';
  items.forEach(([icon, t, d], i) => {
    const y = 60 + i * 95;
    s += icon + `<text x='110' y='${y - 4}' font-size='18' font-weight='700' fill='${C.ink}' ${FONT}>${esc(t)}</text><text x='110' y='${y + 20}' font-size='15' fill='${C.soft}' ${FONT}>${esc(d)}</text>`;
  });
  return `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 600 390' width='600' height='390' role='img' aria-label='The four icon states'>
<rect width='600' height='390' fill='${C.paper}'/>${s}</svg>`;
}

function hjulet() {
  const panel = (x, title, sub, body) => `<rect x='${x}' y='20' width='300' height='260' rx='14' fill='#F7F7F5' stroke='${C.line}' stroke-width='2'/>
<text x='${x + 150}' y='56' font-size='22' font-weight='700' fill='${C.ink}' text-anchor='middle' ${FONT}>${esc(title)}</text>
<text x='${x + 150}' y='80' font-size='14' fill='${C.soft}' text-anchor='middle' ${FONT}>${esc(sub)}</text>${body}`;
  const frames = (x) => { let s = ''; for (let i = 0; i < 9; i++) s += `<rect x='${x + 24 + i * 28}' y='190' width='22' height='34' rx='3' fill='${i === 4 ? C.cam : '#D9DCE1'}'/>`; return s + `<text x='${x + 150}' y='256' font-size='14' fill='${C.ink}' text-anchor='middle' ${FONT}>one click = one frame</text>`; };
  const shtl = (x) => {
    let s = `<path d='M ${x + 50} 210 A 100 100 0 0 1 ${x + 250} 210' fill='none' stroke='#D9DCE1' stroke-width='16' stroke-linecap='round'/>`;
    s += `<path d='M ${x + 150} 110 A 100 100 0 0 1 ${x + 250} 210' fill='none' stroke='${C.cam}' stroke-width='16' stroke-linecap='round' opacity='0.85'/>`;
    s += `<text x='${x + 150}' y='205' font-size='15' fill='${C.ink}' text-anchor='middle' ${FONT}>middle = stop</text>`;
    s += `<text x='${x + 262}' y='240' font-size='13' fill='${C.ink}' text-anchor='end' ${FONT}>16× forward</text><text x='${x + 38}' y='240' font-size='13' fill='${C.ink}' ${FONT}>back</text>`;
    return s;
  };
  const scrl = (x) => { let s = ''; for (let i = 0; i < 5; i++) s += `<rect x='${x + 30 + i * 50}' y='190' width='42' height='34' rx='4' fill='${i === 2 ? C.wheelKey : '#D9DCE1'}'/><text x='${x + 51 + i * 50}' y='212' font-size='12' fill='${C.ink}' text-anchor='middle' ${FONT}>${i + 1} s</text>`; return s + `<text x='${x + 150}' y='256' font-size='14' fill='${C.ink}' text-anchor='middle' ${FONT}>one click = one second</text>`; };
  return `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 980 300' width='980' height='300' role='img' aria-label='The three wheel modes'>
<rect width='980' height='300' fill='${C.paper}'/>
${panel(20, 'JOG', 'precise, frame by frame', frames(20))}
${panel(340, 'SHTL', 'shuttle, turn and hold', shtl(340))}
${panel(660, 'SCRL', 'fast through long films', scrl(660))}
</svg>`;
}

// Numbered callouts over the real window picture.
function fonsterMedSiffror() {
  const W = 2894, H = 1320, f = 2.894;
  const png = fs.readFileSync(path.join(__dirname, '..', 'images', 'window.png')).toString('base64');
  const marks = [[16, 18, 1], [378, 262, 2], [738, 57, 3], [742, 80, 4], [948, 232, 5], [880, 400, 6]];
  let s = '';
  for (const [x, y, n] of marks) {
    s += `<circle cx='${x * f}' cy='${y * f}' r='34' fill='${C.warn}' stroke='white' stroke-width='5'/><text x='${x * f}' y='${y * f + 13}' font-size='38' font-weight='700' fill='white' text-anchor='middle' ${FONT}>${n}</text>`;
  }
  return `<svg xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink' viewBox='0 0 ${W} ${H}' width='${W}' height='${H}' role='img' aria-label='The app window with numbered parts'>
<image href='data:image/png;base64,${png}' xlink:href='data:image/png;base64,${png}' x='0' y='0' width='${W}' height='${H}'/>${s}</svg>`;
}

const fonsterForklaring = [
  'The status line: connected or not, via USB or Bluetooth, and the battery level.',
  'The picture of the Speed Editor. Click a key to choose it. The chosen key has a blue frame.',
  '"Try in Resolve" runs the key\'s function once, so you see what it does. "No function" empties the key.',
  'The search field. Type for example "marker" or "zoom" and the list shrinks.',
  'The list of functions. Click a row and the key gets that function at once. At the bottom are all of Resolve\'s thousand-plus menu items.',
  'The slider for the wheel speed in JOG, and the button that resets all keys.',
];

function allt() {
  return { tangentbord: tangentbord(), flode: flode(), startordning: startordning(), ikoner: ikoner(), hjulet: hjulet(), fonster: fonsterMedSiffror() };
}

module.exports = { allt, fonsterForklaring, kort };

if (require.main === module) {
  const dir = path.join(__dirname, '..', 'images');
  for (const [k, v] of Object.entries(allt())) fs.writeFileSync(path.join(dir, k + '.svg'), v);
  console.log('svg written:', Object.keys(allt()).join(', '));
  void catalog;
}
