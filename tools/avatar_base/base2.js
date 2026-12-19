// tools/avatar_base/base2.js — finer from-scratch avatar base (96x172 grid).
//
// Coordinates: x is signed from the body's centre line, y grows downward.
// Every slot has ONE base shape (BASE below). Items add colour, coverage and
// details on top; they never carry an outline. The outline is drawn once,
// around the assembled figure, so pieces cannot seam.
const W = 96, H = 204, CX = 48, OY = 14;
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
/** 'hi lt md dk xd' hex list, or one colour to derive a ramp from. */
const ramp = s => { const a = s.split(' ').map(hex); if (a.length === 5) return a; const c = a[0]; return [mix(c, [255, 250, 228], .5), mix(c, [255, 246, 218], .24), c, mix(c, [34, 22, 58], .30), mix(c, [24, 15, 44], .55)]; };
const INK = [17, 14, 22];
const SKIN = ramp('#FBCB98 #F0B57C #E8A66C #C97F52 #A05F3E');

const BASE = {
  headR: [[0, 17.5], [9, 18], [16, 21], [21, 27], [23, 34], [23, 42], [21.5, 49], [17, 56], [10, 61], [0, 63]],
  earR: [[22, 39], [26, 38], [28.5, 41], [28.5, 46], [26, 50], [21, 50]],
  neckR: [[0, 58], [6.5, 58], [6.5, 71], [0, 74]],
  bodyR: [[0, 67], [7, 67.5], [13, 69], [17, 71], [17, 80], [16, 92], [16.5, 104], [0, 104]],
  armR: [[13, 69.5], [19, 70.5], [23.5, 75], [27, 86], [30, 98], [22.5, 99], [20, 90], [17.5, 82], [15, 76]],
  handR: [[22.5, 97], [30, 96], [32.4, 100.5], [33, 105], [32, 108.6], [30, 110.4], [26.4, 111], [24.6, 109], [24.4, 106], [23, 107.6], [21, 107], [20.6, 103.5]],
  legR: [[0, 102], [16.5, 102], [18, 112], [17.5, 126], [17, 142], [4, 142], [3.2, 126], [2.4, 114], [0, 111]],
  shoeR: [[2.5, 139], [16.5, 139], [18.5, 143], [22.5, 147], [24, 150], [24, 153], [2.5, 153]],
};
const Z = { neck: 1, legL: 2, legR: 2, shoeL: 3, shoeR: 3, body: 5, handL: 6, handR: 6, armL: 7, armR: 7, cuffL: 8, cuffR: 8, padL: 9, padR: 9, skirt: 4, collar: 10, ear: 11, head: 12, hat: 13, brim: 14, held: 15 };
const SOFT = new Set(['smoke', 'fire', 'smokeFront', 'glow', 'jet', 'puddle', 'rain', 'bolt', 'floor']); // glow and smoke: never outlined
Object.assign(Z, { pad: 1, smoke: 2, fire: 3, rocket: 4, smokeFront: 5 });
const mir = pts => pts.map(([x, y]) => [-x, y]);
const both = right => [...right, ...mir(right).reverse()];
const inside = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [a, b] = pts[i], [d, e] = pts[j]; if ((b > y) !== (e > y) && x < (d - a) * (y - b) / (e - b) + a) c = !c; } return c; };

/** Body proportions. Items are written against `big`; the other bodies move
 *  those same coordinates, so one item drawing works on all of them. */
const BODIES = { big: { head: 1, torso: 1, leg: 1 }, mid: { head: .86, torso: 1.06, leg: 1.30 }, tall: { head: .70, torso: 1.14, leg: 1.66 } };
let body = BODIES.mid; // chosen 2026-12-19
const setBody = n => { body = BODIES[n]; };
const HEADISH = new Set(['head', 'ear', 'hat', 'brim', 'hood', 'helm', 'furr', 'lens', 'visor', 'bow']);
const warp = (part, [x, y]) => { if (HEADISH.has([].concat(part)[0])) return [x * body.head, 63 + (y - 63) * body.head];
  const hip = 68 + 36 * body.torso; if (y <= 68) return [x, y]; if (y <= 104) return [x, 68 + (y - 68) * body.torso]; const ankle = hip + 35 * body.leg; return [x, y <= 139 ? hip + (y - 104) * body.leg : ankle + y - 139]; };
const warpAll = (part, pts) => pts.map(p => warp(part, p));

