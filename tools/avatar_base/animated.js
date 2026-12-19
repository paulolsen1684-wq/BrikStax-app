// Animated items. Each draw function takes (fig, ph): ph runs 0..1 over one
// loop. Because every item shares the body's canvas, `shine` sweeps ONE band
// of light across helmet, jacket and legs in step.
const B = require('./base2.js'), O2 = require('./outfits2.js'); const { ramp, SKIN, both, each2, R, mir } = B, { C, T, L, HT, CAP } = O2;
require('./batch1.js'); // shared colours
const FRAMES = 16, LOOP_MS = 1760;
C.chrome = ramp('#F6FDFF #C9D8E3 #9BABB8 #687782 #3D4953'); C.scarf = ramp('#FF7A6B #EE4238 #CC2429 #8E1720 #571018');
const CH = C.chrome;
/** Band crosses in the first 70% of the loop, then rests. */
const shine = (f, ph) => { if (ph >= .72) return; const c = -78 + ph / .72 * 168; for (let i = 0; i < f.p.length; i++) { const q = f.p[i]; if (!q || q.r !== CH) continue; const X = i % B.W - B.CX + .5, Y = (i / B.W | 0) - B.OY + .5, s = X + .45 * (Y - 80), d = Math.abs(s - c); if (d < 4.5) q.t = 0; else if (d < 8) q.t = Math.min(q.t, 1); else if (Math.abs(s - c + 13) < 1.6) q.t = Math.max(0, q.t - 1); } };
const wave = (ph, k, off = 0) => Math.sin((ph * 2 + off) * Math.PI * 2 / 1 - k * 4.2);

/** One scarf tail: a ribbon from the knot out to the right, rippling. */
const tail = (f, ph, o) => { const top = [], bot = []; for (let i = 0; i <= 10; i++) { const k = i / 10, x = o.x0 + k * o.len, y = o.y0 + k * o.drop + wave(ph, k, o.off) * 3.4 * k; const w = o.w * (.75 + .35 * k); top.push([x, y - w / 2]); bot.push([x + (i === 10 ? -1.5 : 0), y + w / 2]); }
  top.push([o.x0 + o.len - 3.4, o.y0 + o.drop + wave(ph, 1, o.off) * 3.4]); f.shape('scarf', [...top, ...bot.reverse()], C.scarf, { lit: 0, sh: 2 });
  f.on('scarf', bot.slice().reverse().map(([x, y], i) => [x, y - o.w * .42]).concat(bot), { d: 1 }); for (const k of [.3, .62]) { const x = o.x0 + k * o.len, y = o.y0 + k * o.drop + wave(ph, k, o.off) * 3.4 * k; f.line('scarf', [[x, y - o.w * .4], [x + 1.6, y + o.w * .4]], C.scarf, 4); } };

T.chrome = (f, ph = .9) => { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), CH, { lit: .2, sh: .78 }); B.sleeve(f, CH, 89, { pts: [[18.2, 85], [26.6, 82.6], [28.6, 88], [19.8, 91]] });
  for (const [a, b, r, t] of [[-5, -2, C.scarf, 2], [-2, 2, C.star, 1], [2, 5, C.scarf, 2]]) f.on('body', [[a, 70], [b, 70], [b, 105], [a, 105]], { r, t }); f.on('body', [[-5, 93], [5, 93], [5, 105], [-5, 105]], { d: 1 });
  each2((s, m) => { f.line('body', m([[15.6, 84], [13, 89], [7, 91], [5.4, 90]]), CH, 4); f.line('body', m([[15, 85.4], [12, 90], [7, 92]]), CH, 1); f.line('body', m([[16, 73], [14.4, 79], [15.6, 86]]), CH, 3); });
  f.on('body', [[-19, 99.4], [19, 99.4], [19, 105], [-19, 105]], { d: 1 }); f.line('body', [[-19, 99], [19, 99]], CH, 4); shine(f, ph);
  tail(f, ph, { x0: 7, y0: 71, len: 36, drop: 8, w: 8, off: .22 }); tail(f, ph, { x0: 8, y0: 68.5, len: 35, drop: -4, w: 7.4, off: 0 });
  f.shape('wrap', both([[0, 64], [9, 63], [12, 66.4], [12, 72], [8, 75.6], [0, 77]]), C.scarf, { lit: .22, sh: .7 }); f.line('wrap', [[-11, 68], [-4, 71.4], [4, 71.4], [11, 68]], C.scarf, 4); f.line('wrap', [[-10, 72], [-3, 74.4], [5, 74]], C.scarf, 3); f.line('wrap', [[-9, 65.4], [-2, 67.6], [6, 67]], C.scarf, 1); };
