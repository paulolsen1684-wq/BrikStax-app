// Holiday ground items (2026-12-22): a Christmas snow globe and New Year
// fireworks. Only a few drawings each; every drawing is exported twice in a
// row so the app's 110 ms frame clock shows each one for 220 ms.
//   node tools/avatar_base/holiday.js <out.gif> <sheet.png>
const B = require('./base2.js'), { C } = require('./outfits2.js'); require('./batch1.js'); const { ramp, both } = B;
const TAU = Math.PI * 2, GY = 188, HOLD = 2, frac = v => v - Math.floor(v);
const oval = (x, y, rx, ry, n = 32) => [...Array(n)].map((_, i) => [x + Math.cos(i * TAU / n) * rx, y + Math.sin(i * TAU / n) * ry]);
Object.assign(B.Z, { gbase: 5, globe: 6, tube: 5, crate: 4, glow: 16 });
/** Straight to pixels, for things on empty canvas or inside the glass. */
const put = (f, x, y, part, r, t = 2) => { x = Math.round(x) + B.CX; y = Math.round(y) + B.OY; if (x >= 0 && y >= 0 && x < B.W && y < B.H) f.p[y * B.W + x] = { part, r, t }; };

// ── Snow globe ──────────────────────────────────────────────────────────────
const GLASS = ramp('#F4FBFF #D4ECF8 #A9D3EE #7DB0D6 #5A8CB8'), SNOW = ramp('#FFFFFF #F3F8FC #DCE7F0 #B9C8D6 #93A5B8'), PINE = ramp('#7FD18F #4CAF6A #2F8A50 #1F6A3E #14492B'), WOOD = ramp('#E0866A #C4523F #A03530 #7A2427 #52171D');
const GLOBE_N = 8; // drawings
const FLAKES = [...Array(16)].map((_, i) => ({ x: -13 + (i * 7.3 % 26), off: frac(i * .618 + .1), sway: i % 3 }));
const globe = d => { const f = new B.Fig(); B.setBody('big'); const Y = p => p.map(([x, y]) => [x, y + GY]), S = (p, a, r, o) => f.shape(p, Y(a), r, o), O = (p, a, o) => f.on(p, Y(a), o), cy = -30, R0 = 17;
  S('gbase', [[-19, -12], [19, -12], [21, -3], [22, 0], [-22, 0], [-21, -3]], WOOD, { lit: .24, sh: .78 }); O('gbase', [[-22, -8], [22, -8], [22, -5.6], [-22, -5.6]], { r: C.gold, t: 1 }); O('gbase', [[-22, -2], [22, -2], [22, 0], [-22, 0]], { d: 1 });
  S('globe', oval(0, cy, R0, R0), GLASS, { lit: .16, sh: .84 });
  O('globe', [[-16, -18], [16, -18], [16, -12], [-16, -12]].map(p => p), { r: SNOW, t: 2 }); O('globe', oval(0, -17, 16, 4), { r: SNOW, t: 1 }); // snow drift on the floor
  O('globe', [[0, -43], [7, -21], [-7, -21]], { r: PINE, t: 2 }); O('globe', [[0, -43], [-7, -21], [-2, -21]], { r: PINE, t: 1 }); O('globe', [[-1.4, -21], [1.4, -21], [1.4, -18], [-1.4, -18]], { r: C.cocoa, t: 3 });
  for (const [y, w] of [[-36, 3], [-29, 5], [-23, 6]]) O('globe', [[-w, y], [w, y - 1.2], [w, y], [-w, y + 1.2]], { r: SNOW, t: 1 }); // snow on the branches
  const twinkle = d % 2; put(f, 0, GY - 45, 'globe', C.gold, twinkle ? 0 : 1); put(f, -1, GY - 44, 'globe', C.gold, 1); put(f, 1, GY - 44, 'globe', C.gold, 1); put(f, 0, GY - 43, 'globe', C.gold, 1); if (twinkle) { put(f, 0, GY - 47, 'globe', C.gold, 0); put(f, -2, GY - 44, 'globe', C.gold, 1); put(f, 2, GY - 44, 'globe', C.gold, 1); }
  for (const [x, y, r] of [[-3, -33, C.red], [3, -27, C.sky], [-4, -25, C.gold], [2, -37, C.red], [5, -23, C.red]]) put(f, x, GY + y, 'globe', r, (d + x) % 4 < 2 ? 0 : 2);
  for (const k of FLAKES) { const a = frac(k.off + d / GLOBE_N), x = k.x + [0, 1, 0, -1][(d + k.sway) % 4] * (k.sway ? 1 : 0), y = cy - 15 + a * 28; if (Math.hypot(x, y - cy) < R0 - 2.4) put(f, x, GY + y, 'globe', SNOW, 0); }
  O('globe', oval(-7, -38, 4.4, 2.6), { t: 0 }); O('globe', oval(-11, -33, 1.6, 3), { t: 0 }); O('globe', oval(9, -22, 4, 5), { d: 1 });
  B.setBody('mid'); return f; };
