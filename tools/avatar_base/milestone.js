// Trophy reward sets: "Neon Arcade" and "Storm Keeper" (2026-12-19).
// Every piece is animated over the same 32 frames and the app picks frames
// from the clock, so the pieces of a set always move together.
//   node tools/avatar_base/milestone.js <out.gif> <sheet.png>
const B = require('./base2.js'), { C, T, L, HT } = require('./outfits2.js'); const { ramp, both, mir, each2, R } = B;
const FRAMES = 32, TAU = Math.PI * 2, hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t)), frac = v => v - Math.floor(v);
const oval = (x, y, rx, ry, n = 28) => [...Array(n)].map((_, i) => [x + Math.cos(i * TAU / n) * rx, y + Math.sin(i * TAU / n) * ry]);
Object.assign(B.Z, { puddle: .5, rain: 16, bolt: 14, cloud: 13, cab: 5, deck: 8, mar: 9, scr: 7, jar: 5, lid: 6, floor: .5 });
B.Z.visor ??= 13.5;
/** Straight to pixels, for things that float on empty canvas. x/y unscaled. */
const put = (f, x, y, part, r, t = 2) => { x = Math.round(x) + B.CX; y = Math.round(y) + B.OY; if (x >= 0 && y >= 0 && x < B.W && y < B.H) f.p[y * B.W + x] = { part, r, t }; };

// ── Neon Arcade ─────────────────────────────────────────────────────────────
const BLK = ramp('#66637E #45425A #302D42 #211F30 #161422'), GLS = ramp('#4A4468 #2C2644 #1B1630 #110D22 #0A0716'), PUR = ramp('#9C7BF2 #7350D0 #5436A4 #382374 #22154C');
/** Pink to violet to cyan and back, 16 steps. */
const HUES = [...Array(16)].map((_, i) => { const k = 1 - Math.abs(i / 8 - 1), P = hex('#FF3DA5'), V = hex('#9A5CFF'), Y = hex('#22DDFF'), c = k < .5 ? mix(P, V, k * 2) : mix(V, Y, k * 2 - 1); return [mix(c, [255, 255, 255], .72), mix(c, [255, 255, 255], .3), c, mix(c, [20, 12, 50], .35), mix(c, [20, 12, 50], .6)]; });
const NEON = ramp('#FF3DA5'); // marker: recoloured by light() below
/** Same formula for every piece, so the light runs down the whole outfit. */
const light = (f, ph) => { for (let i = 0; i < f.p.length; i++) { const q = f.p[i]; if (!q || q.r !== NEON) continue; const y = i / B.W | 0, run = frac(y / 44 - ph * 2); q.r = HUES[Math.floor(frac(y / 150 - ph) * 16)]; q.t = run < .16 ? 0 : run < .34 ? 1 : run < .8 ? 2 : 3; } };
const ICON = ['.##.##.', '#######', '#######', '#######']; // a 2-stud brick

T.neon = (f, ph = 0) => { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), BLK, { lit: .2, sh: .8 }); B.sleeve(f, BLK, 97, { pts: [[20.4, 93], [29, 90.6], [31, 97.4], [22.2, 100]] });
  f.on('body', [[-18, 99], [18, 99], [18, 105], [-18, 105]], { d: 1 }); f.line('body', [[-18, 98.4], [18, 98.4]], BLK, 4); f.line('body', [[-1.5, 74], [-1.5, 104]], BLK, 4);
  f.on('body', [[-.6, 73], [1.2, 73], [1.2, 105], [-.6, 105]], { r: NEON, t: 2 });
  each2((s, m) => { const A = R('arm', s); f.on(A, m([[18.4, 70], [21, 71], [28.8, 92], [26, 93.6]]), { r: NEON, t: 2 }); f.on('body', m([[17.4, 74], [17.4, 76.6], [1.6, 86.4], [1.6, 83.8]]), { r: NEON, t: 2 });
    f.on(R('cuff', s), m([[20, 95], [31, 92], [31, 94], [20.4, 97]]), { r: NEON, t: 2 });
    f.line('body', m([[5, 93], [12, 91]]), BLK, 4); f.line('body', m([[5, 94], [12, 92]]), BLK, 1);
    f.shape('collar', m([[0, 69], [4, 63.4], [10, 63], [12.4, 67], [11, 72], [4, 75], [0, 75]]), BLK, { lit: s < 0 ? .5 : .2, sh: .8 }); f.line('collar', m([[1, 74], [5, 73.4], [11.4, 70]]), NEON, 2); });
  f.art(5, 88, ICON, { '#': [NEON, 1] }, ['body']); light(f, ph); };

