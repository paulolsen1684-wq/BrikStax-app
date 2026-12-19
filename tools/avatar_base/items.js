// New items, drawn on the bases in avatar_base.js. Nothing here has an outline
// or a size of its own.
const { ramp, CX, sides } = require('./avatar_base.js');
const stripe = (c, every, n) => (f, x, y, i, _c, s, t, part) => { if (i % every < n) f.set(x, y, part, ramp(c), t); };
const plaid = (dark) => (f, x, y, i, c, s, t, part) => { const a = ((x + 1) % 6) < 2, b = (i % 6) < 2; if (a && b) f.set(x, y, part, ramp(dark), 'xd'); else if (a || b) f.set(x, y, part, ramp(dark), t); };
const buttons = (p, color, ys) => ys.forEach(y => p(CX, y, color, 'lt'));
const placket = (p, color) => { for (let y = 38; y <= 51; y++) p(CX - 1, y, color, 'xd'); };

const torso = {
  tee:     { color: '#E9ECEF', sleeve: 6, neck: 'crew', trim: '#C9CED6' },
  sweater: { color: '#7F8794', neck: 'crew', cuff: '#666E7B', trim: '#666E7B', paint: (f, x, y, i, c, s, t, p) => { if (i >= 16) f.set(x, y, p, ramp('#666E7B'), x % 2 ? 'md' : 'dk'); } },
  plaid:   { color: '#D23B36', neck: 'v', under: '#F2EDE2', collar: '#D23B36', paint: plaid('#7C1F2C'), paintSleeve: plaid('#7C1F2C'), cuff: '#A82B30', detail: (f, p) => { placket(p, '#A82B30'); buttons(p, '#F2EDE2', [41, 45, 49]); } },
  hivis:   { color: '#FF8A2B', sleeveColor: '#5B6675', neck: 'v', under: '#5B6675', detail: (f, p) => { for (let y = 36; y <= 51; y++) for (const c of [5, 6]) sides((s, X) => p(X(c), y, '#DDE6EA', s < 0 ? 'hi' : 'md')); for (const y of [45, 46]) for (let c = 0; c < 8; c++) sides((s, X) => p(X(c), y, '#DDE6EA', s < 0 ? 'lt' : 'md')); for (let y = 39; y <= 51; y++) p(CX - 1, y, '#B4541A', 'xd'); } },
  knight:  { color: '#AEB9C6', neck: 'none', glove: '#8A95A3', hood: '#C4CDD8', detail: (f, p) => {
      for (let c = 0; c < 8; c++) sides((s, X) => { p(X(c), 47, '#6D7786', 'dk'); p(X(c), 50, '#6D7786', 'md'); });
      const L = ['..#..', '.##.#', '###.#', '.####', '.###.', '.#.#.', '#..#.']; L.forEach((r, j) => [...r].forEach((ch, i) => { if (ch === '#') p(CX - 3 + i, 38 + j, '#C8342F', j < 3 ? 'lt' : 'md'); }));
      sides((s, X) => { const a = s < 0 ? 'armL' : 'armR'; for (let c = 8; c <= 12; c++) { p(X(c), 39, '#6D7786', 'dk', a); } for (let c = 9; c <= 13; c++) p(X(c), 42, '#6D7786', 'dk', a); for (let c = 10; c <= 14; c++) p(X(c), 46, '#6D7786', 'dk', a); }); } },
  wizard:  { color: '#3B4FA8', neck: 'v', under: '#2A2F63', hood: '#2F3F8C', cuff: '#E8B83A', detail: (f, p) => { [[CX - 5, 41], [CX + 4, 39], [CX + 3, 46], [CX - 4, 48]].forEach(([x, y]) => p(x, y, '#FFE08A', 'hi')); [[0, 41], [1, 42], [1, 43], [0, 44], [-1, 45], [-1, 41], [-2, 45]].forEach(([a, y]) => p(CX + a, y, '#FFE08A', 'lt')); for (let c = 0; c < 8; c++) sides((s, X) => p(X(c), 51, '#E8B83A', s < 0 ? 'lt' : 'dk')); } },
  pirate:  { color: '#2E3A56', neck: 'v', under: '#E9E2D0', collar: '#3C4B6E', cuff: '#E8B83A', detail: (f, p) => { for (let y = 38; y <= 51; y++) for (let c = 0; c < (y > 44 ? 3 : 2); c++) sides((s, X) => p(X(c), y, '#E9E2D0', s < 0 ? 'lt' : 'md')); for (const y of [40, 43, 46, 49]) sides((s, X) => p(X(4), y, '#F2C23E', 'hi')); } },
  overalls:{ color: '#F1F3F5', sleeve: 6, neck: 'crew', detail: (f, p) => { for (let y = 35; y <= 42; y++) sides((s, X) => { p(X(5), y, '#3E8E50', s < 0 ? 'lt' : 'md'); p(X(6), y, '#3E8E50', 'md'); }); for (let y = 42; y <= 51; y++) for (let c = 0; c < 8; c++) sides((s, X) => p(X(c), y, '#3E8E50', c > 5 ? (s < 0 ? 'lt' : 'dk') : 'md')); sides((s, X) => p(X(5), 42, '#F2C23E', 'hi')); for (let c = 0; c < 3; c++) sides((s, X) => { p(X(c), 45, '#3E8E50', 'xd'); p(X(c), 48, '#3E8E50', 'dk'); }); } },
  stripes: { color: '#F3EEE4', neck: 'scoop', paint: stripe('#CF3A3C', 4, 2), paintSleeve: stripe('#CF3A3C', 4, 2) },
  space:   { color: '#EDF1F6', neck: 'none', hood: '#C7D0DC', glove: '#4C8FD6', cuff: '#4C8FD6', detail: (f, p) => { for (let y = 40; y <= 45; y++) for (let x = CX - 5; x <= CX + 4; x++) p(x, y, '#59657A', y === 40 ? 'lt' : 'md'); [['#E5484D', -4], ['#F2C23E', -2], ['#3FB56B', 0]].forEach(([c, a]) => { p(CX + a, 42, c, 'lt'); p(CX + a, 43, c); }); for (const y of [42, 43]) for (let x = CX + 2; x <= CX + 3; x++) p(x, y, '#8FD3F4', 'lt'); for (let c = 0; c < 8; c++) sides((s, X) => p(X(c), 49, '#4C8FD6', s < 0 ? 'lt' : 'dk')); } },
  apron:   { color: '#6FB1E4', sleeve: 6, neck: 'crew', detail: (f, p) => { for (let y = 39; y <= 51; y++) for (let c = 0; c < (y < 41 ? 5 : 7); c++) sides((s, X) => p(X(c), y, '#FBFAF6', s > 0 && c > 4 ? 'dk' : s > 0 && c > 3 ? 'md' : 'lt')); for (let y = 35; y < 39; y++) sides((s, X) => p(X(4), y, '#FBFAF6', 'md')); for (let c = 0; c < 4; c++) sides((s, X) => p(X(c), 45, '#C9C4B8', 'md')); } },
  hoodie:  { color: '#8A56C2', neck: 'none', hood: '#7445A8', cuff: '#7445A8', detail: (f, p) => { sides((s, X) => { for (let y = 36; y < 40; y++) p(X(2), y, '#F3EEE4', 'md'); }); for (let y = 45; y <= 49; y++) for (let c = 0; c < 6 - (y < 47 ? 47 - y : 0); c++) sides((s, X) => p(X(c), y, '#7445A8', y === 45 ? 'lt' : 'md')); } },
};
const legs = {
  jeans:   { color: '#4E78B5', shoe: '#EDEFF2', sole: '#C3C8D0', laces: true },
  red:     { color: '#B93440', shoe: '#3A3F4B', sole: '#F1F3F5' },
  khaki:   { color: '#C9A66B', shoe: '#6B4A33', boot: 5, belt: '#5B3B2E' },
  steel:   { color: '#AEB9C6', shoe: '#8A95A3', boot: 6, paint: (f, x, y, i, c, s, t, p) => { if (i === 8 || i === 11) f.set(x, y, p, ramp('#6D7786'), 'dk'); if (i > 8 && i < 11) f.set(x, y, p, ramp('#C4CDD8'), t === 'dk' ? 'md' : t); } },
  navy:    { color: '#2F3F8C', shoe: '#2B2A3A', boot: 3 },
  striped: { color: '#F3EEE4', length: 14, shoe: '#5B3B2E', paint: (f, x, y, i, c, s, t, p) => { if (i < 14 && i % 4 < 2) f.set(x, y, p, ramp('#CF3A3C'), t); } },
  shorts:  { color: '#3E8E50', length: 8, shoe: '#8A5A36', sandal: true },
  space:   { color: '#EDF1F6', shoe: '#4C8FD6', boot: 4, sole: '#59657A' },
  black:   { color: '#3A3F4B', shoe: '#EDEFF2', sole: '#E5484D', laces: true },
};
const hats = {
  beanie:  { color: '#D6544F', band: '#F3EEE4', bandRows: 3, detail: (f, p) => { for (let x = CX - 2; x < CX + 2; x++) for (let y = 3; y < 6; y++) if (!(y === 3 && (x === CX - 2 || x === CX + 1))) p(x, y, '#F3EEE4', x < CX ? 'lt' : 'dk'); } },
  hardhat: { color: '#F6C02E', brim: [[15, 15], [14, 14]], detail: (f, p) => { for (let y = 5; y < 13; y++) for (const x of [CX - 1, CX]) p(x, y, '#F6C02E', x < CX ? 'hi' : 'dk'); } },
  cap:     { color: '#2F6FC1', brim: [[13, 18], [0, 18]], brimColor: '#24569A', detail: (f, p) => { for (let y = 10; y < 14; y++) for (let x = CX - 3; x < CX + 3; x++) p(x, y, '#F3EEE4', 'md'); } },
  wizard:  { color: '#3B4FA8', rows: [0, [1, 2, 2, 3, 4, 5, 5, 6, 7, 8, 9, 10, 11, 12, 12]], band: '#E8B83A', brim: [[18, 18], [16, 16]], detail: (f, p) => { p(CX - 4, 8, '#FFE08A', 'hi'); p(CX + 3, 10, '#FFE08A', 'hi'); p(CX, 5, '#FFE08A', 'hi'); } },
  tricorn: { color: '#2B2A3A', rows: [6, [8, 10, 11, 12, 12]], brim: [[19, 19], [18, 18], [15, 15]], detail: (f, p) => { for (let x = CX - 18; x < CX + 18; x++) if (f.get(x, 11)) f.set(x, 11, 'brim', ramp('#E8B83A'), x < CX ? 'lt' : 'md'); sides((s, X) => { for (let c = 14; c < 19; c++) { f.set(X(c), 10, 'brim', ramp('#2B2A3A'), 'lt'); } for (let c = 16; c < 19; c++) f.set(X(c), 9, 'brim', ramp('#2B2A3A'), 'lt'); }); } },
  straw:   { color: '#E6C46E', band: '#3E8E50', rows: [5, [6, 9, 10, 11, 12, 12, 12, 12, 12]], brim: [[19, 19], [20, 20], [17, 17]] },
};
const held = {
  sword:  (f, p) => { for (let y = 28; y < 47; y++) { p(36, y, '#D5DEE8', 'hi'); p(37, y, '#AEB9C6', 'md'); } for (let x = 33; x < 41; x++) p(x, 47, '#E8B83A', x < 37 ? 'lt' : 'md'); for (let y = 48; y < 52; y++) { p(36, y, '#6B4A33'); p(37, y, '#6B4A33', 'dk'); } },
  staff:  (f, p) => { for (let y = 22; y < 73; y++) { p(37, y, '#8A5A36', 'lt'); p(38, y, '#8A5A36', 'dk'); } for (let y = 17; y < 23; y++) for (let x = 35; x < 41; x++) if (!((x === 35 || x === 40) && (y === 17 || y === 22))) p(x, y, '#63D2E8', x + y < 55 ? 'hi' : 'md'); },
  brick:  (f, p) => { for (let y = 46; y < 53; y++) for (let x = 33; x < 45; x++) p(x, y, '#D23B36', y === 46 ? 'hi' : x > 42 ? 'dk' : 'md'); for (const a of [34, 38, 42]) for (let x = a; x < a + 2; x++) p(x, 45, '#D23B36', 'lt'); },
};
const O = (t, l, h, head, hold) => ({ torso: torso[t], legs: legs[l], hat: h && hats[h], head, held: hold && held[hold] });
module.exports = { torso, legs, hats, held, outfits: [
  O('tee', 'jeans'), O('plaid', 'khaki', 'beanie'), O('knight', 'steel', null, { hair: '#D9A441' }, 'sword'), O('wizard', 'navy', 'wizard', { hair: '#9AA3B2' }, 'staff'), O('pirate', 'striped', 'tricorn'), O('hivis', 'khaki', 'hardhat', {}, 'brick'),
  O('overalls', 'shorts', 'straw'), O('sweater', 'black'), O('stripes', 'red', 'cap'), O('space', 'space', null, { hair: '#2B2A3A' }), O('apron', 'jeans', null, { hair: '#B5532E' }), O('hoodie', 'black', null, { hair: '#2B2A3A' }),
] };
