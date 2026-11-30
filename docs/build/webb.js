// Bygger webbsidan (publiceras som artifact) ur kapitel.js.
const fs = require('fs');
const path = require('path');
const { kapitel } = require('./kapitel');
const { allt } = require('./bilder');

const bilder = allt();
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const md = (s) => esc(s).replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');

function block(b) {
  if (b.p) return `<p>${md(b.p)}</p>`;
  if (b.h3) return `<h3>${md(b.h3)}</h3>`;
  if (b.not) return `<aside class="note"><span class="note-tag">Important</span><p>${md(b.not)}</p></aside>`;
  if (b.steg) return `<ol class="steps">${b.steg.map((s) => `<li>${md(s)}</li>`).join('')}</ol>`;
  if (b.numrerad) return `<ol class="callouts">${b.numrerad.map((s) => `<li>${md(s)}</li>`).join('')}</ol>`;
  if (b.punkter) return `<ul class="bullets">${b.punkter.map((s) => `<li>${md(s)}</li>`).join('')}</ul>`;
  if (b.bild) return `<figure class="fig fig-${b.bild}"><div class="fig-art">${bilder[b.bild]}</div><figcaption>${md(b.text)}</figcaption></figure>`;
  if (b.tabell) return `<div class="table-wrap"><table><thead><tr>${b.tabell.rubriker.map((h) => `<th>${esc(h)}</th>`).join('')}</tr></thead><tbody>${b.tabell.rader.map((r) => `<tr>${r.map((c) => `<td>${md(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  if (b.knapptabeller) return b.knapptabeller.map((g) => `<h3>${esc(g.namn)}</h3><div class="table-wrap"><table class="keys"><thead><tr><th>Key</th><th>Function</th><th>What it does</th></tr></thead><tbody>${g.rader.map(([k, t, f]) => `<tr${t === 'Free' ? ' class="free"' : ''}><td><span class="keycap${k.startsWith('CAM') ? ' cam' : ''}">${esc(k)}</span></td><td>${esc(t)}</td><td>${md(f)}</td></tr>`).join('')}</tbody></table></div>`).join('');
  if (b.index) {
    const cats = [...new Set(b.index.map((r) => r.kategori))];
    return `<div class="index-tools">
  <label class="search"><span class="visually-hidden">Search functions</span><input id="sok" type="search" placeholder="Search, e.g. marker, zoom, CAM 4, trim" autocomplete="off"></label>
  <div class="chips" role="group" aria-label="Category">${['All', ...cats].map((c, i) => `<button type="button" class="chip${i === 0 ? ' on' : ''}" data-kat="${esc(c)}">${esc(c)}</button>`).join('')}</div>
  <p class="count" id="antal" aria-live="polite"></p>
</div>
<div class="index" id="index">${b.index.map((r) => `<article class="fn" data-kat="${esc(r.kategori)}" data-sok="${esc((r.titel + ' ' + r.text + ' ' + r.hur + ' ' + r.knapp + ' ' + r.kategori).toLowerCase())}">
  <div class="fn-head"><h4>${esc(r.titel)}</h4><span class="cat">${esc(r.kategori)}</span></div>
  <p>${md(r.text)}</p>
  <dl><dt>In Resolve</dt><dd>${esc(r.hur)}</dd>${r.knapp ? `<dt>Default on</dt><dd>${r.knapp.split(', ').map((k) => `<span class="keycap small${k.startsWith('CAM') ? ' cam' : ''}">${esc(k)}</span>`).join(' ')}</dd>` : ''}${r.hjulTrim ? '<dt>Wheel</dt><dd>Hold the key and turn the wheel to move one frame at a time</dd>' : ''}</dl>
</article>`).join('')}</div>
<p class="empty" id="tomt" hidden>No function matches. Try another word, or look in the list "All menu items in Resolve" in the app window.</p>`;
  }
  throw new Error('unknown block ' + JSON.stringify(b).slice(0, 60));
}

const kap = kapitel();
const nav = kap.map((k) => `<a href="#${k.id}">${esc(k.titel)}</a>`).join('');
const body = kap.map((k, i) => `<section id="${k.id}"><p class="eyebrow">${String(i + 1).padStart(2, '0')}</p><h2>${esc(k.titel)}</h2>${k.block.map(block).join('\n')}</section>`).join('\n');

const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Speed Editor Keys</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Atkinson+Hyperlegible:wght@400;700&family=Barlow+Condensed:wght@600;700&display=swap">
<style>
/* Layout: a manual for a hardware panel. Left: chapter rail (desktop). Right: one readable column. Key labels set like the device's own caps. */
:root {
  --paper: #F6F5F2; --surface: #FFFFFF; --ink: #1F2228; --muted: #5C626C; --rule: #DCDAD4;
  --amber: #C96E12; --amber-soft: #F8E5CF; --steel: #2A2D33; --sky: #DCEAF7; --sky-ink: #1E5A92; --free: #E9E8E4;
  --display: "Barlow Condensed", "Arial Narrow", "Helvetica Neue", sans-serif;
  --text: "Atkinson Hyperlegible", "Helvetica Neue", Arial, sans-serif;
}
@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {
  --paper: #16181C; --surface: #1F2227; --ink: #ECEDEF; --muted: #A3A8B1; --rule: #33373F;
  --amber: #F0A04B; --amber-soft: #3A2A17; --steel: #0E0F12; --sky: #1D2C3B; --sky-ink: #9CC3E6; --free: #2A2D33; color-scheme: dark } }
:root[data-theme="dark"] {
  --paper: #16181C; --surface: #1F2227; --ink: #ECEDEF; --muted: #A3A8B1; --rule: #33373F;
  --amber: #F0A04B; --amber-soft: #3A2A17; --steel: #0E0F12; --sky: #1D2C3B; --sky-ink: #9CC3E6; --free: #2A2D33; color-scheme: dark }
* { box-sizing: border-box }
body { background: var(--paper); color: var(--ink); font-family: var(--text); font-size: 17px; line-height: 1.6; }
.top { background: var(--steel); color: #F2F2F0; padding-block: 28px 26px; padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px)); margin-top: calc(-1 * env(safe-area-inset-top, 0px)); padding-top: calc(env(safe-area-inset-top, 0px) + 28px); }
.top-inner { max-width: 1120px; margin: 0 auto; display: grid; gap: 6px; }
.brand { font-family: var(--display); font-weight: 700; letter-spacing: .14em; text-transform: uppercase; font-size: 14px; color: #F0A04B; }
.top h1 { font-family: var(--display); font-weight: 700; font-size: clamp(34px, 6vw, 54px); line-height: 1.02; margin: 0; text-wrap: balance; }
.top p { margin: 4px 0 0; color: #C9CCD3; max-width: 62ch; }
.wrap { max-width: 1120px; margin: 0 auto; display: grid; grid-template-columns: 230px minmax(0, 1fr); gap: 48px; padding-block: 32px 80px; padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px)); }
nav.toc { position: sticky; top: calc(env(safe-area-inset-top, 0px) + 20px); align-self: start; display: grid; gap: 2px; font-size: 15px; }
nav.toc .toc-title { font-family: var(--display); text-transform: uppercase; letter-spacing: .12em; font-size: 13px; color: var(--muted); margin-bottom: 6px; }
nav.toc a { color: var(--ink); text-decoration: none; padding: 5px 10px; border-radius: 6px; border-left: 3px solid transparent; }
nav.toc a:hover, nav.toc a:focus-visible { background: var(--surface); border-left-color: var(--amber); outline: none; }
main { min-width: 0; max-width: 780px; }
section { padding-block: 8px 28px; border-bottom: 1px solid var(--rule); margin-bottom: 28px; scroll-margin-top: 16px; }
section:last-child { border-bottom: 0 }
.eyebrow { font-family: var(--display); color: var(--amber); font-weight: 700; letter-spacing: .1em; margin: 0; font-size: 15px; }
h2 { font-family: var(--display); font-weight: 700; font-size: 36px; line-height: 1.1; margin: 2px 0 14px; text-wrap: balance; }
h3 { font-family: var(--display); font-weight: 700; font-size: 23px; margin: 26px 0 8px; }
p { margin: 0 0 14px; max-width: 66ch }
strong { font-weight: 700 }
.fig { margin: 18px 0 22px; }
.fig-art { background: #FFFFFF; border: 1px solid var(--rule); border-radius: 12px; padding: 10px; overflow-x: auto; }
.fig-art svg { display: block; width: 100%; height: auto; min-width: 520px; }
.fig-ikoner .fig-art svg { min-width: 0; max-width: 460px }
figcaption { color: var(--muted); font-size: 15px; margin-top: 8px; }
ol.steps { counter-reset: s; list-style: none; padding: 0; margin: 10px 0 18px; display: grid; gap: 10px; }
ol.steps li { counter-increment: s; display: grid; grid-template-columns: 34px minmax(0, 1fr); gap: 12px; align-items: start; }
ol.steps li::before { content: counter(s); font-family: var(--display); font-weight: 700; font-size: 18px; width: 34px; height: 34px; border-radius: 8px; background: var(--steel); color: #F0A04B; display: grid; place-items: center; }
ol.callouts { list-style: none; counter-reset: c; padding: 0; margin: 4px 0 16px; display: grid; gap: 8px; }
ol.callouts li { counter-increment: c; display: grid; grid-template-columns: 30px minmax(0, 1fr); gap: 10px; }
ol.callouts li::before { content: counter(c); width: 26px; height: 26px; border-radius: 50%; background: #D2452F; color: #fff; font-weight: 700; font-size: 14px; display: grid; place-items: center; margin-top: 2px; }
ul.bullets { padding-left: 1.2em; margin: 6px 0 16px; display: grid; gap: 6px; }
ul.bullets li::marker { color: var(--amber) }
.note { background: var(--amber-soft); border-radius: 10px; padding: 14px 16px; margin: 16px 0; display: grid; gap: 4px; }
.note p { margin: 0 }
.note-tag { font-family: var(--display); font-weight: 700; text-transform: uppercase; letter-spacing: .1em; font-size: 13px; color: var(--amber); }
.table-wrap { overflow-x: auto; margin: 10px 0 18px; border: 1px solid var(--rule); border-radius: 10px; background: var(--surface); }
table { border-collapse: collapse; width: 100%; font-size: 15.5px; }
th { text-align: left; font-family: var(--display); font-weight: 700; letter-spacing: .04em; font-size: 15px; padding: 10px 12px; border-bottom: 2px solid var(--rule); white-space: nowrap; }
td { padding: 10px 12px; border-bottom: 1px solid var(--rule); vertical-align: top; }
tr:last-child td { border-bottom: 0 }
table.keys td:first-child { white-space: nowrap }
tr.free td { color: var(--muted) }
.keycap { display: inline-block; font-family: var(--display); font-weight: 700; font-size: 14px; letter-spacing: .05em; padding: 2px 8px; border-radius: 5px; background: var(--free); color: var(--ink); border: 1px solid var(--rule); white-space: nowrap; }
.keycap.cam { background: #E58A2E; color: #2A1A08; border-color: #C96E12 }
.keycap.small { font-size: 13px; padding: 1px 6px }
.index-tools { position: sticky; top: env(safe-area-inset-top, 0px); background: var(--paper); padding-block: 10px; z-index: 2; display: grid; gap: 10px; border-bottom: 1px solid var(--rule); }
.search input { width: 100%; font: inherit; font-size: 17px; padding: 12px 14px; border-radius: 10px; border: 2px solid var(--rule); background: var(--surface); color: var(--ink); }
.search input:focus { outline: none; border-color: var(--amber) }
.chips { display: flex; flex-wrap: wrap; gap: 6px; }
.chip { font: inherit; font-size: 14px; padding: 5px 12px; border-radius: 999px; border: 1px solid var(--rule); background: var(--surface); color: var(--ink); cursor: pointer; }
.chip.on { background: var(--steel); color: #F2F2F0; border-color: var(--steel) }
.chip:focus-visible { outline: 2px solid var(--amber); outline-offset: 2px }
.count { margin: 0; color: var(--muted); font-size: 14px; }
.index { display: grid; gap: 10px; margin-top: 14px; }
.fn { background: var(--surface); border: 1px solid var(--rule); border-radius: 10px; padding: 14px 16px; }
.fn-head { display: flex; justify-content: space-between; gap: 10px; align-items: baseline; flex-wrap: wrap; }
.fn h4 { margin: 0 0 4px; font-size: 18px; }
.cat { font-family: var(--display); text-transform: uppercase; letter-spacing: .08em; font-size: 13px; color: var(--sky-ink); background: var(--sky); padding: 1px 8px; border-radius: 4px; }
.fn p { margin: 0 0 8px }
.fn dl { display: grid; grid-template-columns: max-content minmax(0, 1fr); gap: 4px 12px; margin: 0; font-size: 15px; }
.fn dt { color: var(--muted) }
.fn dd { margin: 0; overflow-wrap: anywhere }
.empty { color: var(--muted) }
.visually-hidden { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0) }
@media (max-width: 860px) {
  .wrap { grid-template-columns: minmax(0, 1fr); gap: 16px }
  nav.toc { position: static; display: flex; flex-wrap: wrap; gap: 6px; }
  nav.toc .toc-title { width: 100% }
  nav.toc a { background: var(--surface); border: 1px solid var(--rule); font-size: 14px; padding: 4px 10px }
  h2 { font-size: 30px }
}
@media (prefers-reduced-motion: no-preference) { html { scroll-behavior: smooth } }
</style>
</head>
<body>
<header class="top"><div class="top-inner">
  <span class="brand">Manual · for the DaVinci Resolve Speed Editor</span>
  <h1>Speed Editor Keys</h1>
  <p>How to set up the app, change what the keys do, and fix what goes wrong. At the end every key and function is explained, with an index you can search.</p>
</div></header>
<div class="wrap">
<nav class="toc" aria-label="Contents"><span class="toc-title">Contents</span>${nav}</nav>
<main>
${body}
</main>
</div>
<script>
(() => {
  const input = document.getElementById('sok');
  const items = [...document.querySelectorAll('.fn')];
  const chips = [...document.querySelectorAll('.chip')];
  const antal = document.getElementById('antal');
  const tomt = document.getElementById('tomt');
  let kat = 'All';
  function filtrera() {
    const ord = input.value.trim().toLowerCase().split(/\\s+/).filter(Boolean);
    let n = 0;
    for (const el of items) {
      const ok = (kat === 'All' || el.dataset.kat === kat) && ord.every((o) => el.dataset.sok.includes(o));
      el.hidden = !ok; if (ok) n++;
    }
    antal.textContent = n + ' of ' + items.length + ' functions';
    tomt.hidden = n !== 0;
  }
  input.addEventListener('input', filtrera);
  chips.forEach((c) => c.addEventListener('click', () => {
    kat = c.dataset.kat; chips.forEach((x) => x.classList.toggle('on', x === c)); filtrera();
  }));
  filtrera();
})();
</script>
</body>
</html>
`;

const ut = path.join(__dirname, '..', 'manual.html');
fs.writeFileSync(ut, html);
console.log('web page:', ut, Math.round(html.length / 1024) + ' kB');
