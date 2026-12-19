// "Comet Skimmer": original side-view starfighter ground item. Teardrop hull,
// one swept tail fin, a hoop engine, and a belly wing that folds for parking.
// Loop: parked -> lifts -> hovers (engine burning) -> settles on its skids.
const B = require('./base2.js'), { C } = require('./outfits2.js'); require('./batch1.js'); const { ramp } = B;
const FRAMES = 40, GY = 188, WIN = { w: 70, h: 76, x0: B.CX - 32, y0: GY + B.OY + 2 - 76 };
const CREAM = ramp('#FFFDF2 #F6EBD2 #E6D3AE #B99E7C #836B58'), TEAL = ramp('#8FF0DF #3CC9B8 #1B9C93 #11696F #0C444F'), CORAL = ramp('#FFC0A0 #FF8F6B #F0633F #B83E2C #7C2823'), GUN = ramp('#A9B1C6 #7C86A0 #56607A #394158 #252B3E'), GLASS = ramp('#FFF3C4 #FFD166 #F0A832 #B8701F #7A4616');
const P1 = ramp('#C79BFF #A46BF5 #7E45DB #5B2DAE #40207D'), P2 = ramp('#FFFFFF #EBD9FF #D0AEFF #B184F5 #8F5FE0');
Object.assign(B.Z, { glow: 1, jet: 2, skid: 3, finBack: 4, hoop: 5, ship: 6, wing: 8 });
const clamp = v => Math.max(0, Math.min(1, v)), ease = v => { v = clamp(v); return v * v * (3 - 2 * v); };
/** 0 parked .. 1 flying. */
const up = n => n < 6 ? 0 : n < 14 ? ease((n - 6) / 8) : n < 30 ? 1 : n < 38 ? 1 - ease((n - 30) / 8) : 0;
const oval = (x, y, rx, ry) => [...Array(24)].map((_, i) => [x + Math.cos(i * Math.PI / 12) * rx, y + Math.sin(i * Math.PI / 12) * ry]);

function draw(f, n) { B.setBody('big'); const u = up(n), bob = u * Math.sin((n - 14) / 16 * Math.PI * 4) * 1.6, cy = GY - 16 - u * 21 + bob, tilt = u * .10 + u * Math.sin((n - 14) / 16 * Math.PI * 2) * .05, ca = Math.cos(tilt), sa = Math.sin(tilt);
  const X = p => p.map(([x, y]) => [x * ca - y * sa, x * sa + y * ca + cy]); const S = (part, p, r, o) => f.shape(part, X(p), r, o), O = (p, o, part = 'ship') => f.on(part, X(p), o), Ln = (p, r, t, part = 'ship') => f.line(part, X(p), r, t);
  // light on the floor under the lifters
  if (u > .05) { const w = 12 + u * 8 + (n % 2); f.shape('glow', oval(-3, GY - 1.5, w, 2), P1, { flat: 3 }); f.shape('glow', oval(-3, GY - 1.5, w * .6, 1.2), P1, { flat: 1 }); }
  // lifter jets
  if (u > 0) for (const x of [-12, 7]) { const L = Math.min((5 + (n % 3) * 1.6) * (u < 1 ? 1.5 : 1), GY - cy - 11); if (L < 1) continue; S('jet', [[x - 2.4, 8], [x + 2.4, 8], [x + .8, 9 + L], [x - .8, 9 + L]], P1, { flat: 1 }); S('jet', [[x - 1.2, 8], [x + 1.2, 8], [x, 9 + L * .6]], P2, { flat: 0 }); }
  // main burn, out of the hoop
  const burn = ease((u - .35) / .5); if (burn > 0) { const L = (6 + [0, 3, 1, 4][n % 4]) * burn; S('jet', [[22, -5.5], [25, -5.5], [25 + L, -.5], [25, 4.5], [22, 4.5]], P1, { flat: 1 }); S('jet', [[22, -3], [25, -3], [25 + L * .6, -.5], [25, 2], [22, 2]], P2, { flat: 0 }); }
  // skids retract
  const g = 1 - ease(u * 1.6); if (g > .05) for (const x of [-13, 8]) { S('skid', [[x - 1, 5], [x + 1.4, 5], [x + 1.4, 7 + 8 * g], [x - 1, 7 + 8 * g]], GUN, { flat: 3 }); S('skid', [[x - 4.5, 5.6 + 8 * g], [x + 4.5, 5.6 + 8 * g], [x + 3.6, 7.8 + 8 * g], [x - 3.6, 7.8 + 8 * g]], GUN, { flat: 1 }); }
  // tail fin
  S('finBack', [[4, -6], [13, -25], [20, -27], [18.5, -16], [19, -5]], TEAL, { lit: .25, sh: .7 }); O([[11.2, -21.5], [13, -25.5], [21, -28], [20, -21.5]], { r: CORAL }, 'finBack'); Ln([[10, -8], [15.6, -19]], TEAL, 3, 'finBack');
  // hoop engine
  S('hoop', oval(19, -.5, 5.4, 10.4), GUN, { lit: .34, sh: .72 }); O(oval(20.4, -.5, 3, 7.2), { r: burn > 0 ? P2 : GUN, t: burn > 0 ? (n % 2) : 4 }, 'hoop'); for (const y of [-7, 6]) Ln([[14.6, y], [17.2, y]], GUN, 4, 'hoop');
  // hull
  S('ship', [[-29, 2.4], [-25, -1], [-17, -5], [-8, -8.4], [2, -9.4], [11, -8], [17, -4.6], [17, 4], [10, 7.4], [-4, 8.6], [-17, 7.4], [-26, 4.6]], CREAM, { lit: 0, sh: 2 });
  O([[-30, 4], [18, 3], [18, 9], [-30, 9]], { t: 3 }); O([[-22, -1.6], [-8, -7.4], [4, -8.4], [12, -7], [12, -5.4], [-8, -4.8]], { t: 1 });
  O([[-30, 0], [-21.5, -5], [-20.4, 8], [-30, 8]], { r: CORAL }); Ln([[-21, -3], [-20.4, 7]], CREAM, 4); // nose
  O([[-20, 1.2], [18, -.8], [18, 2.2], [-20, 3]], { r: TEAL }); // stripe
  O([[-17, -3.6], [-10, -9], [0, -10.5], [4, -8], [2.6, -3.4], [-8, -2.6]], { r: GLASS, t: 2 }); O([[-14.5, -4.6], [-9, -7.6], [-4, -8.8], [-5, -6.6], [-11, -4]], { r: GLASS, t: 0 }); O([[-1, -10], [4.4, -9], [3, -3.4], [-1.4, -3.2]], { r: GLASS, t: 3 }); Ln([[-17, -3.2], [-8, -2.4], [2.8, -3.2], [4.4, -8.6]], GUN, 4); Ln([[-2.6, -9.6], [-3.6, -2.8]], GUN, 4);
  Ln([[10, -7], [10, 6.6]], CREAM, 3);
  // near wing: hangs folded when parked, swings out flat in flight
  const q = ease(u * 1.2), tip = [13 + q * 4, 4 + (1 - q) * 5 + q * 9]; S('wing', [[-8, 1.6], [7, 1], [tip[0], tip[1]], [tip[0] - 5 + q, tip[1] + 2.4], [-1 + q * 3, 6 + q]], TEAL, { lit: .3, sh: .8 }); Ln([[-6, 2.4], [6, 2]], TEAL, 0, 'wing'); O([[tip[0] - 5, tip[1] - 3], [tip[0] + 1, tip[1] - 4], [tip[0] + 1, tip[1] + 4], [tip[0] - 6, tip[1] + 4]], { r: CORAL }, 'wing');
  // beacon on the fin
  if (n % 10 < 3) O([[16, -28], [21, -28], [21, -25], [16, -25]], { r: GLASS, t: 0 }, 'finBack');
  B.setBody('mid'); }
