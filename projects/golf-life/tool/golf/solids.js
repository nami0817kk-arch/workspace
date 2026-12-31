// 建物（phys.js の SOLIDS）の点検。node tool/golf/solids.js（約30秒。2/4 のように付けると、4つに分けた2番目だけ）
// 道・グリーン・ティーに重なっていないか、四方から打ち込んだ球が中で止まらないか、屋根に落ちた球が降りてくるか
const fs = require('fs'), path = require('path');
new Function('arg', fs.readFileSync(path.join(__dirname, '../../assets/golf/phys.js'), 'utf8') + `
const [part, of] = (arg ?? '0/1').split('/').map(Number), T0 = Date.now(); let n = 0, bad = 0; const no = (...a) => { bad++; console.log(...a); };
HOLES.forEach((h, i) => {
  if (!(h.look.homes || h.barn || h.tower || h.castle) || i % of !== part % of) return; setHole(i); for (const o of SOLIDS) {
    n++; const r = hypot(o.w, o.d); for (let x = o.x - r; x <= o.x + r; x += 2) for (let f = o.f - r; f <= o.f + r; f += 2) if (inSolid(x, -9, f) && (/fair|green/.test(surf(x, f)) || nearTee(x, f) < 4)) { no(i, o.of, '重なる', surf(x, f)); x = 1e9; break; }
    for (let k = 0; k < 8; k++) { const a = k / 8 * 2 * PI, drop = k % 4 === 3, R = drop ? r * .3 : r + 9, s = { ...launch({ x: 0, f: 0, y: 0 }, a + PI, 6, .8, 1, 0, 0, [0, 0]) }; Object.assign(s, { x: o.x + sin(a) * R, f: o.f + cos(a) * R, t: 1 }); s.y = drop ? o.top + 8 : height(s.x, s.f) + 1.5; if (inSolid(s.x, s.y, s.f)) continue; s.vx = -sin(a) * (drop ? 4 : 30); s.vf = -cos(a) * (drop ? 4 : 30); s.vy = drop ? -12 : 2;
      for (let m = 0; m < 1200; m++) { const e = advance(s, 1 / 60, PINS[0]); if (ENDS.includes(e)) { if (inSolid(s.x, s.y, s.f, -.05)) no(i, o.of, '中で止まる'); break; } if (m === 1199) no(i, o.of, '終わらない'); } }
  }
});
console.log('建物', n, '、おかしな所', bad); if (bad || !n) process.exit(1);`)(process.argv[2]);
