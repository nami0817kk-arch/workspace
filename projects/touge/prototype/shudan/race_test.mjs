// node --test prototype/shudan/race_test.mjs　　BAL=1 で遊び方ごとの成績が出る
import { test } from 'node:test'; import assert from 'node:assert'; import { createRequire } from 'node:module';
const C = createRequire(import.meta.url)('./race.js'), gen = n => { let x = n * 7919 + 1; for (let i = 0; i < 9; i++) x = x * 16807 % 2147483647; return () => ((x = x * 16807 % 2147483647) - 1) / 2147483646; }, any = (g, l) => l[Math.floor(g() * l.length)];
/* 考える人：追ってくれる学校がいれば待つ、いなければ組む。平地は休み、登りは引く。脚の少ない人は使わない */
function think(r, l) {
  const by = k => l.find(o => o.k === k), a = C.sec(r).ab, rep = C.report(r), hunts = rep.lv > 0 && rep.l.some(n => r.plan[n] === 'chase'), gap = Math.max(0, ...C.front(r).map(n => r.sch[n].x));
  if (C.front(r).length && !C.ahead(r).length) return hunts || gap < 9 ? by('wait') : by('ally') || by('chase') || by('wait'); if (C.ahead(r).length) return by('ally') || by('wait'); return a === 'climb' ? by('pull') || by('wait') : r.i === 1 || r.i === 4 ? by('send') || by('wait') : by('wait');
}
export function play(seed, how) {
  const g = gen(seed), r = C.start(g), log = []; while (!r.step) {
    C.wake(r); const S = C.spells(r); let o; for (const x of S.filter(x => x.free)) if (how === 'rough' ? g() < .3 : how === 'think' && x.id !== 'shield') { if (C.spells(r).some(y => y.id === x.id)) log.push(C.cast(r, x.id)); }
    const l = C.options(r); assert(l.length && l.length < 4); for (const x of l) assert(x.n && x.t && !/undefined/.test(x.n + x.t)); const big = C.spells(r).find(x => !x.free && x.id === 'summit'); if (big && (how === 'think' || how === 'rough' && g() < .4)) o = { k: 'summit', who: 'ace', spell: 'summit' };
    else o = how === 'think' ? think(r, l) : how === 'rough' ? { ...any(g, l) } : l.find(x => x.k === how) || l[0]; if (how === 'rough' && o.men?.length && o.k !== 'wait' && !o.spell) o.who = any(g, o.men);
    log.push(...C.run(r, o)); for (const k in r.men) { const m = r.men[k]; assert(Number.isFinite(m.x) && m.legs >= 0 && m.legs <= 100, k); } for (const n in r.sch) assert(Number.isFinite(r.sch[n].x), n);
  }
  while (r.step < 4) { const l = C.cards(r); assert(l.length, '最後に出る人がいない'); const h = r.hero && r.men[r.hero]; C.final(r, how === 'think' ? r.step === 1 ? l[0] : r.step === 2 ? l.find(c => c.k === (h.legs > 70 && C.A(r.hero, 'climb') > 65 ? 'go' : 'tail')) || l[0] : l.find(c => c.k === (r.tail ? 'jump' : h.legs > r.sch[r.duel[0]?.n]?.legs ? 'side' : 'kick')) : any(g, l)); }
  return { r, log };
}
test('最後まで走れて、順位が1〜12位に収まる', () => { for (const how of ['think', 'rough', 'wait', 'pull', 'send']) for (let i = 1; i <= 300; i++) { const { r } = play(i, how); assert(r.out.rank >= 1 && r.out.rank <= 12); } });
test('考えて選ぶ人が、いつも同じ指示やでたらめより上に入る', () => { const m = h => { let s = 0; for (let i = 1; i <= 600; i++) s += play(i, h).r.out.rank; return s / 600; }, t = m('think'); for (const h of ['rough', 'wait', 'pull', 'send']) assert(m(h) > t + .4, h + ' ' + m(h).toFixed(2) + ' ' + t.toFixed(2)); });
test('相手も脚を使う：前を引いた学校は減り、だれかの追いかけで逃げがつかまる', () => { let got = 0, back = 0, fell = 0; for (let i = 1; i <= 300; i++) { const { log } = play(i, 'think'); got += log.some(e => e.t === 'got' && !e.by.includes('うち') && e.by.length); back += log.some(e => e.t === 'back'); fell += log.some(e => e.t === 'fell'); } assert(got > 60, 'ほかの学校が追ってつかまえた ' + got); assert(fell > 60 && back > 20, '遅れた ' + fell + ' 戻った ' + back); });
if (process.env.BAL) for (const how of ['think', 'rough', 'wait', 'pull', 'send']) { const N = 1000, c = {}, h = {}, f = {}; let s = 0; for (let i = 1; i <= N; i++) { const { r, log } = play(i, how), n = r.out.rank; s += n; c[n] = (c[n] || 0) + 1; h[r.out.hero] = (h[r.out.hero] || 0) + 1; for (const e of log) f[e.t] = (f[e.t] || 0) + 1; for (const x of r.out.order.slice(0, 1)) f['勝' + x] = (f['勝' + x] || 0) + 1; } console.log(how, '平均', (s / N).toFixed(2), '1位', ((c[1] || 0) / N).toFixed(2), '4位内', ([1, 2, 3, 4].reduce((a, x) => a + (c[x] || 0), 0) / N).toFixed(2), JSON.stringify(h), JSON.stringify(Object.fromEntries(Object.entries(f).map(([k, v]) => [k, +(v / N).toFixed(2)])))); }
