// Writes one full-canvas PNG per item to assets/avatar_base/, all the same
// size and already in position, so the app just stacks them. thumb_*.png is
// the same item cropped square for the wardrobe grid.
//   node tools/avatar_base/export_layers.js
const fs = require('fs'), path = require('path'); const B = require('./base2.js'), { png } = require('./avatar_base.js'), { T, L, HT, CAP } = require('./outfits2.js');
for (const f of fs.readdirSync(__dirname).filter(f => /^batch\d+\.js$/.test(f))) require('./' + f);
const ROWS = 182, out = path.join(__dirname, '../../assets/avatar_base'); fs.mkdirSync(out, { recursive: true });
const A = require('./animated.js'), M = require('./milestone.js');
const layer = (n, draw) => { const f = new B.Fig(); draw(f); const m = f.rgba(); fs.writeFileSync(path.join(out, n + '.png'), png(B.W, ROWS, m.subarray(0, B.W * ROWS * 4))); return m; };
const save = (n, draw) => thumb(n, layer(n, draw));
const thumb = (n, m, ROWS2 = ROWS) => {
  let a = B.W, b = 0, c = ROWS2, d = 0; const y0 = n.startsWith('torso_') && n !== 'torso_cloak' ? 78 : 0; /* skip the bare neck */ for (let y = y0; y < ROWS2; y++) for (let x = 0; x < B.W; x++) if (m[(y * B.W + x) * 4 + 3]) { a = Math.min(a, x); b = Math.max(b, x); c = Math.min(c, y); d = Math.max(d, y); }
  const N = Math.max(b - a, d - c) + 5, ox = Math.round((N - (b - a + 1)) / 2) - a, oy = Math.round((N - (d - c + 1)) / 2) - c, k = 3, o = Buffer.alloc(N * k * N * k * 4);
  for (let y = 0; y < N * k; y++) for (let x = 0; x < N * k; x++) { const X = (x / k | 0) - ox, Y = (y / k | 0) - oy; if (X >= 0 && Y >= 0 && X < B.W && Y >= y0 && Y < ROWS2) m.copy(o, (y * N * k + x) * 4, (Y * B.W + X) * 4, (Y * B.W + X) * 4 + 4); }
  fs.writeFileSync(path.join(out, 'thumb_' + n + '.png'), png(N * k, N * k, o)); };
// Animated items: name_f00.png … one per frame, thumbnail caught mid-shine.
const anim = (slot, k, draw, N = A.FRAMES, still = .34, rows) => { for (let i = 0; i < N; i++) layer(`${slot}_${k}_f${String(i).padStart(2, '0')}`, f => draw(f, i / N)); const f = new B.Fig(); draw(f, still); thumb(`${slot}_${k}`, f.rgba(), rows); };
for (const k of M.keys) { anim('hat', k, (f, ph) => HT[k](f, ph), M.FRAMES, 5 / 32, k === 'storm' ? 36 : undefined); anim('torso', k, (f, ph) => { B.neck(f); T[k](f, ph); }, M.FRAMES, 5 / 32); anim('legs', k, (f, ph) => L[k](f, ph), M.FRAMES, 5 / 32); }
for (const [name, { draw, win: G }] of Object.entries(M.items)) { for (let i = 0; i < M.FRAMES; i++) { const m = draw(i).rgba(), o = Buffer.alloc(G.w * G.h * 4); for (let y = 0; y < G.h; y++) m.copy(o, y * G.w * 4, ((G.y0 + y) * B.W + G.x0) * 4, ((G.y0 + y) * B.W + G.x0 + G.w) * 4); fs.writeFileSync(path.join(out, `item_${name}_f${String(i).padStart(2, '0')}.png`), png(G.w, G.h, o)); } thumb('item_' + name, draw(9).rgba(), B.H); }
for (const k of A.hat) anim('hat', k, (f, ph) => HT[k](f, ph));
for (const k of A.torso) anim('torso', k, (f, ph) => { B.neck(f); T[k](f, ph); });
for (const k of A.legs) anim('legs', k, (f, ph) => L[k](f, ph));
for (const k in A.items) { const G = A.GROUND; for (let i = 0; i < A.FRAMES; i++) { const m = A.items[k](i / A.FRAMES).rgba(), o = Buffer.alloc(G.w * G.h * 4); for (let y = 0; y < G.h; y++) m.copy(o, y * G.w * 4, ((G.y0 + y) * B.W + G.x0) * 4, ((G.y0 + y) * B.W + G.x0 + G.w) * 4); fs.writeFileSync(path.join(out, `item_${k}_f${String(i).padStart(2, '0')}.png`), png(G.w, G.h, o)); } thumb('item_' + k, A.items[k](.34).rgba()); }
for (const [name, file, still] of [['rocket', './rocket.js', 20], ['starfighter', './starfighter.js', 19]]) { const K = require(file), G = K.WIN; for (let i = 0; i < K.FRAMES; i++) { const m = K.draw(i).rgba(), o = Buffer.alloc(G.w * G.h * 4); for (let y = 0; y < G.h; y++) m.copy(o, y * G.w * 4, ((G.y0 + y) * B.W + G.x0) * 4, ((G.y0 + y) * B.W + G.x0 + G.w) * 4); fs.writeFileSync(path.join(out, `item_${name}_f${String(i).padStart(2, '0')}.png`), png(G.w, G.h, o)); } thumb('item_' + name, K.draw(still).rgba(), B.H); }
// Holiday items: each drawing is written HOLD times in a row (few drawings, steady pace).
const HD = require("./holiday.js"); for (const [name, { draw, n, win: G, still }] of Object.entries(HD.ITEMS)) { for (let i = 0; i < n * HD.HOLD; i++) { const m = draw(i / HD.HOLD | 0).rgba(), o = Buffer.alloc(G.w * G.h * 4); for (let y = 0; y < G.h; y++) m.copy(o, y * G.w * 4, ((G.y0 + y) * B.W + G.x0) * 4, ((G.y0 + y) * B.W + G.x0 + G.w) * 4); fs.writeFileSync(path.join(out, `item_${name}_f${String(i).padStart(2, "0")}.png`), png(G.w, G.h, o)); } thumb("item_" + name, draw(still).rgba(), B.H); }
for (const k in L) if (![...A.legs, ...M.keys].includes(k)) save('legs_' + k, f => L[k](f));
for (const k in T) if (![...A.torso, ...M.keys].includes(k)) save('torso_' + k, f => { B.neck(f); T[k](f); });
for (const k in HT) if (![...A.hat, ...M.keys].includes(k)) save('hat_' + k, f => HT[k](f));
save('head_01', f => B.head(f)); save('head_02', f => B.head(f, B.HEAD2));
console.log(Object.keys(CAP).filter(k => CAP[k]).map(k => k + ': ' + B.capRow(CAP[k])).join(', '));
