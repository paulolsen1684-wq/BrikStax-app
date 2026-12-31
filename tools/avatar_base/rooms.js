// Den rooms drawn in code: Map Room, Shadow Realm, Workbench, Snowfield,
// Clubhouse. Each starts from a room that has one (same basement,
// recolored) and gets its own things drawn on a grid of 3x3 pixels.
//   node tools/avatar_base/rooms.js [outDir] [room]     default: assets/avatar/dens, all of them
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const { png } = require('./avatar_base.js');
const DENS = path.join(__dirname, '../../assets/avatar/dens'), OUT = process.argv[2] || DENS;
const W = 1264, H = 848, K = 3, GW = Math.ceil(W / K), GH = Math.ceil(H / K);

function read(name) {
  const b = fs.readFileSync(path.join(DENS, name + '.png')); let i = 8, ch = 3; const id = [];
  while (i < b.length) { const n = b.readUInt32BE(i), t = b.toString('latin1', i + 4, i + 8), d = b.subarray(i + 8, i + 8 + n); if (t === 'IHDR') { if (d.readUInt32BE(0) !== W || d.readUInt32BE(4) !== H || d[8] !== 8 || d[12]) throw Error(name + ': unexpected format'); ch = { 2: 3, 6: 4 }[d[9]]; } if (t === 'IDAT') id.push(d); i += n + 12; }
  const r = zlib.inflateSync(Buffer.concat(id)), s = W * ch, o = Buffer.alloc(s * H), m = Buffer.alloc(W * H * 4, 255);
  for (let y = 0; y < H; y++) { const f = r[y * (s + 1)]; for (let x = 0; x < s; x++) { const a = x >= ch ? o[y * s + x - ch] : 0, u = y ? o[(y - 1) * s + x] : 0, c = x >= ch && y ? o[(y - 1) * s + x - ch] : 0; let p = 0; if (f === 1) p = a; else if (f === 2) p = u; else if (f === 3) p = (a + u) >> 1; else if (f === 4) { const q = a + u - c, A = Math.abs(q - a), B = Math.abs(q - u), C = Math.abs(q - c); p = A <= B && A <= C ? a : B <= C ? u : c; } o[y * s + x] = r[y * (s + 1) + 1 + x] + p; } }
  for (let i = 0; i < W * H; i++) for (let c = 0; c < 3; c++) m[i * 4 + c] = o[i * ch + c];
  return m;
}
const hex = h => [h >> 16, h >> 8 & 255, h & 255], mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const hash = (x, y, s = 0) => { let h = Math.imul(x * 374761393 + y * 668265263 + s * 1274126177, 1103515245); h ^= h >>> 13; h = Math.imul(h, 1540483477); return ((h ^ h >>> 15) >>> 0) / 4294967296; };
const noise = (x, y, s) => { const X = Math.floor(x), Y = Math.floor(y), f = t => t * t * (3 - 2 * t), u = f(x - X), v = f(y - Y), l = (a, b, t) => a + (b - a) * t; return l(l(hash(X, Y, s), hash(X + 1, Y, s), u), l(hash(X, Y + 1, s), hash(X + 1, Y + 1, s), u), v); };
const fbm = (x, y, s) => noise(x, y, s) * .55 + noise(x * 2.1, y * 2.1, s + 1) * .28 + noise(x * 4.3, y * 4.3, s + 2) * .17;

class Room {
  constructor(base) { this.m = read(base); this.g = new Array(GW * GH); this.mask = null; }
  at(x, y) { const i = (y * W + x) * 4; return [this.m[i], this.m[i + 1], this.m[i + 2]]; }
  grade(f) { for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const c = f(this.at(x, y), x, y), i = (y * W + x) * 4; for (let k = 0; k < 3; k++) this.m[i + k] = Math.max(0, Math.min(255, c[k])); } }
  // One grid cell. lit: brightness of the wall behind that counts as normal,
  // so beams and shade fall over the thing too. 0 = as drawn.
  px(x, y, c, lit = 0, a = 1) { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= GW || y >= GH) return; const o = this.g[y * GW + x]; if (a < 1 && o) { this.g[y * GW + x] = [mix(o[0], typeof c === 'number' ? hex(c) : c, a), o[1], o[2]]; return; } this.g[y * GW + x] = [typeof c === 'number' ? hex(c) : c, lit, a]; }
  rect(x, y, w, h, c, lit) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.px(x + i, y + j, c, lit); }
  box(x, y, w, h, c, lit, line = 0x1c120c) { this.rect(x, y, w, h, line, lit); this.rect(x + 1, y + 1, w - 2, h - 2, c, lit); }
  line(x0, y0, x1, y1, c, lit, w = 1, dash = 0) { const n = Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))) || 1; for (let i = 0; i <= n; i++) { if (dash && i % (dash * 2) >= dash) continue; const x = x0 + (x1 - x0) * i / n, y = y0 + (y1 - y0) * i / n; for (let j = 0; j < w; j++) for (let k = 0; k < w; k++) this.px(x + j, y + k, c, lit); } }
  disc(cx, cy, rx, ry, f, lit) { for (let y = -Math.ceil(ry); y <= ry; y++) for (let x = -Math.ceil(rx); x <= rx; x++) { const d = Math.hypot(x / rx, y / ry); if (d <= 1) { const c = typeof f === 'function' ? f(x, y, d) : f; if (c != null) this.px(cx + x, cy + y, c, lit); } } }
  /** Rows of a picture, one letter per cell; '.' = nothing. */
  art(x, y, rows, pal, lit) { rows.forEach((r, j) => [...r].forEach((c, i) => { if (c !== '.' && c !== ' ') this.px(x + i, y + j, pal[c], lit); })); }
  /** Dark outline around everything drawn since [mark]. */
  flush(mask) { for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const e = this.g[(y / K | 0) * GW + (x / K | 0)]; if (!e || (mask && !mask(x, y))) continue; const i = (y * W + x) * 4, b = this.at(x, y), l = e[1] ? Math.max(.55, Math.min(1.35, (b[0] * .3 + b[1] * .59 + b[2] * .11) / e[1])) : 1; for (let k = 0; k < 3; k++) this.m[i + k] = Math.max(0, Math.min(255, b[k] + (e[0][k] * l - b[k]) * e[2])); } this.g = new Array(GW * GH); }
  save(name) { fs.writeFileSync(path.join(OUT, name + '.png'), png(W, H, this.m)); }
}

