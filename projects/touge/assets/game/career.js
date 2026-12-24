// 卒業後（18歳〜引退）と2周目の決まり。画面を持たない。1年は4回（q 0=冬の準備 1=春 2=夏 3=秋）。文章は prostory.js、レースは prorace.js、練習とレースの計算は core.js
//   s.pro: path=選んだ道 tier=いまの段階 team=チーム名 n=卒業から何回目 q=季節 cal=今年のレース peaks=調子の山 goal=今年の目標 deal=契約 fame=名声 scar=古傷 boost=今年の人や設備
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./core.js'), require('./prostory.js')); else root.Career = make(root.Core, root.ProStory); })(this, function (C, T) {
  'use strict';
  const { clamp, pickOf, RACES } = C;
  Object.assign(C.PEOPLE, T.PEOPLE);
  /* need=声がかかる強さ lead=エースの強さ pay=年俸の目安（万円） gain=練習の濃さ */
  const TIER = {
    univ: { name: '大学', need: 0, lead: 62, pay: 40, gain: 2, captain: 'ogochi' }, home: { name: '国内プロ', need: 52, lead: 67, pay: 380, gain: 2.05, captain: 'soma' },
    young: { name: '欧州の若手チーム', need: 58, lead: 66, pay: 300, gain: 2.2, captain: 'matteo' }, euro: { name: '欧州の2部チーム', need: 71, lead: 77, pay: 900, gain: 2.3, captain: 'victor' }, top: { name: '欧州のトップチーム', need: 81, lead: 84, pay: 2600, gain: 2.4, captain: 'victor' },
  };
  const SEASON = ['冬', '春', '夏', '秋'], MONTH = [1, 4, 7, 10], EURO = ['young', 'euro', 'top'], TOURS = ['corsa', 'ete', 'fuego'], CLASSICS = ['umi', 'kaze', 'ishi', 'mori', 'ochi'], BIG = [...TOURS, ...CLASSICS, 'sekai'];
  const abroad = s => EURO.includes(s.pro.tier), when = (y, m) => y < 18 ? y + '年' + m + '月' : y + '歳の' + SEASON[MONTH.indexOf(m)];

  /* 高校を出て、選んだ道へ。path は進路の画面の europe・pro・univ */
  function begin(s, path, rng) {
    const tier = { europe: 'young', pro: 'home', univ: 'univ' }[path];
    Object.assign(s, { year: 18, month: 1, half: 0, km: 0, mind: 70, money: 0, aim: null, called: false, run: { k: '', n: 0 }, fate: {} });
    for (const k of ['soma', 'victor', 'matteo']) s.bond[k] = 0;
    s.pro = { path, tier, team: '', n: 0, q: 0, mates: [], home: [], captain: '', second: '', lead: 0, gain: 1, risk: 1, wear: 0, race: null, short: false, peak: false, scar: 0, fame: 0, promise: false, boost: [], seen: [], cal: [], peaks: [], goal: null, agent: null, love: null, child: 0, gift: 0, house: false, teams: [], joined: 18, loyal: 0, out: null, skip: false };
    join(s, { tier, team: pickOf(rng, T.TEAMS[tier]), pay: TIER[tier].pay, years: tier === 'univ' ? 4 : 2 }); return s;
  }
  function join(s, d) {
    const P = s.pro; if (P.team !== d.team) { P.teams.push(d.team); P.joined = s.year; if (P.teams.length > 1) s.trust = Math.min(s.trust, 55); }
    Object.assign(P, { tier: d.tier, team: d.team, promise: !!d.promise, deal: { pay: d.pay, left: d.years } });
  }
  const mateOf = (s, k) => s.fate[k] === 'mate';
  /* 季節の初め。同僚・立場・今回のレースを決め、前の季節の疲れを抜く。s.pro.role は出来事の条件に使う */
  function open(s) {
    const P = s.pro, X = TIER[P.tier], ab = abroad(s), has = k => P.boost.includes(k);
    P.mates = [X.captain, ...(ab ? ['boss', 'rival', ...(P.tier === 'young' ? [] : ['matteo'])] : ['coach', ...(P.tier === 'univ' ? ['kamishiro'] : s.f.ace === 'pro' ? ['ace'] : [])]), ...['hayase', 'asahina'].filter(k => mateOf(s, k)), ...(s.fate.mori === 'team' ? ['mori'] : [])];
    P.home = ['mother', 'mizuno', ...(s.fate.hayase === 'shop' ? ['hayase'] : []), ...(P.love && P.love !== 'mizuno' ? [P.love] : [])];
    P.captain = X.captain; P.second = mateOf(s, 'hayase') ? 'hayase' : mateOf(s, 'asahina') ? 'asahina' : X.captain; P.lead = X.lead;
    P.gain = X.gain * (has('coach') ? 1.12 : 1) * (P.q === 0 && has('camp') ? 1.3 : 1); P.risk = has('massage') ? .4 : 1; P.wear = (.02 + P.scar * .015 + Math.max(0, s.year - 30) * .006) * (has('massage') ? .5 : 1);   // wear=疲れていなくても起きるけが
    P.race = P.skip ? null : P.cal[P.q] || null; P.peak = P.peaks.includes(P.q); P.short = !P.peak && !!P.race;
    s.month = MONTH[P.q]; s.half = 0; s.called = false; s.fatigue = Math.round(s.fatigue * .7); s.form = clamp(s.form + (has('food') ? 6 : 0), 5, 100);
    P.role = C.standing(s).role; return P;
  }
  function next(s) { const P = s.pro; P.n++; P.q = (P.q + 1) % 4; P.skip = !!P.out; P.out = null; P.race = null; if (!P.q) { s.year++; s.km = 0; } s.month = MONTH[P.q]; }

  /* ---------- 冬：衰え・給料・調子の山・目標・お金の使い道 ---------- */
  const FALL = { speed: 30, power: 33, stam: 35 };
  function winter(s) {
    const P = s.pro, out = { fall: {}, net: 0 };
    for (const k in FALL) if (s.year >= FALL[k]) { const d = Math.max(1, Math.round((1.6 + (s.year - FALL[k]) * .4) * (P.boost.includes('food') ? .6 : 1))); s.base[k] = Math.max(20, s.base[k] - d); out.fall[k] = d; }
    for (const k in C.MIX) s.ab[k] = (s.base[C.MIX[k][0]] + s.base[C.MIX[k][1]]) / 2;
    out.net = Math.round(P.deal.pay * .6 / 10) * 10; s.money += out.net; P.boost = []; s.mind = clamp(s.mind + (P.house ? 8 : -2) + (P.love ? 4 : 0), 0, 100); return out;
  }
  const PEAKS = [[1, 2], [2, 3], [1, 3]];
  /* その季節に出られる大会。3大ツールは山を合わせた夏と秋だけ */
  function choices(s, q, peak) {
    const t = s.pro.tier; if (t === 'univ') return [['juudan'], ['univ'], ['aki']][q - 1]; if (t === 'home') return [['juudan'], ['zen'], ['aki']][q - 1]; if (t === 'young') return [['mori_u'], ['baby'], ['ochi_u']][q - 1];
    return q === 1 ? ['umi', 'kaze', 'ishi', 'mori'] : q === 2 ? (peak ? ['corsa', 'ete'] : ['zen']) : peak ? ['fuego', ...(C.overall(s) >= 72 ? ['sekai'] : []), 'ochi'] : ['ochi'];
  }
  function schedule(s, peaks, picked, rng) { const P = s.pro; P.peaks = peaks; P.cal = [null, 1, 2, 3].map((q, i) => i ? picked[i] || pickOf(rng, choices(s, i, peaks.includes(i))) : null); }
  /* 今年の目標。立場ごとに2つ。いつでも読み直せるように、文は番号から作る */
  const GOALS = {
    ace: [{ t: '大会で5位以内に入る', ok: a => a.some(o => o.me <= 5), pay: 60, mind: 8 }, { t: '自分が優勝する', ok: a => a.some(o => o.me === 1), pay: 250, mind: 16 }],
    mate: [{ t: '{A}を、3位以内へ送り出す', ok: a => a.some(o => o.mode === 'lead' && o.ace <= 3), pay: 50, mind: 8 }, { t: '{A}を優勝させるか、区間優勝をする', ok: a => a.some(o => o.mode === 'lead' && o.ace === 1 || o.me === 1 || o.stages), pay: 200, mind: 16 }],
    sub: [{ t: '1度でも、大会のコースを走る', ok: a => a.some(o => o.me), pay: 30, mind: 10 }, { t: '仲間に数えられる強さになる（補欠から上がる）', ok: (a, s) => C.standing(s).role !== 'sub', pay: 80, mind: 16 }],
  };
  const setGoal = (s, lv) => { s.pro.goal = { role: s.pro.role, lv, y: s.year }; };
  const goalOf = s => s.pro.goal && GOALS[s.pro.goal.role][s.pro.goal.lv];
  function judge(s) { const G = s.pro.goal, g = goalOf(s), ok = g.ok(s.results.filter(o => o.pro && o.y === G.y), s); if (ok) { s.money += g.pay; C.trusted(s, G.lv ? 10 : 5); s.mind = clamp(s.mind + g.mind, 0, 100); s.pro.fame += G.lv; } else s.mind = clamp(s.mind - (G.lv ? 5 : 3), 0, 100); s.pro.goal = null; return { ok, g }; }
  const shop = s => Object.keys(T.SHOP).filter(k => !(T.SHOP[k].once && s.pro.house));
  function spend(s, ids) {
    const P = s.pro; for (const id of ids) {
      const c = T.SHOP[id].cost; if (c > s.money || !shop(s).includes(id)) continue; s.money -= c;
      if (id === 'trip') s.mind = clamp(s.mind + 18, 0, 100); else if (id === 'home') { s.bond.mother = clamp(s.bond.mother + 8, 0, 100); s.mind = clamp(s.mind + 8, 0, 100); } else if (id === 'house') P.house = true; else if (id === 'school') P.gift++; else P.boost.push(id);
    }
  }

  /* ---------- けがと心 ---------- */
  /* heal=治しきる（この季節のレースは休む。later なら次の季節） / 早く戻る（5割弱で古傷になる） */
  function mend(s, heal, rng, later) { const P = s.pro; if (heal) { if (later) P.out = true; else { P.skip = true; P.race = null; } s.fatigue = Math.min(s.fatigue, 20); s.form = Math.min(s.form, 45); return { ok: true }; } const scar = rng() < .45; if (scar) P.scar++; s.form = clamp(s.form - 12, 5, 100); s.mind = clamp(s.mind - 4, 0, 100); return { ok: !scar, over: P.scar >= 5 }; }
  const low = s => s.mind < 30;

  /* ---------- レースのあと：名声・賞金・心 ---------- */
  function gainFrom(s, o) {
    const P = s.pro, w = RACES[o.id].w, led = o.mode === 'lead' && o.ace, f = o.me === 1 ? w * 3 : o.me && o.me <= 3 && !led ? w * 1.4 : led && o.ace === 1 ? w * 1.2 : led && o.ace <= 3 ? w * .6 : 0, prize = Math.round(((o.me === 1 ? 260 : 0) + (led && o.ace === 1 ? 110 : led && o.ace <= 3 ? 40 : 0)) * w + (o.stages || 0) * 60 * w + o.prizes.length * 80);
    P.fame = Math.round((P.fame + f + (o.stages || 0) * w * .5 + o.prizes.length) * 10) / 10; s.money += prize; s.mind = clamp(s.mind + (o.dnf ? -8 : o.good ? 6 : o.role === 'sub' ? -3 : -7), 0, 100); return prize;
  }

  /* ---------- 契約 ---------- */
  const worth = s => C.overall(s) + Math.min(5, s.pro.fame * .3) + Math.min(2, s.support / 80) - Math.max(0, s.year - 32) * 1.3;
  /* 声をかけてくるチーム。強いところから3つまで。いまのチームは、まだ必要としていれば必ず入る */
  function market(s, rng) {
    const P = s.pro, wide = P.agent === null ? 0 : T.AGENTS[P.agent].wide, v = worth(s), left = 23 - s.year - 1, list = [];
    for (const tier of ['top', 'euro', 'young', 'home']) {
      const X = TIER[tier], stay = P.tier === tier; if (tier === 'young' && (left <= 0 || P.tier !== 'young' && s.year > 20)) continue; const m = v + wide - X.need; if (m < (stay ? -4 : 0)) continue;
      const names = T.TEAMS[tier].filter(n => n !== P.team), team = stay ? P.team : pickOf(rng, names); list.push(offer(s, tier, team, m, rng));
      if (stay && list.length < 3 && names.length && m >= 0) list.push(offer(s, tier, pickOf(rng, names), m, rng));
    }
    return list.slice(0, 3);
  }
  function offer(s, tier, team, m, rng) { const X = TIER[tier], P = s.pro, a = P.agent === null ? 0 : T.AGENTS[P.agent].pay, pay = Math.round(X.pay * (1 + Math.max(0, m) * .09 + a) * (.9 + rng() * .2) / 10) * 10; return { tier, team, pay, m: Math.round(m), years: tier === 'young' ? Math.min(2, 23 - s.year - 1) : P.teams.length < 2 ? 2 : s.year >= 34 ? 1 : 1 + Math.floor(rng() * 2), promise: false, ace: C.overall(s) >= X.lead, tries: 0, miss: 0 }; }
  const ASK = { pay: { t: '年俸を上げてほしい', dif: 0 }, promise: { t: 'エースの役割を約束してほしい', dif: 1.1 }, years: { t: '年数を1年のばしてほしい', dif: .3 } };
  const asks = (s, d) => Object.keys(ASK).filter(k => k === 'pay' || k === 'promise' && !d.promise && !d.ace || k === 'years' && d.years < 3 && d.tier !== 'young');
  const askOdds = (s, d, k) => clamp(C.sig(.5 + d.m * .16 + (s.trust - 50) * .01 - ASK[k].dif - d.tries * .55 + T.AGENTS[s.pro.agent].calm * 2), .05, .92);
  /* 1往復。lost になると、この話は流れる */
  function haggle(s, d, k, rng) { const ok = rng() < askOdds(s, d, k); d.tries++; if (ok) { if (k === 'pay') d.pay = Math.round(d.pay * 1.18 / 10) * 10; else if (k === 'promise') d.promise = true; else d.years++; return { ok }; } d.miss++; return { ok, lost: d.miss >= 2 && rng() < .45 - T.AGENTS[s.pro.agent].calm }; }
  const small = s => ({ tier: 'home', team: '峠の町サイクリングクラブ', pay: 150, years: 1, m: 0, tries: 0, miss: 0 });   // どこからも声がないときの、最後の行き先
  const yearEnd = s => { const P = s.pro; P.deal.left--; P.loyal = Math.max(P.loyal, s.year - P.joined + 1); return P.deal.left <= 0; };

  /* ---------- 出来事 ---------- */
  function event(s, rng) {
    const P = s.pro, list = T.EVENTS.filter(e => !P.seen.includes(e.ti) && e.when(s, P) && !(e.bg === 'winter' && P.q)), must = list.filter(e => e.must); if (!list.length || !must.length && rng() < .12) return null;
    const e = pickOf(rng, must.length ? must : list); P.seen.push(e.ti); return e;
  }
  /* 高校の人たちのその後。[人, 年齢, 行き先]。絆と、いっしょに過ごした話の数で決まる */
  const deep = (s, k, n) => s.bond[k] >= n;
  const FATES = [
    ['hayase', 19, s => deep(s, 'hayase', 85) ? 'mate' : deep(s, 'hayase', 65) ? 'foe' : 'shop'], ['ace', 20, s => s.f.ace === 'pro' || deep(s, 'ace', 70) ? 'staff' : 'shop'], ['asahina', 21, s => deep(s, 'asahina', 70) ? 'mate' : deep(s, 'asahina', 35) ? 'foe' : 'study'],
    ['mori', 22, s => deep(s, 'mori', 70) ? 'team' : 'lab'], ['ogochi', 23, s => deep(s, 'ogochi', 40) || s.pro.path === 'univ' ? 'pro' : 'sea'], ['mizuno', 24, s => deep(s, 'mizuno', 55) ? 'press' : 'book'], ['kijima', 25, s => deep(s, 'kijima', 50) ? 'teacher' : 'fire'],
    ['kamishiro', 26, s => deep(s, 'kamishiro', 45) ? 'hut' : 'world'], ['matteo', 29, s => deep(s, 'matteo', 40) ? 'champ' : 'cook'], ['coach', 30, s => s.trust >= 60 ? 'still' : 'rest'], ['rival', 32, s => deep(s, 'rival', 70) ? 'friend' : s.bond.rival % 2 < 1 ? 'champ' : 'hurt'], ['mother', 33, () => 'town'],
  ];
  function fate(s) { const f = FATES.find(([k, y]) => s.year >= y && !s.fate[k] && !(k === 'matteo' && s.pro.tier === 'young')); if (!f) return null; s.fate[f[0]] = f[2](s); return { who: f[0], lines: [T.FATE[f[0]][s.fate[f[0]]][0]] }; }
  /* 引退のときに言葉をくれる5人。絆の深い順 */
  function voices(s) { const all = Object.keys(T.FATE).filter(k => k === 'coach' || k === 'boss' ? k === 'coach' || s.pro.teams.some(t => [...T.TEAMS.young, ...T.TEAMS.euro, ...T.TEAMS.top].includes(t)) : s.bond[k] >= 25), v = k => C.bondOf(s, k) + (s.pro.love === k ? 50 : 0); return all.sort((a, b) => v(b) - v(a)).slice(0, 5).map(k => ({ who: k, line: T.FATE[k][s.fate[k] || Object.keys(T.FATE[k])[0]][1] })); }
  /* 恋人になれるのは、いちばん絆の深い人から1度だけ。3年たつと子どもの話 */
  const lover = s => s.year >= 25 && s.pro.love === null ? ['mori', 'mizuno'].filter(k => s.bond[k] >= 60).sort((a, b) => s.bond[b] - s.bond[a])[0] || null : null;
  const baby = s => s.pro.love && !s.pro.child && s.year >= s.pro.since + 3;

  /* ---------- 引退 ---------- */
  function life(s) {
    const P = s.pro, a = s.results.filter(o => o.pro && o.id !== 'bye'), palm = {}, prizes = {}; let stages = 0, kings = 0, firstBig = 0;
    for (const o of a) { if (o.me === 1) { palm[o.id] = (palm[o.id] || 0) + 1; if (BIG.includes(o.id) && !firstBig) firstBig = o.y; } if (RACES[o.id].lvl >= 4) stages += o.stages || 0; for (const k of o.prizes || []) prizes[k] = (prizes[k] || 0) + 1; if (o.mode === 'lead' && o.ace === 1 && [...TOURS, 'sekai'].includes(o.id)) kings++; }
    return { palm, prizes, stages, kings, firstBig, tours: TOURS.filter(k => palm[k]).length, classics: CLASSICS.filter(k => palm[k]).length, oneday: CLASSICS.reduce((n, k) => n + (palm[k] || 0), 0), support: s.support, scar: P.scar, age: s.year, path: P.path, top: P.teams.some(t => T.TEAMS.top.includes(t)),
      euro: P.teams.some(t => ['young', 'euro', 'top'].some(k => T.TEAMS[k].includes(t))), teams: P.teams.length, loyal: P.loyal, gift: P.gift, friends: Object.keys(s.bond).filter(k => s.bond[k] >= 80).length, wins: a.filter(o => o.me === 1).length, lead: a.filter(o => o.mode === 'lead' && o.ace === 1).length };
  }
  const titleOf = s => { const x = life(s), t = T.TITLES.find(t => t[3](x)); return { id: t[0], name: t[1], why: t[2] }; };
  /* 一覧と2周目のために残すもの */
  const legacy = s => ({ name: s.name, title: titleOf(s).id, age: s.year, path: s.pro.path, fame: Math.round(s.pro.fame), gift: s.pro.gift, child: s.pro.child, body: s.trait.body, talent: s.talent[0], own: s.own.slice(0, 20), palm: life(s).palm, fate: s.fate, type: s.type });

  /* ---------- 2周目：kind は ob（母校の後輩）か kid（子ども）。o は legacy が返したもの ---------- */
  function inherit(s, kind, o) {
    s.heir = { kind, ob: o.name, title: (T.TITLES.find(t => t[0] === o.title) || T.TITLES.at(-1))[1], gift: o.gift };
    if (kind === 'ob') { const pt = 20 + Math.min(4, o.gift) * 22 + Math.min(40, o.fame); s.pt.leg += pt; s.pt.body += pt; s.pt.head += Math.round(pt / 2); s.trust = 36; const id = o.own.find(k => C.PEOPLE[C.SKILLS[k] && C.SKILLS[k].from] && !C.SKILLS[k].pro); if (id) s.open.push(id); }
    else { s.trait.body = o.body; if (!s.talent.includes(o.talent)) s.talent[0] = o.talent; s.known.push(o.talent); s.trust = 40; s.bond.mother = 60; }
    return s;
  }
  const heirEvent = s => { const e = s.heir && !s.half && T.HEIR[s.heir.kind].ev[s.year + '-' + s.month]; return e && (!e.if || e.if(s)) ? e : null; };
  return { TIER, SEASON, MONTH, EURO, TOURS, CLASSICS, BIG, PEAKS, ASK, T, abroad, when, begin, join, open, next, winter, choices, schedule, GOALS, setGoal, goalOf, judge, shop, spend, mend, low, gainFrom, worth, market, asks, askOdds, haggle, small, yearEnd, event, fate, voices, lover, baby, life, titleOf, legacy, inherit, heirEvent };
});
