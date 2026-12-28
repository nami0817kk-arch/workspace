// 監督編の決まりと数字。画面を持たない。文章は story.js・races.js、画面は ui.js
//   s.t=何回目の半月か(0〜23、4月前半から) s.p=その月に進んだ日数(0〜6。3日で半月) s.set=今月の個人練習を決めたか s.team=部員 部員 m の base=育つ6つの力 fatigue=疲れ trust=監督への信頼 mood=気持ち hurt=休む残り(半月) menu=今月の個人練習 off=今月の残りは休み
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./folk.js'), require('./races.js'), require('./skills.js'), require('./race.js')); else root.Core = make(root.Story, root.Races, root.Skills, root.Pack); })(this, function (T, R, K, Q) {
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
  /* 監督の得意分野。始める時に1つ選ぶ */
  const SPEC = { climb: { name: '登り', menu: ['climb', 'stam'], text: '峠の登りと長い距離を教えるのがうまい' }, sprint: { name: 'スプリント', menu: ['sprint', 'flat'], text: '電柱もがきと川沿いの平地を教えるのがうまい' }, flat: { name: '逃げ', menu: ['flat', 'stam'], text: '川沿いの平地と長い距離を教えるのがうまい' }, read: { name: '作戦', menu: ['read', 'tech'], text: '集団走行と下りを教えるのがうまく、無線の指示も通りやすい' } };
  /* 目指す役割。おまかせの練習と、布陣のすすめが使う */
  const AIM = { climb: { name: '登り', plan: ['climb', 'stam', 'climb', 'read'] }, sprint: { name: 'スプリント', plan: ['sprint', 'flat', 'sprint', 'read'] }, flat: { name: '風よけ', plan: ['flat', 'stam', 'flat', 'read'] }, brk: { name: '逃げ', plan: ['stam', 'flat', 'read', 'tech'] }, tech: { name: '下り', plan: ['tech', 'flat', 'read', 'climb'] } };
  /* 布陣の5つの役割。ab は効く力と重み */
  const SLOT = { ace: { name: 'エース', text: '最後に勝負する人' }, mt: { name: '山の引き役', text: '登りで前を引くと、脚が減りにくい', ab: { climb: .7, stam: .3 } }, w1: { name: '風よけ', text: '平地で前を引くと、脚が減りにくい', ab: { flat: .7, stam: .3 } }, w2: { name: '風よけ', text: '平地で前を引くと、脚が減りにくい', ab: { flat: .6, read: .4 } }, brk: { name: '逃げ役', text: '攻めて引くとき、脚が減りにくい', ab: { flat: .4, stam: .3, tech: .3 } } };
  /* 大会の機材。ab=効く区間（引く人も後ろの人も、脚の減りが cut 倍になり、少し速い） rain=雨の日はどの区間でも少し効く */
  const GEAR = { light: { name: '軽い車輪', ab: ['climb'], cut: .72, text: '登りの区間で速く、脚が減りにくい' }, aero: { name: '風切り車輪', ab: ['flat', 'sprint'], cut: .78, text: '平地とスプリントの区間で速く、脚が減りにくい' }, grip: { name: '太いタイヤ', ab: ['tech', 'stam'], cut: .74, rain: .9, text: '下りと粘りの区間で効く。雨の日は、どこでも少し効く' } };
  /* 日程の、止まった日に起きること。gain=伸び own=チーム練習だけの伸び rest=体力 mood=気持ち（全員） near=仲の深まり */
  const DAY = { camp: { name: '合同練習', good: 1, gain: 1.2, near: 2 }, coach: { name: '先輩が来る', good: 1, own: 1.8 }, bath: { name: '温泉', good: 1, rest: 14 }, gift: { name: '差し入れ', good: 1, mood: 7 }, scout: { name: '下見', good: 1 }, drill: { name: '特訓', good: 1 }, rain: { name: '雨', in: 1.2, out: .75 }, exam: { name: 'テスト前', gain: .75 }, '': { name: 'ふつう' } };
  const INSIDE = ['tech', 'read'], TEAMK = .4, DUOK = 1.15, REST = .33, HOLD = [1, 1, 1.3, .8]; // INSIDE=雨の日に向く練習 TEAMK=伸びのうちチーム練習のぶん（残りが個人練習） DUOK=2人組の伸び REST=半月で抜ける疲れの割合 HOLD=同じ個人練習の1・2・3か月目からの伸び
  const clamp = (x, a = 0, b = 100) => Math.min(b, Math.max(a, x)), sig = x => 1 / (1 + Math.exp(-x)), pickOf = (rng, a) => a[Math.floor(rng() * a.length)];
  const by = (s, id) => s.team.find(m => m.id === id), pair = (a, b) => [a, b].sort().join('-');
  const ab = (m, k) => (m.base[MIX[k][0]] + m.base[MIX[k][1]]) / 2;
  const overall = m => Object.values(m.base).reduce((a, b) => a + b, 0) / 6;
  const trustWord = v => v >= 80 ? '固い' : v >= 62 ? '厚い' : v >= 45 ? 'できてきた' : v >= 28 ? 'まだ薄い' : 'ほとんどない';
  const step = v => Math.floor(v / 10); // 文字の段（10ごと）
  const month = t => (3 + (t >> 1)) % 12 + 1, bond = (s, a, b) => s.bond[pair(a, b)] ?? 20;

  /* ---------- 必殺・コツ・くせ（中身は skills.js） ---------- m.style=目覚めた必殺（null ならまだ） m.big=走った部の大会の数 m.knacks=コツ3つまで m.habit=くせ m.perk=くせが変わった持ち味 */
  const kindOf = (s, m) => K.MAY[m.id] ? m.id : s.folk[m.id].type, may = (s, m) => K.MAY[kindOf(s, m)], styleOf = m => K.SPELL[m.style], wakeBy = (s, m) => K.WAKE[kindOf(s, m)];
  /* いま目覚めたら、どちらになるか。その必殺に向く練習をした日数で決まる */
  const nextSpell = (s, m) => { const n = k => K.SPELL[k].do.reduce((a, x) => a + (m.did?.[x] || 0), 0) / K.SPELL[k].do.length, [a, b] = may(s, m); return n(b) > n(a) ? b : a; };
  /* 目覚める準備。まだのものを文にして返す（空なら準備ができている） */
  const WAKES = { ab: 70, trust: 60, big: 2 }, lacks = m => [...(Object.keys(AB).some(k => ab(m, k) >= WAKES.ab) ? [] : ['どれかの力をBに']), ...(m.trust >= WAKES.trust ? [] : ['信頼を60に（いま' + Math.floor(m.trust) + '）']), ...((m.big || 0) >= WAKES.big ? [] : ['大きな大会をあと' + (WAKES.big - (m.big || 0)) + '回'])];
  const perks = m => [...m.knacks.map(k => K.KNACK[k]), ...(m.habit ? [K.HABIT[m.habit]] : []), ...(m.perk ? [K.HABIT[m.perk].good] : [])];
  const shown = m => m.habit === 'hide' ? m.fatigue * .6 : m.fatigue; // 画面に出す疲れ
  function newGame(name, spec, rng = () => .5) {
    return { name, spec, y: 1, ch: 0, folk: {}, past: [], t: 0, fame: 10, team: T.TEAM.map(m => ({ id: m.id, style: null, big: 0, knacks: [], miss: {}, habit: null, perk: null, habitN: 0, eager: 0, grade: m.grade, base: { ...m.base }, trust: m.trust, mood: m.mood, fatigue: 10, hurt: 0, aim: m.aim, did: {}, found: [], menu: AIM[m.aim].plan[0], out: 0 })), left: [], bond: { 'ace-iguchi': 55, 'asahina-kijima': 30 }, cards: [], power: 'mid', results: [], log: [{ t: -1, x: '選手を引退し、母校の監督になる' }], f: {}, tool: {}, clips: [], done: [], ways: { pref: 'own', nat: 'own', rookie: 'own', spring: 'own' }, vs: {}, capt: 'ace', talk: {}, hand: [], road: [], day: null, pair: null, p: 0, set: 0, fork: {}, host: {}, hall: [], tip: 0 };
  }

  /* ---------- 月に1人の声かけ（月の後半。3年生は引退まで5回） ---------- */
  const gotOf = m => m.got ? T.TALK[m.id].get[m.got] : {}, hearOf = m => T.PEOPLE[m.id].hear + (gotOf(m).hear || 0) + (m.perk ? K.HABIT[m.perk].good.hear || 0 : 0); // got=3回目で付いた特技(skill)か変化(heart)
  const talkers = s => s.t % 2 ? s.team.filter(m => (s.talk[m.id] || 0) < T.TALK[m.id].steps.length) : [];
  function talk(s, id, o) { const n = s.talk[id] || 0; (s.said ||= {})[id + n] = [T.TALK[id].steps[n].opts.indexOf(o), s.t]; s.talk[id] = n + 1; if (o.get) { by(s, id).got = o.get; s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'の話を、最後まで聞いた', big: 1 }); } apply(s, o.fx || {}, id); }
  /* 卒業の日。引退まで残った3年生と、渡された後輩 */
  const grads = s => Object.keys(T.GRAD).filter(id => s.left.some(x => x.id === id && x.why === '引退' && x.y === s.y));
  function give(s, from, to) { for (const b in T.GRAD[from].x) grow1(by(s, to), b, T.GRAD[from].x[b]); s.log.push({ t: 23, x: T.PEOPLE[from].call + 'の' + T.GRAD[from].item + 'を、' + T.PEOPLE[to].call + 'に渡した' }); }
  const grow1 = (m, b, n) => { m.base[b] = clamp(m.base[b] + n, 0, 99); };

  /* ---------- 卒業生の仕事 ---------- 10月（CAREER）に進路の話。次の年から、道に立っている（s.host）。s.left の job=仕事 wish=本人の希望 */
  const CAREER = 12, seniors = s => s.t === CAREER && !s.set ? s.left.filter(x => x.why === '引退' && x.y === s.y && !x.job) : [], alumni = s => s.left.filter(x => x.why === '引退' && x.y < s.y);
  /* 選べる道は3つ。1つ目が本人の希望。まだだれもいない仕事から出す */
  function careers(s, x, rng) { const all = Object.keys(T.JOB), had = s.left.map(x => x.job); x.wish = T.WISH[x.id] || pickOf(rng, all); const l = [x.wish]; while (l.length < 3) { const r = all.filter(k => !l.includes(k)), n = r.filter(k => !had.includes(k)); l.push(pickOf(rng, n.length ? n : r)); } return l; }
  const hire = (s, x, k) => { x.job = k; s.log.push({ t: s.t, x: T.PEOPLE[x.id].call + 'の進路が、「' + T.JOB[k].n + '」に決まる' }); };
  const jobOf = x => T.JOB[x.job || 'univ'], jobLv = (s, x) => s.y - x.y + (x.job === x.wish) > 2 ? 2 : 1; // 一人前になるのは卒業して3年目。希望の道なら2年目
  /* 道で会った日。1人に教える（pro）は特訓の画面で、チーム練習（univ）は s.day.own で効く */
  function meet(s, x) {
    const n = jobLv(s, x), all = (mood, rest) => { for (const m of s.team) { lift(m, 'mood', mood); m.fatigue = clamp(m.fatigue - rest); } };
    ({ bike: () => { s.f.tune = n; }, food: () => all(4 + n * 3, 2 + n * 5), body: () => { all(0, 8 + n * 7); if (n > 1) { for (const m of s.team) m.ache = 0; s.cards = s.cards.filter(c => c.type !== 'hurt'); } }, teach: () => { s.tip = Math.max(s.tip, n); }, news: () => renown(s, n * 2), truck: () => { s.f.scout = 1; if (n > 1) all(6, 0); } }[x.job] || (() => {}))();
    Object.assign(s.day, { who: x.id, own: (x.job || 'univ') === 'univ' ? 1.8 + n * .4 : 1.3, pro: x.job === 'pro' ? n * .2 : 0 });
  }

  /* ---------- 合宿 ---------- 7月と12月の後半に3日。1日に1つ、練習と、組む2人の札を選ぶ。同じ練習を重ねるとコツ、ばらばらなら全員の仲 */
  const CAMPS = { 7: 'summer', 17: 'winter' }, campAt = s => CAMPS[s.t], CK = { climb: 'foot', flat: 'wind', sprint: 'dash', stam: 'hold', tech: 'wet', read: 'sync' };
  function campHand(s, picks, rng) {
    const all = mix(rng, Object.keys(CK)), last = picks.at(-1), l = last && last !== 'rest' ? [last, ...all.filter(k => k !== last)] : all, on = mix(rng, s.team.filter(m => !m.hurt)).map(m => m.id);
    return [...l.slice(0, 3), 'rest'].map((k, i) => ({ k, two: on.length < 2 ? [] : [on[i * 2 % on.length], on[(i * 2 + 1) % on.length]] }));
  }
  function campDay(s, c) {
    for (const m of s.team) if (!m.hurt) { if (c.k === 'rest') { m.fatigue = clamp(m.fatigue - 14); lift(m, 'mood', 6); } else { for (const b in MENU[c.k].w) grow1(m, b, MENU[c.k].w[b] * .7 * clamp((104 - m.base[b]) / 62, .15, 1.15)); m.fatigue = clamp(m.fatigue + 6); } }
    if (c.two[1] && c.two[0] !== c.two[1]) near(s, ...c.two, 12);
  }
  /* いまの選び方で、最後に何が付くか。同じ練習が2日なら1人、3日なら2人がコツ（3つ持っている人は除く） */
  function campEnd(s, picks) {
    const n = k => picks.filter(x => x === k).length, k = Object.keys(CK).reduce((a, k) => n(k) > n(a) ? k : a), K1 = CK[k];
    if (n(k) > 1) return { k: K1, ids: s.team.filter(m => !m.hurt && m.knacks.length < 3 && !m.knacks.includes(K1)).sort((a, b) => K.KNACK[K1].aim.includes(b.aim) - K.KNACK[K1].aim.includes(a.aim) || a.knacks.length - b.knacks.length || b.trust - a.trust).slice(0, n(k) - 1).map(m => m.id) };
    return { ids: [], all: picks.length > 2 && !n('rest') };
  }
  function campOver(s, picks) { const e = campEnd(s, picks); for (const id of e.ids) learn(s, id, e.k); if (e.all) s.team.forEach((a, i) => s.team.slice(i + 1).forEach(b => near(s, a.id, b.id, 7))); return e; }

  /* ---------- 裏の峠の記録板 ---------- 夏の5人の力を毎年残し（s.hall）、3月にいまの部員が5つの区間で挑む。3つ勝てばその代を越える */
  const HILL = ['climb', 'flat', 'sprint', 'tech', 'stam'];
  function holders(h) { let l = [...h.five]; return HILL.map(k => { const x = l.reduce((a, x) => !a || x.ab[k] > a.ab[k] ? x : a, null); l = l.filter(y => y !== x); return { k, id: x?.id, v: x ? x.ab[k] : 30 }; }); }
  const power5 = h => h.five.reduce((a, x) => a + Object.values(x.ab).reduce((p, v) => p + v, 0) / 6, 0) / 5, beatOdds = (s, x, id) => id && by(s, id) ? clamp(sig((ab(by(s, id), x.k) - x.v) / 3), .03, .97) : 0;
  /* すすめの割り当て。見込みの合計がいちばん大きい並び */
  function hillPlan(s, h) { const X = holders(h); let top = -1, out = []; (function go(i, l, sum) { if (i > 4) { if (sum > top) { top = sum; out = l; } return; } const free = s.team.filter(m => !l.includes(m.id)); if (!free.length) return go(i + 1, [...l, null], sum); for (const m of free) go(i + 1, [...l, m.id], sum + beatOdds(s, X[i], m.id)); })(0, [], 0); return out; }
  function hillRun(s, h, line, rng) {
    const l = holders(h).map((x, i) => ({ ...x, by: line[i], ok: rng() < beatOdds(s, x, line[i]) })), n = l.filter(x => x.ok).length, won = n > 2;
    for (const x of l) { const m = x.by && by(s, x.by); if (m) for (const b of MIX[x.k]) grow1(m, b, x.ok ? 1.5 : .8); } if (won) { if (!h.beat) renown(s, 3); h.beat ||= s.y; for (const m of s.team) lift(m, 'mood', 6); } s.log.push({ t: 23, x: '記録板の' + h.y + '年目の5人に、' + n + '勝' + (5 - n) + '敗', big: won }); return { l, n, won };
  }

  /* ---------- 学校 ---------- 評判が上がるほど、年2回の部費で買える道具が増える。道具は2段まで */
  const TIER = [[0, '無名', 1], [20, '注目の学校', 2], [38, '強豪', 2], [58, '名門', 3], [80, '全国の名門', 3]], tier = s => TIER.findLastIndex(x => s.fame >= x[0]), FUND = [6, 14], hands = s => [4, 5, 5, 6, 6][tier(s)]; // [評判, 呼び名, 1回に買える数] FUND=部費が届く月の初め（7月・11月） hands=日程の手札の枚数
  const TOOL = { wheel: { name: '重い車輪', t: ['個人練習の伸び +5%', '個人練習の伸び +10%'] }, bed: { name: 'マッサージ台', t: ['疲れが1割早く抜ける', '疲れが2割早く抜ける'] }, cam: { name: '下見のカメラ', t: ['大会の区間が、4つ見える', '大会の区間が、5つ見える'] }, roller: { name: 'ローラー台', t: ['雨の日の落ち込みが半分', '雨の日も、外の練習が落ちない'] } };
  const lv = (s, k) => s.tool[k] || 0, sale = s => Object.keys(TOOL).filter(k => lv(s, k) < 2), funds = s => FUND.includes(s.t) && !s.set && s.paid !== s.t ? Math.min(TIER[tier(s)][2], sale(s).length) : 0;
  function buy(s, l) { for (const k of l) { s.tool[k] = lv(s, k) + 1; s.log.push({ t: s.t, x: '部費で「' + TOOL[k].name + '」を' + (s.tool[k] > 1 ? 'もう1段よくした' : '入れた') }); } s.paid = s.t; }

  /* ---------- 新入生と、年度の変わり目 ---------- s.y=監督何年目 s.ch=今年の目標（folk.js の CHAPTER） s.folk=2年目から来た人 s.past=終えた年 */
  const FULL = 9, SCOUT = 16, load = s => { T.enroll(s.folk, K.SAY); return s; }; // FULL=4月の部員の数 SCOUT=中学生に声をかける月（12月）の初め
  const goalOf = s => T.CHAPTER[s.ch], room = s => FULL - s.team.filter(m => m.grade < 3).length, calls = s => Math.min([2, 2, 3, 3, 3][tier(s)], room(s));
  const fresh = (rng, all, used) => { const l = all.filter(x => !used.includes(x)); return pickOf(rng, l.length ? l : all); };
  /* 中学生1人。q=0並 1良い 2すごい。顔と性格は、入ってくる時に決まる */
  function kid(s, rng, q, used, faces) { // faces=もう使っている顔
    const type = pickOf(rng, Object.keys(T.TYPE)), call = fresh(rng, T.SEI, used); const face = fresh(rng, T.FACES, faces); used.push(call); faces.push(face); return { face, call, name: call + ' ' + pickOf(rng, T.MEI), type, tr: Math.floor(rng() * T.TYPE[type].trait.length), q, town: pickOf(rng, T.TOWNS), lv: 36 + tier(s) * 2 + q * 5 + rng() * 6 - 3 };
  }
  const facesOf = s => s.team.map(m => m.grade < 3 && s.folk[m.id]?.face).filter(Boolean); // 春に残る人の顔
  /* 性格は、しばらく部にいなかったものから選ぶ（同じ話を続けて見ないように） */
  const natOf = (s, rng, used) => { const last = n => Math.max(0, ...Object.values(s.folk).filter(f => f.nat === n).map(f => f.y)), l = Object.keys(T.NATURE).filter(n => !used.includes(n)); return pickOf(rng, l.sort((a, b) => last(a) - last(b)).slice(0, 4)); };
  const calledSo = s => Object.values(s.folk).map(f => f.call);
  /* 12月：走りを見てきた5人。評判が高いほど、良い子が見つかる */
  function scouts(s, rng) { s.plan = waysOf(s, rng); const used = calledSo(s), faces = facesOf(s), epi = [], n = tier(s); s.cand = Array.from({ length: 5 }, () => { const x = rng(), c = kid(s, rng, x < .05 + n * .08 ? 2 : x < .45 + n * .13 ? 1 : 0, used, faces); c.epi = fresh(rng, T.EPI, epi); epi.push(c.epi); return c; }); return s.cand; }
  /* 来てくれる見込み。m=いっしょに行く部員（同じ走りの先輩なら、話が合う） */
  const comes = (s, c, m) => clamp(.34 + tier(s) * .08 + s.tip * .08 - c.q * .15 + (m ? .06 + (m.aim === c.type ? .22 : 0) + m.trust * .0015 : 0), .05, .95), hope = p => p >= .6 ? '来そう' : p >= .38 ? '五分五分' : 'むずかしい';
  /* l=[[何人目, いっしょに行く部員]]。返すのは、その場の返事に使う性格 */
  function invite(s, l, rng) { const used = s.team.map(m => s.folk[m.id]?.nat); s.asked = l.map(([i, id]) => { const c = s.cand[i], nat = natOf(s, rng, used); used.push(nat); return { ...c, nat, by: id, p: comes(s, c, by(s, id)) }; }); s.cand = null; s.sent = s.y; s.tip = 0; return s.asked; }
  /* 1年の締めくくり。目標に届いていれば、届いた所まで章が進む */
  function close(s) {
    const g = goalOf(s), n = s.results.filter(o => R.RACES[o.id].keep).map(o => o.rank), ok = g.ok(s), top = !s.champ && s.results.some(o => o.id === 'nat' && o.rank === 1), out = { y: s.y, ch: s.ch, ok, top, best: Math.min(...n), nat: s.results.find(o => o.id === 'nat')?.rank || 0, team: s.team.length };
    if (top) s.champ = s.y; while (s.ch < T.CHAPTER.length - 1 && goalOf(s).ok(s)) s.ch++; s.fame *= .75; renown(s, ok ? 6 : -3); s.past.push(out); return out;
  }
  /* 来年のコース。同じ大会で2年続けて同じ道にはしない。1つの型は、1年に2つの大会まで */
  function waysOf(s, rng) { const out = {}; for (const id of ['pref', 'nat', 'rookie', 'spring']) out[id] = pickOf(rng, Object.keys(R.WAY).filter(w => w !== s.ways[id] && Object.values(out).filter(x => x === w).length < 2)); return out; }
  const mix = (rng, l) => { l = [...l]; for (let i = l.length; i-- > 1;) { const j = Math.floor(rng() * (i + 1)); [l[i], l[j]] = [l[j], l[i]]; } return l; };
  /* 4月。学年が上がり、新入生が入る。返り値 came=声をかけて来た人 not=来なかった人 own=自分から来た人 */
  function nextYear(s, rng) {
    const out = { came: [], not: [], own: [] }, y = ++s.y, put = (c, list) => {
      const on = s.team.map(m => s.folk[m.id]).filter(Boolean), id = 'y' + y + 'abcdefgh'[out.came.length + out.own.length], f = { call: c.call, name: c.name, type: c.type, tr: c.tr, nat: c.nat || natOf(s, rng, on.map(f => f.nat)), face: on.some(f => f.face === c.face) ? fresh(rng, T.FACES, on.map(f => f.face)) : c.face, town: c.town, y }, Y = T.TYPE[c.type];
      s.folk[id] = f; const told = s.done.filter(d => d.startsWith('n-' + f.nat)); if (told.length > 3) s.done = s.done.filter(d => !told.includes(d)); const aim = c.type;
      s.team.push({ id, style: null, big: 0, knacks: [], miss: {}, habit: null, perk: null, habitN: 0, eager: 0, grade: 1, base: Object.fromEntries(Object.keys(BASE).map((b, i) => [b, clamp(c.lv + Y.a[i] + rng() * 6 - 3, 15, 80)])), trust: c.by ? 44 : 34, mood: 62, fatigue: 10, hurt: 0, aim, did: {}, found: [], menu: AIM[aim].plan[0], out: 0 }); if (c.by && by(s, c.by)) s.bond[pair(id, c.by)] = 45; list.push(id);
    };
    for (const m of s.team) Object.assign(m, { grade: m.grade + 1, fatigue: 10, hurt: 0, off: 0, ache: 0, out: 0, eager: 0, fell: 0, sat: 0, row: 0, last: null, did: {}, mood: m.mood + (60 - m.mood) * .5 });
    Object.assign(s, { t: 0, p: 0, set: 0, skip: 0, day: null, cards: [], hand: [], road: [], fork: {}, host: {}, drillAt: null, hw: null, results: [], power: 'mid', log: [{ t: -1, x: '監督' + y + '年目が始まる' }], f: { woke: s.f.woke } }); if (s.pair && !s.pair.every(id => by(s, id))) s.pair = null; if (!by(s, s.capt)) s.capt = s.team.reduce((a, m) => m.grade > a.grade || (m.grade === a.grade && m.trust > a.trust) ? m : a, s.team[0])?.id;
    for (const k in s.said || {}) s.said[k][1] = -1; s.done = s.done.filter(id => !id.startsWith('quit-') && !T.SMALL.some(e => e.id === id && !e.need)); // 部員に結びつかない小さな話は、毎年また起きる
    const seats = FULL - s.team.length; for (const c of s.asked || []) if (rng() < c.p && out.came.length < seats) put(c, out.came); else out.not.push(c.call);
    const names = [...calledSo(s), ...out.not]; while (s.team.length < FULL) put(kid(s, rng, rng() < .15 + tier(s) * .05 ? 1 : 0, names, s.team.map(m => s.folk[m.id]?.face)), out.own); s.asked = null; s.ways = s.plan || waysOf(s, rng); s.plan = null; s.ord = mix(rng, R.RACES.rec.foes.map(f => f[0]).slice(0, 6)).concat(mix(rng, R.RACES.rec.foes.map(f => f[0]).slice(6))); load(s); return out;
  }

  /* 評判は、高いほど上がりにくい */
  const renown = (s, n) => { s.fame = clamp(s.fame + (n > 0 ? n * clamp((110 - s.fame) / 95, .1, 1) : n)); };

  /* ---------- 練習 ---------- */
  /* その個人練習が、続けて何か月目か（3で打ち止め）。決めたあと（s.set）は m.row がその月の数 */
  const held = (s, m, k) => k === 'rest' ? 0 : m.last === k && m.row ? Math.min(3, m.row + (s.set ? 0 : 1)) : 1;
  /* 半月ぶんの伸び。team=チーム練習のぶん（全員で同じことをする。仲間の数と2人組は個人練習だけに効く） */
  function gainOf(s, m, k, power, mates, duo, team) {
    const P = T.PEOPLE[m.id], M = MENU[k], gain = {}, q = 1.38 * (team ? TEAMK : (1 - TEAMK) * (1 + .05 * lv(s, 'wheel')) * HOLD[held(s, m, k)] * (duo ? DUOK : 1) * (1 + .06 * Math.min(3, mates))) * dayRate(s, k, team) * POWER[power].gain * (.85 + m.mood * .003) * (SPEC[s.spec].menu.includes(k) ? 1.2 : 1) * (m.fatigue > 65 ? .65 : 1) * (P.late && s.y === 1 && s.t >= P.late ? 1.5 : 1) * (m.eager ? 1.35 : 1);
    for (const b in M.w) gain[b] = q * M.w[b] * (P.gift.includes(b) ? 1.4 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15); return gain;
  }
  /* n 日たったあとの疲れ。疲れるほど抜けも速いので、強さごとに決まった所で落ち着く */
  function tired(s, m, k, team, power, n, f = m.fatigue) {
    if (k === 'rest') return clamp(f - 34 * n / 3); const x = POWER[power].tire * ((1 - TEAMK) * MENU[k].tire + TEAMK * (team ? MENU[team].tire : 1)) * (m.perk && K.HABIT[m.perk].good.tire || 1);
    for (let i = 0; i < n; i++) f += (x - REST * (1 + .1 * lv(s, 'bed')) * f) / 3; return clamp(f);
  }
  const danger = (m, f) => f > 58 ? clamp((f - 58) * .011, .02, .4) * (T.PEOPLE[m.id].frail && !gotOf(m).sound ? 1.5 : 1) : 0; // 半月あたりの、痛めかける見込み
  /* この個人練習を1か月続けたときの見込み（伸びは半月ぶん）。mates は同じ練習をする人数（本人を除く） */
  function outlook(s, m, k, power, mates = 0, duo = false) {
    if (k === 'rest' || m.hurt) return { gain: {}, after: tired(s, m, 'rest', null, power, 6), risk: 0 };
    const after = tired(s, m, k, null, power, 6); return { gain: gainOf(s, m, k, power, mates, duo, false), after, risk: danger(m, after) };
  }
  /* ---------- 日程の札 ---------- */
  /* 止まった日（s.day）による、この練習の伸び */
  function dayRate(s, k, team) { if (!s.day) return 1; const d = DAY[s.day.d]; return (team ? s.day.own || d.own || 1 : 1) * (d.gain || 1) * (d.in ? (INSIDE.includes(k) ? d.in : d.out + (1 - d.out) * lv(s, 'roller') / 2 * (s.day.d === 'rain')) : 1); }
  const raceDay = t => CAL.some(c => c[0] === t);
  /* 道の半月ぶん。d=[3日] h=[その日に立っている卒業生]（半月の終わりには立たない）。kind 1=山の道（良い日も悪い日も多い） 2=川の道（静か） */
  function lane(s, t, kind, rng) {
    const c = CAL.find(c => c[0] >= t), near = c && c[0] - t < 2 && R.RACES[c[1]].big, l = [near && rng() < .6 ? 'scout' : pickOf(rng, ['camp', 'coach', 'bath', 'gift']), rng() < [.6, 1, 0][kind] ? pickOf(rng, ['rain', 'exam']) : '', rng() < [.25, .8, .15][kind] ? pickOf(rng, ['camp', 'bath', 'gift']) : ''], d = [], h = [], n = raceDay(t) ? 2 : 3, old = alumni(s);
    if (n < 3) l.pop(); while (l.length) d.push(l.splice(Math.floor(rng() * l.length), 1)[0]); if (n < 3) d.push(''); if (s.drillAt.includes(t)) { const i = Math.floor(rng() * n); d[d[i] === 'scout' ? (i + 1) % n : i] = 'drill'; }
    if (old.length) { if (d[2] === 'coach') [d[0], d[2]] = [d[2], d[0]]; if (!d.includes('coach') && rng() < Math.min(.8, .2 + old.length * .06)) { const i = [0, 1].find(i => !d[i]); if (i !== undefined) d[i] = 'coach'; } const i = d.indexOf('coach'); if (i >= 0) h[i] = pickOf(rng, old).id; }
    return { d, h };
  }
  /* 道 s.road[半月]=[3日]（大会は、その半月の3日目）、分かれ道 s.fork[半月]=[山の道, 川の道]、手札 s.hand=[{ n=進む日数 k=チーム練習 }] を用意する */
  function deal(s, rng) {
    s.day = null; s.drillAt ??= [2, 6, 10, 17].map(t => t + Math.floor(rng() * 3)); // 特訓は1年に4回
    for (let t = s.t - s.t % 2; t < s.t - s.t % 2 + 2; t++) if (!s.road[t]) {
      const two = !raceDay(t) && (s.y > 1 || t > 1) && rng() < .5; if (two) s.fork[t] = [lane(s, t, 1, rng), lane(s, t, 2, rng)]; const x = two ? s.fork[t][0] : lane(s, t, 0, rng); s.road[t] = x.d; s.host[t] = x.h; // 最初の月は、分かれ道を出さない
    }
    while (s.hand.length < hands(s)) { const n = 1 + Math.floor(rng() * 3), l = Object.keys(MENU).filter(k => k !== 'rest' && !s.hand.some(c => c.k === k)); s.hand.push({ n: s.hand.filter(c => c.n === n).length > 1 ? n % 3 + 1 : n, k: pickOf(rng, l) }); }
  }
  /* まだ選んでいない、今月の次の分かれ道（半月の番号） */
  const forkAt = s => { const t = s.t - s.t % 2; return s.p < 1 && s.fork[t] ? t : s.p < 4 && s.fork[t + 1] ? t + 1 : null; };
  /* 札 c で止まる所。大会の日と月の終わりは、通り過ぎない。w=分かれ道で行くほう */
  function land(s, c, w = 0) { const t = s.t - s.t % 2, to = Math.min(s.p + c.n, s.p < 3 && raceDay(t) ? 3 : 6), u = t + (to > 3 ? 1 : 0), i = (to - 1) % 3, x = s.fork[u]?.[w]; return { to, u, n: to - s.p, d: x ? x.d[i] : s.road[u][i], who: x ? x.h[i] : s.host[u][i], race: to % 3 === 0 && raceDay(u) }; }
  /* 札を使う。止まった日のことが起きる。v=札の番号（川の道へ行くなら+10） */
  function play(s, v) {
    const i = v % 10, w = v > 9 ? 1 : 0, c = s.hand[i], { to, u, n, d, who } = land(s, c, w), D = DAY[d], x = s.fork[u]?.[w]; if (x) { s.road[u] = x.d; s.host[u] = x.h; delete s.fork[u]; } s.hand.splice(i, 1); s.p = to; s.day = { n, k: c.k, d }; if (who) meet(s, s.left.find(x => x.id === who));
    for (const m of s.team) { if (D.rest) m.fatigue = clamp(m.fatigue - D.rest); if (D.mood) lift(m, 'mood', D.mood); } if (d === 'scout') s.f.scout = 1; return s.day;
  }
  /* 特訓：3人が、別々のコツに挑むと名乗り出る。くせのある子は、くせを直すこともある（必ず直る） */
  function drills(s, rng, plus = 0) {
    const l = s.team.filter(m => !m.hurt), out = [];
    while (out.length < 3 && l.length) {
      const m = l.splice(Math.floor(rng() * l.length), 1)[0]; if (m.habit && rng() < .6) { out.push({ id: m.id, cure: m.habit, p: 1 }); continue; }
      const free = Object.keys(K.KNACK).filter(k => !m.knacks.includes(k) && !out.some(o => o.k === k)), own = free.filter(k => K.KNACK[k].aim.includes(m.aim)), k = pickOf(rng, own.length ? own : free), a = K.KNACK[k].up.reduce((x, b) => x + m.base[b], 0) / 2;
      out.push({ id: m.id, k, p: Math.min(1, clamp(.45 + (a - 45) * .012 + (m.mood - 50) * .003 + (m.miss[k] || 0) * .2, .2, .9) + plus) });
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
  const autoCard = s => { const worn = s.team.reduce((a, m) => a + m.fatigue, 0) / (s.team.length || 1), v = (c, w) => ({ camp: 3, coach: 3.2, bath: worn > 32 ? 3 : 1, gift: 1.6, scout: 2.4, drill: 3.6, rain: INSIDE.includes(c.k) ? 1 : -2, exam: -2 }[land(s, c, w).d] || 0) + s.team.filter(m => AIM[m.aim].plan.includes(c.k)).length * .15, l = s.hand.flatMap((c, i) => [[i, v(c, 0)], ...(s.fork[land(s, c).u] ? [[i + 10, v(c, 1)]] : [])]); return l.reduce((a, x) => x[1] > a[1] ? x : a)[0]; };
  /* 2人組：同じ練習をしていれば成り立つ */
  const paired = (s, plan) => !!s.pair && s.pair.every(id => by(s, id) && !by(s, id).hurt) && plan[s.pair[0]] !== 'rest' && plan[s.pair[0]] === plan[s.pair[1]];
  /* 2人組の練習をそろえる。lead=この人に合わせる */
  function together(s, plan, lead) { if (!s.pair) return plan; const [a, b] = s.pair[1] === lead ? [s.pair[1], s.pair[0]] : s.pair; if (plan[a] !== 'rest' && plan[b] !== 'rest') plan[b] = plan[a]; return plan; }
  /* 月の初め。1〜2人に「札」が立つ。
     良い札（放っておくと消える）：ask=この練習をやりたい pair=with の人と同じ練習をしたい
     悪い札（放っておくと n が2になって残り、もう1回でけが・退部の話へ。月の途中でも worry() で立つ）：hurt=痛めかけ mood=元気がない */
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
    for (const m of s.team) { m.off = 0; if (m.menu === 'rest' && m.fatigue < 36) m.menu = m.prev || AIM[m.aim].plan[0]; } // 休んだ人は、元気になったら前の練習に戻す
  }
  /* その割り当てが、札に応えているか */
  const answers = (s, c, plan) => c.type === 'hurt' ? plan[c.id] === 'rest' : c.type === 'mood' ? T.PEOPLE[c.id].likes.concat('rest').includes(plan[c.id]) : c.type === 'pair' ? plan[c.id] !== 'rest' && plan[c.id] === plan[c.with] : plan[c.id] === c.k;
  /* 割り当て plan を、札に応えるように直す */
  function answer(s, plan, list = s.cards) { for (const c of list) if (!answers(s, c, plan)) { if (c.type === 'pair') { if (plan[c.id] === 'rest') plan[c.id] = by(s, c.id).prev || AIM[by(s, c.id).aim].plan[0]; plan[c.with] = plan[c.id]; } else plan[c.id] = c.k || 'rest'; } return plan; }
  /* いまの個人練習。けがと、月の途中で休ませた人は休み */
  const work = m => m.hurt || m.off ? 'rest' : m.menu;
  /* 今月の個人練習を決める。部員の札に応えたかも、ここで決まる。s.lead=次の結果で主役になる人 */
  function assign(s, plan, power) {
    s.power = power; s.set = 1; s.lead = null; const star = (p, id, type, x) => { if (!s.lead || p > s.lead.p) s.lead = { p, id, type, ...x }; };
    for (const m of s.team) {
      const k = m.menu = MENU[plan[m.id]] ? plan[m.id] : 'rest'; if (m.hurt) continue;
      if (k === 'rest') { if (m.row > 1) m.row = 0; continue; } m.row = m.last === k ? (m.row || 0) + 1 : 1; m.last = k; m.prev = k; if (T.PEOPLE[m.id].likes.includes(k)) lift(m, 'mood', 2); else if (m.row > 2) lift(m, 'mood', -3);
    }
    for (const c of s.cards.slice()) {
      const m = by(s, c.id), ok = answers(s, c, plan);
      if (BAD.includes(c.type)) { const v = tend(s, c.id, ok); if (ok || v.hurt) star(v.hurt ? 9 : 5, m.id, v.hurt ? 'hurt' : 'care'); continue; }
      s.cards = s.cards.filter(x => x !== c); if (!ok) continue;
      if (c.type === 'ask') { lift(m, 'mood', 6); lift(m, 'trust', 4); star(4, m.id, 'ok'); } else { near(s, c.id, c.with, 12); lift(m, 'mood', 4); lift(by(s, c.with), 'mood', 4); star(6, m.id, 'pair', { with: c.with }); }
    }
  }
  /* 悪い札に応える（rest）か、見逃すか。見逃すのが2回目なら、けが・退部の話になる */
  function tend(s, id, rest) {
    const c = cardOf(s, id), m = by(s, id), done = () => { s.cards = s.cards.filter(x => x !== c); m.ache = 0; };
    if (rest) { done(); lift(m, 'mood', c.type === 'mood' ? 12 : 3); lift(m, 'trust', 5); return {}; } if (c.n < 2) { c.n = 2; m.ache = 0; return {}; }
    done(); if (c.type === 'mood') { m.mood = Math.min(m.mood, 18); return {}; } m.hurt = 2; lift(m, 'mood', -10); lift(m, 'trust', -6); return { hurt: true };
  }
  /* 月の途中で、休ませるかを監督に聞く1人。月の終わりは、次の月の初めに決める */
  function worry(s, rng) {
    if (s.p > 5) return null; const bad = () => s.cards.filter(c => BAD.includes(c.type));
    for (const m of s.team) if (!m.hurt && work(m) !== 'rest' && !cardOf(s, m.id) && bad().length < 2) { if (m.ache) s.cards.push({ id: m.id, type: 'hurt', n: 1 }); else if (m.mood < 35 && m.mood > 22 && rng() < .3) s.cards.push({ id: m.id, type: 'mood', n: 1 }); }
    return bad().find(c => work(by(s, c.id)) !== 'rest') || null;
  }
  const sitOut = (s, id) => { tend(s, id, true); by(s, id).off = 1; };
  /* 札で進んだ日数ぶん、個人練習とチーム練習をする */
  function run(s, rng) {
    const { n, k: team } = s.day, f = n / 3, power = s.power, out = { up: [], found: [], same: {}, star: s.lead }, best = m => Object.keys(AB).reduce((a, k) => ab(m, k) > ab(m, a) ? k : a), was = {}; s.lead = null;
    /* 結果の主役は1人。p が大きいほど先 */
    const star = (p, id, type, x) => { if (!out.star || p > out.star.p) out.star = { p, id, type, ...x }; };
    for (const m of s.team) { (out.same[work(m)] ??= []).push(m.id); was[m.id] = Object.fromEntries(Object.keys(AB).map(k => [k, ab(m, k)])); }
    const grow = (m, b, n) => { const o = Math.floor(m.base[b]); m.base[b] = clamp(m.base[b] + n, 0, 99); if (Math.floor(m.base[b]) > o) out.up.push({ id: m.id, b, n: Math.floor(m.base[b]) - o }); };
    const pr = paired(s, Object.fromEntries(s.team.map(m => [m.id, work(m)]))) ? s.pair : null;
    for (const m of s.team) {
      const k = work(m), P = T.PEOPLE[m.id], f0 = m.fatigue;
      if (k === 'rest') { m.fatigue = tired(s, m, k, team, power, n); if (!m.hurt) { if (f0 > 50) lift(m, 'trust', 1.5 * f); lift(m, 'mood', (f0 > 40 ? 3 : -1) * f); } continue; }
      const a = gainOf(s, m, k, power, out.same[k].length - 1, !!pr?.includes(m.id), false), b = gainOf(s, m, team, power, 0, false, true); m.fatigue = tired(s, m, k, team, power, n);
      for (const g of [a, b]) for (const x in g) grow(m, x, g[x] * f); out.up.push({ id: m.id, x: [a, b].flatMap(Object.values).reduce((p, v) => p + v * f, 0) }); // x=伸びの合計
      m.did ??= {}; m.did[k] = (m.did[k] || 0) + n; // did=この個人練習をした日数
      if (power === 'high' && f0 > 45 && !m.habit && !m.perk && s.team.filter(x => x.habit).length < 2 && rng() < .25 * f) { m.habit = 'hide'; m.habitN = 0; out.habit = m.id; }
      if (m.fatigue > 72) lift(m, 'trust', -2 * f);
      const g = P.gift.find(b => !m.found.includes(b) && MENU[k].w[b] >= .5); if (g && m.did[k] >= 9) { m.found.push(g); out.found.push({ id: m.id, b: g }); }
      const risk = danger(m, m.fatigue) * f; if (risk && rng() < risk) m.ache = 1; // 次に「痛めかけ」の札が立つ
    }
    const b0 = pr && bond(s, ...pr);
    for (const k in out.same) if (k !== 'rest') out.same[k].forEach((a, i) => out.same[k].slice(i + 1).forEach(b => near(s, a, b, (pr?.includes(a) && pr.includes(b) ? 10 : 2) * f + (DAY[s.day.d].near || 0))));
    if (pr && b0 < DUO && bond(s, ...pr) >= DUO) star(7.5, pr[0], 'duo', { with: pr[1] });
    for (const m of s.team) { const k = work(m); if (k !== 'rest' && step(ab(m, k)) > step(was[m.id][k])) { lift(m, 'mood', 6); star(7.2, m.id, 'up', { k }); } } // ねらった力の文字が上がった
    for (const m of s.team) { const k = best(m); if (step(ab(m, k)) > step(was[m.id][k])) star(7, m.id, 'up', { k }); }
    if (s.f.woke) { const m = s.team.find(m => !m.style && wakeBy(s, m) === 'calm' && !lacks(m).length); if (m && rng() < .3) { wakeUp(s, m); star(8, m.id, 'wake'); } } // ふだんの練習で目覚める人
    if (due(s)) for (const m of s.team) { m.eager = 0; if (m.hurt && !--m.hurt) { out.up.push({ id: m.id, back: 1 }); star(3, m.id, 'back'); } }
    if (out.star) { const x = out.star, m = by(s, x.id); x.k ??= best(m); x.from = was[x.id][x.k]; x.to = ab(m, x.k); }
    out.aim = Object.fromEntries(s.team.map(m => { const k = work(m); return [m.id, k === 'rest' ? [k] : [k, was[m.id][k], ab(m, k)]]; })); // ねらった力の、前と後
    out.home = homeUp(s);
    return out;
  }
  /* 半月の終わりに来たか（大会や出来事は、ここで起きる） */
  const due = s => s.p === 6 || (s.p >= 3 && s.t % 2 === 0);
  /* 信頼(trust)と気持ち(mood)は、高いほど上がりにくい */
  const lift = (m, k, n) => { m[k] = clamp(m[k] + (n > 0 ? n * clamp((100 - m[k]) / 60, .08, 1) : n)); };
  const near = (s, a, b, n) => { s.bond[pair(a, b)] = clamp(bond(s, a, b) + n); };
  /* おまかせ：疲れた人と悪い札の人は休ませ、ほかは目指す役割の練習を順に回す。良い札に応えるかは監督が決める */
  function auto(s, power = s.power) {
    const out = {}; for (const m of s.team) { const l = AIM[m.aim].plan, h = s.hw, k = h && h.id === m.id && !h.done[0] ? h.ab : l[((s.t >> 1) + s.team.indexOf(m)) % 4]; out[m.id] = m.fatigue > 55 || outlook(s, m, k, power).risk > .1 ? 'rest' : k; }
    return answer(s, together(s, out), s.cards.filter(c => BAD.includes(c.type)));
  }
  /* 「大会まで続ける」：割り当てはそのまま。けがが近い人だけ休ませる */
  const same = s => answer(s, Object.fromEntries(s.team.map(m => [m.id, outlook(s, m, m.menu, s.power).risk > .1 ? 'rest' : m.menu === 'rest' ? auto(s)[m.id] : m.menu])), s.cards.filter(c => BAD.includes(c.type)));

  /* ---------- 出来事 ---------- */
  const has = (s, e) => (!e.need || [].concat(e.need).every(id => by(s, id))) && (!e.if || e.if(s, { by: id => by(s, id), bond: (a, b) => bond(s, a, b), low: low(s) }));
  const low = s => s.team.filter(m => m.mood < 22).sort((a, b) => a.mood - b.mood)[0];
  function eventOf(s, rng) {
    const e = T.MAIN.find(e => e.t === s.t && (s.y === 1 || e.need) && !s.done.includes(e.id) && has(s, e) && choices(s, e).length), l = low(s); if (e) return e;
    if (l && !s.done.includes('quit-' + l.id)) return { ...T.QUIT, id: 'quit-' + l.id, who: l.id };
    const y = s.y > 1 && yearly(s, rng); if (y) return y;
    const c = T.SMALL.filter(e => !s.done.includes(e.id) && has(s, e)); return c.length && rng() < .75 ? pickOf(rng, c) : null;
  }
  /* 2年目からの、毎年ある話。話す人は、その時の部員から選ぶ */
  function yearly(s, rng) {
    const of = f => { const l = s.team.filter(m => !m.hurt && f(m)); return l.length ? pickOf(rng, l) : null; }, cap = by(s, s.capt);
    if (s.t === T.CAPT.t && cap?.grade > 2) return { ...T.CAPT, id: T.CAPT.id + s.y, who: cap.id, opts: s.team.filter(m => m.grade < 3).sort((a, b) => b.grade - a.grade || b.trust - a.trust).slice(0, 3).map(m => ({ t: T.PEOPLE[m.id].call + 'に任せる', fx: { capt: m.id, t: { [m.id]: 12 }, m: { [m.id]: 6 }, x: { [m.id]: { judge: 3, mind: 3 } }, all: [1, 1] }, r: T.PEOPLE[m.id].call + 'は、腕章を両手で受け取った。部室が、少しだけしずかになった。' })) };
    const l = T.YEARLY.filter(e => e.t === s.t), e = l.length && !s.done.includes(l[s.y % l.length].id + s.y) ? l[s.y % l.length] : null, m = e && { new: () => of(m => m.grade < 2), mid: () => of(m => m.grade === 2), old: () => of(m => m.grade > 2), capt: () => cap, low: () => s.team.reduce((a, m) => !a || m.trust < a.trust ? m : a, null) }[e.who](); return m ? { ...e, id: e.id + s.y, who: m.id } : null;
  }
  /* 止まった日に、部員1人が出る短い話（1年に1度ずつ）。前に声をかけた時の選び方を、本人が口にすることもある（ECHO）。半月の終わりは、大会か出来事があるので出さない */
  function stopOf(s, rng) {
    if (s.day.who) { const x = s.left.find(x => x.id === s.day.who), n = jobLv(s, x), J = jobOf(x), id = 'v-' + x.id + s.y, first = !s.done.includes(id); return { id, d: 'coach', bg: 'pass', who: x.id, lines: [...(first ? T.PEOPLE[x.id].visit : []), J.say[n - 1][+!first]], r: J.n + 'の' + T.PEOPLE[x.id].call + (n > 1 ? '' : '（見習い）') + '。' + J.t[n - 1] + '。' }; } // 卒業生に会った日
    if (due(s)) return null; const ok = e => !s.done.includes(e.id) && has(s, e), echo = [];
    for (const id in T.ECHO) T.ECHO[id].forEach((two, n) => { const a = s.said?.[id + n], e = a && two[a[0]]; if (e && s.t > a[1] && !(e.now && s.talk[id] > n + 1)) echo.push({ ...e, id: 'e-' + id + n, bg: 'school', who: id, need: [id, ...(e.need || [])], fx: { t: { [id]: 3 }, m: { [id]: 3 } } }); });
    const mine = []; for (const m of s.team) (T.PEOPLE[m.id].stops || []).forEach(([d, lines], i) => mine.push({ id: 'n-' + s.folk[m.id].nat + i, d, bg: 'pass', who: m.id, lines, fx: { t: { [m.id]: 4 }, m: { [m.id]: 5 } } }));
    const l = echo.filter(ok), c = [...T.STOPS, ...mine].filter(e => e.d === s.day.d && ok(e)); return l.length && (!c.length || rng() < .5) ? pickOf(rng, l) : c.length ? pickOf(rng, c) : null;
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
    if (fx.rest) for (const m of s.team) m.fatigue = clamp(m.fatigue - fx.rest); if (fx.near) s.team.forEach((a, i) => s.team.slice(i + 1).forEach(b => near(s, a.id, b.id, fx.near)));
    if (fx.fame) renown(s, fx.fame); if (fx.set) Object.assign(s.f, fx.set); if (fx.capt) s.capt = fx.capt;
    if (fx.leave) leave(s, fx.leave === '*' ? self : fx.leave, '退部');
  }
  function leave(s, id, why) { const m = by(s, id); if (!m) return; s.team = s.team.filter(x => x !== m); if (s.pair?.includes(id)) s.pair = null; s.cards = s.cards.filter(c => c.id !== id && c.with !== id); s.left.push({ id, why, t: s.t, y: s.y }); s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が' + why }); }

  /* ---------- レース ---------- */
  const CAL = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  const raceAt = (t, s) => { const c = CAL.find(c => c[0] === t); return !c ? null : c[1] === 'nat' && s && !s.f.nat ? 'last' : c[1]; };
  const nextRace = s => { const c = CAL.find(c => c[0] >= s.t); return c ? { id: raceAt(c[0], s), n: c[0] - s.t, days: (c[0] - s.t) * 3 + 3 - (s.p - s.t % 2 * 3) } : null; };
  const eff = (m, k) => ab(m, k) * (1 - Math.max(0, m.fatigue - 30) / 220) + (m.mood - 50) * .05;
  const fit = (s, id, m, k) => { const w = k === 'ace' ? (R.RACES[id].big && R.WAY[s.ways[id]].fit) || R.RACES[id].fit : SLOT[k].ab; return Object.keys(w).reduce((a, x) => a + w[x] * eff(m, x), 0); };
  /* いまの年の、その大会の中身。部の大会は、コースの型と相手のエースが重なる */
  function course(s, id, ways = s.ways) { const D = R.RACES[id], w = D.big && R.WAY[ways[id]]; return !w ? { id, ...D, end: 'climb' } : { id, ...D, ...w, dif: D.dif - (D.ease?.[ways[id]] || 0), at: D.at[ways[id]], foe: R.aceOf(id, s.y, s.t) }; }
  const riders = (s, id) => s.team.filter(m => !m.hurt && !(R.RACES[id].young && m.grade > 2));
  /* すすめの布陣。エースから順に、残った中でいちばん合う人 */
  function lineup(s, id) { let l = riders(s, id); const out = {}; for (const k in SLOT) { const m = l.reduce((a, x) => !a || fit(s, id, x, k) > fit(s, id, a, k) ? x : a, null); out[k] = m ? m.id : null; l = l.filter(x => x !== m); } return out; }
  /* 仲の良さは、走る順で隣どうしの2人だけが効く */
  const ORDER = Object.keys(SLOT), beside = line => { const l = ORDER.map(k => line[k]).filter(Boolean); return l.slice(1).map((b, i) => [l[i], b]); };
  const link = (s, line) => { const l = beside(line); return l.reduce((a, [x, y]) => a + bond(s, x, y), 0) / (l.length || 1); };
  /* 大会。US=自分の学校。部の大会は race.js の集団のレース、指示のない小さな大会は学校の強さ pos の並び */
  const US = 'うち';
  const RISE = { rec: 13, pref: 7, nat: 13, last: 12, rookie: 8, winter: 8, spring: 10 }, CHUP = 1.7, NEED = 10, DUO = 45, SIX = 6, MID = 62; // NEED=学校の強さと、場面の力の数字の差 DUO=息が合うと呼ぶ仲 SIX=主役の学校の数 MID=race.js の中での、6校の力の平均
  /* 大会の前に決まっている、天気と6つの区間。known=下見で分かっている区間（日程で「下見」に止まっていれば、全部と天気） */
  const rise = (s, id) => s.y < 2 ? 0 : RISE[id] * (s.ch ? 1 : .5) + s.ch * CHUP; // 2年目からの、ほかの学校の強さの足し
  function survey(s, id, rng) {
    const C = course(s, id), env = pickOf(rng, C.env), beats = []; if (C.big) for (const at of [0, 0, 1, 1, 2, 3]) { const l = R.BEATS.filter(b => b.at.includes(at) && !beats.includes(b) && (!b.env || b.env === env) && (!b.end || b.end === C.end)), like = C.like && rng() < .7 ? l.filter(b => C.like.includes(b.ab)) : []; beats.push(pickOf(rng, like.length ? like : l)); }
    const power = C.foes.map(([name, p], i) => ({ name: (id !== 'nat' && s.ord?.[i]) || name, p: p + rise(s, id) + (rng() + rng() + rng() - 1.5) * 4 })), top = power.reduce((a, f) => f.p > a.p ? f : a), home = C.big && power.find(f => f.name === C.foe.school); if (home) [top.p, home.p] = [home.p, top.p]; // 部の大会は、相手のエースがいる学校がいちばん強い
    { const l = power.map(f => f.p).sort((a, b) => b - a), n = power.map(f => f.name), six = n.slice(0, SIX); if (C.big) { power.sort((a, b) => six.includes(b.name) - six.includes(a.name) || b.p - a.p); power.forEach((f, i) => { f.p = l[i]; }); } }
    const all = !!s.f.scout, a = Math.floor(rng() * 3), b = 3 + Math.floor(rng() * 2); let cam = lv(s, 'cam'); return { env, beats, power, all, known: beats.map((_, i) => all || i === a || i === b || i === 5 || cam-- > 0) };
  }
  const suits = (r, a) => GEAR[r.gear].ab.includes(a), wear = (r, a) => suits(r, a) ? GEAR[r.gear].cut : r.env === 'rain' && GEAR[r.gear].rain || 1;
  /* 学校の、場面ごとの力。主役の6校は性格 STYLE で得意と苦手が分かれる。mid=この大会の難しさ（race.js ではこれを引いた数字で走る） */
  function field(C, power) {
    const six = power.slice(0, SIX), avg = six.reduce((a, f) => a + f.p, 0) / SIX, base = f => MID + (f.p - avg) * .45, sch = {};
    for (const f of six) { const L = R.STYLE[R.SCHOOL[f.name]]; sch[f.name] = { style: R.SCHOOL[f.name], ab: Object.fromEntries(Object.keys(AB).map(a => [a, base(f) + L[a]])), legs: 100, x: 0 }; }
    return { mid: avg - NEED + C.dif - MID, sch, rest: power.slice(SIX).map(f => ({ n: f.name, c: base(f) })) };
  }
  function start(s, id, line, rng, pre = survey(s, id, rng), gear = 'light') {
    const C = course(s, id), r = { id, line, gear, C, tune: s.f.tune || 0, env: pre.env, beats: pre.beats, power: pre.power, link: link(s, line), slot: {}, legs: {}, work: {}, segs: [], log: [], woke: [], us: US };
    for (const k in SLOT) if (line[k]) { r.slot[line[k]] = k; r.legs[line[k]] = clamp(Math.round(108 - by(s, line[k]).fatigue * .5), 40, 100); r.work[line[k]] = { id: line[k], acts: [], spent: 0, ahead: 0, part: by(s, line[k]).knacks.includes('part') }; }
    if (!C.big) { r.pos = Object.fromEntries(r.power.map(f => [f.name, f.p])); r.pos[US] = score(s, r); return r; }
    const F = field(C, r.power), who = k => by(s, k); Object.assign(r, F, { g: rng, i: 0, step: 0, left: Q.MAX, used: {}, end: C.end, men: Object.fromEntries(Object.keys(r.slot).map(k => [k, { legs: r.legs[k], x: 0, ace: r.slot[k] === 'ace' }])), call: k => T.PEOPLE[k].call, S: n => n === C.foe.school ? n + 'の' + C.foe.call : n, title: k => K.SPELL[k].n, spell: k => who(k).style,
      A: (k, a, how) => force(s, r, k, a, how) - F.mid, cost: (k, a, how) => perks(who(k)).reduce((x, p) => x * (p.cut && p.ab === a ? p.cut : p.cost && how !== 'wait' ? p.cost : 1), 1) * (role(r.slot[k], a, how) ? .85 : 1) * wear(r, a), mark: (k, a) => 'GFEDCBAS'[clamp(Math.floor(ab(who(k), a) / 10) - 2, 0, 7)] });
    Q.enter(r); return r;
  }
  /* 小さな大会の、学校の強さ。エースが6割、残りの4人が4割 */
  function score(s, r) {
    const help = ['mt', 'w1', 'w2', 'brk'].reduce((a, k) => a + (r.line[k] ? fit(s, r.id, by(s, r.line[k]), k) : 12), 0) / 4, ace = by(s, r.line.ace);
    return (ace ? fit(s, r.id, ace, 'ace') : 12) * .6 + help * .4 + r.link * .05 + ((r.legs[r.line.ace] ?? 60) - 60) * .08;
  }
  const rank = r => r.C.big ? r.out.rank : 1 + Object.values(r.pos).filter(x => x > r.pos[US]).length;
  /* 前の大会や練習を思い出すひと言の種類。無ければ null（gone=前は途中で離れた bench=前は応援だった knack=コツが効く区間 did=何度もやった練習） */
  function recall(r, m, ab) {
    if (m.fell) return ['gone']; if (m.sat) return ['bench']; const k = m.knacks.find(k => K.KNACK[k].ab === ab || (K.KNACK[k].rain && r.env === 'rain')); if (k) return ['knack', K.KNACK[k].n];
    return (m.did?.[ab] || 0) > 11 ? ['did', MENU[ab].name] : null;
  }
  const traitOn = (c, r, o) => (!c.ab || c.ab.includes(o.ab)) && (!c.env || c.env === r.env) && (!c.final || o.final) && (!c.slot || c.slot.includes(o.s));
  /* 隣の人との仲（高いほう） */
  const beat = (s, r, id) => Math.max(0, ...beside(r.line).filter(p => p.includes(id)).map(p => bond(s, ...p)));
  /* その人が、その場面で出せる力。how=指示（send pull chase ally wait）か final（最後の5km）。回復力 rec は、いまは粘りと同じ
     shortcut: 回復力の練習が無い。能力を7つに分ける時に、本物の力に替える */
  function force(s, r, id, a, how) {
    if (a === 'rec') a = 'stam'; const m = by(s, id), P = T.PEOPLE[id], final = how === 'final', o = { s: r.slot[id], ab: a, final }, on = p => p.add && (p.final ? final : p.how ? p.how === how : p.bond ? beat(s, r, id) >= DUO : p.ab === a || p.rain && r.env === 'rain');
    return eff(m, a) + [P.trait, gotOf(m), m.heir ? T.PEOPLE[m.heir].trait : {}].reduce((x, g) => x + (g.on && traitOn(g.on, r, o) ? g.add : 0), 0) + perks(m).reduce((x, p) => x + (on(p) ? p.add : 0), 0) + (P.gift.some(b => MIX[a].includes(b)) ? 2 : 0) + (r.link - 30) * .05 + (how && suits(r, a) ? 7 + 2 * r.tune : 0);
  }
  /* 布陣の役割どおりの仕事は、脚が減りにくい */
  const role = (k, a, how) => k === 'mt' ? a === 'climb' : k === 'brk' ? how === 'send' : k !== 'ace' && how !== 'wait' && ['flat', 'stam'].includes(a);
  /* 指示を聞く見込み。信頼・性格・主将で決まる。待つ指示と必殺は必ず届く */
  const hears = (s, r, id) => { const m = by(s, id); return 1 - (1 - clamp(.4 + (m.habit ? K.HABIT[m.habit].hear || 0 : 0) + m.trust * .006 + hearOf(m) + (s.spec === 'read' ? .07 : 0) + (s.capt === id ? .08 : 0), .15, .98)) * .5; };
  /* 指示を出して1区間走る。o は options の1つか、必殺 { spell, who }。聞かなければ、出るはずの人が残り、残るはずの人が飛び出す */
  function order(s, r, o, rng) {
    const m = o.who && by(s, o.who), S = o.spell && K.SPELL[o.spell]; let q = S ? { ...o, k: S.cmd } : o, heard = true;
    if (m && !S && !r.lock) { heard = rng() < hears(s, r, o.who); if (heard) lift(m, 'trust', .8); else { r.work[o.who].bold = 1; q = ['send', 'home'].includes(o.k) || o.at === 'front' ? { k: 'wait', who: '', deaf: o.who } : { k: 'send', who: o.who, deaf: o.who }; } }
    const ev = Q.run(r, q); for (const e of ev) if (e.t === 'fell' && e.last) { lift(by(s, e.who), 'trust', 2); lift(by(s, e.who), 'mood', 4); } return { ev, heard };
  }
  /* 区間の前の目覚め。1つの大会に1人まで。最初の大きな大会では、最後の区間で必ず1人（三枝が走っていれば三枝）。目覚めた1回は、使える回数に入れない */
  function stir(s, r, rng) {
    if (r.woke.length || r.step) return null; const l = Q.live(r), end = r.i === r.beats.length - 1, ok = l.filter(k => { const m = by(s, k), x = r.men[k]; return !m.style && !lacks(m).length && (wakeBy(s, m) === 'push' ? (x.x < 0 || x.legs < 35 || end) && rng() < .7 : wakeBy(s, m) === 'flash' && r.i > 1 && rng() < .3); });
    const id = s.f.woke ? ok[0] : end && l.length ? (l.includes('ace') ? 'ace' : l.includes(r.line.ace) ? r.line.ace : l[0]) : null; if (!id) return null;
    const x = r.men[id]; x.legs = Math.max(45, x.legs); if (x.x < 0) x.x = 0; wakeUp(s, by(s, id)); r.woke.push(id); r.left++; r.log.push([r.beats[r.i].ti, T.PEOPLE[id].call + 'が目覚めた']); return id;
  }
  function wakeUp(s, m) { m.style = nextSpell(s, m); s.f.woke = 1; lift(m, 'mood', 12); lift(m, 'trust', 5); s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'の必殺「' + styleOf(m).n + '」が目覚めた', big: 1 }); }
  /* 残り5kmの1手。脚を渡した人は信頼が上がり、仲のいい人なら、もっと仲が深まる */
  function last(s, r, c) { const v = Q.final(r, c); for (const k of v.gave || []) { lift(by(s, k), 'trust', 2); if (bond(s, k, r.hero) >= DUO) near(s, k, r.hero, 6); } return v; }
  /* 布陣の前の見くらべ。場面ごとの、うちのいちばん強い人と、いちばん強い学校 */
  function versus(s, id, pre) {
    const C = course(s, id), F = field(C, pre.power), line = Object.values(lineup(s, id)).filter(Boolean).map(x => by(s, x)), avg = a => line.reduce((x, m) => x + eff(m, a), 0) / (line.length || 1), us = {}, foe = {};
    for (const a in AB) { const m = line.reduce((p, x) => !p || eff(x, a) > eff(p, a) ? x : p, null); us[a] = { id: m && m.id, v: clamp(avg(a)) }; foe[a] = clamp(Object.values(F.sch).reduce((x, q) => x + q.ab[a], 0) / SIX + F.mid); }
    return { six: Object.entries(F.sch).map(([n, q]) => ({ n, style: R.STYLE[q.style].n, v: clamp(Object.values(q.ab).reduce((a, b) => a + b, 0) / 6 + F.mid) })), us, foe, spots: [...pre.beats.filter((b, i) => pre.known[i]), { ti: R.FINAL[C.end].ti, ab: C.end, last: 1 }].map(b => ({ ti: b.ti, last: b.last, ab: b.ab, d: us[b.ab].v - foe[b.ab] })) };
  }
  /* 小さな大会は指示なし。布陣の強さと少しの運だけ */
  function finish(s, r, rng) {
    if (!r.C.big) r.pos[US] += (rng() - .4) * 9;
    const n = rank(r), C = r.C, place = C.big || n === 1 ? n : n + Math.floor(rng() * n), all = C.big ? r.out.order : Object.entries(r.pos).sort((a, b) => b[1] - a[1]), at = x => all.find(y => y[0] === x)?.[1], secs = x => Math.max(1, Math.round(Math.abs(x)));
    const out = { id: r.id, name: C.name, rank: n, place, of: C.foes.length + 1, good: n <= C.goal, ace: C.big ? r.hero || r.line.ace : r.line.ace, line: ORDER.map(k => r.line[k]).filter(Boolean), t: s.t, woke: r.woke, grew: {}, learned: [], full: [], work: [], segs: r.segs, log: r.log, lack: n > C.goal ? secs(all.filter(x => x[0] !== US)[C.goal - 1][1] - at(US)) : 0, bold: [] };
    if (C.big) { const F = C.foe, v = s.vs[F.id] ||= { key: F.key, call: F.call, name: F.name, school: F.school, w: 0, l: 0 }, x = at(US) - at(F.school), won = x > 0, E = C.end, l = out.line.map(k => by(s, k)); v[won ? 'w' : 'l']++; Object.assign(v, { y: s.y, id: r.id, d: (won ? 1 : -1) * secs(x) }); out.foe = F; out.won = won; out.top = all[0][0]; out.order = all.map(x => x[0]); out.end = { leg: r.leg || 0, n: r.n };
      out.work = Object.values(r.work).map(w => ({ ...w, k: r.slot[w.id], left: r.men[w.id].legs })); out.bold = out.work.filter(w => w.bold).map(w => ({ id: w.id, ok: out.good })); r.segs.push({ ti: R.FINAL[E].ti, ab: E, end: 1, id: r.hero, heard: true, fell: [], leg: r.leg || 0, lack: n > 1 ? Math.min(30, (all[0][1] - at(US)) * .6) : 0 }); for (const x of r.segs) { x.v = l.reduce((a, m) => a + ab(m, x.ab), 0) / (l.length || 1); x.foe = clamp(Object.values(r.sch).reduce((a, q) => a + q.ab[x.ab], 0) / SIX + r.mid); } } // 相手のエースとの勝ち負け。d=秒差（うちが前なら＋）
    const rode = new Set(out.line);
    for (const m of s.team) {
      if (rode.has(m.id)) { m.fatigue = clamp(m.fatigue + (C.big ? 24 : 13)); raceGrow(s, r, m, out); lift(m, 'mood', (out.good ? 9 : -3) + (m.out > 1 ? 6 : 0)); lift(m, 'trust', (out.good ? 4 : 0)); m.out = 0; }
      else if (!m.hurt && !(C.young && m.grade > 2)) { m.out++; m.eager = 1; lift(m, 'mood', -(C.big ? 3 : 1)); lift(m, 'trust', -1); }
    }
    if (C.big) for (const m of s.team) { m.fell = +!!r.work[m.id]?.fell; m.sat = +!rode.has(m.id); if (rode.has(m.id)) m.big = (m.big || 0) + 1; }
    if (C.big) for (const id of out.line) after(s, r, id, out, rng); beside(r.line).forEach(([a, b]) => near(s, a, b, 9));
    renown(s, (out.good ? C.fame : 0) + (n === 1 ? 6 : 0)); if (C.keep && n <= KEEP) s.f.keep = true; if (r.id === 'pref' && n <= NAT) s.f.nat = true;
    if (C.big) { homeUp(s); const h = s.hw; if (h) { if (!h.done[1] && R.TASK[h.k].ok(out, h)) { h.done[1] = 1; praise(s); } out.old = h; } out.hw = s.hw = homework(s, out); }
    const x = T.news(out, { first: !s.ch && C.keep && n <= KEEP && !s.f.kept, top: out.work.length ? out.work.reduce((a, w) => w.acts.length > a.acts.length ? w : a).id : '', grade: id => by(s, id)?.grade }); if (C.keep && n <= KEEP) s.f.kept = 1; if (x) { out.clip = { t: s.t, y: s.y, ...x }; s.clips.push(out.clip); }
    if (r.id === 'nat' || r.id === 'last') s.hall.push({ y: s.y, five: out.line.map(id => ({ id, ab: Object.fromEntries(Object.keys(AB).map(k => [k, Math.round(ab(by(s, id), k))])) })) }); // その夏の5人
    if (C.big) s.f.scout = s.f.tune = 0; s.results.push({ id: out.id, name: C.name, rank: n, place, of: out.of, good: out.good, ace: out.ace, t: s.t }); s.log.push({ t: s.t, x: C.name + '　' + out.of + '校中' + n + '位', big: n <= 3 }); return out;
  }
  /* 苦しかった理由。実際に起きた事から、いちばん直しやすいもの1つ。lack=集団の速さに、5人の力が平均でどれだけ足りなかったか */
  const reason = x => !x.heard ? 'deaf' : x.leg < 40 ? 'tired' : 'weak', worst = o => o.segs.reduce((a, x) => x.lack > a.lack ? x : a);
  /* 次の部の大会までの宿題。①いちばん離された場面の力を、文字が上がるのに近い子1人が上げる ②走り方を1つ直す */
  function homework(s, o) {
    const c = CAL.find(([t]) => t > s.t && R.RACES[raceAt(t, s)].big); if (!c) return null; const id = raceAt(c[0], s), a = worst(o).ab, k = Object.keys(R.TASK).find(k => !R.TASK[k].ok(o)) || 'calm';
    const l = s.team.filter(m => !(R.RACES[id].young && m.grade > 2) && ab(m, a) < 90).sort((x, y) => ab(y, a) - ab(x, a)).slice(0, 3), left = m => (step(ab(m, a)) + 1) * 10 - ab(m, a), m = l.reduce((x, y) => !x || left(y) < left(x) ? y : x, null); if (!m) return null;
    return { id: m.id, ab: a, to: step(ab(m, a)) + 1, k, race: id, done: [0, 0] };
  }
  const praise = s => { for (const m of s.team) lift(m, 'mood', 6); renown(s, 2); };
  function homeUp(s) { const h = s.hw, m = h && by(s, h.id); if (!m || h.done[0] || step(ab(m, h.ab)) < h.to) return false; h.done[0] = 1; praise(s); return true; }
  /* 大会で走ると、大きく伸びる。したことで伸びる力が変わる */
  function raceGrow(s, r, m, out) {
    const w = r.work[m.id], big = r.C.big, x = { judge: big ? 1.2 : .6, mind: big ? 1.2 : .6 }, add = (b, n) => { x[b] = (x[b] || 0) + n; }, g = out.grew[m.id] = [];
    if (!big) for (const a in r.C.fit) MIX[a].forEach(b => add(b, r.C.fit[a] * 1.6));
    else { for (const p of w.acts) MIX[p.ab].forEach(b => add(b, 1.7)); if (w.fell) add('mind', 2); if (w.gave) add('stam', 2); if (r.hero === m.id) MIX[r.end].forEach(b => add(b, 2.2)); if (!w.acts.length) add('stam', 1.2); }
    for (const b in x) { const o = Math.floor(m.base[b]); grow1(m, b, x[b] * (T.PEOPLE[m.id].gift.includes(b) ? 1.3 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15)); if (Math.floor(m.base[b]) > o) g.push({ b, n: Math.floor(m.base[b]) - o }); }
  }
  /* 大会での、コツの覚え方。1人1つ・1大会2人まで。外れるたびに、次は覚えやすい */
  const DID = { foot: (r, w) => w.acts.some(p => p.ab === 'climb' && p.k !== 'send') && !w.fell, wind: (r, w) => w.acts.some(p => p.ab === 'flat' && p.k !== 'send'), wet: (r, w) => r.env === 'rain' && !w.fell, dash: (r, w) => w.ahead > 1, hold: (r, w) => !w.fell && !w.acts.length && rank(r) <= 4, part: (r, w) => !!w.gave, sync: (r, w, id, s) => !!w.gave && bond(s, id, r.hero) >= DUO, nerve: (r, w, id, s, out) => id === r.hero && out.won };
  const chance = (m, k, id) => clamp((id === 'nat' ? .6 : .4) + (m.miss[k] || 0) * .2, 0, 1);
  function after(s, r, id, out, rng) {
    const m = by(s, id), w = r.work[id], l = Object.keys(DID).filter(x => !m.knacks.includes(x) && DID[x](r, w, id, s, out));
    if (l.length && out.learned.length + out.full.length < 2) { const x = pickOf(rng, l); if (rng() < chance(m, x, r.id)) { if (learn(s, m.id, x)) out.learned.push({ id: m.id, k: x }); else out.full.push({ id: m.id, k: x }); } else m.miss[x] = (m.miss[x] || 0) + 1; }
    if (m.habit) { if ((out.good || w.ahead || w.back) && ++m.habitN > 2) { m.perk = m.habit; m.habit = null; out.turned = { id: m.id, k: m.perk }; s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'のくせが、持ち味「' + K.HABIT[m.perk].good.n + '」に変わった', big: 1 }); } return; }
    const why = w.last && w.acts.length > 1 ? 'over' : r.segs.some(p => (p.ab === 'tech' || r.env === 'rain') && p.fell.includes(id)) ? 'rain' : id === r.hero && !out.good ? 'end' : w.bold && m.trust < 40 ? 'alone' : '';
    if (why && !m.perk && !out.habit && s.team.filter(x => x.habit).length < 2 && rng() < .5) { m.habit = why; m.habitN = 0; out.habit = { id: m.id, k: why }; }
  }
  const KEEP = 4, NAT = 3; // 部を残す条件：県の大会のどれかで4位以内。夏の県予選で3位以内なら全国
  function next(s) { s.t++; s.day = null; if (s.t % 2 === 0) s.p = s.set = 0; for (const m of s.team) { lift(m, 'mood', (50 - m.mood) * .03); if (m.fatigue < 8) m.fatigue = 8; } }
  return { Q, order, stir, last, may, nextSpell, lacks, wakeBy, course, held, stopOf, recall, K, styleOf, perks, shown, drills, drill, learn, chance, GEAR, DAY, dayRate, deal, land, play, work, assign, tend, worry, sitOut, run, due, autoCard, paired, together, survey, suits, inherit, BASE, AB, MIX, MENU, POWER, SPEC, AIM, SLOT, KEEP, NAT, US, clamp, pickOf, by, ab, overall, trustWord, month, bond, newGame, gotOf, talkers, talk, grads, give, outlook, cardOf, answers, answer, open, auto, same, eventOf, settle, sure, choices, retire, raceAt, nextRace, fit, riders, lineup, beside, link, DUO, start, rank, hears, finish, next, low, versus, reason, worst, TIER, tier, TOOL, lv, sale, funds, buy, FUND, load, goalOf, room, calls, scouts, comes, hope, invite, close, nextYear, SCOUT, FULL, hands, forkAt, seniors, alumni, careers, hire, jobOf, jobLv, campAt, campHand, campDay, campEnd, campOver, HILL, holders, power5, beatOdds, hillPlan, hillRun };
});
