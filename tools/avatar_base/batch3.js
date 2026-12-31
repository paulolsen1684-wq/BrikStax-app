// Batch 3, Block Party: the outfit for inviting three friends.
// Adds to the tables in outfits2.js.
const B = require('./base2.js'), O2 = require('./outfits2.js'); const { ramp, SKIN, both, each2, R } = B, { C, T, L, HT, CAP } = O2;
const P = { violet: ramp('#B49AF2 #8A68DC #6843BC #482C8C #2C1A5C'), plum: ramp('#7A6A9C #574877 #3F3359 #2B223F #1B152A'), tee: ramp('#FFFFFF #F7F5EF #E6E2D8 #B9B4AC #858078'),
  pink: ramp('#FFB3D1 #FF7FB0 #EE5590 #B93468 #7A1F44'), mint: ramp('#C6FFE6 #7CF0BC #3FCB92 #25946A #155A41'), sky: ramp('#CDEFFF #86D0FA #46A8EA #2B77B8 #18487A') };
const BITS = [C.gold, P.pink, P.mint, P.sky, C.orange];
// Two-pixel confetti, each with its light side to the left.
const bit = (f, parts, x, y, k, tall) => { const r = BITS[k % 5]; f.dot(x, y, r, 0, parts); f.dot(tall ? x : x + 1, tall ? y + 1 : y, r, 2, parts); };
Object.assign(T, { party(f) {
  B.skinArms(f); f.shape('body', both(B.BASE.bodyR), P.tee, { lit: .4, sh: .9 }); B.sleeve(f, P.violet, 97, { r: C.gold, pts: [[20.6, 93], [29.0, 91], [31, 97.4], [22.4, 100]] });
  f.on('body', both([[0, 60], [6.5, 66], [5, 71], [0, 73]]), { r: SKIN, t: 3 }); f.line('body', [[-6, 72], [0, 75], [5.5, 72]], P.tee, 3);
  // A brick on the tee: 2 studs, front and light top edge.
  f.on('body', [[-4.5, 85], [4.5, 85], [4.5, 92], [-4.5, 92]], { r: P.pink, t: 2 }); f.on('body', [[-4.5, 85], [4.5, 85], [4.5, 86.2], [-4.5, 86.2]], { t: 0 }); f.on('body', [[2.6, 86.2], [4.5, 86.2], [4.5, 92], [2.6, 92]], { t: 3 });
  for (const x of [-3, 1]) f.on('body', [[x, 82.6], [x + 2.4, 82.6], [x + 2.4, 85], [x, 85]], { r: P.pink, t: 1 });
  each2((s, m) => { f.on('body', m([[9, 66], [5.6, 76], [5.8, 105], [19, 105], [19, 68]]), { r: P.violet }); f.on('body', m([[13.6, 72], [19, 70], [19, 105], [14.4, 105]]), { d: s < 0 ? 0 : 1 });
    f.on('body', m([[5.8, 99.6], [19, 99.6], [19, 105], [5.8, 105]]), { r: C.gold, t: s < 0 ? 1 : 2 }); f.line('body', m([[5.8, 99], [18, 99]]), P.violet, 4); f.line('body', m([[5.4, 77], [5.4, 104]]), P.violet, 4);
    f.shape('collar', m([[5, 63.6], [9.5, 65.4], [12.6, 71], [8.6, 80], [5.4, 77.4], [4, 70]]), C.gold, { lit: s < 0 ? .55 : .25, sh: .85 }); });
  [[-15, 75, 0], [-12, 80, 1], [-15, 84, 2, 1], [-9, 85, 3], [-13, 89, 4], [-8, 92, 0, 1], [-15, 94, 3], [-11, 96, 2], [11, 73, 2], [14, 77, 1, 1], [10, 81, 3], [13, 84, 0], [8, 87, 4], [14, 90, 2], [10, 92, 1, 1], [8, 96, 0], [13, 96, 3]].forEach(([x, y, k, t]) => bit(f, ['body'], x, y, k, t));
  each2((s, m) => { const A = R('arm', s); [[18, 74, 1], [22, 78, 0, 1], [20, 83, 2], [24, 86, 4], [22, 90, 3, 1]].forEach(([x, y, k, t]) => bit(f, [A], s < 0 ? -x - 1 : x, y, k + (s < 0 ? 2 : 0), t)); }); } });
Object.assign(L, { party(f) {
  B.legsBase(f); B.pants(f, P.plum, 142, { fade: true }); f.line(['legL', 'legR'], [[0, 104], [0, 112]], P.plum, 4);
  each2((s, m) => { const G = R('leg', s); f.on(G, m([[13, 100], [16.2, 100], [17, 143], [13.6, 143]]), { r: C.gold, t: s < 0 ? 1 : 2 }); f.line(G, m([[12.6, 104], [13.2, 141]]), P.plum, 4); f.on(G, m([[5, 108], [9, 108], [9, 122], [6, 122]]), { d: s < 0 ? -1 : 0 }); });
  B.shoes(f, 'sneaker', C.white, P.pink); each2((s, m) => f.on(R('shoe', s), m([[2, 146], [8, 144], [9, 151], [2, 151]]), { r: P.sky, t: s < 0 ? 1 : 2 })); } });
Object.assign(HT, { party(f) {
  // Tilted cone, striped, with a pompom and a folded gold rim.
  const tip = [3, -8], l = [-15.5, 21], r = [16.5, 20], at = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
  f.shape('hat', [tip, [5, -7], at(tip, r, .5), r, [8, 23.5], [-6, 24.4], l, at(tip, l, .5), [1, -7]], P.sky, { lit: .3, sh: .70 });
  [[.20, .36, P.pink], [.52, .68, C.gold], [.84, .97, P.mint]].forEach(([a, b, c]) => f.on('hat', [at(tip, l, a), [at(tip, l, a)[0] * .5 + at(tip, r, a - .07)[0] * .5, at(tip, l, a)[1] + 1.6], at(tip, r, a - .1), at(tip, r, b - .1), [at(tip, l, b)[0] * .5 + at(tip, r, b - .07)[0] * .5, at(tip, l, b)[1] + 1.8], at(tip, l, b)], { r: c }));
  f.shape('brim', [[-17.6, 20], [-6, 23], [8, 22.4], [18, 18.6], [18.6, 22.4], [8, 26.6], [-7, 27.4], [-18.4, 24]], C.gold, { lit: .3, sh: .75 }); f.line('brim', [[-17, 21.4], [-6, 24.2], [8, 23.6], [17.6, 20]], C.gold, 0);
  const a = [...Array(18)].map((_, i) => { const q = i * Math.PI / 9, z = i % 2 ? 5.4 : 4.3; return [3 + Math.cos(q) * z, -10 + Math.sin(q) * z]; }); f.shape('brim', a, P.pink, { lit: .38, sh: .72 }); f.on('brim', [[0, -13], [3, -14], [3, -11], [0, -10]], { t: 0 }); } });
Object.assign(CAP, { party: 0 });
module.exports = [['party', 'party', 'party'], ['party', 'party', 'party', 1], ['party', 'party', 'party']];