function maproom() {
  const r = new Room('bg_sunfadedroom');
  // The radio and photo go: wall from just above, over them.
  r.grade((c, x, y) => x > 660 && x < 916 && y > 316 && y < (x < 800 ? 432 : 420) ? r.at(x, 244 + (y - 317) % 68) : c);
  r.grade(c => [c[0] * .87, c[1] * .78, c[2] * .64]);
  const L = 150, P = 0xe9d3a0, ink = 0x5a3a1e;
  // World map: islands from noise, coast inked, hills, a dashed route.
  const x0 = 40, y0 = 44, w = 168, h = 104;
  r.rect(x0 + 3, y0 + 4, w, h, 0x6e5434, L);
  const land = (x, y) => fbm(x / 26, y / 24, 11) + .10 - .55 * Math.pow(Math.max(Math.abs(x - w / 2) / (w / 2), Math.abs(y - h / 2) / (h / 2)), 5) > .57;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const edge = Math.min(x, y, w - 1 - x, h - 1 - y); if (edge < 1 && hash(x >> 2, y >> 2, 3) > .72) continue;
    let c = hex(P);
    if (edge === 0) c = hex(0x7a5530); else if (edge < 5) c = mix(c, hex(0xc29a5c), .35 + .3 * noise(x / 5, y / 5, 4)); else if (edge === 5) c = hex(0x8a6236);
    else { const l = land(x, y); const near = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => land(x + a, y + b) !== l);
      if (l) c = near ? hex(ink) : mix(hex(0xb7a45c), hex(0x8f8a48), fbm(x / 9, y / 9, 30) > .52 ? .9 : 0);
      else { c = mix(hex(0xa9c0ac), hex(P), .35); if ([2, 4].some(d => [[d, 0], [-d, 0], [0, d], [0, -d]].some(([a, b]) => land(x + a, y + b)))) c = mix(c, hex(0x6f9690), .45); if (x % 28 === 0 || y % 26 === 0) c = mix(c, hex(0x9a8250), .4); } }
    if (x === 56 || x === 112) c = mix(c, hex(0x7a5530), .28); // folds
    r.px(x0 + x, y0 + y, c, L);
  }
  for (let i = 0; i < 90; i++) { const x = 8 + hash(i, 1) * (w - 16) | 0, y = 9 + hash(i, 2) * (h - 16) | 0; if (land(x, y) && land(x + 4, y) && land(x - 3, y) && land(x, y - 3)) { r.art(x0 + x - 2, y0 + y - 2, ['..a..', '.aba.', 'ab..a'], { a: ink, b: 0xf4e6c0 }, L); } }
  const route = [[16, 82], [34, 68], [58, 76], [84, 60], [104, 66], [128, 40], [150, 24]];
  route.slice(1).forEach((p, i) => r.line(x0 + route[i][0], y0 + route[i][1], x0 + p[0], y0 + p[1], 0xb3261e, L, 1, 3));
  r.art(x0 + 147, y0 + 21, ['r...r', '.r.r.', '..r..', '.r.r.', 'r...r'], { r: 0xc62828 }, L);
  for (const [i, c] of [[0, 0x1e63b5], [2, 0xd32f2f], [4, 0xf2b21c]]) r.art(x0 + route[i][0] - 2, y0 + route[i][1] - 6, ['.kkk.', 'kwcck', 'kccck', '.kkk.', '..k..', '..k..'], { k: 0x2a1a10, c, w: 0xffffff }, L);
  const cx = x0 + 22, cy = y0 + 24; r.disc(cx, cy, 11, 11, (x, y, d) => d > .86 ? ink : 0xf2e2b6, L); for (let d = 1; d < 10; d++) { const q = Math.max(0, 2 - (d >> 2)); for (let s = -q; s <= q; s++) { r.px(cx + s, cy - d, 0xb3261e, L); r.px(cx + s, cy + d, ink, L); r.px(cx - d, cy + s, ink, L); r.px(cx + d, cy + s, ink, L); } }
  // Star chart, between the map and the window.
  const sx = 218, sy = 50, sw = 48, sh = 54; r.rect(sx + 2, sy + 3, sw, sh, 0x6e5434, L); r.box(sx, sy, sw, sh, 0x1b2a52, L, 0x5a3a1e); r.box(sx + 2, sy + 2, sw - 4, sh - 4, 0x16233f, L, 0xb98f3e);
  for (const q of [21, 14, 7]) for (let a = 0; a < 200; a++) r.px(sx + 24 + Math.cos(a / 31.8) * q, sy + 27 + Math.sin(a / 31.8) * q, 0x5876a8, L);
  const st = [[12, 14], [20, 20], [27, 17], [35, 24], [31, 34], [20, 37], [13, 30]]; st.slice(1).forEach((p, i) => r.line(sx + st[i][0], sy + st[i][1], sx + p[0], sy + p[1], 0x8ea6cf, L)); st.forEach(([a, b], i) => { r.rect(sx + a, sy + b, 2, 2, 0xffe9a8, L); if (i % 3 === 0) for (const [p, q] of [[-1, 0], [2, 1], [0, 2], [1, -1]]) r.px(sx + a + p, sy + b + q, 0xffe9a8, L); });
  for (let i = 0; i < 22; i++) r.px(sx + 5 + hash(i, 7) * 38, sy + 5 + hash(i, 8) * 44, 0xc9d6ee, L);
  // On the shelf: a globe and rolled charts in a pot.
  const gx = 246, gy = 122; r.rect(gx - 9, gy + 21, 19, 3, 0x2a1a10); r.rect(gx - 8, gy + 21, 17, 2, 0xa8742f); r.rect(gx - 2, gy + 16, 4, 5, 0x8a5a22);
  for (let a = -1.9; a < 1.9; a += .02) { r.px(gx + 1 + Math.sin(a) * 18, gy + Math.cos(a) * 18, 0x2a1a10); r.px(gx + 1 + Math.sin(a) * 17, gy + Math.cos(a) * 17, 0xd9a441); }
  r.disc(gx, gy, 15, 15, (x, y, d) => { if (d > .95) return 0x14263a; const l = fbm((x + 60) / 9, (y + 20) / 8, 51) > .53, s = (x * .7 + y * .7) / 15; return mix(l ? hex(0x7fae55) : hex(0x3f86b8), s < 0 ? [255, 255, 255] : [10, 20, 50], Math.min(.42, Math.abs(s) * .42)); });
  const qx = 279, qy = 128; for (const [d, t, c] of [[1, -13, 0xe9d3a0], [7, -18, 0xf2e2b6], [13, -11, 0xd9bf86]]) { r.rect(qx + d, qy + t, 6, 20, 0x3a2412); r.rect(qx + d + 1, qy + t + 1, 4, 19, c); r.rect(qx + d + 4, qy + t + 1, 1, 19, 0xb59058); r.rect(qx + d + 2, qy + t + 1, 2, 1, 0x6b4a26); r.rect(qx + d + 1, qy + t + 7, 4, 2, 0xb3261e); }
  r.box(qx - 1, qy, 23, 17, 0x7a4526, 0, 0x2a1a10); r.rect(qx, qy + 1, 21, 2, 0xa8673c); r.rect(qx + 17, qy + 3, 4, 13, 0x5c3219); r.rect(qx, qy + 7, 21, 1, 0xd9a441);
  r.flush(); r.save('bg_maproom');
}