L.neon = (f, ph = 0) => { B.legsBase(f); B.pants(f, BLK, 141); B.shoes(f, 'sneaker', C.star, NEON);
  each2((s, m) => { const G = R('leg', s), S = R('shoe', s); f.on(G, m([[13.6, 103], [16, 103], [17.2, 113], [16.4, 141], [14, 141], [14.8, 113]]), { r: NEON, t: 2 }); f.line(G, m([[4, 122], [13, 125]]), BLK, 4); f.line(G, m([[4, 123], [13, 126]]), BLK, 1); f.on(S, m([[2, 139], [16.6, 139], [17, 141], [2, 141]]), { r: BLK, t: 2 }); f.on(S, m([[13, 146], [17, 142.6], [18.6, 144], [15, 148]]), { r: NEON, t: 2 }); }); light(f, ph); };

HT.neon = (f, ph = 0) => { const n = Math.round(ph * FRAMES) % FRAMES, ey = 47, vis = ['visor'];
  f.shape('visor', both([[0, 36], [20, 35.6], [25, 38], [24.6, 47], [17, 51], [5, 51], [2.6, 48.8], [0, 48.4]]), GLS, { lit: .1, sh: .9 }); f.line('visor', [[-21, 36.8], [21, 36.8]], GLS, 0); f.line('visor', [[-16, 40], [-19, 45]], GLS, 1);
  if (n < 20) { const p = n < 10 ? -16 + n * 3.4 : 16 - (n - 10) * 3.4, dir = n < 10 ? -1 : 1; for (let k = 0; k < 12; k++) for (let j = -1; j <= 1; j++) f.raw(p + dir * k, ey + j, HUES[Math.floor(frac(p / 60 + .5 + k / 40) * 16)], k < 3 ? 0 : k < 6 ? 2 : k < 9 ? 3 : 4, vis); }
  else { const eye = n === 25 || n === 26 ? ['.....', '#####', '.....'] : ['..#..', '.###.', '##.##']; for (const x0 of [-12, 7]) eye.forEach((row, j) => [...row].forEach((ch, i) => { if (ch === '#') f.raw(x0 + i, ey - 1 + j, HUES[8], 1, vis); })); }
  f.shape('hat', both([[0, 10.4], [12, 12], [21, 18], [26, 27], [27.4, 38], [23.6, 38], [22.2, 28.6], [18, 21.6], [10.4, 16.8], [0, 15.4]]), BLK, { lit: .2, sh: .8 }); f.line('hat', both([[0, 12.8], [11, 14.2], [19.6, 19.8], [24.2, 28]]).slice(0, 4), NEON, 2); f.line('hat', mir([[0, 12.8], [11, 14.2], [19.6, 19.8], [24.2, 28]]), NEON, 2);
  each2((s, m) => { f.shape('brim', m(oval(25.6, 44.6, 5.8, 9)), BLK, { lit: s < 0 ? .4 : .2, sh: .75 }); f.on('brim', m(oval(26.4, 44.6, 3.6, 6.2)), { r: NEON, t: 2 }); f.on('brim', m(oval(26.6, 44.6, 2, 4)), { r: GLS, t: 2 }); }); light(f, ph); };

