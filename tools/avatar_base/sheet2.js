//   node sheet2.js <batch.js> <out.png> [scale]
const B = require('./base2.js'), { png } = require('./avatar_base.js'), { T, L, HT, CAP } = require('./outfits2.js'); const fits = require(process.argv[2]);
const k = +process.argv[4] || 6, n = 3, top = 2, rows = 182 - top, w = n * B.W * k, R2 = Math.ceil(fits.length / n), h = R2 * rows * k, o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) { o[i * 4] = 217; o[i * 4 + 1] = 201; o[i * 4 + 2] = 176; o[i * 4 + 3] = 255; }
fits.forEach(([t, l, ht], j) => { const f = new B.Fig(); B.neck(f); L[l](f); T[t](f); B.head(f); if (ht) { B.capHair(f, CAP[ht]); HT[ht](f); } const m = f.rgba(); for (let y = 0; y < rows * k; y++) for (let x = 0; x < B.W * k; x++) { const s = (((y / k | 0) + top) * B.W + (x / k | 0)) * 4; if (m[s + 3]) m.copy(o, (((j / n | 0) * rows * k + y) * w + j % n * B.W * k + x) * 4, s, s + 4); } });
require('fs').writeFileSync(process.argv[3], png(w, h, o));
