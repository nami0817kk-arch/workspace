// 自由に指示を出すレースの決まり。画面は ui.js、組み立ては core.js の start()。仕様は docs/race-jiyuu.md
//   どの大会も LEN=40 の道のりとして、STEP ずつ進める（画面に出す km は、大会の長さに直す）。区間 beats のあとに、最後の LAST=5
//   r.men[部員]={legs 脚, x, order 指示, mine 監督の指示か} r.sch[主役の6校]={legs, x, ab, style, men 守る人, act} r.rest=残りの学校[{n, c, x}]
//   x=集団との秒差（0=集団の中、＋=前、−=後ろ）。A(k, 力, 指示)=その場面の力 cost(k, 力, 指示)=脚の減りの倍率（どちらも core.js）
//   起きた事は r.feed に並ぶ（画面が順に見せる）。結果に残す事は r.log
(function (root, make) { if (typeof module === 'object') module.exports = make(); else root.Pack = make(); })(this, function () {
  'use strict';
  const LEN = 40, STEP = .25, LAST = 5, MAX = 3, clamp = (x, a = 0, b = 100) => Math.max(a, Math.min(b, x)), sum = l => l.reduce((a, x) => a + x, 0);
  const ORDER = { pull: '引く', go: '飛び出す', guard: '守る', rest: '休む' }, HOW = { pull: 'pull', go: 'send', guard: 'guard', rest: 'wait' };
  const ids = r => r.ids, rivals = r => r.six, live = r => ids(r).filter(k => r.men[k].legs > 0 && !r.men[k].out), left = r => LEN - r.km, span = r => (LEN - LAST) / r.beats.length;
  const zone = r => r.beats[r.i] || { ti: r.goal, ab: r.end, last: 1 }, inn = r => live(r).filter(k => r.men[k].x === 0), late = r => ids(r).filter(k => r.men[k].x < 0 && !r.men[k].out);
  /* 前にいる人。{ id 部員 か n 学校, x } を、前から順に */
  const front = r => { const l = []; for (const k of r.ids) { const m = r.men[k]; if (m.x > 0 && !m.out) l.push({ id: k, x: m.x }); } for (const n of r.six) if (r.sch[n].x > 0) l.push({ n, x: r.sch[n].x }); return l.length > 1 ? l.sort((a, b) => b.x - a.x) : l; };
  const say = (r, k, t, who, more) => r.feed.push({ k, t, who, ...more }), note = (r, t) => r.log.push([zone(r).ti, t.replace(/！$/, '')]);
  const play = (r, k, t, who, mate) => { r.plays[k] = (r.plays[k] || 0) + 1; say(r, 'play', t, who, { id: k, mate }); note(r, t); };
  /* 部員の力は、幅を SPAN 倍にちぢめて、6校と同じ目盛り（平均62）にそろえる。8人の力を束ねるぶん、1人ずつの差は小さくてよい */
  const SPAN = 1.2, BASE = 54, memo = (r, k, a, how) => { const m = (r.memo[k] ??= {})[a] ??= {}; return m[how] ??= { p: 62 + (r.A(k, a, how) - BASE) * SPAN, c: r.cost(k, a, how) }; }, force = (r, k, a, how) => memo(r, k, a, how).p, ease = (r, k, a, how) => memo(r, k, a, how).c; // memo=区間ごとに1度だけ計算する
  /* 必殺で続いている効き目。z=いつまでか（区間の番号） */
  const on = (r, id) => r.on[id] && r.i <= r.on[id].z ? r.on[id].who : '', A = (r, k, a, how) => force(r, k, a, how) + (on(r, 'cry') ? r.on.cry.n : 0) - (r.men[k].weak === r.i ? 9 : 0);
  /* 速さ。計算の中の力と pace を、そのまま km/h の目盛りに直す（飾りの数字ではない）。[その道の元の速さ, 力いくつで pace 1 か, pace 1 で何 km/h か]
     limitP=その人がついていける集団の速さ。登りは力＋脚（下の slip と同じ式）、ほかは力だけ（こえると脚が余分に減る） */
  const ROAD = { climb: [14, 5, .9], flat: [36, 2.5, .6], sprint: [38, 2.5, .6], stam: [34, 2.5, .6], rec: [34, 2.5, .6], read: [36, 2.5, .6], tech: [50, 2.5, .6] };
  const limitP = (ab, P, legs) => ab === 'climb' ? (P + legs * .22 - 50) / 5 : (P - 40) / 2.5, kmh = (r, p) => { const [v, d, c] = ROAD[zone(r).ab]; return v + c * (p + (r.mid || 0) * SPAN / d); };
  const speedOf = (ab, v) => { const [a, , c] = ROAD[ab]; return a + c * limitP(ab, 62 + (v - BASE) * SPAN, 100); }, gainV = (ab, n) => ROAD[ab][2] * SPAN * n / ROAD[ab][1]; // 元気な時の限界と、力が n 伸びた時の速さの伸び
  const limit = (r, k) => { const ab = zone(r).ab, m = r.men[k]; return kmh(r, limitP(ab, A(r, k, ab, HOW[m.order]) + (ab === 'climb' && k === r.ace ? Math.min(3, guards(r).length) * 3 : 0), m.legs)); };
  const limitN = (r, n) => { const ab = zone(r).ab, q = r.sch[n]; return kmh(r, limitP(ab, q.ab[ab] + (ab === 'climb' ? 2 : 0), q.legs)); }; // 相手の学校の限界。登りで集団がこれより速いと、遅れる（move の終わりの式と同じ）
  const speed = (r, k) => kmh(r, r.pace + (k ? clamp((r.men[k] || r.sch[k]).v || 0, -6, 6) : 0)); // k は部員か学校。無ければ集団。前や後ろの人は、差の広がり方のぶん速い・遅い
  /* 1分の回転数。脚が減るほど、限界をこえるほど落ちる */
  const rpm = (r, k) => { const m = r.men[k]; return Math.round({ climb: 78, tech: 72, sprint: 98 }[zone(r).ab] || 92) - Math.round(Math.max(0, 60 - m.legs) * .4 + clamp((speed(r, k) - limit(r, k)) * 3, 0, 12)) + (['pull', 'go'].includes(m.order) ? 5 : 0); };
  function enter(r) { Object.assign(r, { ids: Object.keys(r.men), six: Object.keys(r.sch), km: 0, i: 0, train: [], ace: r.line.ace || Object.keys(r.men)[0], pace: 0, hot: 0, feed: [], plays: {}, on: {}, memo: {}, dry: null, fin: null, dash: null, told: null, over: false, bare: 0, z0: -1 }); for (const k in r.men) Object.assign(r.men[k], { order: 'rest', mine: false }); for (const n in r.sch) Object.assign(r.sch[n], { act: 'sit', next: '', wait: 0, wear: 0 }); for (const o of r.rest) o.x = 0; }

  /* ---------- 指示 ---------- */
  /* いま出しても効き目が無い指示は、そのわけを返す（出せない） */
  const cant = (r, k, o) => { const m = r.men[k], a = r.men[r.ace]; return o === 'go' && m.x < 0 ? '戻ってから' : o !== 'guard' ? '' : k === r.ace ? 'エース本人' : a.x > Math.max(0, m.x) ? 'エースは前' : m.x < Math.min(0, a.x - 3) ? 'エースより後ろ' : ''; };
  /* 変えるまで続く。auto=森下にまかせる。必殺で止まっている間は変えられない */
  function order(r, l, k) { if (on(r, 'calm') || r.dash) return; for (const id of l) { const m = r.men[id]; if (!m || m.out || cant(r, id, k) || on(r, 'engine') === id) continue; m.mine = k !== 'auto'; if (m.mine) m.order = k; } }
  function setAce(r, k) { const m = r.men[k]; if (!m || m.out || r.dash) return; r.ace = k; if (m.order === 'guard') m.order = 'rest'; m.mine = false; }
  /* 森下の作戦：監督の指示がない人だけを動かす。布陣で選んだ作戦 r.scheme で、使いどころが少し変わる */
  function auto(r) {
    const M = r.men, z = zone(r), l = left(r), a = M[r.ace], L = front(r).find(e => e.n), free = live(r).filter(k => !M[k].mine && k !== r.ace), ok = f => free.filter(k => M[k].x === 0 && M[k].legs > 12 && M[k].order === 'rest').sort((p, q) => f(q) - f(p)), out = ids(r).some(k => M[k].x > 0);
    if (!a.mine) a.order = a.x > 0 ? 'go' : 'rest'; for (const k of free) M[k].order = M[k].x > 0 ? 'go' : M[k].x < -2 && M[k].legs > 35 && z.ab !== 'climb' ? 'pull' : 'rest'; /* 遅れて、脚が残っている人は追う */ if (on(r, 'calm')) return;
    const chase = L && L.x > l * 2 + 6 && a.x <= 0 && !out && !rivals(r).some(n => r.sch[n].act === 'chase'), up = r.scheme === 'climb' && z.ab === 'climb' && l < 14 && l > 2, want = out || a.x < 0 ? 0 : chase || l < 3 ? 2 : up ? 1 : 0;
    if (r.scheme === 'away' && !out && l < 17 && l > 12) { const k = ok(k => A(r, k, 'flat', 'send') + M[k].legs * .4)[0]; if (k && M[k].legs > 45) M[k].order = 'go'; }
    ok(k => A(r, k, z.ab, 'pull') + M[k].legs * .5 - (r.slot[k] === 'lead' && l > 3 ? 30 : 0)).slice(0, want).forEach(k => { M[k].order = 'pull'; });
    const g0 = live(r).filter(k => M[k].mine && M[k].order === 'guard' && M[k].x === a.x).length; if (a.x > 0) return;
    ok(k => A(r, k, 'stam') + M[k].legs - (r.slot[k] === 'lead' ? 20 : 0)).slice(0, Math.max(0, 3 - g0)).forEach(k => { M[k].order = 'guard'; });
  }

  /* ---------- 相手の6校 ---------- */
  /* 性格 style ごとの、動きたくなる場面（1kmあたり） */
  const LIKE = { climb: (z, l) => z.ab === 'climb' && l < 27 ? .4 : 0, away: (z, l) => z.ab !== 'climb' && l > 9 ? .25 : 0, down: (z, l) => z.ab === 'tech' ? .6 : l < 20 ? .12 : 0, grind: z => z.ab === 'climb' || z.wind ? .4 : .1, tail: (z, l) => l < 11 ? .2 : 0, sit: () => 0 };
  /* いちばん読める部員。段 lv が高いほど、相手の動きを早く知らせる */
  function reader(r) { const l = live(r).filter(k => r.men[k].x >= 0 && !r.men[k].blind), k = l.reduce((a, k) => !a || r.A(k, 'read') > r.A(a, 'read') ? k : a, ''), v = k ? r.A(k, 'read') : 0; return { k: k || 'mori', lv: on(r, 'sight') ? 3 : v >= 47 ? 2 : v >= 38 ? 1 : 0 }; }
  /* 相手は、動く前に必ず知らせる（知らせた学校は必ず動く。必殺で止めた時だけ別） */
  function foes(r) {
    const z = zone(r), l = left(r), L = front(r)[0];
    for (const n of rivals(r)) {
      const q = r.sch[n]; if (q.x < 0) { q.act = 'back'; q.next = ''; continue; } if (q.act === 'go') continue;
      if (q.next && --q.wait <= 0) { q.act = q.next; q.next = ''; q.for = 12; if (q.act === 'go') { q.x = 2; say(r, 'foe', r.S(n) + 'が、飛び出した！', n, { hit: 1 }); note(r, r.S(n) + 'が、飛び出した'); } else say(r, 'foe', n + 'が、先頭で速く引き始めた。', n); continue; }
      if (q.act === 'pull' && --q.for > 0) continue; q.act = 'sit';
      if (!q.next && r.km > 1 && l > 3 && q.legs > 42 && r.g() < LIKE[q.style](z, l) * STEP * (r.marked && L?.id ? 1.5 : 1)) { const R = reader(r); q.next = q.style === 'grind' ? 'pull' : 'go'; q.wait = [2, 4, 7, 12][R.lv]; say(r, 'read', R.lv ? '「' + n + 'が、' + (q.next === 'pull' ? '速く引く' : '飛び出す') + '準備をしています」' : ['「だれかが、動きそうです」', '「前が、そわそわしています。だれか来ます」', '「ほかの学校が、目で合図しています」'][Math.floor(r.km) % 3], R.k); }
      if (!q.next && L && L.n !== n && L.x > l * (q.style === 'sit' ? 1.5 : 2.1) + 6 && q.legs > 25 && !(q.bait > 5 && r.men[r.ace].x > 0) && !(r.still > r.km)) q.act = 'chase';
    }
  }

  /* ---------- 脚 ---------- */
  /* エースの前の風よけ。人数・その場面の力・エースとの仲で決まる 0〜 */
  const guards = r => live(r).filter(k => k !== r.ace && r.men[k].order === 'guard' && r.men[k].x === r.men[r.ace].x), shade = r => sum(guards(r).map(k => clamp(.8 + (A(r, k, zone(r).ab, 'guard') - 50) * .01 + (r.near ? r.near(k, r.ace) : 0) * .003, .4, 1.25)));
  const OVER = .05, towed = (r, k) => r.men[k].x === 0 && inn(r).length > 1; // 隊列（集団に、うちが2人以上）にいる間は、脚がある限り遅れない。登りで限界をこえたぶんは、OVER 倍だけ脚が余分に減る
  const need = r => (zone(r).ab === 'climb' ? 48 : 40) + r.pace * 2.5; // 集団についていくのに要る力。足りないぶん、脚が余分に減る
  /* いま、その指示で 1 進むと、どれだけ脚が減るか。画面に出す数字も、進める計算もこれ */
  function cost(r, k, o = r.men[k].order) {
    const m = r.men[k], ab = zone(r).ab, up = ab === 'climb', dn = ab === 'tech', t = up ? 1.25 : dn ? .55 : 1, how = o === 'pull' && front(r)[0]?.n ? 'chase' : HOW[o], mix = m.x > 0 && rivals(r).some(n => r.sch[n].x > 0 && Math.abs(r.sch[n].x - m.x) < 6), st = clamp(62 / Math.max(30, force(r, k, 'stam')), .75, 1.6) * (on(r, 'cry') ? .5 : 1) * (mix ? Math.min(ease(r, k, ab, how), ease(r, k, ab, 'ally')) : ease(r, k, ab, how)); // ally=ほかの学校と逃げる
    if (m.x > 0) { const n = front(r).filter(e => Math.abs(e.x - m.x) < 6).length; return (o === 'go' || o === 'pull' ? [0, 4.3, 3.1, 2.5, 2.2][clamp(n, 1, 4)] : 1.2) * t * st; }
    if (o === 'go') return 4.3 * t * st;
    const mate = on(r, 'wall'); if (mate && mate !== k && m.x === 0) return 0;
    const rub = m.x < 0 ? 0 : Math.max(0, need(r) - A(r, k, ab, how)) * .025 * t; if (mate === k) return 5 * t * st;
    if (o === 'pull') return ([3.9, 3.9, 3.1, 2.9, 2.8][Math.min(4, inn(r).filter(x => r.men[x].order === 'pull').length + (m.order === 'pull' ? 0 : 1))] * t * (on(r, 'engine') === k ? .75 : 1) + rub + (up && m.x === 0 ? Math.max(0, 45 + r.pace * 5 - A(r, k, ab, 'pull') - m.legs * .22) * .5 : 0)) * st; // 登りで、自分の力より速く引くと、遅れない代わりに脚が急に減る
    let c = (up ? 1.25 : dn ? .1 : .75) + r.pace * (up ? .32 : .15) + rub; const over = up && towed(r, k) && !on(r, 'wall') ? Math.max(0, 50 + r.pace * 5 - A(r, k, ab, how) - m.legs * .22 - (k === r.ace ? Math.min(3, guards(r).length) * 3 : 0)) * OVER : 0; if (o === 'guard') return (c + over + (m.x === r.men[r.ace].x ? .75 * t : 0)) * st;
    c += over; if (k === r.ace) c += (1.45 * Math.exp(-.9 * shade(r)) - .1) * t; if (r.dry === k) c += 1.4; if (!up && r.pace < 1.4) c -= .28 * force(r, k, 'rec') / 60; return c > 0 ? c * st * (1.3 - force(r, k, 'tech') * .005) : c;
  }

  /* ---------- 区間の頭 ---------- */
  /* 場面の文に書いた事は、本当に起きる。パンク＝エースが遅れる　水切れ＝守る人が届けるまで、エースの脚が余分に減る */
  function hap(r) { const k = zone(r).hap, l = inn(r), who = l.includes(r.ace) ? r.ace : l[0]; r.hap = { k, who }; if (!who) return; if (k === 'wheel') r.men[who].x = -8; if (k === 'water') r.dry = who; }
  const jams = z => !!z.rough || z.ab === 'tech';
  function begin(r) { // 新しい区間に入った時
    r.z0 = r.i; r.memo = {}; const z = zone(r); r.seg = { ti: z.ti, ab: z.ab, k: '', id: '', heard: true, fell: [], lack: 0, leg: 0, n: 0 }; r.jam = jams(z) && r.g() < (r.env === 'rain' ? .85 : .55) ? r.km + 1 + r.g() * (span(r) - 2) : 0; if (z.last) r.step = 1;
  }
  function close(r) { // 区間が終わった時。結果の画面と、育ち方に使う
    const x = r.seg, l = Object.values(r.work); x.lack /= x.n || 1; if (x.c) { x.kv /= x.c; x.kl /= x.c; } x.leg /= x.n || 1; const top = l.map(w => [w.id, w.tick?.[r.i] || 0]).sort((a, b) => b[1] - a[1])[0]; if (top?.[1]) x.id = top[0]; if (x.both > 6) { x.k = 'chase'; x.hunted = true; } for (const k of ids(r)) if (r.men[k].x > 0) r.work[k].ahead++; if (r.i < r.beats.length) r.segs.push(x);
    if (on(r, 'late') && r.on.late.z === r.i) r.men[r.on.late.who].legs = 0;
    if (on(r, 'cruise') && r.on.cruise.z === r.i) { const k = r.on.cruise.who; if (r.men[k].x > 0) { r.men[k].x = 0; r.men[k].order = 'rest'; r.men[k].mine = false; say(r, 'bad', r.call(k) + 'が、集団につかまった。', k); } }
  }
  /* した事を残す。同じ区間で同じ事を 1 つづけたら、1回と数える */
  function did(r, k, how) { const w = r.work[k], z = zone(r), key = r.i + how; (w.tick ??= {})[r.i] = (w.tick[r.i] || 0) + 1; (w.on ??= {})[key] = (w.on[key] || 0) + 1; if (w.on[key] === 4) w.acts.push({ ti: z.ti, ab: z.ab, k: how, i: r.i, wind: z.wind }); }
  const lose = (r, n, x) => { const q = r.sch[n]; q.legs = clamp(q.legs - x); };

  /* ---------- 進める ---------- */
  /* 集団の速さ。うちの引く人の力 ours と、ほかの学校 base で決まる。share=引く人ごとの、上げた速さ */
  function flow(r) {
    const M = r.men, ab = zone(r).ab, up = ab === 'climb', a = M[r.ace];
    const I = inn(r), pull = I.filter(k => M[k].order === 'pull').sort((p, q) => A(r, q, ab, 'pull') - A(r, p, ab, 'pull')), F0 = front(r), hunt = F0[0]?.n && !F0.some(e => e.id);
    let ours = sum(pull.map((k, i) => 1.7 * A(r, k, ab, hunt ? 'chase' : 'pull') / 60 * [1, .55, .3, .15, .05, 0, 0, 0][i])) + (on(r, 'engine') || on(r, 'late') ? .9 : 0), work = rivals(r).filter(n => r.sch[n].x === 0 && ['pull', 'chase'].includes(r.sch[n].act));
    const theirs = sum(work.map((n, i) => (r.sch[n].act === 'pull' ? 1.5 : 1.7) * [1, .8, .5, .3, .2, .1][i])), base = clamp((r.km - 12) / 28, 0, 1) * 2 + theirs + (F0[0] && !(r.still > r.km) ? clamp((F0[0].x - left(r) * 1.3 - 4) / 7, 0, 2.6) : 0); // 逃げが大きくなると、ほかの学校も追う
    if (up && a.x === 0 && a.legs && !pull.includes(r.ace) && !on(r, 'engine')) ours = clamp((A(r, r.ace, ab, 'wait') + a.legs * .22 + Math.min(3, guards(r).length) * 3 - 52) / 5 - base, 0, ours); // 登りでは、エースがついて来られる速さで引く
    const pace = Math.min(6.5, base + ours), T = pull.map((k, i) => A(r, k, ab, hunt ? 'chase' : 'pull') * ([1, .55, .3, .15, .05][i] || 0)), all = sum(T) || 1; return { I, pull, F0, hunt, ours, work, theirs, pace, share: T.map(x => x / all * Math.max(0, pace - base)) };
  }
  /* その人たちが引いた時の、集団の速さ */
  const ifPull = (r, l) => { const M = r.men, was = l.map(k => M[k].order); for (const k of l) M[k].order = 'pull'; const v = kmh(r, flow(r).pace); l.forEach((k, i) => { M[k].order = was[i]; }); return v; };
  /* 集団がその速さになると、登りで遅れる学校（自分で引いている学校は遅れない） */
  const ifDrop = (r, v) => zone(r).ab !== 'climb' ? [] : rivals(r).filter(n => r.sch[n].x === 0 && !['pull', 'chase'].includes(r.sch[n].act) && limitN(r, n) < v);
  const ifGo = (r, k) => kmh(r, 2.6 + (A(r, k, zone(r).ab, 'send') - 60) * .06);
  function step(r) { const at = [...ids(r).map(k => r.men[k]), ...rivals(r).map(n => r.sch[n])].map(m => [m, m.x]); move(r); for (const [m, x] of at) m.v = m.x ? (m.x - x) / STEP : 0; }
  function move(r) {
    if (r.over) return; if (r.km >= LEN - 1) return dash(r); if (r.z0 !== r.i) begin(r); const M = r.men, z = zone(r), ab = z.ab, up = ab === 'climb', a = M[r.ace]; foes(r); if (r.km / STEP % 2 === 0) auto(r);
    for (const k of [on(r, 'engine'), on(r, 'late')]) if (k && M[k].x === 0) M[k].order = 'pull';
    const { I, pull, F0, hunt, ours, work, theirs, pace, share } = flow(r); r.pace = pace; { const g = r.seg; g.kv = (g.kv || 0) + kmh(r, pace); g.kl = (g.kl || 0) + (a.out ? 0 : limit(r, r.ace)); g.c = (g.c || 0) + 1; share.forEach((x, i) => { const w = r.work[pull[i]], v = x * ROAD[ab][2]; if (v > (w.push || 0)) { w.push = v; w.pushAt = z.ti; } }); }
    r.hot = pull.length > 1 ? r.hot + 1 : 0; if (hunt && pull.length && work.some(n => r.sch[n].act === 'chase')) r.seg.both = (r.seg.both || 0) + 1;
    /* 飛び出す。何人かで引いていた登りなら「発射」、前に仲間がいれば合流、にらみ合いなら追われない */
    for (const k of I) if (M[k].order === 'go') {
      const m = M[k], lit = r.hot > 2 && up, w = pull[0], mate = ids(r).find(x => x !== k && M[x].x > 0); m.x = (lit ? 3.5 : 2) + clamp((force(r, k, 'sprint') - 50) * .03, -.8, 1.2);
      if (lit) { play(r, 'launch', '発射！　' + r.call(w) + 'たちが引いて、' + r.call(k) + 'を前へ放した', k, w); r.hot = 0; } else if (z.stare && !r.plays.sly) { m.x += 1.5; r.still = r.km + 2.5; play(r, 'sly', 'にらみ合いのすきに、' + r.call(k) + 'が飛び出した！', k); } else { say(r, 'us', r.call(k) + 'が、集団から飛び出した。', k, { hit: 1 }); note(r, r.call(k) + 'が、飛び出した'); }
      if (mate && M[mate].x < 14) { m.x = Math.max(m.x, M[mate].x - 3); play(r, 'join', '前で待っていた' + r.call(mate) + 'に、' + r.call(k) + 'が追いついた', k, mate); }
    }
    /* 脚。減りは、動く前の形でまとめて決める */
    const F = front(r), spent = Object.fromEntries(ids(r).map(k => [k, M[k].out ? 0 : cost(r, k)])); if (a.x === 0 && !guards(r).length) r.bare += STEP;
    for (const k of ids(r)) { const m = M[k], w = r.work[k], was = m.legs; if (m.out) continue; m.legs = clamp(m.legs - spent[k] * STEP); w.spent += was - m.legs; if (m.order === 'pull' && m.x === 0) did(r, k, hunt ? 'chase' : 'pull'); if (m.x > 0 && m.order !== 'rest') did(r, k, rivals(r).some(n => r.sch[n].x > 0 && Math.abs(r.sch[n].x - m.x) < 6) ? 'ally' : 'send'); if (m.order === 'guard') w.guard = (w.guard || 0) + STEP / span(r); if (!m.legs && !m.dead) { m.dead = 1; if (['pull', 'guard'].includes(m.order)) { w.last = 1; say(r, 'spent', r.call(k) + 'が、脚を使い切った。「あとは、頼む」', k); note(r, r.call(k) + 'が、脚を使い切った'); } else say(r, 'bad', r.call(k) + 'の脚が、尽きた。', k); m.order = 'rest'; m.mine = false; } }
    const bait = ids(r).filter(k => M[k].x > 0 && k !== r.ace), baited = a.x === 0 && bait.length > 0;
    for (const n of rivals(r)) {
      const q = r.sch[n], own = { grind: .75, away: .75, down: .7 }[q.style] || 1; let c = q.x > 0 ? [0, 3.9, 3, 2.5, 2.3][clamp(F.filter(e => Math.abs(e.x - q.x) < 6).length, 1, 4)] * own : (up ? 1.2 + (r.pace - ours * .5) * .42 : .55 + (r.pace - ours * .5) * .13) + Math.max(0, need(r) - q.ab[ab]) * .02;
      if (q.act === 'pull') c += .55; if (q.act === 'chase') c += baited ? 2.4 : 1; if (on(r, 'calm') && q.act !== 'sit') c = c * 2 + 3; if (q.men < 1 && q.x === 0) c += .5;
      q.wear += (r.pace * .014 + (q.act === 'chase' ? baited ? .33 : .22 : 0)) * STEP; if (q.wear >= 1 && q.men) { q.wear--; q.men--; if (!q.men) say(r, 'foe', r.S(n) + 'の前に、もう守る人がいない。', n); } lose(r, n, c * (ab === 'tech' ? .5 : 1) * STEP);
      if (baited && q.act === 'chase') { q.bait = (q.bait || 0) + 1; if (q.bait === 6) play(r, 'bait', 'おとり成功！　' + n + 'が追って、脚を使っている', bait[0]); }
    }
    /* 前の人と、集団の差 */
    for (const e of F) {
      const n = F.filter(x => Math.abs(x.x - e.x) < 6).length, q = e.id ? M[e.id] : r.sch[e.n], P = e.id ? A(r, e.id, ab, 'send') : q.ab[ab], go = !e.id || q.order === 'go' || q.order === 'pull';
      q.x += (((e.id ? 2.6 : 2.8) + (P - 60) * .06 + (Math.min(n, 4) - 1) * .75) * (q.legs < 14 ? .35 : 1) * (go ? 1 : -.6) - (q.legs <= 0 ? 4 : 0) - r.pace) * STEP; if (e.id && on(r, 'cruise') === e.id) q.x = Math.max(q.x, 8);
      if (e.id && !r.plays.duo) { const m = F.find(x => x.id && x !== e && Math.abs(x.x - e.x) < 6); if (m) play(r, 'duo', r.call(e.id) + 'と' + r.call(m.id) + 'が、交代しながら逃げる。1人より楽だ', e.id, m.id); }
      if (q.x <= 0) { q.x = 0; if (e.id) { q.order = 'rest'; q.mine = false; say(r, go ? 'bad' : 'us', r.call(e.id) + (go ? 'が、集団につかまった。' : 'が、集団へ戻った。'), e.id); if (go) note(r, r.call(e.id) + 'が、集団につかまった'); } else { q.act = 'sit'; say(r, 'got', r.S(e.n) + 'を、つかまえた。', e.n); note(r, r.S(e.n) + 'を、つかまえた'); } }
    }
    /* 横風の区間で3人以上が引くと、斜めの列 */
    if (z.wind && pull.length > 2 && Math.round(r.km / STEP) % 4 === 0) { const n = rivals(r).filter(n => r.sch[n].x === 0).sort((p, q) => r.sch[p].ab.flat + r.sch[p].legs * .2 - r.sch[q].ab.flat - r.sch[q].legs * .2)[0], P = sum(pull.map(k => A(r, k, ab, 'pull'))) / pull.length; if (n && r.g() < clamp(.55 + (P - 55) * .02, .15, .85)) { const q = r.sch[n]; Object.assign(q, { x: -14, act: 'back', next: '', men: Math.max(0, q.men - 1) }); lose(r, n, 14); play(r, 'fan', '斜めの列！　風に弱い' + n + 'が、後ろへ切れた', pull[0], pull[1]); } const o = r.rest.find(o => !o.x); if (o) o.x = -12; }
    /* つまり。後ろで休んでいる人が巻き込まれる。エースは、守る人がいれば代わってもらえる */
    if (r.jam && r.km >= r.jam) { r.jam = 0; const l = inn(r).filter(k => M[k].order === 'rest').map(k => [k, r.g()]).sort((p, q) => p[1] - q[1]).map(x => x[0]); let k = l[0]; if (k === r.ace && guards(r).length) k = guards(r)[0]; if (k) { M[k].x = -5; M[k].legs = clamp(M[k].legs - 5, 1); say(r, 'bad', r.call(k) + 'が、前のつまりに巻き込まれた！', k, { hit: 1 }); note(r, r.call(k) + 'が、前のつまりに巻き込まれた'); } const n = rivals(r).find(n => r.sch[n].x === 0 && r.g() < .15); if (n) { r.sch[n].x = -5; say(r, 'foe', '前がつまって、' + n + 'が足止めされた。', n); } }
    if (r.dry) { const g = guards(r)[0]; if (M[r.dry].out || M[r.dry].x < 0) r.dry = null; else if (g && r.dry === r.ace) { r.wet = (r.wet || 0) + 1; if (r.wet > 6) { M[g].legs = clamp(M[g].legs - 6, 1); r.work[g].acts.push({ ti: z.ti, ab, k: 'fetch', i: r.i }); say(r, 'us', r.call(g) + 'が、' + r.call(r.dry) + 'に水を届けた。', g); note(r, r.call(g) + 'が、' + r.call(r.dry) + 'に水を届けた'); r.dry = null; } } }
    /* 登りで遅れる・後ろから戻る。引いている人は、自分たちが作った速さでは遅れない。遅れるのは、脚が尽きた時と、ほかの学校がもっと速く引いた時だけ */
    const bar = 50 + r.pace * 5, slip = (P, legs) => P + legs * .22 - bar, g1 = guards(r).length;
    for (const k of ids(r)) {
      const m = M[k], w = r.work[k]; if (m.out) continue; const P = A(r, k, ab, m.order === 'pull' ? 'pull' : 'wait'), s = slip(P, m.legs) + (k === r.ace ? Math.min(3, g1) * 3 : 0) + (m.order === 'pull' ? 5 + (m.x < 0 ? 0 : work.length ? ours * 5 : 99) : 0); if (m.x === 0) { r.seg.lack += Math.max(0, need(r) - P); r.seg.leg += m.legs; r.seg.n++; }
      if (m.x === 0 && ((up && s < 0 && I.length < 2 && !on(r, 'wall')) || !m.legs)) { m.x = -1; if (!m.low) { m.low = 1; say(r, 'bad', (m.legs && m.order !== 'pull' ? '集団は' + (Math.ceil(kmh(r, r.pace) * 10) / 10).toFixed(1) + 'km/h。' : '') + r.call(k) + (m.legs ? m.order === 'pull' ? 'が引いたが、' + work[0] + 'の方が速い。登りで遅れた。' : 'の限界は' + (Math.floor(limit(r, k) * 10) / 10).toFixed(1) + '。登りで遅れた。' : 'は、脚を使い切って、隊列から離れた。'), k); } }
      else if (m.x < 0) { const help = k === r.ace ? g1 : 0; m.x += (m.legs ? (up ? s * .12 : 2.2 - r.pace) + (m.order === 'pull' ? up ? 1 : 3 : 0) + help * .9 + (force(r, k, 'rec') - 50) * .03 : -1.5) * STEP; if (m.x < -6 && !m.far) { m.far = 1; w.fell = 1; r.seg.fell.push(k); note(r, r.call(k) + 'が、集団から遅れた'); } if (m.x >= 0) { m.x = 0; if (m.far) { w.back = 1; say(r, 'back', r.call(k) + 'が、集団に戻った！', k, { hit: 1 }); note(r, r.call(k) + 'が、集団に戻った'); } m.far = m.low = 0; } if (m.x < -75) { m.out = 1; m.order = 'rest'; } }
    }
    if (a.x < 0) for (const k of live(r)) if (k !== r.ace && M[k].order === 'guard' && M[k].x <= 0 && M[k].x > a.x - 3) { if (M[k].x > a.x) did(r, k, 'fetch'); M[k].x = a.x; } // エースが遅れたら、守る人は迎えに行く
    for (const n of rivals(r)) { const q = r.sch[n], s = slip(q.ab[ab], q.legs) + 2 + (q.x === 0 && work.includes(n) ? pull.length ? theirs * 5 : 99 : 0); if (q.x === 0 && ((up && s < 0) || !q.legs)) { q.x = -1; if (!q.low) { say(r, 'foe', up && s < 0 && pull.length ? r.call(pull[0]) + 'が引いて、' + kmh(r, r.pace).toFixed(1) + 'km/h！　' + n + 'が、ついて来られない。' : n + 'が、速さについていけない。', up && s < 0 && pull.length ? pull[0] : n); note(r, n + 'が、集団から遅れた'); } q.low = 1; } else if (q.x < 0) { q.x = Math.min(0, q.x + (up ? s * .12 : 2.2 - r.pace) * STEP); if (!q.x) q.act = 'sit'; } }
    for (const o of r.rest) { if (up && !o.x && o.c + 10 < bar + r.km * .12) o.x = -1; if (o.x < 0) o.x = Math.min(0, o.x + (up ? -3 : 1.2 - r.pace) * STEP); }
    /* 仲間が前へ出た・エースが遅れた時は、引いている人がそこでやめる（そのまま引くと、仲間をつかまえ、エースを置いていく）。そのあと監督がもう一度出せば、引く */
    const why = ids(r).find(k => M[k].x > 0) || (a.x < 0 ? '-' : ''); if (why && !r.why) { const l = inn(r).filter(k => M[k].order === 'pull' && ![on(r, 'engine'), on(r, 'late')].includes(k)), mine = l.filter(k => M[k].mine); for (const k of l) { M[k].order = 'rest'; M[k].mine = false; } if (mine.length) say(r, 'us', (why === '-' ? r.call(r.ace) + 'を待つために、' : '前の' + r.call(why) + 'を逃がすために、') + mine.slice(0, 2).map(r.call).join('と') + (mine.length > 2 ? 'たち' : '') + 'が引くのをやめた。', mine[0]); } r.why = why;
    r.km += STEP; if (r.i < r.beats.length && r.km >= (r.i + 1) * span(r) - 1e-6) { close(r); r.i++; }
  }

  /* ---------- 最後の5km ---------- */
  /* どこから全力で行くか。その所で要る力と、コースの終わり方 r.end の力で決まる。far は残った脚、near は前で引く人がいるほど強い */
  const KICK = { far: { n: '残り1kmから', ab: 'stam', leg: .14, base: 42, lead: .9 }, mid: { n: '残り500mから', ab: 'flat', leg: .09, base: 24, lead: 1 }, near: { n: '残り200mから', ab: 'sprint', leg: .035, base: 0, lead: 1.4 } };
  /* 最後に前で引く人。残り1kmで「引く」になっている、同じ所にいる仲間（3人まで）。最後の引き役は1.6倍 */
  const train = (r, who) => live(r).filter(k => k !== who && r.men[k].order === 'pull' && Math.abs(r.men[k].x - r.men[who].x) < 4).slice(0, 3), push = (r, l) => sum(l.map(k => (r.slot[k] === 'lead' ? 1.6 : 1) * (r.work[k].part ? 1.35 : 1)));
  const worth = (r, k, kick, lead = 0) => { const K = KICK[kick], m = r.men[k]; return m.x + (A(r, k, K.ab, 'final') - 60) * .1 + (A(r, k, r.end, 'final') - 60) * .08 + (m.legs - K.base) * K.leg + lead * K.lead; };
  const ready = (r, k) => r.left > 0 && !r.used[k] && live(r).includes(k) && !!r.spell(k), bolts = r => live(r).filter(k => ready(r, k) && r.spell(k) === 'bolt' && r.men[k].x > -6 && !r.work[k].acts.length);
  /* 森下のおすすめ：いまの脚と場所で、いちばん先に着きそうな形 */
  function advise(r) { let top = null, v = -1e9; for (const k of live(r).length ? live(r) : ids(r)) for (const kick in KICK) { const x = worth(r, k, kick, kick === 'near' ? 2 : 1.4) + (k === r.ace ? .5 : 0); if (x > v) { v = x; top = { who: k, kick }; } } return top; }
  function decide(r, f = advise(r)) { const h = r.men[f.who]; r.fin = f; if (r.ace !== f.who) setAce(r, f.who); r.leg = h.legs; r.n = live(r).filter(k => r.men[k].x > -6).length; r.work[f.who].duel = 1; note(r, r.call(f.who) + 'で勝負に出た'); }
  /* 残り1km。ここで、着く時の差を決め（どこから行くか・残りの脚・前で引く人・運）、ゴールまでに、画面に出ている差をそこへ近づける。
     だから、ゴールの時に見えている順番が、そのまま順位になる（ゴールで見えない力を足さない） */
  function dash(r) {
    const M = r.men, all = [...ids(r).filter(k => !M[k].out).map(k => [M[k], k]), ...rivals(r).map(n => [r.sch[n], n]), ...r.rest.map(o => [o, o.n])];
    if (!r.dash) {
      if (!r.fin) decide(r); const g = () => r.g() * 3 - 1.5, f = r.fin, l = train(r, f.who), to = {}; for (const k of l) r.work[k].gave = f.who; r.train = l;
      for (const k of ids(r)) to[k] = (k === f.who ? worth(r, k, KICK[f.kick] ? f.kick : 'near', push(r, l)) + .3 : M[k].x + (force(r, k, 'sprint') - 60) * .06 + M[k].legs * .03 - 3) + g();
      for (const n of rivals(r)) { const q = r.sch[n]; to[n] = q.x + (q.ab[r.end] - 60) * .08 + (q.ab.sprint - 60) * .08 + q.legs * .055 + q.men * .7 + g(); } for (const o of r.rest) to[o.n] = o.x - 2.5 + (o.c - 55) * .1 + g();
      const near = rivals(r).filter(n => !r.sch[n].x), mid = near.length ? sum(near.map(n => to[n])) / near.length : 3; r.dash = Object.fromEntries(all.map(([q, k]) => [k, [q.x, to[k] - mid]])); say(r, 'foe', '残り1km。全員が、いっせいに踏み始めた！', '');
    }
    const u = r.km - LEN + 1 + STEP, late1 = { mid: .5, near: .75, bolt: .75 }[r.fin.kick] || 0; for (const k of live(r)) { const w = r.work[k], was = M[k].legs; M[k].legs = clamp(was - cost(r, k) * STEP); w.spent += was - M[k].legs; }
    for (const [q, k] of all) { const [a, b] = r.dash[k], e = k === r.fin.who ? clamp((u - late1) / (1 - late1), 0, 1) : u; q.x = a + (b - a) * e; }
    r.km += STEP; if (r.km >= LEN) { close(r); r.over = true; finish(r); }
  }
  /* いま何番手か（学校の順） */
  const place = r => { const us = Math.max(-99, ...ids(r).filter(k => !r.men[k].out).map(k => r.men[k].x)); return 1 + [...rivals(r).map(n => r.sch[n].x), ...r.rest.map(o => o.x)].filter(x => x > us).length; };
  /* ゴールでの秒の差。gap 競う相手（1位なら後ろ、ほかは前）・gapB 後ろ・lag 先頭 */
  const gaps = r => { const o = r.out.order.map(x => x[1]), i = r.out.rank - 1, b = i + 1 < o.length ? o[i] - o[i + 1] : 0; return { gap: i ? o[i - 1] - o[i] : b, gapB: b, lag: o[0] - o[i] }; };
  function finish(r) {
    const f = r.fin, us = ids(r).filter(k => !r.men[k].out).map(k => [k, r.men[k].x]), them = [...rivals(r).map(n => [n, r.sch[n].x]), ...r.rest.map(o => [o.n, o.x])];
    if (f.kick === 'bolt' && ready(r, f.who)) { const u = us.find(x => x[0] === f.who), over = them.map(x => x[1]).filter(v => v > u[1]).sort((a, b) => a - b); if (over.length) r.men[f.who].x = u[1] = over[Math.min(1, over.length - 1)] + .1; cast(r, f.who); }
    const top = (us.length ? us : [[f.who, -99]]).reduce((a, x) => x[1] > a[1] ? x : a); r.hero = top[0]; if (r.hero !== f.who) { r.held = f.who; r.work[r.hero].held = 1; note(r, '前にいた' + r.call(r.hero) + 'が、' + r.call(f.who) + 'より先に来た'); }
    const all = [...them, [r.us, top[1]]].sort((a, b) => b[1] - a[1]); r.step = 4; r.out = { rank: all.findIndex(x => x[0] === r.us) + 1, order: all };
  }

  /* ---------- 必殺（16個。中身の説明は skills.js） ---------- */
  const CAN = { summit: (r, m, a) => m.x === 0 && m.legs > 25 && a === 'climb', cry: (r, m) => m.x === 0 && late(r).length > 0, wall: (r, m) => m.x === 0 && m.legs > 30 && inn(r).length > 1, calm: (r, m) => m.x === 0 && rivals(r).some(n => r.sch[n].act !== 'sit' && r.sch[n].x >= 0),
    gale: (r, m) => m.x <= 0 && m.legs > 20, line: (r, m, a) => m.x <= 0 && m.legs > 15 && a === 'tech', chase: (r, m) => m.x === 0 && m.legs > 25 && front(r).some(e => e.n), shield: (r, m, a, k) => m.x === 0 && late(r).some(x => x !== k), engine: (r, m) => m.x === 0 && m.legs > 40 && !r.step,
    sight: (r, m) => m.x >= 0 && !r.step, baton: (r, m) => m.x >= 0 && rivals(r).some(n => r.sch[n].next), phoenix: (r, m) => m.x < 0, late: (r, m) => m.legs < 25 || m.x < 0, cruise: (r, m) => m.x === 0 && m.legs > 25 && !r.step, mirage: (r, m) => m.x === 0 && m.legs > 30 };
  const spells = r => r.dash ? [] : ids(r).filter(k => r.left > 0 && !r.used[k] && !r.men[k].out && r.spell(k) && CAN[r.spell(k)]?.(r, r.men[k], zone(r).ab, k)).map(k => ({ who: k, id: r.spell(k) })), rejoin = m => { m.x = 0; m.legs = Math.max(30, m.legs); m.far = m.low = m.dead = 0; };
  function cast(r, k) {
    const id = r.spell(k), m = r.men[k], c = r.call(k), Q = r.sch, go = x => { m.x = x; m.order = 'go'; m.mine = true; did(r, k, 'send'); }, on1 = (n, more) => { r.on[id] = { who: k, z: r.i + n, ...more }; }; let t = ''; r.used[k] = 1; r.left--;
    if (id === 'summit') { for (const n of rivals(r)) if (Q[n].x > 0) Q[n].x *= .6; go(1 + m.legs * .02); for (const n of rivals(r)) if (Q[n].x === 0) lose(r, n, 4); t = '集団が、遠くなる'; }
    if (id === 'cry') { on1(0, { n: late(r).length * 7 }); t = '全員が、速くなった'; } if (id === 'wall') { on1(0); m.order = 'guard'; m.mine = true; t = 'この区間、仲間の脚は減らない'; } if (id === 'calm') { on1(0); for (const x of ids(r)) if (r.men[x].x === 0) { r.men[x].order = 'rest'; r.men[x].mine = false; } t = '前で動く学校だけが、疲れていく'; }
    if (id === 'gale') { go(11); m.weak = r.i + 1; } if (id === 'line') go(Math.max(8, front(r)[0]?.x || 0)); if (id === 'cruise') { go(8); on1(1); }
    if (id === 'chase') { const l = front(r).filter(e => e.n).map(e => e.n); for (const n of l) { Q[n].x = 0; Q[n].act = 'sit'; lose(r, n, 14); } m.legs = Math.min(m.legs, 10); m.order = 'pull'; did(r, k, 'chase'); r.work[k].acts.push({ ti: zone(r).ti, ab: zone(r).ab, k: 'chase', i: r.i }); t = l.join('と') + 'を、つかまえた'; }
    if (id === 'shield') { const w = late(r).filter(x => x !== k).reduce((a, x) => !a || x === r.ace || (a !== r.ace && force(r, x, r.end) > force(r, a, r.end)) ? x : a, ''); rejoin(r.men[w]); r.work[w].back = 1; m.x = -14; m.far = 1; r.work[k].fell = 1; t = r.call(w) + 'が、集団に戻った'; }
    if (id === 'engine') { on1(1); m.order = 'pull'; m.mine = true; } if (id === 'late') { rejoin(m); m.legs = 24; on1(0); m.order = 'pull'; m.mine = true; } if (id === 'sight') { on1(1); m.blind = 1; t = '次の区間まで、相手の動きを早く知らせる'; } if (id === 'phoenix') { rejoin(m); r.work[k].back = 1; t = c + 'が、集団に戻った'; }
    if (id === 'baton') { const n = rivals(r).filter(n => Q[n].next).sort((a, b) => Q[b].ab[zone(r).ab] - Q[a].ab[zone(r).ab])[0]; Q[n].next = ''; lose(r, n, 25); r.marked = 1; t = n + 'の動きを止めた'; }
    if (id === 'mirage') { if (r.g() < .75) { const l = rivals(r).filter(n => Q[n].x === 0).sort((a, b) => Q[b].legs - Q[a].legs).slice(0, 2); for (const n of l) lose(r, n, 26); m.legs = clamp(m.legs - 8, 1); t = l.join('と') + 'が、いない相手を追った'; } else { m.legs = clamp(m.legs - 26, 1); t = 'でも、見破られた'; } }
    say(r, 'spell', t, k, { id }); note(r, c + 'の「' + r.title(id) + '」' + (t ? '。' + t : ''));
  }

  /* 何も起きていない時に、森下が言うこと。いまの様子で本当の事だけを、急ぐ順に並べる */
  function words(r) {
    const M = r.men, a = M[r.ace], c = r.call(r.ace), L = front(r).find(e => e.n), z = zone(r), l = left(r), nx = r.beats[r.i + 1], on3 = inn(r).filter(k => k !== r.ace).sort((p, q) => M[q].legs - M[p].legs), weak = rivals(r).find(n => r.sch[n].x === 0 && r.sch[n].legs < 30), solo = ids(r).filter(k => !M[k].out && M[k].x > 0), q = L && r.sch[L.n].legs;
    return [
      a.x < 0 && [1, c + 'さんが遅れています。' + (live(r).some(k => k !== r.ace && M[k].x <= 0 && M[k].x > a.x - 3) ? 'だれか『守る』で迎えに行けます' : '近くに、助けられる人がいません')],
      solo.length && inn(r).some(k => M[k].order === 'pull' && M[k].mine) && [1, 'いま引くと、前にいる' + r.call(solo[0]) + 'さんを、うちがつかまえてしまいます'],
      r.dry && [1, r.call(r.dry) + 'さんの水がありません。『守る』の人がいれば、届けられます'],
      L && L.x > l * 2 + 8 && [1, L.n + 'との差が開いています。このままだと、逃げ切られます'],
      z.wind && [0, '横風です。3人で引けば、集団を割れます'], z.stare && [0, 'どこも、相手の顔を見ています。いまなら、飛び出しても追われません'], jams(z) && r.jam && [0, '道がつまりそうです。後ろで休んでいる人が、危ないです'], z.ab === 'climb' && [0, '登りです。何人かで引いてから放すと、大きく飛び出せます'],
      a.x === 0 && a.legs < 35 && l > 8 && [0, c + 'さんの脚が、少なくなっています。『守る』の人を増やせます'], weak && [0, weak + 'は、もう脚が残っていません'],
      L && [0, '前の' + L.n + 'は、' + (q > 65 ? 'まだ余裕があります' : q > 42 ? '少しきつそうです' : '苦しそうです。追えば、つかまります')],
      solo.length === 1 && solo[0] !== r.ace && [0, r.call(solo[0]) + 'さんが、1人で前にいます。もう1人出すと、2人とも楽になります'],
      nx && nx.ab !== z.ab && r.km > (r.i + .5) * (LEN - LAST) / r.beats.length && [0, 'この先は、' + { climb: '登りに', flat: '平地に', sprint: 'スプリントに', stam: '長い道に', rec: '回復力の', tech: 'テクニックの', read: '読みの' }[nx.ab] + '強い人の出番です'],
      (x => x && [0, r.call(x) + 'さんが、限界をこえています。脚が早く減ります'])(on3.find(k => limit(r, k) + 1 < speed(r))),
      l > 30 && [0, 'まだ先は長いです。エースの脚を残しましょう'], l > 6 && [0, 'だれかを前に出すと、相手が追って疲れます'], on3.length > 2 && M[on3[0]].legs > 40 && [0, 'いちばん脚が残っているのは、' + r.call(on3[0]) + 'さんです'],
    ].filter(Boolean);
  }
  /* 同じことは、1つの区間で1度だけ（急ぐことは4km ごと）。言うことが無ければ ''。前に言ったことより、まだ言っていないことを先に */
  function hint(r) {
    const T = r.told ??= {}, l = words(r).filter(([now, t]) => !T[t] || (now ? r.km - T[t].km >= 4 : T[t].i !== r.i)), x = l.find(e => e[0]) || l.find(e => !T[e[1]]) || l[0]; if (!x) return ''; T[x[1]] = { i: r.i, km: r.km }; return '「' + x[1] + '」';
  }
  const PLAN = { climb: { n: '登りで決める', t: 'まかせた人が1人、終わりの登りで引く。登りの強いコース向き' }, away: { n: '逃げ切る', t: '終わりの近くで、まかせた人が1人、前へ出る' }, sprint: { n: '最後の直線で勝つ', t: 'エースを守って脚をため、最後の3kmだけ引く' } };
  return { LEN, STEP, LAST, MAX, ORDER, PLAN, KICK, cant, enter, place, gaps, order, setAce, step, cost, limit, limitN, speed, rpm, speedOf, gainV, ifPull, ifDrop, ifGo, zone, left, front, inn, live, late, rivals, reader, guards, shade, hap, jams, spells, cast, bolts, advise, decide, worth, train, hint, words };
});
