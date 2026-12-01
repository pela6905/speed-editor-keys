// Bygger Word-dokumentet ur kapitel.js. Körs med NODE_PATH till byggmappen där docx är installerat.
const fs = require('fs');
const path = require('path');
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, Table, TableRow, TableCell, WidthType, ShadingType,
  AlignmentType, ImageRun, LevelFormat, BorderStyle, PageBreak, Footer, PageNumber, Header,
} = require('docx');
const { kapitel } = require('./kapitel');

const BILD = path.join(__dirname, '..', 'images');
const FONT = 'Arial';
const AMBER = 'C96E12', STEEL = '2A2D33', MUTED = '5C626C', RULE = 'D6D4CE', SOFT = 'F8E5CF', HEAD = 'EDEBE6';
const CONTENT = 9638; // A4 med 2 cm marginaler, i DXA

// **fet** → runs
function runs(text, opts = {}) {
  return String(text).split(/(\*\*.+?\*\*)/).filter(Boolean).map((part) =>
    part.startsWith('**') ? new TextRun({ text: part.slice(2, -2), bold: true, font: FONT, ...opts }) : new TextRun({ text: part, font: FONT, ...opts }));
}
const para = (text, o = {}) => new Paragraph({ children: runs(text, o.run), spacing: { after: 120, line: 300 }, ...o.p });

const bildFil = { flode: 'flode.png', ikoner: 'ikoner.png', startordning: 'startordning.png', fonster: 'fonster-siffror.png', tangentbord: 'tangentbord.png', hjulet: 'hjulet.png' };
function bild(namn, text) {
  const file = path.join(BILD, bildFil[namn]);
  const buf = fs.readFileSync(file);
  // PNG-storlek ur huvudet
  const w = buf.readUInt32BE(16), h = buf.readUInt32BE(20);
  const maxW = namn === 'ikoner' ? 380 : 620;
  const width = maxW, height = Math.round(maxW * h / w);
  return [
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 60 }, keepNext: true,
      children: [new ImageRun({ type: 'png', data: buf, transformation: { width, height }, altText: { title: namn, description: text, name: namn } })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 200 }, children: runs(text, { italics: true, color: MUTED, size: 19 }) }),
  ];
}

const cellBorders = { top: { style: BorderStyle.SINGLE, size: 4, color: RULE }, bottom: { style: BorderStyle.SINGLE, size: 4, color: RULE },
  left: { style: BorderStyle.SINGLE, size: 4, color: RULE }, right: { style: BorderStyle.SINGLE, size: 4, color: RULE } };
function tabell(rubriker, rader, bredder, opts = {}) {
  const total = bredder.reduce((a, b) => a + b, 0);
  const cell = (text, w, head, fill) => new TableCell({
    width: { size: w, type: WidthType.DXA }, borders: cellBorders,
    shading: head ? { type: ShadingType.CLEAR, color: 'auto', fill: HEAD } : fill ? { type: ShadingType.CLEAR, color: 'auto', fill } : undefined,
    margins: { top: 70, bottom: 70, left: 100, right: 100 },
    children: [new Paragraph({ children: runs(text, { bold: head || undefined, size: head ? 20 : 19 }) })],
  });
  return new Table({
    width: { size: total, type: WidthType.DXA }, columnWidths: bredder,
    rows: [
      new TableRow({ tableHeader: true, children: rubriker.map((h, i) => cell(h, bredder[i], true)) }),
      ...rader.map((r) => new TableRow({ cantSplit: true, children: r.map((c, i) => cell(c, bredder[i], false, opts.fill ? opts.fill(r, i) : undefined)) })),
    ],
  });
}