const CW = { w: 58, h: 106, x0: B.CX - 29, y0: 188 + B.OY + 2 - 106 }, GY = 188;
const PC = [C.red, C.yellow, C.jean, C.green, C.orange].map(r => r), TXT = ['##..##..#.#.#', '#.#.#.#.#.#.#', '##..##..#.##.', '#.#.#.#.#.#.#', '##..#.#.#.#.#'];
/** Field colours per cell, or -1. Loop: drop fills two rows, they flash and
 *  clear, two new rows rise from below. */
const field = n => { const g = [...Array(13)].map(() => Array(10).fill(-1)), A = [0, 0, 2, 2, -1, -1, 3, 3, 3, 4], D = [4, 2, 2, 0, -1, -1, 3, 1, 1, 1]; let flash = false;
  if (n < 22) { g[11] = [...A]; g[12] = [...D]; const col = n < 3 ? 7 : n < 5 ? 6 : n < 7 ? 5 : 4, row = Math.min(11, Math.floor(n * .72)); for (const [a, b] of [[0, 0], [0, 1], [1, 0], [1, 1]]) if (row + a < 13) g[row + a][col + b] = 1; flash = n >= 18 && n % 2 === 0; }
  else if (n >= 27) { g[11] = [...A]; g[12] = [...D]; } else if (n >= 24) g[12] = [...A]; return [g, flash]; };
const cabinet = n => { const f = new B.Fig(); B.setBody('big'); const ph = n / FRAMES, Y = p => p.map(([x, y]) => [x, y + GY]), S = (p, a, r, o) => f.shape(p, Y(a), r, o), O = (p, a, o) => f.on(p, Y(a), o), Ln = (p, a, r, t) => f.line(p, Y(a), r, t), box = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
  S('cab', [[-19, -88], [19, -88], [19, -52], [21, -42], [21, 0], [-21, 0], [-21, -42], [-19, -52]], PUR, { lit: .12, sh: .84 }); O('cab', box(-22, -5, 22, 1), { r: BLK });
  S('scr', box(-16, -84, 16, -51), BLK, { lit: .08, sh: .92 }); O('scr', box(-13, -82, 13, -53), { r: GLS, t: 3 });
  const [g, flash] = field(n); for (let r = 0; r < 13; r++) for (let c = 0; c < 10; c++) if (g[r][c] >= 0) for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) put(f, -10 + c * 2 + b, GY - 81 + r * 2 + a, 'scr', flash && r > 10 ? C.star : PC[g[r][c]], flash && r > 10 ? 0 : a + b === 0 ? 1 : a + b === 2 ? 3 : 2);
  for (let r = 0; r < 27; r++) { put(f, -12, GY - 81 + r, 'scr', PUR, 2); put(f, 11, GY - 81 + r, 'scr', PUR, 2); }
  S('mar', box(-22, -103, 22, -87), PUR, { lit: .1, sh: .9 }); O('mar', box(-20, -101, 20, -89), { r: GLS, t: 2 }); for (const p of [[[-21, -102], [20, -102]], [[-21, -88.4], [20, -88.4]], [[-21.4, -102], [-21.4, -88]], [[20.6, -102], [20.6, -88]]]) Ln('mar', p, NEON, 2);
  const on = !(n === 14 || n === 16); TXT.forEach((row, j) => [...row].forEach((ch, i) => { if (ch === '#') put(f, -7 + i, GY - 97 + j, 'mar', HUES[8], on ? 0 : 3); }));
  S('deck', [[-21, -51], [21, -51], [24, -41], [-24, -41]], BLK, { lit: .1, sh: .9 }); O('deck', [[-24, -43], [24, -43], [24, -40], [-24, -40]], { d: 1 });
  const tilt = n < 7 ? -1 : n > 22 && n < 28 ? 1 : 0; for (let k = 0; k < 4; k++) put(f, -11 + Math.round(tilt * k / 3), GY - 47 - k, 'deck', C.steel, 1); for (const [a, b] of [[0, 0], [1, 0], [0, 1], [1, 1], [-1, 0], [-1, 1], [0, -1]]) put(f, -11 + tilt + a, GY - 52 + b, 'deck', C.red, a + b < 0 ? 0 : 2);
  [[3, C.yellow, 2], [9, C.green, 7], [15, C.jean, 13]].forEach(([x, r, k]) => { const lit = n % 16 === k || n % 16 === k + 1; for (let a = 0; a < 3; a++) for (let b = 0; b < 2; b++) put(f, x + a, GY - 47 + b, 'deck', r, lit ? 0 : b ? 3 : 2); });
  O('cab', box(-8, -33, 8, -11), { r: BLK, t: 2 }); Ln('cab', [[-8, -33], [8, -33]], BLK, 0); for (const x of [-4, 3]) { for (let k = 0; k < 5; k++) put(f, x, GY - 28 + k, 'cab', C.gold, n % 16 < 8 ? 0 : 2); } Ln('cab', [[-5, -18], [5, -18]], BLK, 4);
  for (const x of [-16, 15]) O('cab', box(x, -36, x + 2, -8), { r: NEON, t: 2 }); light(f, ph); B.setBody('mid'); return f; };

