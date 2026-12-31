// node build.js -> mock.html. Real sets and pieces; the missing counts are made up.
const fs = require('fs'), path = require('path');
const css = fs.readFileSync(path.join(__dirname, '../currency/mock.html'), 'utf8').match(/<style>[\s\S]*?<\/style>/)[0];
const E = 'https://cdn.rebrickable.com/media/parts/elements/', S = 'https://cdn.rebrickable.com/media/sets/';
const P = {
  arm: ['Mechanical arm, 2 clips', 'Black', '6330086'], b13: ['Brick 1 x 3', 'Black', '362226'],
  curve: ['Curved brick 2 x 1, inverted', 'Black', '6147050'], corner: ['Corner plate 2 x 2', 'Black', '242026'],
  green: ['Brick 1 x 1', 'Green', '300528'], pink: ['Plate 1 x 2', 'Bright pink', '4654128'],
};
const img = (id, s = 46) => `<div class="pi" style="width:${s}px;height:${s}px"><img src="${E}${id}.jpg"></div>`;
const set = (u, s = 58) => `<div class="pi" style="width:${s}px;height:${s}px"><img src="${S}${u}.jpg"></div>`;
const piece = (k, n, sub) => `<div class="t">${img(P[k][2])}<div><b>${P[k][0]}</b><small>${P[k][1]}${sub ? ' · ' + sub : ''}</small></div><div class="n">${n}</div></div>`;
const setRow = (u, name, num, n, kinds, pics) => `<div class="t" style="align-items:flex-start">${set(u)}<div style="flex:1"><b>${name}</b><small>${num}</small><div class="pics">${pics.map((k) => img(P[k][2], 30)).join('')}</div></div><div style="text-align:right"><div class="n">${n}</div><small>${kinds} kinds</small></div></div>`;
const phone = (cap, body) => `<div class="col"><div class="cap">${cap}</div><div class="ph">${body}</div></div>`;
const head = (on) => `<div class="in"><div class="top">← &nbsp;Missing pieces</div>
<div class="sum"><div><strong>13</strong><small>pieces</small></div><div><strong>6</strong><small>kinds</small></div><div><strong>3</strong><small>sets</small></div></div>
<div class="seg"><span class="${on ? '' : 'on'}">By set</span><span class="${on ? 'on' : ''}">All pieces</span></div>`;
const foot = `<div class="foot"><div class="btn" style="margin:0">Export BrickLink list</div></div>`;
fs.writeFileSync(path.join(__dirname, 'mock.html'), `<!doctype html><meta charset="utf-8"><link href="https://fonts.googleapis.com/css2?family=Inter:wght@500;600;700;800;900&display=block" rel="stylesheet">${css}
<style>.pi{background:#fff;border-radius:10px;overflow:hidden;flex:none;display:flex;align-items:center;justify-content:center}.pi img{width:92%;height:92%;object-fit:contain}
.n{margin-left:auto;font-size:20px;font-weight:800;color:#F5B942}.pics{display:flex;gap:6px;margin-top:9px}.pics .pi{border-radius:7px}
.sum{display:grid;grid-template-columns:1fr 1fr 1fr;background:#171E28;border:1px solid #2A3441;border-radius:16px;margin:12px 0;text-align:center}.sum div{padding:12px 0;border-right:1px solid #2A3441}.sum div:last-child{border:0}.sum strong{display:block;font-size:24px;font-weight:800}.sum small{font-size:12px;color:#8391A5}
.seg{display:flex;background:#171E28;border-radius:12px;padding:4px;margin-bottom:14px}.seg span{flex:1;text-align:center;padding:9px;font-size:14px;font-weight:700;color:#8391A5;border-radius:9px}.seg .on{background:#F5B942;color:#17120A}
.foot{position:absolute;left:0;right:0;bottom:0;padding:14px 18px 24px;background:#0E1319;border-top:1px solid #2A3441}
.stp{margin-left:auto;display:flex;align-items:center;gap:11px;font-weight:800;font-size:16px}.stp i{all:unset;width:34px;height:34px;border-radius:10px;background:#222A36;text-align:center;line-height:34px;font-size:19px}.t small{display:block}</style>
${phone('1. Finish checking a set', `<div class="in"><div class="top">← &nbsp;Parts Checker</div>
<div class="t">${set('21276-1/155361')}<div><b>The Creeper</b><small>21276 · 665 pieces</small></div></div>
<div class="l" style="margin-top:16px"><span>You have</span>662 of 665</div><div class="bar"><div style="width:99.5%;background:#2ECC71"></div></div>
<h3>Still missing</h3>${piece('green', 2, 'have 46 of 48')}${piece('pink', 1, 'have 1 of 2')}</div>
<div class="foot"><div class="note" style="margin-bottom:11px;text-align:center">Pieces you haven't found go on your missing list.</div><div class="btn" style="margin:0">Done checking</div></div>`)}
${phone('2. Every set in one place', head(0)
 + setRow('75192-1/30881', 'Millennium Falcon', '75192', 7, 3, ['curve', 'arm', 'corner'])
 + setRow('10300-1/99954', 'Back to the Future Time Machine', '10300', 3, 2, ['b13', 'arm'])
 + setRow('21276-1/155361', 'The Creeper', '21276', 3, 2, ['green', 'pink'])
 + `<h3 style="margin-top:14px">Still checking</h3><div class="t">${set('71866-1/164699', 42)}<div><b>Ninja Character Display</b><small>Not counted until you finish</small></div><div class="v">Resume</div></div></div>` + foot)}
${phone('3. Or every piece, added up', head(1)
 + piece('curve', 4, '1 set') + piece('arm', 3, '2 sets') + piece('b13', 2, '1 set') + piece('green', 2, '1 set') + piece('corner', 1, '1 set') + piece('pink', 1, '1 set') + '</div>' + foot)}
${phone('4. Found one? Tap it', head(1) + piece('curve', 4, '1 set') + `</div><div class="dim"></div><div class="sh"><i></i>
<div style="display:flex;gap:14px;align-items:center;margin-bottom:18px">${img(P.arm[2], 84)}<div><h2 style="margin:0 0 4px">${P.arm[0]}</h2><div class="note" style="font-size:14px">Black · part 30377</div></div></div>
<h3 style="margin-top:0">Still need</h3>
<div class="r">Millennium Falcon<div class="stp"><i>−</i>2<i>+</i></div></div>
<div class="r">Time Machine<div class="stp"><i>−</i>1<i>+</i></div></div>
<div class="btn">Found them all</div><div class="btn o">Find on BrickLink</div></div>`)}`);
