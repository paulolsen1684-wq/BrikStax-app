// Six outfits redrawn from the original designs, on base2.js.
const B = require('./base2.js'); const { ramp, SKIN, Fig, both, each2, R } = B;
const C = { wool: ramp('#C3C5C9 #ACAEB3 #94969B #74767C #505258'), yellow: ramp('#FFEB9A #FBDD62 #F5C83E #D9982B #A9681E'), steel: ramp('#E3EAEC #C3CED2 #9FACB3 #74838C #4C5963'), gold: ramp('#FFE58A #F7C64A #E8A92E #B5761E #7C4C14'),
  navy: ramp('#6D87AE #47597C #2F3B56 #222A40 #171C2D'), navyIn: ramp('#39435C #2A3246 #1D2333 #161A28 #10131E'), robe: ramp('#86C4EE #4A7EC9 #30589F #213E78 #16294F'), star: ramp('#FFFFFF #EEF2F6 #D5DCE4 #A9B4C1 #7B8795'),
  orange: ramp('#FFC08A #FFA155 #FF8024 #D95A1B #A23D16'), grey: ramp('#C5CBCD #A7AFB2 #8A9396 #666F73 #474E54'), tape: ramp('#F4F8F8 #DFE7E7 #C5D0D2 #98A5AA #6F7B82'), red: ramp('#F56A5E #E8433C #D02E2E #A01F28 #6B1520'), black: ramp('#4A4048 #2E272E #1D181F #151118 #0E0B11'),
  jean: ramp('#A9D2EC #85B6DA #6A9CC8 #45699F #2F4A7A'), white: ramp('#FFFFFF #F6F8FA #E4E9ED #B7C0C8 #838D98'), cream: ramp('#FFFFFF #F1F2F0 #DADFE0 #A9B1B6 #7B848C'), brown: ramp('#A67C62 #80594A #634338 #47302B #2F2020'), tan: ramp('#FFF0B8 #FBDD92 #F2B65A #D98232 #A4551F'), sandal: ramp('#C98A5C #A9683F #8A4F2E #673822 #472617'),
  green: ramp('#8CCB8F #66B070 #4E9A5C #37744C #24523A'), coal: ramp('#8A93A0 #5F6874 #474E5A #333844 #22252F'), straw: ramp('#FFE9A6 #F1CB76 #DDA94F #B27B38 #7E5228'), grass: ramp('#B7EE9A #7FD46A #56B24C #3A8640 #265B32') };
const STAR = ['..#..', '..#..', '#####', '.###.', '##.##'], STARs = ['.#.', '###', '.#.'], MOON = ['..###..', '.##....', '##.....', '##.....', '##....#', '.##..##', '..####.'];
const SKULL = ['.#####.', '#######', '#oo#oo#', '#oo#oo#', '###o###', '.#####.', '.#o#o#.', '.#.#.#.'];
const LION = ['....###....#.', '...#####..##.', '..##o####..#.', '.########..#.', '..#####...##.', '#..######.#..', '#########.#..', '#..########..', '...#######...', '..########...', '.###..####...', '.#.....###...', '.##...##.#...', '......#..##..'];
const gm = { '#': [C.gold, 1], o: [C.black, 3] }, rm = { '#': [C.red, 2], o: [C.gold, 1] }, sm = { '#': [C.star, 1] };

const collar = (f, r, o = {}) => each2((s, m) => { f.shape('collar', m([[4.5, 64.5], [8.5, 66], [13, 71], [9.5, 78], [3.5, 73], [1, 76], [3, 70]]), r, { lit: s < 0 ? .6 : .25, sh: .9 }); });
const vneck = (f, depth = 79) => f.on('body', both([[0, 60], [5.5, 66], [4, 72], [0, depth]]), { r: SKIN, t: 3 });