// ── Storm Keeper ────────────────────────────────────────────────────────────
const CLD = ramp('#FFFFFF #D5DDE8 #A5B1C4 #73809A #48526A'), BOLT = ramp('#FFFFFF #FFF9C9 #FFE557 #F5B324 #B8750F'), RAIN = ramp('#F2FBFF #BDE6FF #7FC5F5 #4C93CC #2D6496'), COAT = ramp('#A3B4F2 #6C80D4 #4759AC #303D80 #1F2856'), WATER = ramp('#E6F8FF #9CD6F5 #5FA9D8 #3E7FB2 #285A87'), NIGHT = ramp('#8CA3F0 #4A5EA6 #293868 #1A2448 #10172F'), BOOT = ramp('#FFF0A0 #FFDC55 #F7BE2B #CC861A #8E5512');
/** Brightness of the lightning at frame n: one big double strike, one small. */
const FL = n => ({ 9: 2, 10: 2, 12: 2, 13: 1, 23: 1 })[n % FRAMES] || 0;
const flash = (f, n, rs, max = 1) => { const k = Math.min(FL(n), max); if (k) for (let i = 0; i < f.p.length; i++) { const q = f.p[i]; if (q && rs.includes(q.r)) q.t = Math.max(0, q.t - k); } };
const at = ph => Math.round(ph * FRAMES) % FRAMES;
const ZAP = (x, y, k = 1) => [[0, 0], [6, 0], [3, 10], [9, 10], [-2, 30], [1.4, 16], [-4, 16]].map(([a, b]) => [x + a * k, y + b * k]);

