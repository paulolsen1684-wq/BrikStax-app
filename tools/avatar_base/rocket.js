// Rocket ground item: idle → ignition → liftoff → gone → powered landing.
// It lands back on the pad, so the loop closes without a jump.
const B = require('./base2.js'), { C } = require('./outfits2.js'); require('./batch1.js'); const { ramp, both, each2 } = B;
const FRAMES = 56, GY = 188; // ground line; tall canvas so it exits through the Den's ceiling
const HULL = ramp('#FFFFFF #F1F4F8 #D9E0E8 #A3AFBC #6E7B8A'), DARK = C.onyx, SMOKE = ramp('#FFFFFF #EEF1F5 #D5DBE3 #B3BCC8 #929DAB'), GLOW = ramp('#FFF6D8 #FFE3A3 #F7C98A #D9B49A #B3A3A0');
const F1 = ramp('#FFB347 #FF8A2B #F2601E #D8431A #A82E14'), F2 = ramp('#FFF3B0 #FFE066 #FFD040 #FFB92E #F09A20'), F3 = ramp('#FFFFFF #FFFFFF #FFFBE6 #FFF3C0 #FFE890');
const clamp = v => Math.max(0, Math.min(1, v)), rnd = n => { const x = Math.sin(n * 127.1) * 43758.5453; return x - Math.floor(x); };
const circle = (x, y, r) => [...Array(18)].map((_, i) => [x + Math.cos(i * Math.PI / 9) * r, y + Math.sin(i * Math.PI / 9) * r * .86]);

/** Height above the pad, per frame. */
const alt = n => n < 18 ? 0 : n < 28 ? Math.pow((n - 17) / 10, 2) * 226 : n < 32 ? 999 : n < 43 ? Math.pow((43 - n) / 11, 1.9) * 226 : 0;
const thrust = n => n < 10 ? 0 : n < 18 ? clamp((n - 9) / 6) : n < 28 ? 1 : n < 32 ? 0 : n < 43 ? .85 : n === 43 ? .4 : 0;
// puffs: [birth, life, side, drift, size]
const PUFFS = []; const burst = (a, b, count, size, seed) => { for (let i = 0; i < count; i++) PUFFS.push([a + (b - a) * i / count, 9 + rnd(seed + i) * 5, i % 2 ? 1 : -1, 5 + rnd(seed + i * 3) * 15, size * (.65 + rnd(seed + i * 7) * .6), rnd(seed + i * 11)]); };
burst(11, 18, 10, 6, 1); burst(18, 24, 12, 8.5, 40); burst(38, 43, 9, 6.4, 90);

