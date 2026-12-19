// Batch 2: every remaining outfit. Adds to the tables in outfits2.js.
// The frost set is an original polar explorer design, not a redraw.
const B = require('./base2.js'), O2 = require('./outfits2.js'); require('./batch1.js');
const { ramp, SKIN, both, each2, R, mir } = B, { C, collar, vneck, T, L, HT, CAP } = O2;
Object.assign(C, {
  sand: ramp('#FBE3AE #EDCB8A #D6AC68 #AD8048 #7A5630'), mint: ramp('#C4F0D8 #9ADBBB #74BD9E #4E937C #336859'),
  beige: ramp('#F0DFC2 #DCC4A0 #C2A57F #96795A #6A533D'), marine: ramp('#8FB0E2 #5C82C2 #3D5E9C #2A4274 #1B2C50'),
  ember: ramp('#FFC48A #FF9F55 #F27E33 #C4531F #8A3516'), ice: ramp('#F5FCFF #D5EBF7 #B0D2E8 #7BA3C4 #4F7496'),
  fur: ramp('#FFFFFF #F7F3EA #E6DDCD #BFB19C #8E806E'), brass: ramp('#FFE3A0 #F4BC58 #D9923A #A9602A #743C1C'),
  linen: ramp('#FFFDF4 #F3EEDF #E0D8C4 #B5A98F #857A64'), cloak: ramp('#93C486 #6BA163 #4C8049 #345D36 #223F27'),
  amberglass: ramp('#FFDDA0 #FFB25C #E87F34 #B4511F #7C3314'), rope: ramp('#F6E3B8 #DDBF86 #BA955A #876537 #5C4222'),
});
// new part names: drawing order
Object.assign(B.Z, { hood: 0.5, capeW: 9.5, clasp: 10, pouch: 4.5, ring: 4.5, bow: 12.5, helm: 13, furr: 13.5, lens: 15, visor: 15 });

const ANCHOR = ['..#..', '.#.#.', '..#..', '.###.', '..#..', '#.#.#', '.###.'], FLAKE = ['..#..', '#.#.#', '.###.', '#.#.#', '..#..'];
const gm = { '#': [C.gold, 1] }, im = { '#': [C.marine, 1] }, wm = { '#': [C.star, 0] }, STAR3 = ['.#.', '###', '.#.'];
const LONG = { pts: [[21, 94], [29.2, 92], [31, 98], [22.5, 100]] }, ROLL = { pts: [[18.2, 84], [26.8, 81.4], [29, 88.4], [20, 91.4]] };

// ── Tops ─────────────────────────────────────────────────────────────────
const crew = f => f.on('body', both([[0, 60], [6.5, 66], [5, 71], [0, 73]]), { r: SKIN, t: 3 });
const hem = (f, c, y = 101) => { f.on('body', [[-19, y], [19, y], [19, 105], [-19, 105]], { d: 1 }); f.line('body', [[-18, y - .4], [18, y - .4]], c, 4); };
const glow = f => f.on('body', [[-14, 75], [-6, 74], [-3, 79], [-8, 86], [-14, 88]], { d: -1 });
const fold = f => f.on('body', [[-3, 105], [4, 95], [12, 88], [19, 84], [19, 105]], { d: 1 });
const top = (f, c, end, cuff, long) => { B.skinArms(f); f.shape('body', both(long ? [...B.BASE.bodyR.slice(0, 5), [16.5, 92], [18.4, long], [0, long]] : B.BASE.bodyR), c, { lit: .22, sh: .78 }); B.sleeve(f, c, end, cuff); };
const box = (f, p, q, c, t) => { f.on(p, q, { r: c, t }); f.line(p, [...q, q[0]], c, 4); };
const neckband = (f, r) => { f.shape('collar', both([[0, 64], [7.4, 63.4], [10, 67], [8.6, 72.4], [0, 74.4]]), r, { lit: .3, sh: .78 }); f.line('collar', [[-8, 66.6], [0, 68.4], [8, 66.6]], r, 4); };
/** Open front over a shirt of colour `under`. */
const openOver = (f, c, under) => { f.on('body', both([[0, 60], [20, 60], [20, 106], [0, 106]]), { r: under }); crew(f);
  each2((s, m) => { f.on('body', m([[8, 66], [4, 78], [4, 106], [20, 106], [20, 66]]), { r: c }); f.line('body', m([[7.6, 67], [4, 78], [4, 104]]), c, 4); }); };