T.storm = (f, ph = 0) => { const n = at(ph), w = x => Math.sin(ph * TAU + x * .22) * .9; B.skinArms(f);
  f.shape('body', [...both([...B.BASE.bodyR.slice(0, 5), [16.6, 92], [20.6, 117]])].filter((_, i, a) => i !== a.length).concat(), COAT, { lit: .2, sh: .76 });
  f.shape('body', [[-16.6, 92], [16.6, 92], ...[21, 14, 7, 0, -7, -14, -21].map(x => [x, 117 + w(x)])], COAT, { lit: .2, sh: .76 });
  B.sleeve(f, COAT, 98, { pts: [[19.6, 91], [29.2, 88.4], [32, 97.4], [21.8, 100.6]] }); each2((s, m) => f.on(R('cuff', s), m([[21, 96], [32.4, 93], [33, 98], [21.6, 101]]), { r: BOOT }));
  f.line('body', [[-1.6, 76], [-1.6, 118]], COAT, 4); f.line('body', [[-.6, 76], [-.6, 118]], COAT, 1); for (const y of [82, 91, 100]) { f.line('body', [[-4, y], [3, y]], BOOT, 2); f.line('body', [[-4, y + 1], [3, y + 1]], BOOT, 4); }
  each2((s, m) => { f.line('body', m([[6, 99], [14, 97]]), COAT, 4); f.line('body', m([[6, 100], [14, 98]]), COAT, 1); f.on('body', m([[7, 104], [9.6, 104], [12, 119], [8.6, 119]]), { d: 1 });
    f.shape('collar', m([[0, 78], [2, 70], [4, 62.6], [10, 61.4], [16, 65], [16.6, 71], [10, 76.6]]), COAT, { lit: s < 0 ? .5 : .24, sh: .82 }); f.on('collar', m([[2.4, 72], [4.4, 64.6], [8.6, 64], [7, 70], [1.6, 77]]), { r: BOOT, t: s < 0 ? 2 : 3 }); });
  f.on('body', [[-19, 113], [-23, 120], [23, 120], [19, 113]], { d: 1 }); f.on('body', ZAP(7, 80, .38), { r: BOLT, t: FL(n) ? 0 : 2 }); flash(f, n, [COAT, BOOT, B.SKIN]); };

const TROU = ramp('#7B88A8 #535F80 #39435F #272F47 #191F31');
L.storm = (f, ph = 0) => { const n = at(ph); B.setBody('big'); const py = 163.6, seen = []; for (const [x, y] of [[0, 0]]) f.shape('puddle', oval(x, py, 40, 4.4), WATER, { lit: .12, sh: .9 }); // body is unscaled here, so this is real canvas space
  f.on('puddle', oval(-12, py - 1.4, 17, 1.2), { t: 1 });
  for (const [x, off, dy] of [[-29, 0, .4], [29, .36, -.4], [-8, .7, 2.2], [17, .84, 2.4]]) { const a = frac(ph * 2 + off), r = 2 + a * 11; if (a < .72) f.line('puddle', [...oval(x, py + dy, r, r * .26, 20), [x + r, py + dy]], WATER, a < .4 ? 0 : 1); if (a > .9) { put(f, x - 2, py + dy - 3, 'rain', RAIN, 1); put(f, x + 2, py + dy - 3, 'rain', RAIN, 1); } if (a < .1) { put(f, x - 4, py + dy - 5, 'rain', RAIN, 0); put(f, x + 4, py + dy - 5, 'rain', RAIN, 0); } }
  B.setBody('mid'); B.legsBase(f); B.pants(f, TROU, 134); B.shoes(f, 'boot', BOOT, ramp('#F5F1E0')); each2((s, m) => { const S = R('shoe', s); f.on(S, m([[2, 128], [20, 128], [20, 131], [2, 131]]), { r: COAT, t: 2 }); f.on(S, m([[5, 133], [7.4, 133], [7.4, 141], [5, 141]]), { t: 0 }); }); flash(f, n, [BOOT, TROU, WATER]); };

