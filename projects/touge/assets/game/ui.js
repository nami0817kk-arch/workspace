// 画面と進行。決まり（数字）は core.js、文章は story.js・races.js・extra.js、3D は scene.js、音は sound.js。卒業後と2周目の画面は ui-pro.js
// 途中保存（v6）：半月の初めの状態と乱数の種、その半月に選んだものの列を残す。開き直すと、選んだ列を表示なしで流して同じ場面まで進める。
(function () {
  'use strict';
  const C = window.Core, K = window.Career, $ = i => document.getElementById(i), P = C.PEOPLE, Snd = window.Sound;
  let s = null, scene = null, wake = null, race = null, r = null, km = 0;

  /* ---------- 乱数と途中保存 ---------- */
  let seed = 1, picks = [], at = 0, base = '', meta = { n: 0, last: '', bgm: 1, se: 1, hall: [] }; // meta は人生をまたいで残る（終えた回数・前回の部の事情・音・これまでの選手）
  const rng = () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646;
  const replay = () => at < picks.length;
  const store = text => { if (window.Save) window.Save.postMessage(text); else try { localStorage.setItem('touge', text); } catch (e) { console.error(e); } };
  const keep = () => store(`{"v":6,"meta":${JSON.stringify(meta)},"seed":${base.seed},"s":${base.s},"picks":${JSON.stringify(picks)}}`);
  function checkpoint() { base = { seed, s: JSON.stringify(s) }; picks = []; at = 0; keep(); }
  const keepMeta = () => base ? keep() : store(JSON.stringify({ v: 6, meta }));
  /* 選ぶところは必ずここを通す。返す値は番号か文字だけ */
  async function input(ask) {
    if (replay()) return picks[at++];
    const v = await ask(); picks.push(v); at++; keep(); return v;
  }
  const readSave = () => window.Save ? new Promise(res => { window.onSave = res; window.Save.postMessage('load'); }) : Promise.resolve(localStorage.getItem('touge'));

  /* ---------- 部品 ---------- */
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  const button = (text, cls, fn) => { const b = el('button', cls, text); b.onclick = e => { Snd.se('tap'); fn(e); }; return b; };
  const press = (box, b) => [...box.children].forEach(x => x.setAttribute('aria-pressed', x === b));
  const TABS = { month: '練習', me: '自分', people: '人', record: '記録' };
  function show(id) {
    document.querySelectorAll('.scr').forEach(e => { e.hidden = e.id !== id; }); $(id).scrollTop = 0;
    $('nav').hidden = !TABS[id]; [...$('nav').children].forEach(b => b.setAttribute('aria-current', b.dataset.t === id));
  }
  /* 待つ。レース中は画面のタップで早められる */
  const wait = ms => new Promise(res => { const end = () => { clearTimeout(id); wake = null; res(); }, id = setTimeout(end, ms); wake = end; });
  const bar = (v, cls) => { const b = el('div', 'bar ' + (cls || '')), i = el('i'); i.style.width = C.clamp(v, 0, 100) + '%'; b.append(i); return b; };
  function bars(box, rows) { box.replaceChildren(); rows.forEach(([n, v, c, t]) => box.append(el('span', '', n), bar(v, c), el('b', '', t ?? Math.round(v)))); return box; }
  const card = (title, ...body) => { const c = el('div', 'card'); if (title) c.append(el('b', '', title)); c.append(...body); return c; };
  function seg(items, cur, label, fn) {
    const g = el('div', 'seg'); g.setAttribute('role', 'group'); g.setAttribute('aria-label', label);
    items.forEach(([k, t]) => { const b = button(t, '', () => { press(g, b); fn(k); }); b.setAttribute('aria-pressed', k === cur); g.append(b); });
    return g;
  }
  const img = (src, cls) => { const i = el('img', cls); i.src = src; i.alt = ''; return i; };
  const rider = k => { const d = el('div', 'ride'); d.append(img((k === 'me' ? 'me_front' + mine() : 'ride_' + k + (k === 'hero' || k === 'stand' || dress(k) === '_p' ? mine() : '')) + '.webp')); return d; }; // こぐ絵。k は hero・stand か人の名前
  const grade = v => 'GFEDCBAS'[C.clamp(Math.floor(v / 10) - 2, 0, 7)], letter = v => { const g = grade(v); return el('b', 'g g' + g, g); }; // 30でF、10ごとに1つ上がり、90からS
  const PTC = { leg: 'leg', body: 'body', head: 'head_' };
  /* 卒業後の服。同じチームなら青いジャージ（_p）、ちがえば私服（_c） */
  const mine = () => s && s.pro ? '_p' : '', dress = k => { if (!s || !s.pro) return ''; const team = s.pro.mates.includes(k); return team && ['hayase', 'ace', 'asahina', 'mori', 'ogochi'].includes(k) ? '_p' : !team && ['hayase', 'ace', 'asahina', 'kijima', 'mori', 'ogochi', 'kamishiro'].includes(k) ? '_c' : ''; };
  const pic = k => k + dress(k) + '.jpg', myFace = k => 'me_' + k + mine() + '.webp', CUT = k => 'cut_' + k + dress(k) + '.webp'; // 桐生だけは背景つきの1枚絵（rival.jpg）を全面に出す
  const rivalOf = () => race && race.pro ? P[race.foe].call : race && race.noRival ? '黒沢' : '桐生', COLOR = { rival: '紫', matteo: '黄色', kamishiro: '水色' };
  const fill = t => (s.pro ? t.replace(/緑/g, '青').replace(/学校/g, 'チーム') : t).replace(/\{OB\}/g, () => s.heir.ob).replace(/\{TITLE\}/g, () => s.heir.title).replace(/\{me\}/g, s.name).replace(/\{A\}/g, () => P[r && r.A || C.standing(s).other].call).replace(/\{N\}/g, () => C.members(s)).replace(/\{R\}/g, rivalOf).replace(/\{C\}/g, () => race && race.pro ? COLOR[race.foe] : race && race.noRival ? '黄緑' : '紫');
  const dateText = () => s.pro ? s.year + '歳　' + K.SEASON[s.pro.q] : s.year + '年 ' + s.month + '月', nameOf = k => k === 'ob' && s.heir ? s.heir.ob : P[k].name;
  const season = m => m >= 3 && m <= 4 ? 'spring' : m >= 9 && m <= 11 ? 'autumn' : m === 12 || m <= 2 ? 'winter' : 'pass';

  /* ---------- 会話 ---------- */
  /* lines は文字か、部品（change・stamp が返すもの） */
  async function say(bg, who, lines, opts) {
    if (replay()) return opts ? must(opts, await input()) : undefined;
    show('story'); $('story').style.backgroundImage = `url(bg_${bg}.jpg)`; $('opts').replaceChildren(); $('when').textContent = dateText();
    $('who').hidden = !who; const f = $('face'), src = who && who !== 'rival' ? CUT(who) : who ? 'rival.jpg' : '';
    if (f.dataset.k !== src) { f.dataset.k = src; f.style.backgroundImage = src ? `url(${src})` : 'none'; f.style.animation = 'none'; void f.offsetWidth; f.style.animation = ''; }
    f.className = who === 'rival' ? 'full' : ''; if (who) $('who').textContent = nameOf(who);
    $('who').className = who === 'rival' ? 'r' : '';
    for (let i = 0; i < lines.length; i++) {
      const stay = opts && i === lines.length - 1, l = lines[i];
      if (typeof l === 'string') $('line').textContent = fill(l); else $('line').replaceChildren(l); $('tap').hidden = !!stay;
      if (stay) break;
      await new Promise(res => setTimeout(res, 180)); // 連打で読み飛ばさないように
      await new Promise(res => { $('story').onclick = res; }); $('story').onclick = null;
    }
    if (opts) return must(opts, await input(() => new Promise(res => opts.forEach((o, i) => {
      const b = button(fill(o.t), 'o', ev => { ev.stopPropagation(); $('opts').replaceChildren(); res(i); });
      if (o.bet) { const m = el('div', 'm'), p = C.odds(s, o); m.append(el('span', '', C.AB[o.bet.ab] + 'で賭ける'), el('b', 'odd ' + (p >= .66 ? 'hi' : p >= .4 ? '' : 'lo'), C.oddsWord(p))); b.append(m); }
      if (o.note) { const m = el('div', 'm'); m.append(el('span', '', o.note)); b.append(m); }
      $('opts').append(b);
    }))));
  }
  /* 更新で中身が変わり、保存した番号が合わなくなったとき（その半月の初めに戻す） */
  const must = (list, i) => { if (!list[i]) throw new Error('保存と中身が合わない'); return list[i]; };
  const copy = () => ({ ab: { ...s.ab }, pt: { ...s.pt }, trust: s.trust, fatigue: s.fatigue, mind: s.mind, money: s.money, bond: { ...s.bond } });
  function change(b) {
    const out = el('div', 'chips'), put = (n, d, c) => { if (Math.abs(d) >= .1) { const e = el('span', 'chip ' + (d > 0 ? c : 'down'), n + (d > 0 ? ' ＋' : ' −') + +Math.abs(d).toFixed(1)); e.style.animationDelay = out.childElementCount * .09 + 's'; out.append(e); } };
    for (const k in C.PT) put(C.PT[k], s.pt[k] - b.pt[k], PTC[k]);
    put('体力', Math.round(b.fatigue - s.fatigue), 'hp'); put('監督の信頼', s.trust - b.trust, 'head_'); if (s.pro) { put('心', s.mind - b.mind, 'hp'); put('お金（万円）', s.money - b.money, 'body'); }
    for (const k in s.bond) put(P[k].call + 'との絆', s.bond[k] - b.bond[k], 'bond');
    return out.childElementCount ? out : null;
  }
  const stamp = (ok, text) => { const d = el('div'); if (ok !== undefined) d.append(el('b', 'ban' + (ok ? '' : ' x'), ok ? '成功！' : '失敗…')); d.append(fill(text)); return d; };
  const skill = id => '「' + C.SKILLS[id].name + '」';
  const taughtLine = g => g.how === 'gold' ? P[C.SKILLS[g.id].from].call + 'から受けついだ特技' + skill(g.id) + 'が、金色に光った。効き目が大きくなる。' + (s.own.includes(g.id) ? '' : '「自分」の画面で覚えられる。')
    : g.how === 'new' ? P[C.SKILLS[g.id].from].call + 'から、特技' + skill(g.id) + 'のきっかけをもらった。経験点がたまれば、「自分」の画面で覚えられる。' : '特技' + skill(g.id) + 'のこつを、もう1つ教わった。前より少ない経験点で覚えられる。';
  const badLine = id => '悪い癖「' + C.BAD[id].name + '」が付いてしまった。' + C.BAD[id].text + '。';
  async function event(e, who, bg) {
    const o = await say(bg || e.bg, who, e.lines, e.opts), b = copy(), v = C.settle(s, o, rng); if (e.cut) s.f.cut = true;
    if (v.ok !== undefined && !replay()) Snd.se(v.ok ? 'good' : 'bad');
    C.meet(s, who, e.ti); await say(bg || e.bg, who, [stamp(v.ok, v.r), change(b), v.taught && taughtLine(v.taught), v.bad && badLine(v.bad)].filter(Boolean)); if (o.then) await event(o.then, o.then.who);
  }

  /* ---------- 入部 ---------- */
  function setup() {
    return new Promise(res => {
      show('setup'); let type = 'climb', from = 'new'; const old = meta.hall[meta.hall.length - 1], who = el('div', 'pick one');
      if (old) [['new', '新しい主人公', 'だれの続きでもない、まっさらな1年生'], ['ob', old.name + 'の母校の後輩', '前の主人公が、OBとして部に顔を出す。寄付と活躍の分だけ、初めの経験点が増える'], ['kid', old.name + 'の子ども', '体質と素質を1つ受けつぐ。期待の分、監督の信頼は大きく上がり下がりする']].forEach(([k, n, t]) => { const b = button(n, '', () => { from = k; nm.placeholder = k === 'ob' ? '杉本' : '青木'; press(who, b); }); b.append(el('small', '', t)); b.setAttribute('aria-pressed', k === from); who.append(b); });
      const lab = el('label', '', '名前'), nm = el('input'), g = el('div', 'pick');
      lab.htmlFor = nm.id = 'nm'; nm.maxLength = 12; nm.placeholder = '青木'; nm.autocomplete = 'off';
      Object.entries(C.TYPES).forEach(([k, t]) => { const b = button(t.name, '', () => { type = k; press(g, b); }); b.append(el('small', '', t.text + '。' + C.MIX[t.ab].map(x => C.BASE[x]).join('と') + 'が伸びやすい')); b.setAttribute('aria-pressed', k === type); g.append(b); });
      $('setup').replaceChildren(el('h2', '', '入部届'), img('me_calm.webp', 'pic'), ...(old ? [who] : []), lab, nm, el('p', '', '目指す選手'), g,
        el('p', 'soft', '選んだ力が少し伸びやすくなります。ほかの素質は、走るうちに分かってきます。'),
        button('特性を引いて、入部する', 'go push', () => { nm.blur(); res([nm.value.trim() || nm.placeholder, type, from]); }));
    });
  }
  async function intro() {
    if (s.heir) await say('school', 'coach', K.T.HEIR[s.heir.kind].intro);
    await say('school', 'coach', ['山あいの町の県立高校、自転車部。部員は、お前を入れて{N}人。', '「久保寺だ。うちは強くない。だが、坂だけは売るほどある」']);
    const plan = C.CASES[s.plan]; if (plan.text) await say('school', 'coach', [plan.intro, '今回は「' + plan.name + '」。' + plan.text]);
    await say('school', 'hayase', ['「おれ、早瀬 陸。同じ1年な。ゴール前なら誰にも負けねえ」']);
    await say('school', 'mori', ['「マネージャーの森下です。タイムも癖も、全部記録するからね」', '記録帳の1行目に、{me}の体質が書かれた。「' + C.TRAITS[s.trait.body].name + '」――' + C.TRAITS[s.trait.body].text + '。', '「性格と走りの特性は、これから見つけるね」']);
    await say('school', 'ace', ['「3年の三枝だ。今年が最後の夏。…よろしくな、{me}」']);
  }

  /* ---------- 今月（半月に1回。集まった顔ぶれを見て練習を選ぶ） ---------- */
  let act = null, tab = 'month', notice = '';
  const face = (k, on, cls) => { const i = img(pic(k), (on ? 'on ' : '') + (cls || '')); i.alt = P[k].call; return i; };
  const points = () => { const d = el('div', 'pts'); Object.entries(C.PT).forEach(([k, n]) => { const c = el('span', PTC[k]); c.append(el('i', '', n), el('b', '', s.pt[k])); d.append(c); }); return d; };
  const canGrow = () => Object.keys(C.BASE).some(k => C.canBuy(s, 'ab', k)) || Object.keys(C.SKILLS).some(k => C.canBuy(s, 'skill', k));
  const got = pt => Object.keys(C.PT).map((k, i) => pt[i] ? el('span', PTC[k], '+' + pt[i]) : null).filter(Boolean);
  function month() {
    return new Promise(res => {
      act = v => { act = null; res(v); };
      let [focus, power] = s.last || [null, 'mid']; const next = C.toRace(s), list = C.inviteList(s), hp = 100 - s.fatigue;
      const tr = s.trait[s.found[C.nth(s) % s.found.length]], chat = !s.pro && !s.half && C.nth(s) % 2 && C.nth(s) > 2 ? fill(C.REACT[tr].month) : '集まった顔ぶれを見て、練習を選んでね';   // 3か月目からは、ときどき特性の話をする
      const stage = el('div', 'stage'), date = el('span', 'date', s.pro ? s.year + '歳' : s.year + '年 ' + s.month + '月'), nx = el('span', 'next'), side = el('div', 'side'), cond = el('div', 'cond' + (s.form >= 62 ? ' hot' : s.form < 44 ? ' cold' : ''), '調子'), tell = el('div', 'tell'), word = el('p', '');
      date.append(el('small', '', s.pro ? K.SEASON[s.pro.q] : s.half ? '後半' : '前半')); cond.append(el('b', '', C.formWord(s.form)));
      if (next) nx.append(next.name, el('b', '', next.n ? 'あと' + next.n + 'か月' : s.half || s.pro ? 'このあと！' : '今月')); else nx.hidden = true;
      side.append(points()); if (s.aim) { const n = C.aimNow(s), a = s.aim; side.append(el('span', 'aim' + (n >= a.to ? ' ok' : ''), '冬の目標　' + (a.base ? C.BASE[a.base] : a.count === 'high' ? '追い込む' : '仲間と') + ' ' + n + '／' + a.to)); }
      if (s.pro && s.pro.goal) side.append(el('span', 'aim', fill(K.goalOf(s).t)));
      if (canGrow()) side.append(button('おまかせで育てる', 'sub3', () => act?.(['auto'])));
      tell.append(img(CUT('mori')), word); stage.append(el('div', 'shade'), rider('me'), date, nx, side, cond, tell);
      const panel = el('div', 'panel'), hb = el('div', 'hpbar'), ga = el('div', 'gauge' + (hp < 35 ? ' low' : '')), gi = el('i'), gu = el('u'), risk = el('b'); ga.append(gi, gu); hb.append(el('span', '', '体力'), ga, risk);
      const g = el('div', 'tr'), row = el('div', 'row3'), cards = {};
      const draw = () => {
        for (const k in cards) {
          const b = cards[k], on = k === focus; b.setAttribute('aria-pressed', on); if (k === 'rest') { b.firstChild.textContent = on ? '休む▶' : '休む'; continue; }
          b.querySelector('.get').replaceChildren(...got(C.outlook(s, k, power).pt)); b.querySelector('small').textContent = on ? '押して決定' : '';
        }
        const v = focus && focus !== 'rest' ? C.outlook(s, focus, power) : null, to = 100 - (v ? v.after : focus ? Math.max(0, s.fatigue - C.restOf(s)) : s.fatigue), p = v ? Math.round(v.risk * 100) : 0;
        gi.style.width = Math.min(hp, to) + '%'; gu.style.left = Math.min(hp, to) + '%'; gu.style.width = Math.abs(hp - to) + '%'; gu.className = to > hp ? 'up' : ''; risk.textContent = p ? 'けが ' + p + '％' : Math.round(to) + ''; risk.style.color = p ? 'var(--red)' : '';
        const mate = v && v.shine.map(k => P[k].call).join('と');
        word.textContent = notice || (!focus ? chat : focus === 'rest' ? (s.home.length ? '休むなら、' + s.home.map(k => P[k].call).join('と') + 'に会えるよ' : 'ゆっくり休んで、体力を戻そう')
          : p >= 10 ? 'けがしそうで心配。休まない？' : mate ? mate + 'と、息が合いそう！' : v.word + 'と思う' + (p ? '。けがには気をつけて' : ''));
      };
      const add = (k, b) => { b.onclick = () => { Snd.se('tap'); if (focus === k) return act?.(['go', focus, power]); notice = ''; focus = k; draw(); }; cards[k] = b; };
      Object.entries(C.MENU).forEach(([k, m]) => {
        const b = button('', s.here[k].some(w => C.shines(s, w, k)) ? 'lit' : ''), f = el('span', 'faces'); s.here[k].forEach(w => f.append(face(w, C.shines(s, w, k))));
        if (s.known.includes(C.FINDS[k])) b.append(el('em', '', '素質')); b.append(f, el('b', '', m.name), el('span', 'get'), el('small')); add(k, b); g.append(b);
      });
      const rest = button(''), rf = el('span', 'faces'); s.home.forEach(k => rf.append(face(k))); rest.append(el('b'), rf); add('rest', rest);
      const call = button('誘う', '', () => { const sh = el('div', 'sheet'), l = el('div', 'list'); list.forEach(k => { const b = button('', 'who1', () => act?.(['invite', k])); b.append(face(k, false, 'fc'), el('span', '', P[k].call), el('span', 'soft', C.MENU[C.FAV[k][0]].name)); l.append(b); });
        sh.append(el('b', '', '誰を誘う？'), el('p', 'soft', (s.pro ? '季節' : '月') + 'に1回だけ。選んだ人が、得意な練習に来てくれます。'), l, button('やめる', 'sub3 push', () => sh.remove())); panel.append(sh); }); call.disabled = !list.length;
      row.append(rest, call, seg(Object.entries(C.POWER).map(([k, p]) => [k, p.name]), power, '練習の強さ', k => { power = k; notice = ''; draw(); }));
      panel.append(hb, g, row); $('month').replaceChildren(stage, panel); draw();
      $('month').style.backgroundImage = `url(bg_${s.pro ? (K.abroad(s) ? ['alps', 'euro', 'alps', 'euro'] : ['winter', 'spring', 'pass', 'autumn'])[s.pro.q] : s.month === 7 ? 'camp' : season(s.month)}.jpg)`;
      Snd.bgm('month'); const y = $(tab).scrollTop; RENDER[tab](); show(tab); $(tab).scrollTop = tab === 'month' ? 0 : y; notice = '';
    });
  }
  /* 練習の結果。走る絵の上に、もらった点を出す。b は練習の前の状態 */
  function trained(t, menu, b, bg, text) {
    if (replay()) return;
    return new Promise(res => {
      const box = $('train'), pack = el('div', 'pack'), num = el('div', 'num'), stand = menu === 'climb' || menu === 'sprint', back = el('div', 'bg'); back.style.backgroundImage = `url(bg_${bg}.jpg)`;
      const who = t.shine.length ? t.shine : t.rest ? t.who : [], strip = who.length || t.hurt ? el('div', 'strip' + (t.hurt ? ' x' : '')) : '', parts = [back];
      if (t.rest) pack.append(img(myFace('calm'), 'sit'));
      else {
        const road = el('div', 'road'); road.append(el('i')); pack.append(road);
        const mates = t.who.filter(k => k !== 'mori' && !C.isBoss(k)).slice(0, 3); // 監督と森下は車で付いてくる
        mates.forEach((k, i) => { const r = rider(k); r.style.cssText = `height:${50 - i * 4}%;left:${[46, -14, 22][i]}%;bottom:${14 + i * 5}%;z-index:${3 - i}`; r.firstChild.style.animationDelay = -.23 * (i + 1) + 's'; pack.append(r); });
        const r = rider(stand ? 'stand' : 'hero'); r.style.cssText = `height:64%;left:${mates.length ? 0 : 12}%;bottom:3%;z-index:5`; if (menu === 'sprint') r.firstChild.style.animationDuration = '.55s'; pack.append(r); parts.push(el('div', 'lines'));
      }
      if (strip) { const d = el('div'), names = who.map(k => P[k].call).join('・'); d.append(el('span', 'st', t.hurt ? 'けがをした…' : t.rest ? 'ひと休み' : '息ぴったり！'), t.hurt ? '無理がたたった' : names + (t.rest ? 'に会えた' : 'と、' + C.MENU[menu].name)); strip.append(...(t.hurt ? [] : who.slice(0, 2).map(k => img(k === 'rival' ? 'rival.jpg' : CUT(k)))), d); }
      if (t.rest) num.append(el('b', 'st p', '体力 ＋' + Math.round(b.fatigue - s.fatigue)));
      else Object.keys(C.PT).forEach((k, i) => { if (t.pt[i]) num.append(el('b', 'st ' + 'lbh'[i], C.PT[k] + ' ＋' + t.pt[i])); });
      [...num.children].forEach((e, i) => { e.style.animationDelay = .25 + i * .16 + 's'; });
      const rows = [['体力', 100 - s.fatigue, s.fatigue > 65 ? 'x' : '', Math.round(100 - b.fatigue) + ' → ' + Math.round(100 - s.fatigue)]];
      t.who.slice(0, 3).forEach(k => { const c = C.isBoss(k), n = c ? s.trust : s.bond[k], o = c ? b.trust : b.bond[k]; rows.push([c ? '監督の信頼' : P[k].call + 'との絆', n, 'v', Math.round(o) + ' → ' + Math.round(n)]); });
      const cd = card('', el('p', '', text), bars(el('div', 'bars'), rows), el('p', 'soft', '調子は「' + C.formWord(s.form) + '」'), el('span', 'tap', 'タップで次へ'));
      box.className = 'scr ' + menu; box.replaceChildren(...parts, pack, num, strip, cd); show('train'); Snd.se(t.hurt ? 'bad' : t.shine.length ? 'good' : 'grow');
      setTimeout(() => { box.onclick = () => { box.onclick = null; res(); }; }, 350);
    });
  }
  /* 練習を決めるまで。買う・誘うは何度でもできる */
  async function plan() {
    for (;;) {
      const v = await input(month);
      if (v[0] === 'go') { if (v[1] !== 'rest' && !C.MENU[v[1]]) must([], 0); tab = 'month'; return [v[1], v[2]]; }
      if (v[0] === 'invite') { C.invite(s, v[1]); notice = P[v[1]].call + 'が、' + C.MENU[C.FAV[v[1]][0]].name + 'に来てくれることになった。'; }
      else if (v[0] === 'auto') { const g = C.autoBuy(s); notice = [...g.skill.map(id => '特技' + skill(id) + 'を覚えた'), ...Object.keys(g.ab).map(k => C.BASE[k] + ' ＋' + g.ab[k])].join('　') || '覚えたい特技のために、経験点を残しています。'; if (!replay()) Snd.se('grow'); }
      else { if (!C.buy(s, v[1], v[2])) must([], 0); if (!replay()) Snd.se('grow'); }
    }
  }

  /* ---------- 自分・人・記録 ---------- */
  function me() {
    const st = C.standing(s), n = C.real(s), dl = el('dl');
    [['1時間出し続けられる力', n.ftp + ' W', '長い登りや逃げで効く'], ['体重1kgあたりの力', n.wkg + ' W/kg', '坂の速さはほぼこれで決まる'], ['5秒間の最大の力', n.peak + ' W', '最後の直線の速さ'], ['安静時の心拍', n.pulse + ' 回/分', '持久力がつくほど下がる'], ['身長と体重', n.h + ' cm・' + n.w + ' kg', '成長に合わせて増える'], ['この1年の走行距離', n.km.toLocaleString() + ' km', (s.pro ? '冬' : '4月') + 'に数え直す']]
      .forEach(([a, b, c]) => { const t = el('dt', '', a); t.append(el('small', '', c)); dl.append(t, el('dd', '', b)); });
    const more = el('details', 'card'); more.append(el('summary', '', '詳しく（本物の数値）'), dl);
    const cost = c => { const d = el('span', 'cost'); d.append(...Object.keys(C.PT).map((k, i) => c[i] ? el('span', PTC[k], C.PT[k] + c[i]) : null).filter(Boolean)); return d; };
    const abOf = k => { const d = el('div', 'ab'), m = el('div'), n = el('span', 'n', C.BASE[k]), v = s.base[k], b = button('＋', 'plus', () => act?.(['buy', 'ab', k])); b.setAttribute('aria-label', C.BASE[k] + 'を1上げる'); b.disabled = !C.canBuy(s, 'ab', k); m.append(n, el('b', '', v), ...(s.known.includes(k) ? [el('em', '', '素質')] : []), cost(C.price(s, k))); d.append(letter(v), m, b, el('span', 'does', C.lifts(k).map(x => C.AB[x]).join('・') + 'に効く')); return d; };
    const from = id => { const f = C.SKILLS[id].from; return f === 'do' ? '条件：' + C.SKILLS[id].need : P[f] && known().includes(f) ? P[f].call + 'から教わる' : 'まだ会っていない人から教わる'; };
    const ids = Object.keys(C.SKILLS).filter(id => s.pro || !C.SKILLS[id].pro), by = w => ids.filter(id => C.skillState(s, id) === w), info = el('div', 'info');
    const tell = (id, bad) => {
      const x = (bad ? C.BAD : C.SKILLS)[id], st = bad ? 'bad' : C.skillState(s, id), d = el('div'); d.append(el('b', '', x.name + (st === 'own' ? '（覚えた）' : '')), (st === 'shut' ? from(id) + '。' : '') + x.text); info.replaceChildren(d);
      if (st === 'open' || bad) { const c = bad ? x.cost : C.skillCost(s, id), k = bad ? 'bad' : 'skill', b = button(bad ? '直す' : '覚える', 'sub3', () => act?.(['buy', k, id])); b.disabled = !C.canBuy(s, k, id); b.append(cost(c)); info.append(b); }
    };
    const plates = [], plate = (id, cls, bad) => { const b = button((bad ? C.BAD : C.SKILLS)[id].name, cls, () => { plates.forEach(x => x.setAttribute('aria-pressed', x === b)); tell(id, bad); }); plates.push(b); return b; };
    const sk = el('div'), more2 = el('div'), shut = el('details'); info.append(el('div', '', '特技を押すと、効き目と、覚えるのに要る経験点が出ます。'));
    const group = (box, name, list) => { if (!list.length) return; const g = el('div', 'sk'); g.append(...list); box.append(el('p', 'kind', name), g); }, of = k => id => C.SKILLS[id].kind === k;
    for (const k in C.KINDS) {
      group(sk, C.KINDS[k], [...by('own').filter(of(k)).map(id => plate(id, s.gold.includes(id) ? 'gold' : '')), ...by('open').filter(of(k)).map(id => plate(id, 'can'))]); group(more2, C.KINDS[k], by('shut').filter(of(k)).map(id => plate(id, 'shut')));
    }
    group(sk, '悪い癖', s.bad.map(id => plate(id, 'bad', true))); if (!sk.childElementCount) sk.append(el('p', 'soft', 'まだ、特技はない。人と仲良くなるか、条件を満たすと覚えられる。'));
    shut.append(el('summary', '', 'まだ覚えられない特技（' + by('shut').length + '）'), more2);
    const top = el('div', 'top'), nm = el('div'), bd = el('div', 'badge', s.pro ? 'チーム内' : '部内'), all = C.overall(s), up = (Math.max(2, Math.floor(all / 10)) + 1) * 10;
    nm.append(el('span', 'st', s.name), el('span', 'tag', s.year + (s.pro ? '歳・' : '年・') + C.TYPES[s.type].name)); bd.append(el('b', '', st.rank + '番手'), C.roleName(s)); top.append(img(myFace('grit'), 'me'), nm, points(), bd);
    const abs = el('div', 'abs'), tot = el('div', 'ab'), td = el('div', '', '総合'), auto = button('おまかせで育てる', 'go', () => act?.(['auto'])); abs.append(...Object.keys(C.BASE).map(abOf));
    td.append(el('b', '', Math.floor(all))); tot.append(letter(all), td, el('span', 'soft', all >= 90 ? '最高の評価' : 'あと' + Math.ceil(up - all) + 'で' + grade(up))); auto.disabled = !canGrow();
    $('me').replaceChildren(top, ...(notice ? [el('p', 'notice', notice)] : []), abs, auto, ...(s.pro ? [Pro.contract()] : []), scenes(tot), traits(), card('特技', el('p', 'soft', '青は覚えた特技、金は強い特技、赤は悪い癖、点線は覚えられる特技。'), sk, info, shut),
      card('体と心', bars(el('div', 'bars'), [['体力', 100 - s.fatigue, s.fatigue > 65 ? 'x' : ''], ['調子', s.form, 'w', C.formWord(s.form)], ['監督の信頼', s.trust, 'v'], ...(s.pro ? [['心', s.mind, s.mind < 30 ? 'x' : '', s.mind < 30 ? '重い' : s.mind < 55 ? '少し疲れた' : '元気']] : [])]), el('p', 'soft', st.role === 'ace' ? 'チームが、自分を勝たせるために走る。' : st.role === 'sub' ? '大会には出られない。補給と下見でチームを助ける。欠員が出れば出番が来る。' : '仲間の先頭で、エースを助ける。いちばん高い力で、任される仕事が決まる。')),
      more, card('音', sounds()));
  }
  /* 場面の強さ。育てる力から決まるので、ここには＋が無い */
  function scenes(...foot) {
    const g = el('div', 'fit'); Object.keys(C.AB).forEach(k => { const d = el('div'); d.append(letter(s.ab[k]), el('b', '', C.AB[k] + ' ' + Math.round(s.ab[k])), el('small', '', C.MIX[k].map(x => C.BASE[x]).join('＋'))); g.append(d); });
    return card('場面の強さ', el('p', 'soft', '育てた力2つの平均で決まる。レースと賭けの見込みは、これで変わる。'), g, ...foot);
  }
  function traits() {
    const g = el('div', 'trait'); Object.keys(C.SLOTS).forEach(k => { const ok = s.found.includes(k), T = C.TRAITS[s.trait[k]], d = el('div', ok ? k : 'none'), x = el('div'), w = s.twist[k]; x.append(el('b', '', ok ? T.name + (w ? '・' + T[w][0] : '') : '？？？'), el('small', '', ok ? T.text + (w ? '。' + T[w][1] : '') : k === 'mind' ? '練習を続けるうちに分かる' : 'レースに出るうちに分かる')); d.append(el('span', '', C.SLOTS[k]), x); g.append(d); });
    return card('特性', el('p', 'soft', '生まれつきのもの。遊ぶうちに、伸ばし方を1度だけ選べる。'), g);
  }
  const traitLines = id => [C.TRAITS[id].say, '森下が、記録帳に書きこんだ。' + C.SLOTS[C.TRAITS[id].slot] + 'の特性「' + C.TRAITS[id].name + '」が分かった！　' + C.TRAITS[id].text + '。'];
  function sounds() {
    const d = el('div', 'seg'); [['bgm', '曲'], ['se', '効果音']].forEach(([k, n]) => { const b = button('', '', () => { meta[k] = meta[k] ? 0 : 1; Snd.set(meta); keepMeta(); put(); }), put = () => { b.textContent = n + (meta[k] ? '：あり' : '：なし'); b.setAttribute('aria-pressed', !!meta[k]); }; put(); d.append(b); }); return d;
  }
  const known = () => Object.keys(P).filter(k => ['hayase', 'ace', 'mori', 'coach', 'mother'].includes(k) || s.pro && s.pro.mates.includes(k) || s.met.some(e => e.who === k));
  let folk = null;
  function people() {
    const ks = known(), g = el('div', 'folk'), box = el('div'); if (!ks.includes(folk)) folk = ks[0];
    const tell = k => {
      const log = s.met.filter(e => e.who === k), n = C.ARC[k] ? C.ARC[k].length : 0, id = C.skillOf(k), st = id && C.skillState(s, id), m = el('details');
      const c = card(nameOf(k), el('p', 'soft', P[k].text), ...(s.fate && s.fate[k] ? [el('p', '', fill(K.T.FATE[k][s.fate[k]][0]))] : []), bars(el('div', 'bars'), [C.isBoss(k) ? ['信頼', s.trust, 'v'] : ['絆', C.bondOf(s, k), 'v'], ...(n ? [['2人の話', (s.arc[k] || 0) / n * 100, '', (s.arc[k] || 0) + '／' + n]] : [])]));
      if (C.FAV[k]) c.append(el('p', 'soft', '得意な練習：' + C.FAV[k].map(m => C.MENU[m].name).join('・') + (C.bondOf(s, k) >= 55 ? '（一緒だと、大きく伸びる）' : '（' + (C.isBoss(k) ? '信頼' : '絆') + '55から、大きく伸びる）')));
      if (id) { const w = el('div', 'sk'), b = el('button', st === 'shut' ? 'shut' : st === 'open' ? 'can' : s.gold.includes(id) ? 'gold' : '', st === 'shut' ? '特技はまだ' : C.SKILLS[id].name + (st === 'own' ? '' : '（覚えられる）')); b.disabled = true; w.append(b); c.append(w); }
      if (log.length) { const ul = el('ul', 'tl'); log.forEach(e => ul.append(el('li', '', K.when(e.y, e.m) + '　' + e.ti))); m.append(el('summary', '', 'これまでの出来事（' + log.length + '）'), ul); c.append(m); }
      box.replaceChildren(c); [...g.children].forEach(b => b.setAttribute('aria-pressed', b.dataset.k === k));
    };
    ks.forEach(k => { const b = button('', k === 'rival' ? 'r' : '', () => { folk = k; tell(k); $('people').scrollTop = 0; }), n = el('span', '', k === 'ob' ? nameOf(k) : P[k].call), id = C.skillOf(k); b.dataset.k = k; n.append(bar(C.bondOf(s, k), 'v')); b.append(img(k === 'rival' ? 'rival.jpg' : CUT(k)), n); if (id && s.own.includes(id)) b.append(el('em', '', '特技')); g.append(b); });
    $('people').replaceChildren(el('h2', '', '出会った人'), box, g); tell(folk);
  }
  function years() {
    return [...new Set(s.log.map(e => e.y))].sort((a, b) => b - a).map(y => { const ul = el('ul', 'tl'); s.log.filter(e => e.y === y).forEach(e => ul.append(el('li', /[^0-9]1位|エースになる|進路|区間優勝|賞を取る/.test(e.t) ? 'w' : '', (y < 18 ? e.m + '月' : K.SEASON[K.MONTH.indexOf(e.m)]) + '　' + e.t))); return card(y < 18 ? '高校' + y + '年生' : y + '歳', ul); });
  }
  const nums = rows => { const d = el('div', 'nums'); rows.forEach(([n, v]) => { const c = el('div', 'card'); c.append(el('b', '', v), n); d.append(c); }); return d; };
  const totals = () => nums([['出走', s.results.filter(o => o.me).length], ['優勝', s.results.filter(o => o.me === 1 && o.id !== 'bye').length], ['仲間を勝たせた', s.results.filter(o => o.mode === 'lead' && o.ace === 1).length]]);
  /* 3位以内の賞状。自分の順位か、支えて送り出したエースの順位 */
  function prizes() {
    const d = el('div', 'prize'), put = (o, n, by) => { if (!n || n > 3) return; const c = el('div', '', o.name.split('　')[0]); c.append(el('b', '', n === 1 ? '優勝' : '第' + n + '位'), by); d.prepend(c); };
    s.results.forEach(o => o.mode === 'lead' && o.ace ? put(o, o.ace, P[o.A].call + 'を支えて') : put(o, o.me, s.name)); return d.childElementCount ? [d] : [];
  }
  function record() {
    $('record').replaceChildren(el('h2', '', '記録'), totals(), ...prizes(), ...(C.CASES[s.plan].text ? [card(C.CASES[s.plan].name, el('p', 'soft', C.CASES[s.plan].text))] : []), ...(s.log.length ? years() : [el('p', 'soft', 'レースに出ると、ここに年表ができていきます。')]));
  }
  const RENDER = { month() {}, me, people, record };
  Object.entries(TABS).forEach(([k, n]) => { const b = button(n, '', () => { tab = k; RENDER[k](); show(k); }); b.dataset.t = k; $('nav').append(b); });

  /* ---------- レース ---------- */
  /* 断面図の下地。返すのは、位置（0〜1）から画面の場所を出す式と、塗る道具 */
  function terrain(c, pr) {
    const w = c.clientWidth, h = c.clientHeight, d = Math.min(devicePixelRatio || 1, 2), g = c.getContext('2d');
    c.width = w * d; c.height = h * d; g.setTransform(d, 0, 0, d, 0, 0);
    const X = x => 8 + x * (w - 22), Y = x => { const i = Math.min(pr.length - 2, Math.floor(x * (pr.length - 1))), t = x * (pr.length - 1) - i; return h - 8 - (pr[i] + (pr[i + 1] - pr[i]) * t * t * (3 - 2 * t)) * (h - 34); };
    const hill = (e, col) => { g.beginPath(); g.moveTo(X(0), h); for (let i = 0; i <= 90; i++) g.lineTo(X(e * i / 90), Y(e * i / 90)); g.lineTo(X(e), h); g.fillStyle = col; g.fill(); };
    hill(1, '#a9d6a0'); return { g, X, Y, hill, h };
  }
  function profile() {
    const q = km / race.km, { g, X, Y, hill } = terrain($('prof'), race.prof); hill(q, '#4d9a45');
    g.fillStyle = '#14323a'; r.road.forEach(b => { if (b.km > km) { g.beginPath(); g.arc(X(b.km / race.km), Y(b.km / race.km), 3, 0, 7); g.fill(); } });
    g.fillRect(X(1) - 1, Y(1) - 16, 2, 16); g.fillStyle = '#ff8a1f'; g.beginPath(); g.moveTo(X(1), Y(1) - 16); g.lineTo(X(1) + 10, Y(1) - 11); g.lineTo(X(1), Y(1) - 6); g.fill();
    g.beginPath(); g.arc(X(q), Y(q) - 7, 7, 0, 7); g.fillStyle = '#12806f'; g.fill(); g.lineWidth = 2.5; g.strokeStyle = '#fff'; g.stroke();
    const rest = race.km - km; $('rkm').textContent = rest <= 0 ? 'ゴール' : race.tour ? (rest < 1 ? '最終日' : '残り ' + Math.ceil(rest) + '日') : '残り ' + rest.toFixed(rest < 1 ? 1 : 0) + ' km';
    const rows = r.role === 'sub' ? [] : [['自分の脚', r.legs, r.legs < 25 ? 'x' : 'w']];
    if (r.role === 'ace') rows.push(['仲間の力', r.team]);
    else if (r.role) { const p = r.ace / race.need * 100; rows.push([fill('{A}の余力'), p, '', p >= 85 ? '勝てる' : p >= 65 ? '十分' : p >= 45 ? 'もう少し' : '苦しい']); }
    bars($('rbars'), rows); if (r.role === 'sub') return;
    const place = C.placeOf(s, r), lag = C.behind(place), cell = (n, v) => { const c = el('span'); c.append(n, el('b', '', v)); return c; }; $('where').replaceChildren(cell('いま', place + '番手'), cell('先頭との差', lag ? lag + '秒' : 'なし'), ...(r.tac ? [cell('作戦', (race.tour ? window.ProRace.TACTICS : C.ROAD.TACTICS)[r.tac.k].name)] : []));
  }
  async function log(text, cls) {
    if (replay()) return;
    showRace(); const box = $('log'); [...box.children].forEach(p => p.classList.add('old')); box.append(el('p', cls, fill(text)));
    while (box.children.length > 5) box.firstChild.remove();
    await wait(700 + text.length * 42);
  }
  async function ride(to) {
    if (replay()) { km = to; return; }
    showRace();
    const from = km, t0 = performance.now(), id = setInterval(() => { km = from + (to - from) * Math.min(1, (performance.now() - t0) / 1450); profile(); Snd.ride({ v: 7, legs: r.legs, left: null }); }, 33);
    await wait(1500); clearInterval(id); Snd.ride(null); km = to; profile();
  }
  async function ask(b) {
    const opts = b.opts.filter(o => C.able(s, r, o));
    const [i, sp] = await input(() => new Promise(res => {
      showRace(); let sp = 'mid'; const list = el('div', 'opts'), q = el('p', '', fill(b.q)), bless = b.final && C.blessed(s, r); q.id = 'q'; profile();
      const draw = () => list.replaceChildren(...opts.map((o, i) => {
        const go = () => { $('ask').replaceChildren(); res([i, sp]); };
        if (!o.ab) { const bt = button(fill(o.t), o.luck ? 'o d' : 'o', go); if (o.tac || o.luck) { const m = el('div', 'm'); m.append(el('span', '', o.tac ? o.text + '（' + o.fit + '）' : '運にまかせる'), el('b', '', o.tac ? o.word : '五分')); bt.append(m); } return bt; }
        const no = o.disobey && !bless, p = C.chance(s, r, o, sp), m = el('div', 'm'), c = C.costOf(s, r, o, sp), bt = button(fill(o.t), no ? 'o d' : o.skill ? 'o s' : 'o', go);
        m.append(el('span', '', C.AB[o.ab] + 'で勝負' + (c ? '　脚 −' + c : '') + (o.mate ? '　仲間の力 −' + o.mate : '') + (no ? '　指示に逆らう' : '') + (o.skill ? '　特技' + skill(o.skill) : '')), el('b', '', s.ab.read >= 34 ? '見込み ' + Math.round(p * 100) + '％' : C.word(p)));
        bt.append(m); return bt;
      }));
      draw(); $('ask').replaceChildren(q, ...(opts.some(o => o.cost) ? [seg(Object.entries(C.SPEND).map(([k, v]) => [k, '脚 ' + v.name]), sp, '脚の使い方', k => { sp = k; draw(); })] : []), list);
    }));
    return [must(opts, i), sp];
  }
  async function play3d(o) {
    if (!scene || replay()) return;
    show('d3'); if (o.type !== 'lead') Snd.hush(); else Snd.se('kick'); const other = r.id === 'may' || r.id === 'city', foe = race.pro ? (race.foe === 'rival' ? 'kiryu' : race.foe) : !race.noRival && !other ? 'kiryu' : 'kurosawa', name = other ? '先頭の選手' : rivalOf(), cams = $('cams'); // 桐生の出ない大会では、黄緑の選手を相手にする
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    await scene.play({ ...o, env: race.env || 'clear', pro: !!race.pro, ace: r.A === 'rival' ? 'kiryu' : r.A, rival: foe, se: k => Snd.se(k), rivalName: name, aceName: r.A ? P[r.A].call.replace('先輩', '') : '', meName: (s.pro ? '' : s.year + '年・') + s.name, senior: r.A === 'ace' && !s.pro, say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && c[2] === k; if (on) { e.querySelector('i').textContent = k === 'H' ? s.name : k === 'R' ? name : P[r.A].call; e.querySelector('b').textContent = c[3]; } e.classList.toggle('on', on); } },
      hud: h => {
        $('left').textContent = h.left === null ? '最後の峠' : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m';
        $('gap').textContent = (h.who === 5 ? P[r.A].call + ' ' : '') + (h.over ? h.place + '位' : h.place + '番手') + (h.over || h.lag === null || h.lag < .05 ? '' : '　先頭と ' + h.lag.toFixed(1) + ' 秒');
        Snd.ride({ v: h.v, legs: r.legs, left: h.left });
      } });
    Snd.ride(null); show('race'); profile();
  }
  const ORDER = { ace: '監督「エースは{me}。お前のレースだ。仲間を、うまく使え」', mate: '監督「エースは{A}。{me}は、' };
  async function runRace(id, short) {
    race = C.RACES[id]; r = C.startRace(s, id, rng, short); if (!replay()) Snd.bgm('race'); km = 0;
    if (race.pro) { await say(race.bg, null, [...(short ? race.intro.slice(0, 1) : race.intro), ...Pro.lead(race, r), race.target + (race.tour ? '。' + race.km + '日間のうち、大事な日だけを走る' : '')]); if (r.day) await say(Pro.room(), 'mori', Pro.memo(r, race)); }
    else await say(race.solo ? race.bg : 'school', race.solo ? 'mori' : 'coach', [...race.intro,
      ...(!r.role ? [] : r.role === 'sub' ? ['監督「今回は{A}がエースだ。{me}、お前の目と声を貸せ」'] : r.role === 'ace' ? [ORDER.ace]
        : [(r.called ? '前の晩、部員の1人が熱を出した。監督「{me}、出番だ。準備はできているな」' : ORDER.mate + C.roleName(s) + 'だ。脚を、最後まで残させろ」')]), race.target]);
    if (r.day && !race.pro) await say(race.solo ? race.bg : 'school', 'mori', memo());
    if (!replay()) { show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); $('ask').replaceChildren(); profile(); }
    $('race').onclick = e => { if (wake && !e.target.closest('button')) wake(); };
    let o, sp, ok = true, film = Math.random() < .5 ? 1 : 2; const mids = race.big ? film : 1; let seen = 0;
    for (let b; (b = C.nextBeat(s, r));) {
      await ride(b.km); if (b.final) { if (!replay()) Snd.bgm('climb'); } for (const l of b.say) await log(l);
      if (b.clue) await log('気づいた：' + fill(b.clue), 'tip'); if (b.tell) await log(b.tell, r.mark > 0 ? 'good' : 'bad');
      if (b.final && r.role === 'mate' && C.kind(id) !== 'pref' && C.blessed(s, r)) await log(r.A === 'asahina' && !s.pro ? '朝比奈が振り返った。「主将が行ってください。脚、残ってますよね」' : '{A}が振り返った。「…お前が行け。脚、残ってるんだろ」');
      else if (b.final && !race.bye) await log(r.role === 'ace' ? '監督の声。「ここからは、お前が決めろ」' : '監督の声。「{A}で行け。お前は、全部使い切れ」');
      if (b.omen && !replay()) Snd.se('heart');
      [o, sp] = await ask(b); const v = C.decide(s, r, o, sp, rng); ok = v.ok; if (v.glow) await flash(v.glow);
      if (b.final) break;
      await log('「' + o.t + '」');
      if (b.mid && ++seen === mids && r.role !== 'sub') await play3d(o.job ? { type: 'wind', ok, from: v.from, to: v.to } : { type: !ok ? 'crack' : v.to < v.from - 2 ? 'rise' : 'hold', from: v.from, to: ok ? v.to : Math.max(v.to, v.from + 2) });
      if (b.rival) await play3d(v.scene ? { type: 'follow', ok, withAce: !!o.job, from: v.from, to: v.to } : { type: ok ? 'hold' : 'crack', from: v.from, to: ok ? v.to : Math.max(v.to, v.from + 2) });
      if (!replay()) { profile(); if (o.ab || o.luck) Snd.se(ok ? 'good' : 'bad'); } await log(v.text, !o.ab && !o.luck ? '' : ok ? 'good' : 'bad'); if (v.won) await log('この日の1位でゴール！　区間優勝だ。', 'tip'); if (v.out) await log(v.out, 'bad');
    }
    if (!r.dnf) await ride(race.km);
    const from = C.placeOf(s, r), out = C.finish(s, r, o, ok, rng), end = { rank: out.me, field: race.field, from, sprint: o.ab === 'sprint' };
    if (r.role !== 'sub' && !r.dnf) await play3d(out.mode === 'lead' ? { ...end, type: 'lead', rank: out.ace, me: out.me } : { ...end, type: 'self' });
    $('race').onclick = null; Snd.ride(null); if (!replay()) Snd.bgm('result'); await result(out); await review(race.bye ? null : C.review(r, out)); await (race.pro ? Pro.after(out, race) : after(out)); race = r = null;
  }
  /* 走る前の、森下のメモ。その日の条件・相手の調子・合いそうな作戦 */
  function memo() {
    const D = C.ROAD.DAYS[r.day], hot = s.wave, say3 = v => v > 0 ? '絶好調らしい' : v < 0 ? '調子を落としているみたい' : 'いつもどおり', best = r.road[0].opts.reduce((a, o) => o.v > a.v ? o : a);
    const foe = race.noRival ? '黒沢は、' + say3(hot.kurosawa) : race.solo ? (C.nth(s) < 7 ? '' : '大河内は、' + say3(hot.ogochi) + '。神代は、' + say3(hot.kamishiro)) : s.bond.rival >= 55 ? '桐生は、また速くなってる。{me}と競るたびに、伸びてるよ' : '桐生は、いつもどおり速い';
    return ['森下が、記録帳のメモを読み上げた。「' + D.memo + '」', ...(foe ? ['「' + foe + '」'] : []), ...(C.nth(s) > 1 ? ['森下が、こちらを見て付け足した。' + C.REACT[s.trait[s.found[s.results.length % s.found.length]]].race] : []), '「今日の{me}なら、“' + best.t + '”が合うと思う。…決めるのは、{me}だけど」'];
  }
  /* 特技が効いた瞬間。名前と音、人からもらった特技はその人の顔とひと言 */
  async function flash(id) {
    if (replay()) return; const from = C.SKILLS[id].from, who = P[from] ? from : null, f = $('flash'); showRace(); f.replaceChildren();
    if (who) { const i = el('img'); i.src = pic(who); i.alt = ''; f.append(i); }
    const d = el('div'); d.append(el('b', s.gold.includes(id) ? 'gold' : '', C.SKILLS[id].name), el('span', '', who ? P[who].call + C.ROAD.VOICE[who] : '特技が効いた！')); f.append(d); f.hidden = false; Snd.se('skill'); await wait(who ? 1900 : 1300); f.hidden = true;
  }
  /* 開き直して同じ場面から始めるとき、レースの画面を出し直す */
  function showRace() { if (!replay() && $('race').hidden) { Snd.bgm('race'); show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); profile(); } }

  const VERDICT = {
    may: ['目標の20位以内に入った。森下の記録帳に、花まるがついた。', '目標には届かなかった。でも、坂の苦しさは体が覚えた。'],
    pref: ['3位以内。夏の全国への切符をつかんだ！', '3位以内に届かなかった。三枝先輩の全国は、ここで終わった。'],
    pref2: ['3位以内。緑のジャージが、全国へ行く！', '3位以内に届かなかった。早瀬は、しばらくゴールから動かなかった。'],
    pref3: ['3位以内。最後の夏は、まだ終わらない！', '3位以内に届かなかった。3年間の夏が、県の中で終わった。'],
    nat: ['8位以内、入賞。表彰台の端で、緑のジャージが光った。', '入賞には届かなかった。それでも、全国の坂を最後まで登りきった。'],
    last: ['小さな大会の、小さな表彰台。先輩は、子どものように笑った。', '表彰台には届かなかった。先輩は、ゴールのあとも長く空を見ていた。'],
    last2: ['小さな表彰台。早瀬がつぶやいた。「来年は、もっとでかいのに乗る」', '表彰台には届かなかった。蝉の声だけが、やけに大きい。'],
    last3: ['最後の表彰台は、手作りの木の台だった。いちばん、うれしい台だった。', '表彰台には届かなかった。拍手をしてくれたのは、知っている顔ばかりだった。'],
    short: ['目標達成。積み上げた距離は、うそをつかなかった。', '目標には届かなかった。何が足りないかは、もう分かっている。'],
  };
  function result(o) {
    if (replay()) return;
    return new Promise(res => {
      show('result'); const self = o.me && (o.mode !== 'lead' || !o.ace), kd = C.kind(o.id), top = el('div', 'top' + (o.good ? '' : ' sad')), rk = o.dnf ? 0 : self ? o.me : o.ace || o.best, big = el('p', 'big' + (rk === 1 ? ' w' : rk ? '' : ' out'), rk || '棄権'), rows = [];
      if (rk) big.append(el('small', '', '位')); top.append(img(myFace(o.dnf ? 'sad' : rk === 1 || race.bye ? 'joy' : o.good ? 'calm' : 'sad'), 'me'), el('h2', '', o.name), big);
      if (o.me) rows.push([s.name, o.me + '位']); else if (o.dnf) rows.push([s.name, '棄権']); if (o.ace) rows.push([P[o.A].call, o.ace + '位']); if (o.stages) rows.push(['区間優勝', o.stages + '回']); rows.push(['参加', o.field + '人']);
      const v = VERDICT[o.id] || VERDICT[kd] || VERDICT.short, more = []; if (o.grow) { const d = el('div', 'chips'); d.append(el('span', 'chip leg', '脚 ＋' + o.grow), el('span', 'chip body', '体 ＋' + Math.round(o.grow / 2))); more.push(card('桐生と競り合って、強くなった', d)); }
      $('result').replaceChildren(top, nums(rows), card(race.bye ? '最後のゴール' : o.good ? (race.pro ? '役目を果たした！' : '目標達成！') : race.pro ? '届かなかった' : '目標に届かず', el('p', '', race.pro ? Pro.verdict(o, race) : kd === 'nat' && o.best === 1 ? '山あいの無名校が、日本一になった。' : (race.solo && o.id !== 'may' ? VERDICT.short : v)[o.good ? 0 : 1])), ...more, button('次へ', 'go push', res));
    });
  }
  /* レースの振り返り。選んだ場面を断面図に並べ、いちばん響いた場面と、次に育てる力を1枚で見せる */
  function adviceOf(v) {
    const k = v.key, up = C.MIX[k.ab].map(x => C.BASE[x]).join('か');
    return v.why === 'win' ? (k.p < .5 ? '「見込み' + Math.round(k.p * 100) + '％を、決めたね。…鳥肌、立っちゃった」' : '「狙いどおり。' + C.AB[k.ab] + 'で勝負したのが、正解だった」')
      : v.why === 'clean' ? '「全部、うまくいってた。相手がもっと強かっただけ。' + up + 'を上げて、もう1度行こう」'
      : v.why === 'luck' ? '「見込み' + Math.round(k.p * 100) + '％を、外しただけ。選び方は合ってたよ。次は取れる」'
      : v.why === 'legs' ? '「脚が、もう残ってなかった。スタミナを育てるか、途中で脚を控えめに使ってみて」'
      : v.why === 'form' ? '「今日は調子が落ちてた。レースの前の' + (s.pro ? '季節' : '半月') + 'は、休んで体力を戻そう」' : '「' + up + 'を育てると、届くよ」';
  }
  function review(v) {
    if (!v || replay()) return;
    if (v.short) return say(s.pro ? Pro.room() : 'school', 'mori', ['森下が、記録帳を見せてくれた。' + adviceOf(v)]);
    return new Promise(res => {
      const k = v.key, cv = el('canvas', 'cv'), box = el('div', 'card key ' + (k.ok ? 'ok' : 'ng')), left = race.km - k.km, chips = el('div', 'chips'), tell = el('div', 'tell'), list = el('ol', 'pts2');
      box.append(el('small', '', 'いちばん響いた場面'), el('b', '', (left < 1 ? 'ゴール前' : race.tour ? Math.round(k.km) + '日目' : '残り' + Math.round(left) + 'km') + '、' + fill(k.q)),
        el('p', '', v.why === 'win' || v.why === 'clean' ? C.AB[k.ab] + k.have + 'で勝負して、うまくいった。見込みは' + Math.round(k.p * 100) + '％' : k.need > k.have ? C.AB[k.ab] + k.have + 'に対して、必要だったのは' + k.need : C.AB[k.ab] + k.have + 'は足りていた。見込みは' + Math.round(k.p * 100) + '％'));
      v.points.forEach((x, i) => { const li = el('li', x.ok ? 'ok' : 'ng'); li.append(el('i', '', i + 1), el('span', '', fill(x.q)), el('b', '', C.AB[x.ab] + (x.ok ? ' ○' : ' ×'))); list.append(li); });
      v.glow.forEach(id => chips.append(el('span', 'chip leg', '特技 ' + C.SKILLS[id].name))); v.born.filter(id => s.found.includes(C.TRAITS[id].slot)).forEach(id => chips.append(el('span', 'chip head_', '特性 ' + C.TRAITS[id].name)));
      tell.append(img(CUT('mori')), el('p', '', adviceOf(v)));
      $('result').replaceChildren(el('h2', '', 'レースの振り返り'), card('', cv, list), box, ...(chips.childElementCount ? [card('効いた力', chips)] : []), tell, button('次へ', 'go push', res)); show('result');
      const { g, X, Y } = terrain(cv, race.prof); g.textAlign = 'center'; g.font = '800 13px sans-serif';
      v.points.forEach((x, i) => { const q = Math.min(1, x.km / race.km), y = Math.max(13, Y(q) - 11); g.beginPath(); g.arc(X(q), y, x === k ? 12 : 9, 0, 7); g.fillStyle = x.ok ? '#12806f' : '#c43d3d'; g.fill(); g.lineWidth = x === k ? 3 : 2; g.strokeStyle = x === k ? '#ffd43b' : '#fff'; g.stroke(); g.fillStyle = '#fff'; g.fillText(i + 1, X(q), y + 5); });
    });
  }
  const LEAD = {
    ace: [['「見たか！ おれ、勝ったぞ！」', '先輩は自転車を放り出して、真っ先にこちらへ走ってきた。', '「お前の背中、でかかったよ」'], ['「悪い。届かなかった」', '先輩は謝って、それから背中をたたいた。「でも、最高の発射だった」']],
    hayase: [['「勝った！　勝ったぞ、{me}！」', '早瀬が叫びながら飛びついてきて、2人で芝生に転がった。', '「おれだけの勝ちじゃねえからな。半分、持ってけ」'], ['「…足りなかった」', '早瀬は、しばらくヘルメットを取らなかった。', '「次は、お前の前も後ろも、全部おれが守る」']],
    asahina: [['「勝ちました」。朝比奈の声が、少し裏返っている。', '「1人だったら、あの坂で飽きてました。…前に、主将がいたので」'], ['「すみません」と言いかけた朝比奈が、首を振った。', '「違いますね。ありがとうございました、です」']],
    kijima: [['「おれが、1番…？」。木島は、その場に座りこんで泣いた。'], ['「すみません！　次は、もっと粘ります！」。木島の声が、山に響いた。']],
  };
  const RIVAL = [['「…名前、もう一度聞かせろ。次は、忘れない」', '「同じ1年か」。桐生は、初めてこちらを正面から見た。'], ['「負けた。…悔しいって、こういう感じだったな」', '「去年より近い。…来年が、少し楽しみになった」'], ['「お前に負けるなら、いいや。…うそだ。死ぬほど悔しい」', '「勝った。でも、お前から逃げ切るのは、もうこりごりだ」']];
  async function after(o) {
    const w = o.me === 1, tr = s.trait[s.found[(s.results.length + 1) % s.found.length]];
    await mates(o); if (C.nth(s) > 1 && !o.dnf && o.role !== 'sub') await say('pass', o.A && o.A !== 'ace' ? o.A : 'hayase', [C.REACT[tr][o.good || w ? 'win' : 'lose']]);
  }
  async function mates(o) {
    const w = o.me === 1;
    if (o.dnf) { await say('school', C.away(s) ? 'mori' : 'coach', C.away(s) ? ['「無事でよかった。…記録帳には、“次”って書いておくね」'] : ['監督は、怒らなかった。「やめる勇気も、脚のうちだ」', '「前ぶれは、あったはずだ。次は、聞いてやれ」']); if (race.solo) return; return say('school', o.A, [o.ace <= 3 ? '「お前の分まで、踏んできた」。{A}の声は、かれていた。' : '「1人減ると、あんなに風が重いんだな」。{A}は、そう言って隣に座った。']); }
    if (race.solo) return say('school', C.away(s) ? 'mori' : 'coach', [C.away(s) ? (o.good ? '「監督に電話したよ。『…よし』だって。あの『よし』、久しぶりに聞いた」' : '「監督に電話したよ。『どこで遅れたか、3つ書いて持ってこい』だって」') : o.id === 'may' ? (o.good ? '「悪くない。6月は、県予選だ」' : '「負け方を覚えたか。6月は、県予選だ」') : o.good ? C.pickOf(rng, ['「…よし」。監督の「よし」は、年に3回しか出ない。', '「今の走りを忘れるな。体で覚えておけ」']) : C.pickOf(rng, ['「どこで遅れたか、3つ書いて持ってこい」', '「負けた日の練習が、いちばん身になる」'])]);
    if (o.role === 'sub') await say('school', o.A, [o.best <= 3 ? '「見えてたよ、沿道の声。…あれがなきゃ、最後まで行けなかった」' : '「せっかく調べてもらったのに、悪い」。{A}は、紙を丁寧に折りたたんだ。']);
    else if (o.mode === 'lead') await say('pass', o.A, LEAD[o.A][o.ace === 1 ? 0 : 1]);
    else if (o.role === 'ace') await say('pass', o.A, w ? ['いちばん先に抱きついてきたのは、{A}だった。', '「やったな、エース！」'] : ['{A}が、黙って水をかけてくれた。涙と、区別がつかなくなった。']);
    else if (o.blessed) await say('pass', o.A, w ? ['{A}が泣いている。自分が勝ったときより、ずっと。'] : ['「負けたなあ」。{A}は、なぜか満足そうだった。']);
    else await say('school', 'coach', w ? ['監督は表彰台を見ない。「勝ったな。…それで、{A}はどこだ」', '拍手の中で、緑のジャージだけが静かだった。'] : ['「指示を破って、負けた。覚えておけ」', '帰りの車で、誰も口を開かなかった。']);
    if (!race.noRival && o.mode === 'self') await say('pass', 'rival', [RIVAL[s.year - 1][w ? 0 : 1]]);
  }

  /* ---------- 半月 ---------- */
  const TRAIN = { spring: ['桜の残る川沿いを、列になって走る。', '新しい季節の風は、まだ少し冷たい。'], pass: ['学校の裏の峠を、毎日2本。', '田植えの済んだ田んぼに、自転車の影が並んで映る。', '放課後の峠道。ガードレールの向こうに、町の灯りがともる。'], autumn: ['落ち葉を踏む音が、車輪の下で鳴る。', '日が短くなった。帰り道は、いつも誰かのライトの後ろだ。'], winter: ['指の感覚がなくなるまで、平らな道を走りこむ。', '雪で外に出られない日は、体育館の隅で3時間、回し続けた。'] };
  /* 練習を1回：顔ぶれ → 選ぶ → 結果 → 気づいたこと。text は背景に合わせた文 */
  async function practice(bg, text, camp) {
    C.gather(s, rng); const [menu, power] = await plan(), b = copy(), t = C.train(s, menu, power, rng), mates = t.who.map(k => P[k].call).join('・'), lines = [], span = s.pro ? '季節' : '半月';
    text = t.rest ? '走らない' + span + '。体の奥の重さが、少しずつ抜けていった。' : t.hurt ? '練習の終わりに、膝の裏へ鋭い痛みが走った。' + (s.pro ? '' : '無理がたたって、休むことになった。') : text();
    await trained(t, menu, b, bg, text + (mates ? '（' + mates + 'と一緒）' : ''));
    if (t.bad) lines.push(badLine(t.bad)); t.taught.forEach(g => lines.push(taughtLine(g))); t.open.forEach(id => lines.push(openLine(id)));
    const found = t.hint || (camp && s.talent.some(k => !s.known.includes(k)) ? C.reveal(s, s.talent.find(k => !s.known.includes(k))) : null);
    if (found) lines.push(...(s.pro ? [] : [found.text]), '「' + C.BASE[found.ab] + '」の素質に気づいた！　少ない経験点で伸ばせるようになった。');
    if (t.trait) lines.push(...traitLines(t.trait));
    if (lines.length) await say(bg, t.shine[0] || (t.rest ? t.who[0] : null) || null, lines);
    return { t };
  }
  async function halfMonth() {
    const camp = s.month === 7, bg = camp ? 'camp' : season(s.month), first = !s.half;
    if (first && C.nth(s) === 0) await intro();
    if (first && s.year > 1 && s.month === 4) await say('spring', null, [s.year === 2 ? '2年の春。後ろを走っていたはずが、後ろに誰かがいる。' : '3年の春。部室のいちばん奥のロッカーが、自分の場所になった。', ...(s.year === 2 && s.plan === 'nocoach' ? ['校門に、杖をついた監督が立っていた。「…ただいま、だ」'] : []), '部内 ' + C.standing(s).rank + '番手。今年の{me}は、「' + C.roleName(s) + '」から始まる。']);
    if (first && s.month === 12) await winter();
    const was = C.standing(s).role, { t } = await practice(bg, () => camp ? '標高1000メートルの合宿所。朝も昼も夕方も、坂。' : C.pickOf(rng, TRAIN[bg]), camp);
    const now = C.standing(s).role;
    if (now !== was) {
      if (now === 'ace') s.log.push({ y: s.year, m: s.month, t: 'エースになる' });
      const who = C.away(s) ? 'mori' : 'coach';
      await say('school', who, [who === 'mori' ? (now === 'ace' ? '「記録を全部足したよ。…いま、いちばん強いのは{me}」' : now === 'sub' ? '「次の大会、{me}は補欠になる。…ここからだよ」' : '「みんなの記録が伸びてる。{me}の順番、変わったよ」') : now === 'ace' ? '「今、この部でいちばん強いのは{me}だ。エースを任せる」' : now === 'sub' ? '「次の大会は、補欠だ。…ここからは、お前しだいだ」' : was === 'ace' ? '「エースは{A}に替える。強いほうが走る。それだけだ」' : '「補欠は卒業だ。列に入れ」']);
    }
    let told = false;
    if (first) {
      const c = C.planEvent(s), e = c && c.only ? null : C.mainEvent(s, rng); if (c) await event(c, c.who); if (e) await event(e, e.who); told = !!(c || e);
      const h = K.heirEvent(s); if (h) { await event(h, h.who); told = true; }
      if (s.year === 1 && s.month === 3 && s.bond.ace >= 80) { const g = C.teach(s, 'ace', true); if (g) await say('spring', 'ace', ['「最後に1つだけ、教えてなかったことがある」。先輩は、日が暮れるまで前を引いた。', taughtLine(g)]); }
      if (s.year === 3 && s.month === 4) await advice();
    }
    if (!first && s.month === 1 && s.aim) { await trial(); told = true; }
    const tl = told ? null : C.taleOf(s); if (tl) { await tale(tl); told = true; }
    if (!told) {
      const k = C.arcOf(s, t.who, rng);
      if (k) {
        const a = C.nextArc(s, k); await event(a, k, ['spring', 'autumn', 'winter', 'pass'].includes(a.bg) ? season(s.month) : a.bg);
        const g = C.closeArc(s, k); if (!C.nextArc(s, k)) s.log.push({ y: s.year, m: s.month, t: P[k].call + 'と深く分かり合う' }); if (g) await say(bg, k, [taughtLine(g)]);
      } else { const e = C.betOf(s, rng); if (e) await event(e, e.who); }
    }
    const id = s.half ? C.raceOf(s) : null; if (id) { await runRace(id); const tr = s.results[s.results.length - 1].trait; if (tr) await say('school', 'mori', traitLines(tr)); const o = C.unlock(s); if (o.length) await say('school', null, o.map(openLine)); }
    C.nextHalf(s);
  }
  /* 冬の目標を選ぶ・試す */
  async function winter() {
    const w = C.WINTER[s.year].ask, list = C.aims(s), PRIZE = a => [...Object.keys(a.fx).map(k => C.PT[k] ? C.PT[k] + '＋' + a.fx[k] : k === 'trust' ? '監督の信頼' : P[k].call + 'との絆'), ...(a.teach ? ['特技のこつ'] : [])].join('・');
    s.aim = await say(w.bg, w.who, w.lines, list.map(a => ({ ...a, note: a.text + '　→　' + PRIZE(a) })));
    await say(w.bg, w.who, ['黒板のいちばん上に、大きく書いた。「1月の終わりまでに、' + s.aim.text + '」', '届かなくても、失うものはない。']);
  }
  async function trial() {
    const b = copy(), v = C.closeAim(s), e = C.WINTER[s.year][v.ok ? 'ok' : 'ng'], a = v.aim; if (!replay()) Snd.se(v.ok ? 'good' : 'bad'); C.meet(s, e.who, e.ti);
    await say(e.bg, e.who, [...e.lines, '目標「' + a.text + '」　' + (v.ok ? '達成！' : 'あと' + (a.to - v.now) + 'だった。'), change(b), v.taught && taughtLine(v.taught)].filter(Boolean));
  }
  /* 特性の話。伸ばし方を選ぶ */
  async function tale(id) {
    const e = C.TALE[id], T = C.TRAITS[id], bg = ['spring', 'autumn', 'winter', 'pass'].includes(e.bg) ? season(s.month) : e.bg;
    const o = await say(bg, e.who, e.lines, e.opts.map(o => ({ ...o, note: T[o.w][0] + '：' + T[o.w][1] }))); C.twist(s, id, o.w); C.meet(s, e.who, e.ti); if (!replay()) Snd.se('skill');
    await say(bg, e.who, [o.r, '特性「' + T.name + '」が、「' + T[o.w][0] + '」に育った！　' + T[o.w][1] + '。']);
  }
  const openLine = id => '条件を満たした。特技' + skill(id) + 'を、経験点で覚えられるようになった。';

  /* ---------- 進路 ---------- */
  const advice = () => { const st = C.standing(s); return say('school', 'mori', ['「進路のこと、調べてみたよ」。森下が、記録帳を開いた。', '「欧州の若手チームは、全国で3位以内。8位以内でも、監督の強い推薦があれば届く」', '「国内プロは、全国8位以内か、仲間を勝たせる走りが高く評価されるか」', '「いまの{me}は、部内' + st.rank + '番手。支える走りの評価は、' + (s.support >= 40 ? 'もう十分」' : s.support >= 24 ? 'あと少し」' : 'まだこれから」')]); };
  const PATH = {
    europe: { name: '欧州の若手チーム', who: 'coach', bg: 'spring', lines: ['空港に、部員が全員来ていた。木島が、いちばん大きな声で泣いている。', '監督が、すり切れた石畳の写真を差し出した。「おれの続きを、走ってこい」', '窓の下で、町の峠が小さくなっていく。あの坂の向こうへ、行く。'] },
    pro: { name: '国内プロ', who: 'ace', bg: 'spring', lines: ['新しいジャージに袖を通す。胸に、知らない町の名前。', '入り口に、見覚えのある背中が立っていた。「遅かったな」。三枝先輩だ。', '「ここから先は、給料が出る。その代わり、誰も待ってくれない。…行くぞ」'] },
    univ: { name: '大学の自転車部', who: 'mori', bg: 'spring', lines: ['大学の部室は、高校より少し広くて、少し汚い。', '「4年あるね」。森下から、新しい記録帳が届いた。表紙に「5冊目」と書いてある。', '急がなくていい。でも、止まる気はない。裏山に、いい坂がある。'] },
  };
  async function career() {
    const f = C.offers(s);
    await say('autumn', 'coach', ['夏が終わり、部室のいちばん奥のロッカーを空にした。', '監督が、封筒を机に並べた。「お前に、話が来ている」']);
    const opts = Object.keys(PATH).filter(k => f[k]).map(k => ({ k, t: PATH[k].name + '（' + f[k] + '）' }));
    const k = (await say('autumn', 'coach', [opts.length === 1 ? '「プロからの声は、なかった。…だが、道は1本ではない」' : '「どの道にも、坂はある。…どこを登る」'], opts)).k;
    if (k !== 'univ') await say('winter', 'mother', ['「決めたのね」。母は、何度も小さくうなずいた。', s.arc.mother >= 3 ? '「あのお金、使いなさい。帰りの切符の分だけは、残しておくこと」' : '「ちゃんと食べるのよ。…電話くらい、しなさいね」']);
    await say(PATH[k].bg, k === 'pro' && s.f.ace !== 'pro' ? 'coach' : PATH[k].who, k === 'pro' && s.f.ace !== 'pro' ? ['新しいジャージに袖を通す。胸に、知らない町の名前。', '監督から短い手紙が来た。「給料が出る。その代わり、誰も待ってくれない。行ってこい」', '届いた自転車は、三枝先輩が組んだものだった。ネジは、3回締め直してある。'] : PATH[k].lines);
    s.f.path = k; s.log.push({ y: 3, m: 9, t: '進路を決める：' + PATH[k].name }); await graduate(); K.begin(s, k, rng);
  }
  /* 深く付き合った人の、卒業の日 */
  const SPRING = {
    hayase: '「次の電柱まで」。最後の勝負は、2人とも勝ったと言い張った。', mori: '記録帳の最後の1ページに、「1番」と書いて渡してくれた。', coach: '「腕章は置いていけ。名前は、消えん」', mizuno: '卒業号の1面は、坂の上で笑っている写真だった。', mother: '弁当は、今日も2つあった。',
    rival: '20円が、机の引き出しに入っている。次に会う日まで、返さない。', ogochi: '港から電話が来た。声が大きすぎて、何も聞き取れなかった。', kamishiro: 'はがきが1枚。見たことのない峠の、夜明けの写真。', asahina: '「主将の後ろ、空けておいてください」。腕章は、朝比奈の腕にある。', kijima: '裏の峠を、木島が1度も足をつかずに登った。10日続けて。',
  };
  function graduate() {
    if (replay()) return;
    return new Promise(res => {
      const grow = k => s.base[k] - s.start[k], deep = Object.keys(s.arc).filter(k => s.arc[k] >= 2).sort((a, b) => s.bond[b] - s.bond[a]).slice(0, 5);
      const abs = el('div', 'abs'), sk = el('div', 'sk'), all = C.overall(s), top = el('div', 'top'), nm = el('div'), bd = el('div', 'badge all', '総合');
      Object.keys(C.BASE).forEach(k => { const d = el('div', 'ab'), m = el('div'); m.append(el('span', 'n', C.BASE[k]), el('b', '', s.base[k])); d.append(letter(s.base[k]), m, el('span', 'soft', '＋' + Math.round(grow(k)))); abs.append(d); });
      s.own.forEach(id => { const b = el('button', s.gold.includes(id) ? 'gold' : '', C.SKILLS[id].name); b.disabled = true; sk.append(b); });
      nm.append(el('span', 'st', s.name), el('span', 'tag', C.TYPES[s.type].name)); bd.append(letter(all)); top.append(img('me_joy.webp', 'me'), nm, el('span', 'tag', '進む道：' + PATH[s.f.path].name), bd);
      $('result').replaceChildren(top, el('h2', '', '高校の3年間が終わった'), abs, scenes(), traits(), ...(s.own.length ? [card('覚えた特技', sk)] : []), totals(), ...prizes(),
        ...(deep.length ? [card('それぞれの春', ...deep.map(k => { const p = el('p', 'fare'); p.append(el('b', '', P[k].call), el('span', '', SPRING[k])); return p; }))] : []), ...years(),
        button('卒業して、次の道へ', 'go', res));
      show('result');
    });
  }

  const Pro = window.ProUI({ C, K, P, Snd, rng, replay, say, event, input, show, el, button, card, img, nums, practice, runRace, fill, totals, prizes, years, get s() { return s; } });

  /* ---------- 題名から ---------- */
  function title(saved) {
    return new Promise(res => {
      show('title'); const box = $('start');
      const fresh = button(saved ? 'はじめから' : '自転車部に入る', saved ? 'sub2' : 'go', () => {
        if (!saved || fresh.dataset.ok) return res(false);
        fresh.dataset.ok = 1; fresh.textContent = 'いまの記録を消して、はじめから始める';
      });
      box.replaceChildren(...(saved ? [button('続きから（' + saved.s.name + '・' + K.when(saved.s.year, saved.s.month) + '）', 'go', () => res(true))] : []), fresh, ...(meta.hall.length ? [button('これまでの選手（' + meta.hall.length + '人）', 'sub2', async () => { await Pro.hall(meta.hall); show('title'); })] : []), sounds()); Snd.bgm('month');
    });
  }
  (async () => {
    setTimeout(() => window.Scene3D.make($('gl'), $('fx')).then(x => { scene = x; }, e => console.error(e)), 60); // 題名を先に出してから3Dを用意する
    window.touge = { get s() { return s; }, get scene() { return scene; }, get race() { return race; } }; // 点検用
    let saved = null; try { saved = JSON.parse(await readSave() || 'null'); if (saved && saved.v >= 2 && saved.v < 6) { saved.v = 6; saved.picks = []; if (saved.s) C.upgrade(saved.s); } if (saved && saved.v !== 6) saved = null; if (saved) { Object.assign(meta, saved.meta); if (!saved.s) saved = null; else { base = { seed: saved.seed, s: JSON.stringify(saved.s) }; picks = saved.picks; at = picks.length; } } } catch (e) { console.error(e); }
    Snd.set(meta); const cont = await title(saved);
    if (cont) { s = saved.s; seed = saved.seed; at = 0; }
    for (;;) {
      if (!s) { const [name, type, from] = await setup(); seed = 1 + Math.floor(Math.random() * 2147483645); const plans = Object.keys(C.CASES).filter(k => k !== 'plain' && k !== meta.last); s = C.newGame(name, type, rng, meta.n ? plans[Math.floor(Math.random() * plans.length)] : 'plain'); if (from !== 'new') K.inherit(s, from, meta.hall[meta.hall.length - 1]); checkpoint(); }
      while (!s.f.done) {
        try { if (s.pro) await Pro.season(); else if (s.year === 3 && s.month === 9) await career(); else await halfMonth(); }
        catch (e) { // 保存した選択をたどれなかったときだけ、その半月の初めからやり直す
          console.error(e); if (!picks.length) throw e;
          s = JSON.parse(base.s); seed = base.seed; race = r = null; picks = []; at = 0; keep(); continue;
        }
        checkpoint();
      }
      await Pro.finale(); meta.n++; meta.last = s.plan; meta.hall = [...meta.hall, K.legacy(s)].slice(-60); s = null; base = ''; keepMeta();
    }
  })();
})();
