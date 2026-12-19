// Writes one full-canvas PNG per item to assets/avatar_base/, all the same
// size and already in position, so the app just stacks them.
//   node tools/avatar_base/export_layers.js
const fs = require('fs'), path = require('path'); const B = require('./base2.js'), { png } = require('./avatar_base.js'), { T, L, HT, CAP } = require('./outfits2.js');
const ROWS = 182, out = path.join(__dirname, '../../assets/avatar_base'); fs.mkdirSync(out, { recursive: true });
const save = (n, draw) => { const f = new B.Fig(); draw(f); fs.writeFileSync(path.join(out, n + '.png'), png(B.W, ROWS, f.rgba().subarray(0, B.W * ROWS * 4))); };
for (const k in L) save('legs_' + k, f => L[k](f));
for (const k in T) save('torso_' + k, f => { B.neck(f); T[k](f); });
for (const k in HT) save('hat_' + k, f => HT[k](f));
save('head_01', f => B.head(f));
for (const k in CAP) console.log('hat', k, 'hides head above row', B.capRow(CAP[k]));
