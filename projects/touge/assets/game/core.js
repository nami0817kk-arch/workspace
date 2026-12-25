// 監督編の決まりと数字。画面を持たない。文章は story.js・races.js、画面は ui.js
//   s.t=何回目の半月か(0〜23、4月前半から) s.team=部員 部員 m の base=育つ6つの力 fatigue=疲れ trust=監督への信頼 mood=気持ち hurt=休む残り回数
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./story.js'), require('./races.js')); else root.Core = make(root.Story, root.Races); })(this, function (T, R) {
  'use strict';
  const BASE = { speed: 'スピード', power: 'パワー', stam: 'スタミナ', tech: 'テクニック', judge: '判断力', mind: '精神力' };
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: '粘り', tech: '下り', read: '駆け引き' };
  const MIX = { climb: ['power', 'stam'], flat: ['speed', 'stam'], sprint: ['speed', 'power'], stam: ['stam', 'mind'], tech: ['tech', 'mind'], read: ['judge', 'tech'] };
  /* 練習。w は6つの力への伸び、tire は疲れやすさ */
  const MENU = {
    climb: { name: '峠の登り', w: { power: .7, stam: .5, mind: .1 }, tire: 1.1 }, sprint: { name: '電柱もがき', w: { speed: .75, power: .5 }, tire: .95 }, flat: { name: '川沿いの平地', w: { speed: .55, stam: .6, judge: .1 }, tire: 1 },
    stam: { name: '長い距離', w: { stam: .8, mind: .5 }, tire: 1.2 }, tech: { name: '下りの線取り', w: { tech: .85, mind: .35 }, tire: .7 }, read: { name: '集団走行', w: { judge: .85, tech: .3, mind: .1 }, tire: .65 },
    rest: { name: '休む', w: {}, tire: 0 } };
  const POWER = { low: { name: '軽め', gain: .65, tire: 7 }, mid: { name: 'ふつう', gain: 1, tire: 13 }, high: { name: '追い込む', gain: 1.4, tire: 21 } };
  /* 監督の得意分野。最後のレースで見せた走りで決まる */
  const SPEC = { climb: { name: '登り', menu: ['climb', 'stam'], text: '峠の登りと長い距離を教えるのがうまい' }, sprint: { name: 'スプリント', menu: ['sprint', 'flat'], text: '電柱もがきと川沿いの平地を教えるのがうまい' }, flat: { name: '逃げ', menu: ['flat', 'stam'], text: '川沿いの平地と長い距離を教えるのがうまい' }, read: { name: '作戦', menu: ['read', 'tech'], text: '集団走行と下りを教えるのがうまく、無線の指示も通りやすい' } };
  /* 目指す役割。おまかせの練習と、布陣のすすめが使う */
  const AIM = { climb: { name: '登り', plan: ['climb', 'stam', 'climb', 'read'] }, sprint: { name: 'スプリント', plan: ['sprint', 'flat', 'sprint', 'read'] }, flat: { name: '風よけ', plan: ['flat', 'stam', 'flat', 'read'] }, brk: { name: '逃げ', plan: ['stam', 'flat', 'read', 'tech'] }, tech: { name: '下り', plan: ['tech', 'flat', 'read', 'climb'] } };
  /* 布陣の5つの役割。ab は効く力と重み */
  const SLOT = { ace: { name: 'エース', text: '最後に勝負する人' }, mt: { name: '山の引き役', text: '登りで前を引くと、脚が減りにくい', ab: { climb: .7, stam: .3 } }, w1: { name: '風よけ', text: '平地で前を引くと、脚が減りにくい', ab: { flat: .7, stam: .3 } }, w2: { name: '風よけ', text: '平地で前を引くと、脚が減りにくい', ab: { flat: .6, read: .4 } }, brk: { name: '逃げ役', text: '攻めて引くとき、脚が減りにくい', ab: { flat: .4, stam: .3, tech: .3 } } };
  const TACTIC = { guard: { name: 'まとまって走る', text: '後ろにいる4人の脚が、減りにくい' }, push: { name: 'エースで攻める', text: '最後の5kmで、エースがよく伸びる' }, gamble: { name: '攻めに賭ける', text: '途中で「攻める」と、差が大きく縮む' } };
  /* 大会の機材。ab=効く区間（引く人も後ろの人も、脚の減りが cut 倍になり、少し速い） rain=雨の日はどの区間でも少し効く */
  const GEAR = { light: { name: '軽い車輪', ab: ['climb'], cut: .72, text: '登りの区間で速く、脚が減りにくい' }, aero: { name: '風切り車輪', ab: ['flat', 'sprint'], cut: .78, text: '平地とスプリントの区間で速く、脚が減りにくい' }, grip: { name: '太いタイヤ', ab: ['tech', 'stam'], cut: .74, rain: .9, text: '下りと粘りの区間で効く。雨の日は、どこでも少し効く' } };
  /* 日程の、止まった日に起きること。gain=伸び own=札の練習だけの伸び rest=体力 mood=気持ち（全員） near=仲の深まり */
  const DAY = { camp: { name: '合同練習', good: 1, gain: 1.2, near: 2 }, coach: { name: '先輩が来る', good: 1, own: 1.35 }, bath: { name: '温泉', good: 1, rest: 14 }, gift: { name: '差し入れ', good: 1, mood: 7 }, scout: { name: '下見', good: 1 }, rain: { name: '雨', in: 1.2, out: .75 }, exam: { name: 'テスト前', gain: .75 }, '': { name: 'ふつう' } };
  const INSIDE = ['tech', 'read'], CARDK = 1.3, DUOK = 1.15; // INSIDE=雨の日に向く練習 CARDK=札の練習の伸び DUOK=2人組の伸び
  const clamp = (x, a = 0, b = 100) => Math.min(b, Math.max(a, x)), sig = x => 1 / (1 + Math.exp(-x)), pickOf = (rng, a) => a[Math.floor(rng() * a.length)];
  const by = (s, id) => s.team.find(m => m.id === id), pair = (a, b) => [a, b].sort().join('-');
  const ab = (m, k) => (m.base[MIX[k][0]] + m.base[MIX[k][1]]) / 2;
  const overall = m => Object.values(m.base).reduce((a, b) => a + b, 0) / 6;
  const trustWord = v => v >= 80 ? '固い' : v >= 62 ? '厚い' : v >= 45 ? 'できてきた' : v >= 28 ? 'まだ薄い' : 'ほとんどない';
  const month = t => (3 + (t >> 1)) % 12 + 1, bond = (s, a, b) => s.bond[pair(a, b)] ?? 20;

  function newGame(name, spec) {
    return { name, spec, t: 0, fame: 10, team: T.TEAM.map(m => ({ id: m.id, grade: m.grade, base: { ...m.base }, trust: m.trust, mood: m.mood, fatigue: 10, hurt: 0, aim: m.aim, did: {}, found: [], menu: AIM[m.aim].plan[0], out: 0 })), left: [], bond: { 'ace-iguchi': 55, 'asahina-kijima': 30 }, cards: [], power: 'mid', results: [], log: [{ t: -1, x: '選手を引退し、母校の監督になる' }], f: {}, done: [], capt: 'ace', talk: {}, hand: [], road: [], day: null, pair: null };
  }

  /* ---------- 月に1人の声かけ（月の後半。3年生は引退まで5回） ---------- */
  const gotOf = m => m.got ? T.TALK[m.id].get[m.got] : {}, hearOf = m => T.PEOPLE[m.id].hear + (gotOf(m).hear || 0); // got=3回目で付いた特技(skill)か変化(heart)
  const talkers = s => s.t % 2 ? s.team.filter(m => (s.talk[m.id] || 0) < 3) : [];
  function talk(s, id, o) { s.talk[id] = (s.talk[id] || 0) + 1; if (o.get) { by(s, id).got = o.get; s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'の話を、最後まで聞いた', big: 1 }); } apply(s, o.fx || {}, id); }
  /* 卒業の日。引退まで残った3年生と、渡された後輩 */
  const grads = s => Object.keys(T.GRAD).filter(id => s.left.some(x => x.id === id && x.why === '引退'));
  function give(s, from, to) { for (const b in T.GRAD[from].x) grow1(by(s, to), b, T.GRAD[from].x[b]); s.log.push({ t: 23, x: T.PEOPLE[from].call + 'の' + T.GRAD[from].item + 'を、' + T.PEOPLE[to].call + 'に渡した' }); }
  const grow1 = (m, b, n) => { m.base[b] = clamp(m.base[b] + n, 0, 99); };

  /* ---------- 練習 ---------- */
  /* この練習をさせたときの見込み。mates は同じ練習をする人数（本人を除く） */
  function outlook(s, m, k, power, mates = 0, duo = false) {
    const p = POWER[power], M = MENU[k], P = T.PEOPLE[m.id];
    if (k === 'rest' || m.hurt) return { gain: {}, after: Math.max(0, m.fatigue - 34), risk: 0 };
    const q = 1.27 * dayRate(s, k) * (duo ? DUOK : 1) * p.gain * (1 + .06 * Math.min(3, mates)) * (.85 + m.mood * .003) * (SPEC[s.spec].menu.includes(k) ? 1.2 : 1) * (m.fatigue > 65 ? .65 : 1) * (P.late && s.t >= P.late ? 1.5 : 1), gain = {};
    for (const b in M.w) gain[b] = q * M.w[b] * (P.gift.includes(b) ? 1.4 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15);
    const after = clamp(m.fatigue + p.tire * M.tire - 5);
    return { gain, after, risk: after > 62 ? clamp((after - 62) * .011, .02, .4) * (P.frail && !gotOf(m).sound ? 1.5 : 1) : 0 };
  }
  /* ---------- 日程の札 ---------- */
  /* 今回の日（s.day）による、この練習の伸び */
  function dayRate(s, k) { if (!s.day) return 1; const d = DAY[s.day.d], own = k === s.day.k; return (own ? CARDK * (d.own || 1) : 1) * (d.gain || 1) * (d.in ? (INSIDE.includes(k) ? d.in : d.out) : 1); }
  /* 道 s.road[半月]=[前・中・後の3日] と、手札4枚 s.hand=[{ n=進む日数 k=伸びる練習 }] を用意する */
  function deal(s, rng) {
    s.hand ??= []; s.road ??= []; s.pair ??= null; s.day = null;
    for (let t = s.t; t < Math.min(24, s.t + 2); t++) if (!s.road[t]) {
      const c = CAL.find(c => c[0] >= t), near = c && c[0] - t < 2 && R.RACES[c[1]].big, l = [near && rng() < .6 ? 'scout' : pickOf(rng, ['camp', 'coach', 'bath', 'gift']), rng() < .6 ? pickOf(rng, ['rain', 'exam']) : '', rng() < .25 ? pickOf(rng, ['camp', 'bath', 'gift']) : ''], out = [];
      while (l.length) out.push(l.splice(Math.floor(rng() * l.length), 1)[0]); s.road[t] = out;
    }
    while (s.hand.length < 4) { const n = 1 + Math.floor(rng() * 3), l = Object.keys(MENU).filter(k => k !== 'rest' && !s.hand.some(c => c.k === k)); s.hand.push({ n: s.hand.filter(c => c.n === n).length > 1 ? n % 3 + 1 : n, k: pickOf(rng, l) }); }
  }
  /* 札を使う。止まった日のことが起きる */
  function play(s, i) {
    const c = s.hand.splice(i, 1)[0], d = s.road[s.t][c.n - 1], D = DAY[d]; s.day = { ...c, d };
    for (const m of s.team) { if (D.rest) m.fatigue = clamp(m.fatigue - D.rest); if (D.mood) lift(m, 'mood', D.mood); } if (d === 'scout') s.f.scout = 1; return s.day;
  }
  /* 続けて進めるときの札 */
  const autoCard = s => { const tired = s.team.reduce((a, m) => a + m.fatigue, 0) / (s.team.length || 1), v = c => ({ camp: 3, coach: 3.2, bath: tired > 32 ? 3 : 1, gift: 1.6, scout: 2.4, rain: -2, exam: -2 }[s.road[s.t][c.n - 1]] || 0) + s.team.filter(m => AIM[m.aim].plan.includes(c.k)).length * .15; return s.hand.reduce((a, c, i) => v(c) > v(s.hand[a]) ? i : a, 0); };
  /* 2人組：同じ練習をしていれば成り立つ */
  const paired = (s, plan) => !!s.pair && s.pair.every(id => by(s, id) && !by(s, id).hurt) && plan[s.pair[0]] !== 'rest' && plan[s.pair[0]] === plan[s.pair[1]];
  /* 2人組の練習をそろえる。lead=この人に合わせる */
  function together(s, plan, lead) { if (!s.pair) return plan; const [a, b] = s.pair[1] === lead ? [s.pair[1], s.pair[0]] : s.pair; if (plan[a] !== 'rest' && plan[b] !== 'rest') plan[b] = plan[a]; return plan; }
  /* 半月の初め。1〜2人に「札」が立つ。
     良い札（放っておくと消える）：ask=この練習をやりたい spark=つかみかけ（その練習で化けるかも） pair=with の人と同じ練習をしたい
     悪い札（放っておくと n が2になって残り、もう1回でけが・退部の話へ）：hurt=痛めかけ mood=元気がない */
  const BAD = ['hurt', 'mood'], SPARK = { low: .35, mid: .65, high: .9 };
  const cardOf = (s, id) => s.cards.find(c => c.id === id), ran = (P, m) => [...new Set([...P.likes, ...AIM[m.aim].plan])].filter(k => k !== 'rest');
  function open(s, rng) {
    deal(s, rng);
    s.cards = s.cards.filter(c => by(s, c.id) && !by(s, c.id).hurt);
    const free = f => s.team.filter(m => !m.hurt && !s.cards.some(c => c.id === m.id || c.with === m.id) && f(m)), add = c => s.cards.push({ n: 1, ...c });
    for (const m of s.team) if (m.hurt) m.ache = 0;
    for (const m of free(m => m.ache || (m.fatigue > 58 && rng() < .35))) if (s.cards.length < 2) { m.ache = 0; add({ id: m.id, type: 'hurt' }); }
    for (const m of free(m => m.mood < 35 && rng() < .5)) if (s.cards.length < 2) add({ id: m.id, type: 'mood' });
    for (const want = rng() < .5 ? 2 : 1; s.cards.length < want;) {
      const l = free(m => m.fatigue < 58); if (!l.length) break;
      const m = pickOf(rng, l), P = T.PEOPLE[m.id], x = rng(), o = l.filter(y => y !== m);
      if (x < .3 && o.length && !s.cards.some(c => c.type === 'pair')) add({ id: m.id, type: 'pair', with: pickOf(rng, o).id });
      else { const f = l => l.filter(k => k !== 'rest' && k !== (m.menu === 'rest' ? m.prev : m.menu)), ask = x > .65 ? f(P.likes) : []; add({ id: m.id, type: ask.length ? 'ask' : 'spark', k: pickOf(rng, ask.length ? ask : f(ran(P, m))) }); } // いまと違う練習を言い出す
    }
    for (const m of s.team) m.menu = m.hurt ? 'rest' : m.menu === 'rest' && m.fatigue < 36 ? m.prev || AIM[m.aim].plan[0] : m.menu; // 休んだ人は、元気になったら前の練習に戻す
  }
  /* その割り当てが、札に応えているか */
  const answers = (s, c, plan) => c.type === 'hurt' ? plan[c.id] === 'rest' : c.type === 'mood' ? T.PEOPLE[c.id].likes.concat('rest').includes(plan[c.id]) : c.type === 'pair' ? plan[c.id] !== 'rest' && plan[c.id] === plan[c.with] : plan[c.id] === c.k;
  /* 割り当て plan を、札に応えるように直す */
  function answer(s, plan, list = s.cards) { for (const c of list) if (!answers(s, c, plan)) { if (c.type === 'pair') { if (plan[c.id] === 'rest') plan[c.id] = by(s, c.id).prev || AIM[by(s, c.id).aim].plan[0]; plan[c.with] = plan[c.id]; } else plan[c.id] = c.k || 'rest'; } return plan; }
  function train(s, plan, power, rng) {
    s.power = power; const out = { up: [], hurt: [], jump: [], found: [], same: {}, star: null }, best = m => Object.keys(AB).reduce((a, k) => ab(m, k) > ab(m, a) ? k : a), was = {}, step = v => Math.floor(v / 10);
    /* 結果の主役は1人。p が大きいほど先 */
    const star = (p, id, type, x) => { if (!out.star || p > out.star.p) out.star = { p, id, type, ...x }; };
    for (const m of s.team) { m.menu = m.hurt || !MENU[plan[m.id]] ? 'rest' : plan[m.id]; (out.same[m.menu] ??= []).push(m.id); was[m.id] = Object.fromEntries(Object.keys(AB).map(k => [k, ab(m, k)])); }
    const done = Object.fromEntries(s.team.map(m => [m.id, m.menu])), grow = (m, b, n) => { const o = Math.floor(m.base[b]); m.base[b] = clamp(m.base[b] + n, 0, 99); if (Math.floor(m.base[b]) > o) out.up.push({ id: m.id, b, n: Math.floor(m.base[b]) - o }); };
    const pr = paired(s, done) ? s.pair : null;
    for (const m of s.team) {
      const k = m.menu, P = T.PEOPLE[m.id], v = outlook(s, m, k, power, out.same[k].length - 1, !!pr?.includes(m.id)), tired = m.fatigue; m.fatigue = v.after;
      if (m.hurt) { if (!--m.hurt) { out.up.push({ id: m.id, back: 1 }); star(3, m.id, 'back'); } continue; }
      for (const b in v.gain) grow(m, b, v.gain[b]);
      if (k === 'rest') { if (tired > 50) lift(m, 'trust', 1.5); lift(m, 'mood', (tired > 40 ? 3 : -1)); }
      else { m.prev = k; m.did[k] = (m.did[k] || 0) + 1; if (P.likes.includes(k)) lift(m, 'mood', 1); else if (m.last === k && m.row > 2) lift(m, 'mood', -1.5); if (v.after > 72) lift(m, 'trust', -2);
        const g = P.gift.find(b => !m.found.includes(b) && MENU[k].w[b] >= .5); if (g && m.did[k] >= 3) { m.found.push(g); out.found.push({ id: m.id, b: g }); } }
      m.row = m.last === k ? (m.row || 1) + 1 : 1; m.last = k;
      if (v.risk && rng() < v.risk) m.ache = 1; // 次の半月に「痛めかけ」の札が立つ
    }
    s.cards = s.cards.filter(c => {
      const m = by(s, c.id), ok = answers(s, c, done);
      if (!ok) {
        if (!BAD.includes(c.type)) return false; if (c.n < 2) { c.n = 2; return true; }
        if (c.type === 'hurt') { m.hurt = 2; m.ache = 0; lift(m, 'mood', -10); lift(m, 'trust', -6); out.hurt.push(m.id); star(9, m.id, 'hurt'); } else m.mood = Math.min(m.mood, 18); // 気持ちが底をつき、退部の話へ
        return false;
      }
      if (c.type === 'spark') { if (rng() >= SPARK[power]) { lift(m, 'mood', 2); return true; } for (const b in MENU[c.k].w) grow(m, b, MENU[c.k].w[b] * 6); lift(m, 'mood', 6); out.jump.push(m.id); star(8, m.id, 'spark', { k: Object.keys(AB).reduce((a, x) => ab(m, x) - was[m.id][x] > ab(m, a) - was[m.id][a] ? x : a) }); }
      if (c.type === 'ask') { lift(m, 'mood', 6); lift(m, 'trust', 4); star(4, m.id, 'ok'); }
      if (c.type === 'pair') { const o = by(s, c.with); near(s, c.id, c.with, 12); lift(m, 'mood', 4); lift(o, 'mood', 4); star(6, m.id, 'pair', { with: c.with }); }
      if (BAD.includes(c.type)) { lift(m, 'mood', c.type === 'mood' ? 12 : 3); lift(m, 'trust', 5); m.ache = 0; star(5, m.id, 'care'); }
      return false;
    });
    const b0 = pr && bond(s, ...pr);
    for (const k in out.same) if (k !== 'rest') out.same[k].forEach((a, i) => out.same[k].slice(i + 1).forEach(b => near(s, a, b, (pr?.includes(a) && pr.includes(b) ? 10 : 2) + (DAY[s.day?.d || ''].near || 0))));
    if (pr && b0 < DUO && bond(s, ...pr) >= DUO) star(7.5, pr[0], 'duo', { with: pr[1] });
    for (const m of s.team) { const k = best(m); if (step(ab(m, k)) > step(was[m.id][k])) star(7, m.id, 'up', { k }); }
    if (out.star) { const x = out.star, m = by(s, x.id); x.k ??= best(m); x.from = was[x.id][x.k]; x.to = ab(m, x.k); }
    return out;
  }
  /* 信頼(trust)と気持ち(mood)は、高いほど上がりにくい */
  const lift = (m, k, n) => { m[k] = clamp(m[k] + (n > 0 ? n * clamp((100 - m[k]) / 60, .08, 1) : n)); };
  const near = (s, a, b, n) => { s.bond[pair(a, b)] = clamp(bond(s, a, b) + n); };
  /* おまかせ：疲れた人と悪い札の人は休ませ、ほかは目指す役割の練習を順に回す。良い札に応えるかは監督が決める */
  function auto(s, power = s.power) {
    const day = s.day && s.day.d !== 'rain' ? s.day.k : '';
    const next = raceAt(s.t), out = {};
    for (const m of s.team) { const l = AIM[m.aim].plan, k = l.includes(day) ? day : l[(s.t + s.team.indexOf(m)) % 4], v = outlook(s, m, k, power); out[m.id] = m.hurt || m.fatigue > 55 || v.risk > .03 || (next && m.fatigue > 26) ? 'rest' : k; }
    return answer(s, together(s, out), s.cards.filter(c => BAD.includes(c.type)));
  }
  /* 「大会まで続ける」：割り当てはそのまま。けがが近い人だけ休ませる */
  const same = s => answer(s, Object.fromEntries(s.team.map(m => [m.id, m.hurt || outlook(s, m, m.menu, s.power).risk > .03 ? 'rest' : m.menu === 'rest' ? auto(s)[m.id] : m.menu])), s.cards.filter(c => BAD.includes(c.type)));

  /* ---------- 出来事 ---------- */
  const has = (s, e) => (!e.need || [].concat(e.need).every(id => by(s, id))) && (!e.if || e.if(s, { by: id => by(s, id), bond: (a, b) => bond(s, a, b), low: low(s) }));
  const low = s => s.team.filter(m => m.mood < 22).sort((a, b) => a.mood - b.mood)[0];
  function eventOf(s, rng) {
    const e = T.MAIN.find(e => e.t === s.t && !s.done.includes(e.id) && has(s, e) && choices(s, e).length), l = low(s); if (e) return e;
    if (l && !s.done.includes('quit-' + l.id)) return { ...T.QUIT, id: 'quit-' + l.id, who: l.id };
    const c = T.SMALL.filter(e => !s.done.includes(e.id) && has(s, e)); return c.length && rng() < .75 ? pickOf(rng, c) : null;
  }
  /* 選んだものの結果。hard があれば、相手の信頼がその値に届くかで分かれる */
  function settle(s, e, o) {
    const ok = sure(s, e, o), v = ok ? o : o.ng; s.done.push(e.id); apply(s, v.fx || {}, e.who); return { ok: o.hard ? ok : undefined, r: v.r };
  }
  const sure = (s, e, o) => !o.hard || (by(s, o.hard[0] === '*' ? e.who : o.hard[0])?.trust ?? 0) >= o.hard[1];
  const choices = (s, e) => e.opts.filter(o => !o.only || by(s, o.only));
  /* 夏に引退する3年生の技を、後輩1人が受け継ぐ */
  function inherit(s, from, to) { by(s, to).heir = from; s.log.push({ t: s.t, x: T.PEOPLE[to].call + 'が、' + T.PEOPLE[from].call + 'の「' + T.PEOPLE[from].trait.name + '」を受け継いだ', big: 1 }); }
  /* 夏の終わり。3年生がいなくなる */
  const retire = s => { s.team.filter(m => m.grade > 2).forEach(m => leave(s, m.id, '引退')); if (!by(s, s.capt) && s.team.length) s.capt = s.team.reduce((a, m) => m.trust > a.trust ? m : a).id; };
  function apply(s, fx, self) {
    const on = (d, f) => { for (const id in d || {}) { const m = by(s, id === '*' ? self : id); if (m) f(m, d[id]); } };
    on(fx.t, (m, n) => { lift(m, 'trust', n); }); on(fx.m, (m, n) => { lift(m, 'mood', n); }); on(fx.f, (m, n) => { m.fatigue = clamp(m.fatigue + n); });
    on(fx.x, (m, d) => { for (const b in d) m.base[b] = clamp(m.base[b] + d[b]); }); on(fx.hurt, (m, n) => { m.hurt = n; });
    if (fx.all) for (const m of s.team) { lift(m, 'trust', fx.all[0]); lift(m, 'mood', fx.all[1]); }
    for (const k in fx.b || {}) { const [a, b] = k.split('-'); near(s, a, b, fx.b[k]); }
    if (fx.fame) s.fame = clamp(s.fame + fx.fame); if (fx.set) Object.assign(s.f, fx.set); if (fx.capt) s.capt = fx.capt;
    if (fx.leave) leave(s, fx.leave === '*' ? self : fx.leave, '退部');
  }
  function leave(s, id, why) { const m = by(s, id); if (!m) return; s.team = s.team.filter(x => x !== m); if (s.pair?.includes(id)) s.pair = null; s.cards = s.cards.filter(c => c.id !== id && c.with !== id); s.left.push({ id, why, t: s.t }); s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が' + why }); }

  /* ---------- レース ---------- */
  const CAL = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  const raceAt = (t, s) => { const c = CAL.find(c => c[0] === t); return !c ? null : c[1] === 'nat' && s && !s.f.nat ? 'last' : c[1]; };
  const nextRace = s => { const c = CAL.find(c => c[0] >= s.t); return c ? { id: raceAt(c[0], s), n: c[0] - s.t } : null; };
  const eff = (m, k) => ab(m, k) * (1 - Math.max(0, m.fatigue - 30) / 220) + (m.mood - 50) * .05;
  const fit = (s, id, m, k) => { const w = k === 'ace' ? R.RACES[id].fit : SLOT[k].ab; return Object.keys(w).reduce((a, x) => a + w[x] * eff(m, x), 0); };
  const riders = (s, id) => s.team.filter(m => !m.hurt && !(R.RACES[id].young && m.grade > 2));
  /* すすめの布陣。エースから順に、残った中でいちばん合う人 */
  function lineup(s, id) { let l = riders(s, id); const out = {}; for (const k in SLOT) { const m = l.reduce((a, x) => !a || fit(s, id, x, k) > fit(s, id, a, k) ? x : a, null); out[k] = m ? m.id : null; l = l.filter(x => x !== m); } return out; }
  /* 仲の良さは、走る順で隣どうしの2人だけが効く */
  const ORDER = Object.keys(SLOT), beside = line => { const l = ORDER.map(k => line[k]).filter(Boolean); return l.slice(1).map((b, i) => [l[i], b]); };
  const link = (s, line) => { const l = beside(line); return l.reduce((a, [x, y]) => a + bond(s, x, y), 0) / (l.length || 1); };
  /* 大会。道の上の場所 pos は秒（大きいほど前）。US=自分の学校 top=いちばん強い学校（差はここまでで数える） legs=5人の脚。指示のない小さな大会では、pos は学校の強さそのもの */
  const US = 'うち', CUT = 6, LEAD = 15; // LEAD=先頭に立っても、これ以上は離せない
  /* 1区間の走り方。pace=速さ（相手がゆるむ・ふつう・速くなるとき） pull=引いた人の脚 tail=後ろの人の脚。ゆるむときは攻め、速いときは守るのが得 */
  const HOW = { save: { name: '守る', pace: [-17, -14, -6], pull: 15, tail: 0 }, keep: { name: 'ふつう', pace: [0, 0, 0], pull: 34, tail: 9 }, go: { name: '攻める', pace: [23, 9, 1], pull: 54, tail: 17 } };
  const NEED = 10, DUO = 45; // NEED=いちばん強い学校に置いていかれないために要る力（学校の強さとの差） DUO=合わせ技が使える仲
  /* 大会の前に決まっている、天気と6つの区間。known=下見で分かっている区間（日程で「下見」に止まっていれば、全部と天気） */
  function survey(s, id, rng) {
    const C = R.RACES[id], env = pickOf(rng, C.env), beats = []; if (C.big) for (const at of [0, 0, 1, 1, 2, 3]) beats.push(pickOf(rng, R.BEATS.filter(b => b.at.includes(at) && !beats.includes(b) && (!b.env || b.env === env))));
    const all = !!s.f.scout, a = Math.floor(rng() * 3), b = 3 + Math.floor(rng() * 2); return { env, beats, all, known: beats.map((_, i) => all || i === a || i === b || i === 5) };
  }
  const suits = (r, a) => GEAR[r.gear].ab.includes(a), wear = (r, a) => suits(r, a) ? GEAR[r.gear].cut : r.env === 'rain' && GEAR[r.gear].rain || 1;
  function start(s, id, line, tactic, rng, pre = survey(s, id, rng), gear = 'light') {
    const C = R.RACES[id], r = { id, line, tactic, gear, legs: {}, i: 0, C, env: pre.env, beats: pre.beats, voice: C.big ? 1 : 0, work: {}, bold: [], pos: { [US]: 0 }, sign: 0 };
    for (const k in SLOT) if (line[k]) { r.legs[k] = clamp(Math.round(108 - by(s, line[k]).fatigue * .5), 40, 100); r.work[k] = { id: line[k], won: 0, segs: [] }; }
    r.link = link(s, line); r.power = C.foes.map(([name, p]) => ({ name, p: p + (rng() + rng() + rng() - 1.5) * 4 })); r.top = r.power.reduce((a, f) => f.p > a.p ? f : a);
    for (const f of r.power) r.pos[f.name] = C.big ? 0 : f.p; if (!C.big) r.pos[US] = score(s, r);
    return r;
  }
  /* 小さな大会の、学校の強さ。エースが6割、残りの4人が4割 */
  function score(s, r) {
    const help = ['mt', 'w1', 'w2', 'brk'].reduce((a, k) => a + (r.line[k] ? fit(s, r.id, by(s, r.line[k]), k) : 12), 0) / 4, ace = by(s, r.line.ace);
    return (ace ? fit(s, r.id, ace, 'ace') : 12) * .6 + help * .4 + r.link * .05 + ((r.legs.ace ?? 60) - 60) * .08;
  }
  /* 道の上の集団。前から順に [{ names, gap=先頭との秒差, us }]。6秒より空いたら別の集団とみなす（多すぎるときは、近い集団をまとめる） */
  function groups(r) {
    const l = Object.entries(r.pos).sort((a, b) => b[1] - a[1]); let out;
    for (let cut = CUT; ; cut *= 1.25) { out = []; l.forEach(([n, x], i) => { if (i && l[i - 1][1] - x <= cut) out.at(-1).names.push(n); else out.push({ names: [n], x }); }); if (out.length < 6) break; }
    return out.map(g => ({ names: g.names, gap: Math.round(l[0][1] - g.x), us: g.names.includes(US) }));
  }
  const rank = r => 1 + Object.values(r.pos).filter(x => x > r.pos[US]).length, gap = r => Math.round(r.pos[r.top.name] - r.pos[US]), alive = r => Object.keys(r.legs).filter(k => r.legs[k] > 0);
  /* 区間に入る。いちばん強い学校の様子（-1 ゆるみそう 0 同じ 1 速くなりそう）を決め、まだ前を引いていない1人が、いちばん苦しい人へ水を運ぶ */
  function enter(r, rng) {
    r.sign = r.i ? Math.floor(rng() * 3) - 1 : 0; r.tell = r.sign ? pickOf(rng, R.SIGNS.filter(x => Math.sign(x[0]) === r.sign))[1] : '';
    if (r.i < 3) return null; const k = alive(r).find(k => k !== 'ace' && !r.work[k].segs.length && !r.work[k].water), to = k && alive(r).filter(x => x !== k).sort((a, b) => r.legs[a] - r.legs[b])[0]; if (!to) return null;
    r.work[k].water = 1; r.legs[to] = Math.min(100, r.legs[to] + 12); return { id: r.line[k], to: r.line[to] };
  }
  const traitOn = (c, r, o) => (!c.ab || c.ab.includes(o.ab)) && (!c.env || c.env === r.env) && (!c.final || o.final) && (!c.slot || c.slot.includes(o.s));
  /* その人が、その場面で出せる力。脚が半分を切ると落ちる */
  function force(s, r, k, a, final) {
    const m = by(s, r.line[k]), P = T.PEOPLE[m.id], o = { s: k, ab: a, final };
    return (final ? fit(s, r.id, m, 'ace') : eff(m, a)) + [P.trait, gotOf(m), m.heir ? T.PEOPLE[m.heir].trait : {}].reduce((x, g) => x + (g.on && traitOn(g.on, r, o) ? g.add : 0), 0) + (P.gift.some(b => MIX[a].includes(b)) ? 2 : 0) + (r.link - 30) * .05 - Math.max(0, 50 - r.legs[k]) * .3;
  }
  /* 布陣の役割どおりの仕事は、脚が減りにくい */
  const role = (k, a, how) => k === 'mt' ? a === 'climb' : k === 'brk' ? how === 'go' : k !== 'ace' && ['flat', 'stam'].includes(a), need = r => r.top.p - NEED + r.C.dif + r.sign * 5;
  /* 押す前の見込み。脚の減りは必ずこの通り、差は±5秒。last=引く人が脚を使い切る（最後のひと引き） */
  function look(s, r, k, how) {
    const a = r.beats[r.i].ab, h = HOW[how], cost = Math.round(h.pull * (role(k, a, how) ? .75 : 1) * wear(r, a)), tail = Math.round(h.tail * (a === 'climb' ? 1.4 : 1) * (r.tactic === 'guard' ? .6 : 1) * wear(r, a)), legs = {}, last = r.legs[k] <= cost;
    for (const x of alive(r)) legs[x] = Math.max(0, r.legs[x] - (x === k ? cost : tail));
    const pace = h.pace[r.sign + 1] + (how === 'go' && r.tactic === 'gamble' ? 4 : 0) + (suits(r, a) ? 6 : 0); return { legs, last, d: Math.round((need(r) - force(s, r, k, a) - pace) * .9 - (last ? 9 : 0)) };
  }
  /* 指示を聞く見込み。攻めろ・抑えろは、信頼が無いと聞かない */
  /* 監督の声：1つの大会で1度だけ。その区間は必ず指示が届き、走っている全員の脚が戻る */
  const VOICE = 8; function shout(r) { if (!r.voice) return; r.voice = 0; r.loud = 1; for (const k of alive(r)) r.legs[k] = Math.min(100, r.legs[k] + VOICE); }
  const hears = (s, r, k, how) => { if (r.loud) return 1; const m = by(s, r.line[k]), h = clamp(.34 + m.trust * .006 + hearOf(m) + (s.spec === 'read' ? .07 : 0) + (s.capt === m.id ? .08 : 0) - (how === 'save' && hearOf(m) < 0 ? .1 : 0), .15, .98); return how === 'keep' ? 1 - (1 - h) * .3 : h; };
  /* ほかの学校が1区間ぶん進む。強さの差だけ開く */
  function others(r, rng) { for (const f of r.power) if (f !== r.top) r.pos[f.name] += (f.p - r.top.p) * .4 + (rng() + rng() - 1) * 5; }
  const move = (r, d) => { const was = gap(r); r.pos[US] = Math.min(r.pos[r.top.name] + LEAD, r.pos[US] - d); return gap(r) - was; };
  /* 1区間を走る。聞かなければ、本人の好きな走り方になる */
  function pull(s, r, k, how, rng) {
    const m = by(s, r.line[k]), b = r.beats[r.i], heard = rng() < hears(s, r, k, how), real = heard ? how : how === 'go' || (how === 'keep' && hearOf(m) >= 0) ? 'save' : 'go', from = rank(r), p = look(s, r, k, real), w = r.work[k];
    others(r, rng); const base = Math.round((need(r) - 32 + 14) * .9), d = move(r, p.d + Math.round((rng() * 2 - 1) * 5)), won = Math.max(0, base - d); // won=だれも前で頑張らなかった場合との差
    const out = Object.keys(p.legs).filter(x => p.legs[x] <= 0); Object.assign(r.legs, p.legs); w.won += won; w.segs.push(b.ti); if (p.last) w.last = 1; r.i++; r.loud = 0;
    const to = rank(r), ok = d <= 2; if (heard) lift(m, 'trust', p.last ? 2 : .8); else { lift(m, 'mood', ok ? 4 : -3); r.bold.push({ id: m.id, ok: ok && to < from }); } if (p.last) lift(m, 'mood', 4);
    return { id: m.id, k, how: real, heard, d, won, last: p.last, out: out.filter(x => x !== k).map(x => r.line[x]), ok, from, to, text: !heard ? T.PEOPLE[m.id].solo[ok ? 0 : 1] : real === 'save' ? b.stay : ok ? b.ok : b.ng };
  }
  /* 前を引ける人が1人もいない区間 */
  function alone(r, rng) { others(r, rng); move(r, 22); r.i++; }
  /* 残り5km。mate=残りの脚を全部エースに渡す人（空なら1人で行く） early=早く出る。仲がいい2人は合わせ技になる */
  const duo = (s, r, mate) => !!mate && bond(s, r.line.ace, r.line[mate]) >= DUO;
  function lookEnd(s, r, mate, early) {
    const x = mate ? force(s, r, mate, 'climb') * .08 + r.legs[mate] * .12 + (mate === 'mt' ? 2 : 0) + (duo(s, r, mate) ? 8 : 0) : 0, a = (force(s, r, 'ace', 'climb', true) - (r.top.p - NEED + r.C.dif)) * .8 + (r.tactic === 'push' ? 3 : 0);
    return { d: -Math.round(a + (early ? (r.legs.ace - 42) * .6 + x : 4 + x * .8)), pm: early ? 7 : 3 };
  }
  function shoot(s, r, mate, early, rng) {
    r.sign = 0; others(r, rng); const from = rank(r); if (!(r.legs.ace > 0)) { move(r, 30); return r.end = { d: 30, from, to: rank(r) }; }
    const m = by(s, r.line[mate || 'ace']), heard = rng() < hears(s, r, mate || 'ace', 'go'), e = heard ? early : !early, p = lookEnd(s, r, mate, e), d = move(r, p.d + Math.round((rng() * 2 - 1) * p.pm)), pair = duo(s, r, mate);
    if (mate) { r.work[mate].gave = 1; r.legs[mate] = 0; lift(m, 'trust', 2); if (pair) near(s, r.line.ace, r.line[mate], 6); } r.legs.ace = 0; return r.end = { mate: mate ? r.line[mate] : null, early: e, heard, id: m.id, d, pair, from, to: rank(r) };
  }
  /* 小さな大会は指示なし。布陣の強さと少しの運だけ */
  function finish(s, r, rng) {
    if (!r.C.big) r.pos[US] += (rng() - .4) * 9;
    const n = rank(r), C = r.C, place = n === 1 ? 1 : n + Math.floor(rng() * n), out = { id: r.id, name: C.name, rank: n, place, of: C.foes.length + 1, good: n <= C.goal, ace: r.line.ace, line: ORDER.map(k => r.line[k]).filter(Boolean), t: s.t, work: r.C.big ? Object.entries(r.work).map(([k, w]) => ({ ...w, k, left: r.legs[k] })) : [], end: r.end, gap: gap(r), top: r.top.name, bold: r.bold };
    const rode = new Set(out.line);
    for (const m of s.team) {
      if (rode.has(m.id)) { m.fatigue = clamp(m.fatigue + (C.big ? 24 : 13)); m.base.judge = clamp(m.base.judge + (C.big ? 1.2 : .6)); m.base.mind = clamp(m.base.mind + (C.big ? 1.2 : .6)); lift(m, 'mood', (out.good ? 9 : -3) + (m.out > 1 ? 6 : 0)); lift(m, 'trust', (out.good ? 4 : 0)); m.out = 0; }
      else if (!m.hurt && !(C.young && m.grade > 2)) { m.out++; lift(m, 'mood', -(C.big ? 7 : 3)); lift(m, 'trust', -2); }
    }
    beside(r.line).forEach(([a, b]) => near(s, a, b, 9));
    s.fame = clamp(s.fame + (out.good ? C.fame : 0) + (n === 1 ? 6 : 0)); if (C.keep && n <= KEEP) s.f.keep = true; if (r.id === 'pref' && n <= NAT) s.f.nat = true;
    if (C.big) s.f.scout = 0; s.results.push({ id: out.id, name: C.name, rank: n, place, of: out.of, good: out.good, ace: out.ace, t: s.t }); s.log.push({ t: s.t, x: C.name + '　' + out.of + '校中' + n + '位', big: n <= 3 }); return out;
  }
  const KEEP = 4, NAT = 3; // 部を残す条件：県の大会のどれかで4位以内。夏の県予選で3位以内なら全国
  function next(s) { s.t++; s.day = null; for (const m of s.team) { lift(m, 'mood', (50 - m.mood) * .03); if (m.fatigue < 8) m.fatigue = 8; } }
  return { GEAR, DAY, VOICE, dayRate, play, autoCard, paired, together, survey, suits, shout, inherit, BASE, AB, MIX, MENU, POWER, SPEC, AIM, SLOT, TACTIC, KEEP, NAT, US, clamp, pickOf, by, ab, overall, trustWord, month, bond, newGame, gotOf, talkers, talk, grads, give, outlook, SPARK, cardOf, answers, answer, open, train, auto, same, eventOf, settle, sure, choices, retire, raceAt, nextRace, fit, riders, lineup, beside, link, HOW, DUO, start, groups, rank, gap, alive, enter, look, hears, pull, alone, duo, lookEnd, shoot, finish, next, low };
});