module.exports = { FRAMES, WIN, draw: n => { const f = new B.Fig(); draw(f, n); return f; } };
if (require.main === module) { const fs = require('fs'), { png } = require('./avatar_base.js'), gif = require('./gif.js'), O2 = require('./outfits2.js'), k = 4, G = WIN, bg = [52, 60, 76], man = new B.Fig(); B.neck(man); O2.L.jeans(man); O2.T.sweater(man); B.head(man); const mm = man.rgba(), w = (B.W + G.w + 4) * k, h = 182 * k, frames = [];
  for (let n = 0; n < FRAMES; n++) { const o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) o.set([...bg, 255], i * 4); const put = (m, dx, sx, sy, sw, sh, dy) => { for (let y = 0; y < sh * k; y++) for (let x = 0; x < sw * k; x++) { const s = (((y / k | 0) + sy) * B.W + (x / k | 0) + sx) * 4; if (m[s + 3]) m.copy(o, ((dy * k + y) * w + dx * k + x) * 4, s, s + 3); } }; put(mm, 0, 0, 0, B.W, 182, 0); put(module.exports.draw(n).rgba(), B.W, G.x0, G.y0, G.w, G.h, 182 - G.h); frames.push(o); }
  fs.writeFileSync(process.argv[2], gif(w, h, frames, 110)); const pick = [0, 8, 11, 15, 19, 23, 33, 39], cw = G.w * 5, ch = G.h * 5, o = Buffer.alloc(cw * 4 * ch * 2 * 4); pick.forEach((n, j) => { for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) { const s = (((y / 5 | 0) + 182 - G.h) * k * w + ((x / 5 | 0) + B.W) * k) * 4; frames[n].copy(o, (((j >> 2) * ch + y) * cw * 4 + j % 4 * cw + x) * 4, s, s + 4); } }); fs.writeFileSync(process.argv[3], png(cw * 4, ch * 2, o));
  // anything touching the crop edge would be cut off in the app
  for (let n = 0; n < FRAMES; n++) { const m = module.exports.draw(n).rgba(); for (let y = 0; y < B.H; y++) for (let x = 0; x < B.W; x++) if (m[(y * B.W + x) * 4 + 3] && (x < G.x0 || x >= G.x0 + G.w || y < G.y0 || y >= G.y0 + G.h)) { console.log('cropped', n, x - G.x0, y - G.y0); y = B.H; break; } } }
