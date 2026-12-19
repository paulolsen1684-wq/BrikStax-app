// tools/avatar_base/avatar_base.js — from-scratch pixel avatar (prototype, 2026-12-18)
//
// One 48x80 pixel grid. Every slot has ONE base shape (row tables below), and
// items only choose colours, coverage and details on top of it. Outlines are
// drawn once, after everything is assembled, so pieces cannot seam.
//   node avatar_base.js <out-dir>
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const W = 48, H = 80, CX = 24;

// ── colour ──────────────────────────────────────────────────────────────────
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
// 5-step ramp, shadows lean blue-purple and highlights lean warm
const ramp = h => { const c = hex(h); return { hi: mix(c, [255, 244, 214], .42), lt: mix(c, [255, 240, 205], .18), md: c, dk: mix(c, [38, 24, 66], .30), xd: mix(c, [26, 16, 46], .56), ol: mix(c, [20, 13, 32], .80) }; };
const SKIN = ramp('#E9AE78'), SOLE = ramp('#E8E6E0');

// ── canvas ──────────────────────────────────────────────────────────────────
class Fig {
  constructor() { this.px = new Array(W * H).fill(null); }
  // s = signed column from centre: -1 is the first pixel left, 0 the first right
  set(x, y, part, r, tone) { if (x >= 0 && y >= 0 && x < W && y < H) this.px[y * W + x] = { part, r, tone }; }
  get(x, y) { return x >= 0 && y >= 0 && x < W && y < H ? this.px[y * W + x] : null; }
  image() {
    const o = Buffer.alloc(W * H * 4);
    const put = (x, y, c) => { const i = (y * W + x) * 4; o[i] = c[0]; o[i + 1] = c[1]; o[i + 2] = c[2]; o[i + 3] = 255; };
    const N = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const p = this.get(x, y);
      if (p) {
        let tone = p.tone;
        // inner line: the part that sits behind gets one dark pixel at the join
        for (const [u, v] of N) { const q = this.get(x + u, y + v); if (q && q.part !== p.part && Z[q.part] > Z[p.part] && !p.flat) { tone = 'xd'; } }
        put(x, y, p.r[tone]);
      } else for (const [u, v] of N) { const q = this.get(x + u, y + v); if (q) { put(x, y, q.r.ol); break; } }
    }
    return o;
  }
}
const Z = { legL: 1, legR: 1, hips: 1, shoeL: 2, shoeR: 2, neck: 2, body: 3, collar: 4, armL: 5, armR: 5, handL: 4, handR: 4, earL: 5, earR: 5, head: 6, hair: 6, hat: 7, brim: 8, held: 9 };

// ── BASE SHAPES ─────────────────────────────────────────────────────────────
// [first row, half-widths per row] — symmetric by construction
const HEAD = [9, [6, 8, 9, 10, 11, 11, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 11, 11, 10, 9, 7, 5]];
const NECK = [32, [3, 3, 3, 3]];
const BODY = [34, [6, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8]]; // to 51
const ARM = [35, [[8, 10], [8, 11], [8, 12], [8, 12], [9, 13], [9, 13], [9, 13], [9, 13], [10, 13], [10, 13], [10, 14], [10, 14], [10, 14]]]; // to 47 (outer columns)
const HAND = [48, [[10, 14], [10, 14], [10, 14], [11, 13]]];
const LEG = [52, [[0, 8], [0, 8], [0, 8], [0, 8], [1, 8], [1, 8], [1, 8], [1, 8], [1, 8], [1, 8], [1, 7], [1, 7], [1, 7], [1, 7], [1, 7], [1, 7], [1, 7], [1, 7]]]; // to 69
const SHOE = [70, [[1, 8], [1, 9], [1, 10], [1, 10]]];

const sides = (fn) => { for (const s of [-1, 1]) fn(s, c => s > 0 ? CX + c : CX - 1 - c); };
const roundTone = (c, a, b) => { const u = (c - a + .5) / (b - a + 1); return u < .16 ? 'lt' : u > .84 ? 'xd' : u > .62 ? 'dk' : 'md'; };

