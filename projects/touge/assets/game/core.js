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
  const SLOT = { ace: { name: 'エース', text: '最後に勝負する人' }, mt: { name: '山の引き役', text: '登りでエースの前を引く', ab: { climb: .7, stam: .3 } }, w1: { name: '風よけ', text: '平地でエースを風から守る', ab: { flat: .7, stam: .3 } }, w2: { name: '風よけ', text: '平地でエースを風から守る', ab: { flat: .6, read: .4 } }, brk: { name: '逃げ役', text: '先に飛び出して、相手に追わせる', ab: { flat: .4, stam: .3, tech: .3 } } };
  const TACTIC = { guard: { name: 'まとまって走る', text: '脚の減りが少なく、仲の良さがよく効く' }, push: { name: 'エースで攻める', text: 'エースと山の引き役への指示が決まりやすい' }, gamble: { name: '逃げに賭ける', text: '逃げ役への指示が決まりやすく、決まったときの得も大きい' } };
  const clamp = (x, a = 0, b = 100) => Math.min(b, Math.max(a, x)), sig = x => 1 / (1 + Math.exp(-x)), pickOf = (rng, a) => a[Math.floor(rng() * a.length)];
  const by = (s, id) => s.team.find(m => m.id === id), pair = (a, b) => [a, b].sort().join('-');
  const ab = (m, k) => (m.base[MIX[k][0]] + m.base[MIX[k][1]]) / 2;
  const overall = m => Object.values(m.base).reduce((a, b) => a + b, 0) / 6;
  const trustWord = v => v >= 80 ? '固い' : v >= 62 ? '厚い' : v >= 45 ? 'できてきた' : v >= 28 ? 'まだ薄い' : 'ほとんどない';
  const month = t => (3 + (t >> 1)) % 12 + 1, bond = (s, a, b) => s.bond[pair(a, b)] ?? 20;

  function newGame(name, spec) {
    return { name, spec, t: 0, fame: 10, team: T.TEAM.map(m => ({ id: m.id, grade: m.grade, base: { ...m.base }, trust: m.trust, mood: m.mood, fatigue: 10, hurt: 0, aim: m.aim, did: {}, found: [], menu: AIM[m.aim].plan[0], out: 0 })), left: [], bond: { 'ace-iguchi': 55, 'asahina-kijima': 30 }, cards: [], power: 'mid', results: [], log: [{ t: -1, x: '選手を引退し、母校の監督になる' }], f: {}, done: [], capt: 'ace' };
  }

  /* ---------- 練習 ---------- */
  /* この練習をさせたときの見込み。mates は同じ練習をする人数（本人を除く） */
  function outlook(s, m, k, power, mates = 0) {
    const p = POWER[power], M = MENU[k], P = T.PEOPLE[m.id];
    if (k === 'rest' || m.hurt) return { gain: {}, after: Math.max(0, m.fatigue - 34), risk: 0 };
    const q = 1.75 * p.gain * (1 + .06 * Math.min(3, mates)) * (.85 + m.mood * .003) * (SPEC[s.spec].menu.includes(k) ? 1.2 : 1) * (m.fatigue > 65 ? .65 : 1) * (P.late && s.t >= P.late ? 1.5 : 1), gain = {};
    for (const b in M.w) gain[b] = q * M.w[b] * (P.gift.includes(b) ? 1.4 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15);
    const after = clamp(m.fatigue + p.tire * M.tire - 5);
    return { gain, after, risk: after > 62 ? clamp((after - 62) * .011, .02, .4) * (P.frail ? 1.5 : 1) : 0 };
  }
  /* 半月の初め。1〜2人に「札」が立つ。
     良い札（放っておくと消える）：ask=この練習をやりたい spark=つかみかけ（その練習で化けるかも） pair=with の人と同じ練習をしたい
     悪い札（放っておくと n が2になって残り、もう1回でけが・退部の話へ）：hurt=痛めかけ mood=元気がない */
  const BAD = ['hurt', 'mood'], SPARK = { low: .35, mid: .65, high: .9 };
  const cardOf = (s, id) => s.cards.find(c => c.id === id), ran = (P, m) => [...new Set([...P.likes, ...AIM[m.aim].plan])].filter(k => k !== 'rest');
  function open(s, rng) {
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
    for (const m of s.team) {
      const k = m.menu, P = T.PEOPLE[m.id], v = outlook(s, m, k, power, out.same[k].length - 1), tired = m.fatigue; m.fatigue = v.after;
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
    for (const m of s.team) { const k = best(m); if (step(ab(m, k)) > step(was[m.id][k])) star(7, m.id, 'up', { k }); }
    if (out.star) { const x = out.star, m = by(s, x.id); x.k ??= best(m); x.from = was[x.id][x.k]; x.to = ab(m, x.k); }
    for (const k in out.same) if (k !== 'rest') out.same[k].forEach((a, i) => out.same[k].slice(i + 1).forEach(b => near(s, a, b, 3)));
    return out;
  }
  /* 信頼(trust)と気持ち(mood)は、高いほど上がりにくい */
  const lift = (m, k, n) => { m[k] = clamp(m[k] + (n > 0 ? n * clamp((100 - m[k]) / 60, .08, 1) : n)); };
  const near = (s, a, b, n) => { s.bond[pair(a, b)] = clamp(bond(s, a, b) + n); };
  /* おまかせ：疲れた人と悪い札の人は休ませ、ほかは目指す役割の練習を順に回す。良い札に応えるかは監督が決める */
  function auto(s, power = s.power) {
    const next = raceAt(s.t), out = {};
    for (const m of s.team) { const k = AIM[m.aim].plan[(s.t + s.team.indexOf(m)) % 4], v = outlook(s, m, k, power); out[m.id] = m.hurt || m.fatigue > 55 || v.risk > .03 || (next && m.fatigue > 26) ? 'rest' : k; }
    return answer(s, out, s.cards.filter(c => BAD.includes(c.type)));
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
  function leave(s, id, why) { const m = by(s, id); if (!m) return; s.team = s.team.filter(x => x !== m); s.cards = s.cards.filter(c => c.id !== id && c.with !== id); s.left.push({ id, why, t: s.t }); s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が' + why }); }

  /* ---------- レース ---------- */
  const CAL = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  const raceAt = (t, s) => { const c = CAL.find(c => c[0] === t); return !c ? null : c[1] === 'nat' && s && !s.f.nat ? 'last' : c[1]; };
  const nextRace = s => { const c = CAL.find(c => c[0] >= s.t); return c ? { id: raceAt(c[0], s), n: c[0] - s.t } : null; };
  const eff = (m, k) => ab(m, k) * (1 - Math.max(0, m.fatigue - 30) / 220) + (m.mood - 50) * .05;
  const fit = (s, id, m, k) => { const w = k === 'ace' ? R.RACES[id].fit : SLOT[k].ab; return Object.keys(w).reduce((a, x) => a + w[x] * eff(m, x), 0); };
  const riders = (s, id) => s.team.filter(m => !m.hurt && !(R.RACES[id].young && m.grade > 2));
  /* すすめの布陣。エースから順に、残った中でいちばん合う人 */
  function lineup(s, id) { let l = riders(s, id); const out = {}; for (const k in SLOT) { const m = l.reduce((a, x) => !a || fit(s, id, x, k) > fit(s, id, a, k) ? x : a, null); out[k] = m ? m.id : null; l = l.filter(x => x !== m); } return out; }
  function link(s, line) { const l = Object.values(line).filter(Boolean); let n = 0, c = 0; l.forEach((a, i) => l.slice(i + 1).forEach(b => { n += bond(s, a, b); c++; })); return c ? n / c : 0; }
  function start(s, id, line, tactic, rng) {
    const C = R.RACES[id], r = { id, line, tactic, legs: {}, add: 0, i: 0, C, env: pickOf(rng, C.env), trace: [], used: [], bold: [] };
    for (const k in SLOT) if (line[k]) r.legs[k] = clamp(108 - by(s, line[k]).fatigue * .5, 40, 100);
    r.link = link(s, line); r.power = C.foes.map(([name, p]) => ({ name, p: p + (rng() + rng() + rng() - 1.5) * 4 }));
    r.beats = []; if (C.big) for (const at of [0, 1, 2]) { const l = R.BEATS.filter(b => b.at.includes(at) && !r.beats.includes(b) && (!b.env || b.env === r.env)); r.beats.push(pickOf(rng, l)); }
    if (C.big) r.beats.push({ ...R.FINAL, final: 1 }); return r;
  }
  /* いまの学校の強さ。エースが6割、残りの4人が4割 */
  function score(s, r) {
    const help = ['mt', 'w1', 'w2', 'brk'].reduce((a, k) => a + (r.line[k] ? fit(s, r.id, by(s, r.line[k]), k) : 12), 0) / 4, ace = by(s, r.line.ace);
    return (ace ? fit(s, r.id, ace, 'ace') : 12) * .6 + help * .4 + r.link * (r.tactic === 'guard' ? .09 : .05) + r.add + (r.legs.ace - 60) * .05;
  }
  const rank = (s, r) => { const v = score(s, r); return 1 + r.power.filter(f => f.p > v).length; };
  const opts = (r, b) => b.opts.filter(o => r.line[o.s]);
  const traitOn = (P, r, o, final) => { const c = P.trait.on; return (!c.ab || c.ab.includes(o.ab)) && (!c.env || c.env === r.env) && (!c.final || final) && (!c.slot || c.slot.includes(o.s)); };
  /* 指示が決まる見込みと、指示を聞く見込み */
  function chance(s, r, o, final) {
    const m = by(s, r.line[o.s]), P = T.PEOPLE[m.id], x = eff(m, o.ab) + (traitOn(P, r, o, final) ? P.trait.add : 0) + (P.gift.some(b => MIX[o.ab].includes(b)) ? 2 : 0) + (r.legs[o.s] - 65) * .1 + (r.link - 30) * .04
      + (r.tactic === 'push' && ['ace', 'mt'].includes(o.s) ? 4 : 0) + (r.tactic === 'gamble' && o.s === 'brk' ? 6 : 0);
    return clamp(sig((x - o.dif - r.C.dif) / 7), .04, .96);
  }
  const hears = (s, r, o) => { const m = by(s, r.line[o.s]); return clamp(.34 + m.trust * .006 + T.PEOPLE[m.id].hear + (s.spec === 'read' ? .07 : 0) + (s.capt === m.id ? .08 : 0) - (o.hold && T.PEOPLE[m.id].hear < 0 ? .1 : 0), .15, .98); };
  function decide(s, r, o, rng, final) {
    const m = by(s, r.line[o.s]), P = T.PEOPLE[m.id], heard = rng() < hears(s, r, o), p = chance(s, r, o, final), cost = o.cost * (r.tactic === 'guard' ? .75 : 1);
    let ok, gain, text, own = null;
    if (heard) { ok = rng() < p; gain = (ok ? o.ok : o.ng)[0] * (ok && r.tactic === 'gamble' && o.s === 'brk' ? 1.4 : 1); text = (ok ? o.ok : o.ng)[1]; r.legs[o.s] = clamp(r.legs[o.s] - cost); lift(m, 'trust', (ok ? 2 : -.5)); }
    else { own = Object.keys(AB).reduce((a, k) => eff(m, k) > eff(m, a) ? k : a, 'climb'); ok = rng() < chance(s, r, { ...o, ab: own, dif: o.dif + 3 }, final); gain = ok ? 7 : -4; text = P.solo[ok ? 0 : 1]; r.legs[o.s] = clamp(r.legs[o.s] - cost - 10); lift(m, 'mood', (ok ? 5 : -4)); r.bold.push({ id: m.id, ok }); }
    const from = rank(s, r); gain *= .6; r.add += gain; const v = { heard, ok, own, text, id: m.id, slot: o.s, from, to: rank(s, r), gain };
    r.trace.push({ q: null, t: o.t, id: m.id, ab: own || o.ab, p, ok, heard }); return v;
  }
  /* 小さな大会は指示なし。布陣の強さと少しの運だけ */
  function finish(s, r, rng) {
    if (!r.C.big) r.add += (rng() - .4) * 9;
    const n = rank(s, r), C = r.C, place = n === 1 ? 1 : n + Math.floor(rng() * n), out = { id: r.id, name: C.name, rank: n, place, of: C.foes.length + 1, good: n <= C.goal, ace: r.line.ace, line: Object.values(r.line).filter(Boolean), t: s.t, trace: r.trace, tactic: r.tactic, bold: r.bold };
    const rode = new Set(out.line);
    for (const m of s.team) {
      if (rode.has(m.id)) { m.fatigue = clamp(m.fatigue + (C.big ? 24 : 13)); m.base.judge = clamp(m.base.judge + (C.big ? 1.2 : .6)); m.base.mind = clamp(m.base.mind + (C.big ? 1.2 : .6)); lift(m, 'mood', (out.good ? 9 : -3) + (m.out > 1 ? 6 : 0)); lift(m, 'trust', (out.good ? 4 : 0)); m.out = 0; }
      else if (!m.hurt && !(C.young && m.grade > 2)) { m.out++; lift(m, 'mood', -(C.big ? 7 : 3)); lift(m, 'trust', -2); }
    }
    out.line.forEach((a, i) => out.line.slice(i + 1).forEach(b => near(s, a, b, 4)));
    s.fame = clamp(s.fame + (out.good ? C.fame : 0) + (n === 1 ? 6 : 0)); if (C.keep && n <= KEEP) s.f.keep = true; if (r.id === 'pref' && n <= 3) s.f.nat = true;
    s.results.push({ id: out.id, name: C.name, rank: n, place, of: out.of, good: out.good, ace: out.ace, t: s.t }); s.log.push({ t: s.t, x: C.name + '　' + out.of + '校中' + n + '位', big: n <= 3 }); return out;
  }
  const KEEP = 4; // 部を残す条件：県の大会のどれかで4位以内
  function next(s) { s.t++; for (const m of s.team) { lift(m, 'mood', (50 - m.mood) * .03); if (m.fatigue < 8) m.fatigue = 8; } }
  return { BASE, AB, MIX, MENU, POWER, SPEC, AIM, SLOT, TACTIC, KEEP, clamp, pickOf, by, ab, overall, trustWord, month, bond, newGame, outlook, SPARK, cardOf, answers, answer, open, train, auto, same, eventOf, settle, sure, choices, retire, raceAt, nextRace, fit, riders, lineup, link, start, score, rank, opts, chance, hears, decide, finish, next, low };
});