const DROPS = [...Array(26)].map((_, i) => ({ x: -30 + (i * 37 % 61), off: frac(i * .618), k: 2 }));
HT.storm = (f, ph = 0) => { const n = at(ph), b = Math.round(Math.sin(ph * TAU) * 1.3), dx = Math.round(Math.cos(ph * TAU) * 1.6), P = (x, y, rx, ry, o) => f.shape('cloud', oval(x + dx, y + b, rx, ry), CLD, o);
  for (const d of DROPS) { const a = frac(ph * d.k + d.off), y = 14 + b + a * 148; if (Math.abs(d.x) < 17 && y > 30 && y < 62) continue; for (let j = 0; j < 4; j++) put(f, d.x + dx, y + j, 'rain', RAIN, j < 1 ? 2 : j < 3 ? 1 : 0); }
  if (FL(n) === 2) { f.shape('bolt', ZAP(27 + dx, 12 + b, 1.15), BOLT, { flat: 1 }); f.shape('bolt', ZAP(28.4 + dx, 12 + b, .8), BOLT, { flat: 0 }); }
  if (n === 23) f.shape('bolt', ZAP(-31 + dx, 12 + b, .62), BOLT, { flat: 1 });
  P(-19, 7, 11, 7.6, { lit: .5, sh: .95 }); P(20, 7.4, 11, 7.2, { lit: .3, sh: .8 }); P(8, 1, 12, 10, { lit: .3, sh: .8 }); P(-7, -.6, 13, 11, { lit: .5, sh: 1 }); P(0, 8, 21, 6.4, { lit: .3, sh: .9 });
  f.on('cloud', [[-32, 10.4 + b], [34, 10.4 + b], [34, 18 + b], [-32, 18 + b]], { d: 1 }); f.on('cloud', oval(-11 + dx, -5 + b, 5, 2.6), { t: 0 });
  const K = [B.INK, B.INK, B.INK, B.INK, B.INK], blink = n === 18 || n === 19, yell = FL(n) === 2; for (const x of [-9, 6]) for (let i = 0; i < 3; i++) for (let j = 0; j < (blink ? 1 : 3); j++) put(f, x + dx + i, 2 + b + j + (blink ? 2 : 0), 'cloud', K); if (!blink) for (const x of [-9, 6]) put(f, x + dx, 2 + b, 'cloud', CLD, 0);
  for (const [x, y] of [[-11, -1], [-10, -1], [-9, 0], [-8, 0], [-7, 1]]) { put(f, x + dx, y + b, 'cloud', CLD, 4); put(f, -x - 1 + dx, y + b, 'cloud', CLD, 4); } // brows
  for (let x = -2; x <= 1; x++) { put(f, x + dx, 7 + b, 'cloud', K); if (yell) for (let j = 1; j < 3; j++) put(f, x + dx, 7 + b + j, 'cloud', j === 2 ? C.red : K); } if (!yell) { put(f, -3 + dx, 8 + b, 'cloud', K); put(f, 2 + dx, 8 + b, 'cloud', K); }
  flash(f, n, [CLD], 2); };

const JW = { w: 50, h: 66, x0: B.CX - 25, y0: GY + B.OY + 2 - 66 };
const jar = n => { const f = new B.Fig(); B.setBody('big'); const ph = n / FRAMES, k = FL(n), Y = p => p.map(([x, y]) => [x, y + GY]), S = (p, a, r, o) => f.shape(p, Y(a), r, o), O = (a, o, p = 'jar') => f.on(p, Y(a), o), b = Math.sin(ph * TAU) * 1.2;
  if (k) S('floor', oval(0, -1.4, 22 + k, 2.4), BOLT, { flat: k === 2 ? 1 : 2 });
  S('jar', [[-12, -48], [12, -48], [13, -44], [18, -39], [19, -33], [19, -7], [16, -1], [12, 0], [-12, 0], [-16, -1], [-19, -7], [-19, -33], [-18, -39], [-13, -44]], NIGHT, { lit: .1, sh: .9 }); O([[-12, -48], [12, -48], [13, -44], [-13, -44]], { d: -1 });
  O([[-20, -6], [20, -6], [17, 1], [-17, 1]], { d: 1 });
  const dim = !k && n % 8 < 2, Z = (x, y, s, t) => O(ZAP(x, y, s), { r: BOLT, t }); // inside
  if (k === 2) { Z(-4, -27, .82, 1); Z(-3, -27, .5, 0); Z(8, -26, .5, 1); } else if (k === 1) Z(-6, -27, .7, 1); else if (dim) Z([-9, 4, -2, 8][n >> 3], -26, .42, 2);
  for (const [x, y, rx, ry] of [[-8, -31, 7, 4.6], [8, -30.6, 7, 4.4], [0, -33.4, 8, 5.6]]) O(oval(x, y + b, rx, ry), { r: CLD, t: 2 }); O(oval(-3, -35.6 + b, 5, 2.2), { t: k ? 0 : 1 }); O([[-15, -28.6 + b], [15, -28.6 + b], [15, -25 + b], [-15, -25 + b]].map(p => p), {});
  f.line('jar', Y([[-15.6, -36], [-15.6, -9]]), C.star, 0); f.line('jar', Y([[-14.4, -35], [-14.4, -20]]), C.star, 1); f.line('jar', Y([[15.4, -32], [15.4, -14]]), NIGHT, 0); f.line('jar', Y([[-10, -2.4], [9, -2.4]]), NIGHT, 0);
  S('lid', [[-14, -56], [14, -56], [14.6, -54], [14.6, -47], [-14.6, -47], [-14.6, -54]], C.gold, { lit: .24, sh: .76 }); f.line('lid', Y([[-14, -50]].concat([[14, -50]])), C.gold, 4); for (const x of [-9, -3, 3, 9]) f.line('lid', Y([[x, -55], [x, -51]]), C.gold, 3); S('lid', [[-4, -60.6], [4, -60.6], [4.6, -56], [-4.6, -56]], C.gold, { lit: .3 });
  if (k) for (let i = 0; i < f.p.length; i++) { const q = f.p[i]; if (q && q.r === NIGHT) q.t = Math.max(0, q.t - k); } B.setBody('mid'); return f; };

