//   node compare_bodies.js <out.png>  — same outfits on each body, at three sizes
const B = require('./base2.js'), { png } = require('./avatar_base.js'), { outfits } = require('./outfits2.js');
const w = 1800, h = 1010, o = Buffer.alloc(w * h * 4); for (let i = 0; i < w * h; i++) { o[i * 4] = 217; o[i * 4 + 1] = 201; o[i * 4 + 2] = 176; o[i * 4 + 3] = 255; }
const crop = m => { let a = B.W, b = 0, c = B.H, d = 0; for (let y = 0; y < B.H; y++) for (let x = 0; x < B.W; x++) if (m[(y * B.W + x) * 4 + 3]) { a = Math.min(a, x); b = Math.max(b, x); c = Math.min(c, y); d = Math.max(d, y); } return [a, c, b + 1, d + 1]; };
// area-averaged scale, feet at (cx, by)
const put = (m, box, k, cx, by) => { const [a, c, b, d] = box, W2 = Math.round((b - a) * k), H2 = Math.round((d - c) * k), N = 4; for (let y = 0; y < H2; y++) for (let x = 0; x < W2; x++) { let r = [0, 0, 0], n = 0; for (let v = 0; v < N; v++) for (let u = 0; u < N; u++) { const s = ((c + ((y + (v + .5) / N) / k | 0)) * B.W + a + ((x + (u + .5) / N) / k | 0)) * 4; if (m[s + 3]) { r = r.map((q, i) => q + m[s + i]); n++; } }
  const X = Math.round(cx - W2 / 2) + x, Y = by - H2 + y, i = (Y * w + X) * 4; if (n && X >= 0 && X < w && Y >= 0 && Y < h) for (let j = 0; j < 3; j++) o[i + j] = Math.round((r[j] + o[i + j] * (N * N - n)) / (N * N)); } };
['big', 'mid', 'tall'].forEach((n, j) => { B.setBody(n); const bare = outfits[0](), fb = crop(bare), fh = fb[3] - fb[1];
  [0, 2].forEach((id, q) => { const m = outfits[id](), bx = crop(m); put(m, bx, 620 / fh, 600 * j + 160 + q * 285, 740); });
  [0, 2, 3, 4, 5].forEach((id, q) => { const m = outfits[id](); put(m, crop(m), 170 / fh, 600 * j + 70 + q * 115, 980); });
  console.log(n, 'height', fh, 'head share', ((B.BODIES[n].head * 45.5) / fh * 100).toFixed(0) + '%'); });
for (const x of [600, 1200]) for (let y = 0; y < h; y++) { const i = (y * w + x) * 4; o[i] = 150; o[i + 1] = 135; o[i + 2] = 112; }
require('fs').writeFileSync(process.argv[2], png(w, h, o));