const T = {
  yellow(f) { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), C.yellow); B.sleeve(f, C.yellow, 93, {}); vneck(f, 77); collar(f, C.yellow);
    f.line('body', [[-1.5, 77], [-1.5, 104]], C.yellow, 4); f.line('body', [[2, 77], [2, 104]], C.yellow, 4); f.on('body', [[-1, 77], [2, 77], [2, 104], [-1, 104]], { t: 1 });
    f.on('body', [[-18, 99.5], [18, 99.5], [18, 105], [-18, 105]], { d: 1 }); f.line('body', [[-18, 99], [18, 99]], C.yellow, 4);
    const p = [[6, 79], [13.5, 79], [13.5, 86], [12, 88], [7.5, 88], [6, 86]]; f.on('body', p, { t: 1 }); f.line('body', [...p, p[0]], C.yellow, 3); f.line('body', [[6, 81.5], [13.5, 81.5]], C.yellow, 3);
    f.on('body', [[-14, 91], [-8, 94], [-4, 93], [-4, 98], [-14, 98]], { d: 1 }); f.on('body', [[5, 93], [13, 91], [15, 98], [5, 98]], { d: 1 }); },
  sweater(f) { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), C.wool, { lit: .16, sh: .84 }); B.sleeve(f, C.wool, 98, { pts: [[20.8, 94], [29.2, 92], [31, 98], [22.5, 100.5]] }); vneck(f, 76); collar(f, C.wool);
    f.on('body', [[-18, 99], [18, 99], [18, 105], [-18, 105]], { d: 1 }); f.line('body', [[-18, 98.6], [18, 98.6]], C.wool, 4); f.line('body', [[-14, 88], [-9, 92], [-5, 93]], C.wool, 3); f.line('body', [[5, 94], [10, 92], [13, 89]], C.wool, 4); f.on('body', [[4, 90], [15, 84], [17, 98], [4, 98]], { d: 1 }); },
  knight(f) { B.skinArms(f); B.sleeve(f, C.steel, 88); f.shape('body', both([...B.BASE.bodyR.slice(0, 5), [17.5, 88], [15.5, 96], [18, 104], [0, 104]]), C.steel, { lit: .26, sh: .72 });
    f.on('body', both([[0, 98], [19, 97], [19, 105], [0, 105]]), { d: -1 }); f.line('body', [[-17, 97], [17, 97]], C.steel, 4); f.on('body', [[-11, 73], [-5, 73], [-6, 84], [-11, 88]], { t: 0 });
    f.art(-6, 77, LION, rm, ['body']);
    f.shape('collar', both([[0, 65], [7, 64.5], [10, 68], [9, 73], [0, 75]]), C.steel, { lit: .3 }); f.on('collar', both([[0, 63], [6, 64], [6.5, 69], [0, 70.5]]), { r: SKIN, t: 3 }); f.line('collar', both([[0, 71], [7, 69.5]]).slice(0, 2), C.steel, 0);
    each2((s, m) => { const o = { lit: s < 0 ? .42 : .2, sh: s < 0 ? .8 : .6 };
      f.shape(R('cuff', s), m([[18.5, 82], [26.5, 80], [29.5, 86], [28, 91], [20.5, 92], [18.5, 88]]), C.steel, o); f.line(R('cuff', s), m([[19, 87], [29, 85.5]]), C.steel, 4); f.line(R('cuff', s), m([[20, 90], [28, 88.6]]), C.steel, 3);
      f.shape(R('pad', s), m([[12, 67], [18, 66.5], [24, 69], [28, 75], [28.5, 81], [24, 83.5], [18, 82], [14.5, 77]]), C.steel, o); f.line(R('pad', s), m([[15, 78], [20, 79.5], [28.5, 78]]), C.steel, 4); f.line(R('pad', s), m([[14, 74], [20, 75.5], [27.5, 74]]), C.steel, 3);
      f.shape(R('pad', s), m([[11.5, 62], [14.5, 62], [15, 76], [12.5, 76]]), C.steel, { lit: .6 }); }); },
  pirate(f) { B.skinArms(f); f.shape('skirt', both([[2.5, 100], [17, 100], [20.5, 113], [5, 114]]).slice(0, 4), C.navy, { lit: 0, sh: .5 }); f.shape('skirt', B.mir([[2.5, 100], [17, 100], [20.5, 113], [5, 114]]), C.navy, { lit: .3 });
    f.shape('body', both(B.BASE.bodyR), C.navy, { lit: .2, sh: .7 }); B.sleeve(f, C.navy, 97, { pts: [[18.5, 87], [28.5, 84.5], [32, 94], [21.5, 98]] });
    f.on('body', both([[0, 60], [4.5, 68], [4.5, 105], [0, 105]]), { r: C.navyIn, t: 2 }); f.on('body', both([[0, 60], [5, 66], [3, 72], [0, 75]]), { r: SKIN, t: 3 });
    each2((s, m) => { f.line('body', m([[4.5, 76], [4.5, 104]]), C.navy, 0); f.line('body', m([[5, 76], [12.5, 78], [9, 84], [12, 86], [5, 95]]), C.navy, 1); f.on('body', m([[5, 76], [12.5, 78], [9, 84], [12, 86], [5, 95]]), { d: 0 });
      f.line(R('cuff', s), m([[19, 89], [29, 86.5]]), C.navy, 0); f.shape('collar', m([[4, 61], [9, 60], [13, 64], [13.5, 71], [8, 76], [4.5, 72]]), C.navy, { lit: s < 0 ? .5 : .2, sh: .8 }); f.line('collar', m([[4.5, 62], [5, 72]]), C.navy, 0); });
    for (const y of [78, 82, 86, 90, 94, 98]) { f.dot(-3, y, C.gold, 0); f.dot(-2, y, C.gold, 2); f.dot(-3, y + 1, C.gold, 2); f.dot(-2, y + 1, C.gold, 3); } f.art(7, 84, SKULL, gm, ['body']); },
  wizard(f) { B.skinArms(f); f.shape('body', both([...B.BASE.bodyR.slice(0, 5), [16.5, 92], [18.5, 112], [0, 112]]), C.robe, { lit: .2, sh: .74 }); B.sleeve(f, C.robe, 98, { pts: [[20.5, 92], [29.5, 89.5], [32.5, 98], [22.5, 101]] });
    f.on('body', both([[0, 60], [7.5, 66], [5.5, 72], [0, 74]]), { r: SKIN, t: 3 }); f.line('body', both([[0, 74.6], [5.8, 72.6], [8, 67.5]]).slice(0, 3), C.robe, 0); f.line('body', [[-8, 67.5], [-5.8, 72.6], [0, 74.6]], C.robe, 0);
    f.art(1, 79, MOON, sm, ['body']); f.art(-9, 78, STARs, sm, ['body']); f.art(-5, 85, STARs, sm, ['body']); f.art(8, 87, STARs, sm, ['body']); for (const [x, y] of [[-11, 84], [-3, 78], [10, 79], [2, 90]]) f.dot(x, y, C.star, 2);
    f.on('body', [[-9, 97], [-7, 97], [-6, 113], [-10, 113]], { d: 1 }); f.on('body', [[5, 94], [8, 95], [9, 113], [5, 113]], { d: 1 }); f.line('body', [[-19, 110], [19, 110]], C.robe, 4); },
  worker(f) { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), C.orange, { lit: .22, sh: .8 }); B.sleeve(f, C.grey, 98, { r: C.grey, pts: [[21, 94], [29.2, 92], [31, 98], [22.5, 100]] });
    f.on('body', both([[0, 60], [8, 66], [0, 86]]), { r: C.grey, t: 2 }); f.on('body', both([[0, 60], [6, 66], [4, 70], [0, 71.5]]), { r: SKIN, t: 3 }); each2((s, m) => { f.line('body', m([[8.5, 67], [0.5, 86]]), C.orange, 4); f.on('body', m([[10, 66], [13.5, 66], [12, 97], [8.5, 97]]), { r: C.tape }); });
    f.on('body', [[-18, 93], [18, 93], [18, 97], [-18, 97]], { r: C.tape }); f.on('body', [[-18, 98], [18, 98], [18, 105], [-18, 105]], { d: 1 }); f.line('body', [[0, 86], [0, 104]], C.orange, 4); },
  plaid(f) { B.skinArms(f); f.shape('body', both(B.BASE.bodyR), C.red, { lit: .2, sh: .78 }); B.sleeve(f, C.red, 92, {});
    const check = (part) => { for (let i = 0; i < f.p.length; i++) { const q = f.p[i]; if (!q || q.r !== C.red || !part.includes(q.part)) continue; const x = i % B.W - B.CX, y = (i / B.W | 0) - B.OY, a = ((x + 200) % 8) < 4, b = ((y + 2) % 8) < 4; if (a && b) { q.r = C.black; q.t = Math.max(1, q.t - 1); } else if (a || b) q.t = Math.min(4, q.t + 1); } };
    check(['body', 'armL', 'armR', 'cuffL', 'cuffR']); vneck(f, 80); collar(f, C.red); f.line('body', [[0, 80], [0, 104]], C.black, 1); for (const y of [84, 90, 96, 101]) f.dot(1, y, C.white, 0); f.line('body', [[-17, 103], [17, 103]], C.red, 4); },
};
const L = {
  jeans(f) { B.legsBase(f); B.pants(f, C.jean, 142, { fade: true }); f.line(['legL', 'legR'], [[0, 104], [0, 112]], C.jean, 4); each2((s, m) => f.line(R('leg', s), m([[10, 105], [12, 109], [17, 110]]), C.jean, 4)); B.shoes(f, 'sneaker', C.white); },
  greaves(f) { B.legsBase(f); B.pants(f, C.steel, 142); B.shoes(f, 'greave', C.steel); each2((s, m) => { const G = R('leg', s), sh = R('shoe', s); f.line(G, m([[2, 117], [18, 115]]), C.steel, 4); f.on(G, m([[3, 119], [10, 117], [18, 119], [17.5, 126], [10, 130], [3, 126]]), { d: -1 }); f.line(G, m([[3, 119], [10, 117], [18, 119]]), C.steel, 4); f.line(G, m([[3, 126], [10, 130], [18, 126]]), C.steel, 4); f.line(G, m([[10, 119], [10, 128]]), C.steel, 1); f.line(G, m([[10, 132], [10, 141]]), C.steel, 0);
      for (const y of [142, 145.5, 149]) f.line(sh, m([[3, y], [12, y - 1], [23, y + 1]]), C.steel, 4);
      f.shape('skirt', m([[2, 102], [17.5, 102], [20.5, 112], [13, 118], [8, 112]]), C.steel, { lit: s < 0 ? .5 : .2, sh: .8 }); f.line('skirt', m([[6, 109], [19, 108]]), C.steel, 4); }); },
  striped(f) { B.legsBase(f); B.pants(f, C.cream, 130); for (let y = 104; y < 128; y += 8) f.on(['legL', 'legR'], [[-22, y], [22, y], [22, y + 4], [-22, y + 4]], { r: C.red }); each2((s, m) => f.shape(R('cuff', s), m([[2, 126], [19, 126], [20, 130], [18, 133], [3, 133]]), C.cream, { lit: .35, sh: .7 })); B.shoes(f, 'sandal', C.sandal); },
  wizard(f) { B.legsBase(f); B.pants(f, C.robe, 142, { fade: true }); f.art(-14, 130, STAR, sm, ['legL']); B.shoes(f, 'plain', C.coal); },
  worker(f) { B.legsBase(f); B.pants(f, C.tan, 130); each2((s, m) => { f.line(R('leg', s), m([[9, 105], [11, 110], [17, 111]]), C.tan, 4); f.dot(s < 0 ? -11 : 10, 107, C.tan, 4); }); f.line(['legL', 'legR'], [[0, 104], [0, 112]], C.tan, 4); B.shoes(f, 'boot', C.brown); },
  shorts(f) { B.legsBase(f); B.pants(f, C.green, 125); each2((s, m) => f.shape(R('cuff', s), m([[2.4, 114], [18, 110], [20, 124], [2.6, 125]]), C.green, { lit: .26, sh: .7 })); B.shoes(f, 'sandal', C.sandal); },
};
const HT = {
  tricorn(f) { f.shape('hat', both([[0, 8], [7, 9], [10, 14], [12, 26], [0, 27]]), C.navy); f.shape('brim', both([[0, 22], [5, 20], [10, 6], [15, 10], [24, 16], [38, 18], [37, 23], [28, 30], [22, 33], [12, 30], [0, 29]]), C.navyIn, { lit: .1, sh: .9, flat: 1 });
    f.on('brim', [[-38, 10], [-12, 6], [-20, 22], [-30, 28]], { d: 0 }); f.on('brim', [[12, 8], [40, 14], [30, 32], [16, 31]], { d: 1 }); each2((s, m) => f.line('brim', m([[0.5, 21.5], [5, 19.5], [10, 6.5], [15, 10.5], [24, 16.5], [37, 18.5]]), C.navy, 0)); each2((s, m) => f.line('brim', m([[0, 28], [12, 29], [22, 32], [28, 29], [37, 22]]), C.navy, 1)); f.art(-3, 21, SKULL, gm, ['brim']); },
  wizard(f) { f.shape('hat', [[-15, 27], [-10, 8], [-5, -6], [0, -12], [6, -12], [12, -7], [18, 0], [17, 3], [8, -2], [10, 10], [15, 27]], C.robe, { lit: .24, sh: .72 }); f.line('hat', [[4, -6], [9, -2], [16, 1]], C.robe, 4);
    for (const [x, y] of [[-3, -5], [-7, 8], [3, 3], [-11, 19], [9, 17]]) f.art(x - 2, y - 2, STAR, sm, ['hat']); f.art(-4, 15, MOON, sm, ['hat']); f.shape('brim', both([[0, 25], [14, 25], [28, 27], [36, 30], [28, 33], [14, 34.5], [0, 35]]), C.robe, { lit: .28, sh: .74 }); f.on('brim', both([[0, 32], [30, 31], [28, 34], [0, 36]]), { d: 1 }); },
  hardhat(f) { f.shape('hat', both([[0, 8], [8, 9], [16, 13], [22, 20], [24.5, 30], [0, 31]]), C.orange, { lit: .3, sh: .78 }); f.line('hat', [[-13, 30], [-10, 20], [-3, 12], [5, 9]], C.orange, 3); f.on('hat', [[-13, 30], [-10, 20], [-3, 12], [4, 9], [3, 13], [-5, 21], [-8, 30]], { d: 0 }); f.on('hat', [[-6, 16], [0, 13], [3, 15], [-2, 19]], { t: 0 }); f.shape('brim', both([[0, 29], [24, 28], [28.5, 30], [28, 33], [22, 34], [0, 33.5]]), C.orange, { lit: .3 }); f.line('brim', [[-27, 33], [27, 33]], C.orange, 4); },
  safari(f) { f.shape('hat', both([[0, 8], [9, 9], [15, 14], [18, 22], [18.5, 30], [0, 31]]), C.straw, { lit: .34, sh: .74 }); f.on('hat', [[-12, 15], [-6, 11], [-3, 14], [-9, 21]], { t: 0 }); f.on('hat', both([[0, 23], [20, 22], [20, 29], [0, 29.5]]), { r: C.grass }); f.line('hat', [[-18, 26], [18, 26]], C.grass, 3);
    f.shape('brim', both([[0, 27], [18, 27], [32, 29], [40, 32], [32, 35.5], [16, 37], [0, 37]]), C.straw, { lit: .3, sh: .64 }); f.line('brim', both([[0, 30], [18, 29.5]]), C.straw, 3); f.shape('hat', [[-19, 23], [-25, 19], [-26, 22], [-20, 26]], C.grass); },
};
const O = (t, l, h, hd) => () => { const f = new Fig(); B.neck(f); L[l](f); T[t](f); B.head(f, hd); if (h) { B.capHair(f, { wizard: 28, safari: 30, hardhat: 28, tricorn: 24 }[h]); HT[h](f); } return f.rgba(); };
module.exports = { C, collar, vneck, STARs, T, L, HT, CAP: { wizard: 28, safari: 30, hardhat: 28, tricorn: 24 }, outfits: [O('yellow', 'jeans'), O('knight', 'greaves'), O('pirate', 'striped', 'tricorn'), O('wizard', 'wizard', 'wizard'), O('worker', 'worker', 'hardhat'), O('plaid', 'shorts', 'safari'), O('sweater', 'jeans')] };
if (require.main === module) { const fs = require('fs'), { png } = require('./avatar_base.js'); const k = +process.argv[3] || 5, n = 3, im = [6, 0, 1, 2, 3, 4].map(i => module.exports.outfits[i]()), w = n * B.W * k, h = 2 * B.H * k, o = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i++) { o[i * 4] = 217; o[i * 4 + 1] = 201; o[i * 4 + 2] = 176; o[i * 4 + 3] = 255; }
  im.forEach((m, j) => { for (let y = 0; y < B.H * k; y++) for (let x = 0; x < B.W * k; x++) { const s = ((y / k | 0) * B.W + (x / k | 0)) * 4; if (m[s + 3]) m.copy(o, (((j / n | 0) * B.H * k + y) * w + j % n * B.W * k + x) * 4, s, s + 4); } }); fs.writeFileSync(process.argv[2], png(w, h, o)); }

