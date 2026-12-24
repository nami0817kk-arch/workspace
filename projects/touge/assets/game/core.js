// 「峠の向こうへ」のゲームの決まり（画面を持たない。tool/core_test.mjs から試す）。文章は story.js と extra.js、レースは races.js と road.js。卒業後だけの決まりは career.js（s.pro がある間は、s.year は年齢、s.month は季節の月）
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./races.js'), require('./story.js'), require('./extra.js'), require('./road.js'), require('./prorace.js')); else root.Core = make(root.Races, root.Story, root.Extra, root.Road, root.ProRace); })(this, function (R, S, X, W, Q) {
  'use strict';
  const { RACES, SCHED, crew } = R, { PEOPLE, MAIN, ARC, TALE, REACT, WINTER } = S, { SKILLS, SLOTS, TRAITS, BAD, BETS, CASES } = X;
  /* 育てる力（s.base）。場面の強さ（s.ab）は MIX の2つの平均で決まる。s.ab は derive() だけが書く */
  Object.assign(RACES, Q.RACES);
  const BASE = { speed: 'スピード', power: 'パワー', stam: 'スタミナ', tech: 'テクニック', judge: '判断力', mind: '精神力' };
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: '粘り', tech: '下り', read: '駆け引き' };
  const MIX = { climb: ['power', 'stam'], flat: ['speed', 'stam'], sprint: ['speed', 'power'], stam: ['stam', 'mind'], tech: ['tech', 'mind'], read: ['judge', 'tech'] };
  const lifts = b => Object.keys(MIX).filter(k => MIX[k].includes(b));   // その力を上げると伸びる場面
  function derive(s) { for (const k in MIX) s.ab[k] = (s.base[MIX[k][0]] + s.base[MIX[k][1]]) / 2; return s; }
  const KINDS = { race: 'レースで効く', day: '大舞台・天気で効く', body: '体と練習に効く' };   // 特技の分け方
  const TYPES = {
    climb: { name: '山の選手', text: '登りで勝負する', ab: 'climb' },
    sprint: { name: 'ゴール前の選手', text: '最後の直線で勝負する', ab: 'sprint' },
    flat: { name: '逃げの選手', text: '1人で風を切って進む', ab: 'flat' },
    stam: { name: '総合の選手', text: '何でもこなし、最後まで落ちない', ab: 'stam' },
  };
  const is = (s, id) => s.trait[TRAITS[id].slot] === id;
  /* 特性の効き目。持っていなければ off、持っていれば n。専用の話で選んだあとは a（伸ばす）か b（もう1つの道） */
  const by = (s, id, off, n, a = n, b = n) => !is(s, id) ? off : { a, b }[s.twist[TRAITS[id].slot]] ?? n;
  const slotOf = k => Object.keys(TRAITS).filter(id => TRAITS[id].slot === k);
  /* まだ知らない特性に気づく。効き目は、気づく前からある */
  const notice = (s, k) => { s.found.push(k); s.since[k] = nth(s); return s.trait[k]; };
  const HINT = {
    power: '急な坂を、重いギアのまま登りきった。踏むたびに、自転車がぐいと前へ出る。',
    stam: '向かい風の直線で、後ろの先輩が離れていった。速さは変えていないのに。',
    speed: '最後の50メートル、体が勝手に前へ出た。森下が時計を二度見している。',
    mind: '100キロ走った帰り道。まだ走れると言ったら、早瀬に変な顔をされた。',
    tech: '濡れた下りで、線が一本だけ光って見えた。そこを通ると、ブレーキが要らない。',
    judge: '集団の中で、誰が次に動くかが先に分かった。3回続けて当たった。',
  };
  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const sig = x => 1 / (1 + Math.exp(-x));
  const trusted = (s, d) => { if (s.heir && s.heir.kind === 'kid') d *= 1.35; s.trust = clamp(Math.round((s.trust + (d > 0 ? d * clamp((104 - s.trust) / 85, .08, 1) : d)) * 10) / 10, 0, 100); }; // 高いほど上がりにくい
  const pickOf = (r, a) => a[Math.floor(r() * a.length)];

  function newGame(name, type, rng, plan = 'plain') {
    const s = { name: (name || '').trim().slice(0, 12) || '青木', type, trait: Object.fromEntries(Object.keys(SLOTS).map(k => [k, pickOf(rng, slotOf(k))])), found: ['body'], twist: {}, since: { body: 0 }, year: 1, month: 4, half: 0, plan,
      base: {}, ab: {}, talent: [], known: [], fatigue: 15, form: 55, trust: 30, bond: { hayase: 20, ace: 20, mori: 20, rival: 0, mizuno: 0, mother: 50, ogochi: 0, kamishiro: 0, asahina: 0, kijima: 0 },
      knee: 0, results: [], qualified: false, f: {}, arc: {}, met: [], log: [], support: 0, km: 0,
      pt: { leg: 0, body: 0, head: 0 }, own: [], open: [], gold: [], tip: {}, bad: [], met2: {}, bets: [], count: {}, run: { k: '', n: 0 }, last: null, called: false, here: {}, home: [],
      body: { h: 164 + Math.floor(rng() * 13), w: 0 } };
    s.body.w = Math.round(s.body.h * s.body.h * .00204);
    for (const k in BASE) s.base[k] = 24 + Math.floor(rng() * 8);
    for (const k of MIX[TYPES[type].ab]) s.base[k] += 5;
    const pool = Object.keys(BASE);
    while (s.talent.length < 2) { const k = pickOf(rng, pool); if (!s.talent.includes(k)) s.talent.push(k); }
    s.start = { ...s.base };
    return derive(s);
  }

  /* ---------- 練習：月に2回。集まった顔ぶれを見て選び、経験点（脚・体・頭）をためて力を買う ---------- */
  const PT = { leg: '脚', body: '体', head: '頭' };
  const MENU = { climb: { name: '峠の登り', pt: [.72, .28, 0] }, sprint: { name: '電柱もがき', pt: [.84, .06, .1] }, flat: { name: '川沿いの平地', pt: [.55, .55, 0] },
    stam: { name: '長い距離', pt: [.1, .9, 0] }, tech: { name: '下りの線取り', pt: [.1, .12, .78] }, read: { name: '集団走行', pt: [.16, .14, .7] } };
  const FINDS = { climb: 'power', sprint: 'speed', flat: 'stam', stam: 'mind', tech: 'tech', read: 'judge' };   // その練習で気づける素質
  const POWER = { low: { name: '軽め', gain: 4.6, tire: 6 }, mid: { name: '普通', gain: 21, tire: 17 }, high: { name: '追い込む', gain: 29, tire: 32 } };
  const RIDE = { rest: 120, low: 350, mid: 550, high: 750 };
  const FAV = { hayase: ['sprint', 'flat'], ace: ['climb'], asahina: ['climb'], kijima: ['flat', 'stam'], mori: ['stam'], coach: ['tech', 'read'], rival: ['climb'], ogochi: ['sprint'], kamishiro: ['flat'], soma: ['stam', 'flat'], victor: ['climb', 'stam'], matteo: ['climb', 'sprint'], boss: ['tech', 'read'] };
  const GUEST = ['rival', 'ogochi', 'kamishiro'], HOME = ['mother', 'mizuno'];
  const isBoss = k => k === 'coach' || k === 'boss', bondOf = (s, k) => isBoss(k) ? s.trust : s.bond[k] || 0;
  const away = s => !s.pro && s.plan === 'nocoach' && nth(s) >= 6 && nth(s) <= 11;      // 監督が休んでいるあいだ
  const present = s => { if (s.pro) return s.pro.mates.filter(k => FAV[k]); const m = nth(s); return Object.keys(FAV).filter(k => k === 'ace' ? m < 6 : k === 'coach' ? !away(s) : m >= FROM[k]); };
  /* 今回の顔ぶれを決める。半月ごとに1回だけ呼ぶ */
  function gather(s, rng) {
    s.here = Object.fromEntries(Object.keys(MENU).map(k => [k, []])); s.home = (s.pro ? s.pro.home : HOME).filter(() => rng() < .6);
    for (const k of present(s)) {
      if (rng() > (GUEST.includes(k) && !s.pro ? .16 : s.plan === 'few' ? .72 : .86)) continue;
      const m = rng() < .5 ? pickOf(rng, FAV[k]) : pickOf(rng, Object.keys(MENU)); s.here[m].push(k);
    }
  }
  /* 月に1回、来ていない人や別の練習にいる人を、得意な練習へ誘う */
  const inviteList = s => s.called ? [] : present(s).filter(k => (s.pro || !GUEST.includes(k)) && !FAV[k].some(m => s.here[m].includes(k)));
  function invite(s, k) { for (const m in s.here) s.here[m] = s.here[m].filter(x => x !== k); s.here[FAV[k][0]].push(k); s.called = true; }
  const shines = (s, k, menu) => bondOf(s, k) >= by(s, 'social', 55, 55, 55, 42) && FAV[k].includes(menu);
  const has = (s, id) => s.own.includes(id);
  const RUN = [1, 1, 1.12, 1.25, 1, .85, .7];
  const injuryRisk = (s, f, who = []) => clamp((f - (has(s, 'iron') ? 72 : 60)) / 70, 0, .55) * (s.bad.includes('old') ? 1.5 : 1) * by(s, 'tough', 1, .4, .4, .1) * (who.includes('mori') ? .5 : 1) * (s.pro ? s.pro.risk : 1) + (s.pro ? s.pro.wear : 0);
  /* 選ぶ前の見込み。画面と自動プレイの両方がこれを見る */
  function outlook(s, menu, power) {
    const camp = !s.pro && s.month === 7, p = POWER[power], who = s.here[menu] || [], base = Math.max(0, s.fatigue - by(s, 'heal', 11, 12, 12, 13.5) - (has(s, 'iron') ? 3 : 0));
    const n = s.run.k === menu ? s.run.n + 1 : 1, fresh = clamp(1.16 - Math.max(0, base - 22) / 62, .3, 1.16);
    const shine = who.filter(k => shines(s, k, menu)), after = clamp(base + p.tire * (camp ? 1.2 : 1) * by(s, 'tough', 1, .82, .74, .82) * (power === 'high' ? by(s, 'grind', 1, 1, 1, .82) : 1) * (who.length ? 1 : by(s, 'own', 1, 1, 1, .78)) + (who.includes('asahina') ? 3 : 0), 0, 100);
    const gain = p.gain * fresh * RUN[Math.min(n, 6)] * (1 + who.length * .13) * (1 + shine.length * .4) * (camp ? 1.5 : 1) * (s.known.includes(FINDS[menu]) ? 1.15 : 1) * (power === 'high' ? by(s, 'grind', 1, 1.15, 1.24, 1.15) : 1) * (who.length ? 1 : by(s, 'own', 1, 1.25, 1.4, 1.25)) * (camp ? by(s, 'heat', 1, 1, 1, 1.2) : 1) * (s.pro ? s.pro.gain : 1);
    return { gain, pt: MENU[menu].pt.map(q => Math.round(gain * q)), after, risk: injuryRisk(s, after, who), who, shine, n, fresh,
      word: fresh < .62 ? '疲れていて伸びにくい' : n >= 5 ? '同じ練習に体が慣れてきた' : shine.length ? '息が合って、大きく伸びる' : n === 2 || n === 3 ? '続けた分、よく伸びる' : fresh > 1 ? '体が軽く、よく伸びる' : 'ふつうに伸びる' };
  }
  const restOf = s => by(s, 'heal', 29, 33, 38, 33) + (has(s, 'home') ? 5 : 0) + (s.pro ? 14 : 0);   // 半月休むと抜ける疲れ
  const camp0 = s => !s.pro && s.month === 7;
  function train(s, menu, power, rng) {
    const out = { rest: menu === 'rest', who: [], shine: [], pt: [0, 0, 0], hint: null, hurt: false, taught: [] };
    s.last = [menu, power];
    if (out.rest) {
      s.fatigue = clamp(s.fatigue - restOf(s), 0, 100); s.km += RIDE.rest * (s.pro ? 6 : 1); out.who = s.home;
      out.who.forEach(k => { s.bond[k] = clamp((s.bond[k] || 0) + by(s, 'social', 6, 8, 11, 8), 0, 100); s.met2[k] = (s.met2[k] || 0) + 1; });
    } else {
      const v = outlook(s, menu, power); s.km += RIDE[power] * (camp0(s) ? 1.5 : s.pro ? 10 : 1); s.fatigue = Math.round(v.after);
      out.who = v.who; out.shine = v.shine; out.hurt = rng() < v.risk;
      s.run = { k: menu, n: v.n }; s.count[menu] = (s.count[menu] || 0) + 1; if (power === 'high') s.count.high = (s.count.high || 0) + 1; s.count.mates = (s.count.mates || 0) + v.who.length;
      out.pt = v.pt.map(q => Math.round(q * (out.hurt ? .35 : .9 + rng() * .2))); Object.keys(PT).forEach((k, i) => { s.pt[k] += out.pt[i]; });
      for (const k of v.who) {
        if (isBoss(k)) trusted(s, 3); else s.bond[k] = clamp(s.bond[k] + (v.shine.includes(k) ? 5 : 4) + by(s, 'social', 0, 1, 3, 1), 0, 100);
        s.met2[k] = (s.met2[k] || 0) + 1;
      }
      for (const k of v.shine) if (rng() < .6) { const g = teach(s, k); if (g) out.taught.push(g); }
      const f = FINDS[menu]; if (s.talent.includes(f) && !s.known.includes(f) && rng() < (v.who.includes('mori') ? .8 : .4)) out.hint = reveal(s, f);
      if (!out.hint && !s.found.includes('mind') && nth(s) >= 1 && rng() < .3) out.trait = notice(s, 'mind');
      if (out.hurt) { s.fatigue = clamp(s.fatigue - 12, 0, 100); if (rng() < .3) out.bad = gainBad(s, 'old'); }
    }
    s.form = clamp(Math.round(80 - s.fatigue * .7 + (out.rest ? 8 : 0) - (out.hurt ? 18 : 0) + (rng() - .5) * 16), 5, 100);
    out.open = unlock(s);
    return out;
  }

  /* ---------- 経験点で買う ---------- */
  /* 伸びる場面の数で値段が違う（スタミナは3つ、判断力は1つ） */
  const COST = { speed: [1, 0, 0], power: [.7, .3, 0], stam: [0, 1.4, 0], tech: [.25, 0, .75], judge: [0, 0, .7], mind: [0, .5, .5] };
  const AGE = { early: { n: [.9, 1, 1.12], a: [.84, .94, 1.12], b: [.9, 1, 1] }, late: { n: [1.08, .92, .76], a: [1.08, .9, .69], b: [1, .9, .76] } };
  /* 強くなるほど高い。素質と目指す型は安い（素質は、気づいてから） */
  function price(s, k) { const v = s.base[k], age = AGE[s.trait.body] && AGE[s.trait.body][s.twist.body || 'n'], c = (4.62 + Math.max(0, v - 32) * .17 + Math.max(0, v - 60) * .6) * (s.known.includes(k) ? .68 : 1) * (MIX[TYPES[s.type].ab].includes(k) ? .9 : 1) * (s.pro ? ({ early: 1.12, late: .85 }[s.trait.body] || 1) * (2.5 + Math.max(0, v - 66) * .5) : age ? age[s.year - 1] : 1); return COST[k].map(q => q ? Math.max(1, Math.round(c * q)) : 0); }
  const skillCost = (s, id) => SKILLS[id].cost.map(c => Math.round(c * (1 - .2 * (s.tip[id] || 0))));
  const affords = (s, c) => Object.keys(PT).every((k, i) => s.pt[k] >= c[i]);
  const pay = (s, c) => Object.keys(PT).forEach((k, i) => { s.pt[k] -= c[i]; });
  const skillState = (s, id) => has(s, id) ? 'own' : s.open.includes(id) ? 'open' : 'shut';
  const canBuy = (s, kind, id) => kind === 'ab' ? s.base[id] < 99 && affords(s, price(s, id)) : kind === 'skill' ? skillState(s, id) === 'open' && affords(s, skillCost(s, id)) : s.bad.includes(id) && affords(s, BAD[id].cost);
  function buy(s, kind, id) {
    if (!canBuy(s, kind, id)) return false;
    if (kind === 'ab') { pay(s, price(s, id)); s.base[id] = Math.min(99, s.base[id] + 1); derive(s); }
    else if (kind === 'skill') { pay(s, skillCost(s, id)); s.own.push(id); }
    else { pay(s, BAD[id].cost); s.bad = s.bad.filter(x => x !== id); }
    return true;
  }
  /* おまかせ：覚えられる特技から買い、残りは目指す型を厚めに、安いところから上げる */
  function autoBuy(s) {
    const got = { ab: {}, skill: [] };
    for (const id in SKILLS) if (buy(s, 'skill', id)) got.skill.push(id);
    /* 覚えられるのに点が足りない特技があれば、その分は使わずに残す */
    const want = Object.keys(SKILLS).filter(id => skillState(s, id) === 'open').sort((a, b) => s.gold.includes(b) - s.gold.includes(a))[0], hold = want ? skillCost(s, want) : [0, 0, 0];
    const spare = k => price(s, k).every((c, i) => COST[k][i] < .3 || Object.values(s.pt)[i] - c >= hold[i]);
    for (;;) {
      const k = Object.keys(BASE).filter(k => canBuy(s, 'ab', k) && spare(k)).sort((a, b) => worth(s, b) - worth(s, a))[0]; if (!k) return got;
      buy(s, 'ab', k); got.ab[k] = (got.ab[k] || 0) + 1;
    }
  }
  /* 前の版の保存を読むとき：無くした特技（能力を上げるのと同じ効き目だったもの）に使った経験点を返す */
  const GONE = { draft: [31, 31, 0], slope: [50, 14, 0], line: [0, 14, 42], kick: [50, 0, 11], pace: [0, 53, 8], eye: [0, 11, 45] };
  function refund(s) { for (const id of s.own) if (GONE[id]) Object.keys(PT).forEach((k, i) => { s.pt[k] += GONE[id][i]; }); s.own = s.own.filter(id => !GONE[id]); return s; }
  /* 場面の強さだけを持っていた前の版から、近い値の「育てる力」を作る。少しずつ寄せて、合計の強さを保つ */
  function split(ab) {
    const b = Object.fromEntries(Object.keys(BASE).map(k => { const l = lifts(k); return [k, l.reduce((a, x) => a + ab[x], 0) / l.length]; }));
    for (let i = 0; i < 6; i++) for (const k in MIX) { const [p, q] = MIX[k], d = (ab[k] - (b[p] + b[q]) / 2) / 2; b[p] = clamp(b[p] + d, 15, 99); b[q] = clamp(b[q] + d, 15, 99); }
    for (const k in b) b[k] = Math.round(b[k]); return b;
  }
  function upgrade(s) {
    s.twist = s.twist || {}; s.since = s.since || { body: 0, mind: 0, ride: 0 };
    refund(s); if (s.base) return s; const old = s.gift, of = a => [...new Set(a.map(k => FINDS[k]))];
    s.base = split(s.ab); s.start = split(s.start); s.talent = of(s.talent); s.known = of(s.known); delete s.gift;
    s.trait = Object.fromEntries(Object.keys(SLOTS).map(k => [k, TRAITS[old].slot === k ? old : pickOf(Math.random, slotOf(k))])); s.found = [...new Set(['body', TRAITS[old].slot])];
    return derive(s);
  }
  const worth = (s, k) => lifts(k).length * (MIX[TYPES[s.type].ab].includes(k) ? 1.5 : MIX.climb.includes(k) ? 1.1 : 1) * (100 - s.base[k]) / price(s, k).reduce((a, b) => a + b);
  const skillOf = who => Object.keys(SKILLS).find(id => SKILLS[id].from === who);
  /* 人から特技のきっかけをもらう。2回目からは安くなる。gold はその人の話を最後まで進めたとき */
  function teach(s, who, gold) {
    const id = skillOf(who); if (!id || s.gold.includes(id)) return null;
    if (gold) { s.gold.push(id); if (!s.open.includes(id)) s.open.push(id); return { id, how: 'gold' }; }
    if (!s.open.includes(id)) { s.open.push(id); return { id, how: 'new' }; }
    if (has(s, id) || (s.tip[id] || 0) >= 2) return null;
    s.tip[id] = (s.tip[id] || 0) + 1; return { id, how: 'cheap' };
  }
  const MET = { rain: s => s.results.some(o => RACES[o.id].wet && o.me), stage: s => s.results.some(o => kind(o.id) === 'nat'), front: s => s.results.some(o => o.me === 1), serve: s => s.support >= 20, spin: s => (s.count.stam || 0) >= 8, iron: s => (s.count.high || 0) >= 12 };
  const unlock = s => Object.keys(MET).filter(id => !s.open.includes(id) && MET[id](s)).map(id => { s.open.push(id); return id; });
  const gainBad = (s, id) => s.bad.includes(id) ? null : (s.bad.push(id), id);
  const LIFT = { rush: (o, sp) => sp === 'high' ? -8 : 0, wet: (o, sp, race) => race.wet ? -6 : 0, old: () => 0 };
  function reveal(s, k) { s.known.push(k); return { ab: k, text: HINT[k] }; }
  const formWord = f => f >= 80 ? '絶好調' : f >= 62 ? '好調' : f >= 44 ? 'ふつう' : f >= 26 ? '不調' : '絶不調';

  /* 出来事の結果を当てる。値は足し算。能力の名前は、その力を買う経験点になる */
  function apply(s, fx) {
    for (const k in fx || {}) {
      const v = fx[k];
      if (k in s.ab) Object.keys(PT).forEach((q, i) => { s.pt[q] += Math.round(v * 4.5 * (COST[MIX[k][0]][i] + COST[MIX[k][1]][i]) / 2); });   // 出来事の力も経験点で渡す
      else if (k in s.bond) s.bond[k] = clamp(s.bond[k] + v, 0, 100);
      else if (k in PT) s.pt[k] = Math.max(0, s.pt[k] + v);
      else if (k === 'knee') s.knee = v;
      else if (k === 'money') s.money = Math.max(0, s.money + v);
      else if (k === 'trust') trusted(s, v);
      else s[k] = clamp(s[k] + v, 0, 100);
    }
  }

  /* 賭け：見込みを見せて選ばせる */
  const odds = (s, o) => clamp(sig((s.ab[o.bet.ab] - o.bet.dif + (s.form - 50) * .08) / 9), .12, .9);
  const oddsWord = p => p >= .66 ? '成功しやすい' : p >= .4 ? '五分' : '危ない';
  function settle(s, o, rng) {
    if (!o.bet) { apply(s, o.fx); return { r: o.r }; }
    const ok = rng() < odds(s, o), e = ok ? o.win : o.lose; apply(s, e.fx);
    return { ok, r: e.r, taught: e.teach ? teach(s, e.teach) : null, bad: e.bad ? gainBad(s, e.bad) : null };
  }

  const SPEND = { low: { name: '控えめ', cost: .6, up: -7 }, mid: { name: 'ふつう', cost: 1, up: 0 }, high: { name: '全力', cost: 1.5, up: 8 } };

  /* ---------- 立場：部内の強さの順で決まる（学年は関係ない） ---------- */
  const nth = s => s.pro ? 30 + s.pro.n : (s.year - 1) * 12 + (s.month + 8) % 12;           // 入部から何か月目か
  const overall = s => { const v = Object.values(s.ab); return Math.max(...v) * .66 + v.reduce((a, b) => a + b, 0) / v.length * .34; };
  /* [人, 入った月, 抜ける月, 入ったときの強さ, 1か月の伸び]。名前のない部員は key が空 */
  const TEAM = [['ace', 0, 5, 44, .7], ['', 0, 5, 36, .5], ['', 0, 17, 34, .8], ['', 0, 17, 32, .75], ['', 0, 17, 28, .7], ['hayase', 0, 30, 35, 1.32], ['', 0, 30, 26, .95],
    ['asahina', 12, 30, 48, 1.56], ['', 12, 30, 34, 1.1], ['', 12, 30, 30, 1.05], ['kijima', 24, 30, 30, 1.4], ['', 24, 30, 45, 1]];
  const teamOf = s => s.plan === 'few' ? TEAM.filter((p, i) => i !== 2 && i !== 3 && i !== 4) : s.plan === 'strong' ? [...TEAM, ['', 0, 5, 50, .8], ['', 0, 5, 47, .8]] : TEAM;
  const members = s => s.pro ? 28 : 1 + teamOf(s).filter(p => nth(s) >= p[1] && nth(s) < p[2]).length;
  function standing(s) {
    if (s.pro) {   // 卒業後：チームのエースの強さ（lead）と比べる。約束があれば、少し足りなくてもエース
      const P = s.pro, d = overall(s) + (s.trust - 45) * .05 + (P.promise ? 4 : 0) - P.lead, role = d >= 0 ? 'ace' : d >= -15 ? 'mate' : 'sub';
      return { rank: d >= 0 ? 1 : 2 + Math.min(26, Math.floor(-d / 1.7)), of: 28, role, other: role === 'ace' ? P.second : P.captain };
    }
    const m = nth(s), all = teamOf(s).filter(p => m >= p[1] && m < p[2]).map(p => ({ key: p[0], v: p[3] + (m - p[1]) * p[4] }));
    const mine = overall(s) + (s.trust - 45) * .05, rank = 1 + all.filter(p => p.v > mine).length;
    const other = all.filter(p => p.key).sort((a, b) => b.v - a.v)[0].key;
    return { rank, of: all.length + 1, role: rank === 1 ? 'ace' : rank <= (s.year === 1 ? 6 : 5) ? 'mate' : 'sub', other };
  }
  const JOB = { climb: '山で引く役', flat: '平地で引く役', stam: '長く引く役', sprint: '最後に送り出す役', tech: '下りの先導役', read: '集団のまとめ役' };
  const bestAb = s => Object.keys(AB).reduce((a, k) => s.ab[k] > s.ab[a] ? k : a, 'climb');
  const roleName = s => { const st = standing(s); return st.role === 'ace' ? 'エース' : st.role === 'sub' ? '補欠' : JOB[bestAb(s)]; };

  /* ---------- レース ---------- */
  const kind = id => id.replace(/\d$/, '');
  const raceOf = s => s.pro ? s.pro.race : s.f.cut && (s.year === 2 && s.month === 10 || s.year === 3 && s.month === 3 || s.year === 2 && s.month === 3) ? null : s.month === 8 ? (s.qualified ? 'nat' : 'last') + (s.year > 1 ? s.year : '') : SCHED[s.year + '-' + s.month] || null;
  function startRace(s, id, rng, short) {
    const race = RACES[id], st = standing(s), r = { id, legs: Math.round(clamp(78 + s.base.stam * .35 - s.fatigue * .25 + (s.form - 50) * .15 + (has(s, 'spin') ? SKILLS.spin.legs * power(s, 'spin') : 0), 45, 115)), pos: 0, jobs: 0, disobey: 0, used: [], shown: [], trace: [], short: !!short, stages: 0, hunts: {} };
    if (!s.wave || s.wave.y !== s.year) s.wave = { y: s.year, ...Object.fromEntries(['ogochi', 'kamishiro', 'kurosawa'].map(k => [k, Math.floor(rng() * 3) - 1])) };   // 桐生以外の相手は、年ごとに調子が変わる
    if (!race.solo) {
      const A = race.nation ? 'rival' : race.bye ? 'hayase' : st.other, called = st.role === 'sub' && rng() < .35;   // 欠員が出て、急に出番が来る
      if (race.bye) st.role = 'ace'; else if (race.nation && st.role === 'sub') st.role = 'mate';
      if (race.nation && st.role === 'ace') st.role = s.bond.rival >= 70 && s.trust >= 70 ? 'ace' : 'mate';
      Object.assign(r, { role: called ? 'mate' : st.role, called, A, ace: race.base - (A === 'ace' && !s.pro ? s.knee * 5 : 0) + Math.round((s.bond[A] || 0) * .12) + (s.plan === 'strong' && s.year === 1 ? 9 : 0) });
      if (r.role === 'ace') r.team = s.pro ? Math.round((r.short ? 40 : 62) + (s.bond[A] + s.trust) * .3) : Math.round(55 + (s.bond.hayase + s.bond[A] + s.trust) * .2 + s.bond.kijima * .06 - (s.plan === 'few' && s.year === 1 ? 12 : 0));
      if (r.role === 'sub') r.ace += 14;
    }
    if (r.short && 'ace' in r) r.ace += 20;
    r.road = race.pro && r.role !== 'sub' ? proRoad(s, r, race, rng) : r.role === 'sub' ? crew.beats.map((b, i) => ({ ...b, km: race.beats ? race.beats[i ? 2 : 0].km : race.tour ? [0, 11][i] : Math.round(race.km * [.05, .6][i]) })) : makeRoad(s, r, race, rng);
    return r;
  }
  /* 途中の場面を並べる。大会ごとの場面を1〜2つ残し、あとは毎回ちがう場面を引く。最後の峠と最後の勝負は決まったもの */
  function makeRoad(s, r, race, rng) {
    const own = race.beats, n = own.length - 1, end = { ...own[n], [race.solo ? 'last' : 'rival']: true };
    if (r.id === 'may') return [own[0], end];
    const lv = b => ({ ...b, opts: b.opts.map(o => ({ ...o, dif: (o.dif || 0) + race.lvl, ...(race.solo && o.ok.pos > 0 && { ok: { ...o.ok, pos: Math.round(o.ok.pos * 1.35) } }) })) });
    const mine = new Set(own.slice(0, n).flatMap((b, i) => b.keep ? [i] : [])), want = race.solo ? +(rng() < .3) : 1 + (rng() < .35); while (mine.size < want) mine.add(Math.floor(rng() * n));
    const h = x => { const q = clamp(x / race.km, 0, .999) * (race.prof.length - 1), i = Math.floor(q); return race.prof[i + 1] - race.prof[i]; }, FIT = { up: v => v > .04 ? v : -1, down: v => v < -.03 ? -v : -1, flat: v => .2 - Math.abs(v), any: () => 1 };
    const wet = !!race.wet, big = !!race.big, m = nth(s), used = [], road = [];
    for (let i = 0; i < n; i++) {
      const lo = i ? (own[i - 1].km + own[i].km) / 2 : own[0].km * .6, hi = (own[i].km + own[i + 1].km) / 2, spots = Array.from({ length: 9 }, (_, k) => lo + 1 + (hi - lo - 2) * k / 8), spot = b => spots.reduce((a, x) => FIT[b.ter](h(x)) > FIT[b.ter](h(a)) ? x : a);
      const list = mine.has(i) ? [] : W.POOL.filter(b => !used.includes(b) && (race.solo || b.at.includes(i)) && (!b.wet || wet) && (!b.dry || !wet) && (!b.big || big) && (!b.from || m >= b.from && !race.noRival) && FIT[b.ter](h(spot(b))) > 0);
      if (!list.length) { road.push({ ...own[i], mid: true }); continue; }
      const b = pickOf(rng, list); used.push(b); road.push({ ...lv(b), km: Math.round(spot(b)), mid: true });
    }
    const days = Object.keys(W.DAYS); r.day = wet ? 'wet' : pickOf(rng, days.filter(k => k !== 'wet' && (k !== 'hot' || big)));
    if (big) {
      r.plan = pickOf(rng, Object.keys(W.PLANS)); const P = W.PLANS[r.plan], c = [...P.clue]; for (const i of [0, 1]) road[i].clue = c.splice(Math.floor(rng() * c.length), 1)[0];
      if (s.ab.read >= 60 || has(s, 'map')) road[2].clue = '走りを読む目が、答えを出した。' + P.sure;
      road.push({ km: end.km - 1, q: '{R}の狙いは？', say: ['最後の峠が近い。ここまでの{R}の様子を、思い出す。'], opts: Object.keys(W.PLANS).map(k => ({ t: W.PLANS[k].ans, plan: k })) });
    }
    if (rng() < (wet ? .45 : .33)) { const T = pickOf(rng, W.TROUBLE), i = big ? 1 + Math.floor(rng() * 2) : 1, at = road[i] || end; road.splice(i, 0, { ...lv(T.omen), km: at.km - 1, omen: true, T: { ...lv(T.hit), hit: true, out: T.out } }); }
    return [{ km: 0, q: 'どう走る？', say: ['号砲まで、あと3分。今日の走り方を決める。'], opts: tactics(s, r) }, ...road, end, ...(race.final ? [{ ...race.final, km: race.km - .5, final: true }] : [])];
  }
  /* 卒業後のコース。1日レースはその大会だけの場面＋毎回ちがう場面、数日間のレースは濃く描く日だけ。short は調子を合わせない大会（判断1〜2回） */
  function proRoad(s, r, race, rng) {
    const up = b => ({ ...b, opts: b.opts.map(o => ({ ...o, dif: o.dif + race.lvl })) }), road = [], used = [], days = Object.keys(W.DAYS).filter(k => k !== 'wet');
    r.day = race.wet ? 'wet' : pickOf(rng, days);
    if (race.tour) { for (const p of r.short ? [pickOf(rng, race.stages)] : race.stages) { const list = Q.TOUR[p.kind].filter(b => !used.includes(b)), b = pickOf(rng, list.length ? list : Q.TOUR[p.kind]); used.push(b); road.push({ ...up(b), km: p.day, mid: true }); } }
    else {
      const own = race.own ? pickOf(rng, race.own) : null, spots = r.short ? [.55] : [.28, .5, .7], at = own ? Math.floor(rng() * spots.length) : -1;
      spots.forEach((q, i) => {
        const pool = race.home ? W.POOL.filter(b => !b.from && (!b.wet || race.wet) && (!b.dry || !race.wet)) : [...Q.POOL, ...W.POOL.filter(b => ['にらみ合いの登り', '折り返しの続く下り', '止まりそうな集団', 'ふるい落とし'].includes(b.ti))];
        const b = i === at ? own : pickOf(rng, pool.filter(b => !used.includes(b))); used.push(b); road.push({ ...up(b), km: Math.round(race.km * (q + (rng() - .5) * .08)), mid: true });
      });
    }
    const end = { ...up(race.climb), km: race.tour ? race.km - 2 : Math.round(race.km * .94), rival: true };
    if (!r.short && !race.flat && !race.bye) { r.plan = pickOf(rng, Object.keys(W.PLANS)); const P = W.PLANS[r.plan], c = [...P.clue]; for (const i of [0, 1]) if (road[i]) road[i].clue = c.splice(Math.floor(rng() * c.length), 1)[0]; if (s.ab.read >= 74 || has(s, 'map')) road[road.length - 1].clue = '走りを読む目が、答えを出した。' + P.sure; }
    if (!race.bye && rng() < (r.short ? .12 : race.wet ? .4 : .28)) { const T = pickOf(rng, W.TROUBLE), i = Math.floor(rng() * road.length); road.splice(i, 0, { ...up(T.omen), km: road[i].km - (race.tour ? 0 : 2), omen: true, T: { ...up(T.hit), hit: true, out: T.out } }); }
    const guess = r.plan ? [{ km: end.km - (race.tour ? 0 : 2), q: '{R}の狙いは？', say: ['勝負の峠が近い。ここまでの{R}の様子を、思い出す。'], opts: Object.keys(W.PLANS).map(k => ({ t: W.PLANS[k].ans, plan: k })) }] : [];
    return [...(r.short ? [] : [{ km: 0, q: 'どう走る？', say: [race.tour ? '出発の前の夜。この' + race.km + '日間の走り方を決める。' : '号砲まで、あと3分。今日の走り方を決める。'], opts: tactics(s, r, race.tour ? Q.TACTICS : W.TACTICS) }]), ...road, ...guess, ...(r.short && r.role === 'mate' && rng() < .5 ? [] : [end]), { ...race.final, km: race.tour ? race.km - .3 : race.km - .5, final: true }];
  }
  /* 走る前の作戦。強さは育てた力が軸で、その日の条件で上下する */
  function tactics(s, r, list = W.TACTICS) {
    const all = Object.values(s.ab).reduce((a, b) => a + b, 0) / 6, D = W.DAYS[r.day];
    return Object.entries(list).map(([k, T]) => { const v = clamp((T.fit.reduce((a, x) => a + s.ab[x], 0) / 2 - all) / 3.5, -3, 4) + (D.plus === k ? 2.5 : D.minus === k ? -2.5 : 0); return { t: T.name, tac: k, v, text: T.text, fit: T.fit.map(x => AB[x]).join('・'), word: v >= 3 ? 'よく合う' : v >= 0 ? '合う' : v > -3 ? 'あまり合わない' : '合わない' }; });
  }
  /* 桐生は競り合うほど強くなる（こちらも、競り合うたびに経験点が入る） */
  const edge = s => clamp((s.bond.rival - 30) * .06, 0, 4.5);
  /* いま何番手か。最後の順位の決まり方と同じ向きに動く */
  function placeOf(s, r) {
    const race = RACES[r.id]; if (race.solo) return clamp(Math.round(46 - r.pos * .85), 1, race.field);
    const q = r.role === 'ace' || r.disobey ? r.pos / (race.hard || 40) : Math.min(1, (r.ace - 12) / (race.need - 12) * 1.05) + Math.min(0, r.pos) / 90; return clamp(Math.round(1 + 30 * Math.max(0, 1 - q) ** 1.35), 1, race.field);
  }
  const behind = place => Math.round((place - 1) * 1.6);   // 先頭との差（秒）
  /* 次の場面。持っている特技の選択肢もここで足す */
  function nextBeat(s, r) {
    if (r.dnf || !r.road.length) return null; const b = { ...r.road.shift() }; r.cur = b;
    if (r.role === 'ace' && b.opts.filter(o => able(s, r, o)).length < 2) r.team = Math.max(r.team, ...b.opts.filter(o => o.e && o.mate).map(o => o.mate));   // 仲間の力が尽きても、最後のひと押しだけは残る
    const free = b.opts.filter(o => able(s, r, o)); if (!r.role && r.id === 'may' || r.role === 'sub') return b;
    const fits = x => x.trouble ? b.hit : x.goal === 'lead' ? b.final && r.role === 'mate' : x.goal ? b.last || b.final && blessed(s, r) : b.mid && b.ter === x.ter && (!x.low || r.legs < 45);
    const id = Object.keys(W.SPECIAL).filter(k => has(s, k) && !r.used.includes(k) && fits(W.SPECIAL[k])).sort((a, c) => s.ab[W.SPECIAL[c].ab] - s.ab[W.SPECIAL[a].ab])[0]; if (!id) return b;
    const x = W.SPECIAL[id], like = b.final ? b.opts.filter(o => o.mode === x.goal && (r.role === 'ace' ? o.e : !o.e)) : free.filter(o => o.ab && !o.job && !o.e && !o.luck), dif = like.reduce((a, o) => a + o.dif, 0) / like.length - 4;
    const [ok, ng] = b.hit ? [{ pos: -2, legs: 6 }, { pos: -10 }] : b.last ? [{ pos: 27 }, { pos: 8 }] : [{ pos: 18, ace: 14 }, { pos: 4, ace: 5 }];
    b.opts = [...b.opts, { t: x.t, skill: id, ab: x.ab, dif, cost: x.cost, ...(b.final ? { mode: x.goal, job: x.goal === 'lead' ? 1 : undefined, e: r.role === 'ace' ? 1 : undefined, disobey: r.role === 'mate' && x.goal === 'self' ? 1 : undefined } : { ok: { ...ok, text: x.ok }, ng: { ...ng, text: x.ng } }) }];
    return b;
  }
  const able = (s, r, o) => Object.entries(o.need || {}).every(([k, v]) => (k in s.ab ? s.ab[k] : s.bond[k]) >= v)
    && (r.role === 'ace' ? !o.job && !o.disobey : !o.e && (r.role || !o.job)) && (o.mate || 0) <= (r.team || 0);
  /* 先輩や仲間から「お前が行け」と言われるか（信頼と絆） */
  const blessed = (s, r) => r.role === 'ace' || (kind(r.id) !== 'pref' && s.trust + r.jobs * 4 >= 62 && s.bond[r.A] >= 40);
  const power = (s, id) => s.gold.includes(id) ? 1.6 : 1;   // 金の特技は効き目が大きい
  function costOf(s, r, o, sp) {
    if (!o.cost) return 0;
    let c = o.cost * SPEND[sp].cost * clamp(1 - (s.base.stam - 30) * .006, .7, 1.1);
    const at = r.cur.km / RACES[r.id].km;
    if (o.job) c *= by(s, 'wind', 1, .85, .72, .85); if (o.ab === 'tech') c *= by(s, 'rain', 1, .5, .3, .5);
    if (o.mode) c *= by(s, 'clutch', 1, 1, 1, .75); if (at < .4) c *= by(s, 'start', 1, 1, 1, .75); if (at > .65) c *= by(s, 'diesel', 1, 1, 1, .78); if (o.ab === 'flat' && !o.job) c *= by(s, 'escape', 1, 1, 1, .75);
    if (r.tac && r.cur.mid) c *= r.tac.k === 'save' ? .8 : r.tac.k === 'front' ? 1.12 : 1;
    for (const id of s.own) if (SKILLS[id].save && SKILLS[id].on(o)) c *= SKILLS[id].save ** power(s, id);
    return Math.max(1, Math.round(c));
  }
  /* レースで効く特性。[特性, 足す値] の並び。振り返りにも使う */
  function born(s, r, o, race) {
    const at = (r.cur ? r.cur.km : 0) / race.km, b = r.cur || {}, x = [], add = (id, when, n, up, two) => { const v = when ? by(s, id, 0, n, up, two) : 0; if (v) x.push([id, v]); };
    add('heat', r.day === 'hot' || s.month === 8, 3, 5, 3);
    add('light', o.ab === 'climb', 3, 4.5, 3); add('light', o.ab === 'flat', -1.5, -2.5, 0);
    add('hate', b.rival || o.mode === 'self', 4, 6, 4);
    add('start', at < .4, 4, 6, 4); add('diesel', at > .65, 3, 5, 3);
    add('escape', o.ab === 'flat' && !o.job && !o.e, 5, 7, 5);
    add('clutch', o.mode, 6, 8, 6); add('calm', b.omen || b.hit, 0, 0, 6);
    add('rain', o.ab === 'tech', 0, 0, 3); add('wind', o.job, 0, 0, 3);
    return x;
  }
  /* 調子の効き方。good は絶好調に近いとき、bad は不調のとき */
  function mood(s) {
    const f = (s.form - 50) * .1; if (f < 0 && (is(s, 'calm') || has(s, 'home'))) return 0;
    return f * (f > 0 ? by(s, 'mood', 1, 1.8, 2.4, 1.5) * by(s, 'calm', 1, 1, 1.5, 1) : by(s, 'mood', 1, 1.8, 1.8, .9));
  }
  /* 強さと難しさの差。0 で五分。tired は脚が足りなくて引かれた分 */
  function score(s, r, o, sp) {
    const race = RACES[r.id], left = r.legs - costOf(s, r, o, sp), tired = left < 20 ? (20 - left) * .5 : 0;
    let x = s.ab[o.ab] - o.dif - (r.role === 'sub' ? 0 : race.dif) + 5 + (o.cost ? SPEND[sp].up : 0) + mood(s) + born(s, r, o, race).reduce((a, e) => a + e[1], 0);
    for (const id of s.own) if (SKILLS[id].up && SKILLS[id].on(o, r, race)) x += SKILLS[id].up * power(s, id) * (s.pro ? .5 : 1);   // 卒業後は特技が増えるので、1つずつの効き目は半分
    for (const id of s.bad) x += LIFT[id](o, sp, race);
    const b = r.cur || {}, T = r.tac, goal = b.final || b.last;
    if (T) x += T.k === 'front' ? (b.mid ? T.v : 0) : T.k === 'save' ? (goal ? T.v + 2 : 0) : b.rival || goal || o.hunt ? T.v : 0;
    if (b.rival || o.mode === 'self') { x -= race.noRival ? s.wave.kurosawa * 2.5 : edge(s); if (r.mark) x += r.mark > 0 ? 4 : -3; }
    if (o.mode === 'self') x -= 7.5 + Math.max(0, placeOf(s, r) - 8) * .35;
    if (race.solo && nth(s) >= 6) x -= (o.ab === 'sprint' ? s.wave.ogochi : o.ab === 'flat' ? s.wave.kamishiro : 0) * 2;
    if (race.big) x -= 3;
    if (s.pro) x += (s.pro.peak ? 4 : -2) - (s.mind < 30 ? 5 : 0) - Math.min(4, s.pro.scar);   // 調子の山・心の不調・古傷
    if (o.mode) x += r.legs * .06 + (o.mode === 'self' ? r.pos * .22 : 0);
    return { x: x - tired, tired };
  }
  const chance = (s, r, o, sp) => !o.ab ? o.luck || 1 : clamp(sig(score(s, r, o, sp).x / (s.pro ? 10 : 7)), .02, .97);
  const word = p => p >= .75 ? '自信あり' : p >= .5 ? 'いけそう' : p >= .28 ? 'きびしい' : '無謀';
  /* 効いた特技のうち、画面に出すもの。1つのレースで1回ずつ、人からもらった特技を先に */
  function shine(s, r, o) {
    const id = o.skill || s.own.filter(k => k !== 'note' && !r.shown.includes(k) && (SKILLS[k].up || SKILLS[k].save) && SKILLS[k].on(o, r, RACES[r.id])).sort((a, b) => (PEOPLE[SKILLS[b].from] ? 1 : 0) - (PEOPLE[SKILLS[a].from] ? 1 : 0))[0];
    if (id) r.shown.push(id); return id;
  }
  function decide(s, r, o, sp, rng) {
    const b = r.cur, race0 = RACES[r.id];
    if (o.tac) { r.tac = { k: o.tac, v: o.v }; const d = { front: 6, save: -4, early: 0 }[o.tac]; r.pos += d; if ('ace' in r) r.ace += Math.round(d * .6); return { ok: true, p: 1, text: W.TACTICS[o.tac].r }; }
    if (o.plan) { r.mark = o.plan === r.plan ? 1 : -1; r.ace += r.mark > 0 ? 5 : -3; r.road[0].tell = W.PLANS[r.plan].say + (r.mark > 0 ? '……読みどおりだ！' : '……読みと、違う。'); return { ok: true, p: 1, text: '狙いを1つに決めた。あとは、{R}が動くのを待つだけだ。' }; }
    const from = placeOf(s, r), p = chance(s, r, o, sp), ok = rng() < p, glow = ok ? shine(s, r, o) : null;
    if (o.ab) { const m = score(s, r, o, sp); r.trace.push({ km: b.km, q: b.q, ab: o.ab, ok, p, glow, born: ok ? born(s, r, o, RACES[r.id]).filter(e => e[1] > 0).map(e => e[0]) : [], have: Math.round(s.ab[o.ab]), need: Math.round(s.ab[o.ab] + (s.pro ? 8.5 : 6) - m.x), tired: m.tired, form: s.form, swing: o.mode ? 30 : Math.abs((o.ok.pos || 0) - (o.ng.pos || 0)) + Math.abs((o.ok.ace || 0) - (o.ng.ace || 0)) * .5 }); }
    r.legs = Math.max(0, r.legs - costOf(s, r, o, sp)); if (o.skill) r.used.push(o.skill);
    if (o.mate) r.team -= o.mate;
    if (o.job) r.jobs++;
    if (o.disobey) r.disobey++;
    if (o.mode) return { ok, p, glow, from };
    const e = ok ? o.ok : o.ng; let out;
    if (b.omen && !ok) r.road.unshift({ ...b.T, km: b.km + .5, bold: !!o.luck });
    if (b.hit && !ok && b.bold && rng() < .5) { r.dnf = true; out = b.out; }
    if (b.rival && ok && e.scene) r.duel = true;
    let won = false; if (o.hunt && ok) { r.hunts[o.hunt] = (r.hunts[o.hunt] || 0) + 1; won = rng() < (r.tac && r.tac.k === 'early' ? .7 : .45); if (won) r.stages++; }
    if (race0.tour && b.mid) r.legs = Math.min(100, r.legs + 15);   // 次の濃い日までに、少し戻る
    r.pos += (e.pos || 0) + (r.role === 'ace' ? (e.ace || 0) * .4 : 0); if ('ace' in r) r.ace += e.ace || 0;
    r.legs = clamp(r.legs + (e.legs || 0) - (e.cost || 0), 0, 110);
    trusted(s, r.role === 'ace' ? Math.max(0, e.trust || 0) : e.trust || 0);
    for (const k in s.bond) if (k !== 'ace' && e[k]) s.bond[k] = clamp(s.bond[k] + e[k], 0, 100);
    return { ok, p, glow, from, to: placeOf(s, r), text: e.text, scene: e.scene, out, won };
  }
  function finish(s, r, o, ok, rng) {
    const race = RACES[r.id], k = race.pro ? '' : kind(r.id), out = { id: r.id, name: race.name, field: race.field, y: s.year, m: s.month, role: r.role, A: r.A, from: placeOf(s, r) };
    const bond = (n, d) => { s.bond[n] = clamp(s.bond[n] + d, 0, 100); };
    if (r.dnf) out.dnf = true;
    if (race.solo && r.dnf) { out.good = false; trusted(s, 1); }
    else if (race.solo) {
      out.me = clamp(Math.round(46 - r.pos * .85 - r.legs * .06 + (rng() - .5) * 8), 1, race.field);
      out.good = out.me <= race.goal; trusted(s, out.good ? 8 : 2);
    } else if (r.role === 'sub' || r.dnf || o.mode === 'lead') {
      const power = r.ace + (ok ? 20 : 6) + (r.role === 'ace' ? r.team * .5 + r.pos * .3 : 0), x = (power - race.need) / 9;
      out.ace = rng() < sig(x) ? 1 : clamp(2 + Math.floor(((race.need + 8 - power) / 9 + rng() * 2) * (race.wide || 1)), 2, 30);
      if (r.role !== 'sub' && !r.dnf) out.me = clamp(Math.round((r.role === 'ace' ? 6 : 18) + rng() * 16 - r.legs * .1 - r.pos * .2), out.ace + 1, race.field);
      trusted(s, r.dnf ? 2 : 8); bond(r.A, r.dnf ? 4 : 12); out.mode = r.dnf ? 'dnf' : 'lead';
      s.support += r.jobs + (r.role === 'sub' ? 2 : 0) + (out.ace <= 3 ? 4 : out.ace <= 8 ? 2 : 0);
    } else {
      out.ok = ok; out.me = ok ? 1 : clamp(2 + Math.floor((((race.hard || 40) - r.pos) / 7 + rng() * 5) * (race.wide || 1)), 2, 40);
      out.ace = clamp(Math.floor(5 + (race.need - r.ace) / 8 + rng() * 5), ok ? 2 : 1, 40); if (out.ace === out.me) out.ace++;
      out.mode = 'self'; out.blessed = blessed(s, r);
      if (!out.blessed) { trusted(s, ok ? -10 : -22); bond(r.A, ok ? -12 : -22); }
      else if (r.role === 'ace') { trusted(s, ok ? 12 : 3); bond(r.A, ok ? 10 : 4); }
      bond('rival', ok ? 25 : 8);
    }
    if (!out.good && by(s, 'hate', 0, 0, 0, 1)) for (const k in PT) s.pt[k] += 14;   // 負けず嫌い：負けを力に変える
    if (race.big && !race.noRival && (o.mode === 'self' || r.duel) && !r.dnf) { out.grow = Math.round(10 + edge(s) * 3); s.pt.leg += out.grow; s.pt.body += Math.round(out.grow / 2); }
    out.best = Math.min(out.me || 999, out.ace || 999);
    if (race.pro) { out.pro = true; out.stages = r.stages; out.short = r.short; out.good = !out.dnf && (r.role === 'ace' || out.mode === 'self' ? out.me <= race.goal : out.ace <= 3 || out.stages > 0); out.prizes = r.dnf ? [] : Object.keys(r.hunts).filter(h => r.hunts[h] >= 2 || r.hunts[h] && race.tour && rng() < .3); }
    if (k === 'pref') out.good = s.qualified = out.best <= 3;
    if (k === 'nat') out.good = out.best <= 8;
    if (k === 'last') out.good = out.best <= 3;
    s.fatigue = clamp(s.fatigue + (r.role === 'sub' ? 4 : race.big ? 22 : 10), 0, 100);
    if (r.role !== 'sub' && !s.found.includes('ride') && rng() < .6) out.trait = notice(s, 'ride');
    s.results.push(out);
    s.log.push({ y: s.year, m: s.month, t: race.name.split('　')[0] + (r.stages ? '（区間優勝' + (r.stages > 1 ? r.stages + '回' : '') + '）' : '') + '　' + (out.dnf ? '途中でやめる' : out.me ? '自分 ' + out.me + '位' : '補給と下見') + (out.ace ? '・' + PEOPLE[r.A].call + ' ' + out.ace + '位' : '') });
    return out;
  }

  /* レースの振り返り。いちばん響いた場面と、その理由。need は「見込み7割」に要った強さ */
  function review(r, out) {
    const t = r.trace, good = !!(out.good || out.best === 1) && !out.dnf; if (!t.length || r.role === 'sub') return null;
    const pool = t.filter(x => x.ok === good), key = (pool.length ? pool : t).reduce((a, x) => x.swing >= a.swing ? x : a);
    const why = good ? 'win' : key.ok ? 'clean' : key.p >= .6 ? 'luck' : key.tired >= 4 ? 'legs' : key.form < 40 ? 'form' : 'lack';
    return { points: t, key, why, short: t.length < 3, glow: [...new Set(t.map(x => x.glow).filter(Boolean))], born: [...new Set(t.flatMap(x => x.born))] };
  }

  /* ---------- 冬の目標：12月の初めに1つ選び、1月の終わりに試す。届かなくても損はない ---------- */
  function aims(s) {
    const ks = Object.keys(BASE).sort((a, b) => s.base[b] - s.base[a]), low = ks[5], top = MIX[TYPES[s.type].ab].reduce((a, b) => s.base[a] <= s.base[b] ? a : b), up = (k, n) => ({ base: k, to: Math.min(99, s.base[k] + n), text: BASE[k] + 'を' + Math.min(99, s.base[k] + n) + 'まで上げる' });
    const hard = { count: 'high', from: s.count.high || 0, to: 3, text: '「追い込む」練習を3回する' }, who = { count: 'mates', from: s.count.mates || 0, to: 6, text: '仲間と走る（のべ6人）' };
    return s.year === 1 ? [{ ...up(top, 7), t: '得意な所を、もっと伸ばす', fx: { leg: 30, body: 30 } }, { ...up(low, 9), t: 'いちばん弱い所を直す', fx: { head: 45, body: 25 } }, { ...hard, t: 'とにかく、追い込む', fx: { body: 40 }, teach: 'mori' }]
      : [{ ...up(top, 6), t: '主将が、背中で見せる', fx: { leg: 40, body: 30, asahina: 8 } }, { ...who, t: '全員で走り、全員で速くなる', fx: { hayase: 8, asahina: 8, body: 25 }, teach: 'hayase' }, { ...hard, t: 'いちばんきつい冬にする', fx: { body: 45, leg: 25, trust: 5 } }];
  }
  const aimNow = s => s.aim.base ? s.base[s.aim.base] : (s.count[s.aim.count] || 0) - s.aim.from;
  function closeAim(s) { const a = s.aim, ok = aimNow(s) >= a.to, out = { ok, now: aimNow(s), aim: a }; s.aim = null; if (ok) { apply(s, a.fx); if (a.teach) out.taught = teach(s, a.teach); } return out; }

  /* 特性が分かってしばらくすると、その特性だけの話が1つ起きる */
  const taleOf = s => s.found.map(k => s.trait[k]).find(id => { const k = TRAITS[id].slot; return !s.twist[k] && nth(s) >= Math.max(2, s.since[k] + 1) && !(TALE[id].who === 'coach' && away(s)) && !(TALE[id].bg === 'winter' && s.month < 12 && s.month > 2); });
  const twist = (s, id, w) => { s.twist[TRAITS[id].slot] = w; };

  /* ---------- 月の出来事 ---------- */
  function mainEvent(s, rng) {
    if (s.year === 1 && s.month === 3) s.f.ace = s.knee < 3 && s.bond.ace >= 45 ? 'pro' : 'shop';
    const list = MAIN[s.year + '-' + s.month]; if (!list) return null;
    const role = standing(s).role, hit = list.filter(e => e.if && e.if(s, role));
    return pickOf(rng, hit.length ? hit : list.filter(e => !e.if));
  }
  /* 部の事情の話。only が付くと本筋の代わりになる */
  function planEvent(s) { const e = CASES[s.plan].ev[s.year + '-' + s.month]; return Array.isArray(e) ? e.find(x => !x.if || x.if(s)) : e || null; }
  const FROM = { mizuno: 0, mother: 0, hayase: 0, mori: 0, coach: 0, rival: 6, ogochi: 7, kamishiro: 7, asahina: 13, kijima: 24 };
  /* 練習や休みで一緒に過ごした人の話が進む。前の話から2回会うと次へ */
  function arcOf(s, who, rng) {
    const due = who.filter(k => ARC[k] && nextArc(s, k) && nth(s) >= Math.max(FROM[k], nextArc(s, k).from || 0) && (s.met2[k] || 0) >= (GUEST.includes(k) || HOME.includes(k) ? 1 : 2));
    return due.length ? pickOf(rng, due) : null;
  }
  function closeArc(s, k) { s.arc[k] = (s.arc[k] || 0) + 1; s.met2[k] = 0; return nextArc(s, k) ? null : teach(s, k, true); }
  function betOf(s, rng) {
    const m = nth(s), list = BETS.filter(b => !s.bets.includes(b.ti) && m >= (b.from || 0) && m <= (b.to === undefined ? 99 : b.to) && !(b.coach && away(s)) && !(b.bg === 'winter' && s.month < 12 && s.month > 2));
    if (!list.length || rng() > .8) return null; const b = pickOf(rng, list); s.bets.push(b.ti); return b;
  }
  const nextArc = (s, k) => ARC[k][s.arc[k] || 0];
  const meet = (s, who, ti) => { if (who && ti) s.met.push({ y: s.year, m: s.month, who, ti }); };

  /* ---------- 進路 ---------- */
  function offers(s) {
    const nat = s.results.filter(o => kind(o.id) === 'nat'), me = Math.min(999, ...nat.map(o => o.me || 999));
    return { europe: me <= 3 ? '全国' + me + '位の走りが、海の向こうに届いた' : me <= 8 && s.trust >= 80 ? '久保寺監督の強い推薦' : null,
      pro: me <= 8 ? '全国' + me + '位の実績' : s.support >= 40 ? '仲間を勝たせる走りへの、高い評価' : s.f.ace === 'pro' && s.bond.ace >= 75 ? '三枝先輩の紹介' : null,
      univ: nat.length ? '全国に出た選手としての特待生' : '一般入部' };
  }

  /* ---------- 本物の数値（能力から見える形に直したもの。遊びの計算には使わない） ---------- */
  function real(s) {
    const a = s.ab, v = a.climb * .45 + a.stam * .35 + a.flat * .2, wkg = 3.2 + (v - 28) * .0448;
    return { ftp: Math.round(wkg * s.body.w), wkg: Math.round(wkg * 10) / 10, peak: Math.round((11 + (a.sprint - 28) * .13) * s.body.w), pulse: Math.round(64 - (s.base.stam - 28) * .4), h: s.body.h, w: s.body.w, km: s.km };
  }
  /* 次の半月へ */
  function nextHalf(s) { if (!s.half) s.half = 1; else { s.half = 0; s.called = false; nextMonth(s); } }
  /* 次の月へ。4月に学年が上がり、背も伸びる */
  function nextMonth(s) {
    s.month = s.month % 12 + 1;
    if (s.month === 4) { s.year++; s.km = 0; s.qualified = false; s.body.h += s.year === 2 ? 2 : 1; s.body.w = Math.round(s.body.h * s.body.h * .00204); }
  }
  const toRace = s => { if (s.pro) { const id = s.pro.race || s.pro.cal[s.pro.q + 1]; return id ? { id, n: s.pro.race ? 0 : 3, name: RACES[id].name } : null; } const t = { ...s }; for (let n = 0; n < 12; n++) { const id = raceOf(t); if (id) return { id, n, name: t.month === 8 && n ? '夏の大一番' : RACES[id].name.split('　')[0] }; if (t.year === 3 && t.month === 9) return null; t.month = t.month % 12 + 1; if (t.month === 4) t.year++; } return null; };
  return { isBoss, PRIZE: Q.PRIZE, sig, trusted, TALE, REACT, WINTER, review, aims, aimNow, closeAim, taleOf, twist, BASE, AB, MIX, lifts, FINDS, KINDS, upgrade, TYPES, SLOTS, TRAITS, HINT, POWER, SPEND, RACES, PEOPLE, ARC, MAIN, PT, MENU, FAV, SKILLS, BAD, BETS, CASES, newGame, gather, inviteList, invite, shines, bondOf, away, outlook, restOf, train, price, skillCost, skillState, skillOf, canBuy, buy, autoBuy, teach, unlock, gainBad, reveal, formWord, apply, odds, oddsWord, settle, startRace, able, blessed, costOf, chance, word, decide, finish, nextBeat, placeOf, behind, ROAD: W, raceOf, clamp, pickOf, nth, overall, members, standing, roleName, kind, mainEvent, planEvent, arcOf, closeArc, betOf, nextArc, meet, offers, real, nextHalf, nextMonth, toRace };
});