function drawLegs(f, o) {
  const pants = ramp(o.color), shoe = ramp(o.shoe || '#5A4636'), end = o.length ?? 18; // rows covered
  sides((s, X) => {
    const side = s < 0 ? 'L' : 'R';
    LEG[1].forEach(([a, b], i) => { for (let c = a; c <= b; c++) {
      const x = X(c), y = LEG[0] + i, cov = i < end; const r = cov ? pants : SKIN;
      const l = s < 0 ? b - c : c - a, w = b - a; // 0 at the lit (left) edge
      let t = l <= 1 ? 'lt' : l >= w - 0 ? 'xd' : l >= w - 2 ? 'dk' : 'md';
      if (cov && i === end - 1 && end < 18) t = 'xd'; if (!cov && i === end) t = 'dk';
      if (i < 1) t = 'dk'; if (i >= 9 && i <= 10 && l >= 2 && l <= 4 && cov) t = 'dk'; // knee fold
      f.set(x, y, 'leg' + side, r, t);
      if (o.paint) o.paint(f, x, y, i, c, s, t, 'leg' + side);
    } });
    const high = o.boot || 0; // boot height in rows
    for (let i = 18 - high; i < 18; i++) { const [a, b] = LEG[1][i]; for (let c = a; c <= b; c++) { const l = s < 0 ? b - c : c - a; f.set(X(c), LEG[0] + i, 'shoe' + side, shoe, i === 18 - high ? 'lt' : l <= 1 ? 'lt' : l >= b - a - 1 ? 'dk' : 'md'); } }
    SHOE[1].forEach(([a, b], i) => { for (let c = a; c <= b; c++) {
      const sole = i === 3; let r = sole ? (o.sole ? ramp(o.sole) : shoe) : shoe, t = sole ? (o.sole ? 'md' : 'xd') : i === 0 ? 'lt' : c >= b - 1 && s > 0 ? 'dk' : 'md';
      if (o.sandal && !sole && i !== 1 && i !== 2) { r = SKIN; t = 'md'; } if (o.sandal && i === 2) { r = c % 3 ? SKIN : shoe; t = 'md'; }
      if (o.laces && i < 2 && c >= 3 && c <= 6) { r = SOLE; t = i ? 'md' : 'dk'; }
      f.set(X(c), SHOE[0] + i, 'shoe' + side, r, t);
    } });
  });
  if (o.belt) for (let c = 0; c <= 8; c++) sides((s, X) => f.set(X(c), 52, s < 0 ? 'legL' : 'legR', ramp(c === 0 ? '#E8B83A' : o.belt), 'md'));
}

