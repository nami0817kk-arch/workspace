// 攻め方ごとの成績。node bal.mjs [回数]
import { createRequire } from 'node:module'; const S = createRequire(import.meta.url)('./sim.js'), N = +process.argv[2] || 600;
const best = (r, w, k = 'near') => { r.fin = { who: w, kick: k }; };
const B = {
  '何もしない（おまかせ）': () => {},
  '全員で引き続ける': r => S.order(r, r.team.filter(m => m.id !== r.ace).map(m => m.id), 'pull'),
  '最初から2人で逃げる': r => { if (r.km === 0) S.order(r, ['iguchi', 'kusunoki'], 'go'); },
  '早瀬を守ってゴール勝負': r => { r.ace = 'hayase'; if (r.km > 33) { S.order(r, ['iguchi', 'kusunoki', 'ashida'], S.left(r) < 3 ? 'pull' : 'guard'); } best(r, 'hayase'); },
  '最後の峠で引いて三枝を発射': r => { if (r.km >= 31.5 && r.km < 33) S.order(r, ['asahina', 'kijima', 'togawa'], 'pull'); if (r.km === 33) S.order(r, ['ace'], 'go'); if (r.km === 33.25) { S.order(r, ['asahina', 'kijima', 'togawa'], 'auto'); } best(r, 'ace', 'far'); },
  'おとりを出して最後に三枝': r => { if (r.km === 24) S.order(r, ['togawa', 'iguchi'], 'go'); if (r.km === 34) S.order(r, ['ace'], 'go'); best(r, 'ace', 'far'); },
  '横風で割って早瀬': r => { r.ace = 'hayase'; if (r.km === 7) S.order(r, ['iguchi', 'kusunoki', 'ashida', 'ace'], 'pull'); if (r.km === 13) S.order(r, ['iguchi', 'kusunoki', 'ashida', 'ace'], 'auto'); if (S.left(r) === 3) S.order(r, ['kusunoki', 'ashida', 'togawa'], 'pull'); best(r, 'hayase'); },
  '下りから2人で逃げ切る': r => { if (r.km === 20) S.order(r, ['togawa', 'iguchi', 'ashida'], 'go'); best(r, 'togawa', 'far'); },
  '峠で速く引いて削る': r => { const k = S.zone(r).ab === 'climb'; S.order(r, ['asahina', 'kijima'], k ? 'pull' : 'rest'); best(r, 'ace', 'far'); },
  'でたらめ': r => { if (r.rng() < .12) S.order(r, [r.team[Math.floor(r.rng() * 8)].id], ['pull', 'go', 'guard', 'rest'][Math.floor(r.rng() * 4)]); },
};
for (const [n, f] of Object.entries(B)) {
  let w = 0, p = 0, a = 0, plays = {}, legs = 0;
  for (let i = 0; i < N; i++) { const r = S.start(S.seed(i * 7919 + 13)); while (!r.over) { f(r); S.step(r); } const o = S.finish(r); w += o.rank === 1; p += o.rank <= 3; a += o.rank; legs += S.by(r, r.ace).legs; for (const k in r.plays) plays[k] = (plays[k] || 0) + 1; }
  console.log(n.padEnd(16, '　'), '優勝', (w / N * 100).toFixed(0) + '%', '3位以内', (p / N * 100).toFixed(0) + '%', '平均', (a / N).toFixed(1), 'エースの脚', (legs / N).toFixed(0), JSON.stringify(Object.fromEntries(Object.entries(plays).map(([k, v]) => [k, +(v / N).toFixed(2)]))));
}