function shadowrealm() {
  const r = new Room('bg_twinspires'), px = 106, py = 122, rx = 54, ry = 70;
  r.grade(c => { const [R, G, B] = c, mx = Math.max(R, G, B), mn = Math.min(R, G, B), s = mx ? (mx - mn) / mx : 0;
    if (s > .32 && R > B && R > G * 1.15) c = [mn + (mx - mn) * .62, mn + (mx - mn) * .16, mx * .96]; // orange -> violet
    return [c[0] * .92 + 2, c[1] * .8, Math.min(255, c[2] * 1.08 + 10)]; });
  // Light from the portal on the wall and floor.
  r.grade((c, x, y) => { const dx = (x / K - px) / rx, dy = (y / K - py) / ry, d = Math.hypot(dx, dy); let g = Math.max(0, 1.9 - d) / 1.9; g = g * g * .75; if (y > 634) g += .38 * Math.exp(-Math.pow((x / K - px) / 62, 2) - Math.pow((y - 700) / 90, 2)); return [c[0] + 128 * g, c[1] + 26 * g, c[2] + 190 * g]; });
  for (let y = -ry - 6; y <= ry + 6; y++) for (let x = -rx - 6; x <= rx + 6; x++) {
    const a = Math.atan2(y / ry, x / rx), wob = 1 + .045 * Math.sin(a * 7 + 1) + .035 * Math.sin(a * 13), d = Math.hypot(x / rx, y / ry) / wob; if (d > 1.04) continue;
    const t = Math.sin(a * 3 + Math.log(d + .06) * 6.5 + fbm(x / 14 + 20, y / 14 + 20, 71) * 3.4) * .5 + .5, dith = ((x + y) & 1) * .06;
    const pal = [0x0a0414, 0x1d0a3a, 0x3b1470, 0x6a22b0, 0xa53ce0, 0xe08bff]; let k = Math.min(5, Math.floor((t * .85 + dith) * (1.4 + d * 4.4)));
    if (d < .2) k = 0; if (d > .95) k = 5; if (d > 1) k = 3; r.px(px + x, py + y, pal[Math.max(0, k)]);
  }
  for (const [x, y, s] of [[-12, -8, 1], [15, 16, 1]]) for (const o of [-4, 3]) { r.rect(px + x + o, py + y, 3, 2 * s, 0xffffff); r.px(px + x + o + (o < 0 ? 0 : 2), py + y - 1, 0xe08bff); }
  // Bricks caught in the pull.
  for (const [x, y, c] of [[-66, -48, 0xd8433b], [66, -34, 0x3f7fd6], [-70, 20, 0xf2c230], [68, 34, 0x46a85a], [-40, -74, 0x8d55d6], [46, -70, 0xe08a2e]]) { const X = px + x, Y = py + y, C = hex(c); r.art(X - 5, Y - 4, ['.kk..kk..', 'kssKkssk.', 'kllllllk.', 'kccccccdk', 'kccccccdk', '.kkkkkkk.'], { k: 0x0d0618, K: 0x0d0618, s: mix(C, [255, 255, 255], .45), l: mix(C, [255, 255, 255], .25), c, d: mix(C, [0, 0, 0], .35) }); }
  for (let i = 0; i < 46; i++) { const a = hash(i, 90) * 6.28, d = 1.08 + hash(i, 91) * .5; r.px(px + Math.cos(a) * rx * d, py + Math.sin(a) * ry * d, i % 3 ? 0xb45cf0 : 0xf0c8ff); }
  r.flush();
  // Things watching from the shelf, and mist along the floor.
  for (const [x, y] of [[247, 172], [283, 174], [266, 201]]) for (const o of [0, 7]) { r.rect(x + o, y, 3, 2, 0xe9a8ff); r.px(x + o + (o ? 0 : 2), y - 1, 0x9c4be0); }
  for (let y = 196; y < GH; y++) for (let x = 0; x < GW; x++) { const n = fbm(x / 34, y / 9, 95), e = Math.min(1, (y - 196) / 22); if (n > .5) r.px(x, y, 0x8a4fd0, 0, Math.min(.42, (Math.floor((n - .5) * 22) / 22) * 2.4 * e)); }
  r.flush(); r.save('bg_shadowrealm');
}