const lanyard = (f, strap, card) => { each2((s, m) => f.line('body', m([[6.6, 67], [0.6, 86]]), strap, s < 0 ? 1 : 2)); box(f, 'body', [[-3, 86], [3.6, 86], [3.6, 96], [-3, 96]], card, 2); f.dot(0, 85, C.steel, 1); };
const tee = f => { top(f, C.chalk, 86, {}); crew(f); f.line('body', [[-6, 72], [0, 74.6], [5.5, 72]], C.chalk, 3); f.on('body', [[-6, 105], [2, 99], [12, 95], [19, 88], [19, 105]], { d: 1 }); };
const FONT = { B: ['##.', '#.#', '##.', '#.#', '##.'], r: ['...', '###', '#..', '#..', '#..'], i: ['#', '.', '#', '#', '#'], k: ['#..', '#.#', '##.', '##.', '#.#'], S: ['###', '#..', '###', '..#', '###'], t: ['.#.', '###', '.#.', '.#.', '.##'], a: ['...', '.##', '#.#', '#.#', '.##'], x: ['...', '#.#', '.#.', '.#.', '#.#'] };
const logo = (f, y, studs) => { const rows = ['', '', '', '', '']; [...'BrikStax'].forEach((ch, i) => FONT[ch].forEach((r, j) => { rows[j] += (i ? '.' : '') + r; }));
  const w = rows[0].length + 2, bar = '-'.repeat(w), full = [bar, ...rows.map(r => '-' + r + '-'), bar]; if (studs) full.unshift('.ooo.'.repeat(9).replace(/\./g, ' ').slice(0, w));
  f.art(-Math.round(w / 2), y, full, { '-': [C.onyx, 3], '.': [C.onyx, 3], '#': [C.amber, 1], o: [C.amber, 2] }, ['body']); };
const badgeStar = f => { f.art(-1, 89, STAR3, wm, ['body']); f.line('body', [[-1.4, 94], [2, 94]], C.star, 0); };