function draw(f, n) { B.setBody('big'); const a = alt(n), t = thrust(n), by = GY - 5 - a + (n >= 14 && n < 18 ? (n % 2 ? .5 : 0) : 0), shake = n >= 13 && n < 18 ? (n % 2 ? .6 : -.4) : 0, near = clamp(1 - a / 60) * t;
  f.shape('pad', both([[0, GY - 3], [17, GY - 3], [19, GY], [0, GY]]), C.slate, { lit: .2, sh: .8 }); f.line('pad', [[-17, GY - 3], [17, GY - 3]], C.slate, 0); for (let i = -2; i <= 2; i++) f.dot(i * 7, GY - 2, (n >> 2) + i & 1 ? C.red : C.slate, (n >> 2) + i & 1 ? 0 : 4, ['pad']);
  for (const [b, life, side, drift, size, j] of PUFFS) { const age = n - b; if (age < 0 || age > life) continue; const k = age / life, r = size * (k < .35 ? .4 + k * 1.7 : 1 - Math.pow((k - .35) / .65, 2) * .92); if (r < 1) continue; const x = side * (4 + drift * Math.pow(k, .7)), y = GY - 3 - r * .55 - k * (4 + j * 7); const part = j > .72 ? 'smokeFront' : 'smoke', warm = near > .3 && Math.abs(x) < 13, rr = warm ? GLOW : SMOKE;
    const p = circle(x, Math.min(y, GY - r * .8), r); f.shape(part, p, rr, { flat: 2 }); f.on(part, circle(x - r * .25, Math.min(y, GY - r * .8) - r * .3, r * .62), { r: rr, t: 1 }); f.on(part, circle(x - r * .36, Math.min(y, GY - r * .8) - r * .44, r * .28), { r: rr, t: 0 }); }
  if (a < 400) { const X = p => p.map(([x, y]) => [x + shake, y + by]);
    if (t > 0) { const L = (12 + (n % 3) * 3 + rnd(n) * 4) * t * (a > 4 ? 1.25 : .5), cut = Math.min(L, GY - by - 1), w = 4.6; for (const [k, r, ww] of [[1, F1, 1], [.72, F2, .74], [.42, F3, .46]]) f.shape('fire', X(both([[0, -1], [w * ww, -1], [w * ww * 1.12, cut * k * .35], [w * ww * .5, cut * k * .75], [0, cut * k]])), r, { flat: 2 });
      if (a < 6) for (let i = 0; i < 6; i++) { const q = rnd(n * 9 + i), s = i % 2 ? 1 : -1; f.shape('fire', circle(s * (7 + q * 10), GY - 4 - rnd(n * 5 + i) * 7, 1.1), F2, { flat: 1 }); } }
    each2((s, m) => f.shape('rocket', X(m([[4, -20], [5.6, -19], [11, -5], [11, 1], [7, -2], [4, -2]])), C.red, { lit: s < 0 ? .5 : .1, sh: s < 0 ? .95 : .6 }));
    for (const x of [-3.2, 0, 3.2]) f.shape('rocket', X([[x - 1.2, -3], [x + 1.2, -3], [x + 1.9, 1.4], [x - 1.9, 1.4]]), C.slate, { flat: x < 0 ? 2 : 3 });
    f.shape('rocket', X(both([[0, -68], [1.3, -64], [3.2, -58], [5, -51], [5.8, -44], [6.2, -34], [6.2, -2], [0, -2]])), HULL, { lit: .30, sh: .70 });
    f.on('rocket', X(both([[0, -70], [1.5, -64], [3.6, -57.5], [0, -57.5]])), { r: C.red }); f.line('rocket', X([[-4, -57], [4, -57]]), C.red, 4);
    for (const [y0, y1] of [[-41, -38], [-21, -18.4]]) f.on('rocket', X([[-7, y0], [7, y0], [7, y1], [-7, y1]]), { r: DARK, t: 2 }); f.on('rocket', X([[-3.4, -18], [.4, -18], [.4, -10], [-3.4, -10]]), { r: DARK, t: 2 }); f.on('rocket', X([[.4, -10], [4.2, -10], [4.2, -2], [.4, -2]]), { r: DARK, t: 2 });
    f.on('rocket', X(circle(0, -48.6, 2.9)), { r: C.slate, t: 4 }); f.on('rocket', X(circle(0, -48.6, 2)), { r: C.sky, t: 2 }); f.on('rocket', X([[-1.4, -50], [.2, -50], [.2, -48.8], [-1.4, -48.8]]), { t: 0 }); f.line('rocket', X([[-5.4, -30], [4.6, -30]]), HULL, 3); for (const y of [-35, -26]) f.dot(Math.round(shake), Math.round(y + by), HULL, 3, ['rocket']); }
  B.setBody('mid'); }
const WIN = { w: 52, h: 204, x0: B.CX - 26, y0: 0 };
module.exports = { FRAMES, WIN, draw: n => { const f = new B.Fig(); draw(f, n); return f; } };
if (require.main === module) { const { png } = require('./avatar_base.js'), gif = require('./gif.js'), k = 4, G = WIN, bg = [52, 60, 76]; const O2 = require('./outfits2.js'); const man = new B.Fig(); B.neck(man); O2.L.jeans(man); O2.T.sweater(man); B.head(man); const mm = man.rgba(); const w = (B.W + G.w + 8) * k, h = 182 * k, frames = [];
  for (let n = 0; n < FRAMES; n++) { const o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) { o[i * 4] = bg[0]; o[i * 4 + 1] = bg[1]; o[i * 4 + 2] = bg[2]; o[i * 4 + 3] = 255; } const put = (m, dx, sx, sy, sw, sh, dy) => { for (let y = Math.max(0, -dy * k); y < sh * k; y++) for (let x = 0; x < sw * k; x++) { const s = (((y / k | 0) + sy) * B.W + (x / k | 0) + sx) * 4; if (m[s + 3]) m.copy(o, ((dy * k + y) * w + dx * k + x) * 4, s, s + 3); } }; put(mm, 0, 0, 0, B.W, 182, 0); put(module.exports.draw(n).rgba(), B.W, G.x0, G.y0, G.w, G.h, 182 - G.h + 0); frames.push(o); }
  require('fs').writeFileSync(process.argv[2], gif(w, h, frames, 110)); const pick = [0, 12, 16, 20, 23, 26, 30, 37, 41, 44, 50, 55], cw = G.w * 3, ch = 150 * 3, o = Buffer.alloc(cw * 6 * ch * 2 * 4); pick.forEach((n, j) => { for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) { const s = (((y / 3 | 0) + 182 - 150) * k * w + ((x / 3 | 0) + B.W) * k) * 4, d = (((j / 6 | 0) * ch + y) * cw * 6 + j % 6 * cw + x) * 4; frames[n].copy(o, d, s, s + 4); } }); require('fs').writeFileSync(process.argv[3], png(cw * 6, ch * 2, o)); }