class Fig {
  constructor() { this.p = new Array(W * H).fill(null); }
  at(x, y) { return x >= 0 && y >= 0 && x < W && y < H ? this.p[y * W + x] : null; }
  each(pts, fn) { const xs = pts.map(p => p[0]), ys = pts.map(p => p[1]);
    for (let y = Math.max(0, Math.floor(Math.min(...ys) + OY)); y <= Math.min(H - 1, Math.ceil(Math.max(...ys) + OY)); y++) for (let x = Math.max(0, Math.floor(Math.min(...xs) + CX)); x <= Math.min(W - 1, Math.ceil(Math.max(...xs) + CX)); x++) if (inside(pts, x - CX + .5, y - OY + .5)) fn(x, y, x - CX + .5, y - OY + .5); }
  /** New shape with the house lighting: light from the upper left. */
  shape(part, pts, r, o = {}) { pts = warpAll(part, pts); const ys = pts.map(p => p[1]), y0 = Math.min(...ys), y1 = Math.max(...ys), rows = {};
    this.each(pts, (x, y) => { const q = rows[y] ??= [x, x]; q[0] = Math.min(q[0], x); q[1] = Math.max(q[1], x); });
    this.each(pts, (x, y, X, Y) => { const [a, b] = rows[y], u = (x - a + .5) / (b - a + 1), v = (Y - y0) / (y1 - y0), w = Math.sin(v * 5 + (o.seed || 0)) * .05;
      const lit = (o.lit ?? .24) - v * .10 + w, sh = (o.sh ?? .80) - v * .16 + w; let t = u < lit ? 1 : u > sh + .14 ? 3.6 : u > sh ? 3 : 2; if (o.flat) t = o.flat;
      this.p[y * W + x] = { part, r, t: Math.round(t) }; }); return this; }
  /** Open a window (visor, hood) so the layer below shows through. */
  cut(parts, pts) { pts = warpAll(parts, pts); const s = new Set([].concat(parts)); this.each(pts, (x, y) => { const q = this.at(x, y); if (q && s.has(q.part)) this.p[y * W + x] = null; }); return this; }
  /** Recolour (keeping light) and/or shift light inside pts, only over `parts`. */
  on(parts, pts, { r, d = 0, t } = {}) { pts = warpAll(parts, pts); const s = new Set([].concat(parts)); this.each(pts, (x, y) => { const q = this.at(x, y); if (q && s.has(q.part)) { if (r) q.r = r; q.t = Math.max(0, Math.min(4, t ?? q.t + d)); } }); return this; }
  dot(x, y, r, t = 2, parts) { [x, y] = warp(parts || (this.face ? 'head' : 'body'), [x, y]); return this.raw(x, y, r, t, parts); }
  raw(x, y, r, t = 2, parts) { const i = (Math.round(y) + OY) * W + Math.round(x) + CX, q = this.p[i]; if (q && (!parts || parts.includes(q.part))) this.p[i] = { part: q.part, r: r || q.r, t: r ? t : Math.min(4, q.t + t) }; return this; }
  /** 1px polyline; without a colour it darkens what's there by `t`. */
  line(parts, pts, r, t = 1) { pts = warpAll(parts, pts); const done = new Set(); for (let k = 1; k < pts.length; k++) { const [a, b] = pts[k - 1], [c, d] = pts[k], n = Math.ceil(Math.max(Math.abs(c - a), Math.abs(d - b)) * 1.5) + 1; for (let i = 0; i <= n; i++) { const x = Math.floor(a + (c - a) * i / n), y = Math.floor(b + (d - b) * i / n), key = x + ',' + y; if (!done.has(key)) { done.add(key); this.raw(x, y, r, t, [].concat(parts)); } } } return this; }
  art(x, y, rows, map, parts) { [x, y] = warp(parts, [x, y]); rows.forEach((row, j) => [...row].forEach((ch, i) => { if (map[ch]) this.raw(x + i, y + j, map[ch][0], map[ch][1], parts); })); return this; }
  rgba() { const o = Buffer.alloc(W * H * 4), put = (x, y, c) => { const i = (y * W + x) * 4; o[i] = c[0]; o[i + 1] = c[1]; o[i + 2] = c[2]; o[i + 3] = 255; };
    const N4 = [[-1, 0], [1, 0], [0, -1], [0, 1]], RING = []; for (let v = -2; v <= 2; v++) for (let u = -2; u <= 2; u++) if (u * u + v * v <= 2 && (u || v)) RING.push([u, v]);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const q = this.at(x, y);
      if (!q) { if (RING.some(([u, v]) => { const n = this.at(x + u, y + v); return n && !SOFT.has(n.part); })) put(x, y, INK); continue; }
      const over = N4.some(([u, v]) => { const n = this.at(x + u, y + v); return n && n.part !== q.part && !SOFT.has(n.part) && Z[n.part] > Z[q.part]; });
      put(x, y, over ? mix(q.r[4], INK, .55) : q.r[q.t]); } return o; }
}