function drawTorso(f, o) {
  const cloth = ramp(o.color), slv = ramp(o.sleeveColor || o.color), under = o.under ? ramp(o.under) : null;
  NECK[1].forEach((h, i) => { for (let c = 0; c < h; c++) sides((s, X) => f.set(X(c), NECK[0] + i, 'neck', SKIN, i < 2 ? 'dk' : s > 0 ? 'dk' : 'md')); });
  // body
  BODY[1].forEach((h, i) => { for (let c = 0; c < h; c++) sides((s, X) => {
    const x = X(c), y = BODY[0] + i, l = s < 0 ? h - 1 - c : h + c; // 0..2h-1 from lit edge
    let t = l <= 1 ? 'lt' : l >= 2 * h - 2 ? 'xd' : l >= 2 * h - 5 ? 'dk' : 'md';
    if (i === 17) t = t === 'lt' ? 'md' : 'dk';
    if ((i === 13 && l >= 9 && l <= 12) || (i === 14 && l >= 11 && l <= 13)) t = 'dk'; // fold
    f.set(x, y, 'body', cloth, t);
    if (o.paint) o.paint(f, x, y, i, c, s, t, 'body');
  }); });
  // neckline openings (skin or an undershirt shows through)
  const open = { crew: [3, 2], v: [4, 4, 3, 2, 1], scoop: [5, 4, 3] }[o.neck || 'crew'];
  if (open) open.forEach((h, i) => { for (let c = 0; c < h; c++) sides((s, X) => f.set(X(c), BODY[0] + i, 'body', under && i > 0 ? under : SKIN, i === 0 ? 'dk' : under ? 'md' : s > 0 ? 'dk' : 'md')); });
  if (open && o.trim) open.forEach((h, i) => sides((s, X) => { f.set(X(h), BODY[0] + i, 'body', ramp(o.trim), 'md'); if (i === open.length - 1) for (let c = 0; c <= h; c++) f.set(X(c), BODY[0] + i + 1, 'body', ramp(o.trim), 'md'); }));
  // arms
  const len = o.sleeve ?? 13; // rows of sleeve
  sides((s, X) => { const side = s < 0 ? 'L' : 'R';
    ARM[1].forEach(([a, b], i) => { for (let c = a; c <= b; c++) {
      const cov = i < len, r = cov ? slv : SKIN, l = s < 0 ? b - c : c - a, w = b - a;
      let t = l === 0 ? 'lt' : l >= w ? 'xd' : l >= w - 1 ? 'dk' : 'md'; if (i === 0) t = 'lt';
      if (cov && i === len - 1) t = o.cuff ? 'md' : 'xd'; if (!cov && i === len) t = 'dk'; if (i === 7 && cov && l >= 2) t = 'dk';
      f.set(X(c), ARM[0] + i, 'arm' + side, cov && o.cuff && i >= len - 2 ? ramp(o.cuff) : r, t);
      if (cov && o.paintSleeve) o.paintSleeve(f, X(c), ARM[0] + i, i, c, s, t, 'arm' + side);
    } });
    const g = o.glove ? ramp(o.glove) : SKIN;
    HAND[1].forEach(([a, b], i) => { for (let c = a; c <= b; c++) { const l = s < 0 ? b - c : c - a; f.set(X(c), HAND[0] + i, 'hand' + side, g, i === 0 ? 'dk' : l === 0 ? 'lt' : l >= b - a ? 'dk' : 'md'); } });
  });
  if (o.collar) { const r = ramp(o.collar); // folded shirt collar
    [[3, 5], [3, 6], [2, 5], [2, 4], [3, 3]].forEach(([a, b], i) => { for (let c = a; c <= b; c++) sides((s, X) => f.set(X(c), 33 + i, 'collar', r, s < 0 ? (i < 2 ? 'hi' : 'lt') : i < 2 ? 'lt' : 'md')); }); }
  if (o.hood) { const r = ramp(o.hood); [[4, 8], [4, 9], [5, 9], [6, 8]].forEach(([a, b], i) => { for (let c = a; c <= b; c++) sides((s, X) => f.set(X(c), 32 + i, 'collar', r, s < 0 ? 'lt' : 'dk')); }); }
  if (o.detail) o.detail(f, (x, y, color, tone = 'md', part = 'body') => f.set(x, y, part, ramp(color), tone));
}

function drawHead(f, o) {
  const hair = ramp(o.hair || '#5B3B2E'), skin = SKIN;
  sides((s, X) => { [[21, 12, 13], [22, 12, 14], [23, 12, 14], [24, 12, 14], [25, 12, 13]].forEach(([y, a, b]) => { for (let c = a; c <= b; c++) f.set(X(c), y, s < 0 ? 'earL' : 'earR', skin, c === 13 && y > 21 && y < 25 ? 'dk' : s < 0 ? 'lt' : 'dk'); }); });
  HEAD[1].forEach((h, i) => { for (let c = 0; c < h; c++) sides((s, X) => {
    const y = HEAD[0] + i, l = s < 0 ? h - 1 - c : h + c; let t = l <= 1 ? 'lt' : l >= 2 * h - 2 ? 'dk' : l >= 2 * h - 4 && i > 9 ? 'dk' : 'md'; if (i >= 21) t = 'dk';
    f.set(X(c), y, 'head', skin, t);
    const hairRow = i < 7 || (i < 9 && c >= 5 + (s > 0 ? 1 : -1) * (i - 7)) || (i < 13 && c >= 11);
    if (hairRow && !o.bald) f.set(X(c), y, 'head', hair, i < 4 && s < 0 && c > 2 && c < 8 ? 'lt' : l >= 2 * h - 4 || i === 6 ? 'dk' : 'md');
  }); });
  const ink = { md: [38, 26, 44], hi: [255, 255, 255] }, p = (x, y, r, t = 'md') => f.set(x, y, 'head', r, t);
  sides((s, X) => { for (let y = 21; y <= 24; y++) for (const c of [4, 5]) p(X(c), y, ink); p(s < 0 ? X(5) : X(4), 21, ink, 'hi');
    for (const c of [7, 8]) p(X(c), 26, { md: [238, 148, 118] }); for (const c of [4, 5, 6]) p(X(c), 18, hair, 'dk'); });
  p(CX, 25, skin, 'dk'); p(CX - 1, 25, skin, 'dk');
  for (let x = CX - 2; x <= CX + 1; x++) p(x, 28, skin, 'xd'); p(CX - 3, 27, skin, 'xd'); p(CX + 2, 27, skin, 'xd');
}