module.exports = { FRAMES, keys: ['neon', 'storm'], items: { arcade: { draw: cabinet, win: CW }, stormjar: { draw: jar, win: JW } } };

if (require.main === module) { const fs = require('fs'), { png } = require('./avatar_base.js'), gif = require('./gif.js'), k = 3, rows = 182, W = (B.W * 2 + CW.w + JW.w + 12), w = W * k, h = rows * k, frames = [];
  for (let n = 0; n < FRAMES; n++) { const ph = n / FRAMES, o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) o.set([52, 60, 76, 255], i * 4);
    const blit = (m, x0, sx, sy, sw, sh, dy, from = 0) => { for (let y = from * k; y < sh * k; y++) for (let x = 0; x < sw * k; x++) { const s = (((y / k | 0) + sy) * B.W + (x / k | 0) + sx) * 4; if (m[s + 3]) m.copy(o, ((dy * k + y) * w + x0 * k + x) * 4, s, s + 3); } };
    const man = (key, x0) => { const l = d => { const f = new B.Fig(); d(f); return f.rgba(); }; for (const d of [f => L[key](f, ph), f => { B.neck(f); T[key](f, ph); }, f => B.head(f), f => HT[key](f, ph)]) blit(l(d), x0, 0, 0, B.W, rows, 0); };
    man('neon', 0); blit(cabinet(n).rgba(), B.W, CW.x0, CW.y0, CW.w, CW.h, rows - CW.h); man('storm', B.W + CW.w + 12); blit(jar(n).rgba(), B.W * 2 + CW.w + 12, JW.x0, JW.y0, JW.w, JW.h, rows - JW.h); frames.push(o); }
  try { fs.writeFileSync(process.argv[2], gif(w, h, frames, 110)); } catch (e) { console.log('gif:', e.message); }
  const pick = (process.argv[4] || '2,9').split(',').map(Number), o = Buffer.concat(pick.map(n => frames[n])); fs.writeFileSync(process.argv[3], png(w, h * pick.length, o));
  for (const [name, { draw, win: G }] of Object.entries(module.exports.items)) for (let n = 0; n < FRAMES; n++) { const m = draw(n).rgba(); for (let y = 0; y < B.H; y++) for (let x = 0; x < B.W; x++) if (m[(y * B.W + x) * 4 + 3] && (x < G.x0 || x >= G.x0 + G.w || y < G.y0 || y >= G.y0 + G.h)) { console.log('cropped', name, n, x - G.x0, y - G.y0); y = B.H; break; } } }