if (require.main === module && process.argv[4]) { const fs = require('fs'), { png } = require('./avatar_base.js'), { dec } = require(process.argv[4]); const A = __dirname + '/../../assets/avatar_pixel/', k = 3, cw = B.W * k + 12, ch = B.H * k, w = cw * 6, h = ch * 2, o = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i++) { o[i * 4] = 217; o[i * 4 + 1] = 201; o[i * 4 + 2] = 176; o[i * 4 + 3] = 255; }
  const put = (m, x0, y0, W2, H2) => { for (let y = 0; y < H2; y++) for (let x = 0; x < W2; x++) { const s = ((y * m.h / H2 | 0) * m.w + (x * m.w / W2 | 0)) * 4, X = x0 + x | 0, Y = y0 + y | 0; if (m.o[s + 3] > 128 && X >= 0 && Y >= 0 && X < w && Y < h) m.o.copy(o, (Y * w + X) * 4, s, s + 3); } };
  const F = [['torso_01_yellowjacket', 'legs_01_bluejeans'], ['torso_22_knightarmor', 'legs_22_knightgreaves'], ['torso_20_piratecoat', 'legs_21_piratecrew', 'hat_14_piratetricorn'], ['torso_24_wizardstarrobe', 'legs_16_wizardstar', 'hat_19_wizardstar'], ['torso_17_cityworkervest', 'legs_09_cityworker', 'hat_17_cityhardhat'], ['torso_02_plaid', 'legs_04_greenshorts', 'hat_02_safari']];
  F.forEach(([t, l, ht], j) => { const u = 4.1, x = cw * j + cw / 2 - 32 * u, y = 8; const g = (d, n) => dec(A + d + '/' + n + '.png');
    put(g('legs', l), x + 13 * u, y + 71.2 * u, 38 * u | 0, 50 * u | 0); put(g('heads', 'head_01'), x + 21.5 * u, y + 25.2 * u, 21 * u | 0, 25.2 * u | 0); put(g('torsos', t), x + 8 * u, y + 45.2 * u, 48 * u | 0, 38 * u | 0);
    if (ht) { const m = g('hats', ht), q = Math.min(40.85 * u / m.w, 20.9 * u / m.h), W2 = m.w * q | 0, H2 = m.h * q | 0; put(m, x + 32 * u - W2 / 2, y + 38.9 * u - H2, W2, H2); } });
  module.exports.outfits.map(f => f()).forEach((m, j) => put({ w: B.W, h: B.H, o: m }, cw * j + 6, ch, B.W * k, B.H * k)); fs.writeFileSync(process.argv[5], png(w, h, o)); }
