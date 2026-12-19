// Like sheet2, but stacks separate layers exactly as the app does.
//   node sheet3.js <batch.js> <out.png> [scale] [columns]
const B = require('./base2.js'), { png } = require('./avatar_base.js'), { T, L, HT, CAP } = require('./outfits2.js');
const fits = require(process.argv[2]), k = +process.argv[4] || 4, n = +process.argv[5] || 4, rows = 182;
const w = n * B.W * k, h = Math.ceil(fits.length / n) * rows * k, o = Buffer.alloc(w * h * 4);
for (let i = 0; i < w * h; i++) o.set([217, 201, 176, 255], i * 4);
fits.forEach(([t, l, ht, hd], j) => {
  const put = (draw, from = 0) => { const f = new B.Fig(); draw(f); const m = f.rgba();
    for (let y = from * k; y < rows * k; y++) for (let x = 0; x < B.W * k; x++) { const s = ((y / k | 0) * B.W + (x / k | 0)) * 4; if (m[s + 3]) m.copy(o, (((j / n | 0) * rows * k + y) * w + j % n * B.W * k + x) * 4, s, s + 4); } };
  put(L[l]); put(f => { B.neck(f); T[t](f); }); put(f => B.head(f, hd ? B.HEAD2 : {}), ht && CAP[ht] ? B.capRow(CAP[ht]) : 0); if (ht) put(HT[ht]); });
require('fs').writeFileSync(process.argv[3], png(w, h, o));
