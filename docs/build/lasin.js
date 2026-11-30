// Reads the app's own source so the manual can never drift from what the app does:
// the function list (Catalog), the standard key layout and the label printed on each key.
const fs = require('fs');
const path = require('path');
const src = path.join(__dirname, '..', '..', 'Sources', 'SpeedEditorCore');

function read(name) { return fs.readFileSync(path.join(src, name), 'utf8'); }

function catalog() {
  const s = read('Actions.swift');
  const cats = [];
  const catRe = /ActionCategory\(name: L\("([^"]+)"\), actions: \[([\s\S]*?)\]\),/g;
  let c;
  while ((c = catRe.exec(s))) {
    const actions = [];
    const body = c[2];
    const itemRe = /(?:m|k)\("(\w+)", L\("([^"]+)"\), ([^\n]*?)\)(?:,|\n)|Action\(id: "(\w+)", title: L\("([^"]+)"\), kind: \.wheelMode\(\.(\w+)\)\)/g;
    let m;
    while ((m = itemRe.exec(body))) {
      if (m[4]) { actions.push({ id: m[4], titel: m[5], typ: 'hjul', vag: null }); continue; }
      const rest = m[3];
      const menu = rest.match(/^"([^"]+)"(, nudge: true)?/);
      if (menu) actions.push({ id: m[1], titel: m[2], typ: 'meny', vag: menu[1].split(' > '), hjulTrim: !!menu[2] });
      else actions.push({ id: m[1], titel: m[2], typ: 'tangent', vag: null, tangent: rest.replace(/^\./, '') });
    }
    cats.push({ namn: c[1], funktioner: actions });
  }
  return cats;
}

function keyLabels() {
  const s = read('Keys.swift');
  const out = {};
  const re = /case \.(\w+): "([^"]+)"/g;
  let m;
  while ((m = re.exec(s))) if (!out[m[1]]) out[m[1]] = m[2];
  return out;
}

function standard() {
  const s = read('Actions.swift');
  const block = s.slice(s.indexOf('defaultAssignments'), s.indexOf(']', s.indexOf('defaultAssignments') + 60));
  const out = {};
  const re = /\.(\w+): "(\w+)"/g;
  let m;
  while ((m = re.exec(block))) out[m[1]] = m[2];
  return out;
}

module.exports = { catalog, keyLabels, standard };