function workbench() {
  const r = new Room('bg_workshop'), keep = (x, y) => x > 772 && x < 926 && y > 262 && y < 386 || x > 955 && x < 1196 && y > 450 && y < 545;
  r.grade((c, x, y) => { if (keep(x, y) && Math.max(...c) - Math.min(...c) > (y < 400 ? 42 : 60)) return c; if (c[2] > c[0]) c = [c[2] * 1.06, c[1] * .93, c[0] * .74]; return [c[0] * 1.13, c[1] * 1.0, c[2] * .8]; });
  const L = 92, k = 0x1c120c, wood = 0xb9793d, woodL = 0xd89a55, woodD = 0x7c4a22, steel = 0xb8c2c8, steelD = 0x73808a;
  // Pegboard.
  const x0 = 40, y0 = 60, w = 166, h = 72; r.rect(x0 + 2, y0 + 3, w, h, 0x2c1e14, L); r.box(x0, y0, w, h, 0x8a5a2e, L, k); r.box(x0 + 3, y0 + 3, w - 6, h - 6, 0xd6ae74, L, 0x5a381c);
  for (let y = y0 + 8; y < y0 + h - 5; y += 5) for (let x = x0 + 8; x < x0 + w - 5; x += 5) r.px(x, y, 0xa07a48, L);
  const M = 108;
  // Hammer, saw, wrench, screwdrivers, brick separator, tape, clamp.
  r.box(50, 74, 20, 9, steel, M, k); r.rect(51, 81, 18, 1, steelD, M); r.box(58, 82, 5, 34, 0xc0392b, M, k); r.rect(59, 83, 1, 32, 0xe8705f, M);
  for (let i = 0; i < 34; i++) { const hh = 14 - Math.floor(i * .27); r.rect(92 + i, 76, 1, hh + 2, k, M); r.rect(92 + i, 77, 1, hh, i % 9 ? steel : 0xd5dde1, M); if (i % 2) r.px(92 + i, 77 + hh, k, M); } r.box(80, 73, 14, 19, 0xe08a2e, M, k); r.rect(85, 78, 4, 9, 0xd6ae74, M); r.box(84, 77, 6, 11, 0xd6ae74, M, k); r.px(127, 77, k, M);
  r.disc(140, 80, 7, 7, (x, y, d) => d > .8 ? k : Math.abs(x) < 3 && y < 1 ? null : steel, M); r.box(137, 85, 7, 26, steel, M, k); r.rect(138, 86, 1, 24, 0xe2e9ec, M); r.disc(140, 114, 6, 6, (x, y, d) => d > .78 ? k : d < .4 ? 0xd6ae74 : steel, M);
  for (const [x, c] of [[154, 0x2f74c0], [165, 0x3f9a50], [176, 0xf2c230]]) { r.box(x, 74, 7, 15, c, M, k); r.rect(x + 1, 75, 2, 13, mix(hex(c), [255, 255, 255], .35), M); r.rect(x + 2, 89, 3, 18, k, M); r.rect(x + 3, 89, 1, 17, 0xe2e9ec, M); }
  r.box(188, 74, 10, 40, 0xf07f1e, M, k); r.rect(189, 75, 2, 38, 0xffab5c, M); for (const y of [78, 84]) r.box(191, y, 5, 4, 0xffab5c, M, 0xa04e0c); r.line(190, 102, 196, 102, 0xa04e0c, M);
  r.box(82, 102, 42, 12, 0xf2c230, M, k); for (let i = 0; i < 38; i += 3) r.rect(84 + i, 103, 1, i % 4 ? 4 : 7, k, M); // ruler
  // The bench, against the wall.
  const bx = 34, bw = 176, by = 166; for (let i = 0; i < 9; i++) r.rect(bx + 6, by + 40 + i, bw - 4, 1, mix(hex(0x3a2413), hex(0x6b4524), i / 9), 0);
  r.rect(bx + 8, by + 12, bw - 16, 34, 0x3a2414); for (const x of [bx + 5, bx + bw - 17]) { r.box(x, by + 9, 12, 44, wood, 0, k); r.rect(x + 1, by + 10, 3, 42, woodL); r.rect(x + 9, by + 10, 2, 42, woodD); }
  r.box(bx + 16, by + 38, bw - 32, 6, wood, 0, k); r.rect(bx + 17, by + 39, bw - 34, 1, woodL);
  for (const x of [bx + 24, bx + 68]) { r.box(x, by + 11, 40, 16, 0xa36a34, 0, k); r.rect(x + 1, by + 12, 38, 1, woodL); r.rect(x + 14, by + 18, 12, 3, k); r.rect(x + 15, by + 18, 10, 1, steel); }
  for (const [x, c] of [[bx + 114, 0x2f74c0], [bx + 134, 0xc0392b]]) { r.box(x, by + 24, 18, 14, c, 0, k); r.rect(x + 1, by + 25, 16, 2, mix(hex(c), [255, 255, 255], .35)); r.box(x + 5, by + 29, 8, 5, 0xf4ecd8, 0, k); }
  r.box(bx, by, bw, 11, wood, 0, k); r.rect(bx + 1, by + 1, bw - 2, 5, woodL); for (let i = 0; i < 60; i++) { const X = bx + 3 + hash(i, 40) * (bw - 22) | 0, Y = by + 1 + hash(i, 41) * 9 | 0; r.rect(X, Y, 5 + hash(i, 42) * 12 | 0, 1, Y > by + 5 ? 0x9a6230 : 0xc4884a); } r.rect(bx + 1, by + 6, bw - 2, 1, 0x8f5a2b);
  // Sorting trays, heaped by color.
  [0xd8433b, 0xf2c230, 0x3f7fd6, 0x46a85a, 0xe8e4da, 0xe08a2e].forEach((c, i) => { const x = bx + 12 + i * 17, C = hex(c); for (let j = 0; j < 9; j++) { const X = x + 2 + hash(i, j, 60) * 9 | 0, Y = by - 16 + (j / 3 | 0) * 2 + (hash(i, j, 61) * 2 | 0); r.box(X, Y, 6, 5, c, 0, mix(C, [0, 0, 0], .6)); r.rect(X + 1, Y + 1, 4, 1, mix(C, [255, 255, 255], .4)); } r.box(x, by - 9, 16, 12, 0xd9dfe2, 0, k); r.rect(x + 1, by - 8, 14, 2, 0xf6f9fa); r.box(x + 4, by - 5, 8, 5, c, 0, 0x73808a); });
  // A build in progress, and a mug.
  const T = (x, y, w2, c) => { const C = hex(c); for (let q = 2; q < w2 - 2; q += 5) { r.rect(x + q, y - 2, 3, 2, k); r.rect(x + q, y - 1, 3, 1, mix(C, [255, 255, 255], .3)); } r.box(x, y, w2, 6, c, 0, k); r.rect(x + 1, y + 1, w2 - 2, 1, mix(C, [255, 255, 255], .35)); };
  T(bx + 122, by - 4, 30, 0x46a85a); T(bx + 125, by - 9, 23, 0xe8e4da); T(bx + 125, by - 14, 18, 0xd8433b); T(bx + 130, by - 19, 12, 0xd8433b);
  r.disc(bx + 168, by - 3, 4, 4, (x, y, d) => d > .5 && x > 0 ? k : null); r.box(bx + 157, by - 8, 11, 11, 0xf4ecd8, 0, k); r.rect(bx + 158, by - 7, 9, 2, 0x5a3318); r.rect(bx + 158, by - 2, 9, 2, 0xc0392b);
  r.flush(); r.save('bg_workbench');
}

