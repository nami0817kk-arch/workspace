// 自由に指示を出す試合の見本。計算だけ（画面は index.html）。0.25km ずつ進む。x=集団との秒差（＋前・−後ろ）
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Sim = make(); })(this, function () {
  'use strict';
  const STEP = .25, clamp = (x, a, b) => Math.max(a, Math.min(b, x)), sum = l => l.reduce((a, x) => a + x, 0);
  const COURSE = [
    { n: '川沿いの道', km: 7, ab: 'flat', kind: 'river' }, { n: '横風の田んぼ', km: 6, ab: 'flat', kind: 'paddy', wind: 1 }, { n: '1つ目の峠', km: 7, ab: 'climb', kind: 'forest' },
    { n: '長い下り', km: 6, ab: 'tech', kind: 'down' }, { n: '町の中', km: 5, ab: 'flat', kind: 'town' }, { n: '最後の峠', km: 5, ab: 'climb', kind: 'forest' }, { n: 'ゴール前', km: 4, ab: 'flat', kind: 'last' }];
  const LEN = sum(COURSE.map(z => z.km)), zoneAt = km => { let a = 0; for (const z of COURSE) { a += z.km; if (km < a) return z; } return COURSE.at(-1); };
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: 'スタミナ', rec: '回復力', tech: '下り' };
  const ORDER = { pull: '引く', go: '飛び出す', guard: '守る', rest: '休む' };
  const man = (id, call, g, ...v) => ({ id, call, g, a: Object.fromEntries(Object.keys(AB).map((k, i) => [k, v[i]])) });
  const TEAM = [man('ace', '三枝', 3, 74, 58, 52, 66, 60, 56), man('hayase', '早瀬', 2, 48, 66, 76, 54, 56, 60), man('asahina', '朝比奈', 1, 70, 56, 50, 60, 64, 52), man('iguchi', '井口', 3, 56, 66, 44, 74, 60, 62),
    man('kusunoki', '楠', 2, 48, 74, 58, 68, 54, 52), man('togawa', '戸川', 2, 60, 58, 48, 60, 62, 72), man('kijima', '木島', 1, 66, 52, 50, 60, 58, 50), man('ashida', '芦田', 2, 54, 64, 62, 58, 58, 64)];
  const FOE = { // 相手5校。t=森下の見立て
    北稜: { style: 'climb', call: '桐生', climb: 80, flat: 62, sprint: 60, tech: 58, t: '登りで飛び出す' }, 港南: { style: 'sit', call: '瀬尾', climb: 62, flat: 66, sprint: 82, tech: 62, t: 'ゴール前まで待つ' },
    霧ヶ峰: { style: 'grind', call: '大庭', climb: 70, flat: 74, sprint: 62, tech: 56, t: '速く引いて、全員を疲れさせる' }, 鳴瀬川: { style: 'down', call: '甲斐', climb: 66, flat: 64, sprint: 66, tech: 80, t: '下りで離す' }, 東岬: { style: 'away', call: '三好', climb: 62, flat: 76, sprint: 60, tech: 64, t: '早くから逃げる' } };
  const REST = ['石花', '大根田', '桂木', '日吉原', '南天', '沢渡'];

  function start(rng, ace = 'ace') {
    const form = () => rng() * 8 - 4;
    return { rng, km: 0, ace, team: TEAM.map(m => ({ ...m, legs: 100, x: 0, order: 'rest', mine: false })), foe: Object.entries(FOE).map(([n, f]) => ({ n, ...f, form: form(), legs: 100, men: 3, x: 0, act: 'sit', next: '', wait: 0 })),
      rest: REST.map(n => ({ n, x: 0, p: 54 + rng() * 8 })), pace: 0, hot: 0, log: [], plays: {}, seen: {}, fin: null, over: false };
  }
  const by = (r, id) => r.team.find(m => m.id === id), left = r => LEN - r.km, zone = r => zoneAt(r.km), live = m => m.legs > 0 && !m.out;
  const front = r => [...r.team.filter(m => m.x > 0 && !m.out), ...r.foe.filter(q => q.x > 0)].sort((a, b) => b.x - a.x);
  const say = (r, k, t, who) => r.log.push({ k, t, who, km: r.km });
  /* 指示。飛び出した人は x>0 の間 go のまま。集団に戻ると休む */
  function order(r, ids, k) { for (const id of ids) { const m = by(r, id); if (!m || m.out) continue; if (k === 'auto') { m.mine = false; continue; } m.mine = true; m.order = k; } }
  /* 森下の作戦：監督の指示がない人だけを動かす */
  function auto(r) {
    const free = r.team.filter(m => !m.mine && !m.out && m.id !== r.ace), a = by(r, r.ace), ab = zone(r).ab, L = front(r).find(e => !e.id), can = l => l.filter(m => m.x === 0 && m.legs > 12), g0 = r.team.filter(m => m.mine && m.order === 'guard' && m.x === a.x).length;
    if (!a.mine) a.order = a.x > 0 ? 'go' : 'rest';
    for (const m of free) m.order = m.x > 0 ? 'go' : 'rest';
    const chase = L && L.x > left(r) * 2 + 8 && a.x <= 0 && !r.team.some(m => m.x > 0), want = chase ? 2 : left(r) < 3 ? 2 : 0;
    can(free).sort((p, q) => q.a[ab] + q.legs * .5 - p.a[ab] - p.legs * .5).slice(0, want).forEach(m => { m.order = 'pull'; });
    free.filter(m => m.order === 'rest' && m.legs > 12 && (m.x === 0 || a.x < 0)).sort((p, q) => q.a.stam + q.legs - p.a.stam - p.legs).slice(0, Math.max(0, 2 - g0)).forEach(m => { m.order = 'guard'; });
  }
  const LIKE = { climb: (z, l) => z.ab === 'climb' && l < 27 ? .4 : 0, away: (z, l) => z.ab === 'flat' && l > 9 ? .3 : 0, down: z => z.ab === 'tech' ? .4 : 0, grind: z => z.ab === 'climb' || z.wind ? .4 : .1, sit: () => 0 };
  /* 相手の動き。動く1km前に、森下が必ず知らせる（知らせた学校は必ず動く） */
  function foes(r) {
    const z = zone(r), l = left(r), L = front(r)[0];
    for (const q of r.foe) {
      if (q.x < 0) { q.act = 'back'; continue; } if (q.act === 'go') continue;
      if (q.next && --q.wait <= 0) { q.act = q.next; q.next = ''; q.for = 12; if (q.act === 'go') { q.x = 2; say(r, 'foe', q.n + 'の' + q.call + 'が、飛び出した！', q.n); } else say(r, 'foe', q.n + 'が、先頭で速く引き始めた。', q.n); continue; }
      if (q.act === 'pull' && --q.for > 0) continue; q.act = 'sit';
      if (!q.next && r.km > 1 && l > 3 && q.legs > 42 && r.rng() < LIKE[q.style](z, l) * STEP) { q.next = q.style === 'grind' ? 'pull' : 'go'; q.wait = 4; say(r, 'read', '「' + q.n + 'が、' + (q.next === 'pull' ? '速く引く' : '飛び出す') + '準備をしています」', q.n); }
      if (!q.next && L && L.n !== q.n && L.x > l * (q.style === 'sit' ? 1.5 : 2.1) + 6 && q.legs > 25 && !(q.bait > 5 && r.team.some(m => m.x > 0 && m.id === r.ace))) q.act = 'chase';
    }
  }
  const play = (r, k, t, who) => { r.plays[k] = (r.plays[k] || 0) + 1; say(r, 'play', t, who); };
  /* いま指示すると、1kmでどれだけ脚が減るか。画面に出す数字も、進める計算もこれを使う */
  function cost(r, m, k = m.order) {
    const z = zone(r), up = z.ab === 'climb', dn = z.ab === 'tech', t = up ? 1.25 : dn ? .55 : 1, st = 62 / m.a.stam, more = m.order === k ? 0 : 1;
    if (m.x > 0) { const n = front(r).filter(e => Math.abs(e.x - m.x) < 6).length; return k === 'go' || k === 'pull' ? [0, 4.3, 3.1, 2.5, 2.2][clamp(n, 1, 4)] * t * st : 1.2 * t * st; }
    if (k === 'go') return 4.3 * t * st;
    if (k === 'pull') return [3.9, 3.9, 2.7, 2.15, 1.85][Math.min(4, r.team.filter(x => x.order === 'pull' && x.x === 0).length + more)] * t * st;
    let c = (up ? 1.25 : dn ? .1 : .75) + r.pace * (up ? .32 : .15); if (k === 'guard') return (c + .75 * t) * st;
    if (m.id === r.ace) { const g = r.team.filter(x => x.order === 'guard' && x.x === m.x && live(x)).length; c += [.95, .4, .05, -.1][Math.min(3, g)] * t; }
    if (!up && r.pace < 1.4) c -= .28 * m.a.rec / 60; return c * (c > 0 ? st : 1);
  }
  function step(r) {
    if (r.over) return; const z = zone(r), up = z.ab === 'climb', a = by(r, r.ace); foes(r); auto(r);
    const inn = r.team.filter(m => m.x === 0 && live(m)), pull = inn.filter(m => m.order === 'pull').sort((p, q) => q.a[z.ab] - p.a[z.ab]), ours = sum(pull.map((m, i) => 1.7 * m.a[z.ab] / 60 * [1, .7, .5, .35, .2, .1, .1, .1][i]));
    const work = r.foe.filter(q => q.x === 0 && (q.act === 'pull' || q.act === 'chase')); r.pace = Math.min(6.5, ours + sum(work.map((q, i) => (q.act === 'pull' ? 1.5 : 1.7) * [1, .8, .5, .3, .2][i])) + (front(r)[0] ? clamp((front(r)[0].x - left(r) * 1.3 - 4) / 7, 0, 2.6) : 0)); // 逃げが大きくなると、残りの6校も追う
    r.hot = pull.length > 1 ? r.hot + 1 : 0;
    /* 飛び出す */
    for (const m of inn) if (m.order === 'go') { const lit = r.hot > 2 && up, mate = r.team.find(x => x.x > 0 && x !== m); m.x = lit ? 3.5 : 2; if (lit) { play(r, 'launch', '発射！　仲間が引いて、' + m.call + 'を前へ放した。', m.id); r.hot = 0; } else say(r, 'us', m.call + 'が、集団から飛び出した。', m.id); if (mate && mate.x < 14) { m.x = Math.max(m.x, mate.x - 3); play(r, 'join', '前で待っていた' + mate.call + 'に、' + m.call + 'が追いつく。', m.id); } }
    /* 脚 */
    const spent = r.team.map(m => m.out ? 0 : cost(r, m)), F = front(r);
    r.team.forEach((m, i) => { if (m.out) return; m.legs = clamp(m.legs - spent[i] * STEP, 0, 100); if (!m.legs && !m.dead) { m.dead = 1; m.order = 'rest'; say(r, 'bad', m.call + 'が、脚を使い切った。', m.id); } });
    const bait = r.team.filter(m => m.x > 0 && m.id !== r.ace), baited = a.x === 0 && bait.length > 0;
    for (const q of r.foe) { let c = q.x > 0 ? [0, 3.9, 3, 2.5, 2.3][clamp(F.filter(e => Math.abs(e.x - q.x) < 6).length, 1, 4)] : ((up ? 1.2 : .55) + (up ? r.pace * .42 : (r.pace - ours * .5) * .13)); if (q.act === 'pull') c += .55; if (q.act === 'chase') { c += baited ? 2.4 : 1; q.men = Math.max(0, q.men - .22 * STEP * (baited ? 1.5 : 1)); } if (q.men < 1 && q.x === 0) c += .5; else q.men = Math.max(0, q.men - r.pace * .014 * STEP); q.legs = clamp(q.legs - c * (z.ab === 'tech' ? .5 : 1) * STEP, 0, 100); if (baited && q.act === 'chase') { q.bait = (q.bait || 0) + 1; if (q.bait === 6) play(r, 'bait', 'おとり成功！　' + q.n + 'が追って、脚を使っている。', bait[0].id); } }
    /* 前の人と集団の差 */
    for (const e of F) { const n = F.filter(x => Math.abs(x.x - e.x) < 6).length, A = e.id ? e.a[z.ab] : e[z.ab] + e.form, on = !e.id || e.order === 'go' || e.order === 'pull'; const v = ((e.id ? 3.45 : 2.8) + (A - 60) * .075 + (Math.min(n, 4) - 1) * .75) * (e.legs < 14 ? .35 : 1) * (on ? 1 : -.6) - (e.legs <= 0 ? 4 : 0); e.x += (v - r.pace) * STEP; if (n > 1 && e.id && F.some(x => x.id && x !== e && Math.abs(x.x - e.x) < 6) && !r.seen.duo) { r.seen.duo = 1; play(r, 'duo', '2人で交代しながら逃げる。1人より、脚が減りにくい。', e.id); } if (e.x <= 0) { e.x = 0; if (e.id) { e.order = 'rest'; e.mine = false; say(r, on ? 'bad' : 'us', e.call + (on ? 'が、集団につかまった。' : 'が、集団へ戻った。'), e.id); } else { e.act = 'sit'; say(r, 'foe', e.n + 'の' + e.call + 'を、つかまえた。', e.n); } } }
    /* 横風で、斜めの列を組む */
    if (z.wind && pull.length > 2 && Math.round(r.km / STEP) % 4 === 0) { const q = r.foe.filter(q => q.x === 0).sort((p, s) => p.flat + p.legs * .2 - s.flat - s.legs * .2)[0]; if (q && r.rng() < .55) { q.x = -14; q.act = 'back'; q.legs = Math.max(0, q.legs - 14); q.men = Math.max(0, q.men - 1); play(r, 'fan', '斜めの列！　風に弱い' + q.n + 'が、後ろへ切れた。', pull[0].id); } const o = r.rest.find(o => o.x === 0); if (o) o.x = -12; }
    /* 遅れと、戻り */
    const bar = 54 + r.pace * 5, slip = (A, legs) => A + legs * .22 - bar;
    for (const m of r.team) { if (m.out) continue; const near = m.id === r.ace ? Math.min(3, r.team.filter(g => g.order === 'guard' && g.x === m.x && live(g)).length) : 0, s = slip(m.a.climb, m.legs) + near * 3 + (m.order === 'pull' ? 5 : 0); if (m.x === 0 && up && s < 0) { m.x = -1; if (!m.low) { m.low = 1; say(r, 'bad', m.call + 'が、登りで遅れた。', m.id); } } else if (m.x < 0) { const help = m.id === r.ace ? r.team.filter(g => g.order === 'guard' && !g.out && g.x === m.x && g !== m).length : 0; m.x += (up ? s * .12 : m.legs ? 2.6 - r.pace + help * .9 : -1.5) * STEP; if (m.x >= 0) { m.x = 0; if (m.far) say(r, 'us', m.call + 'が、集団に戻った。', m.id); m.far = 0; } if (m.x < -6) m.far = 1; if (m.x < -75) { m.out = 1; m.order = 'rest'; } } }
    if (a.x < 0) for (const m of r.team) if (m.order === 'guard' && m.x <= 0 && !m.out) m.x = a.x; // エースが遅れたら、守る人は迎えに行く
    for (const q of r.foe) { const s = slip(q.climb + q.form, q.legs) + 2; if (q.x === 0 && up && s < 0) { q.x = -1; if (!q.low) say(r, 'foe', q.n + 'が、速さについていけない。', q.n); q.low = 1; } else if (q.x < 0) { q.x = Math.min(0, q.x + (up ? s * .12 : 2.2 - r.pace) * STEP); if (q.x === 0) q.act = 'sit'; } }
    for (const o of r.rest) { if (up && o.x === 0 && o.p + 100 * .1 < bar + r.km * .12) o.x = -1; if (o.x < 0) o.x += (up ? -3 : 1.2 - r.pace) * STEP; if (o.x > 0) o.x = 0; }
    r.km += STEP; if (r.km >= LEN) r.over = true;
  }
  /* ゴール。fin={ who 勝負する人, kick: 'far'|'mid'|'near' 踏み切る場所 } */
  const KICK = { far: { n: '残り1kmから', ab: 'stam' }, mid: { n: '残り500mから', ab: 'flat' }, near: { n: '残り200mから', ab: 'sprint' } };
  function finish(r) {
    const f = r.fin || { who: r.ace, kick: 'near' }, lead = Math.min(3, r.team.filter(m => m.order === 'pull' && m.legs > 0 && Math.abs(m.x - by(r, f.who).x) < 4 && m.id !== f.who).length), noise = () => r.rng() * 3 - 1.5;
    const us = r.team.filter(m => !m.out).map(m => { const me = m.id === f.who; return { us: 1, id: m.id, n: m.call, s: m.x + (me ? (m.a[KICK[f.kick].ab] - 60) * .16 + (f.kick === 'far' ? (m.legs - 45) * .14 : f.kick === 'mid' ? (m.legs - 30) * .09 : m.legs * .035) + lead * (f.kick === 'near' ? 1.3 : .9) + .3 : (m.a.sprint - 60) * .06 + m.legs * .03 - 3) + noise() }; });
    const them = r.foe.map(q => ({ n: q.n, call: q.call, s: q.x + (Math.max(q.sprint, q.flat - 4) + q.form - 60) * .15 + q.legs * .055 + Math.min(3, q.men) * .7 + noise() })), rest = r.rest.map(o => ({ n: o.n, s: o.x - 2.5 + noise() }));
    const all = [...us, ...them, ...rest].sort((p, q) => q.s - p.s), top = all.find(e => e.us), order = all.filter(e => !e.us || e === top); return { list: order.map(e => ({ ...e, gap: order[0].s - e.s })), rank: order.indexOf(top) + 1, of: order.length, hero: top.id, lead, fin: f };
  }
  /* 種つきの乱数 */
  const seed = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  return { STEP, LEN, COURSE, AB, ORDER, TEAM, FOE, KICK, start, order, step, finish, cost, zone, left, front, by, seed };
});