B.Z.scarf = 10; B.Z.wrap = 10.5;

L.chrome = (f, ph = .9) => { B.legsBase(f); B.pants(f, CH, 142); B.shoes(f, 'plain', CH); each2((s, m) => { const G = R('leg', s), H = R('shoe', s);
  f.on(G, m([[9, 110], [12, 110], [11.4, 120], [9, 120]]), { r: C.scarf, t: 2 }); f.on(G, m([[9, 130], [11.6, 130], [11.6, 142], [9, 142]]), { r: C.scarf, t: 2 }); f.on(H, m([[9, 139], [11.6, 139], [14, 146], [11, 146]]), { r: C.scarf, t: 2 });
  const knee = [...Array(14)].map((_, i) => [10.4 + Math.cos(i * Math.PI / 7) * 6, 125 + Math.sin(i * Math.PI / 7) * 4.6]); f.on(G, m(knee), { r: CH, t: s < 0 ? 1 : 2 }); f.line(G, m([...knee, knee[0]]), CH, 4); f.line(G, m([[1, 137], [18, 137]]), CH, 4); f.line(G, m([[0, 106], [8, 112], [2, 116]]), CH, 4); f.line(H, m([[3, 146.5], [22, 147.4]]), CH, 4); }); shine(f, ph); };

HT.chrome = (f, ph = .9) => { f.shape('hat', both([[0, 8], [10, 9], [19, 13], [25, 20], [28, 30], [28.6, 42], [27, 52], [23.5, 59], [20, 58], [21.4, 50], [21.4, 40], [19, 34.6], [0, 34.6]]), CH, { lit: .18, sh: .80 });
  f.on('hat', both([[0, 28.4], [20, 28.4], [21.4, 34], [0, 36]]), { d: 1 }); f.line('hat', [[-20, 28], [20, 28]], CH, 4); f.on('hat', both([[0, 30.4], [12, 30.4], [12, 33], [0, 33]]), { t: 4 }); f.line('hat', [[-18, 34], [18, 34]], CH, 4); each2((s, m) => { f.line('hat', m([[21.6, 35], [23.4, 44], [22.6, 56]]), CH, 4); }); shine(f, ph); };
CAP.chrome = 28;

