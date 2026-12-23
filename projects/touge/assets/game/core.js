// 「峠の向こうへ」のゲームの決まり（画面を持たない。tool/core_test.mjs から試す）。文章は story.js、レースは races.js
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./races.js'), require('./story.js')); else root.Core = make(root.Races, root.Story); })(this, function (R, S) {
  'use strict';
  const { RACES, SCHED, crew } = R, { PEOPLE, MAIN, ARC } = S;
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: 'スタミナ', tech: '技術', read: '読み' };
  const TYPES = {
    climb: { name: '山の選手', text: '登りで勝負する', ab: 'climb' },
    sprint: { name: 'ゴール前の選手', text: '最後の直線で勝負する', ab: 'sprint' },
    flat: { name: '逃げの選手', text: '1人で風を切って進む', ab: 'flat' },
    stam: { name: '総合の選手', text: '何でもこなし、最後まで落ちない', ab: 'stam' },
  };
  const GIFTS = {
    rain: { name: '下りの度胸', text: '下りや曲がり道で、脚を使わずに進める' },
    heal: { name: '回復が早い', text: '毎月、疲れがよく抜ける' },
    clutch: { name: 'ここ一番に強い', text: 'ゴール前の勝負で力が出る' },
    wind: { name: '風を読む', text: '仲間を引く仕事で、脚が長持ちする' },
    calm: { name: 'あわてない', text: '調子が悪い日でも崩れにくい' },
  };
  const HINT = {
    climb: '坂の途中で気づいた。みんなの息は荒いのに、自分だけ乱れていない。',
    flat: '向かい風の直線で、後ろの先輩が離れていった。速さは変えていないのに。',
    sprint: '最後の50メートル、体が勝手に前へ出た。森下が時計を二度見している。',
    stam: '100キロ走った帰り道。まだ走れると言ったら、早瀬に変な顔をされた。',
    tech: '濡れた下りで、線が一本だけ光って見えた。そこを通ると、ブレーキが要らない。',
    read: '集団の中で、誰が次に動くかが先に分かった。3回続けて当たった。',
  };
  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const sig = x => 1 / (1 + Math.exp(-x));
  const trusted = (s, d) => { s.trust = clamp(Math.round((s.trust + (d > 0 ? d * clamp((104 - s.trust) / 85, .08, 1) : d)) * 10) / 10, 0, 100); }; // 高いほど上がりにくい
  const pickOf = (r, a) => a[Math.floor(r() * a.length)];

  function newGame(name, type, rng) {
    const s = { name: (name || '').trim().slice(0, 12) || '青木', type, gift: pickOf(rng, Object.keys(GIFTS)), year: 1, month: 4,
      ab: {}, talent: [], known: [], fatigue: 15, form: 55, trust: 30, bond: { hayase: 20, ace: 20, mori: 20, rival: 0, mizuno: 0, mother: 50, ogochi: 0, kamishiro: 0, asahina: 0, kijima: 0 },
      knee: 0, results: [], qualified: false, f: {}, arc: {}, met: [], log: [], support: 0, km: 0,
      body: { h: 164 + Math.floor(rng() * 13), w: 0 } };
    s.body.w = Math.round(s.body.h * s.body.h * .00204);
    for (const k in AB) s.ab[k] = 24 + Math.floor(rng() * 8);
    s.ab[TYPES[type].ab] += 6;
    const pool = Object.keys(AB);
    while (s.talent.length < 2) { const k = pickOf(rng, pool); if (!s.talent.includes(k)) s.talent.push(k); }
    s.start = { ...s.ab };
    return s;
  }

  const POWER = { low: { name: '軽め', gain: 2.2, tire: 6 }, mid: { name: '普通', gain: 3.8, tire: 15 }, high: { name: '追い込む', gain: 5.8, tire: 28 } };
  const RIDE = { rest: 250, low: 700, mid: 1100, high: 1500 };
  /* 強くなるほど伸びにくい。高校のあいだは60台が目安で、上はプロ編のために空けてある */
  const taper = v => clamp((80 - v) / 48, .12, 1.05);
  const injuryRisk = f => clamp((f - 62) / 75, 0, .5);
  function train(s, focus, power, rng, times = 1) {
    const out = { gains: {}, hint: null, hurt: false, rest: focus === 'rest' };
    s.fatigue = clamp(s.fatigue - (s.gift === 'heal' ? 20 : 13), 0, 100);
    s.km += RIDE[out.rest ? 'rest' : power] * times;
    if (out.rest) s.fatigue = clamp(s.fatigue - 32, 0, 100);
    else {
      const p = POWER[power];
      s.fatigue = clamp(s.fatigue + p.tire * (times > 1 ? 1.3 : 1), 0, 100);
      out.hurt = rng() < injuryRisk(s.fatigue);
      const up = (k, v) => { v = Math.round(v * 10) / 10; s.ab[k] = clamp(Math.round((s.ab[k] + v) * 10) / 10, 0, 100); out.gains[k] = v; };
      const g = p.gain * times * taper(s.ab[focus]) * (s.talent.includes(focus) ? 1.55 : 1) * (TYPES[s.type].ab === focus ? 1.2 : 1) * (.85 + rng() * .3) * (out.hurt ? .4 : 1);
      up(focus, g);
      if (focus !== 'stam' && focus !== 'read') up('stam', p.gain * .22 * taper(s.ab.stam));
      if (s.talent.includes(focus) && !s.known.includes(focus) && rng() < .5) out.hint = reveal(s, focus);
    }
    if (out.hurt) s.fatigue = clamp(s.fatigue - 15, 0, 100);
    s.form = clamp(Math.round(82 - s.fatigue * .72 + (out.rest ? 8 : 0) - (out.hurt ? 18 : 0) + (rng() - .5) * 16), 5, 100);
    return out;
  }
  function reveal(s, k) { s.known.push(k); return { ab: k, text: HINT[k] }; }
  const formWord = f => f >= 80 ? '絶好調' : f >= 62 ? '好調' : f >= 44 ? 'ふつう' : f >= 26 ? '不調' : '絶不調';

  /* 出来事の結果を当てる。値は足し算、ab.* は能力 */
  function apply(s, fx) {
    for (const k in fx || {}) {
      const v = fx[k];
      if (k in s.ab) s.ab[k] = clamp(Math.round((s.ab[k] + v) * 10) / 10, 0, 100);
      else if (k in s.bond) s.bond[k] = clamp(s.bond[k] + v, 0, 100);
      else if (k === 'knee') s.knee = v;
      else if (k === 'trust') trusted(s, v);
      else s[k] = clamp(s[k] + v, 0, 100);
    }
  }

  const SPEND = { low: { name: '控えめ', cost: .6, up: -7 }, mid: { name: 'ふつう', cost: 1, up: 0 }, high: { name: '全力', cost: 1.5, up: 8 } };

  /* ---------- 立場：部内の強さの順で決まる（学年は関係ない） ---------- */
  const nth = s => (s.year - 1) * 12 + (s.month + 8) % 12;           // 入部から何か月目か
  const overall = s => { const v = Object.values(s.ab); return Math.max(...v) * .55 + v.reduce((a, b) => a + b, 0) / v.length * .45; };
  /* [人, 入った月, 抜ける月, 入ったときの強さ, 1か月の伸び]。名前のない部員は key が空 */
  const TEAM = [['ace', 0, 5, 44, .7], ['', 0, 5, 36, .5], ['', 0, 17, 34, .8], ['', 0, 17, 32, .75], ['', 0, 17, 28, .7], ['hayase', 0, 30, 35, 1.12], ['', 0, 30, 26, .95],
    ['asahina', 12, 30, 45, 1.25], ['', 12, 30, 34, 1.1], ['', 12, 30, 30, 1.05], ['kijima', 24, 30, 30, 1.4], ['', 24, 30, 45, 1]];
  function standing(s) {
    const m = nth(s), all = TEAM.filter(p => m >= p[1] && m < p[2]).map(p => ({ key: p[0], v: p[3] + (m - p[1]) * p[4] }));
    const mine = overall(s) + (s.trust - 45) * .05, rank = 1 + all.filter(p => p.v > mine).length;
    const other = all.filter(p => p.key).sort((a, b) => b.v - a.v)[0].key;
    return { rank, of: all.length + 1, role: rank === 1 ? 'ace' : rank <= (s.year === 1 ? 6 : 5) ? 'mate' : 'sub', other };
  }
  const JOB = { climb: '山で引く役', flat: '平地で引く役', stam: '長く引く役', sprint: '最後に送り出す役', tech: '下りの先導役', read: '集団のまとめ役' };
  const bestAb = s => Object.keys(AB).reduce((a, k) => s.ab[k] > s.ab[a] ? k : a, 'climb');
  const roleName = s => { const st = standing(s); return st.role === 'ace' ? 'エース' : st.role === 'sub' ? '補欠' : JOB[bestAb(s)]; };

  /* ---------- レース ---------- */
  const kind = id => id.replace(/\d$/, '');
  const raceOf = s => s.month === 8 ? (s.qualified ? 'nat' : 'last') + (s.year > 1 ? s.year : '') : SCHED[s.year + '-' + s.month] || null;
  function startRace(s, id, rng) {
    const race = RACES[id], st = standing(s), r = { id, legs: Math.round(clamp(78 + s.ab.stam * .35 - s.fatigue * .25 + (s.form - 50) * .15, 45, 110)), pos: 0, jobs: 0, disobey: 0 };
    if (race.solo) return r;
    const A = st.other, called = st.role === 'sub' && rng() < .35;   // 欠員が出て、急に出番が来る
    Object.assign(r, { role: called ? 'mate' : st.role, called, A, ace: race.base - (A === 'ace' ? s.knee * 5 : 0) + Math.round(s.bond[A] * .12) });
    if (r.role === 'ace') r.team = Math.round(55 + (s.bond.hayase + s.bond[A] + s.trust) * .2);
    if (r.role === 'sub') r.ace += 14;
    return r;
  }
  const beatsOf = r => r.role === 'sub' ? crew.beats.map((b, i) => ({ ...b, km: RACES[r.id].beats[i ? 2 : 0].km })) : RACES[r.id].beats;
  const finalOf = r => r.role === 'sub' ? null : RACES[r.id].final;
  const able = (s, r, o) => Object.entries(o.need || {}).every(([k, v]) => (k in s.ab ? s.ab[k] : s.bond[k]) >= v)
    && (r.role === 'ace' ? !o.job && !o.disobey : !o.e) && (o.mate || 0) <= (r.team || 0);
  /* 先輩や仲間から「お前が行け」と言われるか（信頼と絆） */
  const blessed = (s, r) => r.role === 'ace' || (kind(r.id) !== 'pref' && s.trust + r.jobs * 4 >= 62 && s.bond[r.A] >= 40);
  function costOf(s, o, sp) {
    if (!o.cost) return 0;
    let c = o.cost * SPEND[sp].cost * clamp(1 - (s.ab.stam - 30) * .006, .7, 1.1);
    if (o.job && s.gift === 'wind') c *= .85; if (o.ab === 'tech' && s.gift === 'rain') c *= .5;
    return Math.max(1, Math.round(c));
  }
  function chance(s, r, o, sp) {
    const race = RACES[r.id], left = r.legs - costOf(s, o, sp), form = (s.form - 50) * .1;
    let x = s.ab[o.ab] - o.dif - (r.role === 'sub' ? 0 : race.dif) + 5 + (o.cost ? SPEND[sp].up : 0) + (s.gift === 'calm' ? Math.max(form, 0) : form);
    if (left < 20) x -= (20 - left) * .5;
    if (o.mode) x += r.legs * .06 + (s.gift === 'clutch' ? 6 : 0) + (o.mode === 'self' ? r.pos * .22 : 0);
    return clamp(sig(x / 7), .02, .97);
  }
  const word = p => p >= .75 ? '自信あり' : p >= .5 ? 'いけそう' : p >= .28 ? 'きびしい' : '無謀';
  function decide(s, r, o, sp, rng) {
    const p = chance(s, r, o, sp), ok = rng() < p;
    r.legs = Math.max(0, r.legs - costOf(s, o, sp));
    if (o.mate) r.team -= o.mate;
    if (o.job) r.jobs++;
    if (o.disobey) r.disobey++;
    if (o.mode) return { ok, p };
    const e = ok ? o.ok : o.ng;
    r.pos += (e.pos || 0) + (r.role === 'ace' ? (e.ace || 0) * .4 : 0); if ('ace' in r) r.ace += e.ace || 0;
    r.legs = clamp(r.legs + (e.legs || 0) - (e.cost || 0), 0, 110);
    trusted(s, r.role === 'ace' ? Math.max(0, e.trust || 0) : e.trust || 0);
    for (const k in s.bond) if (k !== 'ace' && e[k]) s.bond[k] = clamp(s.bond[k] + e[k], 0, 100);
    return { ok, p, text: e.text, scene: e.scene };
  }
  function finish(s, r, o, ok, rng) {
    const race = RACES[r.id], k = kind(r.id), out = { id: r.id, name: race.name, field: race.field, y: s.year, m: s.month, role: r.role, A: r.A };
    const bond = (n, d) => { s.bond[n] = clamp(s.bond[n] + d, 0, 100); };
    if (race.solo) {
      out.me = clamp(Math.round(46 - r.pos * .85 - r.legs * .06 + (rng() - .5) * 8), 1, race.field);
      out.good = out.me <= race.goal; trusted(s, out.good ? 8 : 2);
    } else if (r.role === 'sub' || o.mode === 'lead') {
      const power = r.ace + (ok ? 20 : 6) + (r.role === 'ace' ? r.team * .5 + r.pos * .3 : 0), x = (power - race.need) / 9;
      out.ace = rng() < sig(x) ? 1 : clamp(2 + Math.floor(((race.need + 8 - power) / 9 + rng() * 2) * (race.wide || 1)), 2, 30);
      if (r.role !== 'sub') out.me = clamp(Math.round((r.role === 'ace' ? 6 : 18) + rng() * 16 - r.legs * .1 - r.pos * .2), out.ace + 1, race.field);
      trusted(s, 8); bond(r.A, 12); out.mode = 'lead';
      s.support += r.jobs + (r.role === 'sub' ? 2 : 0) + (out.ace <= 3 ? 4 : out.ace <= 8 ? 2 : 0);
    } else {
      out.ok = ok; out.me = ok ? 1 : clamp(2 + Math.floor((((race.hard || 40) - r.pos) / 7 + rng() * 5) * (race.wide || 1)), 2, 40);
      out.ace = clamp(Math.floor(5 + (race.need - r.ace) / 8 + rng() * 5), ok ? 2 : 1, 40); if (out.ace === out.me) out.ace++;
      out.mode = 'self'; out.blessed = blessed(s, r);
      if (!out.blessed) { trusted(s, ok ? -10 : -22); bond(r.A, ok ? -12 : -22); }
      else if (r.role === 'ace') { trusted(s, ok ? 12 : 3); bond(r.A, ok ? 10 : 4); }
      bond('rival', ok ? 25 : 8);
    }
    out.best = Math.min(out.me || 999, out.ace || 999);
    if (k === 'pref') out.good = s.qualified = out.best <= 3;
    if (k === 'nat') out.good = out.best <= 8;
    if (k === 'last') out.good = out.best <= 3;
    s.fatigue = clamp(s.fatigue + (r.role === 'sub' ? 4 : race.big ? 22 : 10), 0, 100);
    s.results.push(out);
    s.log.push({ y: s.year, m: s.month, t: race.name.split('　')[0] + '　' + (out.me ? '自分 ' + out.me + '位' : '補給と下見') + (out.ace ? '・' + PEOPLE[r.A].call + ' ' + out.ace + '位' : '') });
    return out;
  }

  /* ---------- 月の出来事 ---------- */
  function mainEvent(s, rng) {
    if (s.year === 1 && s.month === 3) s.f.ace = s.knee < 3 && s.bond.ace >= 45 ? 'pro' : 'shop';
    const list = MAIN[s.year + '-' + s.month]; if (!list) return null;
    const role = standing(s).role, hit = list.filter(e => e.if && e.if(s, role));
    return pickOf(rng, hit.length ? hit : list.filter(e => !e.if));
  }
  const EXTRA = ['1-9', '2-7', '3-4', '3-7'];
  const isFree = s => !MAIN[s.year + '-' + s.month] && s.month !== 9 || EXTRA.includes(s.year + '-' + s.month);
  const FROM = { mizuno: 0, mother: 0, hayase: 0, mori: 0, coach: 0, rival: 6, ogochi: 7, kamishiro: 7, asahina: 13, kijima: 24 };
  /* 会える人を3人。話の途中の人を必ず1人入れる */
  function company(s, rng) {
    const pool = Object.keys(ARC).filter(k => nth(s) >= FROM[k] && (s.arc[k] || 0) < ARC[k].length), out = [], take = k => { out.push(k); pool.splice(pool.indexOf(k), 1); };
    if (s.year === 3 && pool.includes('kijima')) take('kijima');
    const going = pool.filter(k => s.arc[k]).sort((a, b) => s.arc[b] - s.arc[a]); if (going.length) take(going[0]);
    while (out.length < 3 && pool.length) take(pickOf(rng, pool));
    return out;
  }
  const nextArc = (s, k) => ARC[k][s.arc[k] || 0];
  const meet = (s, who, ti) => { if (who && ti) s.met.push({ y: s.year, m: s.month, who, ti }); };

  /* ---------- 進路 ---------- */
  function offers(s) {
    const nat = s.results.filter(o => kind(o.id) === 'nat'), me = Math.min(999, ...nat.map(o => o.me || 999));
    return { europe: me <= 3 ? '全国' + me + '位の走りが、海の向こうに届いた' : me <= 8 && s.trust >= 80 ? '久保寺監督の強い推薦' : null,
      pro: me <= 8 ? '全国' + me + '位の実績' : s.support >= 30 ? '仲間を勝たせる走りへの、高い評価' : s.f.ace === 'pro' && s.bond.ace >= 75 ? '三枝先輩の紹介' : null,
      univ: nat.length ? '全国に出た選手としての特待生' : '一般入部' };
  }

  /* ---------- 本物の数値（能力から見える形に直したもの。遊びの計算には使わない） ---------- */
  function real(s) {
    const a = s.ab, v = a.climb * .45 + a.stam * .35 + a.flat * .2, wkg = 3.2 + (v - 28) * .0448;
    return { ftp: Math.round(wkg * s.body.w), wkg: Math.round(wkg * 10) / 10, peak: Math.round((11 + (a.sprint - 28) * .13) * s.body.w), pulse: Math.round(64 - (a.stam - 28) * .4), h: s.body.h, w: s.body.w, km: s.km };
  }
  /* 次の月へ。4月に学年が上がり、背も伸びる */
  function nextMonth(s) {
    s.month = s.month % 12 + 1;
    if (s.month === 4) { s.year++; s.km = 0; s.qualified = false; s.body.h += s.year === 2 ? 2 : 1; s.body.w = Math.round(s.body.h * s.body.h * .00204); }
  }
  const toRace = s => { const t = { ...s }; for (let n = 0; n < 12; n++) { const id = raceOf(t); if (id) return { id, n, name: t.month === 8 && n ? '夏の大一番' : RACES[id].name.split('　')[0] }; if (t.year === 3 && t.month === 9) return null; t.month = t.month % 12 + 1; if (t.month === 4) t.year++; } return null; };
  return { AB, TYPES, GIFTS, HINT, POWER, SPEND, RACES, PEOPLE, ARC, MAIN, newGame, train, injuryRisk, reveal, formWord, apply, startRace, able, blessed, costOf, chance, word, decide, finish, raceOf, clamp, pickOf, nth, overall, standing, roleName, kind, beatsOf, finalOf, mainEvent, isFree, company, nextArc, meet, offers, real, nextMonth, toRace };
});