const R = (n, s) => s < 0 ? n + 'L' : n + 'R';
const each2 = fn => [-1, 1].forEach(s => fn(s, pts => s < 0 ? mir(pts) : pts));

function head(f, o = {}) { f.face = true; const hair = ramp(o.hair || '#7A5548 #5E4037 #54382F #3F2B2A #2E2024');
  each2((s, m) => { f.shape('ear', m(BASE.earR), SKIN, { lit: s < 0 ? .5 : 0, sh: s < 0 ? .9 : .4 }); f.line('ear', m([[25.5, 42], [26, 46]]), null, 1); });
  f.shape('head', both(BASE.headR), SKIN, { lit: .08, sh: .92 });
  f.on('head', [[-14, 33], [-5, 32], [-4, 36], [-8, 40], [-14, 41]], { t: 0 }); // forehead light
  f.on('head', [[-9, 60], [9, 60], [14, 57], [6, 64], [-6, 64]], { d: 1 });
  f.on('head', [[-24, 10], [24, 10], [24, 41], [21.5, 43], [20, 36], [18, 32], [9, 31], [-13, 31], [-18.5, 33], [-20, 37], [-21.5, 43], [-24, 41]], { r: hair });
  f.on('head', [[-13, 21], [-4, 19], [-2, 22], [-10, 25], [-15, 28]], { t: 1 });
  f.on('head', [[10, 17], [24, 20], [24, 42], [19, 34], [13, 30]], { t: 3 });
  if (o.calm) { f.on('head', [[-24, 10], [24, 10], [24, 34], [-24, 34]], { r: hair }); f.on('head', [[-24, 31.6], [24, 31.6], [24, 34], [-24, 34]], { r: hair, t: 3 }); }
  // Features are placed pixel by pixel (after scaling) so they stay symmetric.
  const ey = Math.round(warp('head', [0, 44])[1]), px = (x, y, r, t) => f.raw(x, y, r, t, ['head']), K = [INK, INK, INK, INK, INK], Wt = ramp('#FFFFFF');
  for (const x0 of [-11, 8]) { for (let j = -3; j <= 2; j++) for (let i = 0; i < 3; i++) px(x0 + i, ey + j, K, 2); px(x0, ey - 3, Wt, 0); px(x0, ey - 2, Wt, 0); }
  for (let i = 0; i < 5; i++) { const y = ey - 6 - (i === 1 || i === 2 || i === 3 ? 1 : 0); px(-12 + i, y, hair, 2); px(11 - i, y, hair, 2); }
  if (!o.calm) for (let j = 0; j < 2; j++) for (let i = 0; i < 3; i++) { px(-15 + i, ey + 4 + j, ramp('#F0A07C'), 2); px(12 + i, ey + 4 + j, ramp('#E58F6C'), 2); }
  px(-1, ey + 3, SKIN, 3); px(0, ey + 3, SKIN, 3); px(0, ey + 2, SKIN, 3);
  for (let x = -3; x <= 2; x++) px(x, ey + 8, SKIN, 4); if (!o.calm) { px(-4, ey + 7, SKIN, 4); px(3, ey + 7, SKIN, 4); } px(-1, ey + 10, SKIN, 3); px(0, ey + 10, SKIN, 3); f.face = false; }
/** Call before drawing a hat: removes hair above row y. */
const capRow = y => Math.round(warp('head', [0, y])[1]) + OY;
const capHair = (f, y) => { for (let i = 0; i < capRow(y) * W; i++) if (f.p[i] && f.p[i].part === 'head') f.p[i] = null; };
const neck = f => { f.shape('neck', both(BASE.neckR), SKIN, { lit: .3, sh: .62 }); f.on('neck', both([[0, 60], [8, 58], [8, 65], [4, 67], [0, 68]]), { t: 3 }); };
const skinArms = f => each2((s, m) => { f.shape(R('arm', s), m(BASE.armR), SKIN, { lit: .3, sh: .66, seed: s }); hand(f, s, m); });
const hand = (f, s, m, r = SKIN) => { const P = R('hand', s); f.shape(P, m(BASE.handR), r, { lit: s < 0 ? .42 : .30, sh: s < 0 ? .86 : .70 }); f.line(P, m([[24.6, 103], [24.6, 107]]), r, 4); f.line(P, m([[27.2, 106], [27.2, 111]]), r, 4); f.line(P, m([[30, 105.5], [30, 110.4]]), r, 4); f.on(P, m([[20, 95], [34, 94], [33, 98.4], [20, 99.4]]), { d: 1 }); };
/** Sleeve down to row `end`, optional turned-back cuff (its own slightly wider shape). */
const sleeve = (f, r, end, cuff) => each2((s, m) => { const A = R('arm', s); f.on(A, m([[10, 60], [40, 60], [40, end - 1], [14, end + 1]]), { r });
  f.on(A, m([[13, end - 1.5], [40, end - 3.5], [40, end], [14, end + 2]]), { d: 1 });
  f.line(A, m([[18, 83], [22, 82], [24.5, 84]]), null, 1); f.line(A, m([[19, 87], [23, 88]]), null, 1); f.on(A, m([[14, 72], [18, 72], [16, 80], [19, 88], [17, 88]]), { d: 1 });
  if (cuff) f.shape(R('cuff', s), m(cuff.pts || [[18.2, end - 5], [27.2, end - 8], [29.4, end - 1], [20.2, end + 2]]), cuff.r || r, { lit: .34, sh: .72 }); });