Object.assign(T, {
  tunic(f) { top(f, C.sand, 86, ROLL, 110); vneck(f, 79); f.line('body', [[-5.6, 68], [0, 79], [5, 68]], C.sand, 4); glow(f); fold(f);
    f.on('body', [[-19, 93.4], [19, 93.4], [19, 96.8], [-19, 96.8]], { r: C.rope, t: 1 }); for (let x = -17; x < 18; x += 3) f.line('body', [[x, 93.4], [x + 1.4, 96.4]], C.rope, 3); f.line('body', [[-18, 97.2], [18, 97.2]], C.sand, 4);
    f.shape('collar', [[3, 92.6], [8, 92.6], [8.6, 97], [10, 104], [7.6, 104.4], [6, 98], [4.6, 103], [2.6, 102.6]], C.rope, { lit: .5 }); },
  tidevest(f) { top(f, C.linen, 86); openOver(f, C.mint, C.linen); glow(f); fold(f);
    each2((s, m) => { box(f, 'body', m([[6.6, 82], [13.4, 82], [13.4, 88], [12, 90], [8, 90], [6.6, 88]]), C.mint, s < 0 ? 1 : 2); f.line('body', m([[6.6, 84.4], [13, 84.4]]), C.mint, 3); f.line('body', m([[5, 102], [18, 102]]), C.mint, 4); }); },
  harbor(f) { top(f, C.navy, 98, LONG); glow(f); fold(f); neckband(f, C.navy); f.line('body', [[-2, 75], [-2, 104]], C.navy, 4);
    for (const y of [78, 83, 88, 93, 98]) { f.dot(0, y, C.gold, 0); f.dot(1, y, C.gold, 2); f.dot(0, y + 1, C.gold, 2); f.dot(1, y + 1, C.gold, 3); } f.art(6, 79, ANCHOR, gm, ['body']); },
  snowtee(f) { top(f, C.sky, 86, {}); crew(f); f.line('body', [[-6, 72.4], [0, 75], [5.5, 72.4]], C.sky, 4); glow(f); fold(f); f.on('body', [[-19, 84], [19, 84], [19, 88.4], [-19, 88.4]], { r: C.chalk }); hem(f, C.sky, 102); },
  cardigan(f) { top(f, C.beige, 98, LONG); openOver(f, C.beige, C.linen); glow(f); fold(f); each2((s, m) => { f.line('body', m([[9.6, 68], [6.6, 79], [6.6, 104]]), C.beige, 3); f.line('body', m([[8.6, 95], [14.6, 94]]), C.beige, 4); }); for (const y of [82, 88, 94, 100]) f.dot(5, y, C.cocoa, 3); hem(f, C.beige, 102); },
  baker(f) { top(f, C.sky, 86, {}); crew(f); each2((s, m) => { f.on('body', m([[8.4, 65], [11.6, 65], [11.6, 80], [8.4, 80]]), { r: C.chalk, t: s < 0 ? 0 : 1 }); f.line('body', m([[12, 68], [12, 79]]), C.sky, 4); f.line('body', m([[8, 68], [8, 78]]), C.sky, 4); });
    f.shape('collar', both([[0, 78], [12, 78], [13, 86], [17.6, 93], [19.4, 113], [0, 113]]), C.chalk, { lit: .22, sh: .86 }); const q = [[-7, 85], [7, 85], [6, 91], [3, 93.6], [-3, 93.6], [-6, 91]]; f.line('collar', [...q, q[0]], C.chalk, 3); f.on('collar', [[0, 113], [8, 103], [20, 98], [20, 113]], { d: 1 }); f.line('collar', [[-12, 79.4], [11, 79.4]], C.chalk, 3); },
  mail(f) { top(f, C.cream, 90, ROLL); glow(f); fold(f); neckband(f, C.cream); box(f, 'body', [[-11, 80], [1, 80], [1, 89.6], [-11, 89.6]], C.crimson, 2); f.line('body', [[-9, 82.4], [-4, 82.4], [-4, 84.4]], C.crimson, 4); f.line('body', [[-9, 87], [-5, 87]], C.crimson, 0); f.dot(-2, 83, C.crimson, 0); f.dot(-2, 86, C.crimson, 0);
    f.art(6, 81, STAR3, gm, ['body']); f.dot(7, 82, C.gold, 3); hem(f, C.cream, 101); },
  keeper(f) { top(f, C.marine, 98, LONG); glow(f); fold(f); neckband(f, C.marine); f.art(5, 80, ['...#...', '#######', '#-----#', '#######'], { '#': [C.gold, 1], '-': [C.gold, 4] }, ['body']); hem(f, C.marine, 102); },
  garden(f) { top(f, C.chalk, 90, ROLL); crew(f); each2((s, m) => { f.on('body', m([[8, 64], [12.4, 64], [12.4, 82], [8, 82]]), { r: C.crimson, t: s < 0 ? 1 : 2 }); f.line('body', m([[7.6, 68], [7.6, 80]]), C.crimson, 4); });
    f.on('body', both([[0, 81], [12.6, 81], [13.4, 88], [19, 94], [19, 106], [0, 106]]), { r: C.crimson }); f.line('body', [[-18, 93.6], [-13.4, 88], [-12.8, 80.6], [12.8, 80.6], [13.4, 88], [18, 93.6]], C.crimson, 4);
    box(f, 'body', [[-6, 85], [6, 85], [5.4, 91], [2.4, 93.6], [-2.4, 93.6], [-5.4, 91]], C.crimson, 1); f.on('body', [[-2, 106], [6, 98], [19, 93], [19, 106]], { d: 1 }); each2((s, m) => f.dot(s < 0 ? -11 : 10, 82, C.gold, 1)); },
  crewshirt(f) { top(f, C.chalk, 90, ROLL); for (let y = 69; y < 105; y += 8) f.on('body', [[-19, y], [19, y], [19, y + 4], [-19, y + 4]], { r: C.crimson }); each2((s, m) => { for (const y of [71, 79]) f.on(R('arm', s), m([[12, y + 1.6], [32, y - 2.6], [32, y + 1.4], [12, y + 5.4]]), { r: C.crimson }); }); crew(f); f.line('body', [[-6.4, 71.6], [0, 74.6], [6, 71.6]], C.crimson, 4); fold(f); },
  jungle(f) { top(f, C.linen, 91, ROLL); openOver(f, C.sand, C.linen); vneck(f, 77); collar(f, C.linen); glow(f); fold(f);
    each2((s, m) => { box(f, 'body', m([[6.4, 81], [13.8, 81], [13.8, 91], [6.4, 91]]), C.sand, s < 0 ? 1 : 2); f.line('body', m([[6.4, 84], [10, 85.4], [13.6, 84]]), C.sand, 4); f.dot(s < 0 ? -11 : 10, 86, C.sand, 4); }); f.line('body', [[0, 78], [0, 104]], C.linen, 3); },
  // Quilted polar parka with a fur collar, cuffs and hem.
  frost(f) { top(f, C.ice, 98, { pts: [[19.6, 90], [29, 87.4], [32, 97.4], [22, 100.6]], r: C.fur }); for (const y of [82, 89, 96]) { f.line('body', [[-17, y], [-8, y + 1.4], [8, y + 1.4], [17, y]], C.ice, 4); f.line('body', [[-16, y + 1], [-8, y + 2.4], [2, y + 2.4]], C.ice, 0); }
    each2((s, m) => { f.line(R('arm', s), m([[17, 79], [26, 77]]), C.ice, 4); f.line(R('arm', s), m([[19, 86], [28, 84]]), C.ice, 4); }); f.line('body', [[0, 74], [0, 104]], C.marine, 2);
    f.shape('collar', both([[0, 63], [8, 62], [13.6, 65.4], [14, 71], [8, 76], [0, 78]]), C.fur, { lit: .3, sh: .72 }); for (const [x, y] of [[-9, 69], [-4, 73], [3, 73], [8, 69], [-11, 66], [10, 66]]) f.dot(x, y, C.fur, 3); f.on('collar', both([[0, 60], [6, 62], [5, 67], [0, 69]]), { r: SKIN, t: 3 });
    f.art(6, 84, FLAKE, im, ['body']); f.on('body', [[-19, 101], [19, 101], [19, 105], [-19, 105]], { r: C.fur }); },
  cloak(f) { B.skinArms(f);
    // the hood stands up behind the head; the head layer is drawn over it
    f.shape('hood', both([[0, 7.4], [9, 8.6], [19, 13], [27, 22], [31, 34], [31.6, 48], [28, 60], [18, 72], [0, 78]]), C.cloak, { lit: .16, sh: .84 }); f.on('hood', both([[0, 14], [12, 15.6], [22, 24], [26.4, 38], [25, 54], [15, 68], [0, 72]]), { t: 4 });
    f.shape('capeW', both([[0, 68], [8, 66], [17, 68.6], [24, 74], [28, 85], [31.4, 96], [27, 98], [22.4, 96.4], [25, 108], [25.6, 117], [18, 119.4], [9, 118], [0, 120]]), C.cloak, { lit: .2, sh: .74 });
    for (const [x, y0, x1] of [[-13, 80, -16], [-5, 84, -6], [6, 82, 8], [14, 78, 18]]) { f.line('capeW', [[x, y0], [x1, 118]], C.cloak, 4); f.line('capeW', [[x - 1.2, y0 + 3], [x1 - 1.2, 117]], C.cloak, 1); }
    f.on('capeW', both([[0, 66], [10, 66], [7, 73], [0, 77]]), { d: 1 }); f.shape('clasp', both([[0, 73], [4, 72.4], [5, 75], [4, 77.6], [0, 77]]), C.cocoa, { lit: .4 }); f.dot(0, 75, C.gold, 1); f.dot(-1, 75, C.gold, 1); },
  brickcon(f) { tee(f); lanyard(f, C.marine, C.chalk); f.on('body', [[-2, 87], [3, 87], [3, 91], [-2, 91]], { r: C.crimson, t: 2 }); f.on('body', [[-2, 91], [3, 91], [3, 92.4], [-2, 92.4]], { r: C.amber, t: 1 }); },
  contee(f) { tee(f); lanyard(f, C.crimson, C.marine); badgeStar(f); logo(f, 77); },
  conteebrick(f) { tee(f); lanyard(f, C.crimson, C.marine); badgeStar(f); logo(f, 76, true); },
});