let listInstance = 0;
function block(b) {
  if (b.p) return [para(b.p)];
  if (b.h3) return [new Paragraph({ heading: HeadingLevel.HEADING_2, children: runs(b.h3) })];
  if (b.not) return [new Paragraph({
    shading: { type: ShadingType.CLEAR, color: 'auto', fill: SOFT }, spacing: { before: 120, after: 200, line: 300 },
    border: { left: { style: BorderStyle.SINGLE, size: 24, color: AMBER, space: 8 } }, indent: { left: 160, right: 160 },
    children: [new TextRun({ text: 'Important: ', bold: true, color: AMBER, font: FONT }), ...runs(b.not)] })];
  if (b.steg || b.numrerad) {
    const inst = ++listInstance;
    const ref = b.numrerad ? 'siffror' : 'steg';
    return (b.steg || b.numrerad).map((s) => new Paragraph({ numbering: { reference: ref, level: 0, instance: inst }, spacing: { after: 80, line: 290 }, children: runs(s) }));
  }
  if (b.punkter) return b.punkter.map((s) => new Paragraph({ numbering: { reference: 'punkt', level: 0 }, spacing: { after: 80, line: 290 }, children: runs(s) }));
  if (b.bild) return bild(b.bild, b.text);
  if (b.tabell) {
    const n = b.tabell.rubriker.length;
    const bredder = n === 2 ? [3000, CONTENT - 3000] : [2900, 3000, CONTENT - 5900];
    return [tabell(b.tabell.rubriker, b.tabell.rader, bredder), new Paragraph({ spacing: { after: 120 }, children: [] })];
  }
  if (b.knapptabeller) return b.knapptabeller.flatMap((g) => [
    new Paragraph({ heading: HeadingLevel.HEADING_2, children: runs(g.namn) }),
    tabell(['Key', 'Function', 'What it does'], g.rader, [1700, 2600, CONTENT - 4300],
      { fill: (r, i) => (i === 0 && r[0].startsWith('CAM') ? 'F6C796' : r[1] === 'Resolve\'s own' ? 'F1F0EC' : undefined) }),
    new Paragraph({ spacing: { after: 120 }, children: [] }),
  ]);
  if (b.index) {
    const out = [];
    const cats = [...new Set(b.index.map((r) => r.kategori))];
    for (const c of cats) {
      out.push(new Paragraph({ heading: HeadingLevel.HEADING_2, children: runs(c) }));
      out.push(tabell(['Function', 'What it does', 'In Resolve', 'Default on'],
        b.index.filter((r) => r.kategori === c).map((r) => [r.titel, r.text + (r.hjulTrim ? ' Hold the key and turn the wheel.' : ''), r.hur, r.knapp || '–']),
        [2200, 3700, 2338, 1400]));
      out.push(new Paragraph({ spacing: { after: 120 }, children: [] }));
    }
    return out;
  }
  throw new Error('unknown block');
}

const kap = kapitel();
const children = [
  // Titelsida
  new Paragraph({ spacing: { before: 2400, after: 120 }, children: [new TextRun({ text: 'MANUAL', font: FONT, bold: true, color: AMBER, size: 24, characterSpacing: 60 })] }),
  new Paragraph({ spacing: { after: 200 }, children: [new TextRun({ text: 'Speed Editor Keys', font: FONT, bold: true, size: 64, color: STEEL })] }),
  para('Your own key functions for the DaVinci Resolve Speed Editor in DaVinci Resolve, on the Mac. Unofficial; not affiliated with Blackmagic Design.', { run: { size: 26, color: MUTED } }),
  ...bild('tangentbord', 'The Speed Editor with the default key functions.'),
  para('Version 1.0, 30 November 2026.', { run: { color: MUTED, size: 20 } }),
  new Paragraph({ children: [new PageBreak()] }),
  new Paragraph({ heading: HeadingLevel.HEADING_1, children: runs('Contents') }),
  ...kapitel().map((k, i) => new Paragraph({ spacing: { after: 90 }, children: [new TextRun({ text: `${i + 1}.  `, font: FONT, bold: true, color: AMBER, size: 24 }), new TextRun({ text: k.titel, font: FONT, size: 24 })] })),
  new Paragraph({ children: [new PageBreak()] }),
];
kap.forEach((k, i) => {
  if (i > 0 && ['knapparna', 'index', 'felsokning', 'byta'].includes(k.id)) children.push(new Paragraph({ children: [new PageBreak()] }));
  children.push(new Paragraph({ heading: HeadingLevel.HEADING_1, children: runs(`${i + 1}. ${k.titel}`) }));
  for (const b of k.block) children.push(...block(b));
});

const doc = new Document({
  creator: 'Speed Editor Keys', title: 'Speed Editor Keys manual',
  styles: {
    default: { document: { run: { font: FONT, size: 21, color: '1F2228' } } },
    paragraphStyles: [
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 34, bold: true, color: STEEL }, paragraph: { spacing: { before: 360, after: 160 }, keepNext: true, outlineLevel: 0,
          border: { bottom: { style: BorderStyle.SINGLE, size: 8, color: AMBER, space: 4 } } } },
      { id: 'Heading2', name: 'Heading 2', basedOn: 'Normal', next: 'Normal', quickFormat: true,
        run: { font: FONT, size: 26, bold: true, color: STEEL }, paragraph: { spacing: { before: 240, after: 100 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: { config: [
    { reference: 'steg', levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 500, hanging: 360 } }, run: { bold: true, color: AMBER } } }] },
    { reference: 'siffror', levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '(%1)', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 560, hanging: 420 } }, run: { bold: true, color: 'D2452F' } } }] },
    { reference: 'punkt', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 500, hanging: 300 } }, run: { color: AMBER } } }] },
  ]},
  sections: [{
    properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
    headers: { default: new Header({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ text: 'Speed Editor Keys', font: FONT, size: 16, color: MUTED })] })] }) },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [new TextRun({ children: ['Page ', PageNumber.CURRENT, ' of ', PageNumber.TOTAL_PAGES], font: FONT, size: 16, color: MUTED })] })] }) },
    children,
  }],
});

const ut = path.join(__dirname, '..', 'manual.docx');
Packer.toBuffer(doc).then((buf) => { fs.writeFileSync(ut, buf); console.log('word:', ut, Math.round(buf.length / 1024) + ' kB'); });
