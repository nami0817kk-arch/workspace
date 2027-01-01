// 監督編の決まりと数字。画面を持たない。文章は story.js・races.js、画面は ui.js
//   s.t=何回目の半月か(0〜23、4月前半から) s.p=その月に進んだ日数(0〜6。3日で半月) s.set=今月の個人練習を決めたか s.team=部員 部員 m の base=7つの力 cap=力ごとの上限 fatigue=疲れ trust=監督への信頼 mood=気持ち hurt=休む残り(半月) menu=今月の個人練習 off=今月の残りは休み
(function (root, make) { if (typeof module === 'object') module.exports = make(require('./folk.js'), require('./races.js'), require('./skills.js'), require('./race.js')); else root.Core = make(root.Story, root.Races, root.Skills, root.Pack); })(this, function (T, R, K, Q) {
  'use strict';
  const AB = { climb: '登り', flat: '平地', sprint: 'スプリント', stam: 'スタミナ', rec: '回復力', tech: 'テクニック', read: '読み' }, ZONE = { ...AB, stam: '長い道', tech: '下り' }; // ZONE=大会の区間の呼び名
  /* 練習。w は力への伸び（主に1つ＋おまけ1つ）、tire は疲れやすさ */
  const MENU = {
    climb: { name: '峠の登り', w: { climb: .9, stam: .65 }, tire: 1.1 }, flat: { name: '川沿いの平地', w: { flat: .9, stam: .65 }, tire: 1 }, sprint: { name: '電柱もがき', w: { sprint: .9, flat: .65 }, tire: .95 },
    stam: { name: '長い距離', w: { stam: .9, rec: .65 }, tire: 1.2 }, rec: { name: '流し走', w: { rec: .9, tech: .65 }, tire: .5 }, tech: { name: '下りの線取り', w: { tech: .9, read: .65 }, tire: .7 }, read: { name: '集団走行', w: { read: .9, tech: .65 }, tire: .65 },
    rest: { name: '休む', w: {}, tire: 0 } };
  const POWER = { low: { name: '軽め', gain: .65, tire: 7 }, mid: { name: 'ふつう', gain: 1, tire: 13 }, high: { name: '追い込む', gain: 1.4, tire: 21 } };
  /* 監督の得意分野。始める時に1つ選ぶ */
  const SPEC = { climb: { name: '登り', menu: ['climb', 'stam'], text: '峠の登りと長い距離を教えるのがうまい' }, sprint: { name: 'スプリント', menu: ['sprint', 'flat'], text: '電柱もがきと川沿いの平地を教えるのがうまい' }, flat: { name: '逃げ', menu: ['flat', 'stam'], text: '川沿いの平地と長い距離を教えるのがうまい' }, read: { name: '作戦', menu: ['read', 'tech'], text: '集団走行と下りを教えるのがうまく、無線の指示も通りやすい' } };
  /* 目指す役割。おまかせの練習と、布陣のすすめが使う */
  const AIM = { climb: { name: '登り', plan: ['climb', 'stam', 'climb', 'rec'] }, sprint: { name: 'スプリント', plan: ['sprint', 'flat', 'sprint', 'read'] }, flat: { name: '風よけ', plan: ['flat', 'stam', 'flat', 'rec'] }, brk: { name: '逃げ', plan: ['flat', 'rec', 'stam', 'read'] }, tech: { name: '下り', plan: ['tech', 'read', 'tech', 'climb'] } };
  /* 布陣の5つの役割。ab は効く力と重み */
  const SLOT = { ace: { name: 'エース', text: '最後に勝負する人' }, lead: { name: '最後の引き役', text: '残り5kmで、エースの前を全力で引く', ab: { sprint: .6, flat: .4 } }, mt: { name: '坂の引き役', text: '坂で前を引いて、エースを守る', ab: { climb: .7, stam: .3 } }, mt2: { name: '坂の引き役', text: '坂で前を引いて、エースを守る', ab: { climb: .6, rec: .4 } }, w1: { name: '平地の引き役', text: '平地で風をよけて、エースを守る', ab: { flat: .7, stam: .3 } }, w2: { name: '平地の引き役', text: '平地で風をよけて、エースを守る', ab: { flat: .6, read: .4 } }, brk: { name: '逃げ役', text: '前へ飛び出して、相手を追わせる', ab: { flat: .4, stam: .3, tech: .3 } }, cap: { name: 'まとめ役', text: '全員に、指示を届きやすくする', ab: { read: .7, tech: .3 } } };
  /* 大会の機材。ab=効く区間（引く人も後ろの人も、脚の減りが cut 倍になり、少し速い） rain=雨の日はどの区間でも少し効く */
  const GEAR = { light: { name: '軽い車輪', ab: ['climb'], cut: .72, text: '登りの区間で速く、脚が減りにくい' }, aero: { name: '風切り車輪', ab: ['flat', 'sprint'], cut: .78, text: '平地とスプリントの区間で速く、脚が減りにくい' }, grip: { name: '太いタイヤ', ab: ['tech', 'stam'], cut: .74, rain: .9, text: '下りと長い道の区間で効く。雨の日は、どこでも少し効く' } };
  /* 日程の、止まった日に起きること。gain=伸び own=チーム練習だけの伸び rest=体力 mood=気持ち（全員） near=仲の深まり */
  const DAY = { camp: { name: '合同練習', good: 1, gain: 2, near: 3 }, coach: { name: '先輩が来る', good: 1, own: 2.6 }, bath: { name: '温泉', good: 1, rest: 14 }, gift: { name: '差し入れ', good: 1, mood: 7 }, scout: { name: '下見', good: 1 }, drill: { name: '特訓', good: 1 }, rain: { name: '雨', in: 1.2, out: .75 }, exam: { name: 'テスト前', gain: .3 }, '': { name: 'ふつう' },
    spark: { name: 'ひらめき', good: 1 }, dare: { name: '峠の挑戦', bet: 1 }, crash: { name: '落車', gain: 0 }, fight: { name: 'けんか', gain: 0 }, flu: { name: '風邪', gain: 0 } }; // spark から後ろは fate() が起こす
  const INSIDE = ['tech', 'read'], TEAMK = .4, DUOK = 1.15, REST = .33, HOLD = [1, 1, 1.3, .8]; // INSIDE=雨の日に向く練習 TEAMK=伸びのうちチーム練習のぶん（残りが個人練習） DUOK=2人組の伸び REST=半月で抜ける疲れの割合 HOLD=同じ個人練習の1・2・3か月目からの伸び
  const clamp = (x, a = 0, b = 100) => Math.min(b, Math.max(a, x)), sig = x => 1 / (1 + Math.exp(-x)), pickOf = (rng, a) => a[Math.floor(rng() * a.length)];
  const by = (s, id) => s.team.find(m => m.id === id), pair = (a, b) => [a, b].sort().join('-');
  const ab = (m, k) => m.base[k];
  const overall = m => Object.values(m.base).reduce((a, b) => a + b, 0) / 7;
  const trustWord = v => v >= 80 ? '固い' : v >= 62 ? '厚い' : v >= 45 ? 'できてきた' : v >= 28 ? 'まだ薄い' : 'ほとんどない';
  const step = v => Math.floor(v / 10); // 文字の段（10ごと）
  const month = t => (3 + (t >> 1)) % 12 + 1, bond = (s, a, b) => s.bond[pair(a, b)] ?? 20;

  /* ---------- 必殺と特性（中身は skills.js） ---------- m.style=目覚めた必殺（null ならまだ） m.big=走った部の大会の数 m.tr=付いている特性 m.kn=覚えかけの特性のコツの数（3つで覚える） m.luck=ひらめきの見込み m.slip=同じ失敗の回数 m.over=赤い特性を乗りこえた回数 m.broke=壁をこえた力 */
  const kindOf = (s, m) => K.MAY[m.id] ? m.id : s.folk[m.id].type, may = (s, m) => K.MAY[kindOf(s, m)], styleOf = m => K.SPELL[m.style], wakeBy = (s, m) => K.WAKE[kindOf(s, m)];
  /* いま目覚めたら、どちらになるか。その必殺に向く練習をした日数で決まる */
  const nextSpell = (s, m) => { const n = k => K.SPELL[k].do.reduce((a, x) => a + (m.did?.[x] || 0), 0) / K.SPELL[k].do.length, [a, b] = may(s, m); return n(b) > n(a) ? b : a; };
  /* 目覚める準備。まだのものを文にして返す（空なら準備ができている） */
  const WAKES = { ab: 70, trust: 60, big: 2 }, lacks = m => [...(T.PEOPLE[m.id].gift.some(k => ab(m, k) >= WAKES.ab) ? [] : ['得意な力' + '（' + T.PEOPLE[m.id].gift.map(k => AB[k]).join('・') + '）' + 'をBに']), ...(m.trust >= WAKES.trust ? [] : ['信頼を60に（いま' + Math.floor(m.trust) + '）']), ...((m.big || 0) >= WAKES.big ? [] : ['大きな大会をあと' + (WAKES.big - (m.big || 0)) + '回'])];
  const perks = m => m.tr.map(k => K.TRAIT[k]), has = (m, k) => m.tr.includes(k), redOf = m => m.tr.find(k => K.RED[k]), goldOf = m => m.tr.find(k => K.GOLD[k]), upOf = k => Object.keys(K.GOLD).find(g => K.GOLD[g].of === k);
  const owns = (m, k) => has(m, k) || m.tr.some(g => K.GOLD[g]?.of === k); // 青 k を覚えたことがある（金になったものも入れる）
  /* コツ k の行き先。まだなら青、覚えていれば金（ひらめきの金と、金を持つ人には無い）。もう要らなければ null */
  const aimOf = (m, k) => { if (!owns(m, k)) return k; const g = upOf(k); return g && !goldOf(m) && K.GOLD[g].way !== 'flash' && (m.kn[g] || 0) < 3 ? g : null; };
  /* 特性が付く。青はペアの赤を消し、金はもとの青と入れ替わる */
  function gain(s, id, k) { const m = by(s, id), t = K.TRAIT[k]; m.tr = [...m.tr.filter(x => K.RED[x]?.of !== k && !(K.GOLD[k] && x === t.of)), k]; delete m.kn[k]; m.over = 0; s.log.push({ t: s.t, x: T.PEOPLE[id].call + (K.RED[k] ? 'に、赤い特性「' : 'が、' + (K.GOLD[k] ? '金の' : '') + '特性「') + t.n + (K.RED[k] ? '」が付いた' : '」を覚えた'), big: K.GOLD[k] ? 1 : 0 }); }
  /* コツを n つ。返すのは { id, k=進んだ特性, n=いまの数, done=覚えた } */
  function tip(s, id, k, n = 1) { const m = by(s, id), x = aimOf(m, k); if (!x) return null; const v = m.kn[x] = Math.min(3, (m.kn[x] || 0) + n), done = v > 2 && K.GOLD[x]?.way !== 'trial'; if (done) gain(s, id, x); return { id, k: x, n: v, done }; }
  const shown = m => perks(m).some(p => p.hide) ? m.fatigue * .6 : m.fatigue; // 画面に出す疲れ
  /* 力の上限。得意は高く、苦手は低い。人ごとに少しちがう */
  const caps = (P, rng, plus = 0) => Object.fromEntries(Object.keys(AB).map(k => [k, Math.round(clamp((P.gift.includes(k) ? 94 : P.weak === k ? 60 : 77) + plus + (rng() - .5) * 12, 50, 99))])), walls = m => m.broke ? [] : Object.keys(AB).filter(k => m.base[k] >= m.cap[k] && m.cap[k] < 99);
  const mate = o => ({ style: null, big: 0, kn: {}, luck: {}, slip: {}, over: 0, broke: null, eager: 0, fatigue: 10, hurt: 0, did: {}, menu: AIM[o.aim].plan[0], out: 0, rec: [], from: { ...o.base }, ...o }); // from=4月の力（伸びを見せる） rec=出た大会
  /* 伸びやすさ m.sp。毎回ちがう1人が天才（STAR）、1人は伸び悩む。力も少しずつ、毎回ちがう。監督には、1か月たつまで分からない */
  const STAR = 1.8; function deal8(s, rng) { const l = mix(rng, s.team.filter(m => m.id !== 'ace')); s.team.forEach(m => { const d = (rng() - .5) * 8; m.sp = .8 + rng() * .45; for (const k in m.base) m.base[k] = clamp(Math.round(m.base[k] + d + (rng() - .5) * 4), 20, 62); m.from = { ...m.base }; }); l[0].sp = STAR; l[1].sp = .55; for (const k in l[0].cap) l[0].cap[k] = Math.min(99, l[0].cap[k] + 10); return s; }
  const pace = m => m.sp >= 1.6 ? '天才' : m.sp >= 1.05 ? '早い' : m.sp >= .75 ? 'ふつう' : 'おそい';
  function newGame(name, spec, rng = () => .5) {
    return deal8({ name, spec, y: 1, ch: 0, folk: {}, past: [], t: 0, fame: 10, team: T.TEAM.map(m => mate({ ...m, base: { ...m.base }, tr: [...T.PEOPLE[m.id].tr], cap: caps(T.PEOPLE[m.id], rng) })), left: [], bond: { 'ace-iguchi': 55, 'asahina-kijima': 30 }, cards: [], power: 'mid', results: [], log: [{ t: -1, x: '選手を引退し、母校の監督になる' }], f: {}, tool: {}, clips: [], done: [], ways: { pref: 'own', nat: 'own', rookie: 'own', spring: 'own' }, vs: {}, capt: 'ace', talk: {}, hand: [], road: [], day: null, pair: null, p: 0, set: 0, fork: {}, host: {}, hall: [], tip: 0 }, rng);
  }

  /* ---------- 8人の話 ---------- 止まった日に、本人から話しかけてくる（stopOf）。半月に1人まで。1人3回で、信頼が上がるほど先の話が聞ける。3回目の選び方で特性が付く */
  const hearOf = m => T.PEOPLE[m.id].hear + perks(m).reduce((a, p) => a + (p.hear || 0), 0), TRUSTS = [0, 36, 46];
  const talkers = s => s.told === s.t ? [] : s.team.filter(m => { const n = s.talk[m.id] || 0; return n < T.TALK[m.id].steps.length && m.trust >= TRUSTS[n]; });
  function talk(s, id, o) {
    const m = by(s, id), n = s.talk[id] || 0; (s.said ||= {})[id + n] = [T.TALK[id].steps[n].opts.indexOf(o), s.t]; s.talk[id] = n + 1; s.told = s.t; apply(s, o.fx || {}, id); if (!o.get) return null;
    m.got = o.get; s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'の話を、最後まで聞いた', big: 1 }); return tip(s, id, T.TALK[id].get[o.get], 3);
  }
  /* 卒業の日。引退まで残った3年生と、渡された後輩 */
  const grads = s => Object.keys(T.GRAD).filter(id => s.left.some(x => x.id === id && x.why === '引退' && x.y === s.y));
  function give(s, from, to) { for (const b in T.GRAD[from].x) grow1(by(s, to), b, T.GRAD[from].x[b]); s.log.push({ t: 23, x: T.PEOPLE[from].call + 'の' + T.GRAD[from].item + 'を、' + T.PEOPLE[to].call + 'に渡した' }); }
  const full = (m, k) => k in m.cap && m.base[k] >= m.cap[k]; // 上限に届いた力。大会で壁をこえるまで、練習しても伸びない
  const grow1 = (m, b, n) => { m.base[b] = clamp(m.base[b] + n, 0, m.cap[b]); };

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
  const CAMPS = { 7: 'summer', 17: 'winter' }, campAt = s => CAMPS[s.t], CK = { climb: 'climb', flat: 'wind', sprint: 'quick', stam: 'eco', rec: 'back', tech: 'down', read: 'nose' }; // CK=合宿の練習でつかむコツ
  function campHand(s, picks, rng) {
    const all = mix(rng, Object.keys(CK)), last = picks.at(-1), l = last && last !== 'rest' ? [last, ...all.filter(k => k !== last)] : all, on = mix(rng, s.team.filter(m => !m.hurt)).map(m => m.id);
    return [...l.slice(0, 3), 'rest'].map((k, i) => ({ k, two: on.length < 2 ? [] : [on[i * 2 % on.length], on[(i * 2 + 1) % on.length]] }));
  }
  function campDay(s, c) {
    for (const m of s.team) if (!m.hurt) { if (c.k === 'rest') { m.fatigue = clamp(m.fatigue - 14); lift(m, 'mood', 6); } else { for (const b in MENU[c.k].w) grow1(m, b, MENU[c.k].w[b] * .7 * clamp((104 - m.base[b]) / 62, .15, 1.15)); m.fatigue = clamp(m.fatigue + 6); } }
    if (c.two[1] && c.two[0] !== c.two[1]) near(s, ...c.two, 12);
  }
  /* いまの選び方で、最後に何が付くか。同じ練習が2日なら1人、3日なら2人がコツを2つ */
  function campEnd(s, picks) {
    const n = k => picks.filter(x => x === k).length, k = Object.keys(CK).reduce((a, k) => n(k) > n(a) ? k : a), K1 = CK[k];
    if (n(k) > 1) return { k: K1, ids: s.team.filter(m => !m.hurt && aimOf(m, K1)).sort((a, b) => !owns(b, K1) - !owns(a, K1) || K.BLUE[K1].aim.includes(b.aim) - K.BLUE[K1].aim.includes(a.aim) || b.trust - a.trust).slice(0, n(k) - 1).map(m => m.id) };
    return { ids: [], all: picks.length > 2 && !n('rest') };
  }
  function campOver(s, picks) { const e = campEnd(s, picks); e.tips = e.ids.map(id => tip(s, id, e.k, 2)); if (e.all) s.team.forEach((a, i) => s.team.slice(i + 1).forEach(b => near(s, a.id, b.id, 7))); return e; }

  /* ---------- 裏の峠の記録板 ---------- 夏の5人の力を毎年残し（s.hall）、3月にいまの部員が5つの区間で挑む。3つ勝てばその代を越える */
  const HILL = ['climb', 'flat', 'sprint', 'tech', 'stam'];
  function holders(h) { let l = [...h.five]; return HILL.map(k => { const x = l.reduce((a, x) => !a || x.ab[k] > a.ab[k] ? x : a, null); l = l.filter(y => y !== x); return { k, id: x?.id, v: x ? x.ab[k] : 30 }; }); }
  const power5 = h => h.five.reduce((a, x) => a + Object.values(x.ab).reduce((p, v) => p + v, 0) / 7, 0) / h.five.length, beatOdds = (s, x, id) => id && by(s, id) ? clamp(sig((ab(by(s, id), x.k) - x.v) / 3), .03, .97) : 0;
  /* すすめの割り当て。見込みの合計がいちばん大きい並び */
  function hillPlan(s, h) { const X = holders(h); let top = -1, out = []; (function go(i, l, sum) { if (i > 4) { if (sum > top) { top = sum; out = l; } return; } const free = s.team.filter(m => !l.includes(m.id)); if (!free.length) return go(i + 1, [...l, null], sum); for (const m of free) go(i + 1, [...l, m.id], sum + beatOdds(s, X[i], m.id)); })(0, [], 0); return out; }
  function hillRun(s, h, line, rng) {
    const l = holders(h).map((x, i) => ({ ...x, by: line[i], ok: rng() < beatOdds(s, x, line[i]) })), n = l.filter(x => x.ok).length, won = n > 2;
    for (const x of l) { const m = x.by && by(s, x.by); if (m) grow1(m, x.k, x.ok ? 2.5 : 1.5); } if (won) { if (!h.beat) renown(s, 3); h.beat ||= s.y; for (const m of s.team) lift(m, 'mood', 6); } s.log.push({ t: 23, x: '記録板の' + h.y + '年目の夏に、' + n + '勝' + (5 - n) + '敗', big: won }); return { l, n, won };
  }

  /* ---------- 学校 ---------- 評判が上がるほど、年2回の部費で買える道具が増える。道具は2段まで */
  const TIER = [[0, '無名', 1], [20, '注目の学校', 2], [38, '強豪', 2], [58, '名門', 3], [80, '全国の名門', 3]], tier = s => TIER.findLastIndex(x => s.fame >= x[0]), FUND = [6, 14], hands = s => [3, 4, 4, 5, 5][tier(s)]; // [評判, 呼び名, 1回に買える数] FUND=部費が届く月の初め（7月・11月） hands=日程の手札の枚数
  const TOOL = { wheel: { name: '重い車輪', t: ['個人練習の伸び +5%', '個人練習の伸び +10%'] }, bed: { name: 'マッサージ台', t: ['疲れが1割早く抜ける', '疲れが2割早く抜ける'] }, cam: { name: '下見のカメラ', t: ['大会の道が4区間分かり、脚も減りにくい', '大会の道が5区間分かり、脚も減りにくい'] }, roller: { name: 'ローラー台', t: ['雨の日の落ち込みが半分', '雨の日も、外の練習が落ちない'] } };
  const lv = (s, k) => s.tool[k] || 0, sale = s => Object.keys(TOOL).filter(k => lv(s, k) < 2), funds = s => FUND.includes(s.t) && !s.set && s.paid !== s.t ? Math.min(TIER[tier(s)][2], sale(s).length) : 0;
  function buy(s, l) { for (const k of l) { s.tool[k] = lv(s, k) + 1; s.log.push({ t: s.t, x: '部費で「' + TOOL[k].name + '」を' + (s.tool[k] > 1 ? 'もう1段よくした' : '入れた') }); } s.paid = s.t; }

  /* ---------- 新入生と、年度の変わり目 ---------- s.y=監督何年目 s.ch=今年の目標（folk.js の CHAPTER） s.folk=2年目から来た人 s.past=終えた年 */
  const FULL = 8, SCOUT = 16, intake = (s, rng) => 3 + (rng() < .4 + tier(s) * .08) + (rng() < .12 + tier(s) * .06), least = (rng, all, used) => { const n = x => used.filter(y => y === x).length, lo = Math.min(...all.map(n)); return pickOf(rng, all.filter(x => n(x) === lo)); }, // FULL=大会で走る人数。入部は1学年3〜5人。性格は9つなので、足りない時は少ないものから重ねる
   load = s => { T.enroll(s.folk, K.SAY); for (const m of s.team) m.sp ??= 1; /* 伸びやすさが無かった頃の記録 */ return s; }; // FULL=4月の部員の数 SCOUT=中学生に声をかける月（12月）の初め
  const goalOf = s => T.CHAPTER[s.ch], room = () => 3, calls = s => Math.min([2, 2, 3, 3, 3][tier(s)], room(s));
  const fresh = (rng, all, used) => { const l = all.filter(x => !used.includes(x)); return pickOf(rng, l.length ? l : all); };
  /* 中学生1人。q=0並 1良い 2すごい。顔と性格は、入ってくる時に決まる */
  function kid(s, rng, q, used, faces) { // faces=もう使っている顔
    const type = pickOf(rng, Object.keys(T.TYPE)), call = fresh(rng, T.SEI, used); const face = least(rng, T.FACES, faces); used.push(call); faces.push(face); return { face, call, name: call + ' ' + pickOf(rng, T.MEI), type, tr: Math.floor(rng() * T.TYPE[type].tr.length), red: rng() < .45 ? pickOf(rng, Object.keys(K.RED).filter(k => !T.TYPE[type].tr.includes(K.RED[k].of))) : null, q, town: pickOf(rng, T.TOWNS), lv: 36 + tier(s) * 2 + q * 5 + rng() * 6 - 3 };
  }
  const facesOf = s => [...Object.values(s.folk), ...s.team.map(m => s.folk[m.id])].flatMap(f => f?.face || []); // これまでに入った人の顔。まだ出ていない顔から使い、いま部にいる人は2回数えて後回しにする
  /* 性格は、しばらく部にいなかったものから選ぶ（同じ話を続けて見ないように） */
  const natOf = (s, rng, used) => { if (Object.keys(T.NATURE).every(n => used.includes(n))) return least(rng, Object.keys(T.NATURE), used); const last = n => Math.max(0, ...Object.values(s.folk).filter(f => f.nat === n).map(f => f.y)), l = Object.keys(T.NATURE).filter(n => !used.includes(n)); return pickOf(rng, l.sort((a, b) => last(a) - last(b)).slice(0, 4)); };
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
      const on = s.team.map(m => s.folk[m.id]).filter(Boolean), id = 'y' + y + 'abcdefgh'[out.came.length + out.own.length], f = { call: c.call, name: c.name, type: c.type, tr: c.tr, red: c.red, nat: c.nat || natOf(s, rng, on.map(f => f.nat)), face: on.some(f => f.face === c.face) ? least(rng, T.FACES, on.map(f => f.face)) : c.face, town: c.town, y }, Y = T.TYPE[c.type];
      s.folk[id] = f; const told = s.done.filter(d => d.startsWith('n-' + f.nat)); if (told.length > 3) s.done = s.done.filter(d => !told.includes(d)); const aim = c.type;
      s.team.push(mate({ id, grade: 1, base: Object.fromEntries(Object.keys(AB).map((b, i) => [b, clamp(c.lv + Y.a[i] + rng() * 6 - 3, 15, 80)])), cap: caps(Y, rng, (c.q || 0) * 4), tr: f.red ? [Y.tr[f.tr], f.red] : [Y.tr[f.tr]], trust: c.by ? 44 : 34, mood: 62, aim })); { const m = s.team.at(-1); m.sp = rng() < .12 ? STAR : .6 + rng() * .65; if (m.sp === STAR) for (const k in m.cap) m.cap[k] = Math.min(99, m.cap[k] + 10); } /* 新入生は、およそ8人に1人が天才 */ if (c.by && by(s, c.by)) s.bond[pair(id, c.by)] = 45; list.push(id);
    };
    for (const m of s.team) Object.assign(m, { grade: m.grade + 1, fatigue: 10, hurt: 0, off: 0, ache: 0, out: 0, eager: 0, fell: 0, sat: 0, row: 0, last: null, did: {}, slip: {}, from: { ...m.base }, mood: m.mood + (60 - m.mood) * .5 });
    Object.assign(s, { t: 0, p: 0, set: 0, skip: 0, day: null, cards: [], hand: [], road: [], fork: {}, host: {}, drillAt: null, hw: null, results: [], power: 'mid', log: [{ t: -1, x: '監督' + y + '年目が始まる' }], f: { woke: s.f.woke } }); if (s.pair && !s.pair.every(id => by(s, id))) s.pair = null; if (!by(s, s.capt)) s.capt = s.team.reduce((a, m) => m.grade > a.grade || (m.grade === a.grade && m.trust > a.trust) ? m : a, s.team[0])?.id;
    for (const k in s.said || {}) s.said[k][1] = -1; s.done = s.done.filter(id => !id.startsWith('quit-') && !T.SMALL.some(e => e.id === id && !e.need)); // 部員に結びつかない小さな話は、毎年また起きる
    const seats = intake(s, rng); for (const c of s.asked || []) if (rng() < c.p && out.came.length < seats) put(c, out.came); else out.not.push(c.call);
    const names = [...calledSo(s), ...out.not]; while (out.came.length + out.own.length < seats) put(kid(s, rng, rng() < .15 + tier(s) * .05 ? 1 : 0, names, facesOf(s)), out.own); s.asked = null; s.ways = s.plan || waysOf(s, rng); s.plan = null; s.ord = mix(rng, R.RACES.rec.foes.map(f => f[0]).slice(0, 6)).concat(mix(rng, R.RACES.rec.foes.map(f => f[0]).slice(6))); load(s); return out;
  }

  /* 評判は、高いほど上がりにくい */
  const renown = (s, n) => { s.fame = clamp(s.fame + (n > 0 ? n * clamp((110 - s.fame) / 95, .1, 1) : n)); };

  /* ---------- 練習 ---------- */
  /* その個人練習が、続けて何か月目か（3で打ち止め）。決めたあと（s.set）は m.row がその月の数 */
  const held = (s, m, k) => k === 'rest' ? 0 : m.last === k && m.row ? Math.min(3, m.row + (s.set ? 0 : 1)) : 1;
  /* 半月ぶんの伸び。team=チーム練習のぶん（全員で同じことをする。仲間の数と2人組は個人練習だけに効く） */
  function gainOf(s, m, k, power, mates, duo, team) {
    const P = T.PEOPLE[m.id], M = MENU[k], gain = {}, q = 4 * (m.sp || 1) * (team ? TEAMK : (1 - TEAMK) * (1 + .05 * lv(s, 'wheel')) * HOLD[held(s, m, k)] * (duo ? DUOK : 1) * (1 + .06 * Math.min(3, mates))) * dayRate(s, k, team) * POWER[power].gain * (.85 + m.mood * .003) * (SPEC[s.spec].menu.includes(k) ? 1.2 : 1) * (m.fatigue > 65 ? .65 : 1) * (P.late && s.y === 1 && s.t >= P.late ? 1.5 : 1) * (m.eager ? 1.35 : 1);
    for (const b in M.w) gain[b] = q * M.w[b] * (P.gift.includes(b) ? 1.4 : P.weak === b ? .6 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15); return gain;
  }
  /* n 日たったあとの疲れ。疲れるほど抜けも速いので、強さごとに決まった所で落ち着く */
  function tired(s, m, k, team, power, n, f = m.fatigue) {
    if (k === 'rest') return clamp(f - 34 * n / 3); const x = POWER[power].tire * ((1 - TEAMK) * MENU[k].tire + TEAMK * (team ? MENU[team].tire : 1)) * perks(m).reduce((a, p) => a * (p.tire || 1), 1);
    for (let i = 0; i < n; i++) f += (x - REST * (1 + .1 * lv(s, 'bed')) * (1 + (m.base.rec - 45) * .006) * f) / 3; return clamp(f);
  }
  const danger = (m, f) => f > 58 ? clamp((f - 58) * .011, .02, .4) * (T.PEOPLE[m.id].frail ? 1.5 : 1) * (perks(m).some(p => p.safe) ? .4 : 1) : 0; // 半月あたりの、痛めかける見込み
  /* この個人練習を1か月続けたときの見込み（伸びは半月ぶん）。mates は同じ練習をする人数（本人を除く） */
  function outlook(s, m, k, power, mates = 0, duo = false) {
    if (k === 'rest' || m.hurt) return { gain: {}, after: tired(s, m, 'rest', null, power, 6), risk: 0 };
    const after = tired(s, m, k, null, power, 6); return { gain: gainOf(s, m, k, power, mates, duo, false), after, risk: danger(m, after) };
  }
  /* ---------- 日程の札 ---------- */
  /* 止まった日（s.day）による、この練習の伸び */
  function dayRate(s, k, team) { if (!s.day) return 1; const d = DAY[s.day.d]; return (team ? s.day.own || d.own || 1 : 1) * (d.gain ?? 1) * (d.in ? (INSIDE.includes(k) ? d.in : d.out + (1 - d.out) * lv(s, 'roller') / 2 * (s.day.d === 'rain')) : 1); }
  const raceDay = t => CAL.some(c => c[0] === t);
  /* 休み明けと夏休みの月には、テストが無い。道の半月ぶん。d=[3日] h=[その日に立っている卒業生]（半月の終わりには立たない）。kind 1=山の道（良い日も悪い日も多い） 2=川の道（静か） */
  function lane(s, t, kind, rng) {
    const c = CAL.find(c => c[0] >= t), near = c && c[0] - t < 2 && R.RACES[c[1]].big, red = () => pickOf(rng, ['crash', 'crash', 'fight', 'flu', 'rain', ...([4, 8, 1].includes(month(t)) ? [] : ['exam'])]), l = [near && rng() < .6 ? 'scout' : pickOf(rng, ['camp', 'coach', 'bath', 'gift', 'spark']), kind === 2 ? '' : red(), rng() < [.5, 1, .15][kind] ? pickOf(rng, ['dare', 'dare', 'spark']) : kind || rng() < .5 ? '' : red()], d = [], h = [], n = raceDay(t) ? 2 : 3, old = alumni(s);
    if (n < 3) l.splice(rng() < .5 ? 0 : 2, 1); while (l.length) d.push(l.splice(Math.floor(rng() * l.length), 1)[0]); if (t % 2 && !DAY[d[2]]?.good && d[2]) { const i = d.findIndex(x => !x || DAY[x].good); if (i >= 0) [d[i], d[2]] = [d[2], d[i]]; } /* 月の終わりは必ず止まるので、悪い日を置かない */ if (n < 3) d.push(''); if (s.drillAt.includes(t)) { const i = Math.floor(rng() * n); d[d[i] === 'scout' ? (i + 1) % n : i] = 'drill'; }
    if (old.length) { if (d[2] === 'coach') [d[0], d[2]] = [d[2], d[0]]; if (!d.includes('coach') && rng() < Math.min(.8, .2 + old.length * .06)) { const i = [0, 1].find(i => !d[i]); if (i !== undefined) d[i] = 'coach'; } const i = d.indexOf('coach'); if (i >= 0) h[i] = pickOf(rng, old).id; }
    return { d, h };
  }
  /* 道 s.road[半月]=[3日]（大会は、その半月の3日目）、分かれ道 s.fork[半月]=[山の道, 川の道]、手札 s.hand=[{ n=進む日数 k=チーム練習 }] を用意する */
  function deal(s, rng) {
    s.day = null; s.drillAt ??= [2, 6, 10, 17].map(t => t + Math.floor(rng() * 3)); // 特訓は1年に4回
    for (let t = s.t - s.t % 2; t < s.t - s.t % 2 + 2; t++) if (!s.road[t]) {
      const two = !raceDay(t) && (s.y > 1 || t > 1) && rng() < .5; if (two) s.fork[t] = [lane(s, t, 1, rng), lane(s, t, 2, rng)]; const x = two ? s.fork[t][0] : lane(s, t, 0, rng); s.road[t] = x.d; s.host[t] = x.h; // 最初の月は、分かれ道を出さない
    }
    s.hand = s.hand.filter(c => by(s, c.who) && work(by(s, c.who)) !== 'rest' && by(s, c.who).cap[c.k] - by(s, c.who).base[c.k] > .5); /* 休む子は、札の主役にならない */ while (s.hand.length < hands(s)) { const n = 1 + Math.floor(rng() * 3), on = s.team.filter(m => work(m) !== 'rest'), l = on.filter(m => !s.hand.some(c => c.who === m.id)), m = pickOf(rng, l.length ? l : on.length ? on : s.team), up = l => l.filter(k => !s.hand.some(c => c.k === k) && m.cap[k] - m.base[k] > 2), ks = [AIM[m.aim].plan, Object.keys(AB)].map(up).find(l => l.length) || []; /* 限界に届いた力は、札にしない */ s.hand.push({ n: s.hand.filter(c => c.n === n).length > 1 ? n % 3 + 1 : n, k: pickOf(rng, ks.length ? ks : AIM[m.aim].plan), who: m.id }); }
  }
  /* まだ選んでいない、今月の次の分かれ道（半月の番号） */
  const forkAt = s => { const t = s.t - s.t % 2; return s.p < 1 && s.fork[t] ? t : s.p < 4 && s.fork[t + 1] ? t + 1 : null; };
  /* 札 c で止まる所。大会の日と月の終わりは、通り過ぎない。w=分かれ道で行くほう */
  function land(s, c, w = 0) { const t = s.t - s.t % 2, to = Math.min(s.p + c.n, s.p < 3 && raceDay(t) ? 3 : 6), u = t + (to > 3 ? 1 : 0), i = (to - 1) % 3, x = s.fork[u]?.[w]; return { to, u, n: to - s.p, d: x ? x.d[i] : s.road[u][i], who: x ? x.h[i] : s.host[u][i], race: to % 3 === 0 && raceDay(u) }; }
  /* 札を使う。止まった日のことが起きる。v=札の番号（川の道へ行くなら+10） */
  function play(s, v) {
    const i = v % 10, w = v > 9 ? 1 : 0, c = s.hand[i], { to, u, n, d, who } = land(s, c, w), D = DAY[d], x = s.fork[u]?.[w], z = peek(s, c, w); /* zは進む前に数える。進んだあとだと、別の日の数字になる */ if (x) { s.road[u] = x.d; s.host[u] = x.h; delete s.fork[u]; } s.hand.splice(i, 1); s.p = to; s.day = { n, k: c.k, d, lead: c.who, ...z }; if (who) meet(s, s.left.find(x => x.id === who));
    for (const m of s.team) { if (D.rest) m.fatigue = clamp(m.fatigue - D.rest); if (D.mood) lift(m, 'mood', D.mood); } if (d === 'scout') s.f.scout = 1; return s.day;
  }
  /* 特訓：3人が、別々のコツに挑むと名乗り出る。赤い特性のある子は、それを直すこともある（必ず直る。消えるだけ） */
  function drills(s, rng, plus = 0) {
    const l = s.team.filter(m => !m.hurt), out = [];
    while (out.length < 3 && l.length) {
      const m = l.splice(Math.floor(rng() * l.length), 1)[0]; if (redOf(m) && rng() < .4) { out.push({ id: m.id, cure: redOf(m), p: 1 }); continue; }
      const free = Object.keys(K.BLUE).filter(k => aimOf(m, k) && !out.some(o => o.k === k)), hot = free.filter(k => m.kn[aimOf(m, k)]), own = free.filter(k => K.BLUE[k].aim.includes(m.aim)); if (!free.length) continue; const k = pickOf(rng, hot.length && rng() < .6 ? hot : own.length ? own : free), a = K.BLUE[k].up.reduce((x, b) => x + m.base[b], 0) / 2;
      out.push({ id: m.id, k, to: aimOf(m, k), p: Math.min(1, clamp(.5 + (a - 45) * .012 + (m.mood - 50) * .003, .25, .9) + plus) });
    }
    return out;
  }
  /* できればコツ2つ、失敗でも1つ。力も少し伸びる。疲れるが、けがはしない */
  function drill(s, o, rng) {
    const m = by(s, o.id), ok = rng() < o.p; m.fatigue = clamp(m.fatigue + (ok ? 8 : 12)); lift(m, 'trust', 3); if (o.cure) { m.tr = m.tr.filter(x => x !== o.cure); m.over = 0; lift(m, 'mood', 8); return { ok: true }; }
    for (const b of K.BLUE[o.k].up) grow1(m, b, ok ? 2.5 : 1.5); if (ok) lift(m, 'mood', 8); return { ok, tip: tip(s, o.id, o.k, ok ? 2 : 1) };
  }
  /* 続けて進めるときの札 */
  /* 札には、主役の部員が1人いる（c.who）。進んだ日数ぶん、主役がその練習で大きく伸び、止まった日の運命も主役に起きる */
  const LEADK = 5, BIG = 16, WIDE = .3, spread = (m, k, n) => { for (const x in m.base) if (x !== k) grow1(m, x, n * WIDE); grow1(m, k, n); }, dareP = m => clamp(.86 - m.fatigue * .008 + (m.mood - 50) * .004, .15, .95), fallP = m => clamp(.25 + m.fatigue * .012, .2, .9);
  const boost = (s, m, k, n) => n * Math.max(.6, m.sp || 1) * clamp((108 - m.base[k]) / 55, .3, 1.1), leadUp = (s, c, n, d) => { const m = by(s, c.who); return m && !m.hurt ? boost(s, m, c.k, LEADK * n * (DAY[d].own ?? DAY[d].gain ?? 1)) : 0; };
  /* 札を選ぶ前に見せる数字。使う時も、この数字のまま決める。up=主役の伸び big=大きく伸びる日のぶん p=挑戦の成功か、落車のけがの見込み late=けがをすると県予選に間に合わない */
  function peek(s, c, w = 0) {
    const m = by(s, c.who), at = land(s, c, w), d = at.d, room = m ? m.cap[c.k] - m.base[c.k] : 0; if (!m || m.hurt) return { up: 0 }; const up = Math.min(room, leadUp(s, c, at.n, d));
    return { up, big: d === 'spark' || d === 'dare' ? Math.min(room - up, boost(s, m, c.k, BIG * (d === 'dare' ? 1.6 : 1))) : 0, p: d === 'dare' ? dareP(m) : d === 'crash' ? fallP(m) : 0, late: at.u < 6 && 6 - at.u - (at.to % 3 === 0) < OUT };
  }
  const OUT = 3; // けがで休む半月の数
  /* 札で進んだあとに1度だけ。from→mid=主役の伸び、mid→to=止まった日の大きな伸び。返すのは、画面に出すもの */
  function fate(s, rng) {
    const d = s.day.d, c = { n: s.day.n, k: s.day.k, who: s.day.lead }, m = by(s, c.who); if (!m || m.hurt || s.day.big === undefined) return null; /* 札を使った時にけがだった子には、何も起きない */ const a = m.base[c.k], on = s.team.filter(x => !x.hurt), { up, big, p, late } = s.day, out = { d, id: m.id, k: c.k, from: a, p, late };
    const hurt = () => { out.hurt = 1; m.hurt = OUT; m.ache = 0; s.cards = s.cards.filter(x => x.id !== m.id); lift(m, 'mood', -10); s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'がけがをした' }); };
    spread(m, c.k, up); out.mid = m.base[c.k];
    if (d === 'spark') { spread(m, c.k, big); lift(m, 'mood', 10); out.ok = true; }
    if (d === 'dare') { out.ok = rng() < p; if (out.ok) { spread(m, c.k, big); lift(m, 'mood', 12); lift(m, 'trust', 6); } else hurt(); }
    if (d === 'crash') { out.ok = rng() >= p; if (out.ok) lift(m, 'mood', -8); else hurt(); }
    if (d === 'fight') { const o = pickOf(rng, on.filter(x => x !== m)); if (o) { out.with = o.id; near(s, m.id, o.id, -25); } for (const x of on) lift(x, 'mood', x === m || x === o ? -26 : -9); }
    if (d === 'flu') for (const x of on) x.fatigue = clamp(x.fatigue + (x === m ? 40 : 15));
    out.to = m.base[c.k]; return out;
  }
  const near2 = s => { const c = CAL.find(c => c[0] >= s.t && R.RACES[c[1]].big); return c ? raceAt(c[0], s) : 'pref'; };
  const autoCard = s => { const ace = lineup(s, near2(s)).ace, V = { spark: 14, drill: 5, scout: s.f.scout ? 0 : 5, coach: 3, camp: 3, gift: 2, bath: 2, rain: -1, exam: -2, fight: -8, flu: -7 }, v = (c, w) => { const at = land(s, c, w), d = at.d, m = by(s, c.who), k = m ? (c.who === ace ? 2 : 1) * (m.sp > 1.6 ? 1.5 : 1) : 0; if (!m) return -99; return leadUp(s, c, at.n, d) * k + (d === 'dare' ? (dareP(m) * 20 - (1 - dareP(m)) * 45) * k : d === 'crash' ? -fallP(m) * 35 * k : d === 'spark' ? 13 * k : V[d] || 0); }, l = s.hand.flatMap((c, i) => [[i, v(c, 0)], ...(s.fork[land(s, c).u] ? [[i + 10, v(c, 1)]] : [])]); return l.reduce((a, x) => x[1] > a[1] ? x : a)[0]; };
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
      else { const f = l => l.filter(k => k !== 'rest' && k !== (m.menu === 'rest' ? m.prev : m.menu)), ask = f(P.likes).filter(k => !full(m, k)); add({ id: m.id, type: 'ask', k: pickOf(rng, ask.length ? ask : f(ran(P, m))) }); } // いまと違う練習を言い出す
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
    const { n, k: team } = s.day, f = n / 3, power = s.power, out = { up: [], wall: [], same: {}, star: s.lead }, best = m => Object.keys(AB).reduce((a, k) => ab(m, k) > ab(m, a) ? k : a), was = {}; s.lead = null;
    /* 結果の主役は1人。p が大きいほど先 */
    const star = (p, id, type, x) => { if (!out.star || p > out.star.p) out.star = { p, id, type, ...x }; };
    for (const m of s.team) { (out.same[work(m)] ??= []).push(m.id); was[m.id] = Object.fromEntries(Object.keys(AB).map(k => [k, ab(m, k)])); }
    const grow = (m, b, n) => { const o = Math.floor(m.base[b]), under = m.base[b] < m.cap[b]; grow1(m, b, n); if (under && walls(m).includes(b)) out.wall.push({ id: m.id, k: b }); if (Math.floor(m.base[b]) > o) out.up.push({ id: m.id, b, n: Math.floor(m.base[b]) - o }); };
    const pr = paired(s, Object.fromEntries(s.team.map(m => [m.id, work(m)]))) ? s.pair : null;
    for (const m of s.team) {
      const k = work(m), P = T.PEOPLE[m.id], f0 = m.fatigue;
      if (k === 'rest') { m.fatigue = tired(s, m, k, team, power, n); if (!m.hurt) { if (f0 > 50) lift(m, 'trust', 1.5 * f); lift(m, 'mood', (f0 > 40 ? 3 : -1) * f); } continue; }
      const a = gainOf(s, m, k, power, out.same[k].length - 1, !!pr?.includes(m.id), false), b = gainOf(s, m, team, power, 0, false, true); m.fatigue = tired(s, m, k, team, power, n);
      if (s.team.some(x => x.grade > m.grade && work(x) === k && perks(x).some(p => p.teach))) for (const x in a) a[x] *= K.BLUE.senpai.teach;
      for (const g of [a, b]) for (const x in g) grow(m, x, g[x] * f); out.up.push({ id: m.id, x: [a, b].flatMap(Object.values).reduce((p, v) => p + v * f, 0) }); // x=伸びの合計
      m.did ??= {}; m.did[k] = (m.did[k] || 0) + n; // did=この個人練習をした日数
      if (power === 'high' && f0 > 45 && rng() < .2 * f) { const x = slip(s, m, 'xrest'); if (x) out.slip = x; }
      if (m.fatigue > 72) lift(m, 'trust', -2 * f);
      const risk = danger(m, m.fatigue) * f; if (risk && rng() < risk) m.ache = 1; // 次に「痛めかけ」の札が立つ
    }
    /* 道で会った卒業生が、自分の持っていた特性のコツを1人に教える（後輩が先） */
    if (s.day.who) { const l = s.left.find(x => x.id === s.day.who).tr.map(k => K.GOLD[k]?.of || k).filter(k => K.BLUE[k]).flatMap(k => s.team.filter(m => !m.hurt && !owns(m, k)).map(m => [m, k])), low = Math.min(...l.map(x => x[0].grade)), c = l.filter(x => x[0].grade === low); if (c.length) { const [m, k] = pickOf(rng, c); out.tip = { ...tip(s, m.id, k), from: s.day.who, met: 1 }; } }
    /* 2人組で1か月練習すると、相手の特性のコツを1つつかむ（後輩が先） */
    if (pr && s.p > 5 && !out.tip) { const [a, b] = pr.map(id => by(s, id)).sort((x, y) => x.grade - y.grade), l = [[a, b], [b, a]].map(([x, y]) => y.tr.map(k => K.GOLD[k]?.of || k).filter(k => K.BLUE[k] && !owns(x, k)).map(k => [x.id, k, y.id])), c = l[0].length ? l[0] : l[1]; if (c.length) { const [id, k, from] = pickOf(rng, c); out.tip = { ...tip(s, id, k), from }; } }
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
  /* おまかせ：疲れた人と悪い札の人は休ませ、ほかは目指す役割の練習を順に回す（上限に届いた力はとばす。全部届いたら、いちばん伸びしろのある力）。良い札に応えるかは監督が決める */
  function auto(s, power = s.power) {
    const out = {}; for (const m of s.team) { const l = AIM[m.aim].plan, h = s.hw, k = h && h.id === m.id && !h.done[0] ? h.ab : [0, 1, 2, 3].map(i => l[((s.t >> 1) + s.team.indexOf(m) + i) % 4]).find(k => !full(m, k)) || Object.keys(AB).reduce((a, k) => m.cap[k] - m.base[k] > m.cap[a] - m.base[a] ? k : a); out[m.id] = m.fatigue > 55 || outlook(s, m, k, power).risk > .1 ? 'rest' : k; }
    return answer(s, together(s, out, s.hw && !s.hw.done[0] ? s.hw.id : ''), s.cards.filter(c => BAD.includes(c.type)));
  }
  /* 「大会まで続ける」：割り当てはそのまま。けがが近い人は休ませ、上限に届いた人と3か月目になる人（続けすぎ）は、おまかせの練習に替える */
  const same = s => answer(s, Object.fromEntries(s.team.map(m => [m.id, outlook(s, m, m.menu, s.power).risk > .1 ? 'rest' : m.menu === 'rest' || full(m, m.menu) || held(s, m, m.menu) > 2 ? auto(s)[m.id] : m.menu])), s.cards.filter(c => BAD.includes(c.type)));

  /* ---------- 出来事 ---------- */
  const able = (s, e) => (!e.need || [].concat(e.need).every(id => by(s, id))) && (!e.if || e.if(s, { by: id => by(s, id), bond: (a, b) => bond(s, a, b), low: low(s) }));
  const fit4 = (s, e) => able(s, e) && ![].concat(e.need || []).some(id => by(s, id).hurt); // けがの人は、小さな話には出ない（走る話が多い）
  const low = s => s.team.filter(m => m.mood < 22).sort((a, b) => a.mood - b.mood)[0];
  function eventOf(s, rng) {
    const e = T.MAIN.find(e => e.t === s.t && (s.y === 1 || e.need) && !s.done.includes(e.id) && able(s, e) && choices(s, e).length), l = low(s); if (e) return e;
    if (l && !s.done.includes('quit-' + l.id)) return { ...T.QUIT, id: 'quit-' + l.id, who: l.id };
    const y = s.y > 1 && yearly(s, rng); if (y) return y;
    const c = T.SMALL.filter(e => !s.done.includes(e.id) && fit4(s, e)); return c.length && rng() < .75 ? pickOf(rng, c) : null;
  }
  /* 2年目からの、毎年ある話。話す人は、その時の部員から選ぶ */
  function yearly(s, rng) {
    const of = f => { const l = s.team.filter(m => !m.hurt && f(m)); return l.length ? pickOf(rng, l) : null; }, cap = by(s, s.capt);
    if (s.t === T.CAPT.t && cap?.grade > 2) return { ...T.CAPT, lines: T.CAPT.lines[s.y % 3], id: T.CAPT.id + s.y, who: cap.id, opts: s.team.filter(m => m.grade < 3).sort((a, b) => b.grade - a.grade || b.trust - a.trust).slice(0, 3).map(m => ({ t: T.PEOPLE[m.id].call + 'に任せる', fx: { capt: m.id, t: { [m.id]: 12 }, m: { [m.id]: 6 }, x: { [m.id]: { read: 3, rec: 3 } }, all: [1, 1] }, r: T.PEOPLE[m.id].call + T.CAPT.done[s.y % 3] })) };
    const l = T.YEARLY.filter(e => e.t === s.t), e = l.length && !s.done.includes(l[s.y % l.length].id + s.y) ? l[s.y % l.length] : null, m = e && { new: () => of(m => m.grade < 2), mid: () => of(m => m.grade === 2), old: () => of(m => m.grade > 2), capt: () => cap, low: () => s.team.reduce((a, m) => !a || m.trust < a.trust ? m : a, null) }[e.who](); return m ? { ...e, id: e.id + s.y, who: m.id } : null;
  }
  /* 止まった日に、部員1人が出る短い話（1年に1度ずつ）。前に話を聞いた時の選び方を、本人が口にすることもある（ECHO）。半月の終わりは、大会か出来事があるので出さない */
  function stopOf(s, rng) {
    if (s.day.who) { const x = s.left.find(x => x.id === s.day.who), n = jobLv(s, x), J = jobOf(x), id = 'v-' + x.id + s.y, first = !s.done.includes(id); return { id, d: 'coach', bg: 'pass', who: x.id, lines: [...(first ? T.PEOPLE[x.id].visit : []), J.say[n - 1][+!first]], r: J.n + 'の' + T.PEOPLE[x.id].call + (n > 1 ? '' : '（見習い）') + '。' + J.t[n - 1] + '。' }; } // 卒業生に会った日
    if (due(s)) return null; const ok = e => !s.done.includes(e.id) && able(s, e), echo = [];
    for (const id in T.ECHO) T.ECHO[id].forEach((two, n) => { const a = s.said?.[id + n], e = a && two[a[0]]; if (e && s.t > a[1] && !(e.now && s.talk[id] > n + 1)) echo.push({ ...e, id: 'e-' + id + n, bg: 'school', who: id, need: [id, ...(e.need || [])], fx: { t: { [id]: 3 }, m: { [id]: 3 } } }); });
    const tell = talkers(s); if (tell.length && rng() < .9) { const m = pickOf(rng, tell.some(m => m.grade > 2) && rng() < .9 ? tell.filter(m => m.grade > 2) : tell), n = s.talk[m.id] || 0; return { ...T.TALK[m.id].steps[n], id: 't-' + m.id + n, who: m.id, talk: n }; }
    const mine = []; for (const m of s.team) if (!m.hurt) (T.PEOPLE[m.id].stops || []).forEach(([d, lines], i) => mine.push({ id: 'n-' + s.folk[m.id].nat + i, d, bg: 'pass', who: m.id, lines, fx: { t: { [m.id]: 4 }, m: { [m.id]: 5 } } }));
    const l = echo.filter(ok), c = [...T.STOPS, ...mine].filter(e => e.d === s.day.d && !s.done.includes(e.id) && fit4(s, e)); return l.length && (!c.length || rng() < .5) ? pickOf(rng, l) : c.length ? pickOf(rng, c) : null;
  }
  /* 選んだものの結果。hard があれば、相手の信頼がその値に届くかで分かれる */
  function settle(s, e, o) {
    if (e.talk !== undefined) return { tip: talk(s, e.who, o), r: o.r };
    const ok = sure(s, e, o), v = ok ? o : o.ng; s.done.push(e.id); apply(s, v.fx || {}, e.who); return { ok: o.hard ? ok : undefined, r: v.r };
  }
  const sure = (s, e, o) => !o.hard || (by(s, o.hard[0] === '*' ? e.who : o.hard[0])?.trust ?? 0) >= o.hard[1];
  const choices = (s, e) => e.opts.filter(o => !o.only || by(s, o.only));
  /* 選ばせるのは特別な出来事だけ：退部・転校・エースのけが・主将決めと、特性が付く話の最後。ほかは監督が自分で動く（信頼が足りずに失敗する手は選ばない） */
  const asks = e => ['knee', 'exam', 'capt', 'shusho', 'poach'].includes(e.id) || e.id.startsWith('quit-') || !!e.opts?.some(o => o.get);
  const flow = (s, e, rng) => e.opts ? pickOf(rng, choices(s, e).filter(o => sure(s, e, o))) : e;
  /* 夏の終わり。3年生がいなくなる */
  const retire = s => { s.team.filter(m => m.grade > 2).forEach(m => leave(s, m.id, '引退')); if (!by(s, s.capt) && s.team.length) s.capt = s.team.reduce((a, m) => m.trust > a.trust ? m : a).id; };
  function apply(s, fx, self) {
    const on = (d, f) => { for (const id in d || {}) { const m = by(s, id === '*' ? self : id); if (m) f(m, d[id]); } };
    on(fx.t, (m, n) => { lift(m, 'trust', n); }); on(fx.m, (m, n) => { lift(m, 'mood', n); }); on(fx.f, (m, n) => { m.fatigue = clamp(m.fatigue + n); });
    on(fx.x, (m, d) => { for (const b in d) grow1(m, b, d[b]); }); on(fx.hurt, (m, n) => { m.hurt = n; });
    if (fx.all) for (const m of s.team) { lift(m, 'trust', fx.all[0]); lift(m, 'mood', fx.all[1]); }
    for (const k in fx.b || {}) { const [a, b] = k.split('-'); near(s, a, b, fx.b[k]); }
    if (fx.rest) for (const m of s.team) m.fatigue = clamp(m.fatigue - fx.rest); if (fx.near) s.team.forEach((a, i) => s.team.slice(i + 1).forEach(b => near(s, a.id, b.id, fx.near)));
    if (fx.up) for (const m of s.team) for (const b in fx.up) grow1(m, b, fx.up[b]);
    if (fx.fame) renown(s, fx.fame); if (fx.set) Object.assign(s.f, fx.set); if (fx.capt) s.capt = fx.capt;
    if (fx.leave) leave(s, fx.leave === '*' ? self : fx.leave, '退部');
  }
  function leave(s, id, why) { const m = by(s, id); if (!m) return; s.team = s.team.filter(x => x !== m); if (s.pair?.includes(id)) s.pair = null; s.cards = s.cards.filter(c => c.id !== id && c.with !== id); s.left.push({ id, why, t: s.t, y: s.y, tr: m.tr }); s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が' + why }); }

  /* ---------- レース ---------- */
  const CAL = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  const raceAt = (t, s) => { const c = CAL.find(c => c[0] === t); return !c ? null : c[1] === 'nat' && s && !s.f.nat ? 'last' : c[1]; };
  const nextRace = s => { const c = CAL.find(c => c[0] >= s.t); return c ? { id: raceAt(c[0], s), n: c[0] - s.t, days: (c[0] - s.t) * 3 + 3 - (s.p - s.t % 2 * 3) } : null; };
  const eff = (m, k) => ab(m, k) * (1 - Math.max(0, m.fatigue - 30) / 220) + (m.mood - 50) * .05;
  /* 役目に要る力と、その重さ。エースだけは、コースで変わる */
  const needs = (s, id, k) => k === 'ace' ? (R.RACES[id].big && R.WAY[s.ways[id]].fit) || R.RACES[id].fit : SLOT[k].ab, fit = (s, id, m, k) => { const w = needs(s, id, k); return Object.keys(w).reduce((a, x) => a + w[x] * eff(m, x), 0); };
  /* いまの年の、その大会の中身。部の大会は、コースの型と相手のエースが重なる */
  function course(s, id, ways = s.ways) { const D = R.RACES[id], w = D.big && R.WAY[ways[id]]; return !w ? { id, ...D, foe: R.aceOf(id, s.y, s.t) } : { id, ...D, ...w, dif: D.dif - (D.ease?.[ways[id]] || 0), at: D.at[ways[id]], foe: R.aceOf(id, s.y, s.t) }; }
  const riders = (s, id) => { const l = s.team.filter(m => !(R.RACES[id].young && m.grade > 2)), ok = l.filter(m => !m.hurt); return ok.length ? ok : l; }; // 全員がけがなら、けがの人も走る
  /* すすめの布陣。エースから順に、残った中でいちばん合う人 */
  function lineup(s, id, ace) { let l = riders(s, id); const out = {}; for (const k in SLOT) { const m = k === 'ace' && l.find(x => x.id === ace) || l.reduce((a, x) => !a || fit(s, id, x, k) > fit(s, id, a, k) ? x : a, null); out[k] = m ? m.id : null; l = l.filter(x => x !== m); } return out; }
  /* 下見で見えた区間と、最後の勝負に、いちばん合う機材 */
  const bestGear = (s, id, pre) => { const hit = k => pre.beats.filter((b, i) => pre.known[i] && GEAR[k].ab.includes(b.ab)).length + (GEAR[k].ab.includes(course(s, id).end) ? 2.1 : 0); return Object.keys(GEAR).reduce((a, k) => hit(k) > hit(a) ? k : a); };
  /* 仲の良さは、走る順で隣どうしの2人だけが効く */
  const ORDER = Object.keys(SLOT), beside = line => { const l = ORDER.map(k => line[k]).filter(Boolean); return l.slice(1).map((b, i) => [l[i], b]); };
  const link = (s, line) => { const l = beside(line); return l.reduce((a, [x, y]) => a + bond(s, x, y), 0) / (l.length || 1); };
  /* 大会。US=自分の学校。どれも race.js の決まりで走る。小さな3つは3区間の短い形（C.led＝区間の並び） */
  const US = 'うち';
  const RISE = { rec: 18, pref: 14, nat: 13, last: 14, rookie: 7, winter: 9, spring: 6 }, CHUP = 2.8, NEED = 10, DUO = 45, SIX = 6, MID = 62; // NEED=学校の強さと、場面の力の数字の差 DUO=息が合うと呼ぶ仲 SIX=主役の学校の数 MID=race.js の中での、6校の力の平均
  /* 大会の前に決まっている、天気と6つの区間。known=分かっている区間（日程で「下見」に止まっていれば、全部と天気） walk=そのうち、自分で下見した区間（日程の下見か、カメラ） */
  const rise = (s, id) => s.y < 2 ? 0 : RISE[id] + s.ch * CHUP; // 2年目からの、ほかの学校の強さの足し
  function survey(s, id, rng) {
    const C = course(s, id), env = pickOf(rng, C.env), beats = []; for (const at of C.led) { const l = R.BEATS.filter(b => b.at.includes(at) && !beats.includes(b) && b.ab !== C.skip && (!b.env || b.env === env) && (!b.end || b.end === C.end)), like = C.like && rng() < .7 ? l.filter(b => C.like.includes(b.ab)) : []; beats.push(pickOf(rng, like.length ? like : l)); }
    const power = C.foes.map(([name, p], i) => ({ name: (id !== 'nat' && s.ord?.[i]) || name, p: p + rise(s, id) + (rng() + rng() + rng() - 1.5) * 4 })), top = power.reduce((a, f) => f.p > a.p ? f : a), home = power.find(f => f.name === C.foe.school); if (home) [top.p, home.p] = [home.p, top.p]; // 部の大会は、相手のエースがいる学校がいちばん強い
    { const l = power.map(f => f.p).sort((a, b) => b - a), n = power.map(f => f.name), six = n.slice(0, SIX); power.sort((a, b) => six.includes(b.name) - six.includes(a.name) || b.p - a.p); power.forEach((f, i) => { f.p = l[i]; }); }
    const all = !!s.f.scout || !C.big, a = Math.floor(rng() * 3), b = 3 + Math.floor(rng() * 2); let cam = lv(s, 'cam'); const map = i => i === a || i === b || i === 5, walk = beats.map((_, i) => !!s.f.scout || (!all && !map(i) && cam-- > 0)); return { env, beats, power, all, walk, known: beats.map((_, i) => all || map(i) || walk[i]) };
  }
  const suits = (r, a) => GEAR[r.gear].ab.includes(a), wear = (r, a) => suits(r, a) ? GEAR[r.gear].cut : r.env === 'rain' && GEAR[r.gear].rain || 1;
  /* 学校の、場面ごとの力。主役の6校は性格 STYLE で得意と苦手が分かれる。mid=この大会の難しさ（race.js ではこれを引いた数字で走る） */
  function field(C, power) {
    const six = power.slice(0, SIX), avg = six.reduce((a, f) => a + f.p, 0) / SIX, base = f => MID + (f.p - avg) * .45, sch = {};
    for (const f of six) { const L = R.STYLE[R.SCHOOL[f.name]]; sch[f.name] = { style: R.SCHOOL[f.name], ab: Object.fromEntries(Object.keys(AB).map(a => [a, base(f) + L[a]])), legs: 100, x: 0, men: 3 }; }
    return { mid: avg - NEED + C.dif - MID, sch, rest: power.slice(SIX).map(f => ({ n: f.name, c: base(f) })) };
  }
  const KNOW = .8; // 自分で下見した区間は、引いていない人の脚の減りがこの割合になる（引く人にも効かせると、引くだけの走りがいちばん強くなる）
  function start(s, id, line, rng, pre = survey(s, id, rng), gear = 'light', scheme = '') {
    const C = course(s, id), r = { id, line, gear, C, tune: s.f.tune || 0, env: pre.env, scheme, beats: pre.beats, power: pre.power, link: link(s, line), slot: {}, legs: {}, work: {}, segs: [], log: [], woke: [], us: US };
    for (const k in SLOT) if (line[k]) { r.slot[line[k]] = k; r.legs[line[k]] = clamp(Math.round(108 - by(s, line[k]).fatigue * .5), 40, 100); r.work[line[k]] = { id: line[k], acts: [], spent: 0, ahead: 0, part: perks(by(s, line[k])).some(p => p.part) }; }
    const F = field(C, r.power), who = k => by(s, k); Object.assign(r, F, { g: rng, i: 0, step: 0, left: Q.MAX, used: {}, ear: {}, end: C.end, goal: R.FINAL[C.end].ti, men: Object.fromEntries(Object.keys(r.slot).map(k => [k, { legs: r.legs[k], x: 0 }])), call: k => T.PEOPLE[k].call, near: (k, e) => bond(s, k, e), S: n => n === C.foe.school ? n + 'の' + C.foe.call : n, title: k => K.SPELL[k].n, spell: k => who(k).style,
      A: (k, a, how) => force(s, r, k, a, how) - F.mid, fx: (k, a, how) => who(k).tr.filter(t => { const p = K.TRAIT[t]; return (p.add || p.cut) && works(s, r, k, p, a, how); }), /* その場面で力か脚に効く特性。画面の印に使う */ cost: (k, a, how) => perks(who(k)).reduce((x, p) => x * (p.cut && works(s, r, k, p, a, how) ? p.cut : 1), 1) * (role(r.slot[k], a, how) ? .85 : 1) * wear(r, a) * (pre.walk?.[r.i] && !['pull', 'chase'].includes(how) ? KNOW : 1), mark: (k, a) => 'GFEDCBAS'[clamp(Math.floor(ab(who(k), a) / 10) - 2, 0, 7)] });
    Q.enter(r); return r;
  }
  const rank = r => r.out.rank;
  /* 前の大会や練習を思い出すひと言の種類。無ければ null（gone=前は途中で離れた bench=前は応援だった knack=特性が効く区間 did=何度もやった練習） */
  function recall(r, m, ab) {
    if (m.fell) return ['gone']; if (m.sat) return ['bench']; const p = perks(m).find(p => (p.add > 0 || p.cut < 1) && (p.ab === ab || (p.rain && r.env === 'rain'))); if (p) return ['knack', p.n];
    return (m.did?.[ab] || 0) > 11 ? ['did', MENU[ab].name] : null;
  }
  /* 特性 p が、いまの場面で効くか。a=力 how=指示。区間を選ばない特性（雨・夏・出だしなど）は、読みと回復力には効かない */
  const LEAD = ['pull', 'chase', 'ally', 'send'];
  function works(s, r, id, p, a, how) {
    const b = r.beats[r.i]; if (p.rec) return a === 'rec'; if (!p.ab && p.add && ['read', 'rec'].includes(a)) return false;
    return (!p.ab || p.ab === a) && (!p.how || (p.how === 'lead' ? LEAD.includes(how) : p.how === how)) && (!p.final || how === 'final') && (!p.rain || r.env === 'rain') && (!p.dry || !['rain', 'fog'].includes(r.env)) && (!p.wind || !!b?.wind) && (!p.rough || !!b?.rough) && (!p.early || r.i < 2) && (!p.summer || SUMMER.includes(r.id)) && (!p.bond || beat(s, r, id) >= DUO);
  }
  /* 隣の人との仲（高いほう） */
  const beat = (s, r, id) => Math.max(0, ...beside(r.line).filter(p => p.includes(id)).map(p => bond(s, ...p)));
  /* その人が、その場面で出せる力。how=指示（send pull chase ally wait）か final（最後の5km） */
  function force(s, r, id, a, how) {
    const m = by(s, id); return eff(m, a) + perks(m).reduce((x, p) => x + (p.add && works(s, r, id, p, a, how) ? p.add : 0), 0) + (T.PEOPLE[id].gift.includes(a) ? 2 : 0) + (r.link - 30) * .05 + (how && suits(r, a) ? 7 + 2 * r.tune : 0);
  }
  /* 布陣の役割どおりの仕事は、脚が減りにくい */
  const role = (k, a, how) => k[0] === 'm' ? a === 'climb' : k === 'brk' ? how === 'send' : k[0] === 'w' && how !== 'wait' && ['flat', 'stam'].includes(a);
  /* 指示を聞く見込み。信頼・性格・主将で決まる。待つ指示と必殺は必ず届く */
  const hears = (s, r, id) => { const m = by(s, id); return 1 - (1 - clamp(.4 + m.trust * .006 + hearOf(m) + (s.spec === 'read' ? .07 : 0) + (s.capt === id ? .08 : 0) + (onRoad(r) ? .08 : 0), .15, .98)) * .5; }, onRoad = r => { const m = r?.men?.[r.line?.cap]; return !!m && m.legs > 0 && m.x >= 0; }; // 道の主将が集団にいる間
  /* 監督の指示。聞くかどうかは、その区間のうちは変わらない（何度押しても同じ）。休む・まかせるは必ず届く。返すのは、聞かなかった人 */
  function order(s, r, l, k) {
    const deaf = l.filter(id => { if (['rest', 'auto'].includes(k) || !r.men[id] || r.men[id].out) return false; const e = r.ear[r.i + id] ??= r.g() < hears(s, r, id) ? 1 : 2; if (e === 1) { lift(by(s, id), 'trust', .8); r.ear[r.i + id] = 3; } return e === 2; });
    for (const id of deaf) { r.work[id].bold = 1; if (r.seg) r.seg.heard = false; r.log.push([Q.zone(r).ti, r.call(id) + 'が、指示を聞かなかった']); } Q.order(r, l.filter(id => !deaf.includes(id)), k); return deaf;
  }
  /* 1歩進める。区間が変わる時は、先に出来事と目覚め。返すのは、目覚めた人 */
  function tick(s, r) {
    const id = r.z0 !== r.i && r.i < r.beats.length ? stir(s, r, r.g) : null, n = r.feed.length; Q.step(r); for (const e of r.feed.slice(n)) if (e.k === 'spent') { lift(by(s, e.who), 'trust', 2); lift(by(s, e.who), 'mood', 4); }
    if (r.over) for (const k of r.train) { lift(by(s, k), 'trust', 2); if (bond(s, k, r.hero) >= DUO) near(s, k, r.hero, 6); } return id; // 脚を渡した人は信頼が上がり、仲のいい人なら、もっと深まる
  }
  /* 区間の頭の出来事と、目覚め。1つの大会に1人まで。最初の大きな大会では、最後の区間で必ず1人（三枝が走っていれば三枝）。目覚めた1回は、使える回数に入れない */
  function stir(s, r, rng) {
    Q.hap(r); if (!r.C.big || r.woke.length || r.step) return null; const end = r.i === r.beats.length - 1, up = Q.live(r), l = up.length || !end || s.f.woke ? up : r.ids.filter(k => !r.men[k].out), ok = l.filter(k => { const m = by(s, k), x = r.men[k]; return !m.style && !lacks(m).length && (wakeBy(s, m) === 'push' ? (x.x < 0 || x.legs < 35 || end) && rng() < .7 : wakeBy(s, m) === 'flash' && r.i > 1 && rng() < .3); });
    const id = s.f.woke ? ok[0] : end && l.length ? (l.includes('ace') ? 'ace' : l.includes(r.line.ace) ? r.line.ace : l[0]) : null; if (!id) return null;
    const x = r.men[id]; x.legs = Math.max(45, x.legs); if (x.x < 0) x.x = 0; x.dead = x.far = x.low = 0; wakeUp(s, by(s, id)); r.woke.push(id); r.left++; r.log.push([r.beats[r.i].ti, T.PEOPLE[id].call + 'が目覚めた']); return id;
  }
  function wakeUp(s, m) { m.style = nextSpell(s, m); s.f.woke = 1; lift(m, 'mood', 12); lift(m, 'trust', 5); s.log.push({ t: s.t, x: T.PEOPLE[m.id].call + 'の必殺「' + styleOf(m).n + '」が目覚めた', big: 1 }); }
  /* 布陣の前の見くらべ。場面ごとの、うちのいちばん強い人と、いちばん強い学校 */
  function versus(s, id, pre) {
    const C = course(s, id), F = field(C, pre.power), line = Object.values(lineup(s, id)).filter(Boolean).map(x => by(s, x)), us = {}, foe = {}; // うちは、その力がいちばん高い人で比べる（大会で前を引くのは、その人）
    for (const a in AB) { const m = line.reduce((p, x) => !p || eff(x, a) > eff(p, a) ? x : p, null); us[a] = { id: m && m.id, v: m ? clamp(eff(m, a)) : 0 }; foe[a] = clamp(Object.values(F.sch).reduce((x, q) => x + q.ab[a], 0) / SIX + F.mid); }
    return { six: Object.entries(F.sch).map(([n, q]) => ({ n, style: R.STYLE[q.style].n, v: clamp(Object.values(q.ab).reduce((a, b) => a + b, 0) / 7 + F.mid) })), us, foe, spots: [...pre.beats.filter((b, i) => pre.known[i]), { ti: R.FINAL[C.end].ti, ab: C.end, last: 1 }].map(b => ({ ti: b.ti, last: b.last, ab: b.ab, d: us[b.ab].v - foe[b.ab] })) };
  }
  function finish(s, r, rng) {
    const n = rank(r), C = r.C, all = r.out.order, at = x => all.find(y => y[0] === x)?.[1], secs = x => Math.max(1, Math.round(Math.abs(x)));
    const out = { id: r.id, name: C.name, rank: n, of: C.foes.length + 1, good: n <= C.goal, ace: r.hero || r.line.ace, line: ORDER.map(k => r.line[k]).filter(Boolean), t: s.t, woke: r.woke, grew: {}, tips: [], work: [], segs: r.segs, log: r.log, lack: n > C.goal ? secs(all.filter(x => x[0] !== US)[C.goal - 1][1] - at(US)) : 0, bold: [] };
    { const F = C.foe, v = !C.big ? {} : s.vs[F.id] ||= { key: F.key, call: F.call, name: F.name, school: F.school, w: 0, l: 0 }, x = at(US) - at(F.school), won = x > 0, E = C.end, l = out.line.map(k => by(s, k)); v[won ? 'w' : 'l']++; Object.assign(v, { y: s.y, id: r.id, d: (won ? 1 : -1) * secs(x) }); out.foe = F; out.won = won; out.top = all[0][0]; out.order = all.map(x => x[0]); out.end = { leg: r.leg || 0, n: r.n };
      out.work = Object.values(r.work).map(w => ({ ...w, k: r.slot[w.id], left: r.men[w.id].legs })); out.bold = out.work.filter(w => w.bold).map(w => ({ id: w.id, ok: out.good })); r.segs.push({ ti: R.FINAL[E].ti, ab: E, end: 1, kv: r.seg.kv, kl: r.seg.kl, id: r.hero, heard: true, fell: [], leg: r.leg || 0, lack: n > 1 ? Math.min(30, (all[0][1] - at(US)) * .6) : 0 }); for (const x of r.segs) { x.v = l.reduce((a, m) => a + ab(m, x.ab), 0) / (l.length || 1); x.foe = clamp(Object.values(r.sch).reduce((a, q) => a + q.ab[x.ab], 0) / SIX + r.mid); } } // 相手のエースとの勝ち負け。d=秒差（うちが前なら＋）
    const rode = new Set(out.line);
    for (const m of s.team) {
      if (rode.has(m.id)) { m.fatigue = clamp(m.fatigue + (C.big ? 24 : 13)); raceGrow(s, r, m, out); lift(m, 'mood', (out.good ? 9 : -3) + (m.out > 1 ? 6 : 0)); lift(m, 'trust', (out.good ? 4 : 0)); m.out = 0; }
      else if (!m.hurt && !(C.young && m.grade > 2)) { m.out++; m.eager = 1; lift(m, 'mood', -(C.big ? 3 : 1)); lift(m, 'trust', -1); }
    }
    if (C.big) for (const m of s.team) { m.fell = +!!r.work[m.id]?.fell; m.sat = +!rode.has(m.id); if (rode.has(m.id)) m.big = (m.big || 0) + 1; }
    for (const id of out.line) if (C.big || id === r.hero || r.work[id].acts.length) after(s, r, id, out, rng); beside(r.line).forEach(([a, b]) => near(s, a, b, 9));
    for (const k of ORDER) { const m = r.line[k] && by(s, r.line[k]); if (m) (m.rec ||= []).push({ y: s.y, t: s.t, id: r.id, k, n }); }
    renown(s, (out.good ? C.fame : 0) + (n === 1 ? 6 : 0)); if (C.keep && n <= KEEP) s.f.keep = true; if (r.id === 'pref' && n <= NAT) s.f.nat = true;
    if (C.big) { homeUp(s); const h = s.hw; if (h) { if (!h.done[1] && R.TASK[h.k].ok(out, h)) { h.done[1] = 1; praise(s); } out.old = h; } out.hw = s.hw = homework(s, out); }
    const x = T.news(out, { goal: C.goal, big: C.big, first: !s.ch && C.keep && n <= KEEP && !s.f.kept, top: out.work.length ? out.work.reduce((a, w) => w.acts.length > a.acts.length ? w : a).id : '', grade: id => by(s, id)?.grade }); if (C.keep && n <= KEEP) s.f.kept = 1; if (x) { out.clip = { t: s.t, y: s.y, ...x }; s.clips.push(out.clip); }
    if (r.id === 'nat' || r.id === 'last') s.hall.push({ y: s.y, five: out.line.map(id => ({ id, ab: Object.fromEntries(Object.keys(AB).map(k => [k, Math.round(ab(by(s, id), k))])) })) }); // その夏の5人
    if (C.big) s.f.scout = s.f.tune = 0; s.results.push({ id: out.id, name: C.name, rank: n, of: out.of, good: out.good, ace: out.ace, t: s.t }); s.log.push({ t: s.t, x: C.name + '　' + out.of + '校中' + n + '位', big: n <= 3 }); return out;
  }
  /* 苦しかった理由。実際に起きた事から、いちばん直しやすいもの1つ。lack=集団の速さに、5人の力が平均でどれだけ足りなかったか */
  const reason = x => !x.heard ? 'deaf' : x.leg < 40 ? 'tired' : 'weak', worst = o => o.segs.reduce((a, x) => x.lack > a.lack ? x : a);
  /* 次の部の大会までの宿題。①いちばん離された場面の力を、文字が上がるのに近い子1人が上げる ②走り方を1つ直す */
  function homework(s, o) {
    const c = CAL.find(([t]) => t > s.t && R.RACES[raceAt(t, s)].big); if (!c) return null; const id = raceAt(c[0], s), a = worst(o).ab, k = Object.keys(R.TASK).find(k => !R.TASK[k].ok(o)) || 'calm';
    const l = s.team.filter(m => !(R.RACES[id].young && m.grade > 2) && (step(ab(m, a)) + 1) * 10 <= Math.min(90, m.cap[a])).sort((x, y) => ab(y, a) - ab(x, a)).slice(0, 3), left = m => (step(ab(m, a)) + 1) * 10 - ab(m, a), m = l.reduce((x, y) => !x || left(y) < left(x) ? y : x, null); if (!m) return null;
    return { id: m.id, ab: a, to: step(ab(m, a)) + 1, k, race: id, done: [0, 0] };
  }
  const praise = s => { for (const m of s.team) lift(m, 'mood', 6); renown(s, 2); };
  function homeUp(s) { const h = s.hw, m = h && by(s, h.id); if (!m || h.done[0] || step(ab(m, h.ab)) < h.to) return false; h.done[0] = 1; praise(s); return true; }
  /* 大会で走ると、大きく伸びる。したことで伸びる力が変わる */
  function raceGrow(s, r, m, out) {
    const w = r.work[m.id], big = r.C.big, x = { read: big ? 1.2 : .6, rec: big ? 1.2 : .6 }, add = (b, n) => { x[b] = (x[b] || 0) + n; }, g = out.grew[m.id] = [];
    { for (const p of w.acts) add(p.ab, (big ? 2.6 : 1.4) * (w.acts.length > 2 ? 2 / w.acts.length : 1)); if (w.guard) add('stam', Math.min(2, w.guard * .6)); if (w.fell) add('rec', 2); if (w.gave) add('stam', 2); if (r.hero === m.id) add(r.end, big ? 3.4 : 2); if (!w.acts.length) add('tech', 1.2); }
    for (const b in x) { const o = Math.floor(m.base[b]); grow1(m, b, x[b] * (T.PEOPLE[m.id].gift.includes(b) ? 1.3 : T.PEOPLE[m.id].weak === b ? .7 : 1) * clamp((104 - m.base[b]) / 62, .15, 1.15)); if (Math.floor(m.base[b]) > o) g.push({ b, n: Math.floor(m.base[b]) - o }); }
  }
  /* 大会での、コツのつかみ方。走った5人が、したことに合うコツを1つずつ。覚えかけのものを先にする */
  const SUMMER = ['pref', 'nat'], led = (w, f) => w.acts.some(p => p.k !== 'wait' && f(p)), DID = {
    climb: (r, w) => led(w, p => p.ab === 'climb' && p.k !== 'send') && !w.fell, wind: (r, w) => led(w, p => p.ab === 'flat' && p.k !== 'send'), eco: (r, w) => !w.acts.length && !w.fell, rest: (r, w) => r.legs[w.id] > 94 && !w.fell, sync: (r, w, s) => beat(s, r, w.id) >= DUO && !w.fell, dash: (r, w) => w.ahead > 1, back: (r, w) => !!w.back,
    last: (r, w, s, out) => r.hero === w.id && out.good, rain: (r, w) => r.env === 'rain' && !w.fell, down: (r, w) => led(w, p => p.ab === 'tech'), nose: (r, w, s, out) => out.line.every(x => ab(by(s, x), 'read') <= ab(by(s, w.id), 'read')), stage: (r, w, s, out) => SUMMER.includes(r.id) && out.good, flat: (r, w) => led(w, p => p.ab === 'flat'), head: (r, w) => led(w, p => p.wind),
    stone: (r, w) => r.beats.some(b => b.rough) && !w.fell, hot: (r, w) => SUMMER.includes(r.id) && r.env === 'clear' && !w.fell, quick: (r, w) => led(w, p => p.ab === 'sprint') || (r.hero === w.id && r.end === 'sprint'), hunt: (r, w) => led(w, p => p.k === 'chase'), deal: (r, w) => led(w, p => p.k === 'ally'), start: (r, w) => led(w, p => p.i < 2), voice: (r, w) => !w.bold && w.acts.length > 1,
    water: (r, w) => !!w.gave, senpai: (r, w, s) => !!w.gave && by(s, w.id).grade > 1, tough: (r, w) => r.legs[w.id] < 88 && !w.fell };
  /* 金の試練 */
  const TRY = { peak: (r, w) => DID.climb(r, w) && rank(r) < 4, ghost: (r, w) => w.ahead > 2, home: (r, w) => !!w.back && !!w.gave, clutch: (r, w, s, out) => r.hero === w.id && out.won };
  /* 壁をこえる条件（文は skills.js の WALL） */
  const OVER = { climb: (r, w) => led(w, p => p.ab === 'climb'), flat: (r, w) => led(w, p => p.ab === 'flat'), sprint: (r, w) => r.hero === w.id, stam: (r, w) => w.acts.length > 1, rec: (r, w) => !!w.back, tech: (r, w) => led(w, p => p.ab === 'tech'), read: (r, w) => !w.fell };
  /* 同じ失敗。1回目は知らせるだけ、2回目で赤い特性が付く。赤は1人1つで、ペアの青を持つ人には付かない */
  function slip(s, m, k) { if (redOf(m) || owns(m, K.RED[k].of)) return null; m.slip[k] = (m.slip[k] || 0) + 1; if (m.slip[k] < 2) return { id: m.id, k }; m.slip[k] = 0; gain(s, m.id, k); return { id: m.id, k, on: 1 }; }
  const ending = (s, m) => m.grade > 2 && s.t >= 8 && s.t < 10; // 夏の最後のレースを走る3年生。このあと引退するので、次に向けたコツや失敗は数えない
  function after(s, r, id, out, rng) {
    const m = by(s, id); if (ending(s, m)) return; const w = r.work[id], hit = Object.keys(DID).filter(k => DID[k](r, w, s, out)), c = hit.filter(k => aimOf(m, k)), gold = c.filter(k => aimOf(m, k) !== k), hot = c.filter(k => m.kn[aimOf(m, k)]); for (const p of w.acts) m.did[p.ab] = (m.did[p.ab] || 0) + 3; // 前に出た区間は、必殺が決まる時の「練習した日数」にも入れる
    if (c.length) out.tips.push(tip(s, id, pickOf(rng, gold.length && rng() < .6 ? gold : hot.length && rng() < .7 ? hot : c)));
    for (const k in K.GOLD) { const G = K.GOLD[k]; if (goldOf(m) || !has(m, G.of)) continue; if (G.way === 'trial' && m.kn[k] > 2 && TRY[k](r, w, s, out)) { gain(s, id, k); out.tips.push({ id, k, n: 3, done: 1 }); } if (G.way === 'flash' && hit.includes(G.of)) { m.luck[k] = (m.luck[k] || 0) + .1; if (rng() < m.luck[k]) { gain(s, id, k); out.tips.push({ id, k, n: 3, done: 1 }); } } }
    const b = walls(m).find(k => OVER[k](r, w)); if (b) { m.cap[b] = Math.min(99, m.cap[b] + 10); m.broke = b; out.broke = { id, k: b }; s.log.push({ t: s.t, x: T.PEOPLE[id].call + 'が、' + AB[b] + 'の壁をこえた', big: 1 }); }
    const red = redOf(m); if (red) { if ((out.good || w.ahead || w.back || hit.includes(K.RED[red].of)) && ++m.over > 2) { const k = K.RED[red].of; gain(s, id, k); out.turned = { id, k, red }; } return; }
    const fell = f => r.segs.some(p => f(p) && p.fell.includes(id)), hero = id === r.hero && !out.good, why = w.bold && m.trust < 40 ? 'xear' : w.last && w.acts.length > 1 ? 'xover' : hero && SUMMER.includes(r.id) ? 'xstage' : hero ? 'xend' : w.acts.some(p => p.k === 'send') && w.ahead < 2 ? 'xsend' : r.env === 'rain' && w.fell ? 'xrain' : fell(p => p.ab === 'climb') ? 'xclimb' : fell(p => ['flat', 'sprint'].includes(p.ab)) ? 'xpos' : w.fell && !w.back ? 'xlate' : '';
    if (why && !out.slip?.on) { const x = slip(s, m, why); if (x && (x.on || !out.slip)) out.slip = x; }
  }
  const KEEP = 4, NAT = 3; // 部を残す条件：県の大会のどれかで4位以内。夏の県予選で3位以内なら全国
  function next(s) { s.t++; s.day = null; if (s.t % 2 === 0) s.p = s.set = 0; for (const m of s.team) { lift(m, 'mood', (50 - m.mood) * .03); if (m.fatigue < 8) m.fatigue = 8; } }
  return { fate, peek, pace, OUT, full, Q, order, tick, may, nextSpell, lacks, wakeBy, course, held, stopOf, recall, K, styleOf, perks, has, owns, aimOf, redOf, goldOf, upOf, tip, gain, walls, shown, drills, drill, GEAR, DAY, dayRate, deal, land, play, work, assign, tend, worry, sitOut, run, ending, due, autoCard, paired, together, survey, suits, AB, ZONE, MENU, POWER, SPEC, AIM, SLOT, KEEP, NAT, US, clamp, pickOf, by, ab, overall, trustWord, month, bond, newGame, talkers, talk, grads, give, outlook, cardOf, answers, answer, open, auto, same, eventOf, settle, sure, choices, asks, flow, retire, raceAt, nextRace, needs, bestGear, fit, riders, lineup, beside, link, DUO, start, rank, hears, finish, next, low, versus, reason, worst, TIER, tier, TOOL, lv, sale, funds, buy, FUND, load, goalOf, room, calls, scouts, comes, hope, invite, close, nextYear, SCOUT, FULL, hands, forkAt, seniors, alumni, careers, hire, jobOf, jobLv, campAt, campHand, campDay, campEnd, campOver, HILL, holders, power5, beatOdds, hillPlan, hillRun };
});