// ── Pants ────────────────────────────────────────────────────────────────
const LR = ['legL', 'legR'];
const fly = (f, c) => { f.line(LR, [[0, 104], [0, 112]], c, 4); each2((s, m) => f.line(R('leg', s), m([[10, 105], [12, 110], [18, 111]]), c, 4)); };
const cuffs = (f, c, y0, y1) => each2((s, m) => f.shape(R('cuff', s), m([[2.2, y0], [18.8, y0], [19.6, (y0 + y1) / 2], [18.8, y1], [2.6, y1]]), c, { lit: .3, sh: .74 }));
const trousers = (f, c, end, o) => { B.legsBase(f); B.pants(f, c, end, o); fly(f, c); f.on('legL', [[-17, 107], [-10, 108], [-9, 121], [-15, 123]], { d: -1 }); };
Object.assign(L, {
  harbor(f) { trousers(f, C.navy, 130, { fade: true }); f.art(-14, 111, ANCHOR, gm, ['legL']); B.shoes(f, 'boot', C.onyx); },
  jungle(f) { trousers(f, C.bark, 130); f.on(LR, [[-19, 103], [19, 108], [19, 111], [-19, 106]], { r: C.hide, t: 2 }); f.line(LR, [[-18, 106.4], [18, 111.4]], C.bark, 4); B.shoes(f, 'boot', C.cocoa); f.shape('pouch', [[11, 105], [20, 106], [20.6, 115], [18.6, 117], [11.4, 116]], C.hide, { lit: .3, sh: .74 }); f.line('pouch', [[11, 109.4], [15.6, 111.4], [20, 110]], C.hide, 4); },
  sandstone(f) { trousers(f, C.sand, 133, { fade: true }); B.shoes(f, 'sandal', C.hide); each2((s, m) => { f.shape(R('cuff', s), m([[2, 130], [18.6, 130], [19, 134.6], [2.4, 134.6]]), C.rope, { lit: .5, sh: .9 }); for (let x = 4; x < 18; x += 3.2) f.line(R('cuff', s), m([[x, 130.4], [x + 1.4, 134]]), C.rope, 4); f.shape(R('cuff', s), m([[17.6, 128], [21.6, 127], [22, 131], [21, 136], [18, 134]]), C.rope, { lit: .6 }); }); },
  tidepool(f) { trousers(f, C.mint, 132); cuffs(f, C.mint, 128.6, 135.6); B.shoes(f, 'sandal', C.cocoa); },
  snow(f) { B.legsBase(f); B.pants(f, C.sky, 124); each2((s, m) => f.shape(R('cuff', s), m([[2.4, 112], [18, 110], [19.6, 122.6], [2.6, 124]]), C.sky, { lit: .26, sh: .7 })); f.line(LR, [[-17, 106], [17, 106]], C.sky, 4); B.shoes(f, 'sneaker', C.white); },
  slacks(f) { trousers(f, C.beige, 142, { fade: true }); each2((s, m) => f.line(R('leg', s), m([[10, 113], [10.4, 141]]), C.beige, s < 0 ? 0 : 3)); B.shoes(f, 'plain', C.cocoa); each2((s, m) => f.line(R('shoe', s), m([[8, 144], [15, 143.4]]), C.cocoa, 4)); },
  baker(f) { trousers(f, C.white, 142); f.on('legR', [[12, 108], [19, 106], [19, 143], [13, 143]], { d: 1 }); B.shoes(f, 'plain', C.white); },
  mail(f) { trousers(f, C.navy, 130); each2((s, m) => { f.shape(R('cuff', s), m([[2, 123], [18.6, 123], [19, 128.6], [2.4, 128.6]]), C.navy, { lit: .4, sh: .8 }); f.on(R('cuff', s), m([[15, 124], [17.4, 124], [17.4, 127.6], [15, 127.6]]), { r: C.amber, t: 1 }); }); B.shoes(f, 'boot', C.onyx); },
  space(f) { trousers(f, C.cream, 130, { fade: true }); each2((s, m) => f.on(R('leg', s), m([[15, 100], [20, 100], [20, 131], [14.4, 131]]), { r: C.crimson, t: s < 0 ? 1 : 2 })); B.shoes(f, 'boot', C.cream); cuffs(f, C.cream, 125.6, 130.4); },
  ember(f) { trousers(f, C.ember, 130, { fade: true }); B.shoes(f, 'boot', C.onyx); const o = [...Array(14)].map((_, i) => [-18 + Math.cos(i * Math.PI / 7) * 4.6, 110 + Math.sin(i * Math.PI / 7) * 4.6]); f.shape('ring', o, C.steel, { lit: .4, sh: .7 }); f.on('ring', o.map(([x, y]) => [-18 + (x + 18) * .5, 110 + (y - 110) * .5]), { t: 4 }); },
  scout(f) { trousers(f, C.khaki, 130, { fade: true }); each2((s, m) => { f.shape('pouch', m([[12, 114], [20, 113.4], [20.6, 121.6], [12.4, 122]]), C.khaki, { lit: s < 0 ? .5 : .2, sh: .8 }); f.line('pouch', m([[12, 116.4], [20, 116]]), C.khaki, 4); }); B.shoes(f, 'boot', C.cocoa); },
  frost(f) { trousers(f, C.ice, 130); each2((s, m) => { for (const y of [112, 125]) f.line(R('leg', s), m([[3, y + 1], [18, y]]), C.ice, 4); f.shape('pouch', m([[4.6, 114.6], [15.6, 114], [16.4, 119], [14.6, 123.4], [6, 123.8], [4, 119.4]]), C.marine, { lit: .34, sh: .74 }); f.art(s < 0 ? -12 : 9, 117, STAR3, wm, ['pouch']); }); B.shoes(f, 'boot', C.marine); cuffs(f, C.fur, 125.6, 131); },
});