const GW = { w: 50, h: 54, x0: B.CX - 25, y0: GY + B.OY + 2 - 54 };

// ── Fireworks ───────────────────────────────────────────────────────────────
const TUBE = ramp('#5E77D8 #3B55B8 #2A3E94 #1D2C6E #131D4C'), CRATE = ramp('#E2B07A #C98E57 #A56F40 #7A502E #533620'), F2 = ramp('#FFF3B0 #FFE066 #FFD040 #FFB92E #F09A20');
const PINK = ramp('#FFE0F0 #FF9CCB #FF4FA0 #D12E7A #8E1C55'), CYAN = ramp('#E6FCFF #9CF0FF #36D6F5 #1E9CC4 #146B8C'), GOLD = ramp('#FFFFFF #FFF2B0 #FFD94A #E9A91E #A8700F');
const FW_N = 8, TOP = -118; // drawings; burst centre height
// per drawing: rocket height (0..1) or burst [colour, radius, fade]
const PLAN = [{ fuse: 1 }, { up: .3 }, { up: .75 }, { burst: [GOLD, 6, 0] }, { burst: [GOLD, 14, 0], b2: [PINK, 5, 0] }, { burst: [GOLD, 19, 1], b2: [PINK, 11, 0] }, { burst: [GOLD, 22, 3], b2: [PINK, 14, 2] }, { b2: [PINK, 16, 3] }];
/** Rays as solid streaks with a bright head; fading shortens them and lets them droop. */
const burst = (f, cx, cy, [r, rad, fade], rays) => { const tail = [.55, .4, .22, .12][fade];
  for (let i = 0; i < rays; i++) { const a = i * TAU / rays + .2, at = k => [cx + Math.cos(a) * rad * k, cy + Math.sin(a) * rad * k + fade * k * k * 3];
    for (let s = 0; s <= 12; s++) { const k = 1 - tail * s / 12, [x, y] = at(k), t = s < 2 ? (fade > 1 ? 1 : 0) : s < 6 ? 1 + (fade > 1) : 2 + (fade > 2); put(f, x, y, 'glow', r, Math.min(4, t)); }
    if (fade < 2) { const [x, y] = at(1); for (const [u, v] of [[1, 0], [0, 1], [-1, 0], [0, -1]]) put(f, x + u, y + v, 'glow', r, 1); } }
  if (rad < 8) for (let u = -2; u <= 2; u++) for (let v = -2; v <= 2; v++) if (Math.abs(u) + Math.abs(v) < 3) put(f, cx + u, cy + v, 'glow', r, Math.abs(u) + Math.abs(v)); };
