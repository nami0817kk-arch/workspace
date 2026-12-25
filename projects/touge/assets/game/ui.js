// 監督編の画面と進行。決まり（数字）は core.js、文章は story.js・races.js、3D は scene.js、音は sound.js
// 途中保存（v8）：半月の初めの状態と乱数の種、その半月に選んだものの列を残す。開き直すと、選んだ列を表示なしで流して同じ場面まで進める。
(function () {
  'use strict';
  const C = window.Core, T = window.Story, R = window.Races, $ = i => document.getElementById(i), P = T.PEOPLE, Snd = window.Sound;
  let s = null, scene = null, wake = null, race = null, r = null, km = 0;

  /* ---------- 乱数と途中保存 ---------- */
  const VER = 8; let seed = 1, picks = [], at = 0, base = '', meta = { n: 0, bgm: 1, se: 1 }; // meta は学校をまたいで残る（終えた回数・音）
  const rng = () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646;
  const replay = () => at < picks.length;
  const store = text => { if (window.Save) window.Save.postMessage(text); else try { localStorage.setItem('touge', text); } catch (e) { console.error(e); } };
  const keep = () => store(`{"v":${VER},"meta":${JSON.stringify(meta)},"seed":${base.seed},"s":${base.s},"picks":${JSON.stringify(picks)}}`);
  function checkpoint() { base = { seed, s: JSON.stringify(s) }; picks = []; at = 0; keep(); }
  const keepMeta = () => base ? keep() : store(JSON.stringify({ v: VER, meta }));
  /* 選ぶところは必ずここを通す。返す値は番号か文字だけ */
  async function input(ask) {
    if (replay()) return picks[at++];
    const v = await ask(); picks.push(v); at++; keep(); return v;
  }
  const readSave = () => window.Save ? new Promise(res => { window.onSave = res; window.Save.postMessage('load'); }) : Promise.resolve(localStorage.getItem('touge'));
  /* 更新で中身が変わり、保存した番号が合わなくなったとき（その半月の初めに戻す） */
  const must = (list, i) => { if (!list[i]) throw new Error('保存と中身が合わない'); return list[i]; };

  /* ---------- 部品 ---------- */
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  const button = (text, cls, fn) => { const b = el('button', cls, text); if (fn) b.onclick = e => { Snd.se('tap'); fn(e); }; return b; };
  const press = (box, b) => [...box.children].forEach(x => x.setAttribute('aria-pressed', x === b));
  const TABS = { month: '練習', people: '部員', record: '記録' };
  function show(id) {
    document.querySelectorAll('.scr').forEach(e => { e.hidden = e.id !== id; }); $(id).scrollTop = 0;
    $('nav').hidden = !TABS[id]; [...$('nav').children].forEach(b => b.setAttribute('aria-current', b.dataset.t === id));
  }
  /* 待つ。レース中は画面のタップで早められる */
  const wait = ms => new Promise(res => { const end = () => { clearTimeout(id); wake = null; res(); }, id = setTimeout(end, ms); wake = end; });
  const bar = (v, cls) => { const b = el('div', 'bar ' + (cls || '')), i = el('i'); i.style.width = C.clamp(v) + '%'; b.append(i); return b; };
  function bars(box, rows) { box.replaceChildren(); rows.forEach(([n, v, c, t]) => box.append(el('span', '', n), bar(v, c), el('b', '', t ?? Math.round(v)))); return box; }
  const card = (title, ...body) => { const c = el('div', 'card'); if (title) c.append(el('b', '', title)); c.append(...body); return c; };
  function seg(items, cur, label, fn) {
    const g = el('div', 'seg'); g.setAttribute('role', 'group'); g.setAttribute('aria-label', label);
    items.forEach(([k, t]) => { const b = button(t, '', () => { press(g, b); fn(k); }); b.setAttribute('aria-pressed', k === cur); g.append(b); });
    return g;
  }
  const img = (src, cls) => { const i = el('img', cls); i.src = src; i.alt = ''; return i; };
  const face = k => img(k + '.jpg', 'fc');
  const rider = k => { const d = el('div', 'ride'); d.append(img('ride_' + k + '.webp')); return d; }; // こぐ絵
  const grade = v => 'GFEDCBAS'[C.clamp(Math.floor(v / 10) - 2, 0, 7)], letter = v => { const g = grade(v); return el('b', 'g g' + g, g); }; // 30でF、10ごとに1つ上がり、90からS
  const CUT = k => 'cut_' + k + '.webp', call = id => P[id].call, chip = (t, c) => el('span', 'chip ' + (c || ''), t), nums = rows => { const d = el('div', 'nums'); rows.forEach(([n, v]) => { const c = el('div', 'card'); c.append(el('b', '', v), n); d.append(c); }); return d; };
  const FOE = { kiryu: ['桐生', '紫'], kamishiro: ['神代', '水色'], matteo: ['マッテオ', '黄色'] };
  /* 文の {…} を置きかえる。who は {P}、n は {n} */
  const fill = (t, who, n) => t.replace(/\{(me|S|P|E|B|R|C|n)\}/g, (_, k) => k === 'me' ? s.name : k === 'S' ? C.SPEC[s.spec].name : k === 'n' ? n : k === 'P' ? call(who) : k === 'E' ? (r.line.ace ? call(r.line.ace) : 'エース') : k === 'B' ? (r.line.brk ? call(r.line.brk) : '逃げ役') : FOE[race.foe || 'kiryu'][k === 'R' ? 0 : 1]);
  const when = t => C.month(t) + '月 ' + (t % 2 ? '後半' : '前半'), season = m => m === 4 ? 'spring' : m === 7 ? 'camp' : m >= 9 && m <= 11 ? 'autumn' : m === 12 || m <= 3 ? 'winter' : 'pass';
  const tireWord = m => m.hurt ? 'けが　あと' + m.hurt + '回' : m.fatigue > 65 ? 'くたくた' : m.fatigue > 45 ? '疲れ気味' : m.fatigue > 25 ? 'ふつう' : '元気';
  const moodWord = m => m.mood >= 75 ? '絶好調' : m.mood >= 55 ? '前向き' : m.mood >= 38 ? 'ふつう' : m.mood >= 22 ? '元気がない' : '辞めそう';

  /* ---------- 会話 ---------- */
  /* lines は文字か、部品（change・stamp が返すもの） */
  async function say(bg, who, lines, opts, name) {
    if (replay()) return opts ? must(opts, await input()) : undefined;
    show('story'); $('story').style.backgroundImage = `url(bg_${bg}.jpg)`; $('opts').replaceChildren(); $('when').textContent = s.spec ? when(s.t) : '最後のレースの日';
    $('who').hidden = !who; const f = $('face'), src = who && who !== 'rival' ? CUT(who) : who ? 'rival.jpg' : '';
    if (f.dataset.k !== src) { f.dataset.k = src; f.style.backgroundImage = src ? `url(${src})` : 'none'; f.style.animation = 'none'; void f.offsetWidth; f.style.animation = ''; }
    f.className = who === 'rival' ? 'full' : ''; if (who) $('who').textContent = P[who].name; $('who').className = who === 'rival' ? 'r' : '';
    for (let i = 0; i < lines.length; i++) {
      const stay = opts && i === lines.length - 1, l = lines[i];
      if (typeof l === 'string') $('line').textContent = fill(l, name || who); else $('line').replaceChildren(l); $('tap').hidden = !!stay;
      if (stay) break;
      await new Promise(res => setTimeout(res, 180)); // 連打で読み飛ばさないように
      await new Promise(res => { $('story').onclick = res; }); $('story').onclick = null;
    }
    if (opts) return must(opts, await input(() => new Promise(res => opts.forEach((o, i) => {
      const b = button(fill(o.t, name || who), 'o', ev => { ev.stopPropagation(); $('opts').replaceChildren(); res(i); });
      if (o.hard) { const id = o.hard[0] === '*' ? who : o.hard[0], m = C.by(s, id), q = m ? m.trust - o.hard[1] : -99, d = el('div', 'm'); d.append(el('span', '', call(id) + 'の信頼がいる'), el('b', 'odd ' + (q >= 0 ? 'hi' : q > -10 ? '' : 'lo'), q >= 0 ? '届きそう' : q > -10 ? 'もう少し' : 'まだ遠い')); b.append(d); }
      $('opts').append(b);
    }))));
  }
  const copy = () => ({ team: Object.fromEntries(s.team.map(m => [m.id, { trust: m.trust, mood: m.mood, fatigue: m.fatigue, base: { ...m.base } }])), bond: { ...s.bond } });
  /* 出来事で動いたもの。4人以上が同じ向きに動いたら「みんな」にまとめる */
  function change(b) {
    const out = el('div', 'chips'), put = (n, up, c) => { const e = chip(n + (up ? ' ↑' : ' ↓'), up ? c : 'down'); e.style.animationDelay = out.childElementCount * .09 + 's'; out.append(e); };
    const each = (get, n, c, flip) => { const l = s.team.filter(m => b.team[m.id]).map(m => [m.id, get(m) - get(b.team[m.id])]).filter(x => Math.abs(x[1]) >= .3); for (const up of [true, false]) { const g = l.filter(x => x[1] > 0 === up); if (g.length > 3) put('みんなの' + n, flip ? !up : up, c); else g.forEach(x => put(call(x[0]) + 'の' + n, flip ? !up : up, c)); } };
    each(m => m.trust, '信頼', 'head_'); each(m => m.mood, '気持ち', 'bond'); each(m => m.fatigue, '体力', 'hp', true);
    for (const k in C.BASE) { const l = s.team.filter(m => b.team[m.id] && m.base[k] - b.team[m.id].base[k] >= .5); if (l.length > 3) put('みんなの' + C.BASE[k], true, 'body'); else l.forEach(m => put(call(m.id) + '　' + C.BASE[k], true, 'body')); }
    const p = Object.keys(s.bond).filter(k => s.bond[k] - (b.bond[k] ?? 20) >= 1); if (p.length > 3) put('みんなの仲', true, 'leg'); else p.forEach(k => put(k.split('-').map(call).join('と') + 'の仲', true, 'leg'));
    return out.childElementCount ? out : null;
  }
  const stamp = (ok, text) => { const d = el('div'); if (ok !== undefined) d.append(el('b', 'ban' + (ok ? '' : ' x'), ok ? '届いた！' : '届かない…')); d.append(text); return d; };
  async function event(e) {
    const b = copy(), quit = e.id.startsWith('quit-'), bg = ['pass', 'spring', 'autumn', 'winter'].includes(e.bg) ? season(C.month(s.t)) : e.bg, o = await say(bg, e.who, e.lines, C.choices(s, e)), v = C.settle(s, e, o);
    if (v.ok !== undefined && !replay()) Snd.se(v.ok ? 'good' : 'bad');
    await say(bg, e.who, [stamp(v.ok, fill(v.r, e.who)), change(b)].filter(Boolean)); if (quit && !C.by(s, e.who)) await say('school', 'mori', ['森下が、記録帳のページを、そっと閉じた。「…残りは、' + s.team.length + '人です」']);
  }

  /* ---------- 名前と、最後のレース ---------- */
  function setup() {
    return new Promise(res => {
      show('setup'); const lab = el('label', '', '選手の名前'), nm = el('input'); lab.htmlFor = nm.id = 'nm'; nm.maxLength = 12; nm.placeholder = '青木'; nm.autocomplete = 'off';
      $('setup').replaceChildren(el('h2', '', '最後の契約書'), img('me_calm_p.webp', 'pic'), lab, nm, el('p', '', '選手生活15年目。今日のレースを最後に、自転車を降りる。'), el('p', 'soft', 'このレースでどう走ったかが、監督になってからの得意分野になります。'), button('最後のレースへ', 'go push', () => { nm.blur(); res(nm.value.trim() || nm.placeholder); }));
    });
  }
  async function lastRace() {
    const L = T.LAST, seen = {}; race = { name: L.name, km: L.km, prof: L.prof, foe: 'matteo' }; r = { last: 1, legs: 100, good: 0, beats: L.beats, line: {} }; km = 0;
    for (const [who, lines] of L.intro) await say(who === 'boss' ? 'town' : 'alps', who, lines);
    if (!replay()) { Snd.bgm('race'); openRace(); }
    for (const b of [...L.beats, { ...L.final, km: 192, end: 1 }]) {
      await ride(b.km); if (b.end && !replay()) Snd.bgm('climb'); for (const l of b.say) await log(l);
      const i = await input(() => new Promise(res => { showRace(); const q = el('p', '', b.q); q.id = 'q'; $('ask').replaceChildren(q, ...b.opts.map((o, i) => { const x = button(fill(o.t), 'o', () => { $('ask').replaceChildren(); res(i); }), m = el('div', 'm'); m.append(el('span', '', C.SPEC[o.k].name + 'で勝負'), el('b', '', '脚 −' + o.cost)); x.append(m); return x; })); })), o = must(b.opts, i);
      seen[o.k] = (seen[o.k] || 0) + 1; r.legs -= o.cost; const ok = rng() < (b.end ? .3 + r.good * .1 + r.legs * .003 : .68); if (ok) r.good++; r.key = o.k; await log('「' + o.t + '」');
      if (b.end) { r.place = ok ? 1 : 2 + Math.floor(rng() * 4); break; }
      if (!replay()) profile(); if (b.film) await play3d({ type: ok ? 'rise' : 'crack', from: ok ? 14 : 5, to: ok ? 5 : 12 }); if (!replay()) Snd.se(ok ? 'good' : 'bad'); await log(ok ? o.ok : o.ng, ok ? 'good' : 'bad');
    }
    await ride(race.km); await play3d({ type: 'self', rank: r.place, from: 4, field: 120, sprint: r.key === 'sprint' }); if (!replay()) Snd.bgm('result');
    const best = Object.keys(seen).reduce((a, k) => seen[k] > seen[a] || (seen[k] === seen[a] && k === r.key) ? k : a), n = r.place; s.spec = best; race = r = null;
    await say('alps', 'soma', (n === 1 ? L.end.win : L.end.ng).map(t => fill(t, null, n))); await say('alps', null, [L.spec[best], stamp(undefined, '監督としての得意分野は「' + C.SPEC[best].name + '」。' + C.SPEC[best].text + '。')]);
    await say('town', 'coach', ['夜、電話が鳴った。高校の恩師、久保寺先生だった。', '「見ておったよ。…なあ、{me}。頼みがある」']);
  }

  /* ---------- 半月に1回：8人の練習を決める ---------- */
  let act = null, tab = 'month', draft = null, power = 'mid', word = '', sel = null; // sel=練習を選んでいる部員
  const mates = (id, k) => s.team.filter(m => m.id !== id && !m.hurt && draft[m.id] === k).length, view = m => C.outlook(s, m, draft[m.id], power, mates(m.id, draft[m.id]));
  const BADGE = ['hurt', 'mood'], menuName = k => C.MENU[k].name, speak = (t, c) => t.replace('{k}', c.k ? menuName(c.k) : '').replace('{o}', c.with ? call(c.with) : '');
  /* 札の中身を、監督に分かる言葉で */
  const about = c => c.type === 'ask' ? menuName(c.k) + 'をやりたい' : c.type === 'spark' ? menuName(c.k) + 'で化けるかも' : c.type === 'pair' ? call(c.with) + 'と同じ練習がしたい' : c.type === 'hurt' ? (c.n > 1 ? '次は、けがをする' : '痛めかけ。休ませたい') : c.n > 1 ? '次は、辞めると言いだす' : '元気がない';
  function hint(nx) {
    if (word) return word; const name = l => l.map(call).slice(0, 3).join('と'), bad = s.cards.filter(c => BADGE.includes(c.type) && !C.answers(s, c, draft)), last = bad.filter(c => c.n > 1), hot = s.team.filter(m => view(m).risk > .03);
    if (last.length) return '「' + name(last.map(c => c.id)) + '、前の回からです。今日も見逃したら、もう…」';
    if (bad.length) return '「' + name(bad.map(c => c.id)) + (bad[0].type === 'hurt' ? 'の走り方が、変です。休ませませんか？」' : '、元気がないです。休むか、好きな練習を」');
    if (hot.length) return '「' + name(hot.map(m => m.id)) + '、このままだと、どこか痛めそうです」';
    if (nx && nx.n === 0) return '「この練習のあとが、大会です。疲れた人は、休ませてください」';
    if (s.cards.some(c => !C.answers(s, c, draft))) return '「何か言いたそうな子がいます。押して、聞いてあげてください」';
    return '「' + C.SPEC[s.spec].menu.map(menuName).join('と') + 'は、監督の得意分野です。いつもより伸びますよ」';
  }
  function month() {
    return new Promise(res => {
      act = v => { act = null; closeSheet(); res(v); }; draft = Object.fromEntries(s.team.map(m => [m.id, m.menu])); power = s.power; word = ''; sel = null;
      drawMonth(); Snd.bgm('month'); tab = 'month'; show('month');
    });
  }
  /* 立つ場所。札の立った子は後ろの列の左右（吹き出しの下）、残りは名簿の順 */
  function places() {
    const n = Math.min(4, Math.ceil(s.team.length / 2)), [a, b] = s.cards.map(c => [c.id, c.with].filter(Boolean)), side = [...(a || []), ...(b || [])], rest = s.team.map(m => m.id).filter(id => !side.includes(id)), left = a || [], right = (b || []).slice().reverse(), back = [...left, ...rest.splice(0, Math.max(0, n - side.length)), ...right];
    return [back, rest];
  }
  function room() {
    const box = el('div', 'room'), [back, front] = places();
    [back, front].forEach((l, row) => l.forEach((id, i) => {
      const m = C.by(s, id), c = C.cardOf(s, id), k = draft[id], v = view(m), low = m.hurt || m.fatigue > 65, x = (i + .5) / l.length * 100, b = button('', 'm' + (row ? ' f' : '') + (low ? ' tired' : m.mood < 35 ? ' down' : '') + (sel ? sel === id ? ' sel' : ' dim' : ''), () => { sel = sel === id ? null : id; drawMonth(); }), tg = el('span', 'tg' + (low || v.risk > .03 ? ' x' : ''), call(id));
      b.style.left = x + '%'; b.setAttribute('aria-label', call(id) + '、' + (m.hurt ? tireWord(m) : menuName(k)) + (c ? '、' + about(c) : '')); if (s.capt === id) tg.prepend(el('em', '', '主'));
      tg.append(el('small', '', m.hurt ? 'けが あと' + m.hurt + '回' : menuName(k)), bar(100 - m.fatigue, low ? 'x' : m.fatigue > 45 ? 'w' : '')); b.append(img(CUT(id)), tg); box.append(b);
      if (c && !sel) {
        const r = s.cards.indexOf(c), q = button('', 'bb' + (BADGE.includes(c.type) ? ' r' : '') + (C.answers(s, c, draft) ? ' ok' : ''), () => { sel = id; drawMonth(); }), a = el('i'); q.style[r ? 'right' : 'left'] = '3%'; a.style.left = `clamp(14px,${((x - (r ? 51 : 3)) / 46 * 100).toFixed(0)}%,calc(100% - 26px))`;
        q.append(speak(T.CARD[id][c.type], c), el('small', '', call(id) + '　' + (C.answers(s, c, draft) ? '応える' : about(c))), a); box.append(q);
      }
    }));
    return box;
  }
  function drawMonth() {
    const nx = C.nextRace(s), hd = el('div', 'hd'), ft = el('div', 'ft'), m = sel && C.by(s, sel); hd.append(el('span', 'date', when(s.t)));
    if (nx) { const n = el('span', 'nx', R.RACES[nx.id].name.split('　')[0]); n.append(el('b', '', nx.n ? 'あと' + nx.n + '回' : 'このあと！')); hd.append(n); }
    if (m) menuOf(m, ft); else {
      const two = el('div', 'two'), auto = button('おまかせ', 'sub2', () => { draft = C.auto(s, power); word = '「目指す役割に合わせておきました。申し出に応えるかは、監督が決めてください」'; drawMonth(); }), skip = button('次の大会まで続ける', 'sub2', () => act?.(['skip', { ...draft }, power]));
      skip.disabled = !nx || nx.n === 0; two.append(auto, skip); ft.append(el('p', 'word', '森下' + hint(nx)), seg(Object.entries(C.POWER).map(([k, p]) => [k, p.name]), power, '練習の強さ', k => { power = k; word = ''; drawMonth(); }), two, button('この練習で進める', 'go', () => act?.(['go', { ...draft }, power])));
    }
    $('month').className = 'scr' + (m ? ' one' : ''); $('month').replaceChildren(room(), hd, ft);
  }
  /* 下の半分：選んだ1人の練習 */
  function menuOf(m, ft) {
    const c = C.cardOf(s, m.id) || s.cards.find(c => c.with === m.id), hd = el('div', 'grow'), t = el('b', 'nm', P[m.id].name), g = el('div', 'mn'), back = () => { sel = null; drawMonth(); };
    t.append(el('small', '', m.grade + '年・' + C.AIM[m.aim].name + '　' + tireWord(m) + '・' + moodWord(m))); hd.append(t, button('詳しく', 'more', () => person(m)));
    ft.append(hd, el('p', 'word' + (c ? ' c' : ''), c ? call(c.id) + '「' + speak(T.CARD[c.id][c.type], c) + '」　' + (c.id === m.id ? about(c) : '同じ練習で応える') : m.hurt ? 'けがが治るまで、練習はできない。' : P[m.id].text));
    if (!m.hurt) for (const k in C.MENU) {
      const M = C.MENU[k], v = C.outlook(s, m, k, power, mates(m.id, k)), hit = c && C.answers(s, c, { ...draft, [m.id]: k }), who = s.team.filter(x => x.id !== m.id && !x.hurt && draft[x.id] === k), b = button('', hit ? 'w' : '', () => { draft[m.id] = k; word = ''; back(); });
      b.append(el('b', '', M.name), el('small', '', hit && c.type === 'spark' ? '化ける見込み ' + Math.round(C.SPARK[power] * 100) + '％' : k === 'rest' ? '体力が戻る' : Object.keys(M.w).filter(x => M.w[x] > .2).map(x => C.BASE[x] + (m.found.includes(x) ? '◎' : '')).join('・')), el('small', v.risk > .03 ? 'bad' : '', v.risk > .03 ? '痛めるかも ' + Math.round(v.risk * 100) + '％' : who.length && k !== 'rest' ? who.slice(0, 3).map(x => call(x.id)).join('・') + 'と一緒' : '')); b.setAttribute('aria-pressed', draft[m.id] === k); g.append(b);
    }
    g.append(button('とじる', 'shut', back)); ft.append(g);
  }
  const closeSheet = () => document.querySelectorAll('.over').forEach(e => e.remove());
  /* 部員1人の詳しい札 */
  function person(m) {
    closeSheet(); const p = P[m.id], over = el('div', 'over'), box = el('div', 'box'), top = el('div', 'who'), t = el('div'), abs = el('div', 'fit'), close = () => { over.remove(); if (tab === 'month') drawMonth(); else RENDER[tab](); };
    over.onclick = e => { if (e.target === over) close(); }; over.setAttribute('role', 'dialog'); over.setAttribute('aria-label', p.name);
    t.append(el('b', '', p.name), el('span', 'soft', '　' + m.grade + '年・' + p.nature + (s.capt === m.id ? '・主将' : '')), bars(el('div', 'bars'), [['体力', 100 - m.fatigue, m.fatigue > 65 ? 'x' : '', tireWord(m)], ['気持ち', m.mood, m.mood < 30 ? 'x' : 'w', moodWord(m)], ['信頼', m.trust, 'v', C.trustWord(m.trust)]])); top.append(img(m.id + '.jpg'), t); box.append(top);
    for (const k in C.AB) { const d = el('div'); d.append(letter(C.ab(m, k)), el('b', '', C.AB[k]), el('small', '', C.MIX[k].map(x => C.BASE[x]).join('・'))); abs.append(d); }
    const near = s.team.filter(x => x !== m).map(x => [x.id, C.bond(s, m.id, x.id)]).sort((a, b) => b[1] - a[1]).slice(0, 2), tr = el('div', 'trait'), x = el('div'), q = el('div'); q.append(el('b', '', p.trait.name), el('small', '', p.trait.text)); x.append(el('span', '', '特性'), q); tr.append(x);
    if (m.found.length) { const y = el('div', 'mind'), z = el('div'); z.append(el('b', '', m.found.map(k => C.BASE[k]).join('・')), el('small', '', '伸びやすい力')); y.append(el('span', '', '素質'), z); tr.append(y); }
    const deep = el('details', 'card'); deep.append(el('summary', '', '詳しい力'), bars(el('div', 'bars'), Object.keys(C.BASE).map(k => [C.BASE[k] + (m.found.includes(k) ? '◎' : ''), m.base[k]])));
    box.append(card('', el('p', '', p.text), abs, tr, el('p', 'soft', '仲がいい：' + near.map(x => call(x[0]) + '（' + Math.round(x[1]) + '）').join('、'))));
    box.append(card('目指す役割（おまかせの練習が変わる）', seg(Object.entries(C.AIM).map(([k, a]) => [k, a.name]), m.aim, '目指す役割', k => act?.(['aim', m.id, k, { ...draft }, power, tab]))), deep, button('閉じる', 'sub2', close)); over.append(box); document.body.append(over);
  }
  /* 練習を決めるまで。目指す役割は何度でも変えられる */
  async function plan() {
    for (;;) {
      const v = await input(month); if (v[0] !== 'aim') return v;
      const m = must([C.by(s, v[1])], 0); m.aim = v[2]; for (const x of s.team) if (v[3][x.id]) x.menu = v[3][x.id]; s.power = v[4];
      if (!replay()) { setTimeout(() => { if (v[5] !== 'month') { tab = v[5]; RENDER[tab](); show(tab); } person(m); }); } // 開いていた札に戻す
    }
  }
  /* 結果の下の段。1人ずつの伸び（6つの力の合計） */
  function mini(t, skip) {
    const d = el('div', 'mini');
    for (const m of s.team) if (m.id !== skip) {
      const u = t.up.filter(u => u.id === m.id), n = u.reduce((a, x) => a + (x.n || 0), 0), x = el('div', '', call(m.id)); x.prepend(face(m.id));
      x.append(el('b', m.hurt ? 'bad' : '', m.hurt ? 'けが' : t.jump.includes(m.id) ? '化けた' : u.some(x => x.back) ? '復帰' : n ? '＋' + n : m.menu === 'rest' ? '休み' : '—')); d.append(x);
    }
    return d;
  }
  const STAR = { spark: '{n}が化けた！', ok: '{n}の願いに応えた', care: '{n}の顔色が戻った', up: '{n}が伸びた！', pair: '{n}と{o}、息が合う', back: '{n}が戻ってきた！', hurt: '{n}がけがをした…' };
  /* 練習の結果。動きのあった1人を大きく見せる。だれも動かなかった回は、走る絵で短く */
  function trained(t, days) {
    if (replay()) return;
    return new Promise(res => {
      const bg = season(C.month(s.t)), box = $('train'), back = el('div', 'bg'), x = t.star, next = () => { setTimeout(() => { box.onclick = () => { box.onclick = null; res(); }; }, 350); }; back.style.backgroundImage = `url(bg_${bg}.jpg)`;
      if (x) {
        const cd = el('div', 'card'), say = el('p', 'said', speak(T.CARD[x.id].done[x.type], x)), g = el('div', 'got'), put = (n, ...v) => { const d = el('div', '', n), b = el('span'); b.append(...v); d.append(b); g.append(d); }, sum = {}, a = grade(x.from), b = grade(x.to), t1 = el('b', 'head', STAR[x.type].replace('{n}', call(x.id)).replace('{o}', x.with ? call(x.with) : ''));
        t.up.forEach(u => { if (u.id === x.id && u.b) sum[u.b] = (sum[u.b] || 0) + u.n; });
        put(C.AB[x.k], ...(a === b ? [letter(x.to), Math.round(x.to - x.from) > 0 ? '＋' + Math.round(x.to - x.from) : ''] : [letter(x.from), ' → ', letter(x.to)])); if (x.type === 'hurt') put('休む', '1か月'); else Object.keys(sum).sort((p, q) => sum[q] - sum[p]).slice(0, 2).forEach(k => put(C.BASE[k], '＋' + sum[k]));
        cd.append(g, mini(t, x.id), el('span', 'tap', days ? '大会まで続けた分のまとめ　タップで次へ' : 'タップで次へ')); const low = el('div', 'low'); low.append(say, cd);
        box.className = 'scr star ' + x.type; box.replaceChildren(back, el('div', 'rays'), img(CUT(x.id), 'hero'), t1, low); show('train'); Snd.se(x.type === 'hurt' ? 'bad' : x.type === 'spark' ? 'good' : 'grow'); return next();
      }
      const pack = el('div', 'pack'), top = Object.keys(t.same).filter(k => k !== 'rest').sort((a, b) => t.same[b].length - t.same[a].length)[0], who = top ? t.same[top].slice(0, 4) : [], parts = [back];
      if (top) {
        const road = el('div', 'road'); road.append(el('i')); pack.append(road); parts.push(el('div', 'lines'));
        who.slice(1).forEach((k, i) => { const x = rider(k); x.style.cssText = `height:${50 - i * 4}%;left:${[46, -14, 22][i]}%;bottom:${14 + i * 5}%;z-index:${3 - i}`; x.firstChild.style.animationDelay = -.23 * (i + 1) + 's'; pack.append(x); });
        const x = rider(who[0]); x.style.cssText = `height:64%;left:${who.length > 1 ? 0 : 12}%;bottom:3%;z-index:5`; pack.append(x);
      }
      const cd = card(days ? '大会まで、練習を続けた' : '', el('p', '', days ? '' : top ? T.LINES[bg][s.t % T.LINES[bg].length] : '練習のない半月。部室が、めずらしく静かだった。'), mini(t), el('span', 'tap', 'タップで次へ'));
      box.className = 'scr ' + (top || ''); box.replaceChildren(...parts, pack, cd); show('train'); Snd.se('grow'); next();
    });
  }

  /* ---------- 部員・記録 ---------- */
  function people() {
    const g = el('div', 'folk'); s.team.forEach(m => { const b = button('', '', () => person(m)); if (s.capt === m.id) b.append(el('em', '', '主将')); const sp = el('span', '', call(m.id) + '　' + m.grade + '年'); sp.append(bar(m.mood, m.mood < 30 ? 'x' : 'w')); b.append(img(CUT(m.id)), sp); g.append(b); });
    const pairs = s.team.flatMap((a, i) => s.team.slice(i + 1).map(b => [a.id, b.id, C.bond(s, a.id, b.id)])).sort((a, b) => b[2] - a[2]).slice(0, 5), pb = bars(el('div', 'bars'), pairs.map(([a, b, n]) => [call(a) + 'と' + call(b), n, 'v']));
    $('people').replaceChildren(el('h2', '', '部員 ' + s.team.length + '人'), g, card('仲のいい2人', el('p', 'soft', '仲がいい人どうしで走ると、レースの連携が良くなる。'), pb), ...(s.left.length ? [card('部を離れた人', el('p', '', s.left.map(x => call(x.id) + '（' + x.why + '）').join('、')))] : []));
  }
  const YEAR = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  function calendar() {
    const u = el('ul', 'cal'); YEAR.forEach(([t, id]) => { const o = s.results.find(x => x.t === t), C2 = R.RACES[o ? o.id : id], li = el('li', C2.big ? 'maj' : ''); li.append(el('span', '', when(t).replace(' ', '')), el('span', '', C2.name.split('　')[0]), el('b', o && o.good ? 'ok' : '', o ? o.rank + '位／' + o.of + '校' : t < s.t ? '—' : id === 'nat' ? '県3位以内で出場' : id === 'pref' || id === 'rookie' || id === 'spring' ? '4位以内で存続' : '')); u.append(li); }); return u;
  }
  function sounds() {
    const d = el('div', 'seg'); [['bgm', '曲'], ['se', '効果音']].forEach(([k, n]) => { const b = button('', '', () => { meta[k] = meta[k] ? 0 : 1; Snd.set(meta); keepMeta(); put(); }), put = () => { b.textContent = n + (meta[k] ? '：あり' : '：なし'); b.setAttribute('aria-pressed', !!meta[k]); }; put(); d.append(b); }); return d;
  }
  const story = () => { const tl = el('ul', 'tl'); s.log.forEach(l => tl.append(el('li', l.big ? 'w' : '', (l.t < 0 ? '' : C.month(l.t) + '月　') + l.x))); return tl; };
  function record() {
    const big = s.results.filter(o => R.RACES[o.id].keep).map(o => o.rank), best = big.length ? Math.min(...big) : 0;
    $('record').replaceChildren(card(s.f.keep ? '部は、来年も続く' : '廃部の期限は、3月末', el('p', '', s.f.keep ? '県で' + best + '位。部を残す条件を、もう満たしている。' : '県の大会（6月・10月・3月）のどれかで、4位以内に入る。' + (best ? 'いまの最高は' + best + '位。' : ''))), nums([['県の最高', best ? best + '位' : '—'], ['評判', Math.round(s.fame)], ['部員', s.team.length + '人']]), card('今年の大会', calendar()), card(s.name + '監督　得意分野「' + C.SPEC[s.spec].name + '」', el('p', 'soft', C.SPEC[s.spec].text)), card('これまで', story()), card('音', sounds()));
  }
  const RENDER = { month() { drawMonth(); }, people, record };
  Object.entries(TABS).forEach(([k, n]) => { const b = button(n, '', () => { closeSheet(); tab = k; RENDER[k](); show(k); }); b.dataset.t = k; $('nav').append(b); });

  /* ---------- 布陣 ---------- */
  function lineup(id) {
    return new Promise(res => {
      const D = R.RACES[id], all = C.riders(s, id); let line = C.lineup(s, id), tac = 'push';
      const cv = el('canvas', 'cv'), slots = el('div', 'shop'), note = el('p', 'soft'), draw = () => {
        slots.replaceChildren(...Object.entries(C.SLOT).map(([k, S]) => {
          const m = line[k] && C.by(s, line[k]), b = button('', 'slot ' + k, () => choose(k)), t = el('span'); t.append(el('b', 'n', m ? call(m.id) : 'いない'), el('small', '', m ? tireWord(m) + '・' + moodWord(m) : S.text)); b.append(el('span', '', S.name), m ? face(m.id) : el('span'), t, m ? letter(C.fit(s, id, m, k)) : el('span')); return b;
        })); const n = C.link(s, line), out = all.filter(m => !Object.values(line).includes(m.id)); note.textContent = '連携：' + (n >= 60 ? 'ぴったり' : n >= 40 ? '良い' : n >= 28 ? 'ふつう' : 'まだぎこちない') + (out.length ? '　／　出ない人：' + out.map(m => call(m.id)).join('・') : '');
      };
      /* 役割に入れる人を選ぶ。すでにほかの役割にいる人なら入れかえる */
      function choose(k) {
        closeSheet(); const over = el('div', 'over'), box = el('div', 'box'); over.onclick = e => { if (e.target === over) over.remove(); }; box.append(el('h2', '', C.SLOT[k].name + 'を選ぶ'), el('p', 'soft', C.SLOT[k].text));
        [...all].sort((a, b) => C.fit(s, id, b, k) - C.fit(s, id, a, k)).forEach(m => { const now = Object.keys(line).find(x => line[x] === m.id), b = button('', 'slot', () => { const old = line[k]; if (now) line[now] = old; line[k] = m.id; over.remove(); draw(); }), t = el('span'); t.append(el('b', 'n', call(m.id)), el('small', '', tireWord(m) + '・' + moodWord(m) + '・信頼は' + C.trustWord(m.trust))); b.append(el('span', '', now ? C.SLOT[now].name : '控え'), face(m.id), t, letter(C.fit(s, id, m, k))); box.append(b); });
        box.append(button('閉じる', 'sub2', () => over.remove())); over.append(box); document.body.append(over);
      }
      const tb = el('div', 'shop'); for (const k in C.TACTIC) { const b = button('', '', () => { tac = k; press(tb, b); }), sp = el('span', '', C.TACTIC[k].name); sp.append(el('small', '', C.TACTIC[k].text)); b.append(sp); b.setAttribute('aria-pressed', k === tac); tb.append(b); }
      $('lineup').replaceChildren(el('h2', '', D.name), card('', cv, el('p', '', D.text), el('p', 'soft', 'エースに要る力：' + D.course + '（目標' + D.goal + '位）')), el('p', 'soft', '走る5人と役割。文字は、その役割での強さ。押すと入れかわる。'), slots, note, ...(D.big ? [card('作戦'), tb] : []), button('この布陣で走る', 'go', () => { closeSheet(); res(['line', { ...line }, D.big ? tac : 'push']); })); draw(); show('lineup');
      const { g, X, Y } = terrain(cv, D.prof); g.fillStyle = '#ff8a1f'; g.fillRect(X(1) - 2, Y(1) - 14, 3, 14);
    });
  }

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
    g.fillStyle = '#14323a'; r.beats.forEach(b => { const x = r.last ? b.km : b.at2; if (x > km) { g.beginPath(); g.arc(X(x / race.km), Y(x / race.km), 3, 0, 7); g.fill(); } });
    g.fillRect(X(1) - 1, Y(1) - 16, 2, 16); g.fillStyle = '#ff8a1f'; g.beginPath(); g.moveTo(X(1), Y(1) - 16); g.lineTo(X(1) + 10, Y(1) - 11); g.lineTo(X(1), Y(1) - 6); g.fill();
    g.beginPath(); g.arc(X(q), Y(q) - 7, 7, 0, 7); g.fillStyle = r.last ? '#2452b8' : '#12806f'; g.fill(); g.lineWidth = 2.5; g.strokeStyle = '#fff'; g.stroke();
    const rest = race.km - km; $('rkm').textContent = rest <= 0 ? 'ゴール' : '残り ' + rest.toFixed(rest < 1 ? 1 : 0) + ' km';
    if (r.last) { bars($('rbars'), [['自分の脚', r.legs, r.legs < 25 ? 'x' : 'w']]); $('where').replaceChildren(); return; }
    bars($('rbars'), Object.keys(C.SLOT).filter(k => r.line[k]).map(k => [C.SLOT[k].name + '　' + call(r.line[k]), r.legs[k], r.legs[k] < 25 ? 'x' : k === 'ace' ? 'w' : '', r.legs[k] < 25 ? '限界' : r.legs[k] < 50 ? '苦しい' : r.legs[k] < 75 ? 'ふつう' : '元気']));
    const cell = (n, v) => { const c = el('span'); c.append(n, el('b', '', v)); return c; }; $('where').replaceChildren(cell('いまの順位', C.rank(s, r) + '位／' + (race.foes.length + 1) + '校'), cell('作戦', C.TACTIC[r.tactic].name));
  }
  async function log(text, cls, who) {
    if (replay()) return;
    showRace(); const box = $('log'); [...box.children].forEach(p => p.classList.add('old')); box.append(el('p', cls, fill(text, who)));
    while (box.children.length > 5) box.firstChild.remove();
    await wait(700 + text.length * 42);
  }
  async function ride(to) {
    if (replay()) { km = to; return; }
    showRace(); const from = km, t0 = performance.now(), id = setInterval(() => { km = from + (to - from) * Math.min(1, (performance.now() - t0) / 1450); profile(); Snd.ride({ v: 7, legs: r.last ? r.legs : r.legs.ace || 60, left: null }); }, 33);
    await wait(1500); clearInterval(id); Snd.ride(null); km = to; profile();
  }
  function openRace() { show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); $('ask').replaceChildren(); profile(); $('race').onclick = e => { if (wake && !e.target.closest('button')) wake(); }; }
  /* 開き直して同じ場面から始めるとき、レースの画面を出し直す */
  function showRace() { if (!replay() && $('race').hidden) { Snd.bgm('race'); openRace(); } }
  /* 無線の指示を1つ選ぶ */
  async function radio(b) {
    const l = C.opts(r, b); if (!l.length) return null;
    return must(l, await input(() => new Promise(res => {
      showRace(); const q = el('p', '', '無線：' + fill(b.q)); q.id = 'q'; profile();
      $('ask').replaceChildren(q, ...l.map((o, i) => {
        const id = r.line[o.s], p = C.chance(s, r, o, b.final), h = C.hears(s, r, o), bt = button('', 'o', () => { $('ask').replaceChildren(); res(i); }), to = el('div', 'to'), m = el('div', 'm');
        to.append(face(id), el('span', '', fill(o.t, id))); m.append(el('span', '', C.AB[o.ab] + '　見込み ' + Math.round(p * 100) + '％　脚 −' + o.cost), el('b', 'hear ' + (h >= .8 ? 'hi' : h < .6 ? 'lo' : ''), h >= .8 ? 'よく聞く' : h >= .6 ? 'たぶん聞く' : '聞かないかも')); bt.append(to, m); return bt;
      }));
    })));
  }
  async function play3d(o) {
    if (!scene || replay()) return;
    show('d3'); if (o.type !== 'lead') Snd.hush(); else Snd.se('kick'); const foe = race.foe || 'kiryu', name = FOE[foe][0], me = o.hero ? call(o.hero) : s.name, cams = $('cams');
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    const legs = r.last ? r.legs : r.legs.ace;
    await scene.play({ field: 80, ...o, env: r.env || 'clear', pro: !!r.last, rival: foe, se: k => Snd.se(k), rivalName: name, aceName: o.ace ? call(o.ace) : '', meName: me, say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && c[2] === k; if (on) { e.querySelector('i').textContent = k === 'H' ? me : k === 'R' ? name : call(o.ace); e.querySelector('b').textContent = c[3]; } e.classList.toggle('on', on); } },
      hud: h => { $('left').textContent = h.left === null ? '最後の峠' : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m'; $('gap').textContent = (h.who === 5 ? call(o.ace) + ' ' : '') + (h.over ? h.place + '位' : h.place + '番手') + (h.over || h.lag === null || h.lag < .05 ? '' : '　先頭と ' + h.lag.toFixed(1) + ' 秒'); Snd.ride({ v: h.v, legs, left: h.left }); } });
    Snd.ride(null); show('race'); profile();
  }
  const ENV = { rain: '空は低い。ゴールまで、雨が降り続くらしい。', fog: '峠の上は霧で、20メートル先が見えない。', high: '標高が高い。いつもより、息が浅くなる。', sunset: 'ゴールは夕方。最後の峠は、西日に染まる。' };
  async function runRace(id) {
    race = R.RACES[id]; const [, line, tac] = await input(() => lineup(id)); r = C.start(s, id, line, tac, rng); km = 0; const n0 = r.beats.length; r.beats = r.beats.map((b, i) => ({ ...b, at2: race.km * (b.final ? .93 : (i + 1) / (n0 + .3)) }));
    if (race.big) {
      await say(id === 'nat' ? 'camp' : season(C.month(s.t)), 'mori', [ENV[r.env] || '空は晴れ。風は、少しだけ。', '「無線、つながってます。…監督、みんなを、お願いします」']);
      if (!replay()) { Snd.bgm('race'); openRace(); } let i = 0;
      for (const b of r.beats) {
        await ride(b.at2); if (b.final && !replay()) Snd.bgm('climb'); for (const l of b.say) await log(l);
        const o = await radio(b); if (!o) { await log('指示を出せる部員が、もう前にいない。', 'bad'); continue; }
        await log('無線「' + o.t + '」', '', r.line[o.s]); const v = C.decide(s, r, o, rng, b.final); r.end = b.final ? { o, v } : null;
        if (!v.heard) await log('{P}は、指示を聞かなかった！', 'tip', v.id);
        if (!replay()) profile();
        if (++i === 2) await play3d(o.s !== 'ace' && v.heard && line.ace && ['flat', 'stam'].includes(o.ab) ? { type: 'wind', ok: v.ok, hero: v.id, ace: line.ace, from: v.from * 3, to: v.to * 2 } : { type: v.ok ? 'rise' : 'crack', hero: v.id, from: v.ok ? v.from * 3 + 3 : v.from * 2, to: v.ok ? v.to * 2 : v.to * 3 + 3 });
        if (!replay()) Snd.se(v.ok ? 'good' : 'bad'); await log(v.text, v.ok ? 'good' : 'bad', v.id); if (v.from !== v.to) await log('学校の順位が、' + v.from + '位から' + v.to + '位に' + (v.to < v.from ? '上がった。' : '下がった。'), 'tip');
      }
    }
    const e = r.end, out = C.finish(s, r, rng);
    if (race.big) { await ride(race.km); if (line.ace) await play3d(e && e.o.lead && e.v.heard ? { type: 'lead', hero: e.v.id, ace: line.ace, rank: out.place, me: out.place + 14, from: 6 } : { type: 'self', hero: line.ace, rank: out.place, from: out.place > 3 ? out.place + 3 : 5, sprint: !!e && e.o.ab === 'sprint' }); }
    if (!replay()) { $('race').onclick = null; Snd.ride(null); Snd.bgm('result'); } await result(out); race = r = null; await after(out);
  }
  function result(o) {
    if (replay()) return;
    return new Promise(res => {
      show('result'); const top = el('div', 'top' + (o.good ? '' : ' sad')), big = el('p', 'big' + (o.rank === 1 ? ' w' : ''), o.rank), tl = el('ol', 'pts2'); big.append(el('small', '', '位／' + o.of + '校'));
      top.append(...(o.ace ? [img(CUT(o.ace), 'me')] : []), el('h2', '', o.name), big);
      o.trace.forEach((x, i) => { const li = el('li', x.ok ? 'ok' : 'ng'); li.append(el('i', '', i + 1), el('span', '', fill(x.t, x.id) + (x.heard ? '' : '　→ 聞かずに、自分で動いた')), el('b', '', x.ok ? '決まった' : 'だめ')); tl.append(li); });
      const line = el('div', 'faces'); o.line.forEach(id => line.append(face(id)));
      $('result').replaceChildren(top, nums([['エース', o.ace ? call(o.ace) : '—'], ['個人の順位', o.ace ? o.place + '位' : '—'], ['目標の順位', R.RACES[o.id].goal + '位']]), card(o.good ? '目標達成！' : '目標に届かず', el('p', '', verdict(o))), ...(o.trace.length ? [card('無線の指示', tl)] : []), card('走った5人', line), button('次へ', 'go push', res));
    });
  }
  const verdict = o => o.rank === 1 ? '緑のジャージが、いちばん高い所に立った。' : o.id === 'pref' ? (o.rank <= 3 ? '3位以内。夏の全国への切符をつかんだ！' : o.good ? '4位。全国には1つ足りなかった。でも、部を残す条件は満たした。' : '3位以内には届かなかった。三枝たちの全国は、ここで終わった。') : o.id === 'nat' ? (o.good ? '全国の山で、最後まで戦った。山あいの学校の名前が、場内に流れた。' : '全国は遠かった。それでも、全員がゴールまで走りきった。') : R.RACES[o.id].keep ? (o.good ? '県で' + o.rank + '位。もう、弱い学校とは呼ばれない。' : '4位以内には届かなかった。何が足りないかは、もう分かっている。') : o.good ? '小さな大会の、小さな手ごたえ。' : '思ったようには、走れなかった。';
  async function after(o) {
    const bg = season(C.month(s.t)); if (o.ace && C.by(s, o.ace)) await say(bg, o.ace, [P[o.ace][o.good ? 'win' : 'lose']]);
    const hero = o.bold.find(b => b.ok && b.id !== o.ace && C.by(s, b.id)); if (hero) await say(bg, hero.id, [P[hero.id].win, '指示は、聞かなかった。それでも、あの動きが順位を上げた。…叱るか、ほめるか、少し迷った。']);
    const out = s.team.find(m => m.out > 1 && !m.hurt); if (out) await say('school', out.id, ['片付けの間、{P}は1人だけ、汚れていない自転車を拭いていた。', '「…次は、出られますか」']);
    if (R.RACES[o.id].keep && o.rank <= C.KEEP && s.results.filter(x => R.RACES[x.id].keep && x.rank <= C.KEEP).length === 1) await say('school', 'agent', ['職員室の前で、教頭先生が立ち止まった。', '「…' + o.rank + '位、ですか。約束は守ります。3月の廃部の話は、なしにしましょう」']);
    if (o.id === 'pref' && o.rank <= 3) await say('school', 'mori', ['「全国です！　監督、わたしたち、全国に行くんです！」', '記録帳の上に、涙が落ちて、字がにじんだ。']);
  }

  /* ---------- 半月 ---------- */
  async function halfMonth() {
    C.open(s, rng); if (s.t === 0) for (const [bg, who, lines] of T.INTRO) await say(bg, who, lines);
    const id = C.raceAt(s.t, s); let t, days = 0;
    if (s.skip > s.t || (s.skip === s.t && id)) { t = C.train(s, C.same(s), s.power, rng); }
    else { s.sum = null; const v = await plan(); if (!C.POWER[v[2]]) must([], 0); if (v[0] === 'skip') { s.skip = s.t + C.nextRace(s).n; s.sum = []; s.star = null; } t = C.train(s, v[1], v[2], rng); }
    if (s.sum) { s.sum.push(...t.up); if (t.star && !(s.star?.p > t.star.p)) s.star = t.star; if (id || t.hurt.length) { days = 1; t.up = s.sum; t.star = s.star; s.sum = null; } } // 続けて進めている間は、大会の前（かけがの時）にまとめて見せる
    if (!s.sum) await trained(t, days);
    for (const f of t.found) await say(season(C.month(s.t)), f.id, [stamp(undefined, '記録帳を見ていて、気づいた。' + call(f.id) + 'は、「' + C.BASE[f.b] + '」の伸びが、ほかの人よりずっと速い。素質がある。')]);
    if (t.hurt.length) s.skip = 0;
    if (id) { s.skip = 0; await runRace(id); } else { const e = C.eventOf(s, rng); if (e) await event(e); }
    if (s.t === 9) { if (C.by(s, 'ace')) await say('pass', 'ace', T.RETIRE); C.retire(s); }
    C.next(s);
  }
  async function finale() {
    const n = Math.min(...s.results.filter(o => R.RACES[o.id].keep).map(o => o.rank)); if (!replay()) Snd.bgm('result'); s.t = 23;
    for (const [bg, who, lines] of T.END[s.f.keep ? 'keep' : 'lose']) await say(bg, who, lines.map(t => fill(t, who, n)));
    await input(() => new Promise(res => {
      const g = el('div', 'folk'); s.team.forEach(m => { const b = el('button'); b.append(img(CUT(m.id)), el('span', '', call(m.id) + '　総合 ' + grade(C.overall(m)))); b.disabled = true; g.append(b); });
      const top = el('div', 'top'), big = el('p', 'big', n); big.append(el('small', '', '位（県の最高）')); top.append(img('cut_mori.webp', 'me'), el('h2', '', '監督1年目が終わった'), big);
      $('result').replaceChildren(top, card(s.f.keep ? '自転車部は、来年も続く' : 'あと1年だけ、待ってもらえることになった', el('p', '', '2年目からの、新入生集めと新しい部員は、次の版で入ります。')), nums([['評判', Math.round(s.fame)], ['全国', s.f.nat ? '出場' : '届かず'], ['残った部員', s.team.length + '人']]), card('今年の大会', calendar()), g, card('この1年', story()), button('題名に戻る', 'go', () => res(0))); show('result');
    }));
  }

  /* ---------- 題名から ---------- */
  function title(saved) {
    return new Promise(res => {
      show('title'); const fresh = button(saved ? 'はじめから' : meta.n ? 'もう1度、最後のレースから' : 'はじめる', saved ? 'sub2' : 'go', () => { if (!saved || fresh.dataset.ok) return res(false); fresh.dataset.ok = 1; fresh.textContent = 'いまの記録を消して、はじめから始める'; });
      $('start').replaceChildren(...(saved ? [button('続きから（' + saved.s.name + '監督・' + (saved.s.spec ? when(Math.min(23, saved.s.t)) : '最後のレース') + '）', 'go', () => res(true))] : []), fresh, sounds()); Snd.bgm('month');
    });
  }
  (async () => {
    setTimeout(() => window.Scene3D.make($('gl'), $('fx')).then(x => { scene = x; }, e => console.error(e)), 60); // 題名を先に出してから3Dを用意する
    window.touge = { get s() { return s; }, get scene() { return scene; }, get race() { return race; }, get r() { return r; } }; // 点検用
    let saved = null; try { saved = JSON.parse(await readSave() || 'null'); if (saved && saved.meta) Object.assign(meta, { bgm: saved.meta.bgm ?? 1, se: saved.meta.se ?? 1, n: saved.v >= 7 ? saved.meta.n : 0 }); if (saved && (saved.v !== VER || !saved.s)) saved = null; } catch (e) { console.error(e); saved = null; } // v6 までは選手編の記録。監督編には引き継げない
    Snd.set(meta);
    for (;;) {
      if (await title(saved)) { s = saved.s; seed = saved.seed; base = { seed, s: JSON.stringify(s) }; picks = saved.picks; at = 0; }
      else { const name = await setup(); seed = 1 + Math.floor(Math.random() * 2147483645); s = C.newGame(name, null); checkpoint(); }
      saved = null;
      for (let end = false; !end;) {
        try { if (!s.spec) await lastRace(); else if (s.t < 24) await halfMonth(); else { await finale(); end = true; } }
        catch (e) { // 保存した選択をたどれなかったときだけ、その半月の初めからやり直す
          console.error(e); if (!picks.length) throw e;
          s = JSON.parse(base.s); seed = base.seed; race = r = null; picks = []; at = 0; keep(); continue;
        }
        if (!end) checkpoint();
      }
      meta.n++; s = null; base = ''; picks = []; at = 0; keepMeta();
    }
  })();
})();
