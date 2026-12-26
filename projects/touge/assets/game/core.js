// 監督編の決まりと数字。画面を持たない。文章は story.js・races.js、画面は ui.js
//   s.t=何回目の半月か(0〜23、4月前半から) s.team=部員 部員 m の base=育つ6つの力 fatigue=疲れ trust=監督への信頼 mood=気持ち hurt=休む残り回数
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./story.js'), require('./races.js'), require('./skills.js')); else root.Core = make(root.Story, root.Races, root.Skills); })(this, function (T, R, K) {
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
  /* 大会の機材。ab=効く区間（引く人も後ろの人も、脚の減りが cut 倍になり、少し速い） rain=雨の日はどの区間でも少し効く */
  const GEAR = { light: { name: '軽い車輪', ab: ['climb'], cut: .72, text: '登りの区間で速く、脚が減りにくい' }, aero: { name: '風切り車輪', ab: ['flat', 'sprint'], cut: .78, text: '平地とスプリントの区間で速く、脚が減りにくい' }, grip: { name: '太いタイヤ', ab: ['tech', 'stam'], cut: .74, rain: .9, text: '下りと粘りの区間で効く。雨の日は、どこでも少し効く' } };
  /* 日程の、止まった日に起きること。gain=伸び own=札の練習だけの伸び rest=体力 mood=気持ち（全員） near=仲の深まり */
  const DAY = { camp: { name: '合同練習', good: 1, gain: 1.2, near: 2 }, coach: { name: '先輩が来る', good: 1, own: 1.35 }, bath: { name: '温泉', good: 1, rest: 14 }, gift: { name: '差し入れ', good: 1, mood: 7 }, scout: { name: '下見', good: 1 }, drill: { name: '特訓', good: 1 }, rain: { name: '雨', in: 1.2, out: .75 }, exam: { name: 'テスト前', gain: .75 }, '': { name: 'ふつう' } };
  const INSIDE = ['tech', 'read'], CARDK = 1.3, DUOK = 1.15; // INSIDE=雨の日に向く練習 CARDK=札の練習の伸び DUOK=2人組の伸び
  const clamp = (x, a = 0, b = 100) => Math.min(b, Math.max(a, x)), sig = x => 1 / (1 + Math.exp(-x)), pickOf = (rng, a) => a[Math.floor(rng() * a.length)];
  const by = (s, id) => s.team.find(m => m.id === id), pair = (a, b) => [a, b].sort().join('-');
  const ab = (m, k) => (m.base[MIX[k][0]] + m.base[MIX[k][1]]) / 2;
  const overall = m => Object.values(m.base).reduce((a, b) => a + b, 0) / 6;
  const trustWord = v => v >= 80 ? '固い' : v >= 62 ? '厚い' : v >= 45 ? 'できてきた' : v >= 28 ? 'まだ薄い' : 'ほとんどない';
  const month = t => (3 + (t >> 1)) % 12 + 1, bond = (s, a, b) => s.bond[pair(a, b)] ?? 20;

  /* ---------- 走り方・コツ・くせ（中身は skills.js） ---------- m.style=走り方 m.known=目覚めた m.knacks=コツ3つまで m.habit=くせ m.perk=くせが変わった持ち味 */
  const stars = m => Math.min(3, m.grade + (m.trust >= 70 ? 1 : 0)), force1 = m => [0, .8, 1, 1.2][stars(m)], styleOf = m => K.STYLE[m.style]; // ★は学年＋信頼
  const perks = m => [...m.knacks.map(k => K.KNACK[k]), ...(m.habit ? [K.HABIT[m.habit]] : []), ...(m.perk ? [K.HABIT[m.perk].good] : [])];
  const shown = m => m.habit === 'hide' ? m.fatigue * .6 : m.fatigue; // 画面に出す疲れ
  /* 遊ぶたびに、だれに何が付くかが変わる。まれなものは1人あたり8分の1 */
  function deck(rng) { const l = Object.keys(K.STYLE), out = []; for (let i = 0; i < 8; i++) { const rare = rng() < .125; out.push(pickOf(rng, l.filter(k => !out.includes(k) && !!K.STYLE[k].rare === rare))); } return out; }
  function newGame(name, spec, rng = () => .5) {
    const st = deck(rng);
    return { name, spec, t: 0, fame: 10, team: T.TEAM.map((m, i) => ({ id: m.id, style: st[i], known: 0, knacks: [], miss: {}, habit: null, perk: null, habitN: 0, eager: 0, grade: m.grade, base: { ...m.base }, trust: m.trust, mood: m.mood, fatigue: 10, hurt: 0, aim: m.aim, did: {}, found: [], menu: AIM[m.aim].plan[0], out: 0 })), left: [], bond: { 'ace-iguchi': 55, 'asahina-kijima': 30 }, cards: [], power: 'mid', results: [], log: [{ t: -1, x: '選手を引退し、母校の監督になる' }], f: {}, done: [], capt: 'ace', talk: {}, hand: [], road: [], day: null, pair: null };
  }

  /* ---------- 月に1人の声かけ（月の後半。3年生は引退まで5回） ---------- */
  const gotOf = m => m.got ? T.TALK[m.id].get[m.got] : {}, hearOf = m => T.PEOPLE[m.id].hear + (gotOf(m).hear || 0) + (m.perk ? K.HABIT[m.perk].good.hear || 0 : 0); // got=3回目で付いた特技(skill)か変化(heart)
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
    const q = 1.27 * dayRate(s, k) * (duo ? DUOK : 1) * p.gain * (1 + .06 * Math.min(3, mates)) * (.85 + m.mood * .003) * (SPEC[s.spec].menu.includes(k) ? 1.2 : 1) * (m.fatigue > 65 ? .65 : 1) * (P.late && s.t >= P.late ? 1.5 : 1) * (m.eager ? 1.35 : 1), gain = {};
    for (const b in M.w) gain[b] = q * M.w[b] * (P.gift.includes(b) ? 1.4 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15);
    const after = clamp(m.fatigue + p.tire * M.tire * (m.perk && K.HABIT[m.perk].good.tire || 1) - 5);
    return { gain, after, risk: after > 62 ? clamp((after - 62) * .011, .02, .4) * (P.frail && !gotOf(m).sound ? 1.5 : 1) : 0 };
  }
  /* ---------- 日程の札 ---------- */
  /* 今回の日（s.day）による、この練習の伸び */
  function dayRate(s, k) { if (!s.day) return 1; const d = DAY[s.day.d], own = k === s.day.k; return (own ? CARDK * (d.own || 1) : 1) * (d.gain || 1) * (d.in ? (INSIDE.includes(k) ? d.in : d.out) : 1); }
  /* 道 s.road[半月]=[前・中・後の3日] と、手札4枚 s.hand=[{ n=進む日数 k=伸びる練習 }] を用意する */
  function deal(s, rng) {
    s.hand ??= []; s.road ??= []; s.pair ??= null; s.day = null; s.drillAt ??= [2, 6, 10, 17].map(t => t + Math.floor(rng() * 3)); // 特訓は1年に4回
    for (let t = s.t; t < Math.min(24, s.t + 2); t++) if (!s.road[t]) {
      const c = CAL.find(c => c[0] >= t), near = c && c[0] - t < 2 && R.RACES[c[1]].big, l = [near && rng() < .6 ? 'scout' : pickOf(rng, ['camp', 'coach', 'bath', 'gift']), rng() < .6 ? pickOf(rng, ['rain', 'exam']) : '', rng() < .25 ? pickOf(rng, ['camp', 'bath', 'gift']) : ''], out = [];
      while (l.length) out.push(l.splice(Math.floor(rng() * l.length), 1)[0]); if (s.drillAt.includes(t)) { const i = Math.floor(rng() * 3); out[out[i] === 'scout' ? (i + 1) % 3 : i] = 'drill'; } s.road[t] = out;
    }
    while (s.hand.length < 4) { const n = 1 + Math.floor(rng() * 3), l = Object.keys(MENU).filter(k => k !== 'rest' && !s.hand.some(c => c.k === k)); s.hand.push({ n: s.hand.filter(c => c.n === n).length > 1 ? n % 3 + 1 : n, k: pickOf(rng, l) }); }
  }
  /* 札を使う。止まった日のことが起きる */
  function play(s, i) {
    const c = s.hand.splice(i, 1)[0], d = s.road[s.t][c.n - 1], D = DAY[d]; s.day = { ...c, d };
    for (const m of s.team) { if (D.rest) m.fatigue = clamp(m.fatigue - D.rest); if (D.mood) lift(m, 'mood', D.mood); } if (d === 'scout') s.f.scout = 1; return s.day;
  }
  /* 特訓：3人が、別々のコツに挑むと名乗り出る。くせのある子は、くせを直すこともある（必ず直る） */
  function drills(s, rng) {
    const l = s.team.filter(m => !m.hurt), out = [];
    while (out.length < 3 && l.length) {
      const m = l.splice(Math.floor(rng() * l.length), 1)[0]; if (m.habit && rng() < .6) { out.push({ id: m.id, cure: m.habit, p: 1 }); continue; }
      const free = Object.keys(K.KNACK).filter(k => !m.knacks.includes(k) && !out.some(o => o.k === k)), own = free.filter(k => K.KNACK[k].aim.includes(m.aim)), k = pickOf(rng, own.length ? own : free), a = K.KNACK[k].up.reduce((x, b) => x + m.base[b], 0) / 2;
      out.push({ id: m.id, k, p: clamp(.45 + (a - 45) * .012 + (m.mood - 50) * .003 + (m.miss[k] || 0) * .2, .2, .9) });
    }
    return out;
  }
  /* 失敗しても力は少し伸び、次は覚えやすい。疲れるが、けがはしない */
  function drill(s, o, rng) {
    const m = by(s, o.id), ok = rng() < o.p; m.fatigue = clamp(m.fatigue + (ok ? 8 : 12)); lift(m, 'trust', 3); if (o.cure) { m.habit = null; m.habitN = 0; lift(m, 'mood', 8); return { ok: true }; }
    for (const b of K.KNACK[o.k].up) grow1(m, b, ok ? 2.5 : 1.5); if (!ok) { m.miss[o.k] = (m.miss[o.k] || 0) + 1; return { ok }; } lift(m, 'mood', 8); return { ok, full: !learn(s, o.id, o.k) };
  }
  /* コツを覚える。3つ持っていれば覚えられず、drop を忘れてから覚える */
  function learn(s, id, k, drop) { const m = by(s, id); if (drop) m.knacks = m.knacks.filter(x => x !== drop); if (m.knacks.length > 2) return false; m.knacks.push(k); s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が、コツ「' + K.KNACK[k].n + '」を覚えた' }); return true; }
  /* 続けて進めるときの札 */
  const autoCard = s => { const tired = s.team.reduce((a, m) => a + m.fatigue, 0) / (s.team.length || 1), v = c => ({ camp: 3, coach: 3.2, bath: tired > 32 ? 3 : 1, gift: 1.6, scout: 2.4, drill: 3.6, rain: -2, exam: -2 }[s.road[s.t][c.n - 1]] || 0) + s.team.filter(m => AIM[m.aim].plan.includes(c.k)).length * .15; return s.hand.reduce((a, c, i) => v(c) > v(s.hand[a]) ? i : a, 0); };
  /* 2人組：同じ練習をしていれば成り立つ */
  const paired = (s, plan) => !!s.pair && s.pair.every(id => by(s, id) && !by(s, id).hurt) && plan[s.pair[0]] !== 'rest' && plan[s.pair[0]] === plan[s.pair[1]];
  /* 2人組の練習をそろえる。lead=この人に合わせる */
  function together(s, plan, lead) { if (!s.pair) return plan; const [a, b] = s.pair[1] === lead ? [s.pair[1], s.pair[0]] : s.pair; if (plan[a] !== 'rest' && plan[b] !== 'rest') plan[b] = plan[a]; return plan; }
  /* 半月の初め。1〜2人に「札」が立つ。
     良い札（放っておくと消える）：ask=この練習をやりたい pair=with の人と同じ練習をしたい
     悪い札（放っておくと n が2になって残り、もう1回でけが・退部の話へ）：hurt=痛めかけ mood=元気がない */
  const BAD = ['hurt', 'mood'];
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
      const m = pickOf(rng, l), P = T.PEOPLE[m.id], o = l.filter(y => y !== m);
      if (rng() < .3 && o.length && !s.cards.some(c => c.type === 'pair')) add({ id: m.id, type: 'pair', with: pickOf(rng, o).id });
      else { const f = l => l.filter(k => k !== 'rest' && k !== (m.menu === 'rest' ? m.prev : m.menu)), ask = f(P.likes); add({ id: m.id, type: 'ask', k: pickOf(rng, ask.length ? ask : f(ran(P, m))) }); } // いまと違う練習を言い出す
    }
    for (const m of s.team) m.menu = m.hurt ? 'rest' : m.menu === 'rest' && m.fatigue < 36 ? m.prev || AIM[m.aim].plan[0] : m.menu; // 休んだ人は、元気になったら前の練習に戻す
  }
  /* その割り当てが、札に応えているか */
  const answers = (s, c, plan) => c.type === 'hurt' ? plan[c.id] === 'rest' : c.type === 'mood' ? T.PEOPLE[c.id].likes.concat('rest').includes(plan[c.id]) : c.type === 'pair' ? plan[c.id] !== 'rest' && plan[c.id] === plan[c.with] : plan[c.id] === c.k;
  /* 割り当て plan を、札に応えるように直す */
  function answer(s, plan, list = s.cards) { for (const c of list) if (!answers(s, c, plan)) { if (c.type === 'pair') { if (plan[c.id] === 'rest') plan[c.id] = by(s, c.id).prev || AIM[by(s, c.id).aim].plan[0]; plan[c.with] = plan[c.id]; } else plan[c.id] = c.k || 'rest'; } return plan; }
  function train(s, plan, power, rng) {
    s.power = power; const out = { up: [], hurt: [], found: [], same: {}, star: null }, best = m => Object.keys(AB).reduce((a, k) => ab(m, k) > ab(m, a) ? k : a), was = {}, step = v => Math.floor(v / 10), st0 = Object.fromEntries(s.team.map(m => [m.id, stars(m)]));
    /* 結果の主役は1人。p が大きいほど先 */
    const star = (p, id, type, x) => { if (!out.star || p > out.star.p) out.star = { p, id, type, ...x }; };
    for (const m of s.team) { m.menu = m.hurt || !MENU[plan[m.id]] ? 'rest' : plan[m.id]; (out.same[m.menu] ??= []).push(m.id); was[m.id] = Object.fromEntries(Object.keys(AB).map(k => [k, ab(m, k)])); }
    const done = Object.fromEntries(s.team.map(m => [m.id, m.menu])), grow = (m, b, n) => { const o = Math.floor(m.base[b]); m.base[b] = clamp(m.base[b] + n, 0, 99); if (Math.floor(m.base[b]) > o) out.up.push({ id: m.id, b, n: Math.floor(m.base[b]) - o }); };
    const pr = paired(s, done) ? s.pair : null;
    for (const m of s.team) {
      const k = m.menu, P = T.PEOPLE[m.id], v = outlook(s, m, k, power, out.same[k].length - 1, !!pr?.includes(m.id)), tired = m.fatigue; m.fatigue = v.after;
      if (m.hurt) { if (!--m.hurt) { out.up.push({ id: m.id, back: 1 }); star(3, m.id, 'back'); } continue; }
      for (const b in v.gain) grow(m, b, v.gain[b]); if (k !== 'rest') { m.eager = 0; m.did ??= {}; m.did[k] = (m.did[k] || 0) + 1; }
      if (k !== 'rest' && power === 'high' && tired > 45 && !m.habit && !m.perk && s.team.filter(x => x.habit).length < 2 && rng() < .25) { m.habit = 'hide'; m.habitN = 0; out.habit = m.id; }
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
      if (c.type === 'ask') { lift(m, 'mood', 6); lift(m, 'trust', 4); star(4, m.id, 'ok'); }
      if (c.type === 'pair') { const o = by(s, c.with); near(s, c.id, c.with, 12); lift(m, 'mood', 4); lift(o, 'mood', 4); star(6, m.id, 'pair', { with: c.with }); }
      if (BAD.includes(c.type)) { lift(m, 'mood', c.type === 'mood' ? 12 : 3); lift(m, 'trust', 5); m.ache = 0; star(5, m.id, 'care'); }
      return false;
    });
    const b0 = pr && bond(s, ...pr);
    for (const k in out.same) if (k !== 'rest') out.same[k].forEach((a, i) => out.same[k].slice(i + 1).forEach(b => near(s, a, b, (pr?.includes(a) && pr.includes(b) ? 10 : 2) + (DAY[s.day?.d || ''].near || 0))));
    if (pr && b0 < DUO && bond(s, ...pr) >= DUO) star(7.5, pr[0], 'duo', { with: pr[1] });
    for (const m of s.team) { const k = best(m); if (step(ab(m, k)) > step(was[m.id][k])) star(7, m.id, 'up', { k }); if (m.known && stars(m) > st0[m.id]) star(8, m.id, 'rank'); }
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
  const FAST = { pace: 20, pull: 1, tail: 1 }; // 限界崩壊の2区間目
  const HOW = { save: { name: '守る', pace: [-17, -14, -6], pull: 15, tail: 0 }, keep: { name: 'ふつう', pace: [0, 0, 0], pull: 34, tail: 9 }, go: { name: '攻める', pace: [23, 9, 1], pull: 54, tail: 17 } };
  const NEED = 10, DUO = 45; // NEED=いちばん強い学校に置いていかれないために要る力（学校の強さとの差） DUO=合わせ技が使える仲
  /* 大会の前に決まっている、天気と6つの区間。known=下見で分かっている区間（日程で「下見」に止まっていれば、全部と天気） */
  function survey(s, id, rng) {
    const C = R.RACES[id], env = pickOf(rng, C.env), beats = []; if (C.big) for (const at of [0, 0, 1, 1, 2, 3]) beats.push(pickOf(rng, R.BEATS.filter(b => b.at.includes(at) && !beats.includes(b) && (!b.env || b.env === env))));
    const all = !!s.f.scout, a = Math.floor(rng() * 3), b = 3 + Math.floor(rng() * 2); return { env, beats, all, known: beats.map((_, i) => all || i === a || i === b || i === 5) };
  }
  const suits = (r, a) => GEAR[r.gear].ab.includes(a), wear = (r, a) => suits(r, a) ? GEAR[r.gear].cut : r.env === 'rain' && GEAR[r.gear].rain || 1;
  function start(s, id, line, rng, pre = survey(s, id, rng), gear = 'light') {
    const C = R.RACES[id], r = { id, line, gear, used: {}, woke: [], fore: [], legs: {}, i: 0, C, env: pre.env, beats: pre.beats, voice: C.big ? 1 : 0, work: {}, bold: [], pos: { [US]: 0 }, sign: 0 };
    for (const k in SLOT) if (line[k]) { r.legs[k] = clamp(Math.round(108 - by(s, line[k]).fatigue * .5), 40, 100); r.work[k] = { id: line[k], won: 0, segs: [], pulls: [], spent: 0 }; }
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
  /* 区間の前と後で、よその学校がどう動いたか。past=抜いた met=追いついた shed=ちぎった lost=行かれた came=追いつかれた（どれも学校の名前） */
  function shift(old, now) {
    const at = (G, n) => Math.sign(G.findIndex(g => g.names.includes(n)) - G.findIndex(g => g.us)), out = { past: [], met: [], shed: [], lost: [], came: [] };
    for (const n of old.flatMap(g => g.names)) { if (n === US) continue; const a = at(old, n), b = at(now, n); if (a === b) continue; out[a < 0 ? (b ? 'past' : 'met') : b < 0 ? 'lost' : b ? 'shed' : 'came'].push(n); }
    return out;
  }
  /* 前の大会や練習を思い出すひと言の種類。無ければ null（gone=前は途中で離れた bench=前は応援だった knack=コツが効く区間 did=何度もやった練習） */
  function recall(r, m, ab) {
    if (m.fell) return ['gone']; if (m.sat) return ['bench']; const k = m.knacks.find(k => K.KNACK[k].ab === ab || (K.KNACK[k].rain && r.env === 'rain')); if (k) return ['knack', K.KNACK[k].n];
    return (m.did?.[ab] || 0) > 3 ? ['did', MENU[ab].name] : null;
  }
  /* 区間に入る。いちばん強い学校の様子（-1 ゆるみそう 0 同じ 1 速くなりそう）を決め、まだ前を引いていない1人が、いちばん苦しい人へ水を運ぶ */
  function enter(r, rng) {
    r.sign = r.fore.length ? r.fore.shift() : r.i ? Math.floor(rng() * 3) - 1 : 0; r.tell = r.sign ? pickOf(rng, R.SIGNS.filter(x => Math.sign(x[0]) === r.sign))[1] : '';
    if (r.i < 3) return null; const k = alive(r).find(k => k !== 'ace' && !r.work[k].segs.length && !r.work[k].water), to = k && alive(r).filter(x => x !== k).sort((a, b) => r.legs[a] - r.legs[b])[0]; if (!to) return null;
    r.work[k].water = 1; r.legs[to] = Math.min(100, r.legs[to] + 12); return { id: r.line[k], to: r.line[to] };
  }
  const traitOn = (c, r, o) => (!c.ab || c.ab.includes(o.ab)) && (!c.env || c.env === r.env) && (!c.final || o.final) && (!c.slot || c.slot.includes(o.s));
  /* 隣の人との仲（高いほう） */
  const beat = (s, r, k) => Math.max(0, ...beside(r.line).filter(p => p.includes(r.line[k])).map(p => bond(s, ...p)));
  /* コツ・くせ・持ち味の秒の足し。how=走り方 */
  const extra = (s, r, k, a, how, final) => perks(by(s, r.line[k])).reduce((x, p) => x + (p.add && (p.final ? final : !final && (p.how ? p.how === how : p.bond ? beat(s, r, k) >= DUO : p.ab === a || p.rain && r.env === 'rain')) ? p.add : 0), 0);
  /* 走り方の効き目を決める、いまの場面 */
  function scene(s, r, k) {
    const at = i => r.beats[i]?.ab || (i === r.beats.length ? 'climb' : ''), G = groups(r), me = G.findIndex(g => g.us), b = r.beats[r.i];
    return { ab: b.ab, wind: !!b.wind, i: r.i, prev: at(r.i - 1), next: at(r.i + 1), sign: r.sign, rain: r.env === 'rain', first: !r.beats.slice(0, r.i).some(x => x.ab === 'climb'), front: me ? G[me - 1].names.length : 0, rank: rank(r), bond: beat(s, r, k), gone: gone(r).length, empty: r.legs[k] <= 34, used: r.work[k].spent };
  }
  const gone = r => Object.keys(r.legs).filter(k => !(r.legs[k] > 0));
  /* いま走り方を使えるか。1つの大会で1人1度だけ */
  function canOwn(s, r, k) { const m = by(s, r.line[k]), D = styleOf(m); return !!m.known && !r.used[k] && !D.end && (m.style === 'phoenix' ? r.legs[k] <= 34 : r.legs[k] > 0) && (D.to === 'gone' ? gone(r).length > 0 : D.to !== 'men' || alive(r).length > 1); }
  /* 前を引ける人（不死鳥の一踏は、脚が尽きていても引ける） と、走り方の相手に選べる人 */
  const pullers = (s, r) => Object.keys(r.legs).filter(k => r.legs[k] > 0 || canOwn(s, r, k)), targets = (s, r, k) => { const D = styleOf(by(s, r.line[k])); return !D.to ? [] : D.to === 'gone' ? gone(r) : alive(r).filter(x => x !== k); };
  const isOwn = how => how.slice(0, 3) === 'own';
  /* その人が、その場面で出せる力。脚が半分を切ると落ちる */
  function force(s, r, k, a, final) {
    const m = by(s, r.line[k]), P = T.PEOPLE[m.id], o = { s: k, ab: a, final };
    return (final ? fit(s, r.id, m, 'ace') : eff(m, a)) + [P.trait, gotOf(m), m.heir ? T.PEOPLE[m.heir].trait : {}].reduce((x, g) => x + (g.on && traitOn(g.on, r, o) ? g.add : 0), 0) + (P.gift.some(b => MIX[a].includes(b)) ? 2 : 0) + (r.link - 30) * .05 - Math.max(0, 50 - r.legs[k]) * .3;
  }
  /* 布陣の役割どおりの仕事は、脚が減りにくい */
  const role = (k, a, how) => k === 'mt' ? a === 'climb' : k === 'brk' ? how === 'go' : k !== 'ace' && ['flat', 'stam'].includes(a), need = r => r.top.p - NEED + r.C.dif + r.sign * 5;
  /* 押す前の見込み。脚の減りは必ずこの通り、差は±5秒。last=引く人が脚を使い切る（最後のひと引き）
     how='own' か 'own:相手' は走り方。当たり外れのある技は odds に当たる見込みが入り、d は平均（hit を渡すと、その時の秒） */
  function look(s, r, k, how, hit) {
    const a = r.beats[r.i].ab, h = HOW[how] || HOW.keep, m = by(s, r.line[k]), D = styleOf(m), S = force1(m), P = perks(m), own = isOwn(how), odds = own && D.odds ? D.odds(S) : 0;
    if (odds && hit === undefined) { const x = look(s, r, k, how, 1), y = look(s, r, k, how, 0); return { ...x, odds, d: Math.round(x.d * odds + y.d * (1 - odds)) }; }
    const e = own ? D.f(scene(s, r, k), S, hit) : how === 'chain' ? { ...FAST, pace: FAST.pace * S } : null, mul = P.reduce((x, p) => x * (p.cut && p.ab === a ? p.cut : p.cost || 1), 1) * (r.ease || 1) * (role(k, a, how) ? .75 : 1) * wear(r, a), to = own ? how.slice(4) || (D.to && targets(s, r, k)[0]) : '';
    const cost = how === 'chain' ? 100 : Math.round(h.pull * (e?.pull ?? 1) * mul), tail = Math.round(h.tail * (e?.tail ?? 1) * (a === 'climb' ? 1.4 : 1) * wear(r, a)), legs = {}, last = r.legs[k] <= cost, back = (x, n) => { legs[x] = Math.min(100, (legs[x] || 0) + n); };
    for (const x of alive(r)) legs[x] = Math.max(0, r.legs[x] - (x === k ? cost : tail)); legs[k] ??= 0;
    if (e?.heal) for (const x in legs) if (x !== k && legs[x]) back(x, e.heal); if (e?.gift && to) back(to, e.gift); if (e?.back) back(k, e.back); if (e?.back1) { legs[to] = e.back1; legs[k] = 0; }
    const pace = (e ? e.pace || 0 : h.pace[r.sign + 1]) + (suits(r, a) ? 6 : 0) + (r.echo || 0) + extra(s, r, k, a, how); return { legs, last, e, to, d: Math.round((need(r) - force(s, r, k, a) - pace) * .9 - (last ? 9 + P.reduce((x, p) => x + (p.last || 0), 0) : 0)) };
  }
  /* 指示を聞く見込み。攻めろ・抑えろは、信頼が無いと聞かない */
  /* 監督の声：1つの大会で1度だけ。その区間は必ず指示が届き、走っている全員の脚が戻る */
  const VOICE = 8; function shout(r) { if (!r.voice) return; r.voice = 0; r.loud = 1; for (const k of alive(r)) r.legs[k] = Math.min(100, r.legs[k] + VOICE); }
  const hears = (s, r, k, how) => { if (r.loud || how === 'chain') return 1; const m = by(s, r.line[k]), own = isOwn(how), h = clamp(.34 + (own ? m.style === 'baton' ? 1 : .12 : 0) + (how === 'save' && m.habit ? K.HABIT[m.habit].hear || 0 : 0) + m.trust * .006 + hearOf(m) + (s.spec === 'read' ? .07 : 0) + (s.capt === m.id ? .08 : 0) - (how === 'save' && hearOf(m) < 0 ? .1 : 0), .15, .98); return how === 'keep' ? 1 - (1 - h) * .3 : h; };
  /* ほかの学校が1区間ぶん進む。強さの差だけ開く */
  function others(r, rng) { for (const f of r.power) if (f !== r.top) r.pos[f.name] += (f.p - r.top.p) * .4 + (rng() + rng() - 1) * 5; }
  const move = (r, d) => { const was = gap(r); r.pos[US] = Math.min(r.pos[r.top.name] + LEAD, r.pos[US] - d); return gap(r) - was; };
  /* 1区間を走る。聞かなければ、本人の好きな走り方になる */
  function pull(s, r, k, how, rng) {
    const m = by(s, r.line[k]), D = styleOf(m), b = r.beats[r.i], heard = rng() < hears(s, r, k, how), real = heard ? how : how === 'go' || (how !== 'save' && hearOf(m) >= 0) ? 'save' : 'go', from = rank(r), w = r.work[k]; let own = isOwn(real), hit = own && D.odds ? +(rng() < D.odds(force1(m))) : undefined, p = look(s, r, k, real, hit), wake = false;
    /* 目覚め：使いどきの場面で引かせると、見込みより良い結果になる。初めての大会では、必ず1人 */
    if (!m.known && !D.end && r.woke.length < 2 && heard && how !== 'chain' && ((D.on(scene(s, r, k)) && rng() < (s.f.woke ? .45 : r.i > 1 ? 1 : .5)) || (!s.f.woke && r.i === 5))) { m.known = 1; const q = canOwn(s, r, k) ? look(s, r, k, 'own', 1) : p; m.known = 0; wakeUp(s, r, m); wake = own = true; p = { ...p, e: q.e, d: Math.min(p.d - 6, q.d), legs: Object.fromEntries(Object.keys(q.legs).map(x => [x, Math.max(p.legs[x] || 0, q.legs[x])])) }; if (p.legs[k] > 0) p.last = false; }
    others(r, rng); const base = Math.round((need(r) - 32 + 14) * .9), d = move(r, p.d + Math.round((rng() * 2 - 1) * 5)), won = Math.max(0, base - d); // won=だれも前で頑張らなかった場合との差
    const out = Object.keys(p.legs).filter(x => p.legs[x] <= 0); w.spent += Math.max(0, r.legs[k] - p.legs[k]); Object.assign(r.legs, p.legs); w.won += won; w.segs.push(b.ti); if (p.last) w.last = 1; w.pulls.push({ ab: b.ab, how: real, d }); r.i++; r.loud = 0; r.echo = own ? p.e?.echo || 0 : 0; r.ease = own ? p.e?.ease || 0 : 0; r.chain = own && !wake && p.e?.chain ? k : null;
    if (own) { r.used[k] = 1; w.own = 1; if (p.e?.sure) r.loud = 1; if (p.e?.fore) r.fore = [0, 0].map(() => Math.floor(rng() * 3) - 1).slice(0, r.beats.length - r.i); }
    const to = rank(r), ok = d <= 2; if (heard) lift(m, 'trust', p.last ? 2 : .8); else { lift(m, 'mood', ok ? 4 : -3); w.bold = 1; r.bold.push({ id: m.id, ok: ok && to < from }); } if (p.last) lift(m, 'mood', 4);
    return { id: m.id, k, how: real, heard, d, won, own, wake, hit, to: p.to && r.line[p.to], last: p.last, out: out.filter(x => x !== k).map(x => r.line[x]), ok, from, now: to, text: !heard ? T.PEOPLE[m.id].solo[ok ? 0 : 1] : real === 'save' ? b.stay : ok ? b.ok : b.ng };
  }
  function wakeUp(s, r, m) { m.known = 1; s.f.woke = 1; r.woke.push(m.id); lift(m, 'mood', 12); lift(m, 'trust', 5); s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'の走り方「' + styleOf(m).n + '」が目覚めた', big: 1 }); }
  /* 前を引ける人が1人もいない区間 */
  function alone(r, rng) { r.fore.length = 0; r.chain = null; others(r, rng); move(r, 22); r.i++; }
  /* 残り5km。mate=残りの脚を全部エースに渡す人（空なら1人で行く） early=早く出る。仲がいい2人は合わせ技になる */
  const duo = (s, r, mate) => !!mate && bond(s, r.line.ace, r.line[mate]) >= DUO;
  /* 最後の5kmだけの走り方は、目覚めていれば自動で使う */
  const lastOwn = (s, r, k) => { const m = by(s, r.line[k]); return !!m.known && !r.used[k] && styleOf(m).end === (k === 'ace' ? 'ace' : 'mate'); };
  function lookEnd(s, r, mate, early) {
    const x = mate ? force(s, r, mate, 'climb') * .08 + r.legs[mate] * .12 + (mate === 'mt' ? 2 : 0) + (duo(s, r, mate) ? 8 : 0) + (lastOwn(s, r, mate) ? K.STYLE.cannon.last(force1(by(s, r.line[mate])), r.legs[mate]) : 0) : 0, a = (force(s, r, 'ace', 'climb', true) + extra(s, r, 'ace', 'climb', '', true) - (r.top.p - NEED + r.C.dif)) * .8 + 3 + (lastOwn(s, r, 'ace') ? K.STYLE.bolt.last(force1(by(s, r.line.ace))) : 0);
    return { d: -Math.round(a + (early ? (r.legs.ace - 42) * .6 + x : 4 + x * .8)), pm: early ? 7 : 3 };
  }
  function shoot(s, r, mate, early, rng) {
    r.sign = 0; others(r, rng); const from = rank(r); if (!(r.legs.ace > 0)) { move(r, 30); return r.end = { d: 30, from, to: rank(r) }; }
    const own = [], wake = []; for (const k of ['ace', mate].filter(Boolean)) { const x = by(s, r.line[k]); if (styleOf(x).end !== (k === 'ace' ? 'ace' : 'mate')) continue; if (!x.known && r.woke.length < 2 && rng() < (s.f.woke ? .5 : 1)) { wakeUp(s, r, x); wake.push(x.id); } if (x.known) own.push(x.id); }
    const m = by(s, r.line[mate || 'ace']), heard = rng() < hears(s, r, mate || 'ace', 'go'), e = heard ? early : !early, p = lookEnd(s, r, mate, e), d = move(r, p.d + Math.round((rng() * 2 - 1) * p.pm)), pair = duo(s, r, mate);
    if (mate) { r.work[mate].gave = 1; r.legs[mate] = 0; lift(m, 'trust', 2); if (pair) near(s, r.line.ace, r.line[mate], 6); } r.legs.ace = 0; for (const id of own) r.used[ORDER.find(k => r.line[k] === id)] = 1; return r.end = { own, wake, mate: mate ? r.line[mate] : null, early: e, heard, id: m.id, d, pair, from, to: rank(r) };
  }
  /* 小さな大会は指示なし。布陣の強さと少しの運だけ */
  function finish(s, r, rng) {
    if (!r.C.big) r.pos[US] += (rng() - .4) * 9;
    const n = rank(r), C = r.C, place = n === 1 ? 1 : n + Math.floor(rng() * n), out = { id: r.id, name: C.name, rank: n, place, of: C.foes.length + 1, good: n <= C.goal, ace: r.line.ace, line: ORDER.map(k => r.line[k]).filter(Boolean), t: s.t, woke: r.woke, grew: {}, learned: [], full: [], work: r.C.big ? Object.entries(r.work).map(([k, w]) => ({ ...w, k, left: r.legs[k] })) : [], end: r.end, gap: gap(r), top: r.top.name, bold: r.bold };
    const rode = new Set(out.line);
    for (const m of s.team) {
      if (rode.has(m.id)) { m.fatigue = clamp(m.fatigue + (C.big ? 24 : 13)); raceGrow(s, r, m, out); lift(m, 'mood', (out.good ? 9 : -3) + (m.out > 1 ? 6 : 0)); lift(m, 'trust', (out.good ? 4 : 0)); m.out = 0; }
      else if (!m.hurt && !(C.young && m.grade > 2)) { m.out++; m.eager = 1; lift(m, 'mood', -(C.big ? 3 : 1)); lift(m, 'trust', -1); }
    }
    if (C.big) for (const m of s.team) { m.fell = +!!r.work[ORDER.find(k => r.line[k] === m.id)]?.last; m.sat = +!rode.has(m.id); }
    if (C.big) for (const k of ORDER) if (r.line[k]) after(s, r, k, out, rng); beside(r.line).forEach(([a, b]) => near(s, a, b, 9));
    if (C.big && !s.f.woke && r.line.ace) { wakeUp(s, r, by(s, r.line.ace)); out.late = r.line.ace; } // 初めての大会では、だれかが必ず目覚める
    s.fame = clamp(s.fame + (out.good ? C.fame : 0) + (n === 1 ? 6 : 0)); if (C.keep && n <= KEEP) s.f.keep = true; if (r.id === 'pref' && n <= NAT) s.f.nat = true;
    if (C.big) s.f.scout = 0; s.results.push({ id: out.id, name: C.name, rank: n, place, of: out.of, good: out.good, ace: out.ace, t: s.t }); s.log.push({ t: s.t, x: C.name + '　' + out.of + '校中' + n + '位', big: n <= 3 }); return out;
  }
  /* 大会で走ると、大きく伸びる。したことで伸びる力が変わる */
  function raceGrow(s, r, m, out) {
    const k = ORDER.find(k => r.line[k] === m.id), w = r.work[k], big = r.C.big, x = { judge: big ? 1.2 : .6, mind: big ? 1.2 : .6 }, add = (b, n) => { x[b] = (x[b] || 0) + n; }, g = out.grew[m.id] = [];
    if (!big) for (const a in r.C.fit) MIX[a].forEach(b => add(b, r.C.fit[a] * 1.6));
    else { for (const p of w.pulls) MIX[p.ab].forEach(b => add(b, p.how === 'save' ? 1 : 1.7)); if (w.last) add('mind', 2); if (w.water) add('judge', 1.2); if (w.gave) add('stam', 2); if (k === 'ace') MIX.climb.forEach(b => add(b, 2.2)); if (!w.segs.length) add('stam', 1.2); }
    for (const b in x) { const o = Math.floor(m.base[b]); grow1(m, b, x[b] * (T.PEOPLE[m.id].gift.includes(b) ? 1.3 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15)); if (Math.floor(m.base[b]) > o) g.push({ b, n: Math.floor(m.base[b]) - o }); }
  }
  /* 大会での、コツの覚え方。1人1つ・1大会2人まで。外れるたびに、次は覚えやすい */
  const DID = { foot: (r, w) => w.pulls.filter(p => p.ab === 'climb').length > 1 && !w.last, wind: (r, w) => w.pulls.filter(p => p.ab === 'flat').length > 1, wet: (r, w) => r.env === 'rain' && !w.last && w.pulls.length > 0, dash: (r, w) => w.pulls.some(p => p.how === 'go' && p.d < 0), hold: (r, w) => w.pulls.some(p => p.how === 'save') && rank(r) <= 4, part: (r, w) => !!w.last, sync: (r, w, k) => !!r.end?.pair && r.end.mate === r.line[k], nerve: (r, w, k) => k === 'ace' && r.pos[US] > r.pos[r.top.name] };
  const chance = (m, k, id) => clamp((id === 'nat' ? .6 : .4) + (m.miss[k] || 0) * .2, 0, 1);
  function after(s, r, k, out, rng) {
    const m = by(s, r.line[k]), w = r.work[k], e = r.end || {}, l = Object.keys(DID).filter(x => !m.knacks.includes(x) && DID[x](r, w, k));
    if (l.length && out.learned.length + out.full.length < 2) { const x = pickOf(rng, l); if (rng() < chance(m, x, r.id)) { if (learn(s, m.id, x)) out.learned.push({ id: m.id, k: x }); else out.full.push({ id: m.id, k: x }); } else m.miss[x] = (m.miss[x] || 0) + 1; }
    if (m.habit) { if ((out.good || w.pulls.some(p => p.d < 0)) && ++m.habitN > 2) { m.perk = m.habit; m.habit = null; out.turned = { id: m.id, k: m.perk }; s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'のくせが、持ち味「' + K.HABIT[m.perk].good.n + '」に変わった', big: 1 }); } return; }
    const why = w.last && w.pulls.filter(p => p.how === 'go').length > 1 ? 'over' : w.pulls.some(p => p.d > 9 && (p.ab === 'tech' || r.env === 'rain')) ? 'rain' : k === 'ace' && e.d > 7 ? 'end' : w.bold && m.trust < 40 ? 'alone' : '';
    if (why && !m.perk && !out.habit && s.team.filter(x => x.habit).length < 2 && rng() < .5) { m.habit = why; m.habitN = 0; out.habit = { id: m.id, k: why }; }
  }
  const KEEP = 4, NAT = 3; // 部を残す条件：県の大会のどれかで4位以内。夏の県予選で3位以内なら全国
  function next(s) { s.t++; s.day = null; for (const m of s.team) { lift(m, 'mood', (50 - m.mood) * .03); if (m.fatigue < 8) m.fatigue = 8; } }
  return { shift, recall, K, stars, styleOf, perks, shown, drills, drill, learn, chance, pullers, targets, canOwn, isOwn, lastOwn, GEAR, DAY, VOICE, dayRate, play, autoCard, paired, together, survey, suits, shout, inherit, BASE, AB, MIX, MENU, POWER, SPEC, AIM, SLOT, KEEP, NAT, US, clamp, pickOf, by, ab, overall, trustWord, month, bond, newGame, gotOf, talkers, talk, grads, give, outlook, cardOf, answers, answer, open, train, auto, same, eventOf, settle, sure, choices, retire, raceAt, nextRace, fit, riders, lineup, beside, link, HOW, DUO, start, groups, rank, gap, alive, enter, look, hears, pull, alone, duo, lookEnd, shoot, finish, next, low };
});