function snowfield() {
  const r = new Room('bg_inspectiondesk');
  r.grade((c, x, y) => x > 648 && x < 762 && y > 318 && y < 421 ? [222, 219, 220] : c); // the loupe goes
  // The mural covers bare wall only: that's the one flat, light grey thing.
  const wall = new Uint8Array(W * H); for (let y = 132; y < 632; y++) for (let x = 131; x < 1131; x++) { const [R, G, B] = r.at(x, y); if (x > 796 && x < 1040 && y < 226) continue; if (Math.max(R, G, B) - Math.min(R, G, B) < 24 && R > 140) wall[y * W + x] = 1; }
  const L = 196, ridge = (x, s, a, b) => a + b * (Math.abs((x / s) % 2 - 1) * .6 + noise(x / 13, 3, s) * .28 + noise(x / 4, 5, s) * .12);
  for (let y = 40; y < 214; y++) for (let x = 40; x < 380; x++) {
    let c = mix(hex(0x6f9fd0), hex(0xf3dcd8), Math.min(1, Math.floor((y - 40) / 6) / 17)); const far = ridge(x + 30, 58, 74, 62), mid = ridge(x + 96, 39, 104, 56), h1 = 158 + 9 * Math.sin(x / 31) + 3 * Math.sin(x / 9), h2 = 178 + 7 * Math.sin(x / 24 + 2);
    if (y > far) { const d = y - far; c = hex(d < 16 + 9 * noise(x / 3, 1, 7) ? 0xeef4fb : 0x8fabcf); if (noise(x / 5 + y / 9, y / 12, 8) > .56 && d > 3) c = mix(c, hex(0x7d9bc4), .75); }
    if (y > mid) { const d = y - mid; c = hex(d < 13 + 10 * noise(x / 3, 2, 9) ? 0xffffff : 0x6d8fbd); if (noise(x / 4 + y / 7, y / 10, 10) > .56 && d > 3) c = mix(c, hex(0x587cae), .8); }
    if (y > h1) c = mix(hex(0xe4eefa), hex(0xb9cfe9), Math.min(1, (y - h1) / 26)); if (y > h2) c = mix(hex(0xffffff), hex(0xcfdff1), Math.min(1, (y - h2) / 26)); r.px(x, y, c, L);
  }
  const pine = (x, y, s) => { r.rect(x - 1, y, 3, 3, 0x4a3426, L); for (let t = 0; t < 3; t++) for (let j = 0; j < s; j++) { const hw = Math.floor(j * .75) + 1 + (2 - t) * 0 + t, Y = y - s * .72 * (3 - t) + j; for (let i = -hw; i <= hw; i++) r.px(x + i, Y, j < 2 + (i < 0 ? 2 : 0) || (i < 0 && Math.abs(i) >= hw - 1) ? 0xf4f9ff : i > hw * .3 ? 0x1f4a4c : 0x2f6a60, L); } };
  for (let i = 0; i < 26; i++) { const x = 46 + i * 12.6 + hash(i, 20) * 6 | 0; pine(x, 163 + 9 * Math.sin(x / 31) | 0, 6 + hash(i, 21) * 3 | 0); } for (const [x, s] of [[54, 14], [76, 11], [176, 12], [196, 15], [330, 12]]) pine(x, 196, s);
  for (let i = 0; i < 210; i++) { const x = 44 + hash(i, 30) * 334 | 0, y = 42 + hash(i, 31) * 165 | 0; r.px(x, y, 0xffffff, L); if (i % 4 === 0) { r.px(x + 1, y, 0xffffff, L); r.px(x, y + 1, 0xffffff, L); r.px(x + 1, y + 1, 0xffffff, L); } }
  r.flush((x, y) => wall[y * W + x]);
  // Drifts along the wall, in the corners, and under the desk.
  const drift = (x0, x1, base, hh, s) => { for (let x = x0; x <= x1; x++) { const t = (x - x0) / (x1 - x0), top = base - hh * Math.pow(Math.sin(Math.PI * t), .6) * (.62 + .5 * noise(x / 16, s, 60)); for (let y = Math.floor(top); y <= base + 4 * Math.sin(Math.PI * t); y++) { const d = y - top; r.px(x, y, d < 1 ? 0x9db8d8 : d < 4 ? 0xffffff : d < 9 ? 0xeaf3fc : (d < 11 && (x + y) & 1) ? 0xeaf3fc : 0xcfe0f2); } } };
  drift(0, 92, 226, 34, 1); drift(70, 206, 214, 17, 2); drift(-60, 40, 262, 40, 3); drift(352, 440, 262, 44, 5); r.flush();
  // Snow lying along the shelf top, and a snowman on it.
  for (let x = 212; x < 301; x++) { const t = 1 + 3 * noise(x / 6, 1, 77) | 0; r.rect(x, 142 - t, 1, t + 1, 0xffffff); r.px(x, 141 - t, 0x9db8d8); r.rect(x, 143, 1, 1 + 4 * noise(x / 4, 2, 78) | 0, 0xdce9f6); }
  const X = 240, ball = (cy, q) => r.disc(X, cy, q, q, (x, y, d) => d > .93 ? 0x54708f : x + y > q * .55 ? 0xbcd2ea : x + y > q * .2 ? 0xe2edf8 : 0xffffff);
  ball(130, 13); ball(112, 10); ball(97, 8); r.rect(X - 8, 88, 17, 2, 0x15181f); r.rect(X - 5, 78, 11, 11, 0x15181f); r.rect(X - 4, 79, 2, 8, 0x3a4252); r.rect(X - 5, 85, 11, 2, 0xc0392b);
  r.rect(X - 4, 95, 2, 2, 0x15181f); r.rect(X + 2, 95, 2, 2, 0x15181f); r.rect(X, 98, 6, 1, 0xf07f1e); r.rect(X, 99, 3, 1, 0xc65f0c); for (const [a, b] of [[-3, 101], [-1, 102], [1, 102], [3, 101]]) r.px(X + a, b, 0x15181f);
  r.rect(X - 7, 104, 15, 3, 0xc0392b); r.rect(X - 7, 104, 15, 1, 0xe8705f); r.rect(X + 3, 106, 4, 10, 0xc0392b); r.rect(X + 3, 115, 4, 1, 0x8a231a); for (const y of [111, 116, 126]) r.rect(X - 1, y, 2, 2, 0x15181f);
  r.line(X - 9, 111, X - 20, 102, 0x4a3426, 0, 2); r.line(X - 16, 105, X - 19, 98, 0x4a3426); r.line(X + 9, 111, X + 19, 104, 0x4a3426, 0, 2); r.line(X + 16, 106, X + 21, 110, 0x4a3426);
  r.flush(); r.save('bg_snowfield');
}
// The room for inviting five friends: a sofa, a neon sign, everyone's picture.
function clubhouse() {
  const r = new Room('bg_sunfadedroom'), k = 0x1c120c, L = 88, lum = c => c[0] * .3 + c[1] * .59 + c[2] * .11;
  // Paint the walls: spread from a few spots, stopping at the dark outlines.
  const wall = new Uint8Array(W * H), todo = [[300, 300], [30, 300], [1230, 300], [800, 300], [1000, 280], [1000, 600], [1080, 600], [1210, 450], [940, 460], [1140, 600], [1192, 600], [1250, 640], [813, 400], [1085, 470], [1090, 330], [975, 600]].map(([x, y]) => y * W + x);
  // Radio, photo, lamp, shelf, table and its legs, window: never painted.
  const In = (q, x, y) => { let c = false; for (let a = 0, b = q.length - 1; a < q.length; b = a++) { const [u, v] = q[a], [e, f] = q[b]; if (v > y !== f > y && x < (e - u) * (y - v) / (f - v) + u) c = !c; } return c; };
  const box4 = (a, b, c, d) => [[a, b], [c, b], [c, d], [a, d]], shine = [box4(830, 83, 1054, 238), [[1126, 356], [1180, 356], [1197, 424], [1182, 434], [1106, 432], [1102, 418]]];
  const things = [...shine, [[690, 364], [794, 364], [804, 374], [804, 444], [680, 444], [680, 374]], [[836, 353], [904, 357], [904, 430], [890, 445], [822, 441], [826, 410]], box4(1146, 432, 1162, 496), box4(1124, 490, 1186, 514), [[672, 428], [912, 428], [932, 448], [932, 668], [652, 668], [652, 448]], [[944, 490], [1188, 490], [1241, 542], [1241, 566], [982, 566], [944, 504]], box4(947, 500, 972, 660), box4(980, 560, 1006, 720), box4(1159, 560, 1184, 660), box4(1206, 560, 1234, 720)];
  const room = (x, y) => y > 117 && y < (x < 78 ? 612 + 78 - x : x > 1177 ? 612 + x - 1177 : 616) && !things.some(q => In(q, x + .5, y + .5));
  while (todo.length) { const i = todo.pop(), x = i % W, y = i / W | 0; if (wall[i] || !room(x, y) || lum(r.at(x, y)) < 112) continue; wall[i] = 1; if (x) todo.push(i - 1); if (x < W - 1) todo.push(i + 1); todo.push(i - W, i + W); }
  r.grade((c, x, y) => { const q = lum(c) / 200; if (wall[y * W + x]) { const s = Math.pow(q, 1.5); return [52 * s + 26 * s * s, 122 * s, 128 * s]; } if (shine.some(q => In(q, x, y))) return [c[0] * 1.04, c[1] * 1.02, c[2] * .96]; return [c[0] * .92, c[1] * .84, c[2] * .80]; });
  // Neon sign.
  const F = { C: ['.###', '#...', '#...', '#...', '.###'], R: ['###.', '#..#', '###.', '#.#.', '#..#'], E: ['####', '#...', '###.', '#...', '####'], W: ['#...#', '#...#', '#.#.#', '##.##', '#...#'] };
  const nx = 50, ny = 77, glow = (cx, cy, rx, ry, c, a) => { for (let y = -ry; y <= ry; y++) for (let x = -rx; x <= rx; x++) { const d = Math.hypot(x / rx, y / ry); if (d < 1) r.px(cx + x, cy + y, c, 0, a * Math.pow(1 - d, 1.4)); } };
  glow(nx + 40, ny + 9, 64, 34, 0xff5fa8, .5); r.flush(wallOnly);
  function wallOnly(x, y) { return wall[y * W + x]; }
  let X = nx; for (const ch of 'CREW') { F[ch].forEach((row, j) => [...row].forEach((c, i) => { if (c === '#') { r.rect(X + i * 4 - 1, ny + j * 4 - 1, 6, 6, 0xd12f7c); } })); F[ch].forEach((row, j) => [...row].forEach((c, i) => { if (c === '#') r.rect(X + i * 4, ny + j * 4, 4, 4, 0xff7fbd); })); F[ch].forEach((row, j) => [...row].forEach((c, i) => { if (c === '#') r.rect(X + i * 4 + 1, ny + j * 4 + 1, 2, 2, 0xfff0f8); })); X += F[ch][0].length * 4 + 5; }
  r.flush();
  // Five framed friends.
  const face = (x, y, bg, skin, hair, style, fr) => { r.rect(x + 2, y + 2, 20, 24, 0x0f2c30, L); r.box(x, y, 20, 24, fr, L, k); r.rect(x + 1, y + 1, 18, 1, mix(hex(fr), [255, 255, 255], .4), L); r.box(x + 2, y + 3, 16, 18, bg, L, k);
    const D = mix(hex(skin), hex(0x5a2a18), .3); r.rect(x + 5, y + 17, 10, 3, style % 2 ? 0x3f7fd6 : 0xd8433b, L); r.rect(x + 6, y + 8, 8, 9, skin, L); r.rect(x + 12, y + 8, 2, 9, D, L); r.rect(x + 5, y + 6, 10, 3, hair, L);
    if (style === 1) { r.rect(x + 4, y + 7, 2, 10, hair, L); r.rect(x + 14, y + 7, 2, 10, hair, L); } if (style === 2) r.rect(x + 7, y + 4, 6, 2, hair, L); if (style === 3) { r.rect(x + 3, y + 5, 14, 2, hair, L); r.rect(x + 4, y + 4, 11, 2, hair, L); } if (style === 4) r.rect(x + 6, y + 14, 8, 3, hair, L);
    r.rect(x + 7, y + 11, 1, 2, k, L); r.rect(x + 11, y + 11, 1, 2, k, L); if (style !== 4) r.rect(x + 8, y + 14, 3, 1, 0x8a3a28, L); };
  [[36, 113, 0xf2c98a, 0xe8a66c, 0x54382f, 2, 0xd89a55], [61, 110, 0x9fd8e8, 0x8a5a3a, 0x1f1a20, 1, 0xe8e4da], [86, 114, 0xf7b7cf, 0xf2c9a4, 0xd9782b, 3, 0xd89a55], [111, 110, 0xb8e0a8, 0xc98a5c, 0x2b2030, 0, 0xe8e4da], [136, 113, 0xd9c2f2, 0xf0b98c, 0x8a5a34, 4, 0xd89a55]].forEach(a => face(...a));
  r.flush();
  // Sofa against the wall.
  const M = 0xe0a030, Mh = 0xf6c65c, Ml = 0xb87820, Md = 0x84501a, sx = 32, sy = 158, sw = 124; for (let y = 0; y < 12; y++) for (let x = 2 + y; x < sw + 8 - y; x++) r.px(sx + x, sy + 55 + y, 0x1a0e08, 0, .5);
  r.flush(); for (const x of [sx + 5, sx + sw - 11]) r.box(x, sy + 56, 6, 7, 0x6b4524, 0, k);
  r.box(sx + 6, sy, sw - 12, 40, M, 0, k); r.px(sx + 6, sy, Md); r.rect(sx + 7, sy + 1, sw - 14, 3, Mh); r.rect(sx + sw / 2 - 1, sy + 4, 1, 28, Md); r.rect(sx + 7, sy + 24, sw - 14, 8, Ml);
  for (const x of [sx + 36, sx + 88]) { r.rect(x, sy + 13, 2, 2, Md); r.px(x, sy + 12, Mh); }
  for (const [x, w2] of [[sx + 14, 48], [sx + 62, 48]]) { r.box(x, sy + 30, w2, 14, M, 0, k); r.rect(x + 1, sy + 31, w2 - 2, 4, Mh); r.rect(x + 1, sy + 40, w2 - 2, 3, Ml); }
  r.box(sx + 13, sy + 43, sw - 26, 14, Ml, 0, k); r.rect(sx + 14, sy + 44, sw - 28, 2, M);
  for (const x of [sx, sx + sw - 15]) { r.box(x, sy + 18, 15, 40, M, 0, k); r.rect(x + 1, sy + 19, 13, 4, Mh); r.rect(x + 11, sy + 23, 3, 34, Ml); r.rect(x + 1, sy + 23, 13, 1, Ml); }
  const pillow = (x, y, c) => { const C = hex(c); r.box(x, y, 20, 18, c, 0, k); r.rect(x + 1, y + 1, 18, 2, mix(C, [255, 255, 255], .35)); r.rect(x + 15, y + 3, 4, 14, mix(C, [0, 0, 0], .25)); r.rect(x + 8, y + 7, 4, 4, mix(C, [255, 255, 255], .6)); }; pillow(sx + 17, sy + 13, 0x2f9aa0); pillow(sx + 86, sy + 13, 0xd6457c);
  r.flush();
  // On the shelf: board games below, trophies and a cup above.
  const box = (x, y, w2, h2, c) => { const C = hex(c); r.box(x, y, w2, h2, c, 0, k); r.rect(x + 1, y + 1, w2 - 2, 1, mix(C, [255, 255, 255], .4)); r.rect(x + 5, y + 3, w2 - 14, Math.max(1, h2 - 5), 0xf4ecd8); };
  box(232, 202, 44, 8, 0xc0392b); box(235, 195, 38, 8, 0x2f74c0); box(233, 189, 40, 7, 0x3f9a50); r.box(284, 197, 13, 13, 0xf2c230, 0, k); r.rect(285, 198, 11, 2, 0xffe28a); r.rect(288, 202, 2, 2, k); r.rect(292, 205, 2, 2, k);
  const cup = (x, y, c) => { const C = hex(c), hi = mix(C, [255, 255, 255], .5), d = mix(C, [0, 0, 0], .3); r.art(x, y, ['kkkkkkkkkkk', 'k.khcccdk.k', 'k.khcccdk.k', '.kkhcccdkk.', '...khcdk...', '....kck....', '....kck....', '..kkkkkkk..', '..khcccdk..', '..kkkkkkk..'], { k, c, h: hi, d }, 0); }; cup(234, 169, 0xf2b21c); cup(252, 169, 0xb8c2c8); cup(270, 169, 0xc8803e);
  r.flush();
  // Balloons tied to the shelf's corner.
  for (const [x, y, c] of [[206, 86, 0xd8433b], [226, 74, 0xf2c230], [218, 100, 0x3f7fd6]]) { const C = hex(c); r.line(x, y + 13, 220, 150, 0xe8e4da, 0); r.disc(x, y, 10, 12, (a, b, d) => d > .9 ? k : a * a / 9 + (b + 5) * (b + 5) / 9 < 1.4 && a < 0 ? mix(C, [255, 255, 255], .65) : a + b > 8 ? mix(C, [0, 0, 0], .28) : c); r.rect(x - 1, y + 12, 3, 2, k); }
  r.flush();
  // Bunting and a string of lights along the top of the wall.
  const flags = [0xd8433b, 0xf2c230, 0x46a85a, 0x3f7fd6, 0xd6457c, 0xe08a2e], sag = (x, x0, x1, y, d) => y + d * (1 - Math.pow((x - (x0 + x1) / 2) / ((x1 - x0) / 2), 2));
  for (const [x0, x1] of [[27, 150], [150, 274]]) { for (let x = x0; x <= x1; x++) r.px(x, sag(x, x0, x1, 41, 9), k); let n = 0; for (let x = x0 + 5; x < x1 - 8; x += 12, n++) { const y = Math.round(sag(x + 5, x0, x1, 41, 9)) + 1, c = flags[(n + (x0 > 100 ? 3 : 0)) % 6]; for (let j = 0; j < 12; j++) { const q = 5 - j * .46; for (let i = Math.ceil(-q); i <= q; i++) r.px(x + 5 + i, y + j, Math.abs(i) > q - 1 || j > 10 ? k : i < -q * .3 ? mix(hex(c), [255, 255, 255], .35) : c); } } }
  r.flush();
  const W0 = [[27, 98, 62], [98, 180, 62], [180, 274, 60]]; const bulbs = []; for (const [x0, x1, y] of W0) for (let x = x0 + 8; x < x1 - 3; x += 13) bulbs.push([x, Math.round(sag(x, x0, x1, y, 7)) + 2]);
  for (const [x, y] of bulbs) glow(x, y + 1, 9, 9, 0xffd880, .55); r.flush((x, y) => wall[y * W + x]);
  for (const [x0, x1, y] of W0) for (let x = x0; x <= x1; x++) r.px(x, sag(x, x0, x1, y, 7), 0x12302f); for (const [x, y] of bulbs) r.art(x - 1, y - 1, ['kkk', 'yyy', 'ywy', '.y.'], { k: 0x12302f, y: 0xffc94a, w: 0xfffbe0 }, 0);
  r.flush(); r.save('bg_clubhouse');
}
const ROOMS = { maproom, shadowrealm, workbench, snowfield, clubhouse };
for (const n of process.argv[3] ? [process.argv[3]] : Object.keys(ROOMS)) ROOMS[n]();