// Hats share one crown that sits on the skull, then add a brim/shape.
const CROWN = [6, [6, 9, 10, 11, 12, 13, 13, 13, 13, 13]]; // rows 6..15
function drawHat(f, o) { if (!o) return; const r = ramp(o.color), band = o.band && ramp(o.band);
  const rows = o.rows || CROWN;
  rows[1].forEach((h, i) => { for (let c = 0; c < h; c++) sides((s, X) => { const l = s < 0 ? h - 1 - c : h + c; let t = l <= 1 ? 'lt' : l >= 2 * h - 3 ? 'xd' : l >= 2 * h - 7 ? 'dk' : 'md'; if (i > 0 && i < 5 && l > 3 && l < 8) t = 'hi';
    const b = band && i >= rows[1].length - (o.bandRows || 2); f.set(X(c), rows[0] + i, 'hat', b ? band : r, t); if (o.paint) o.paint(f, X(c), rows[0] + i, i, c, s, t); }); });
  const y0 = rows[0] + rows[1].length; (o.brim || []).forEach(([a, b], i) => { for (let x = CX - a; x < CX + b; x++) f.set(x, y0 + i, 'brim', o.brimColor ? ramp(o.brimColor) : r, i === 0 ? (x < CX ? 'lt' : 'md') : x > CX + b - 5 ? 'xd' : 'dk'); });
  if (o.detail) o.detail(f, (x, y, color, tone = 'md') => f.set(x, y, 'hat', ramp(color), tone));
}

const render = fit => { const f = new Fig(); drawLegs(f, fit.legs); drawTorso(f, fit.torso); drawHead(f, fit.head || {}); drawHat(f, fit.hat); if (fit.held) fit.held(f, (x, y, color, tone = 'md') => f.set(x, y, 'held', ramp(color), tone)); return f.image(); };

// ── png + sheet ─────────────────────────────────────────────────────────────
const crcT = [...Array(256)].map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = b => { let c = ~0; for (const v of b) c = crcT[(c ^ v) & 255] ^ (c >>> 8); return (~c) >>> 0; };
function png(w, h, rgba) { const raw = Buffer.alloc((w * 4 + 1) * h); for (let y = 0; y < h; y++) rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  const ch = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), o = Buffer.alloc(d.length + 12); o.writeUInt32BE(d.length); b.copy(o, 4); o.writeUInt32BE(crc(b), d.length + 8); return o; };
  const hd = Buffer.alloc(13); hd.writeUInt32BE(w); hd.writeUInt32BE(h, 4); hd[8] = 8; hd[9] = 6; return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), ch('IHDR', hd), ch('IDAT', zlib.deflateSync(raw)), ch('IEND', Buffer.alloc(0))]); }
function sheet(imgs, cols, k, bg) { const rows = Math.ceil(imgs.length / cols), w = cols * W * k, h = rows * H * k, o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) { o[i * 4] = bg[0]; o[i * 4 + 1] = bg[1]; o[i * 4 + 2] = bg[2]; o[i * 4 + 3] = 255; }
  imgs.forEach((im, n) => { const ox = n % cols * W * k, oy = (n / cols | 0) * H * k; for (let y = 0; y < H * k; y++) for (let x = 0; x < W * k; x++) { const s = ((y / k | 0) * W + (x / k | 0)) * 4; if (im[s + 3]) im.copy(o, ((oy + y) * w + ox + x) * 4, s, s + 4); } }); return png(w, h, o); }
module.exports = { render, sheet, png, ramp, W, H, CX, sides };
if (require.main === module) { const out = process.argv[2] || '.'; const items = require('./items.js'); fs.writeFileSync(path.join(out, 'sheet.png'), sheet(items.outfits.map(render), 6, 6, [217, 201, 176])); fs.writeFileSync(path.join(out, 'close.png'), sheet(items.outfits.slice(0, 3).map(render), 3, 12, [217, 201, 176])); }