/** Ground items have their own 44x64 canvas, feet on the bottom row. */
const ground = draw => ph => { const f = new B.Fig(); draw(f, ph); return f; };
const trophy = (f, ph) => { const body = B.BODIES; B.setBody('big'); // unscaled
  const P = (part, pts, r, o) => f.shape(part, pts, r, o); each2((s, m) => { P('ear', m([[14, 24], [21, 22], [24, 26], [23, 36], [17, 44], [12, 46], [12, 43], [16, 41], [20.4, 35], [21, 27], [19, 25], [14, 27]]), CH, { lit: s < 0 ? .5 : .1 }); });
  P('hat', both([[0, 20], [15, 20], [15, 34], [12, 44], [6, 51], [3, 53], [0, 53]]), CH, { lit: .26, sh: .74 }); f.on('hat', both([[0, 19], [15, 19], [15, 22.6], [0, 23.6]]), { t: 4 }); f.line('hat', [[-15, 23.4], [15, 23.4]], CH, 1); for (const x of [-7, 6]) f.line('hat', [[x, 24], [x * .6, 49]], CH, 1 + (x > 0));
  P('hat', both([[0, 52], [2.6, 52], [2.6, 60], [8, 65], [0, 65]]), CH, { lit: .3 }); f.line('hat', [[-3, 56], [3, 56]], CH, 4); shine({ p: f.p }, ph);
  P('brim', both([[0, 64], [12, 64], [13, 75], [0, 75]]), C.onyx, { lit: .2, sh: .8 }); P('brim', both([[0, 74], [16, 74], [16.4, 79], [0, 79]]), C.onyx, { lit: .2, sh: .8 }); f.on('brim', both([[0, 67], [6.4, 67], [6.4, 72.4], [0, 72.4]]), { r: C.gold, t: 2 }); f.line('brim', [[-4, 69], [3, 69]], C.gold, 4); f.line('brim', [[-3, 71], [2, 71]], C.gold, 4); f.line('brim', [[-12, 74], [12, 74]], C.onyx, 0); B.setBody('mid'); };
const GROUND = { w: 50, h: 64, x0: B.CX - 25, y0: B.OY + 79 + 1 - 63 }; // crop window, inclusive of outline
module.exports = { FRAMES, LOOP_MS, torso: ['chrome'], legs: ['chrome'], hat: ['chrome'], items: { chrometrophy: ground(trophy) }, GROUND };
if (require.main === module) { const gif = require('./gif.js'); const k = 4, cols = [['redcap', null], ['chrome', 'mix'], ['chrome', 'full']], w = (B.W * 2 + 60) * k, rows = 182, h = rows * k, bg = [52, 60, 76], frames = [];
  for (let n = 0; n < FRAMES; n++) { const ph = n / FRAMES, o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) { o[i * 4] = bg[0]; o[i * 4 + 1] = bg[1]; o[i * 4 + 2] = bg[2]; }
    const put = (m, x0, sx, sy, sw, sh, dy) => { for (let y = 0; y < sh * k; y++) for (let x = 0; x < sw * k; x++) { const s = (((y / k | 0) + sy) * B.W + (x / k | 0) + sx) * 4; if (m[s + 3]) m.copy(o, ((dy * k + y) * w + x0 * k + x) * 4, s, s + 3); } };
    const full = new B.Fig(); B.neck(full); L.chrome(full, ph); T.chrome(full, ph); B.head(full); B.capHair(full, CAP.chrome); HT.chrome(full, ph); put(full.rgba(), 0, 0, 0, B.W, rows, 0);
    const mix = new B.Fig(); B.neck(mix); L.jeans(mix); T.chrome(mix, ph); B.head(mix); put(mix.rgba(), B.W, 0, 0, B.W, rows, 0);
    const g = module.exports.items.chrometrophy(ph).rgba(); put(g, B.W * 2 + 2, GROUND.x0, GROUND.y0, GROUND.w, GROUND.h, rows - GROUND.h - 0); frames.push(o); }
  require('fs').writeFileSync(process.argv[2], gif(w, h, frames, LOOP_MS / FRAMES));
  // contact sheet of 4 frames for checking
  const { png } = require('./avatar_base.js'); const pick = [1, 5, 8, 13], W2 = w, H2 = h * 2, half = Buffer.alloc((w / 2 * 2) * (h / 2 * 2) * 4); pick.forEach((n, j) => { const ox = j % 2 * w / 2, oy = (j >> 1) * h / 2; for (let y = 0; y < h / 2; y++) for (let x = 0; x < w / 2; x++) { const s = (y * 2 * w + x * 2) * 4, d = ((oy + y) * w + ox + x) * 4; frames[n].copy(half, d, s, s + 3); half[d + 3] = 255; } }); require('fs').writeFileSync(process.argv[3], png(w, h, half)); }