const fireworks = d => { const f = new B.Fig(); B.setBody('big'); const Y = p => p.map(([x, y]) => [x, y + GY]), S = (p, a, r, o) => f.shape(p, Y(a), r, o), O = (p, a, o) => f.on(p, Y(a), o), st = PLAN[d];
  S('crate', [[-15, -12], [15, -12], [15, 0], [-15, 0]], CRATE, { lit: .2, sh: .8 }); f.line('crate', Y([[-15, -6], [15, -6]]), CRATE, 4); for (const x of [-9, 9]) f.line('crate', Y([[x, -12], [x, 0]]), CRATE, 3);
  S('tube', [[-6, -30], [6, -30], [6, -12], [-6, -12]], TUBE, { lit: .24, sh: .74 }); O('tube', [[-7, -27], [7, -27], [7, -24], [-7, -24]], { r: C.gold, t: 1 }); O('tube', [[-7, -18], [7, -18], [7, -15.5], [-7, -15.5]], { r: C.gold, t: 1 }); O('tube', [[-6, -31], [6, -31], [6, -29], [-6, -29]], { d: 2 });
  f.line('tube', Y([[-8, -31], [8, -31]]), TUBE, 4);
  if (st.fuse) { put(f, 8, GY - 27, 'glow', F2, 0); put(f, 9, GY - 28, 'glow', F2, 1); put(f, 7, GY - 29, 'glow', F2, 1); }
  if (st.up) { const y = -32 + (TOP + 32) * st.up; for (let j = 0; j < 12; j++) put(f, 0, GY + y + j, 'glow', F2, j < 2 ? 0 : j < 6 ? 1 : 3); put(f, -1, GY + y + 1, 'glow', F2, 1); put(f, 1, GY + y + 1, 'glow', F2, 1); }
  if (st.burst) burst(f, 0, GY + TOP, st.burst, 16);
  if (st.b2) burst(f, -10, GY + TOP + 30, st.b2, 12);
  if (d === 5 || d === 6) for (const [x, y] of [[13, -132], [-16, -124], [18, -110], [-20, -100], [9, -100]]) put(f, x + (d === 6 ? 1 : 0), GY + y + (d - 5) * 3, 'glow', CYAN, d === 5 ? 0 : 2); // glitter
  B.setBody('mid'); return f; };
const FW = { w: 60, h: 150, x0: B.CX - 30, y0: GY + B.OY + 2 - 150 };

// One entry per item: drawings, crop window, still drawing for the thumbnail.
const ITEMS = { snowglobe: { draw: globe, n: GLOBE_N, win: GW, still: 3 }, fireworks: { draw: fireworks, n: FW_N, win: FW, still: 5 } };
module.exports = { HOLD, ITEMS };

if (require.main === module) { const fs = require('fs'), { png } = require('./avatar_base.js'), gif = require('./gif.js'), O2 = require('./outfits2.js'), k = 3, rows = 182;
  const man = new B.Fig(); B.neck(man); O2.L.jeans(man); O2.T.sweater(man); B.head(man); const mm = man.rgba();
  const W = B.W + GW.w + FW.w + 8, w = W * k, h = rows * k, frames = [];
  for (let n = 0; n < 16; n++) { const o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) o.set([30, 34, 48, 255], i * 4);
    const blit = (m, x0, sx, sy, sw, sh, dy) => { for (let y = Math.max(0, -dy) * k; y < sh * k; y++) for (let x = 0; x < sw * k; x++) { const s = (((y / k | 0) + sy) * B.W + (x / k | 0) + sx) * 4; if (m[s + 3]) m.copy(o, ((dy * k + y) * w + x0 * k + x) * 4, s, s + 3); } };
    blit(mm, 0, 0, 0, B.W, rows, 0); blit(globe((n >> 1) % GLOBE_N).rgba(), B.W, GW.x0, GW.y0, GW.w, GW.h, rows - GW.h); blit(fireworks((n >> 1) % FW_N).rgba(), B.W + GW.w + 8, FW.x0, FW.y0, FW.w, FW.h, rows - FW.h); frames.push(o); }
  fs.writeFileSync(process.argv[2], gif(w, h, frames, 110)); fs.writeFileSync(process.argv[3], png(w, h * 4, Buffer.concat([2, 8, 10, 12].map(n => frames[n]))));
  for (const [name, { draw, n, win: G }] of Object.entries(ITEMS)) for (let d = 0; d < n; d++) { const m = draw(d).rgba(); for (let y = 0; y < B.H; y++) for (let x = 0; x < B.W; x++) if (m[(y * B.W + x) * 4 + 3] && (x < G.x0 || x >= G.x0 + G.w || y < G.y0 || y >= G.y0 + G.h)) { console.log('cropped', name, d, x - G.x0, y - G.y0); y = B.H; break; } } }