const legsBase = f => each2((s, m) => f.shape(R('leg', s), m(BASE.legR), SKIN, { lit: .28, sh: .70, seed: s }));
const pants = (f, r, end, o = {}) => each2((s, m) => { const L = R('leg', s); f.on(L, m([[-1, 100], [22, 100], [22, end], [-1, end]]), { r });
  f.on(L, m([[-1, 100], [22, 100], [22, 105], [-1, 105]]), { d: 1 });
  f.line(L, m([[3, 113], [8, 110.5]]), null, 1); f.line(L, m([[3, 115], [7, 115]]), null, 1); if (end > 130) f.on(L, m([[4, 125], [10, 127], [14, 125], [12, 129], [5, 129]]), { d: 1 });
  if (o.fade) f.on(L, m([[-1, 124], [6, 122], [12, 126], [22, 123], [22, end], [-1, end]]), { d: 1 }); f.on(L, m([[-1, end - 1.6], [22, end - 1.6], [22, end], [-1, end]]), { d: 1 }); });
const shoes = (f, kind, r, sole) => each2((s, m) => { const S = R('shoe', s);
  if (kind === 'sandal') { f.shape(S, m(BASE.shoeR), SKIN, { lit: .3, sh: .8 }); f.on(S, m([[2, 151], [26, 151], [26, 154], [2, 154]]), { r, t: 3 }); for (const y of [141, 146]) f.on(S, m([[2, y], [26, y + 1], [26, y + 3.4], [2, y + 2.6]]), { r }); f.on(S, m([[9, 139], [12.5, 139], [12.5, 147], [9, 147]]), { r, d: -1 }); for (const x of [13, 16.5, 20]) f.line(S, m([[x, 149], [x, 151]]), SKIN, 4); return; }
  const top = kind === 'boot' ? 128 : kind === 'greave' ? 139 : 137; const pts = kind === 'boot' ? [[2.6, 128], [18.2, 128], [18.4, 140], ...BASE.shoeR.slice(2)] : BASE.shoeR;
  f.shape(S, m(pts), r, { lit: .3, sh: .78 }); f.on(S, m([[2, 151], [26, 151], [26, 154], [2, 154]]), sole ? { r: sole, t: 2 } : { t: 4 });
  if (kind === 'boot') { f.on(S, m([[2, 128], [20, 128], [20, 130.4], [2, 130.4]]), { d: -1 }); f.line(S, m([[2.6, 131], [18, 131]]), null, 1); f.line(S, m([[3, 143], [12, 140], [18, 143]]), null, 2); f.line(S, m([[4, 147], [13, 143.5], [20, 146]]), null, 2); f.on(S, m([[12, 146], [20, 147], [21, 149], [13, 149]]), { d: -1 }); f.line(S, m([[3, 137], [17, 136]]), null, 1); }
  if (kind === 'sneaker') { f.line(S, m([[6, 142], [13, 141]]), null, 2); f.line(S, m([[7, 144.5], [15, 143.5]]), null, 2); f.line(S, m([[9, 147], [17, 146]]), null, 2); f.line(S, m([[15, 150], [23, 149]]), null, 1); }
  if (kind === 'plain') f.on(S, m([[12, 143], [18, 144], [20, 147], [13, 147]]), { d: -1 }); });
const HEAD2 = { hair: '#57504E #443C3B #332C2D #241F22 #17141A', calm: true }; // cropped dark hair, level mouth
module.exports = { HEAD2, setBody, BODIES, capRow, capHair, W, H, CX, OY, ramp, SKIN, INK, BASE, Fig, head, neck, skinArms, hand, sleeve, legsBase, pants, shoes, both, mir, each2, R, Z };
