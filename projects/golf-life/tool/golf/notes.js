// 攻略帳のメモを、コースの形から作る。node tool/golf/notes.js > lib/game/notes.dart。HOLES や LONG を変えたら作り直す
// 1ホールは [パー, 1打目, グリーンのまわり, グリーンの傾き]。数字の意味は text.dart の noteOf
const fs = require('fs'), path = require('path'), root = path.join(__dirname, '../..');
new Function(fs.readFileSync(root + '/assets/golf/phys.js', 'utf8') + `
// 池・砂・木を、あぶなさにする。[池, 砂, 木] の多さ
const look = (at, n) => { const c = [0, 0, 0]; for (let i = 0; i < n; i++) { const [x, f] = at(i), g = surf(x, f); if (g === 'water') c[0]++; else if (g === 'sand') c[1]++; else if (TREES.some(t => hypot(t.x - x, t.f - f) < 5)) c[2]++; } return c.map(v => v / n); };
const cost = c => c[0] * 3 + c[1] * 1.5 + c[2], kind = c => { const w = [c[0] * 3, c[1] * 1.5, c[2]]; return w.indexOf(max(...w)); };
const out = HOLES.map((_, i) => {
  setHole(i); const g = HOLE.green, a = HOLE.aim, from = PAR === 3 ? [0, 0] : road.reduce((m, p) => abs(hypot(p[0] - g.x, p[1] - g.f) - 110) < abs(hypot(m[0] - g.x, m[1] - g.f) - 110) ? p : m), dir = atan2(g.x - from[0], g.f - from[1]);
  let tee;
  if (PAR === 3) { const c = look(k => { const u = .35 + .6 * k / 59, d = hypot(g.x, g.f) - g.rf; return [sin(dir) * d * u, cos(dir) * d * u]; }, 60); tee = c[0] > .08 ? 0 : c[1] > .03 ? 1 : 2; }
  else { const to = atan2(...a), d = hypot(...a), side = s => look(k => { const u = d - 35 + 80 * (k % 9) / 8, w = s * (14 + 26 * floor(k / 9) / 7); return [sin(to) * u + cos(to) * w, cos(to) * u - sin(to) * w]; }, 72), L = side(-1), R = side(1), [l, r] = [cost(L), cost(R)];
    tee = max(l, r) < .12 ? 9 : min(l, r) > .6 * max(l, r) ? 10 : l > r ? 3 + kind(L) : 6 + kind(R); }
  // グリーンの外の4方向。0 奥・1 手前・2 右・3 左
  const rim = [0, PI, PI / 2, -PI / 2].map(q => look(k => { const t = dir + q + (k % 7 - 3) * .17, e = 1 / hypot(sin(t) / g.rx, cos(t) / g.rf) + 2 + 2.2 * floor(k / 7); return [g.x + sin(t) * e, g.f + cos(t) * e]; }, 42)), costs = rim.map(cost), bad = costs.indexOf(max(...costs)), good = [1, 2, 3, 0].reduce((m, k) => costs[k] < costs[m] ? k : m, 1);
  const near = costs[bad] < .08 ? -1 : bad * 100 + kind(rim[bad]) * 10 + good;
  // 下っていく向き。0 奥へ・1 手前へ・2 右へ・3 左へ・4 ほとんど平ら
  let u = 0, w = 0, n = 0; for (let x = -g.rx; x <= g.rx; x += 2) for (let f = -g.rf; f <= g.rf; f += 2) if ((x / g.rx) ** 2 + (f / g.rf) ** 2 < .8) { const [sx, sf] = slope(g.x + x, g.f + f); u += sx; w += sf; n++; }
  const back = -(u * sin(dir) + w * cos(dir)) / n, right = -(u * cos(dir) - w * sin(dir)) / n, tilt = hypot(back, right) < .012 ? 4 : abs(back) > abs(right) ? back > 0 ? 0 : 1 : right > 0 ? 2 : 3;
  return [PAR, tee, near, tilt];
});
console.log('// tool/golf/notes.js が作る。手で直さない\\n/// ホールごとの [パー, 1打目, グリーンのまわり, グリーンの傾き]。文は text.dart の notesOf\\nconst holeNotes = [\\n' + out.map(r => '  [' + r.join(', ') + '],').join('\\n') + '\\n];');`)();