// ── Hats ─────────────────────────────────────────────────────────────────
const ell = (cx, cy, rx, ry, n = 28) => [...Array(n)].map((_, i) => [cx + Math.cos(i * 2 * Math.PI / n) * rx, cy + Math.sin(i * 2 * Math.PI / n) * ry]);
const dome = (w, y = 31) => both([[0, 7], [w * .4, 8], [w * .74, 12.4], [w * .93, 20], [w, y - 1], [0, y]]);
const sym = (f, p, pts, r, t) => each2((s, m) => f.line(p, m(pts), r, t));
Object.assign(HT, {
  goggle(f) { f.shape('hat', both([[0, 6], [12, 7], [23, 12], [30, 20], [30, 28], [25, 31], [0, 31]]), C.bark, { lit: .24, sh: .72 }); f.on('hat', [[-21, 14], [-10, 9.6], [-6, 13], [-16, 21]], { d: -1 }); f.shape('brim', both([[0, 27], [20, 27], [25.4, 30], [26, 35.4], [15, 34], [0, 33.4]]), C.bark, { lit: .34, sh: .7 }); sym(f, 'hat', [[17, 23], [30, 23]], C.hide, 2);
    each2((s, m) => { f.shape('lens', m(ell(9.4, 23.6, 7.4, 7)), C.brass, { lit: .4, sh: .7 }); f.on('lens', m(ell(9.4, 23.6, 5.2, 4.9)), { r: C.amberglass, t: 2 }); f.on('lens', s < 0 ? [[-13, 20], [-9, 19], [-12, 25], [-14, 24]] : [[6, 20], [10, 19], [7, 25], [5, 24]], { t: 0 }); }); },
  sunhat(f) { f.shape('hat', dome(19, 30), C.amber, { lit: .3, sh: .72 }); f.on('hat', [[-13, 14], [-6, 10], [-3, 13], [-10, 20]], { t: 0 }); f.on('hat', both([[0, 23.6], [20, 22.6], [20, 29], [0, 29.6]]), { r: C.bark, t: 2 }); f.shape('brim', both([[0, 27], [18, 27], [33, 28.6], [41, 32], [33, 35.6], [16, 37.2], [0, 37.4]]), C.amber, { lit: .34, sh: .7 }); sym(f, 'brim', [[0, 35.4], [17, 35], [32, 33.6]], C.amber, 3); f.shape('lens', [[18, 24], [25, 18.6], [27, 22], [23, 25], [27, 29], [23, 30.4], [18, 27]], C.bark, { lit: .4 }); },
  wrap(f) { f.shape('bow', [[21, 27], [30, 23], [34, 27], [30, 30], [34, 37], [28, 39], [22, 32]], C.sand, { lit: .3, sh: .6 }); f.shape('hat', both([[0, 6], [11, 7], [20, 12], [25.6, 21], [26.4, 33], [25.4, 42], [21.6, 41], [20, 35.4], [10, 32.4], [0, 31.8]]), C.sand, { lit: .24, sh: .76 });
    for (const q of [[[-25, 25], [-12, 16], [6, 12], [20, 13]], [[-26, 32], [-10, 23], [10, 19], [25, 21]], [[-14, 33], [2, 27], [16, 26], [26, 29]]]) { f.line('hat', q, C.sand, 4); f.line('hat', q.map(([x, y]) => [x, y + 1.2]), C.sand, 0); } },
  diver(f) { f.shape('brim', both([[0, 60], [18, 59], [30, 63], [33, 68.4], [24, 74], [0, 77]]), C.brass, { lit: .26, sh: .74 }); for (const x of [-22, -9, 8, 21]) f.dot(x, 70, C.brass, 4, ['brim']); sym(f, 'brim', [[0, 66], [18, 65], [30, 64]], C.brass, 4);
    each2((s, m) => f.shape('brim', m([[28, 36], [34.6, 37], [35.4, 46], [34, 54], [28, 55]]), C.brass, { lit: s < 0 ? .5 : .1, sh: .7 }));
    f.shape('helm', both([[0, 6], [13, 8], [24, 15], [30.6, 26], [32, 42], [29.6, 55], [22, 63], [0, 64]]), C.brass, { lit: .2, sh: .78 }); f.on('helm', [[-22, 17], [-12, 11.6], [-7, 15], [-19, 27]], { t: 0 });
    f.on('helm', ell(0, 43, 22, 18.6), { t: 4 }); f.on('helm', ell(0, 43, 20.8, 17.4), { t: 1 }); f.cut('helm', ell(0, 43, 17, 14)); for (const [x, y] of [[0, 27], [-20, 43], [19, 43], [0, 59], [-13, 31], [12, 31], [-13, 55], [12, 55]]) f.dot(x, y, C.brass, 4, ['helm']); },
  hood(f) { f.shape('helm', both([[0, 5], [12, 7], [23, 14], [30, 26], [32, 42], [31, 54], [25, 63], [12, 70], [0, 72]]), C.mint, { lit: .2, sh: .8 }); f.on('helm', [[-21, 17], [-11, 10.6], [-6, 14], [-18, 27]], { t: 0 }); const e = ell(0, 42, 23.4, 21.4); f.line('helm', [...e, e[0]], C.mint, 3); f.cut('helm', both([[0, 24], [12, 26], [19, 34], [20.6, 45], [16, 56], [8, 61.6], [0, 62.4]]));
    f.shape('lens', both([[0, 65], [3, 64], [8, 62.6], [8.6, 67], [3, 67.6], [0, 68]]), C.mint, { lit: .5 }); each2((s, m) => f.shape('lens', m([[1.4, 66], [3.6, 66], [5.4, 75], [2.6, 76]]), C.mint, { lit: .5 })); },
  chef(f) { f.shape('hat', ell(0, 6.4, 15, 11.4), C.linen, { lit: .3, sh: .8 }); f.shape('hat', ell(-17.4, 12, 12.4, 9.6), C.linen, { lit: .4, sh: .9 }); f.shape('hat', ell(17.4, 12, 12.4, 9.6), C.linen, { lit: .04, sh: .6 }); f.on('hat', ell(0, 8, 12.4, 10.6), { t: 1 }); sym(f, 'hat', [[11.6, 5], [12.6, 12], [10, 20]], C.linen, 4); f.line('hat', [[-3, 14], [-3, 21]], C.linen, 3); f.line('hat', [[4, 13], [4, 21]], C.linen, 3); f.on('hat', [[-8, 1], [-1, -2], [0, 2], [-7, 7]], { t: 0 });
    f.shape('brim', both([[0, 19], [22.6, 18.6], [24, 33], [12, 32.6], [0, 32.6]]), C.linen, { lit: .3, sh: .76 }); },
  pith(f) { f.shape('hat', dome(20.4, 30), C.sand, { lit: .3, sh: .72 }); f.shape('hat', both([[0, 4], [3.4, 4.4], [3.6, 7.6], [0, 8]]), C.sand, { lit: .4 }); sym(f, 'hat', [[1, 8], [8, 13], [11.4, 29]], C.sand, 3); f.on('hat', [[-14, 14], [-8, 10.6], [-6, 15], [-13, 22]], { t: 0 }); f.on('hat', both([[0, 24], [21, 23.4], [21, 30], [0, 30]]), { r: C.cocoa, t: 2 });
    f.shape('brim', both([[0, 27], [19, 27], [31, 31], [36, 36], [28, 37.4], [14, 35.6], [0, 35.2]]), C.sand, { lit: .32, sh: .68 }); sym(f, 'brim', [[0, 33.6], [14, 34], [28, 36]], C.sand, 4); },
  captain(f) { f.shape('hat', both([[0, 4], [14, 5], [25, 9.6], [31, 17], [29, 23], [22, 27], [0, 28]]), C.marine, { lit: .22, sh: .76 }); f.on('hat', [[-24, 13], [-12, 7.6], [-6, 10], [-18, 18]], { d: -1 }); f.shape('brim', both([[0, 23], [21, 22], [24, 26], [24.4, 32], [0, 32]]), C.marine, { lit: .3, sh: .7 }); f.line('brim', [[-22, 24.6], [22, 24.6]], C.gold, 2); f.shape('visor', both([[0, 29.6], [22, 29.4], [24, 33], [16, 37.4], [0, 38.6]]), C.onyx, { lit: .26, sh: .7 }); f.on('visor', [[-15, 31], [-6, 31], [-8, 34], [-14, 34]], { t: 0 });
    f.shape('lens', both([[0, 11], [3, 13], [7, 15], [7, 21.4], [0, 22]]), C.gold, { lit: .4, sh: .8 }); f.line('lens', [[-4, 18.4], [3.6, 18.4]], C.gold, 4); },
  bandana(f) { f.shape('bow', [[22, 31], [30, 25], [34, 29], [29, 33], [35, 40], [32, 46], [26, 40], [22, 35]], C.crimson, { lit: .3, sh: .7 }); f.shape('hat', both([[0, 7], [11, 8], [20, 13], [25, 21], [26.4, 34], [25, 37], [14, 32.6], [0, 31.6]]), C.crimson, { lit: .22, sh: .76 }); f.on('hat', [[-18, 16], [-9, 10.6], [-6, 14], [-16, 24]], { d: -1 }); sym(f, 'hat', [[0, 28.4], [14, 29.4], [25.6, 33]], C.crimson, 4);
    for (const [x, y] of [[-6, 11], [4, 11], [-13, 16], [-2, 17], [9, 16], [-19, 22], [-8, 23], [4, 23], [15, 22], [21, 27], [-14, 27]]) f.dot(x, y, C.white, 0, ['hat']); f.dot(29, 29, C.white, 0, ['bow']); f.dot(30, 40, C.white, 0, ['bow']); },
  // Polar hood: quilted shell, fur ruff around the face, goggles pushed up.
  frost(f) { f.shape('helm', both([[0, 4], [12, 5.6], [23, 12], [30, 23], [32, 40], [31, 54], [25, 64], [12, 70], [0, 71.4]]), C.ice, { lit: .2, sh: .78 }); sym(f, 'helm', [[12, 6], [17, 16], [20, 26]], C.ice, 4); f.on('helm', [[-19, 14], [-12, 9], [-13, 16], [-21, 24]], { t: 0 }); sym(f, 'helm', [[20, 20], [31, 22]], C.marine, 3);
    f.shape('furr', both([[0, 24], [14, 25], [23, 32], [26.6, 44], [23, 57], [13, 66], [0, 68.4]]), C.fur, { lit: .24, sh: .74 }); for (let i = 0; i < 22; i++) { const a = i * Math.PI / 11; f.dot(Math.cos(a) * 22.6, 46 + Math.sin(a) * 19.4, C.fur, i % 2 ? 3 : 0, ['furr']); } f.cut('furr', both([[0, 31], [12, 32], [18.6, 38], [20, 46], [16, 56], [8, 61], [0, 62]])); f.cut('helm', both([[0, 31], [12, 32], [18.6, 38], [20, 46], [16, 56], [8, 61], [0, 62]]));
    f.shape('lens', both([[0, 14], [10, 13], [18, 15], [20, 20], [18, 26], [9, 27.6], [3, 25.6], [0, 25]]), C.marine, { lit: .3, sh: .8 }); f.on('lens', both([[0, 16.4], [10, 15.6], [16, 17], [17.4, 20], [15.6, 24], [9, 25], [3, 23], [0, 22.6]]), { r: C.amberglass, t: 2 }); f.on('lens', [[-14, 17], [-7, 16], [-11, 23], [-15, 22]], { t: 0 }); },
  space(f) { f.shape('bow', both([[0, -3], [3, -2], [3.6, 1], [2, 3.4], [2, 5], [5.4, 6], [5.4, 9.4], [0, 9.6]]), C.crimson, { lit: .34, sh: .7 }); f.shape('brim', both([[0, 60], [20, 59], [25, 64], [24, 71], [0, 73]]), C.cream, { lit: .3, sh: .7 }); f.line('brim', [[-24, 67], [24, 67]], C.cream, 4);
    f.shape('helm', both([[0, 7], [14, 9], [25, 16], [31.6, 28], [33, 42], [30, 54], [22, 62.4], [0, 64.4]]), C.cream, { lit: .2, sh: .78 }); f.on('helm', [[-24, 19], [-13, 12], [-8, 15.6], [-21, 29]], { t: 0 }); const v = both([[0, 25], [13, 26], [21, 32], [23, 43], [20, 53], [12, 59], [0, 60]]); f.on('helm', v.map(([x, y]) => [x * 1.08, 42.6 + (y - 42.6) * 1.1]), { r: C.steel, t: 3 }); f.cut('helm', v); f.shape('lens', [[25, 56], [29, 55], [34, 63], [31, 66]], C.slate, { lit: .4 }); },
});
// 0 = the head stays whole: the helmet covers it and the face shows through the opening.
Object.assign(CAP, { goggle: 28, sunhat: 28, wrap: 28, chef: 28, pith: 28, captain: 27, bandana: 28, diver: 0, hood: 0, frost: 0, space: 0 });
module.exports = [['harbor', 'harbor', 'diver'], ['tunic', 'sandstone', 'wrap'], ['tidevest', 'tidepool', 'hood'], ['baker', 'baker', 'chef'], ['keeper', 'mail', 'captain'], ['garden', 'ember', 'sunhat'], ['crewshirt', 'jungle', 'bandana'], ['jungle', 'scout', 'pith'],
  ['frost', 'frost', 'frost'], ['mail', 'space', 'space'], ['snowtee', 'snow', 'goggle'], ['cardigan', 'slacks', null], ['cloak', 'jeans', null], ['brickcon', 'snow', null], ['contee', 'denim', null], ['conteebrick', 'jeans', null, 2]];
