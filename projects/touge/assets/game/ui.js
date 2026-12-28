// 監督編の画面と進行。決まり（数字）は core.js、文章は story.js・races.js、3D は scene.js、音は sound.js
// 途中保存（v12）：札を使う前の状態と乱数の種、そのあと選んだものの列を残す。開き直すと、選んだ列を表示なしで流して同じ場面まで進める。
(function () {
  'use strict';
  const C = window.Core, T = window.Story, R = window.Races, $ = i => document.getElementById(i), P = T.PEOPLE, K = C.K, Snd = window.Sound;
  let s = null, scene = null, wake = null, race = null, r = null, km = 0;

  /* ---------- 乱数と途中保存 ---------- */
  const VER = 21; let seed = 1, picks = [], at = 0, base = '', meta = { n: 0, bgm: 1, se: 1 }; // meta は学校をまたいで残る（終えた回数・音）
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
  /* 更新で中身が変わり、保存した番号が合わなくなったとき（札を使う前に戻す） */
  const must = (list, i) => { if (!list[i]) throw new Error('保存と中身が合わない'); return list[i]; };

  /* ---------- 部品 ---------- */
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  const button = (text, cls, fn) => { const b = el('button', cls, text); if (fn) b.onclick = e => { Snd.se('tap'); fn(e); }; return b; };
  const press = (box, b) => [...box.children].forEach(x => x.setAttribute('aria-pressed', x === b));
  const TABS = { month: '練習', people: '部員', record: '学校' };
  let home = 'month', pan = false; // home=1つ目のタブが開く画面（月の初めは練習、札を選ぶ間は日程） pan=日程の画面の上に、枠で重ねて話す
  function show(id) {
    if ($(id).hidden && !(pan && id === 'story')) { const w = $('wipe'); w.className = ''; void w.offsetWidth; w.className = 'on'; } // 画面が替わる時だけ、斜めの線が走る
    document.querySelectorAll('.scr').forEach(e => { e.hidden = e.id !== id; }); $(id).scrollTop = 0;
    if (id !== 'race' && scene) scene.stop(); $('nav').hidden = !TABS[id] && !(id === 'days' && home === 'days'); [...$('nav').children].forEach(b => { const m = b.dataset.t === 'month'; b.setAttribute('aria-current', m ? id === home : b.dataset.t === id); if (m) b.textContent = home === 'days' ? '日程' : '練習'; });
  }
  /* 待つ。レース中は画面のタップで早められる */
  const quick = ms => race && meta.fast ? ms * .5 : ms; // 大会の速さ
  const wait = t => new Promise(res => { const ms = quick(t); const end = () => { clearTimeout(id); wake = null; res(); }, id = setTimeout(end, ms); wake = end; });
  const bar = (v, cls) => { const b = el('div', 'bar ' + (cls || '')), i = el('i'); i.style.width = C.clamp(v) + '%'; b.append(i); return b; };
  function bars(box, rows) { box.replaceChildren(); rows.forEach(([n, v, c, t]) => box.append(el('span', '', n), bar(v, c), el('b', '', t ?? Math.round(v)))); return box; }
  const card = (title, ...body) => { const c = el('div', 'card'); if (title) c.append(el('b', '', title)); c.append(...body); return c; };
  function seg(items, cur, label, fn) {
    const g = el('div', 'seg'); g.setAttribute('role', 'group'); g.setAttribute('aria-label', label);
    items.forEach(([k, t]) => { const b = button(t, '', () => { press(g, b); fn(k); }); b.setAttribute('aria-pressed', k === cur); g.append(b); });
    return g;
  }
  const img = (src, cls) => { const i = el('img', cls); i.src = src; i.alt = ''; return i; };
  const A = id => s?.folk?.[id]?.face || id; // 絵の名前。2年目からの人は、顔の番号（n1〜n9）
  const face = k => img(A(k) + '.jpg', 'fc');
  const rider = (k, pose = 'ride') => { const d = el('div', 'ride'); d.append(img(pose + '_' + A(k) + '.webp')); return d; }; // こぐ絵。up=立ちこぎ low=伏せる
  const grade = v => 'GFEDCBAS'[C.clamp(Math.floor(v / 10) - 2, 0, 7)], letter = v => { const g = grade(v); return el('b', 'g g' + g, g); }; // 30でF、10ごとに1つ上がり、90からS
  const CUT = k => 'cut_' + A(k) + '.webp', call = id => P[id].call, chip = (t, c) => el('span', 'chip ' + (c || ''), t), nums = rows => { const d = el('div', 'nums'); rows.forEach(([n, v]) => { const c = el('div', 'card'); c.append(el('b', '', v), n); d.append(c); }); return d; };
  /* 学年の小さな札。o=顔の左上に重ねる */
  const gr = (m, o) => el('u', 'gr' + (o ? ' o' : ''), m.grade + '年'), cut = (id, m) => CUT(MOOD.has(A(id) + '_' + m) ? A(id) + '_' + m : id);
  /* 文の {…} を置きかえる。who は {P}、n は {n} */
  const fill = (t, who, n) => t.replace(/\{(me|S|P|E|B|R|n)\}/g, (_, k) => k === 'me' ? s.name : k === 'S' ? C.SPEC[s.spec].name : k === 'n' ? n : k === 'P' ? call(who) : k === 'E' ? (r.line.ace ? call(r.line.ace) : 'エース') : k === 'B' ? (r.line.brk ? call(r.line.brk) : '逃げ役') : race.foe.call);
  const when = t => C.month(t) + '月 ' + (t % 2 ? '後半' : '前半'), season = m => m === 4 ? 'spring' : m === 7 ? 'camp' : m >= 9 && m <= 11 ? 'autumn' : m === 12 || m <= 3 ? 'winter' : 'pass';
  const tireWord = m => m.hurt ? 'けが　あと' + m.hurt * 3 + '日' : C.shown(m) > 65 ? 'くたくた' : C.shown(m) > 45 ? '疲れ気味' : C.shown(m) > 25 ? 'ふつう' : '元気';
  const moodWord = m => m.mood >= 75 ? '絶好調' : m.mood >= 55 ? '前向き' : m.mood >= 38 ? 'ふつう' : m.mood >= 22 ? '元気がない' : '辞めそう';

  /* ---------- 会話 ---------- */
  /* lines は文字か、部品（change・stamp が返すもの） */
  const MARKS = /^(?:@(\w+) ?)?([~!]?)([\s\S]*)$/, MOOD = new Set(['ace', 'iguchi', 'hayase', 'togawa', 'kusunoki', 'asahina', 'kijima', 'ashida'].flatMap(k => ['smile', 'sad', 'fire'].map(m => k + '_' + m))); let stopAt = null; // MOOD=絵のある表情。新入生の顔 n1〜n9 は、表情の絵ができたら ...T.FACES を足す
  async function say(bg, who, lines, opts, name) {
    if (replay()) return opts ? must(opts, await input()) : undefined;
    if (pan) paint(); show('story'); $('story').classList.toggle('pan', pan); $('story').style.backgroundImage = pan ? '' : `url(bg_${bg}.jpg)`; if (pan) $('days').hidden = false; $('opts').replaceChildren(); $('when').textContent = stopAt == null ? when(s.t) : C.month(s.t) + '月　' + (C.DAY[stopAt].name === 'ふつう' ? 'いつもの日' : C.DAY[stopAt].name + 'の日').replace('前の日', '前').replace('来るの日', '来た日'); if (stopAt != null) $('when').prepend(icon(stopAt));
    $('who').hidden = !who; const f = $('face'), foe = who === 'rival' ? R.ACES.kiryu : who?.pic && who, mine = foe ? foe.pic : who ? CUT(who) : '', look = (src, turn) => { const pic = pan ? `url(${src}),url(bg_${bg}.jpg)` : src ? `url(${src})` : 'none'; if (f.dataset.k === pic) return; f.dataset.k = pic; f.style.backgroundImage = pic; f.style.animation = 'none'; void f.offsetWidth; f.style.animation = turn ? 'kawaru .18s ease-out' : ''; }; look(mine);
    f.className = foe ? 'full' : ''; if (who) { $('who').textContent = (foe || P[who]).name; const m = C.by(s, who); if (foe) $('who').append(el('u', 'gr', foe.school)); else if (m) $('who').append(gr(m)); else if (s) { const x = C.alumni(s).find(x => x.id === who); if (x) $('who').append(el('u', 'gr', C.jobOf(x).n)); } } $('who').className = foe?.school === '北稜' ? 'r' : '';
    if (!foe) for (const m of ['smile', 'sad', 'fire']) if (MOOD.has(A(who) + '_' + m)) new Image().src = cut(who, m); // 先に読んでおく。替わる瞬間に顔が消えないように
    const face1 = m => look(m ? cut(who, m) : mine, 1);
    /* 行の頭の印どおりに、顔を変え、間をおき、揺らす */
    async function tell(l) {
      const [, m, k, t] = MARKS.exec(l), b = $('talk'); b.classList.remove('jolt'); Snd.dim(k === '~'); face1(m);
      if (k === '~') { $('tap').hidden = true; $('line').textContent = '……'; await new Promise(res => setTimeout(res, 750)); }
      $('line').textContent = fill(t, name || who); if (k === '!') { void b.offsetWidth; b.classList.add('jolt'); Snd.se('tap'); }
    }
    for (let i = 0; i < lines.length; i++) {
      const stay = opts && i === lines.length - 1, l = lines[i];
      if (typeof l === 'string') await tell(l); else { const q = l.querySelector('.r'), m = q && MARKS.exec(q.textContent); if (m) { q.textContent = m[3]; face1(m[1]); } $('line').replaceChildren(l); } $('tap').hidden = !!stay;
      if (stay) break;
      await new Promise(res => setTimeout(res, 180)); // 連打で読み飛ばさないように
      await new Promise(res => { $('story').onclick = res; }); $('story').onclick = null;
    }
    if (opts) return must(opts, await input(() => new Promise(res => opts.forEach((o, i) => {
      const b = button(fill(o.t, name || who), 'o', ev => { ev.stopPropagation(); $('opts').replaceChildren(); res(i); });
      if (o.hard) { const id = o.hard[0] === '*' ? who : o.hard[0], m = C.by(s, id), q = m ? m.trust - o.hard[1] : -99, d = el('div', 'm'); d.append(el('span', '', call(id) + 'の信頼がいる'), el('b', 'odd ' + (q >= 0 ? 'hi' : q > -10 ? '' : 'lo'), q >= 0 ? '届きそう' : q > -10 ? 'もう少し' : 'まだ遠い')); b.append(d); }
      if (o.up) b.append(el('span', 'up', o.up));
      if (o.get) { const g = T.TALK[who].get[o.get], d = el('div', 'm'); d.append(el('span', '', g.text), el('b', 'odd hi', (o.get === 'skill' ? '特技　' : '変化　') + g.name)); b.append(d); }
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
  const stamp = (ok, text) => { const d = el('div'); if (ok !== undefined) d.append(el('b', 'ban' + (ok ? '' : ' x'), ok ? '届いた！' : '届かない…')); d.append(el('span', 'r', text)); return d; };
  /* 止まった日の短い話 */
  async function stop(e) {
    stopAt = s.day.d; const b = copy(), bg = e.bg === 'pass' ? season(C.month(s.t)) : e.bg, o = await say(bg, e.who, e.lines, e.opts) || e; C.settle(s, e, o);
    const c = change(b); await say(bg, e.who, [...(o.r ? [stamp(undefined, fill(o.r, e.who))] : []), ...(c ? [c] : [])]); stopAt = null;
  }
  async function event(e) {
    const b = copy(), quit = e.id.startsWith('quit-'), bg = ['pass', 'spring', 'autumn', 'winter'].includes(e.bg) ? season(C.month(s.t)) : e.bg, o = await say(bg, e.who, e.lines, C.choices(s, e)), v = C.settle(s, e, o);
    if (v.ok !== undefined && !replay()) Snd.se(v.ok ? 'good' : 'bad');
    await say(bg, e.who, [stamp(v.ok, fill(v.r, e.who)), change(b)].filter(Boolean)); if (quit && !C.by(s, e.who)) await say('school', 'mori', ['森下が、記録帳のページを、そっと閉じた。「…残りは、' + s.team.length + '人です」']);
  }

  /* 月に1人、自分から声をかける。何回目まで聞いたかは丸の数 */
  const dots = id => { const d = el('span', 'dots'), n = s.talk[id] || 0; d.setAttribute('aria-label', T.TALK[id].steps.length + '回のうち' + n + '回'); for (let i = 0; i < T.TALK[id].steps.length; i++) d.append(el('i', i < n ? 'on' : '')); return d; };
  async function calling() {
    const l = C.talkers(s); if (!l.length) return;
    const id = await input(() => new Promise(res => {
      const box = el('div', 'rows'), end = s.t <= 9;
      l.forEach(m => { const b = button('', '', () => res(m.id)), d = el('div'), h = el('b', '', call(m.id)); h.append(gr(m), dots(m.id)); if (end && m.grade > 2) h.append(el('em', '', 'あと' + ((9 - s.t) / 2 + 1) + '回で引退')); d.append(h, el('small', '', T.TALK[m.id].hook[s.talk[m.id] || 0])); b.append(face(m.id), d); box.append(b); });
      $('call').replaceChildren(el('h2', '', C.month(s.t) + '月。だれに声をかける？'), el('p', 'soft', '月に1人だけ。丸が全部うまると、その子が変わる。'), box, button('今月は、見守る', 'sub2', () => res(''))); show('call');
    }));
    if (!id) return; const e = must(l.filter(m => m.id === id).map(m => T.TALK[m.id].steps[s.talk[m.id] || 0]), 0), b = copy(), bg = e.bg === 'pass' ? season(C.month(s.t)) : e.bg, o = await say(bg, id, e.lines, e.opts); C.talk(s, id, o);
    if (!replay()) Snd.se('good'); const g = C.gotOf(C.by(s, id));
    await say(bg, id, [stamp(undefined, fill(o.r, id)), change(b), ...(o.get ? [stamp(undefined, call(id) + (o.get === 'skill' ? 'に、特技「' : 'が変わった。「') + g.name + '」。' + g.text + '。')] : [])].filter(Boolean));
  }

  /* ---------- 名前と、得意分野 ---------- */
  function setup() {
    return new Promise(res => {
      show('setup'); const lab = el('label', '', '監督の名前'), nm = el('input'), box = el('div', 'pick'); lab.htmlFor = nm.id = 'nm'; nm.maxLength = 12; nm.placeholder = '青木'; nm.autocomplete = 'off'; let spec = 'climb';
      box.append(...Object.entries(C.SPEC).map(([k, v]) => { const b = button(v.name, '', () => { spec = k; press(box, b); }); b.append(...v.menu.map(x => el('small', '', menuName(x)))); b.setAttribute('aria-pressed', k === spec); return b; }));
      $('setup').replaceChildren(el('h2', '', '母校の監督になる'), img('me_calm_p.webp', 'pic'), lab, nm, el('p', '', '得意分野を1つ選ぶ'), box, el('p', 'soft', '選んだ2つの練習は、部員がいつもより伸びます。「作戦」は、大会の指示も通りやすくなります。'), button('就任する', 'go push', () => { nm.blur(); res([nm.value.trim() || nm.placeholder, spec]); }));
    });
  }

  /* ---------- 月の初め：8人の個人練習を決める ---------- */
  let onWay = null; // 分かれ道を押した時
  const WAYN = ['山の道', '川の道'];
  let act = null, tab = 'month', draft = null, power = 'mid', word = '', sel = null; // sel=練習を選んでいる部員
  /* ---------- 日程の札 ---------- */
  /* 日の印。太い線の絵を、その場で描く（w=白 c=色） */
  const ICON = {
    wheel: '<circle class="w" cx="12" cy="12" r="9.5"/><circle cx="12" cy="12" r="6.500"/><path d="M12 5.500v13M5.500 12h13M7.400 7.400l9.200 9.200M16.600 7.400l-9.200 9.200"/><circle class="c" cx="12" cy="12" r="2"/>',
    bed: '<path class="c" d="M2 10h20v4H2z"/><path d="M5 14v7M19 14v7M5 18h14"/><path class="w" d="M3 6.500h6V10H3z"/>',
    cam: '<path class="w" d="M2 7h5l2-3h6l2 3h5v13H2z"/><circle class="c" cx="12" cy="13" r="4.500"/><path d="M18.500 10h1"/>',
    roller: '<circle class="w" cx="12" cy="8" r="6"/><path d="M12 8h0M2 21h20"/><circle class="c" cx="7" cy="17" r="2.800"/><circle class="c" cx="17" cy="17" r="2.800"/>',
    camp: '<circle class="w" cx="8" cy="7" r="3.6"/><path class="c" d="M2 20c0-5 2-8 6-8s6 3 6 8z"/><circle class="w" cx="17" cy="8.5" r="3"/><path class="w" d="M14.5 20c0-4 .5-6.5 3-6.5 3 0 4.5 2.5 4.5 6.5z"/>',
    coach: '<path class="c" d="M3 9h11l7-3v5l-4 1a6.5 6.5 0 1 1-13 1z"/><circle class="w" cx="10.5" cy="14" r="2.5"/><path d="M6 6V2.5M10 6V3.5"/>',
    bath: '<path class="c" d="M2.5 13h19c0 5-3 8-9.5 8s-9.5-3-9.5-8z"/><path d="M7 10c-2-2.5 2-4 0-7M12 10c-2-2.5 2-4 0-7M17 10c-2-2.5 2-4 0-7"/>',
    gift: '<path class="w" d="M12 3c2 0 9 11 9 14s-2 4-9 4-9-1-9-4S10 3 12 3z"/><path d="M8 14h8v7H8z" fill="#111"/>',
    scout: '<path class="w" d="M2.5 6 9 3.5l6 2.5 6.5-2.5v14L15 20l-6-2.5L2.5 20z"/><path d="M9 3.5v14M15 6v14"/><circle class="c" cx="12" cy="11" r="2.5"/>',
    drill: '<path class="c" d="M12 2c1 5 7 7 7 13a7 7 0 0 1-14 0c0-3 2-4 2.5-7 1.5 1 2 2 2.5 3 1.5-2 2.5-5 2-9z"/><path class="w" d="M12 21.5c-2.5 0-3.5-1.5-3.5-3.5s2.5-2.5 3.5-5c1 2.5 3.5 3 3.5 5s-1 3.5-3.5 3.5z"/>',
    rain: '<path class="c" d="M2 12a10 9 0 0 1 20 0c-2-2-4.5-2-6.700 0-2-2-4.600-2-6.600 0C6.5 10 4 10 2 12z"/><path d="M12 12v7c0 3-4.5 3-4.5 0M12 3V1.5"/>',
    exam: '<path class="w" d="M3 3h12v18H3z"/><path d="M6 8h6M6 12h5M6 16h3"/><path class="c" d="m12 18 1-4 6.5-7 3 2.700-6.5 7z"/>',
    race: '<path d="M5 22V2.5"/><path class="w" d="M5 3h16v11H5z"/><path fill="#111" stroke="none" d="M5 3h4v3.700H5zM13 3h4v3.700h-4zM9 6.700h4v3.700H9zM17 6.700h4v3.700h-4zM5 10.400h4V14H5zM13 10.400h4V14h-4z"/>',
    '': '<circle class="w" cx="12" cy="12" r="9.5"/><circle class="c" cx="12" cy="12" r="2.5"/><path d="M12 2.5v7M12 14.5v7M2.5 12h7M14.5 12h7"/>',
  };
  const icon = k => { const e = el('span', 'ico'); e.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true">' + ICON[k] + '</svg>'; return e; }, tint = d => d === 'race' ? ' race' : d === 'drill' ? ' gold' : C.DAY[d].good ? ' good' : d ? ' bad' : '';
  const SHORT = { climb: '登り', sprint: 'もがき', flat: '平地', stam: '距離', tech: '下り', read: '集団', rest: '休み' }; // 個人練習の短い名前
  /* いまの力から、次の文字まで。pct=棒の長さ soon=もうすぐ上がる */
  const pct = v => v < 30 ? v / .3 : v >= 90 ? 100 : v % 10 * 10, soon = (m, k) => { const v = C.ab(m, k); return v < 90 && (v < 30 ? 30 - v : 10 - v % 10) <= 3; }, next = v => 'GFEDCBAS'[Math.min(7, 'GFEDCBAS'.indexOf(grade(v)) + 1)];
  const LANE = [['峠', ['climb'], 'up'], ['川沿い', ['flat', 'sprint', 'stam', 'read'], ''], ['川沿い', ['flat', 'sprint'], ''], ['遠出', ['stam', 'read'], ''], ['下り', ['tech'], 'low']], POSE = { climb: 'up', sprint: 'up', flat: 'low', stam: 'ride', tech: 'low', read: 'ride' };
  const isRace = i => i % 3 === 2 && !!C.raceAt(s.t - s.t % 2 + (i > 2 ? 1 : 0), s); let painted = '';
  const pin = (p, box) => { const e = box.querySelector('#me'); if (e) e.style.left = p ? (p - .5) / 6 * 100 + '%' : '5%'; };
  /* 日程の画面。上は今月の6日ぶんの道、中は個人練習ごとに分かれて走る部員、deck=下の段。deck が無い時は、まだ描いていなければ描く */
  function paint(deck) {
    const now = s.t + '-' + s.p, box = $('days'); box.querySelectorAll('.pop').forEach(e => e.remove()); if (!deck && painted === now) return; painted = now;
    const sn = season(C.month(s.t)), road = el('div', 'route'), field = el('div', 'field ' + sn), t0 = s.t - s.t % 2, nx = C.nextRace(s), who = s.capt && C.by(s, s.capt) ? s.capt : s.team[0]?.id, tags = el('div', 'tags');
    const spot = (d, h, i, w) => { const g = isRace(i), e = el('div', 'spot' + (i < s.p ? ' past' : '') + tint(g ? 'race' : d)), ic = el('i', h ? 'hs' : ''); e.dataset.i = i; if (w !== undefined) e.dataset.w = w; ic.append(h ? face(h) : icon(g ? 'race' : d)); e.append(ic, el('span', '', g ? '大会' : h ? call(h) : C.DAY[d].name)); return e; };
    [0, 3].forEach(b => { const u = t0 + (b ? 1 : 0), F = s.fork[u]; if (!F) return road.append(...s.road[u].map((d, i) => spot(d, s.host[u][i], b + i))); const k = el('div', 'fork'); F.forEach((x, w) => { const r = button('', '', () => onWay?.(w)); r.setAttribute('aria-label', WAYN[w]); r.disabled = C.forkAt(s) !== u; r.append(el('em', '', WAYN[w][0]), ...x.d.map((d, i) => spot(d, x.h[i], b + i, w))); k.append(r); }); road.classList.add('split'); road.append(k); });
    if (who) { const me = face(who); me.id = 'me'; road.append(me); pin(s.p, road); }
    field.style.setProperty('--bg', `url(bg_${sn}.jpg)`); tags.append(el('b', '', C.month(s.t) + '月　' + (s.p > 5 ? '月の終わり' : s.p ? 'あと' + (6 - s.p) + '日' : '1日目から'))); if (nx) tags.append(el('span', '', R.RACES[nx.id].name.split('　')[0] + (nx.days ? 'まで' + nx.days + '日' : '、当日'))); field.append(tags);
    const off = s.team.filter(m => C.work(m) === 'rest'); let talk = 0; const mix = s.team.filter(m => LANE[1][1].includes(C.work(m))).length < 6; // 平らな道は、5人までなら1本
    LANE.forEach(([name, ks, pose], n) => {
      const l = s.team.filter(m => ks.includes(C.work(m))); if (!l.length || (mix ? n === 2 || n === 3 : n === 1)) return;
      const ln = el('div', 'ln ' + pose), hot = l.find(m => soon(m, C.work(m))) || l.find(m => C.shown(m) > 55) || ((s.t + s.p + n) % 3 ? null : l[(s.t + s.p) % l.length]); ln.append(el('i'), el('b', '', name));
      l.forEach((m, i) => {
        const k = C.work(m), b = button('', 'rd', () => person(m)), low = C.shown(m) > 65, near = soon(m, k), tg = el('span', 'nmt' + (low ? ' x' : ''), call(m.id)), r = rider(m.id, POSE[k]);
        b.style.left = 13 + (i + .5) * 84 / l.length + '%'; b.setAttribute('aria-label', call(m.id) + '、' + menuName(k) + '、' + tireWord(m)); tg.append(el('small', '', SHORT[k]), bar(100 - C.shown(m), low ? 'x' : C.shown(m) > 45 ? 'w' : '')); r.firstChild.style.animationDelay = -.17 * i + 's'; b.append(r, tg);
        if (m === hot && talk < 2) { talk++; b.append(el('em', near ? 'y' : '', T.HUM[m.id][near ? 0 : C.shown(m) > 55 ? 1 : 2])); if (i / l.length >= .5) b.classList.add('e'); } ln.append(b);
      }); field.append(ln);
    });
    if (off.length) { const ln = el('div', 'ln rest'); ln.append(el('b', '', '休み')); off.forEach(m => { const b = button(call(m.id) + (m.hurt ? '　けが' : ''), 'rs', () => person(m)); b.prepend(face(m.id)); ln.append(b); }); field.append(ln); }
    box.classList.remove('run'); box.replaceChildren(road, field, ...(deck ? [deck] : []));
  }
  /* 札を1枚選ぶ。下の段は、森下のひと言と手札（評判で4〜6枚）。分かれ道の手前では、行く道も選ぶ */
  function choose() {
    return new Promise(res => {
      let on = -1, way = 0; const box = $('days'), deck = el('div', 'deck'), w = el('p', 'word'), many = s.hand.length > 4, hand = el('div', 'hand' + (many ? ' h' + s.hand.length : '')), go = button('札を選んでください', 'go', () => step()), used = [], pic = s.hand.map(c => { const l = s.team.filter(m => !m.hurt && !used.includes(m.id)).sort((a, b) => C.ab(b, c.k) - C.ab(a, c.k)); if (l[0]) used.push(l[0].id); return l[0]?.id; });
      const stopOf = c => { const a = C.land(s, c, way); return isRace(a.to - 1) ? 'race' : a.d; };
      const tip = () => {
        const u = C.forkAt(s); if (u != null && u % 2 === (s.p > 0 ? 1 : 0) && s.hand.some(c => s.fork[C.land(s, c).u])) return '道が分かれます。「山の道」は良い日も悪い日も多く、「川の道」は静かです。上の道を押すと、行くほうを選べます';
        const d = ['drill', 'coach', 'camp', 'scout', 'bath', 'gift'].find(d => s.hand.some(c => stopOf(c) === d)), c = s.t && d && s.hand.find(c => stopOf(c) === d), near = s.team.find(m => C.work(m) !== 'rest' && soon(m, C.work(m)));
        return (c ? c.n + '日の札で、「' + C.DAY[d].name + '」に止まれます。' : '札の日数だけ進んで、全員でその練習をします。') + (near ? call(near.id) + 'さん、' + C.AB[C.work(near)] + 'がもうすぐ上がります' : c ? '' : '止まった日のことも起きます');
      };
      function draw() {
        const at = on < 0 ? null : C.land(s, s.hand[on], way), u = C.forkAt(s); box.querySelectorAll('.spot').forEach(e => e.classList.toggle('on', !!at && +e.dataset.i === at.to - 1 && (e.dataset.w === undefined || +e.dataset.w === (at.u === u ? way : 0)))); box.querySelectorAll('.fork').forEach(f => [...f.children].forEach((b, i) => b.setAttribute('aria-pressed', !b.disabled && i === way))); w.replaceChildren(face(at?.who || 'mori'));
        if (!at) w.append(el('span', '', tip()));
        else { const c = s.hand[on], k = stopOf(c), d = el('span'), q = el('span', 'dk' + tint(k), k === 'race' ? '大会の日。必ず止まる' : at.who ? (x => C.jobOf(x).n + 'の' + call(x.id) + '：' + C.jobOf(x).t[C.jobLv(s, x) - 1])(s.left.find(x => x.id === at.who)) : C.DAY[k].name + '：' + T.DAYS[k].text); q.prepend(icon(k)); d.append(el('b', '', '全員の' + Object.keys(C.MENU[c.k].w).filter(x => C.MENU[c.k].w[x] > .2).map(x => C.BASE[x]).join('と') + 'が伸びる'), q); w.append(d); }
        hand.replaceChildren(...s.hand.map((c, i) => { const d = stopOf(c), b = button('', c.k + tint(d), () => { on = i; draw(); }), sm = el('small', '', d === 'race' ? '大会' : C.DAY[d].name), p = el('div', 'cp'); if (pic[i]) p.append(rider(pic[i], POSE[c.k])); sm.prepend(icon(d)); b.setAttribute('aria-pressed', on === i); b.append(p, el('b', '', c.n), el('span', '', many ? SHORT[c.k] : menuName(c.k)), sm); return b; }));
        go.disabled = !at; go.textContent = at ? at.n + '日 進める' : '札を選んでください';
      }
      function step() { closeSheet(); hand.querySelectorAll('button').forEach(b => { b.disabled = true; }); go.disabled = true; home = ''; $('nav').hidden = true; const at = C.land(s, s.hand[on]); onWay = null; pin(at.to, box); box.classList.add('run'); Snd.se('kick'); setTimeout(() => res(on + (s.fork[at.u] ? way * 10 : 0)), 1000); }
      onWay = v => { way = v; draw(); }; deck.append(w, hand, go); paint(deck); draw(); Snd.bgm('month'); tab = home = 'days'; show('days');
    });
  }
  /* 2人組を選ぶ札 */
  function duoSheet() {
    closeSheet(); const over = el('div', 'over'), box = el('div', 'box'), g = el('div', 'pickd'), note = el('div', 'card'), was = (s.pair || []).slice(); let two = was.slice();
    const close = v => { s.pair = v && v.length > 1 ? v : null; if (s.pair) { C.together(s, draft, s.pair[0]); word = '「' + s.pair.map(call).join('と') + '、今月は2人で走ってもらいますね」'; } over.remove(); drawMonth(); }; over.onclick = e => { if (e.target === over) close(was); }; over.setAttribute('role', 'dialog'); over.setAttribute('aria-label', '2人組');
    const draw = () => {
      g.replaceChildren(...s.team.map(m => { const b = button('', '', () => { two = two.includes(m.id) ? two.filter(x => x !== m.id) : [...two.slice(-1), m.id]; draw(); }), v = two.length === 1 && two[0] !== m.id ? C.bond(s, two[0], m.id) : null; b.disabled = !!m.hurt; b.setAttribute('aria-pressed', two.includes(m.id)); b.append(gr(m, 1), face(m.id), el('b', '', call(m.id)), el('small', v >= C.DUO ? 'good' : '', m.hurt ? 'けが' : v == null ? '　' : '仲 ' + Math.round(v))); return b; }));
      if (two.length > 1) { const v = C.bond(s, ...two); note.replaceChildren(el('b', '', two.map(call).join('と') + '　仲 ' + Math.round(v)), bar(v, v >= C.DUO ? '' : 'w'), el('p', '', v >= C.DUO ? '合わせ技が使える。片方がエースのとき、もう1人が最後の5kmで力になる。' : '仲が' + C.DUO + 'になると、合わせ技が使える。あと、およそ' + Math.ceil((C.DUO - v) / 24) + 'か月。')); }
      else note.replaceChildren(el('b', '', two.length ? 'もう1人を選ぶ' : '2人を選ぶ'), el('p', '', '同じ個人練習をして、1.15倍伸び、仲がぐっと深まる。仲が' + C.DUO + 'になると、大会で合わせ技が使える。'));
      ok.disabled = two.length === 1; ok.textContent = two.length ? 'この2人で組む' : '組ませない';
    };
    const ok = button('', 'go', () => close(two)); draw(); box.append(el('h2', '', 'だれとだれを組ませる？'), g, note, ok, button('閉じる', 'sub2', () => close(was))); over.append(box); document.body.append(over);
  }
  const mates = (id, k) => s.team.filter(m => m.id !== id && !m.hurt && draft[m.id] === k).length, inPair = id => !!s.pair?.includes(id) && C.paired(s, draft), view = m => C.outlook(s, m, draft[m.id], power, mates(m.id, draft[m.id]), inPair(m.id));
  const BADGE = ['hurt', 'mood'], menuName = k => C.MENU[k].name, speak = (t, c) => t.replace('{k}', c.k ? menuName(c.k) : '').replace('{o}', c.with ? call(c.with) : '');
  /* 札の中身を、監督に分かる言葉で */
  const about = c => c.type === 'ask' ? menuName(c.k) + 'をやりたい' : c.type === 'pair' ? call(c.with) + 'と同じ練習がしたい' : c.type === 'hurt' ? (c.n > 1 ? '次は、けがをする' : '痛めかけ。休ませたい') : c.n > 1 ? '次は、辞めると言いだす' : '元気がない';
  function hint(nx) {
    if (word) return word; const name = l => l.map(call).slice(0, 3).join('と'), bad = s.cards.filter(c => BADGE.includes(c.type) && !C.answers(s, c, draft)), last = bad.filter(c => c.n > 1), hot = s.team.filter(m => view(m).risk > .03);
    if (last.length) return '「' + name(last.map(c => c.id)) + '、前からです。今月も見逃したら、もう…」';
    if (bad.length) return '「' + name(bad.map(c => c.id)) + (bad[0].type === 'hurt' ? 'の走り方が、変です。休ませませんか？」' : '、元気がないです。休むか、好きな練習を」');
    if (hot.length) return '「' + name(hot.map(m => m.id)) + '、このままだと、どこか痛めそうです」';
    if (nx && nx.n < 2) return power === 'low' ? '「今月は大会です。軽めなら、疲れを抜いて走れますね」' : '「今月は大会です。軽めにすると、疲れを抜いて走れます」';
    if (s.hw && !s.hw.done[0] && C.by(s, s.hw.id) && draft[s.hw.id] !== s.hw.ab) return '「宿題は、' + call(s.hw.id) + 'の「' + C.AB[s.hw.ab] + '」を ' + hwUp(s.hw) + ' にすることです。' + menuName(s.hw.ab) + 'は、どうですか？」';
    if (s.cards.some(c => !C.answers(s, c, draft))) return '「何か言いたそうな子がいます。押して、聞いてあげてください」';
    return '「' + C.SPEC[s.spec].menu.map(menuName).join('と') + 'は、監督の得意分野です。いつもより伸びますよ」';
  }
  function month() {
    return new Promise(res => {
      act = v => { act = null; closeSheet(); res(v); }; draft = Object.fromEntries(s.team.map(m => [m.id, m.menu])); power = s.power; word = ''; sel = null;
      drawMonth(); Snd.bgm('month'); tab = home = 'month'; show('month');
    });
  }
  /* 立つ場所。札の立った子は後ろの列の左右（吹き出しの下）、残りは名簿の順 */
  function places() {
    const n = Math.min(4, Math.ceil(s.team.length / 2)), [a, b] = s.cards.map(c => [c.id, c.with].filter(Boolean)), side = [...(a || []), ...(b || [])], rest = s.team.map(m => m.id).filter(id => !side.includes(id)), left = a || [], right = (b || []).slice().reverse(), back = [...left, ...rest.splice(0, Math.max(0, n - side.length)), ...right];
    return [back, rest];
  }
  /* 個人練習の上の半分：選んだ1人と、今月ねらう力。下に並ぶ顔で、ほかの人に替えられる */
  const isHw = (m, k) => s.hw?.id === m.id && s.hw.ab === k && !s.hw.done[0];
  function focus(m) {
    const k = m.hurt ? 'rest' : draft[m.id], box = el('div', 'room focus'), pic = el('div', 'fp'), inf = el('div', 'inf'), row = el('div', 'fr'), h = C.held(s, m, k), t = el('b', 'nm', call(m.id)), state = tireWord(m) + '・' + moodWord(m); pic.style.backgroundImage = `url(${CUT(m.id)})`; t.append(el('small', '', m.grade + '年・' + C.AIM[m.aim].name)); inf.append(t, el('span', 'soft', '今月のねらい'), ...(s.hw?.id === m.id && !s.hw.done[0] ? [el('small', 'y', '宿題：' + C.AB[s.hw.ab] + 'を ' + hwUp(s.hw) + ' に')] : []));
    if (k === 'rest') inf.append(el('b', 'big', m.hurt ? 'けがを治す' : '休む'), el('small', '', state));
    else { const v = C.ab(m, k), d = el('div', 'to'), up = soon(m, k); d.append(C.AB[k], letter(v)); if (v < 90) d.append('→', el('b', 'g', next(v))); inf.append(d, bar(pct(v), up ? 'w' : ''), el('small', up ? 'y' : '', up ? 'もうすぐ上がる' : state), el('small', h === 2 ? 'g2' : h > 2 ? 'r' : '', h === 2 ? '2か月目　伸び1.3倍' : h > 2 ? '続けすぎ　伸び0.8倍' : '来月も続けると1.3倍')); }
    const all = el('div', 'six'); for (const a in C.AB) { const d = el('span', a === k ? 'on' : '', C.AB[a]); d.append(letter(C.ab(m, a))); all.append(d); }
    inf.append(all, button('詳しく', 'more', () => person(m)));
    s.team.forEach(o => { const c = C.cardOf(s, o.id), b = button('', '', () => { sel = o.id; drawMonth(); }); b.setAttribute('aria-pressed', o === m); b.setAttribute('aria-label', call(o.id)); b.append(face(o.id)); if (c && !C.answers(s, c, draft)) b.append(el('i', '', '!')); row.append(b); }); box.append(pic, inf, row); return box;
  }
  function room() {
    if (sel) return focus(C.by(s, sel));
    const box = el('div', 'room'), [back, front] = places();
    [back, front].forEach((l, row) => l.forEach((id, i) => {
      const m = C.by(s, id), c = C.cardOf(s, id), k = draft[id], v = view(m), low = m.hurt || C.shown(m) > 65, x = (i + .5) / l.length * 100, b = button('', 'm' + (row ? ' f' : '') + (low ? ' tired' : m.mood < 35 ? ' down' : '') + (sel ? sel === id ? ' sel' : ' dim' : ''), () => { sel = sel === id ? null : id; drawMonth(); }), tg = el('span', 'tg' + (low || v.risk > .03 ? ' x' : ''), call(id));
      b.style.left = x + '%'; b.setAttribute('aria-label', call(id) + '、' + (m.hurt ? tireWord(m) : menuName(k)) + (c ? '、' + about(c) : '')); if (s.capt === id) tg.prepend(el('em', '', '主')); if (inPair(id)) tg.prepend(el('em', 'du', '組'));
      tg.append(gr(m, 1), el('small', '', m.hurt ? 'けが あと' + m.hurt * 3 + '日' : menuName(k)), bar(100 - C.shown(m), low ? 'x' : C.shown(m) > 45 ? 'w' : '')); const h = C.held(s, m, k), up = k !== 'rest' && soon(m, k), bd = m.hurt || k === 'rest' ? '' : up ? 'もうすぐ ' + next(C.ab(m, k)) : isHw(m, k) ? '宿題' : h === 2 ? '2か月目' : h > 2 ? '続けすぎ' : ''; b.append(img(CUT(id)), tg); if (bd) b.append(el('span', 'bd' + (up ? ' y' : h > 2 ? ' r' : ''), bd)); box.append(b);
      if (c && !sel) {
        const r = s.cards.indexOf(c), q = button('', 'bb' + (BADGE.includes(c.type) ? ' r' : '') + (C.answers(s, c, draft) ? ' ok' : ''), () => { sel = id; drawMonth(); }), a = el('i'); q.style[r ? 'right' : 'left'] = '3%'; a.style.left = `clamp(14px,${((x - (r ? 51 : 3)) / 46 * 100).toFixed(0)}%,calc(100% - 26px))`;
        q.append(speak(T.CARD[id][c.type], c), el('small', '', call(id) + '　' + (C.answers(s, c, draft) ? '応える' : about(c))), a); box.append(q);
      }
    }));
    return box;
  }
  function drawMonth() {
    const nx = C.nextRace(s), hd = el('div', 'hd'), ft = el('div', 'ft'), m = sel && C.by(s, sel); { hd.append(el('span', 'date', C.month(s.t) + '月の個人練習')); }
    if (nx) { const n = el('span', 'nx', R.RACES[nx.id].name.split('　')[0]); n.append(el('b', '', 'あと' + nx.days + '日')); hd.append(n); }
    if (m) menuOf(m, ft); else {
      const two = el('div', 'two'), auto = button('おまかせ', 'sub2', () => { draft = C.auto(s, power); word = '「目指す役割に合わせておきました。申し出に応えるかは、監督が決めてください」'; drawMonth(); }), skip = button('大会まで続ける', 'sub2', () => act?.(['skip', { ...draft }, power, s.pair])), duo = button('', 'sub2' + (inPair(s.pair?.[0]) ? ' set' : ''), duoSheet); duo.append('2人組', el('small', '', s.pair ? s.pair.map(call).join('・') + (inPair(s.pair[0]) ? '' : '（別々）') : 'だれと組む？'));
      skip.disabled = !nx; two.append(duo, auto); const w = el('p', 'word', hint(nx).replace(/^「|」$/g, '')), fin = el('div', 'fin'); w.prepend(face('mori')); fin.append(skip, button('この1か月は、これで', 'go', () => act?.(['go', { ...draft }, power, s.pair]))); ft.append(w, seg(Object.entries(C.POWER).map(([k, p]) => [k, p.name]), power, '練習の強さ', k => { power = k; word = ''; drawMonth(); }), two, fin);
    }
    $('month').className = 'scr' + (m ? ' one' : ''); $('month').replaceChildren(room(), hd, ft);
  }
  /* 下の半分：選んだ1人の練習 */
  function menuOf(m, ft) {
    const c = C.cardOf(s, m.id) || s.cards.find(c => c.with === m.id), g = el('div', 'mn'), back = () => { sel = null; drawMonth(); };
    ft.append(el('p', 'word' + (c ? ' c' : ''), c ? call(c.id) + '「' + speak(T.CARD[c.id][c.type], c) + '」　' + (c.id === m.id ? about(c) : '同じ練習で応える') : m.hurt ? 'けがが治るまで、練習はできない。' : P[m.id].text));
    if (!m.hurt) for (const k in C.MENU) {
      const M = C.MENU[k], v = C.outlook(s, m, k, power, mates(m.id, k), !!s.pair?.includes(m.id)), hit = c && C.answers(s, c, { ...draft, [m.id]: k }), who = s.team.filter(x => x.id !== m.id && !x.hurt && draft[x.id] === k), b = button('', hit ? 'w' : '', () => { draft[m.id] = k; if (s.pair?.includes(m.id)) C.together(s, draft, m.id); word = ''; drawMonth(); });
      const nb = el('b', '', M.name), H = C.held(s, m, k); if (k !== 'rest') nb.append(letter(C.ab(m, k))); b.append(nb, el('small', '', k === 'rest' ? '体力が戻る' : Object.keys(M.w).filter(x => M.w[x] > .2).map(x => C.BASE[x] + (m.found.includes(x) ? '◎' : '')).join('・')), el('small', v.risk > .03 ? 'bad' : '', v.risk > .03 ? '痛めるかも ' + Math.round(v.risk * 100) + '％' : H === 2 ? '2か月目 1.3倍' : H > 2 ? '続けすぎ 0.8倍' : isHw(m, k) ? '宿題' : who.length && k !== 'rest' ? who.slice(0, 3).map(x => call(x.id)).join('・') + 'と一緒' : '')); b.setAttribute('aria-pressed', draft[m.id] === k); g.append(b);
    }
    g.append(button('決めた', 'shut', back)); ft.append(g);
  }
  const closeSheet = () => document.querySelectorAll('.over').forEach(e => e.remove());
  /* 部員1人の詳しい札 */
  function person(m) {
    closeSheet(); const p = P[m.id], over = el('div', 'over'), box = el('div', 'box'), top = el('div', 'who'), t = el('div'), abs = el('div', 'fit'), close = () => { over.remove(); if (tab === 'month') drawMonth(); else RENDER[tab](); };
    over.onclick = e => { if (e.target === over) close(); }; over.setAttribute('role', 'dialog'); over.setAttribute('aria-label', p.name);
    t.append(el('b', '', p.name), el('span', 'soft', '　' + m.grade + '年・' + p.nature + (s.capt === m.id ? '・主将' : '')), bars(el('div', 'bars'), [['体力', 100 - C.shown(m), C.shown(m) > 65 ? 'x' : '', tireWord(m)], ['気持ち', m.mood, m.mood < 30 ? 'x' : 'w', moodWord(m)], ['信頼', m.trust, 'v', C.trustWord(m.trust)]])); top.append(img(A(m.id) + '.jpg'), t); box.append(top);
    for (const k in C.AB) { const d = el('div'); d.append(letter(C.ab(m, k)), el('b', '', C.AB[k]), el('small', '', C.MIX[k].map(x => C.BASE[x]).join('・'))); abs.append(d); }
    const near = s.team.filter(x => x !== m).map(x => [x.id, C.bond(s, m.id, x.id)]).sort((a, b) => b[1] - a[1]).slice(0, 2), tr = el('div', 'trait'), line = (tag, n, t, cls) => { const y = el('div', cls), z = el('div'); z.append(typeof n === 'string' ? el('b', '', n) : n, el('small', '', t)); y.append(el('span', '', tag), z); tr.append(y); }, x = el('div'), q = el('div'); q.append(el('b', '', p.trait.name), el('small', '', p.trait.text)); x.append(el('span', '', '特性'), q); const D = C.styleOf(m), nm = el('b'); if (m.known) nm.append(skill(D), starsOf(m)); else nm.append('？？？', starsOf(m)); line('走り方', nm, m.known ? D.t + '。' + D.w : 'まだ眠っている。大会で、合う場面で前を引くと目覚める', 'own'); tr.append(x);
    if (m.perk) { const h = K.HABIT[m.perk].good; line('持ち味', h.n, h.t); } if (m.habit) { const h = K.HABIT[m.habit]; line('くせ', h.n, h.t + '。結果を出した大会 ' + m.habitN + '／3', 'bad'); }
    if (m.heir) { const h = P[m.heir].trait, y = el('div', 'ride2'), z = el('div'); z.append(el('b', '', h.name + '（' + call(m.heir) + 'から）'), el('small', '', h.text)); y.append(el('span', '', '継承'), z); tr.append(y); }
    if (m.found.length) { const y = el('div', 'mind'), z = el('div'); z.append(el('b', '', m.found.map(k => C.BASE[k]).join('・')), el('small', '', '伸びやすい力')); y.append(el('span', '', '素質'), z); tr.append(y); }
    if (m.got) { const g = C.gotOf(m), y = el('div', 'ride2'), z = el('div'); z.append(el('b', '', g.name), el('small', '', g.text)); y.append(el('span', '', m.got === 'skill' ? '特技' : '変化'), z); tr.append(y); }
    if (m.knacks.length) line('コツ', m.knacks.map(k => K.KNACK[k].n).join('・'), m.knacks.length < 2 ? K.KNACK[m.knacks[0]].t : m.knacks.length + '／3　大会で、いつも少し効く');
    const deep = el('details', 'card'); deep.append(el('summary', '', '詳しい力'), bars(el('div', 'bars'), Object.keys(C.BASE).map(k => [C.BASE[k] + (m.found.includes(k) ? '◎' : ''), m.base[k]])));
    box.append(card('', el('p', '', p.text), abs, tr, ...(m.got ? [] : [el('p', 'soft talkn', '声をかけた回数：' + (s.talk[m.id] || 0) + '／' + T.TALK[m.id].steps.length)]), el('p', 'soft', '仲がいい：' + near.map(x => call(x[0]) + '（' + Math.round(x[1]) + '）').join('、'))));
    box.append(...(!act ? [] : [card('目指す役割（おまかせの練習が変わる）', seg(Object.entries(C.AIM).map(([k, a]) => [k, a.name]), m.aim, '目指す役割', k => act?.(['aim', m.id, k, { ...draft }, power, tab, s.pair])))]), deep, button('閉じる', 'sub2', close)); over.append(box); document.body.append(over);
  }
  /* 練習を決めるまで。目指す役割は何度でも変えられる */
  async function plan() {
    for (;;) {
      const v = await input(month); if (v[0] !== 'aim') return v;
      const m = must([C.by(s, v[1])], 0); m.aim = v[2]; for (const x of s.team) if (v[3][x.id]) x.menu = v[3][x.id]; s.power = v[4]; s.pair = v[6] || null;
      if (!replay()) { setTimeout(() => { if (v[5] !== 'month') { tab = v[5]; RENDER[tab](); show(tab); } person(m); }); } // 開いていた札に戻す
    }
  }
  /* 結果の下の段。1人ずつの伸び（6つの力の合計。小数まで） */
  function mini(t, skip) {
    const d = el('div', 'mini');
    for (const m of s.team) if (m.id !== skip) {
      const u = t.up.filter(u => u.id === m.id), n = u.reduce((a, x) => a + (x.x || 0), 0), x = el('div', '', call(m.id)); x.prepend(gr(m, 1), face(m.id));
      x.append(el('b', m.hurt ? 'bad' : '', m.hurt ? 'けが' : u.some(x => x.back) ? '復帰' : n ? '＋' + n.toFixed(1) : C.work(m) === 'rest' ? '休み' : '—')); d.append(x);
    }
    return d;
  }
  const STAR = { rank: '{n}の走り方が強くなった！', ok: '{n}の願いに応えた', care: '{n}の顔色が戻った', up: '{n}が伸びた！', pair: '{n}と{o}、息が合う', duo: '{n}と{o}、合わせ技！', back: '{n}が戻ってきた！', hurt: '{n}がけがをした…' };
  /* 技の名前（漢字の上にカタカナの読み）と★ */
  const skill = D => { const r = el('ruby', '', D.n); r.append(el('rt', '', D.y)); return r; }, starsOf = m => el('b', 'st', '★'.repeat(C.stars(m)));
  /* 1人を大きく見せる。cls=色合い head=書き文字 said=本人のひと言 rows=下の段に並べるもの */
  function big(id, cls, head, said, ...rows) {
    if (replay()) return;
    return new Promise(res => {
      const box = $('train'), h1 = el('b', 'head'), back = el('div', 'bg'), cd = el('div', 'card'), low = el('div', 'low'); back.style.backgroundImage = `url(bg_${season(C.month(s.t))}.jpg)`; cd.append(...rows, el('span', 'tap', 'タップで次へ')); low.append(el('p', 'said', said), cd);
      box.className = 'scr star ' + cls; box.replaceChildren(back, el('div', 'rays'), img(cut(id, cls === 'hurt' ? 'sad' : 'smile'), 'hero'), h1, low); h1.append(head); $('train').hidden = true; show('train'); Snd.se(cls === 'hurt' ? 'bad' : 'good'); setTimeout(() => { box.onclick = () => { box.onclick = null; res(); }; }, 350);
    });
  }
  const what = (n, t) => { const p = el('p', 'what'); p.append(typeof n === 'string' ? el('b', '', n) : n, el('span', '', t)); return p; };
  /* コツを覚えた。3つ持っていたら、忘れるものを選ぶ */
  async function learned(id, k, full) {
    const D = K.KNACK[k]; await big(id, 'ok', 'コツをつかんだ！', T.CARD[id].done.drill, what('「' + D.n + '」', D.t)); if (!full) return;
    const m = C.by(s, id), had = m.knacks.slice(), o = await say('school', 'mori', ['「{P}さん、コツはもう3つです。新しいコツを覚えるなら、どれか1つを忘れることになります」'], [...had.map(x => ({ t: '「' + K.KNACK[x].n + '」を忘れる', k: x, up: K.KNACK[x].t })), { t: '「' + D.n + '」を、あきらめる', up: D.t }], id); if (o.k) C.learn(s, id, k, o.k);
  }
  const habit = (id, k) => say('school', id, [K.HABIT[k].say.replace('{P}', call(id)), stamp(undefined, call(id) + 'に、くせ「' + K.HABIT[k].n + '」が付いた。' + K.HABIT[k].t + '。特訓の日に直せる。直さずに大会で3回結果を出すと、持ち味に変わる。')]);
  /* 特訓の日：名乗り出た3人から、1人を選ぶ */
  async function drilling(plus = 0, who) {
    const l = C.drills(s, rng, plus); if (!l.length) return;
    const o = must(l, await input(() => new Promise(res => {
      const box = el('div', 'rows drill'); l.forEach((o, i) => { const D = o.cure ? K.HABIT[o.cure] : K.KNACK[o.k], b = button('', '', () => res(i)), d = el('div'), h = el('b', '', call(o.id) + '「' + speak(T.CARD[o.id].drill, {}) + '」'), p = el('em', 'pc' + (o.p >= .7 ? ' hi' : o.p < .45 ? ' lo' : ''), o.cure || o.p >= 1 ? '必ず' : Math.round(o.p * 100) + '%'); b.append(gr(C.by(s, o.id), 1)); d.append(h, el('span', '', o.cure ? 'くせ「' + D.n + '」を直す' : 'コツ「' + D.n + '」'), el('small', '', o.cure ? 'いまは、' + D.t : D.t)); b.append(face(o.id), d, p); box.append(b); });
      $('call').replaceChildren(el('h2', '', who ? call(who) + 'が、1人だけ見てくれる' : '特訓の日。だれを見る？'), el('p', 'soft', '見られるのは1人だけ。失敗しても力は少し伸び、同じコツは次に覚えやすくなる。'), box); show('call');
    }))), v = C.drill(s, o, rng);
    if (o.cure) return big(o.id, 'ok', 'くせが直った！', T.CARD[o.id].done.care, what('「' + K.HABIT[o.cure].n + '」が消えた', 'もう、' + K.HABIT[o.cure].t + 'ことはない'));
    if (v.ok) return learned(o.id, o.k, v.full); const D = K.KNACK[o.k]; return big(o.id, 'hurt', 'あと少し…！', K.SAY[o.id][0], what('「' + D.n + '」は、まだつかめない', D.up.map(b => C.BASE[b]).join('と') + 'は、少し伸びた。次は、もっと覚えやすい'));
  }
  /* 結果の下の段：8人の、ねらった力の伸び。黄色が今回のぶん */
  function gains(t) {
    const d = el('div', 'deck gain'); d.append(...s.team.map(m => {
      const [k, a, b] = t.aim[m.id], x = el('div', '', call(m.id)), up = k !== 'rest' && grade(a) !== grade(b), n = t.up.filter(u => u.id === m.id).reduce((p, u) => p + (u.x || 0), 0), g = bar(k === 'rest' ? 0 : pct(b)); x.prepend(gr(m, 1), face(m.id));
      if (k !== 'rest') { const y = el('s'), w = up ? 0 : pct(a); y.style.cssText = `left:${w}%;width:${Math.max(3, pct(b) - w)}%`; g.append(y); }
      x.append(g, el('b', m.hurt ? 'bad' : up ? 'up' : '', m.hurt ? 'けが' : t.up.some(u => u.id === m.id && u.back) ? '復帰' : k === 'rest' ? '休み' : up ? C.AB[k] + ' ' + grade(b) : SHORT[k] + ' ＋' + n.toFixed(1))); return x;
    })); return d;
  }
  /* 練習の結果。けが・★・合わせ技だけは画面いっぱい、ほかは日程の画面に枠で重ねる。だれも動かなかった回は、走る部員に文だけ重ねる */
  function trained(t, days) {
    if (replay()) return;
    return new Promise(res => {
      const x = t.star, bg = season(C.month(s.t)), wide = x && ['hurt', 'rank', 'duo'].includes(x.type), next = b => { setTimeout(() => { b.onclick = () => { b.onclick = null; res(); }; }, 350); }, tap = el('span', 'tap', (days ? '大会まで続けた分　' : '') + 'タップで次へ'), g = el('div', 'got'), put = (n, ...v) => { const d = el('div'), b = el('span'); b.append(...v); d.append(n, b); g.append(d); }; let head, line;
      if (x) {
        const sum = {}, a = grade(x.from), b = grade(x.to); t.up.forEach(u => { if (u.id === x.id && u.b) sum[u.b] = (sum[u.b] || 0) + u.n; });
        head = el('b', 'head', STAR[x.type].replace('{n}', call(x.id)).replace('{o}', x.with ? call(x.with) : '')); line = el('p', wide ? 'said' : '', speak(T.CARD[x.id].done[x.type === 'duo' ? 'pair' : x.type === 'rank' ? 'up' : x.type], x));
        if (x.type === 'rank') { const m = C.by(s, x.id); g.className = 'got w1'; put(skill(C.styleOf(m)), starsOf(m)); }
        else { put(C.AB[x.k], ...(a === b ? [letter(x.to), Math.round(x.to - x.from) > 0 ? '＋' + Math.round(x.to - x.from) : ''] : [letter(x.from), ' → ', letter(x.to)])); if (x.type === 'hurt') put('休む', '1か月'); else if (x.type === 'duo') put('仲', Math.round(C.bond(s, x.id, x.with))); else Object.keys(sum).sort((p, q) => sum[q] - sum[p]).slice(0, 1).forEach(k => put(C.BASE[k], '＋' + sum[k])); }
      }
      if (wide) {
        const box = $('train'), back = el('div', 'bg'), cd = el('div', 'card' + (x.type === 'rank' ? ' rk' : '')), low = el('div', 'low'); back.style.backgroundImage = `url(bg_${bg}.jpg)`; cd.append(g, mini(t, x.id), tap); low.append(line, cd);
        box.className = 'scr star ' + x.type; box.replaceChildren(back, el('div', 'rays'), img(cut(x.id, x.type === 'hurt' ? 'sad' : 'smile'), 'hero'), head, low); show('train'); Snd.se(x.type === 'hurt' ? 'bad' : x.type === 'rank' ? 'good' : 'grow'); return next(box);
      }
      home = ''; paint(gains(t)); const box = $('days'), pop = el('div', 'pop' + (x ? ' dim' : '')), msg = el('div', 'msg'), top = s.team.some(m => C.work(m) !== 'rest') ? s.day.k : '';
      if (x) { const w = el('div', 'win'); w.style.backgroundImage = `url(${cut(x.id, 'smile')}),url(bg_${bg}.jpg)`; w.append(head); msg.append(line, g); pop.append(w); }
      if (t.home) msg.prepend(el('p', 'y', '宿題をやりとげた！　全員の気持ちが上がった')); if (!x) msg.append(el('b', '', days ? '大会まで、練習を続けた' : top ? 'チーム練習「' + menuName(top) + '」' + s.day.n + '日' : '休み'), el('p', '', days ? '' : !top ? '走れる人がいない。部室が、めずらしく静かだった。' : s.day.d ? T.DAYS[s.day.d].say : T.LINES[bg][(s.t * 3 + s.p) % T.LINES[bg].length]));
      msg.append(tap); pop.append(msg); box.querySelector('.field').append(pop); show('days'); Snd.se('grow'); next(box);
    });
  }

  /* ---------- 部員・記録 ---------- */
  function people() {
    const g = el('div', 'folk'); s.team.forEach(m => { const b = button('', '', () => person(m)); if (s.capt === m.id) b.append(el('em', '', '主将')); const sp = el('span', '', call(m.id) + '　' + m.grade + '年'); sp.append(bar(m.mood, m.mood < 30 ? 'x' : 'w')); b.append(img(CUT(m.id)), sp); g.append(b); });
    const pairs = s.team.flatMap((a, i) => s.team.slice(i + 1).map(b => [a.id, b.id, C.bond(s, a.id, b.id)])).sort((a, b) => b[2] - a[2]).slice(0, 5), pb = bars(el('div', 'bars'), pairs.map(([a, b, n]) => [(n >= C.DUO ? '★' : '') + call(a) + 'と' + call(b), n, 'v']));
    $('people').replaceChildren(el('h2', '', '部員 ' + s.team.length + '人'), g, card('仲のいい2人', el('p', 'soft', '仲が' + C.DUO + 'になると、大会で合わせ技が使える。練習の「2人組」で深まる。'), pb), ...(C.alumni(s).length ? [card('町にいる卒業生　' + C.alumni(s).length + '人', el('p', 'soft', '日程の道に顔が出た日に止まると、力を貸してくれる。人数が増えるほど、よく会う。'), (() => { const d = el('div', 'jobs'); C.alumni(s).reverse().forEach(x => { const e = el('div'), J = C.jobOf(x), n = C.jobLv(s, x), t = el('span', '', call(x.id)), b = el('div'); t.append(el('u', 'gr', x.y + '年目卒')); b.append(t, el('b', '', J.n + (n > 1 ? '' : '（見習い）')), el('small', '', J.t[n - 1])); e.append(face(x.id), b); d.append(e); }); return d; })())] : []), ...(s.left.length ? [card('部を離れた人', ...[...new Set(s.left.map(x => x.y))].reverse().map(y => el('p', '', (s.y > 1 ? y + '年目：' : '') + s.left.filter(x => x.y === y).map(x => call(x.id) + '（' + (x.why === '引退' && y < s.y ? '卒業' : x.why) + '）').join('、'))))] : []));
  }
  const YEAR = [[3, 'rec'], [5, 'pref'], [8, 'nat'], [13, 'rookie'], [16, 'winter'], [22, 'spring']];
  function calendar() {
    const u = el('ul', 'cal'); YEAR.forEach(([t, id]) => { const o = s.results.find(x => x.t === t), C2 = R.RACES[o ? o.id : id], li = el('li', C2.big ? 'maj' : ''); const nm = el('span', '', C2.name.split('　')[0]); if (C2.big) nm.append(el('small', '', C.course(s, C2 === R.RACES.last ? 'last' : id).at)); li.append(el('span', '', when(t).replace(' ', '')), nm, el('b', o && o.good ? 'ok' : '', o ? o.rank + '位／' + o.of + '校' : t < s.t ? '—' : id === 'nat' ? '県3位以内で出場' : s.ch ? id === 'pref' ? '3位以内で全国へ' : '' : id === 'pref' || id === 'rookie' || id === 'spring' ? '4位以内で存続' : '')); u.append(li); }); return u;
  }
  /* 4月に見せる、今年の大会。部の大会4つのコースと、いちばん手ごわい相手 */
  function tour() {
    const u = el('ol', 'tour'), foes = el('div', 'foes'); for (const [t, id] of YEAR) { const D = C.course(s, id); if (!D.big) continue; const li = el('li'), b = el('div'); b.append(el('small', '', C.month(t) + '月　' + D.name.split('　')[0]), el('b', '', D.at), el('span', '', D.text)); li.append(el('i', D.way, D.tag), b); u.append(li); }
    for (const [id, t, n] of [['pref', 5, '県'], ['nat', 8, '全国']]) { const F = R.aceOf(id, s.y, t), d = el('div'), v = s.vs[F.id]; d.append(img(F.pic), el('small', '', n + '　' + F.school), el('b', '', F.call + ' ' + F.grade + '年'), el('small', '', v ? '去年まで ' + v.w + '勝' + v.l + '敗' : 'まだ、戦っていない')); foes.append(d); }
    return new Promise(res => { const hd = el('div', 'sh1'); hd.append(el('small', '', '監督' + s.y + '年目　4月'), el('b', '', '今年の大会')); $('shop').replaceChildren(hd, card('コースは、毎年替わる', u), card('いちばん手ごわい相手', foes, el('p', 'soft', '3年生は夏で引退。秋からは、次のエースが出てくる。')), button('この1年を始める', 'go push', () => res(0))); show('shop'); });
  }
  function sounds() {
    const d = el('div', 'seg'); [['bgm', '曲'], ['se', '効果音']].forEach(([k, n]) => { const b = button('', '', () => { meta[k] = meta[k] ? 0 : 1; Snd.set(meta); keepMeta(); put(); }), put = () => { b.textContent = n + (meta[k] ? '：あり' : '：なし'); b.setAttribute('aria-pressed', !!meta[k]); }; put(); d.append(b); }); return d;
  }
  /* 戦ったことのある、ほかの学校のエース。新しい順 */
  function rivals() { const u = el('ul', 'riv'); Object.values(s.vs).reverse().forEach(v => { const li = el('li'), t = el('span', '', v.name); t.append(el('small', '', v.school + '　' + v.y + '年目まで')); li.append(img(R.ACES[v.key].pic), t, el('b', v.w > v.l ? 'ok' : '', v.w + '勝' + v.l + '敗')); u.append(li); }); return u; }
  const story = () => { const tl = el('ul', 'tl'); s.log.forEach(l => tl.append(el('li', l.big ? 'w' : '', (l.t < 0 ? '' : C.month(l.t) + '月　') + l.x))); return tl; };
  /* 新聞の切り抜き1枚。写真は白黒 */
  const clip = c => { const d = el('div', 'clip'), p = el('span', 'ph'), t = el('div'); p.append(img(CUT(c.id))); t.append(el('small', '', 'つるはし新聞　' + (s.y > 1 ? c.y + '年目 ' : '') + C.month(c.t) + '月'), el('b', '', c.h)); d.append(p, t); return d; };
  /* 道具1つ。next=買ったあとの効き目を見せる */
  function tool(k, next) { const n = C.lv(s, k), D = C.TOOL[k], d = el('div', 'tl2' + (n || next ? '' : ' off')), g = el('span', 'lv'); [0, 1].forEach(i => g.append(el('i', i < n ? 'on' : next && i === n ? 'nx' : ''))); d.append(icon(k), el('b', '', D.name), g, el('small', '', next ? D.t[n] : n ? D.t[n - 1] : 'まだ無い')); return d; }
  /* 部費が届いた月の初め。道具を n つ選ぶ */
  function shop(n) {
    return new Promise(res => {
      const on = [], hd = el('div', 'sh1'), g = el('div', 'tools'), w = el('p', 'word'), go = button('', 'go push', () => res([...on])), said = 'この評判なら、道具を' + n + 'つ入れられる。部のいまに合うものを選びなさい';
      const draw = () => { g.replaceChildren(...Object.keys(C.TOOL).map(k => { const full = !C.sale(s).includes(k), b = button('', on.includes(k) ? 'sel' : '', () => { if (on.includes(k)) on.splice(on.indexOf(k), 1); else { if (on.length >= n) on.shift(); on.push(k); } draw(); }); b.append(tool(k, !full)); b.disabled = full; b.setAttribute('aria-pressed', on.includes(k)); return b; })); go.textContent = on.length < n ? 'あと' + (n - on.length) + 'つ選ぶ' : 'これを入れる'; go.disabled = on.length < n; };
      hd.append(el('small', '', C.month(s.t) + '月　学校の評判「' + C.TIER[C.tier(s)][1] + '」'), el('b', '', '部費が届いた')); w.append(face('coach'), el('span', '', '久保寺先生「' + said + '」')); draw(); $('shop').replaceChildren(hd, w, g, go); show('shop'); Snd.se('good');
    });
  }
  /* 学校の評判。上は部室の絵と、いまの段 */
  function school() {
    const n = C.tier(s), nx = C.TIER[n + 1], top = el('div', 'sc'), ld = el('div', 'lad'), pay = C.FUND.find(t => t > s.t || (t === s.t && s.paid !== t)), box = el('div', 'tools');
    C.TIER.forEach((x, i) => ld.append(el('span', i < n ? 'ok' : i === n ? 'on' : '', x[1].replace('の学校', '').replace('全国の', '全国'))));
    top.append(el('small', '', '県立の自転車部　' + s.y + '年目'), el('b', '', C.TIER[n][1]), ld, bar(nx ? (s.fame - C.TIER[n][0]) / (nx[0] - C.TIER[n][0]) * 100 : 100, 'w'), el('p', '', nx ? '「' + nx[1] + '」まで、評判あと' + Math.ceil(nx[0] - s.fame) : '日本中が、この部を知っている')); box.append(...Object.keys(C.TOOL).map(k => tool(k)));
    const rows = el('ul', 'cal'); [...s.past].reverse().forEach(x => { const li = el('li', x.ok ? 'maj' : ''); li.append(el('span', '', x.y + '年目'), el('span', '', '県 ' + x.best + '位' + (x.nat ? '・全国 ' + x.nat + '位' : '')), el('b', x.ok ? 'ok' : '', x.top ? '日本一' : x.ok ? '目標達成' : '目標に届かず')); rows.append(li); });
    return [top, ...(s.past.length ? [card('部の歩み', rows)] : []), ...(s.hall.length ? [card('裏の峠の記録板', el('p', 'soft', '夏に走った5人。3月に、いまの部で挑める。'), ...[...s.hall].reverse().map(h => gen(h)))] : []), card('部の道具', box, el('p', 'soft', pay == null ? '今年の部費は、使い終わった。' : '次の部費は' + C.month(pay) + '月。いまの評判なら、道具' + C.TIER[n][2] + 'つ分。評判は、大会の目標に届くか、宿題をやりとげると上がる。')), card('切り抜き帳' + (s.clips.length ? '　' + s.clips.length + '枚' : ''), ...(s.clips.length ? [...s.clips].reverse().map(clip) : [el('p', 'soft', '大会のあと、新聞に載ると、ここに残る。')]))];
  }
  function record() {
    const big = s.results.filter(o => R.RACES[o.id].keep).map(o => o.rank), best = big.length ? Math.min(...big) : 0;
    $('record').replaceChildren(...school(), s.ch ? card('今年の目標：' + C.goalOf(s).goal, el('p', '', C.goalOf(s).ok(s) ? '届いた。来年は、もう1つ上へ。' : (best ? 'いまの県の最高は' + best + '位。' : '') + '届くと、来年は次の目標へ進む。')) : card(s.f.keep ? '部は、来年も続く' : '廃部の期限は、3月末', el('p', '', s.f.keep ? '県で' + best + '位。部を残す条件を、もう満たしている。' : '県の大会（6月・10月・3月）のどれかで、4位以内に入る。' + (best ? 'いまの最高は' + best + '位。' : ''))), card('今年の大会', calendar()), ...(Object.keys(s.vs).length ? [card('ライバル', rivals())] : []), card(s.name + '監督　得意分野「' + C.SPEC[s.spec].name + '」', el('p', 'soft', C.SPEC[s.spec].text)), card('これまで', story()), card('音', sounds()));
  }
  const RENDER = { month() { drawMonth(); }, days() {}, people, record };
  Object.entries(TABS).forEach(([k, n]) => { const b = button(n, '', () => { closeSheet(); tab = k === 'month' ? home : k; RENDER[tab](); show(tab); }); b.dataset.t = k; $('nav').append(b); });

  /* ---------- 大会の前と、宿題 ---------- */
  /* 宿題の2行。o があれば、その大会での結果も添える */
  const hwUp = h => 'GFEDCBAS'[C.clamp(h.to - 2, 0, 7)];
  function tasks(h, o) {
    const u = el('ol', 'hw'), m = C.by(s, h.id), put = (ok, t, x) => { const li = el('li', ok ? 'ok' : ''), b = el('span', '', t); if (x) b.append(el('small', '', x)); li.append(b); if (ok || o) li.append(el('i', '', ok ? 'できた' : 'まだ')); u.append(li); };
    if (m) put(h.done[0], call(h.id) + 'の「' + C.AB[h.ab] + '」を ' + hwUp(h) + ' にする', h.done[0] ? '' : 'いま ' + grade(C.ab(m, h.ab)) + (h.to * 10 - C.ab(m, h.ab) <= 3 ? '　あと少し' : '')); put(h.done[1], R.TASK[h.k].t(h), ''); return u;
  }
  /* 6つの力の見くらべ。外の線がS */
  function radar(v) {
    const ks = Object.keys(C.AB), at = (i, x) => { const a = i * Math.PI / 3 - Math.PI / 2, d = C.clamp((x - 20) / 70, .06, 1) * 46; return (75 + Math.cos(a) * d).toFixed(1) + ',' + (62 + Math.sin(a) * d).toFixed(1); }, poly = (f, c) => `<polygon points="${ks.map((k, i) => at(i, f(k))).join(' ')}" ${c}/>`, b = el('div', 'radar');
    b.innerHTML = `<svg viewBox="-18 0 190 124" aria-hidden="true">${[90, 60].map(x => poly(() => x, 'fill="none" stroke="#111" stroke-width="' + (x > 80 ? 1.6 : .5) + '"')).join('')}${poly(k => v.foe[k], `fill="${R.COLOR[v.top]}99" stroke="#111" stroke-width="1"`)}${poly(k => v.us[k].v, 'fill="#13a67caa" stroke="#0c6b5c" stroke-width="1.6"')}${ks.map((k, i) => { const a = i * Math.PI / 3 - Math.PI / 2; return `<text x="${75 + Math.cos(a) * 52}" y="${65 + Math.sin(a) * 54}" text-anchor="${i % 3 ? i < 3 ? 'start' : 'end' : 'middle'}">${C.AB[k]}</text>`; }).join('')}</svg>`; return b;
  }
  /* いちばん強い学校との見くらべ。選ぶものは無い */
  function versus(id, pre) {
    if (replay()) return; const D = C.course(s, id), v = C.versus(s, id, pre), ace = C.lineup(s, id).ace, F = D.foe, met = s.vs[F.id], avg = f => Object.keys(C.AB).reduce((a, k) => a + f(k), 0) / 6;
    return new Promise(res => {
      const top = el('div', 'vtop'), ttl = el('div', 'vt'), l = el('div', 'vf'), rr = el('div', 'vf r'), mid = el('div', 'vb'), a = el('span', '', 'うち'), b = el('span', 'r', v.top), low = el('div', 'vl'), sp = el('div', 'spots'), l1 = [...v.spots].sort((x, y) => y.d - x.d), ends = l1[0].ab === l1.at(-1).ab ? [l1.at(-1)] : [l1[0], l1.at(-1)];
      top.style.backgroundImage = `url(bg_${season(C.month(s.t)) === 'spring' ? 'pass' : season(C.month(s.t))}.jpg)`; const n = D.name.split('　'); ttl.append(el('small', '', C.month(s.t) + '月' + (s.t % 2 ? '後半' : '前半') + (n[1] ? '　' + n[1] : '')), el('b', '', n[0]), el('small', '', D.at + '（' + D.tag + '）　' + AIMS(D)));
      if (ace) l.style.backgroundImage = `url(${cut(ace, 'fire')})`; rr.style.backgroundImage = `url(${F.pic})`; top.append(l, rr, ttl, el('b', 'vs', '対'), el('span', 'vn', ace ? call(ace) : ''), el('span', 'vn r', F.call + ' ' + F.grade + '年')); if (met) top.append(el('span', 'vr', met.w + '勝' + met.l + '敗'));
      a.append(letter(avg(k => v.us[k].v))); b.append(letter(avg(k => v.foe[k]))); b.style.background = R.COLOR[v.top]; if (['#39a9e0', '#a9def5', '#f7e08a', '#e9eef2'].includes(R.COLOR[v.top])) b.style.color = '#111'; mid.append(a, b);
      sp.append(el('b', '', '勝負どころ')); for (const x of ends) { const ng = x === l1.at(-1), m = v.us[x.ab].id, p = el('p', ng ? 'ng' : ''); p.append(el('i', '', ng ? '苦しい' : '狙い目'), el('b', '', x.last ? x.ti : C.AB[x.ab] + 'の区間'), el('small', '', m ? call(m) + ' ' + grade(v.us[x.ab].v) + '　' + v.top + ' ' + grade(v.foe[x.ab]) : '走れる人がいない')); sp.append(p); }
      low.append(radar(v), sp); const f = el('div', 'vh'); if (s.hw) f.append(el('b', '', '宿題'), tasks(s.hw)); else f.append(el('p', 'word', '森下「' + v.top + 'は、' + C.AB[Object.keys(C.AB).reduce((p, k) => v.foe[k] > v.foe[p] ? k : p)] + 'が強くて、' + C.AB[Object.keys(C.AB).reduce((p, k) => v.foe[k] < v.foe[p] ? k : p)] + 'が苦手です」'));
      $('versus').replaceChildren(top, mid, low, f, button('走る5人を決める', 'go push', res)); show('versus'); Snd.se('kick');
    });
  }

  /* ---------- 布陣 ---------- */
  /* 道の高さの絵。q を渡すと、いまの場所に印が立つ */
  function hill(pr, q) {
    const n = pr.length - 1, y = i => 46 - pr[i] * 40, d = pr.map((v, i) => i ? `C${(i - .5) / n * 300} ${y(i - 1)} ${(i - .5) / n * 300} ${y(i)} ${i / n * 300} ${y(i)}` : `M0 ${y(0)}`).join(''), b = el('div', 'hill');
    b.innerHTML = `<svg viewBox="0 0 300 50" preserveAspectRatio="none" aria-hidden="true"><path d="${d}V50H0Z"/></svg>`; if (q != null) { const i = el('i'); i.style.left = q * 100 + '%'; b.append(i); } return b;
  }
  const ROLE = { ace: 'エース', mt: '山', w1: '風よけ', w2: '風よけ', brk: '逃げ' }, AIMS = D => D.keep ? C.KEEP + '位で存続' + (D.id === 'pref' ? '・' + C.NAT + '位で全国' : '') : '目標 ' + D.goal + '位以内', CLOSE = 45; // CLOSE=仲がいいと呼ぶ値
  function lineup(id, pre) {
    return new Promise(res => {
      const D = C.course(s, id), all = C.riders(s, id), line = C.lineup(s, id), keys = Object.keys(C.SLOT); let on = null, gear = 'aero'; // on=押している人
      const fit = (m, k) => C.fit(s, id, m, k), slotOf = id => keys.find(k => line[k] === id);
      /* この大会で、覚えられそうなコツ */
      const near1 = m => { const k = Object.keys(K.KNACK).find(k => !m.knacks.includes(k) && K.KNACK[k].aim.includes(m.aim)) || Object.keys(K.KNACK).find(k => !m.knacks.includes(k)); return D.big && k ? K.KNACK[k].do + 'と、コツを覚える見込み' + Math.round(C.chance(m, k, id) * 100) + '%' : '走り方は、まだ「？」'; };
      /* 森下のひと言。いちばん大事なこと1つ */
      const word = () => {
        if (on) { const m = C.by(s, on); return call(on) + '（' + tireWord(m) + '・信頼は' + C.trustWord(m.trust) + '）　' + keys.filter(k => k !== 'w2').map(k => ROLE[k] + grade(fit(m, k))).join('　') + '。' + (m.known ? '走り方「' + C.styleOf(m).n + '」' : near1(m)) + '。入れ替える人を押す'; }
        const e = line.ace && C.by(s, line.ace), near = C.beside(line).map(p => [...p, C.bond(s, ...p)]).sort((a, b) => b[2] - a[2])[0], ids = keys.map(k => line[k]).filter(Boolean), apart = ids.flatMap((a, i) => ids.slice(i + 2).map(b => [a, b, C.bond(s, a, b)])).filter(x => x[2] >= CLOSE).sort((a, b) => b[2] - a[2])[0];
        if (e && C.shown(e) > 50) return '森下「エースの' + call(e.id) + '、疲れが残ってます。だれかと代えますか？」';
        if (apart && !(near && near[2] >= apart[2])) return '森下「' + call(apart[0]) + 'と' + call(apart[1]) + 'は、仲がいいです。隣に並べませんか？」';
        return near && near[2] >= CLOSE ? '森下「' + call(near[0]) + 'と' + call(near[1]) + '、並ぶと楽しそうです。交代もきれいですよ」' : '森下「隣どうしの仲がいいほど、交代がうまくいきます」';
      };
      /* 2人を続けて押すと入れ替わる。k は押した人の役割（控えなら無し） */
      function tap(who, k) {
        if (on === null) on = who; else if (on === who) on = null;
        else { const a = slotOf(on); if (!a && !k) on = who; else { if (a) line[a] = who; if (k) line[k] = on; on = null; } }
        draw();
      }
      function draw() {
        const st = el('div', 'stage'), hd = el('div', 'hd'), info = el('div', 'card'), low = el('div', 'low2'), out = all.filter(m => !slotOf(m.id)), bench = el('div', 'bench' + (all.length > 8 ? ' four' : ''));
        hd.append(el('span', 'pill', D.name.split('　')[0] + '　' + D.km + 'km'), el('span', 'pill s', AIMS(D))); info.append(el('p', '', D.text + '。エースに要る力：' + D.course), hill(D.prof)); st.append(hd, info, el('div', 'way'));
        keys.forEach((k, i) => {
          const m = line[k] && C.by(s, line[k]), b = button('', 'tg p' + (k === 'ace' ? ' e' : '') + (m && on === m.id ? ' sel' : ''), () => { if (m || on) tap(m ? m.id : null, k); }), n = line[keys[i + 1]]; b.style.left = i * 20 + '%';
          if (m) { const x = rider(m.id); x.style.left = i * 20 + 10 + '%'; x.firstChild.style.animationDelay = -.19 * i + 's'; st.append(x); b.append(gr(m, 1)); }
          b.append(el('small', '', C.SLOT[k].name), m ? call(m.id) : 'いない', ...(m ? [letter(fit(m, k)), bar(100 - C.shown(m), C.shown(m) > 65 ? 'x' : C.shown(m) > 45 ? 'w' : '')] : [])); b.setAttribute('aria-label', C.SLOT[k].name + '、' + (m ? call(m.id) + '、' + tireWord(m) : 'いない')); st.append(b);
          if (m && n && C.bond(s, m.id, n) >= CLOSE) { const h = el('span', 'hug', '仲がいい'); h.style.left = i * 20 + 20 + '%'; st.append(h); }
        });
        out.forEach(m => { const k = keys.reduce((a, x) => fit(m, x) > fit(m, a) ? x : a), b = button('', on === m.id ? 'sel' : '', () => tap(m.id)), t = el('span', '', call(m.id)); t.append(el('small', '', C.shown(m) > 45 ? tireWord(m) : ROLE[k] + ' ' + grade(fit(m, k)))); b.append(gr(m, 1), face(m.id), t); bench.append(b); });
        if (out.length) low.append(card('', el('span', 'soft', '控え（2人を続けて押すと入れ替わる）'), bench)); low.append(el('p', 'word', word()));
        if (D.big) { const h = pre.beats.map((b, i) => { const e = el('span', !pre.known[i] ? 'q' : C.GEAR[gear].ab.includes(b.ab) ? 'hit' : '', pre.known[i] ? C.AB[b.ab] : '？'); return e; }), c = el('div', 'sect'), n = el('p', 'soft', C.GEAR[gear].text), mk = g => pre.beats.forEach((b, i) => { if (pre.known[i]) h[i].className = C.GEAR[g].ab.includes(b.ab) ? 'hit' : ''; }); c.append(...h);
          low.append(card('コースの下見　' + (pre.all ? '天気は' + (pre.env === 'rain' ? '雨' : '雨の心配なし') : D.env.includes('rain') ? '雨かもしれない' : '雨の心配なし'), c, seg(Object.entries(C.GEAR).map(([k, g]) => [k, g.name]), gear, '機材', k => { gear = k; n.textContent = C.GEAR[k].text; mk(k); }), n)); }
        low.append(button('この' + keys.filter(k => line[k]).length + '人で走る', 'go', () => res(['line', { ...line }, gear]))); $('lineup').replaceChildren(st, low);
      }
      draw(); show('lineup');
    });
  }

  /* ---------- レース。上に3D、その下に道の図、下で指示 ---------- */
  const shirt = (n, z) => { const e = el('span', 'sh'); e.innerHTML = `<svg width="${z}" height="${z}" viewBox="0 0 24 24" aria-hidden="true"><path d="M8 2l4 2 4-2 6 4-3 5-2-1v12H7V10L5 11 2 6z" fill="${R.COLOR[n]}" stroke="#14303a" stroke-width="1.4"/></svg>`; return e; };
  const isUs = g => g.us;
  /* 集団の呼び名 */
  const gname = (G, i) => { const g = G[i], n = g.names.length; return g.us ? (n > 1 ? 'うち＋' + (n - 1) + '校' : 'うちだけ') : n === 1 ? g.names[0] : (!i ? '先頭 ' : i < G.findIndex(isUs) ? '追う' : '後ろ') + n + '校'; };
  let shirts = {}, tipOn = null;
  /* 道の図。右が先頭。ジャージは同じものを動かし続ける */
  const put = (e, x) => { const first = !e.style.transform; if (first) e.style.transition = 'none'; e.style.transform = x; if (first) { e.offsetWidth; e.style.transition = ''; } }; // 最初の1回は、動かさずに置く
  function drawRoad() {
    const box = $('road');
    const many = race.foes.length > 12, rows = many ? 3 : 2, z = many ? 20 : 27, extra = g => g.us ? 1.5 : 0, cols = g => Math.ceil((g.names.length - (g.us ? 1 : 0)) / rows) + extra(g);
    if (!box.firstChild) { shirts = {}; box.append(el('div', 'lane'), hill(race.prof, 0)); for (const n in r.pos) { shirts[n] = shirt(n, n === C.US ? 37 : z); if (n === C.US) shirts[n].classList.add('us'); box.append(shirts[n]); } }
    const G = C.groups(r), me = G.findIndex(isUs), W = box.clientWidth, ws = G.map(g => Math.max(64, cols(g) * z * .82 + 10)), sum = ws.reduce((a, b) => a + b, 0), sq = Math.min(1, (W - 12) / sum), free = Math.max(0, W - 12 - sum), wt = G.map((g, i) => i ? Math.sqrt(g.gap - G[i - 1].gap) : 0), all = wt.reduce((a, b) => a + b, 0) || 1, mid = [];
    box.querySelectorAll('.gp').forEach(e => e.remove()); let x = W - 6;
    G.forEach((g, i) => {
      x -= free * wt[i] / all; const w = ws[i] * sq, st = z * .82 * sq, c = x - w / 2, x0 = c + (cols(g) - 1) * st / 2, back = g.names.indexOf(C.US) >= g.names.length / 2; mid.push(c); // うちが集団の後ろ半分なら、左の端に描く
      if (g.us) put(shirts[C.US], `translate(${x0 - (back ? cols(g) - 1.25 : .25) * st - 18}px,29px)`);
      g.names.filter(n => n !== C.US).forEach((n, j) => { put(shirts[n], `translate(${x0 - (Math.floor(j / rows) + (back ? 0 : extra(g))) * st - z / 2 + (j % 2 ? -3 : 3)}px,${25 + j % rows * (many ? 15 : 22)}px)`); });
      const b = button('', 'gp' + (g.us ? ' u' : ''), () => { tipOn = tipOn === i ? null : i; tip(G, mid); }); b.style.cssText = `left:${x - w}px;width:${w}px`; b.append(el('b', '', gname(G, i)), el('span', '', i ? '＋' + (g.us ? Math.round(Math.max(...Object.values(r.pos)) - r.pos[C.US]) : g.gap) + '秒' : '先頭')); box.append(b); x -= w;
    });
    tip(G, mid);
  }
  /* いちばん強い学校の様子 */
  const tell = () => { const n = r.top.name; return r.sign ? r.tell.replace('{A}のエース', n === race.foe?.school ? n + 'の' + race.foe.call : n + 'のエース').replace('{A}', n) + (r.sign < 0 ? '（ゆるみそう）' : '（速くなりそう）') : n + 'は、同じ速さを刻んでいる'; };
  /* 集団を押したときの吹き出し：どの学校がいて、どんな様子か */
  function tip(G, mid) {
    const b = $('tip'), g = G[tipOn], i = tipOn; b.hidden = !g; if (!g) return; const me = G.findIndex(isUs), sg = r.sign ? g.names.filter(n => n === r.top.name) : [], l = g.names.filter(n => n !== C.US), W = $('view').clientWidth, w = Math.min(250, W - 16), x = C.clamp(mid[i] - w / 2, 8, W - w - 8);
    b.replaceChildren(el('b', '', gname(G, i) + (g.us ? '' : '　' + (i < me ? '前まで' : '後ろに') + Math.abs(G[me].gap - g.gap) + '秒')), el('div', '', l.length ? l.slice(0, 7).join('・') + (l.length > 7 ? ' ほか' + (l.length - 7) + '校' : '') : 'まわりに、ほかの学校はいない'), ...(sg.length ? sg.map(() => el('div', r.sign < 0 ? 'weak' : 'hot', tell())) : [el('div', '', '変わった様子はない')]));
    b.style.cssText = `left:${x}px;width:${w}px;--a:${C.clamp(mid[i] - x, 16, w - 16)}px`;
  }
  /* 5人の札。走る力と脚。p（見込み）を渡すと、この区間で減る分をしまで見せる。fn があれば押して選べる */
  function squad(p, a, on, fn) {
    $('squad').className = 'men'; $('squad').replaceChildren(...Object.keys(C.SLOT).filter(k => r.line[k]).map(k => {
      const id = r.line[k], L = Math.round(r.legs[k]), to = p && L ? Math.round(p.legs[k] ?? L) : L, b = button('', to < 25 ? 'low' : '', fn && (() => fn(k))), g = grade(C.ab(C.by(s, id), a || 'climb')), u = bar(Math.min(L, to), to < 25 ? 'x' : to < 50 ? 'w' : '');
      if (to < L) { const q = el('u'); q.style.cssText = `left:${to}%;width:${L - to}%`; u.append(q); } b.disabled = !fn || !L; b.classList.toggle('gone', !L); b.setAttribute('aria-pressed', on === k);
      b.append(gr(C.by(s, id), 1), face(id), el('b', '', call(id)), el('small', '', a ? C.AB[a] + ' ' + g : ROLE[k]), u, el('em', '', L ? '脚 ' + to : '離脱')); return b;
    }));
  }
  /* 姿勢。脚が残り少ない人は体を起こす。登りは引く人が立ちこぎ、攻める時は全員。平地と下りは伏せる */
  const pose = (k, lead) => { const L = r.legs[k], go = gas === 'go' && $('race').classList.contains('run'); return L < 25 && !(lead && go) ? 'tired' : r.ab === 'climb' ? (lead || go ? 'up' : '') : r.ab === 'sprint' && go ? 'up' : 'low'; };
  const posed = () => { for (const e of $('pack').children) e.dataset.pose = pose(e.dataset.k, e.classList.contains('lead')); };
  /* 走る列。引く人が先頭（右）、エースはいちばん後ろ */
  function pack(front) {
    const l = C.alive(r).filter(k => k !== front && k !== 'ace'); if (r.legs[front] > 0 && front !== 'ace') l.unshift(front); if (r.legs.ace > 0) l[front === 'ace' ? 'unshift' : 'push']('ace');
    if (!$('pack').firstChild) for (const k of Object.keys(C.SLOT)) if (r.line[k]) { const e = rider(r.line[k]), w = el('span'), n = $('pack').childElementCount; w.append(e.firstChild, ...['up_', 'low_', 'out_'].map(p => img(p + A(r.line[k]) + '.webp'))); for (const i of w.children) i.style.animationDelay = -.23 * n + 's'; w.style.animationDelay = -.37 * n + 's'; e.append(w, el('em', '', call(r.line[k]))); e.dataset.k = k; $('pack').append(e); }
    for (const e of $('pack').children) { const i = l.indexOf(e.dataset.k); e.classList.toggle('out', i < 0); e.classList.toggle('lead', !i); e.dataset.pose = pose(e.dataset.k, !i); if (i >= 0) { e.style.left = 50 + (l.length - 1) * 8.5 - i * 17 + '%'; e.style.zIndex = 9 - i; } }
  }
  function where(d = 0) {
    const rest = Math.max(0, race.km - km), i = $('road').querySelector('.hill i'), t = rest <= 0 ? 'ゴール' : '残り ' + rest.toFixed(rest < 1 ? 1 : 0) + 'km'; if (i) i.style.left = km / race.km * 100 + '%';
    const g = Math.round(lag), dir = r.dark ? '' : d < 0 ? ' up' : d > 0 && km ? ' dn' : ''; $('rk').hidden = false; $('rk').className = 'pill at'; $('rk').replaceChildren(r.ti || '', el('strong', '', t), el('small', 'sub', (R.SLOPE[r.ab] || '登り') + '　' + r.no + '／' + (r.beats.length + 1) + '区間' + (r.i < r.beats.length && C.suits(r, r.ab) ? '　◎' + C.GEAR[r.gear].name : '')));
    if (r.dark) { $('rkm').className = 'gapb'; return $('rkm').replaceChildren('いまの順位', el('b', '', '？位'), 'ゴールまで分からない'); }
    $('rkm').className = 'gapb' + (g <= 0 ? ' lead' : '') + dir; $('rkm').replaceChildren(...(km ? [r.top.name + (g < 0 ? 'より前' : g ? 'まで' : 'と並ぶ'), el('b', '', Math.abs(g) + '秒'), 'いま' + C.rank(r) + '位', ...toGoal()] : [(race.foes.length + 1) + '校が', el('b', '', '横一線')]));
  }
  /* 目標の順位まで、あと何秒か */
  const toGoal = () => { if (C.rank(r) <= race.goal) return []; const x = Object.entries(r.pos).filter(([n]) => n !== C.US).map(e => e[1]).sort((a, b) => b - a)[race.goal - 1]; return [el('span', 'to', race.goal + '位まで' + Math.max(1, Math.round(x - r.pos[C.US])) + '秒')]; };
  let gas = ''; // いま走っている区間の指示（絵だけに使う）
  let lag = 0; // 画面に出している、いちばん強い学校との差
  function redraw() { $('race').classList.add('team'); drawRoad(); squad(); where(); pack(r.front || C.alive(r).find(k => k !== 'ace') || 'ace'); }
  /* 下の欄で話す人（車の助手席の森下か、前を引く部員）。右の押しボタンで速さを変える */
  function crew(k, text) {
    if (replay()) return; quip = [k, text]; const b = button('', 'fast', () => { meta.fast = meta.fast ? 0 : 1; keepMeta(); name(); }), name = () => { b.textContent = meta.fast ? '速い ▶▶' : 'ふつう ▶'; b.setAttribute('aria-label', '大会の速さ：' + (meta.fast ? '速い' : 'ふつう')); }, m = mark(face(k), el('b', '', k === 'mori' ? '森下' : call(k)), text); name(); m.classList.add('crew'); m.append(b); $('ask').replaceChildren(m);
  }
  async function log(text, cls, who, more = 0) {
    if (replay()) return;
    showRace(); const e = $('now'); e.hidden = false; e.className = cls || ''; e.textContent = fill(text, who); await wait(700 + (text.length + more) * 42);
  }
  async function ride(to) {
    const g1 = C.gap(r); if (replay()) { km = to; lag = g1; return; }
    showRace(); $('race').classList.add('run'); posed(); const g0 = lag, from = km, t0 = performance.now(), T0 = quick(1450), d = Math.round(g1 - g0); drawRoad(); if (d && from && !r.dark) $('rkm').classList.add(d < 0 ? 'up' : 'dn'); const id = setInterval(() => { const x = Math.min(1, (performance.now() - t0) / T0); km = from + (to - from) * x; lag = g0 + (g1 - g0) * x; where(d); Snd.ride({ v: 7, legs: r.alone ? 12 : r.legs.ace || 60, left: null }); }, 33);
    await wait(1500); clearInterval(id); Snd.ride(null); $('race').classList.remove('run'); gas = ''; posed(); km = to; lag = g1; where(d);
  }
  /* 走る間の抜き合い（3D）。p0=区間の前の道の上の場所（いまの r.pos が区間の後） legs0=前の脚 k=引く人。返すのは「行け！」を押した時（just・early・late・none）。quiet=仕掛けなし */
  const MARK = { look: '後ろを見た', open: '脚が止まった！', surge: '踏み直した' }, HOWS = ['just', 'early', 'late', 'none'];
  let quip = null; // 走っている間に、上に出すひと言（crew() が入れる）
  const scenic = () => scene && !replay();
  async function chase(p0, legs0, k, quiet) {
    showRace(); const ends = Object.fromEntries(HOWS.map(h => [h, quiet ? { us: r.pos[C.US], rank: C.rank(r), gap: C.gap(r), legs: r.legs[k] } : C.struck(r, k, h)])), each = f => Object.fromEntries(HOWS.map(h => [h, f(ends[h])])), us = p0[C.US], n0 = Object.keys(p0).filter(n => n !== C.US), before = 1 + n0.filter(n => p0[n] > us).length;
    /* 画面に出す相手：前は、抜ける学校から近い順に3つ。後ろは、来る学校を2つ */
    const all = n0.map(n => ({ name: n, color: R.COLOR[n], id: n === race.foe.school ? race.foe.key : undefined, up: p0[n] > us, end: each(e => r.pos[n] > e.us), far: Math.abs(p0[n] - us) })).sort((a, b) => a.far - b.far), moves = f => HOWS.filter(h => f.end[h] !== f.up).length, up = all.filter(f => f.up).sort((a, b) => !!b.end.just - !!a.end.just ? !!a.end.just - !!b.end.just : a.far - b.far).slice(0, 3), dn = all.filter(f => !f.up).sort((a, b) => moves(b) - moves(a) || a.far - b.far).slice(0, up.length ? 2 : 3).filter(f => !up.length || moves(f));
    if (up.length && up.every(f => f.end.just)) up.splice(2, 1, { name: up[0].name, color: up[0].color, up: true, loose: true, end: { just: false, early: true, late: true, none: true } }); // 1校も抜けない区間でも、遅れた1人は抜ける
    const ab = r.ab, team = [k, ...Object.keys(C.SLOT).filter(x => x !== k && x !== 'ace' && legs0[x] > 0), ...(k !== 'ace' && legs0.ace > 0 ? ['ace'] : [])].filter(x => !r.alone || x === k).map(x => A(r.line[x])), box = $('duelhud'), V = q => box.querySelector(q), tags = $('tags'), rk = V('.rank'), put = x => { rk.firstChild.textContent = r.dark ? '？' : x; }; let saw = '', now = before;
    $('race').classList.add('film', 'chase'); tags.replaceChildren(); put(before); rk.className = 'rank k'; V('.aim').textContent = '目標 ' + race.goal + '位以内'; V('.who').textContent = call(r.line[k]); $('shout').textContent = ''; $('go').hidden = quiet; V('.hint').hidden = quiet || (meta.tap || 0) > 3; V('.hint').textContent = before > 1 ? '前の脚が止まったら「行け！」' : '後ろの脚が止まったら「行け！」';
    const cry = V('.cry'); cry.hidden = !quip; if (quip) cry.replaceChildren(face(quip[0]), el('span', '', quip[1])); quip = null; const off = setTimeout(() => { cry.hidden = true; }, 2600);
    const hud = h => {
      const g = h.gap; V('.gap').hidden = !!r.dark; V('.gt').textContent = g < 0 ? '2番手に' : r.top.name + 'まで'; V('.gn').textContent = Math.abs(g) + '秒'; V('.ln').textContent = h.legs; const b = V('.bar i'); b.style.width = h.legs + '%'; b.parentNode.className = 'bar ' + (h.legs < 25 ? 'x' : h.legs < 50 ? 'w' : ''); $('go').disabled = !h.can; if (!h.can) V('.hint').hidden = true; $('go').className = h.sign === 'open' ? 'hot' : '';
      if (h.sign !== saw) { saw = h.sign; if (saw === 'open') Snd.se('start'); }
      let last = null; const shown = []; h.tags.map((t, i) => [t, i]).sort((a, b) => !!b[0].sign - !!a[0].sign || a[0].far - b[0].far).forEach(([t, i]) => { while (tags.children.length <= i) { const t = h.tags[tags.children.length]; let e; e = el('div', 'tag'); const c = el('i'); c.style.background = t.color; e.append(c, el('span')); tags.append(e); } const e = tags.children[i]; e.hidden = !t.on || shown.some(q => Math.abs(q.x - t.x) < 60 && Math.abs(q.y - t.y) < 26); if (!e.hidden) shown.push(t); /* 重なる名札は、近い人だけ */ e.dataset.s = t.sign; e.lastChild.textContent = MARK[t.sign] || t.name; e.style.transform = `translate(${t.x}px,${t.y}px) translate(-50%,-100%)`; e.style.zIndex = Math.round(100 - t.far); if (t.on && t.sign) last = e; }); if (last) last.style.zIndex = 200;
      Snd.ride({ v: h.cut === 'pass' ? 12 : 8, legs: h.legs, left: null });
    }, pass = (n, better) => { now = n; put(n); if (!r.dark) { rk.className = 'rank k'; void rk.offsetWidth; rk.className = 'rank k ' + (better ? 'up' : 'dn'); } Snd.se(better ? 'good' : 'bad'); };
    $('go').onclick = () => { const how = scene.go(); if (!how) return; $('go').disabled = true; Snd.se('kick'); const e = $('shout'); e.className = how === 'just' ? '' : 'bad'; e.textContent = { just: 'いまだ！', early: '早い…！', late: '遅い…！' }[how]; setTimeout(() => { e.textContent = ''; }, 1500); };
    const cost = each(e => (r.legs[k] || 0) - e.legs), out = await scene.chase({ team, foes: [...up, ...dn], far: Math.min(3, Math.max(0, before - 1 - up.length)), kind: r.no > r.beats.length && race.end === 'climb' ? 'last' : land.kind, env: r.env, ab, autumn: season(C.month(s.t)) === 'autumn', rank: before, to: each(e => e.rank), legs: [legs0[k], r.legs[k] || 0], cost, gap: [Math.round(p0[r.top.name] - us), each(e => e.gap)], open: r.sign < 0 ? 1.35 : 1.15, quiet: !!quiet, tired: !(r.legs[k] > 0) && !quiet, skip: !!meta.fast, hud, pass });
    clearTimeout(off); Snd.ride(null); $('race').classList.remove('film', 'chase'); if (!quiet) { meta.tap = (meta.tap || 0) + (out.how !== 'none'); keepMeta(); } return out.how;
  }
  /* 1区間を走って、「行け！」の結果を大会に入れる。3Dが出ない端末では、横から見た絵で進める */
  async function run(to, p0, legs0, k) {
    const how = await input(async () => scenic() ? chase(p0, legs0, k) : 'none'); if (!HOWS.includes(how)) must([], 0); const x = C.strike(r, k, how); if (scenic()) { km = to; lag = C.gap(r); redraw(); } else await ride(to); return x;
  }
  /* 区間ごとの景色（way.js の KIND と、3Dの world.js の PLACE） */
  const LAND = { 川沿いの横風: 'river', 濡れた市街地: 'town', にらみ合い: 'town', '1つ目の峠': 'forest', 最後の峠の入り口: 'forest', 砂の浮いた下り: 'down', 最後の登り: 'last', 石だたみの坂: 'town', 細くなる道: 'town', 海ぞいの長い道: 'river', つづら折りの下り: 'down', パンクの音: 'forest', '2つ目の峠': 'forest', 最後の直線の手前: 'town', 海風の橋: 'river', 最後の直線: 'town' }; let land = {};
  const sight = () => !race || !r || !r.ab || $('race').hidden || $('race').classList.contains('film') ? null : { ...land, id: r.no + r.ti, race, ab: r.ab, season: C.month(s.t) === 3 ? 'spring' : season(C.month(s.t)), run: $('race').classList.contains('run'), act: gas, top: r.top.name, dark: r.dark, pos: r.pos, us: C.US, color: R.COLOR, alone: r.alone, left: race.km - km };
  function openRace() { $('race').classList.remove('solo', 'film'); show('race'); for (const k of ['road', 'ask', 'pack', 'squad']) $(k).replaceChildren(); $('squad').className = ''; $('now').hidden = $('duo').hidden = true; tipOn = null; $('tip').hidden = true; redraw(); $('race').onclick = e => { if (wake && !e.target.closest('button')) wake(); }; }
  /* 開き直して同じ場面から始めるとき、レースの画面を出し直す */
  function showRace() { if (!replay() && $('race').hidden) { Snd.bgm('race'); openRace(); } }
  /* 指示の札1枚。right=[大きい字, 小さい字] */
  function order(title, sub, right, fn, id, legs) { const b = button('', 'o', fn), t = el('div', 'x'), n = el('div', 'n'); t.append(title, sub); if (legs != null) t.append(bar(legs, legs < 25 ? 'x' : legs < 50 ? 'w' : '')); n.append(el('b', '', right[0]), right[1]); b.append(...(id ? [face(id)] : []), t, n); return b; }
  const hear = h => el('b', 'hear ' + (h >= .8 ? 'hi' : h < .6 ? 'lo' : ''), h >= .8 ? 'よく聞く' : h >= .6 ? 'たぶん聞く' : '聞かないかも'), sm = (...x) => { const e = el('small'); e.append(...x); return e; };
  const secs = (d, pm) => { const f = x => (x > 0 ? '+' : x < 0 ? '−' : '') + Math.abs(x); return el('span', d < 0 ? 'good' : d > 3 ? 'bad' : '', f(d - pm) + '〜' + f(d + pm) + '秒'); };
  const mark = (src, ...x) => { const d = el('div', 'mark'), q = el('p'); q.append(...x); d.append(src, q); return d; };
  /* 監督の声。1つの大会で1度だけ */
  const voice = res => { if (r.loud) return el('span', 'loud', '声が届いている'); if (!r.voice) return ''; const b = button('監督の声', 'voice', () => { $('ask').replaceChildren(); res(['voice']); }); b.append(el('small', '', '1度だけ・全員の脚+' + C.VOICE)); return b; };
  async function shouted() { C.shout(r); if (replay()) return; Snd.se('good'); squad(); await log('監督' + T.SHOUT, 'tip'); await log('5人の背中が、起き上がった。この区間は、必ず指示が届く。', 'good'); }
  /* 走り方の札を並べる。items=[[値, 名前, 秒の見込み]] */
  const ways = (items, on, fn) => { const d = el('div', 'ways'); d.style.gridTemplateColumns = `repeat(${items.length},minmax(0,1fr))`; items.forEach(([k, n, x, c]) => { const b = button('', c || '', () => fn(k)); b.disabled = !x; b.setAttribute('aria-pressed', k === on); b.append(el('b', '', n), x || el('span', '', '眠っている')); d.append(b); }); return d; };
  const fin = (v, go) => { const d = el('div', 'fin'); d.append(v, go); return d; }; // 進むボタンは、いつも右下
  /* 1区間の指示：だれが引くか、どう走るか */
  function radio(b) {
    return input(() => new Promise(res => {
      showRace(); const l = C.pullers(s, r), men = l.filter(k => k !== 'ace' && r.legs[k] > 0), foe = r.top.name === race.foe.school ? img(race.foe.pic, 'fc') : shirt(r.top.name, 34); let how = 'keep', to = '', k = (men.length ? men : l).reduce((a, x) => C.look(s, r, x, how).d < C.look(s, r, a, how).d ? x : a);
      const draw = () => {
        const id = r.line[k], me = C.by(s, id), D = C.styleOf(me), can = C.canOwn(s, r, k), tg = can ? C.targets(s, r, k) : []; if (!(r.legs[k] > 0)) how = 'own'; if (how === 'own' && !can) how = 'keep'; if (!tg.includes(to)) to = tg.includes('ace') ? 'ace' : tg[0] || '';
        const own = to ? 'own:' + to : 'own', real = how === 'own' ? own : how, p = C.look(s, r, k, real), gone = l.filter(x => r.legs[x] > 0 && p.legs[x] <= 0).map(x => call(r.line[x])), note = el('p', 'note');
        if (how === 'own') { note.className = 'note own'; note.append(skill(D), el('span', '', p.odds ? '当たる見込み ' + Math.round(p.odds * 100) + '%。外れると、脚だけ減る' : D.t), hear(C.hears(s, r, k, real))); if (tg.length > 1) { const c = el('span', 'tos'); tg.forEach(x => { const b = button(call(r.line[x]), '', () => { to = x; draw(); }); b.setAttribute('aria-pressed', x === to); c.append(b); }); note.append(c); } }
        else if (gone.length) note.append(el('b', 'bad', gone.join('と') + 'は、ここで脚を使い切る'), p.last ? '　最後のひと引き' : ''); else note.append(call(id) + 'は「' + C.HOW[how].name + '」を', hear(C.hears(s, r, k, how)));
        pack(k); squad(p, b.ab, k, x => { k = x; draw(); });
        $('ask').replaceChildren(how === 'own' ? '' : mark(foe, el('span', r.sign < 0 ? 'good' : r.sign > 0 ? 'bad' : '', tell()), ...(r.fore.length ? [el('b', 'fore', '次は' + ['ゆるむ', '同じ速さ', '速くなる'][r.fore[0] + 1])] : [])), ways([...(r.legs[k] > 0 ? Object.keys(C.HOW).map(h => [h, C.HOW[h].name, secs(C.look(s, r, k, h).d, 5)]) : []), ['own', me.known ? '技' + '★'.repeat(C.stars(me)) : '？', can ? secs(C.look(s, r, k, own).d, 5) : me.known ? el('span', '', D.end ? '最後の5kmで' : r.used[k] ? '使った' : 'いまは不可') : null, can ? 'sk' : 'sk no']], how, h => { if (h !== 'own' || can) how = h; draw(); }), note, fin(voice(res), button(call(id) + 'に引かせる', 'go', () => { $('ask').replaceChildren(); squad(); r.front = k; res([k, real]); })));
      };
      draw();
    }));
  }
  /* 残り5kmの指示：だれと行くか、いつ出るか */
  function lastRadio() {
    return input(() => new Promise(res => {
      showRace(); const men = C.alive(r).filter(k => k !== 'ace'); let early = false, k = men.reduce((a, x) => !a || C.lookEnd(s, r, x, early).d < C.lookEnd(s, r, a, early).d ? x : a, '');
      const draw = () => {
        const E = call(r.line.ace), id = k && r.line[k], pair = C.duo(s, r, k); pack(k || 'ace'); squad({ legs: { ...r.legs, ace: 0, ...(k ? { [k]: 0 } : {}) } }, 'climb', k || 'ace', x => { k = x === 'ace' || x === k ? '' : x; draw(); });
        const note = el('p', 'note'); note.append(call(id || r.line.ace) + 'は、この指示を', hear(C.hears(s, r, k || 'ace', 'go')));
        $('ask').replaceChildren(mark(face(id || r.line.ace), ...(pair ? [el('b', 'good', '合わせ技「' + P[id].duo + '」'), '　' + call(id) + 'と' + E + 'の仲が、力になる'] : k ? [call(id) + 'が、残りの脚を全部、' + E + 'のために使う'] : [E + 'は1人で行く' + (men.length ? '。だれかを押すと、一緒に行ける' : '')])),
          ways([[false, '残り1kmで出る', secs(C.lookEnd(s, r, k, false).d, 3)], [true, '残り5kmで出る', secs(C.lookEnd(s, r, k, true).d, 7)]], early, e => { early = e; draw(); }), ...['ace', k].filter(x => x && C.lastOwn(s, r, x)).slice(0, 1).map(x => { const q = el('p', 'note own'), D = C.styleOf(C.by(s, r.line[x])); q.append(skill(D), el('span', '', D.t)); return q; }).concat([...new Set(['ace', k])].some(x => x && C.lastOwn(s, r, x)) ? [] : [note]), fin(voice(res), button(k ? call(id) + 'と' + E + 'で行く' : E + 'が1人で行く', 'go', () => { $('ask').replaceChildren(); squad(); res([k, early]); })));
      };
      draw();
    }));
  }
  /* 順位が変わった時だけ、大きく出す。止めない */
  function rankUp(a, b) { if (replay() || a === b) return; const e = el('div', 'rankup' + (b < a ? '' : ' dn')); e.append(a + '位', el('i', '', '▶'), el('b', '', b + '位')); $('view').append(e); Snd.se(b < a ? 'good' : 'bad'); setTimeout(() => e.remove(), quick(1500)); }
  /* 動いた学校のジャージを光らせて、森下の言葉にする */
  function report(v, old, sg) {
    const x = C.shift(old, C.groups(r)), big = race.foe?.school, pick = l => l.includes(big) ? big : l[0], say1 = (l, t) => l.length ? (l.length > 1 ? pick(l) + 'たち' + l.length + '校' : l[0]) + t : '', ev = x.lost.length > x.met.length + x.past.length ? say1(x.lost, 'に、先に行かれました…。') : say1(x.met, 'に、追いつきました！') || say1(x.past, 'を、抜きました！') || say1(x.shed, 'が、離れました！') || say1(x.came, 'が、後ろから追いついてきました。');
    for (const n of [...x.lost, ...x.met, ...x.past, ...x.shed, ...x.came]) { const e = shirts[n]; if (e) { e.classList.remove('hit'); void e.offsetWidth; e.classList.add('hit'); } }
    const g = C.gap(r), why = v.how === 'go' && sg < 0 ? 'ゆるんだところを、突けました！' : v.how === 'go' && sg > 0 ? '相手も速くて、脚だけ減りました。' : v.how === 'save' && sg > 0 ? '付き合わなくて、正解です。' : '';
    return '「' + (ev || (v.d < 0 ? Math.abs(v.d) + '秒、縮みました！' : v.d > 3 ? v.d + '秒、開きました。' : '差は、ほとんど変わりません。')) + (why || (g > 0 ? r.top.name + 'まで、あと' + g + '秒です' : 'いま、いちばん前です！')) + '」';
  }
  /* 走り方を使った時の、横に走る帯（約1秒）。head があれば、それを技名の代わりに出す */
  async function band(id, head) { if (replay()) return; showRace(); const d = $('duo'), b = el('b'); b.append(head || skill(C.styleOf(C.by(s, id)))); $('now').hidden = true; d.className = 'band'; d.replaceChildren(img(cut(id, 'fire')), b); d.hidden = false; Snd.se('kick'); await wait(seen(id + b.textContent) ? 850 : 1300); d.hidden = true; d.className = ''; }
  /* 走り方が目覚めた時 */
  async function awake(id) { if (replay()) return; const m = C.by(s, id), D = C.styleOf(m), h = el('span'); h.append(skill(D)); Snd.se('good'); await cutin(id, h, call(id) + K.SAY[id][1], 3400); await log(call(id) + 'の走り方が目覚めた。「' + D.n + '」' + D.t + '。', 'good'); }
  /* 1度見た演出は、短くする */
  function seen(k) { const l = meta.saw ??= [], had = l.includes(k); if (!had) { l.push(k); keepMeta(); } return had; }
  /* 人の大きな絵。最後のひと引きと合わせ技。1つの大会で2回まで（目覚めと合わせ技のために、最後のひと引きは1回）。そのあとは帯になる */
  async function cutin(id, head, text, ms = 2600, most = 2) { if (replay()) return; if ((r.cuts || 0) >= most) return band(id, head); r.cuts = (r.cuts || 0) + 1; showRace(); if (seen(id + (head.textContent || head))) ms *= .6; const d = $('duo'); const b = el('b'); b.append(head); d.className = ''; d.replaceChildren(b, img(cut(id, 'fire')), el('p', '', text)); d.hidden = false; $('now').hidden = true; Snd.se('kick'); await wait(ms); d.hidden = true; }
  async function play3d(o) {
    if (!scene || replay()) return;
    showRace(); $('race').classList.add('film'); if (o.type !== 'lead') Snd.hush(); else Snd.se('kick'); const foe = race.foe, name = foe.call, me = o.hero ? call(o.hero) : s.name, cams = $('cams');
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    const legs = r.legs.ace;
    await scene.play({ field: 80, ...o, hero: o.hero && A(o.hero), ace: o.ace && A(o.ace), env: r.env || 'clear', rival: foe.key, color: R.HUE[foe.school], dye: ['kiryu', 'kamishiro'].includes(foe.key) ? null : R.COLOR[foe.school], se: k => Snd.se(k), rivalName: name, aceName: o.ace ? call(o.ace) : '', meName: me, say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && c[2] === k, who = k === 'H' ? o.hero : o.ace; if (on) { e.querySelector('img')?.remove(); if (k === 'R') e.append(img(foe.pic)); else if (who) e.append(img(CUT(who))); e.querySelector('i').textContent = k === 'H' ? me : k === 'R' ? name : call(o.ace); e.querySelector('b').textContent = c[3]; } e.classList.toggle('on', on); } },
      hud: h => { $('left').textContent = h.left === null ? r.ti : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m'; $('gap').textContent = (h.who === 5 ? call(o.ace) + ' ' : '') + (h.over ? h.place + '位' : h.place + '番手') + (h.over || h.lag === null || h.lag < .05 ? '' : '　先頭と ' + h.lag.toFixed(1) + ' 秒'); Snd.ride({ v: h.v, legs, left: h.left }); } });
    Snd.ride(null); $('race').classList.remove('film'); redraw();
  }
  const ENV = { rain: '空は低い。ゴールまで、雨が降り続くらしい。', fog: '道は霧で、20メートル先が見えない。', high: '標高が高い。いつもより、息が浅くなる。', sunset: 'ゴールは夕方。最後の道は、西日に染まる。' };
  async function runRace(id) {
    race = C.course(s, id); const F = race.foe; if (F && !s.vs[F.id]) await say(race.way === 'own' ? 'pass' : season(C.month(s.t)), F, [F.school + 'のジャージが、近づいてきた。', F.meet]);
    const pre = C.survey(s, id, rng); if (race.big) await versus(id, pre); const [, line, gear] = await input(() => lineup(id, pre)); if (!C.GEAR[gear]) must([], 0); r = C.start(s, id, line, rng, pre, gear); km = lag = 0; const n = r.beats.length;
    if (race.big) {
      await say(id === 'nat' ? 'camp' : season(C.month(s.t)), 'mori', [ENV[r.env] || '空は晴れ。風は、少しだけ。', '「無線、つながってます。…監督、みんなを、お願いします」']);
      const scenery = (b, no) => { r.no = no; r.ti = b.ti; r.ab = b.ab; land = { kind: LAND[b.ti] || 'paddy', env: b.env || r.env, sand: b.ti === '砂の浮いた下り', wind: b.wind }; if (!replay()) { showRace(); $('race').dataset.ab = b.ab; redraw(); } };
      r.no = 1; r.ti = r.beats[0].ti; if (!replay()) { Snd.bgm('race'); openRace(); } const told = new Set();
      for (const [i, b] of r.beats.entries()) {
        const w = C.enter(r, rng), end = (race.km - 5) * (i + 1) / n; scenery(b, i + 1); if (w) await log(call(w.id) + 'が水を取りに下がり、抱えて戻ってきた。' + call(w.to) + 'の脚 +12', 'tip'); 
        if (!C.pullers(s, r).length) { C.alone(r, rng); await log('前を引ける部員が、もういない。', 'bad'); await ride(end); continue; }
        if (!replay()) { $('now').hidden = false; $('now').className = ''; $('now').textContent = fill(b.say[0]); }
        let v0 = r.chain ? [r.chain, 'chain'] : await radio(b); if (r.chain) await log('{P}は、まだ止まらない。続けて、前を引く！', 'tip', r.line[r.chain]); if (v0[0] === 'voice') { await shouted(); if (!replay()) { $('now').hidden = false; $('now').className = ''; $('now').textContent = fill(b.say[0]); } v0 = await radio(b); } const [k, how] = v0; if (!C.pullers(s, r).includes(k) || !(C.HOW[how] || how === 'chain' || (C.isOwn(how) && C.canOwn(s, r, k)))) must([], 0);
        const sg = r.sign, old = C.groups(r), was = C.rank(r), p0 = { ...r.pos }, legs0 = { ...r.legs }, v = C.pull(s, r, k, how, rng), P1 = C.by(s, v.id), rec = v.heard && !told.has(v.id) && C.recall(r, P1, b.ab); r.front = k; gas = v.own ? 'go' : v.how; if (rec) told.add(v.id); if (!replay()) { $('now').hidden = true; squad(); pack(k); $('ask').replaceChildren(); } if (!v.heard) await log('{P}は、指示を聞かなかった！', 'tip', v.id); if (v.wake) await awake(v.id); else if (v.own) await band(v.id); if (v.heard && how !== 'chain') { const w = C.HOW[v.how] ? v.how : 'go', key = v.id + w; if (rec) crew(v.id, T.RIDE[v.id][rec[0]].replace('{k}', rec[1])); else if (!told.has(key)) crew(v.id, T.RIDE[v.id][w]); else crew('mori', '「前は、' + call(v.id) + 'さんのままです！」'); told.add(key); } if (!i) p0[C.US] = r.pos[C.US] - 9; /* 横一線の始まりは、少し後ろから */ const x0 = await run(end, p0, legs0, k); v.d += x0.d; v.now = x0.rank; v.ok = v.d <= 2; if (i && !scenic()) rankUp(was, v.now); if (v.hit !== undefined && !v.wake) await log(v.hit ? '賭けは、当たった！' : '賭けは、外れた…。', v.hit ? 'good' : 'bad');
        if (v.last) await cutin(v.id, '最後のひと引き', call(v.id) + P[v.id].last, 2600, 1);
        if (!replay()) { redraw(); if (was === C.rank(r)) Snd.se(v.ok ? 'good' : 'bad'); const x = report(v, old, sg); crew('mori', x); await log(v.text, v.ok ? 'good' : 'bad', v.id, x.length * .6); }
        for (const x of v.out) await log('{P}の脚が尽きた。列から、離れていく。', 'bad', x);
      }
      scenery({ ti: R.FINAL[race.end].ti, ab: race.end }, n + 1); if (!replay()) Snd.bgm('climb'); let k = '', early = false;
      if (r.legs.ace > 0) { if (!replay()) { $('now').hidden = false; $('now').className = ''; $('now').textContent = fill(R.FINAL[race.end].say); } let v0 = await lastRadio(); if (v0[0] === 'voice') { await shouted(); v0 = await lastRadio(); } [k, early] = v0; if (k && !(r.legs[k] > 0)) must([], 0); } else await log('エースの脚は、もう残っていなかった。1人、2人と、抜かれていく。', 'bad');
      if (k && !replay()) pack(k); // 引く人の脚は shoot で使い切るので、列は先に組む
      const p0 = { ...r.pos }, legs0 = { ...r.legs }, e = C.shoot(s, r, k, early, rng), p1 = r.pos, mix = x => { if (!replay()) r.pos = Object.fromEntries(Object.keys(p1).map(n => [n, p0[n] + (p1[n] - p0[n]) * x])); };
      /* 残り3kmでひと引き、1kmでエースが1人、順位を伏せたままゴールへ。道の図は途中までの並び */
      r.dark = 1; if (!replay()) { $('now').hidden = true; crew('mori', '「……行ってください！」'); }
      if (e.id && !e.heard) await log('{P}は、指示より' + (e.early ? '早く' : '遅く') + '動いた！', 'tip', e.id); mix(.45); if (scenic() && e.id) { await chase(p0, legs0, k || 'ace', true); km = race.km - 3; lag = C.gap(r); redraw(); } else await ride(race.km - 3); const p3 = { ...r.pos };
      for (const x of e.wake || []) await awake(x); for (const x of e.own || []) if (!e.wake.includes(x)) await band(x); if (e.mate) await cutin(e.mate, e.pair ? '合わせ技\n' + P[e.mate].duo : '残りの脚を、全部', call(e.mate) + P[e.mate].last);
      if (line.ace && e.id) { r.alone = 1; if (!replay()) { Snd.hush(); $('race').classList.add('solo'); $('now').hidden = true; for (const x of $('pack').children) { x.classList.toggle('out', x.dataset.k !== 'ace'); if (x.dataset.k === 'ace') x.style.left = '46%'; } crew(line.ace, T.RIDE[line.ace].one); await wait(1200); } r.pos = p1; await run(race.km - 1, p3, legs0, 'ace'); }
      r.pos = p1; if (replay()) { km = race.km; lag = C.gap(r); }
    }
    const e = r.end, out = C.finish(s, r, rng);
    if (race.big && line.ace) await play3d({ type: 'self', hero: line.ace, rank: out.place, from: out.place > 3 ? out.place + 3 : 5, sprint: race.end !== 'climb' || !e.early });
    if (!replay()) { $('race').onclick = null; $('race').classList.remove('solo'); Snd.ride(null); Snd.bgm('result'); } await result(out); race = r = null; await after(out);
  }
  /* 大会の目あて。部が残る4位と、全国へ行く3位は別々に出す */
  function aims(o) {
    const D = R.RACES[o.id], u = el('ul', 'aims'), put = (ok, n, t) => { const li = el('li', ok ? 'ok' : ''); li.append(el('i', '', ok ? '○' : '×'), el('span', '', n), el('b', '', t || (ok ? '届いた' : '届かず'))); u.append(li); };
    if (s.ch) { put(o.good, '目標の' + D.goal + '位以内'); if (o.id === 'pref') put(o.rank <= C.NAT, C.NAT + '位以内で、夏の全国へ'); if (D.big) put(C.goalOf(s).ok(s), '今年の目標「' + C.goalOf(s).goal + '」', C.goalOf(s).ok(s) ? '' : 'まだ'); } else if (!D.keep) put(o.good, '目標の' + D.goal + '位以内'); else { const k = o.rank <= C.KEEP; put(k || s.f.keep, C.KEEP + '位以内で、部が残る', !k && s.f.keep && 'もう決まっている'); if (o.id === 'pref') put(o.rank <= C.NAT, C.NAT + '位以内で、夏の全国へ'); }
    return u;
  }
  /* 1人ずつの働き。秒は、だれも前で頑張らなかった場合との差 */
  function did(o, w) {
    const x = [], e = o.end || {}; if (w.segs.length) x.push(w.segs.map(x => '「' + x + '」').join('') + 'で前を引き、' + w.won + '秒ぶん働いた'); if (w.water) x.push('水を運んだ'); if (w.last) x.push('最後のひと引きで、脚を使い切った');
    if (w.own) x.push('走り方を使った'); if (w.gave) x.push('残りの脚を、' + call(o.ace) + 'に渡した'); if (w.k === 'ace') x.push(e.mate === undefined ? '最後の5kmの前に、脚が尽きた' : '最後の5kmで ' + Math.abs(e.d) + '秒' + (e.d <= 0 ? '縮めた' : '離された')); else if (!w.gave && w.left >= 25) x.push('脚を' + Math.round(w.left) + '残した'); return x.join('。') || '列の中で、風を分け合った';
  }
  /* 区間ごとの、いちばん強い学校との差の動き。いちばん離された所と、その理由 */
  function losses(o) {
    const w = C.worst(o), m = w.id && call(w.id), max = Math.max(12, ...o.segs.map(x => Math.abs(x.d))), g = el('div', 'loss'), sec = Math.round(w.d), name = w.ti;
    o.segs.forEach((x, i) => { const d = Math.round(x.d), e = el('div', x === w && d > 0 ? 'w' : d > 0 ? '' : 'up'), b = el('i'); b.style.height = 4 + Math.abs(d) / max * 60 + 'px'; e.append(el('b', '', d > 0 ? '−' + d : '＋' + -d), b, el('small', '', x.end ? x.ti : C.AB[x.ab])); e.setAttribute('aria-label', x.ti + '、' + (d > 0 ? d + '秒離された' : -d + '秒縮めた')); g.append(e); });
    const WHY = { none: () => '前を引ける人が、もう残っていなかった。', empty: () => 'エースの脚が、もう残っていなかった。', deaf: () => '指示が、' + m + 'に届かなかった。信頼が上がると、届きやすくなる。', tired: () => m + 'の脚は、入る前から' + Math.round(w.leg) + 'しか残っていなかった。', rush: () => '相手が速くなる時に攻めて、脚だけ減った。', early: () => '「行け！」が、少し早かった。', late: () => '「行け！」が、少し遅かった。', weak: () => m + 'の「' + C.AB[w.ab] + '」は ' + grade(w.v) + '。' + o.top + 'は ' + grade(w.foe) + 'くらい。' };
    return card(o.good ? '差がついた所' : 'どこで離されたか', g, el('p', '', sec > 0 ? '「' + name + '」で' + sec + '秒。' + WHY[C.reason(w)]() : '1つも、離されなかった。'), el('p', 'soft', o.top + 'との差（秒）。＋は縮めた所'));
  }
  function result(o) {
    if (replay()) return;
    return new Promise(res => {
      show('result'); const top = el('div', 'top' + (o.good ? '' : ' sad')), big = el('p', 'big' + (o.rank === 1 ? ' w' : ''), o.rank), tl = el('ol', 'pts2'); big.append(el('small', '', '位／' + o.of + '校')); const gl = R.RACES[o.id].goal;
      top.append(...(o.ace ? [img(cut(o.ace, o.good ? 'smile' : 'sad'), 'me')] : []), el('h2', '', o.name.split('　')[0]), big, ...(o.segs.length && o.lack > 0 ? [el('span', 'lack', gl + '位まで ' + o.lack + '秒')] : []));
      o.work.forEach(w => { const li = el('li', 'wk'), q = el('span', '', did(o, w)), up = (o.grew[w.id] || []).reduce((a, x) => a + x.n, 0), n = el('b', '', call(w.id)); if (C.by(s, w.id)) n.append(gr(C.by(s, w.id))); if (up) n.append(el('em', '', '力 +' + up)); q.prepend(n); li.append(face(w.id), q); tl.append(li); });
      const line = el('div', 'faces'); o.line.forEach(id => line.append(face(id)));
      const hw = [], add = (t, ...b) => { const c = card(t, ...b); c.classList.add('hwc'); hw.push(c); }; if (o.old) add('前の宿題' + (o.old.done[0] && o.old.done[1] ? '　全部できた！' : ''), tasks(o.old, 1), ...(o.old.done[1] ? [el('p', 'soft', '1つできるごとに、全員の気持ちと評判が上がる')] : [])); if (o.hw) add('次の大会までの宿題', tasks(o.hw), el('p', 'soft', '①は個人練習で選べる。②は「' + R.RACES[o.hw.race].name.split('　')[0] + '」で'));
      $('result').classList.toggle('bigr', !!o.segs.length); if (o.segs.length) $('result').replaceChildren(top, card('', aims(o), el('p', '', verdict(o))), losses(o), ...hw, ...(o.clip ? [clip(o.clip)] : []), card('5人の働き', tl), button(o.hw ? '宿題をもらう' : '次へ', 'go push', res)); else $('result').replaceChildren(top, nums([['エース', o.ace ? call(o.ace) : '—'], ['個人の順位', o.ace ? o.place + '位' : '—'], ['評判', Math.round(s.fame)]]), card('', aims(o), el('p', '', verdict(o))), ...(o.clip ? [clip(o.clip)] : []), card('走った5人', line), button('次へ', 'go push', res));
    });
  }
  const verdict = o => o.rank === 1 ? '緑のジャージが、いちばん高い所に立った。' : o.id === 'pref' ? (o.rank <= 3 ? '3位以内。夏の全国への切符をつかんだ！' : o.good ? '4位。全国には1つ足りなかった。' + (s.ch ? 'この1つが、遠い。' : 'でも、部を残す条件は満たした。') : '3位以内には届かなかった。3年生の全国は、ここで終わった。') : o.id === 'nat' ? (o.good ? '全国の山で、最後まで戦った。山あいの学校の名前が、場内に流れた。' : '全国は遠かった。それでも、全員がゴールまで走りきった。') : R.RACES[o.id].keep ? (o.good ? '県で' + o.rank + '位。もう、弱い学校とは呼ばれない。' : '4位以内には届かなかった。何が足りないかは、もう分かっている。') : o.good ? '小さな大会の、小さな手ごたえ。' : '思ったようには、走れなかった。';
  async function after(o) {
    const bg = season(C.month(s.t)), F = o.foe, v = F && s.vs[F.id]; if (F) await say(bg, F, [F[o.won ? 'lose' : 'win'][(o.won ? v.l + v.w : v.l) % 2], ...(F.grade > 2 && o.id !== 'spring' ? [F.call + 'たち3年生は、この夏で引退する。' + (v.w + v.l > 1 ? 'うちとは、' + v.w + '勝' + v.l + '敗だった。' : ''), F.bye[+(v.w >= v.l)]] : [])]);
    if (o.late) { const D = C.styleOf(C.by(s, o.late)), h = el('span'); h.append(skill(D)); await big(o.late, 'ok', h, K.SAY[o.late][1], what('走り方が目覚めた', D.t)); }
    for (const x of o.learned) await learned(x.id, x.k); for (const x of o.full) await learned(x.id, x.k, 1); if (o.turned) { const h = K.HABIT[o.turned.k]; await big(o.turned.id, 'ok', '持ち味になった！', T.CARD[o.turned.id].done.up, what('「' + h.good.n + '」', h.good.t + '。もう、くせとは呼ばせない')); } if (o.habit) await habit(o.habit.id, o.habit.k);
    if (o.ace && C.by(s, o.ace)) await say(bg, o.ace, [(o.good ? '@smile' : '@sad') + P[o.ace][o.good ? 'win' : 'lose']]);
    const hero = o.bold.find(b => b.ok && b.id !== o.ace && C.by(s, b.id)); if (hero) await say(bg, hero.id, ['@smile' + P[hero.id].win, '指示は、聞かなかった。それでも、あの動きが順位を上げた。…叱るか、ほめるか、少し迷った。']);
    const out = s.team.find(m => m.out > 1 && !m.hurt); if (out) await say('school', out.id, ['片付けの間、{P}は1人だけ、汚れていない自転車を拭いていた。', '@sad ~「…次は、出られますか」']);
    if (!s.ch && R.RACES[o.id].keep && o.rank <= C.KEEP && s.results.filter(x => R.RACES[x.id].keep && x.rank <= C.KEEP).length === 1) await say('school', 'agent', ['職員室の前で、教頭先生が立ち止まった。', '「…' + o.rank + '位、ですか。約束は守ります。3月の廃部の話は、なしにしましょう」']);
    if (o.id === 'pref' && o.rank <= 3) await say('school', 'mori', ['「全国です！　監督、わたしたち、全国に行くんです！」', '記録帳の上に、涙が落ちて、字がにじんだ。']);
  }

  /* ---------- 札1枚ぶん ---------- 月の初めなら個人練習を決める → 札で進む → 半月の終わりなら大会か出来事 */
  async function turn() {
    if (!s.set) {
      for (const x of C.seniors(s)) await career(x);
      if (s.t === C.SCOUT && s.sent !== s.y) await scouting();
      const fund = C.funds(s); if (fund) { const l = await input(() => shop(fund)); if (l.length !== fund || new Set(l).size !== fund || l.some(k => !C.sale(s).includes(k))) must([], 0); C.buy(s, l); }
      C.open(s, rng); if (s.t === 0 && s.y === 1) for (const [bg, who, lines] of T.INTRO) await say(bg, who, lines);
      if (s.skip) C.assign(s, C.same(s), s.power);
      else { const v = await plan(); if (!C.POWER[v[2]]) must([], 0); s.pair = v[3] || null; C.assign(s, v[1], v[2]); if (v[0] === 'skip') { s.skip = 1; s.sum = []; s.from = {}; s.star = null; } } // skip=次の大会まで、札もおまかせ
    }
    C.deal(s, rng); const n = s.skip ? C.autoCard(s) : await input(choose); must(s.hand, n % 10); C.play(s, n); const t = C.run(s, rng); pan = !s.skip; const id = C.due(s) && C.raceAt(s.t, s), hurt = t.star?.type === 'hurt'; let days = 0;
    if (s.sum) { s.sum.push(...t.up); for (const k in t.aim) { const a = t.aim[k], o = s.from[k]; if (o && o[0] === a[0]) a[1] = o[1]; s.from[k] = a; } if (t.home) s.from.home = 1; if (t.star && !(s.star?.p > t.star.p)) s.star = t.star; if (id || hurt) { days = 1; t.up = s.sum; t.star = s.star; t.home = s.from.home; s.sum = null; } } // 続けて進めている間は、大会の前（かけがの時）にまとめて見せる
    if (!s.sum) await trained(t, days);
    if (t.found.length) await say(season(C.month(s.t)), t.found[0].id, [stamp(undefined, '記録帳を見ていて、気づいた。' + t.found.map(f => call(f.id) + 'は「' + C.BASE[f.b] + '」').join('、') + 'の伸びが、ほかの人よりずっと速い。素質がある。')]);
    if (t.habit) await habit(t.habit, 'hide'); if (hurt) s.skip = 0; const met = s.day.d === 'drill' || s.skip ? null : C.stopOf(s, rng); if (met) await stop(met); if (s.day.d === 'drill' || s.day.pro) await drilling(s.day.pro, s.day.who); await care(); pan = false;
    if (!C.due(s)) return;
    if (id) { s.skip = 0; await runRace(id); } else { if (C.campAt(s)) await camping(); const e = C.eventOf(s, rng); if (e) await event(e); }
    if (s.t === 9) { const o3 = s.team.filter(m => m.grade > 2)[0]; if (C.by(s, 'ace')) await say('pass', 'ace', T.RETIRE); else if (s.y > 1 && o3) await say('pass', o3.id, T.RETIRE2); await legacy(); C.retire(s); }
    C.next(s); if (s.t < 24) await calling();
  }
  /* 月の途中で、休ませるかを聞かれる。続けて進めている間は、休ませる */
  async function care() {
    const c = C.worry(s, rng); if (!c) return; if (s.skip) return C.sitOut(s, c.id);
    const bg = season(C.month(s.t)), last = c.n > 1, o = await say(bg, c.id, ['「' + T.CARD[c.id][c.type] + '」', c.type === 'hurt' ? (last ? 'まだ、走り方がおかしい。このまま続ければ、けがをする。' : '走り方が、いつもと違う。どこかを痛めかけている。') : last ? 'ずっと元気がない。このままだと、辞めると言いだすかもしれない。' : '元気がない。'], [{ t: '今月は、休ませる', rest: 1 }, { t: 'このまま続けさせる' }]);
    if (o.rest) { C.sitOut(s, c.id); return say(bg, c.id, [T.CARD[c.id].done.care]); }
    if (C.tend(s, c.id, false).hurt) await big(c.id, 'hurt', call(c.id) + 'がけがをした…', T.CARD[c.id].done.hurt, what('1か月、練習も大会も休む', '見逃したのは、2回目だった'));
  }
  /* 10月：引退した3年生が、進路の話に来る */
  async function career(x) {
    const l = C.careers(s, x, rng), o = await say('autumn', x.id, ['夏に引退した{P}が、部室の前で待っていた。進路の話だ。', T.JOB[x.wish].want, '「監督は、どう思いますか」'], l.map(k => ({ t: '「' + T.JOB[k].n + '」をすすめる' + (k === x.wish ? '（本人の希望）' : ''), k, up: '来年から、道で会うと：' + T.JOB[k].t[0] + (k === x.wish ? '。1年早く一人前になる' : '') }))); C.hire(s, x, o.k);
    if (!replay()) Snd.se('good'); await say('autumn', x.id, ['@smile' + (o.k === x.wish ? '「…はい。監督に、そう言ってほしかったんです」' : '{P}は、しばらく窓の外を見て、うなずいた。「…考えてなかった。でも、やってみたいです」'), stamp(undefined, call(x.id) + 'は、春から「' + T.JOB[o.k].n + '」になる。')]);
  }
  /* 夏と冬の合宿。3日とも、練習と組む2人の札を1枚ずつ選ぶ */
  async function camping() {
    const D = T.CAMP[C.campAt(s)], picks = [];
    /* 選んだ札で、最後に何が付きそうか */
    const see = k => {
      if (k === 'rest') return '全員の体力と気持ちが戻る。コツと仲には、つながらない'; const e = C.campEnd(s, [...picks, k]), n = id => call(id), kn = x => 'コツ「' + K.KNACK[x].n + '」'; if (e.k) return e.ids.length ? e.ids.map(n).join('と') + 'が、' + kn(e.k) + 'を覚える' + (picks.length < 2 ? '。明日も重ねれば、もう1人' : '') : kn(e.k) + 'は、もう覚える人がいない';
      if (e.all) return '3日とも違う練習。全員の仲が深まる'; if (picks.length > 1) return '力は伸びるが、コツは付かない'; const f = C.campEnd(s, [...picks, k, k]); return f.ids.length ? '明日も「' + C.AB[k] + '」なら、' + n(f.ids[0]) + 'が' + kn(f.k) + 'を覚える。3日とも変えれば、全員の仲が深まる' : '3日とも変えれば、全員の仲が深まる';
    };
    while (picks.length < 3) {
      const l = C.campHand(s, picks, rng), c = must(l, await input(() => new Promise(res => {
        let on = -1; const hd = el('div', 'sh1 low'), days = el('div', 'nights'), w = el('p', 'word'), g = el('div', 'tools camp'), go = button('', 'go push', () => res(on)), hp = 100 - s.team.reduce((a, m) => a + C.shown(m), 0) / s.team.length;
        hd.style.backgroundImage = `linear-gradient(#0000 30%,#0009),url(bg_${D.bg}.jpg)`; hd.append(el('small', '', D.name + '　3日のうち' + (picks.length + 1) + '日目'), el('b', '', '今日は、何をする？'));
        [0, 1, 2].forEach(i => { const k = picks[i]; days.append(el('span', k ? 'ok' : i === picks.length ? 'on' : '', (i + 1) + '日目　' + (k ? SHORT[k] : i === picks.length ? '今日' : '—'))); });
        const draw = () => {
          g.replaceChildren(...l.map((c, i) => { const b = button('', on === i ? 'sel' : '', () => { on = i; draw(); }), two = el('div', 'duo'), rest = c.k === 'rest'; two.append(...c.two.map(id => face(id))); b.append(el('b', '', rest ? (D.bg === 'camp' ? '川で遊ぶ' : '雪合戦') : menuName(c.k)), two, el('small', '', c.two.length ? c.two.map(call).join('と') : ''), el('em', '', rest ? '体力が戻る' : Object.keys(C.MENU[c.k].w).filter(x => C.MENU[c.k].w[x] > .2).map(x => C.BASE[x]).join('・'))); b.setAttribute('aria-pressed', on === i); return b; }));
          w.replaceChildren(face('mori'), el('span', '', on < 0 ? (picks.length ? '「組んだ2人は、仲が深まります。同じ練習を重ねるか、変えるか。…どうします？」' : '「' + D.hi + 'そうです。練習と、組む2人を選んでください」') : see(l[on].k))); go.textContent = on < 0 ? '札を選んでください' : 'これにする'; go.disabled = on < 0;
        };
        draw(); $('shop').replaceChildren(hd, days, bars(el('div', 'bars'), [['みんなの体力', hp, hp < 35 ? 'x' : hp < 55 ? 'w' : '']]), w, g, go); show('shop');
      })));
      C.campDay(s, c); picks.push(c.k); if (c.two[1]) await say(D.bg, null, [D[c.k].replaceAll('{a}', call(c.two[0])).replaceAll('{b}', call(c.two[1]))]);
    }
    const e = C.campOver(s, picks); for (const id of e.ids) await learned(id, e.k); if (e.all) await say(D.bg, 'mori', ['帰りの車は、行きよりずっとうるさかった。', stamp(undefined, '3日で、全員の仲が深まった。')]);
  }
  /* 3月：裏の峠の記録板。どの夏の5人に挑むかと、だれがどの区間を走るかを決める */
  async function records() {
    if (!s.hall.length || !s.team.length) return; const bg = 'url(bg_pass.jpg)', head = (a, b) => { const h = el('div', 'sh1 low'); h.style.backgroundImage = 'linear-gradient(#0000 30%,#0009),' + bg; h.append(el('small', '', a), el('b', '', b)); return h; }, who = (id, v) => { const d = el('div', 'hw1'); if (id) d.append(face(id)); const t = el('span', '', id ? call(id) : 'いない'); if (id) t.append(letter(v)); d.append(t); return d; }, tier = o => o >= .65 ? '有利' : o > .4 ? '五分' : '不利';
    if (s.y === 1) await say('pass', 'mori', ['春の大会が終わった。裏の峠の入り口に、森下が板を立てている。', '「記録板です。夏に走った5人の速さを、ここに残します」', '「毎年、3月に挑むんです。…前の自分たちに、勝てるかどうか」']);
    const v = await input(() => new Promise(res => {
      const pick = () => { const g = el('div', 'gens'); [...s.hall].reverse().forEach(h => g.append(gen(h, () => set(h)))); $('shop').replaceChildren(head('3月　裏の峠の記録板', 'どの夏に挑む？'), g, button('今年は、挑まない', 'sub2', () => res(0))); show('shop'); };
      const set = h => {
        const X = C.holders(h), line = X.map((_, i) => s.team[i]?.id || null); let on = 0; const box = el('div', 'hill5'), b2 = el('div', 'pickd'), n = el('p', 'soft'), sub = el('div', 'fin2');
        const draw = () => {
          box.replaceChildren(...X.map((x, i) => { const o = C.beatOdds(s, x, line[i]), b = button('', on === i ? 'sel' : '', () => { on = i; draw(); }), m = line[i] && C.by(s, line[i]); b.append(el('b', '', C.AB[x.k]), who(line[i], m && C.ab(m, x.k)), el('i', o >= .65 ? 'hi' : o > .4 ? 'mid' : '', tier(o)), who(x.id, x.v)); b.setAttribute('aria-pressed', on === i); return b; }));
          b2.replaceChildren(...s.team.map(m => { const at = line.indexOf(m.id), b = button('', '', () => { if (at >= 0) line[at] = line[on]; line[on] = m.id; on = (on + 1) % 5; draw(); }); b.setAttribute('aria-pressed', at === on); b.append(gr(m, 1), face(m.id), el('b', '', call(m.id)), letter(C.ab(m, X[on].k)), el('small', '', at < 0 ? '控え' : C.AB[X[at].k])); return b; })); n.textContent = '「' + C.AB[X[on].k] + '」を走る人を選ぶ（文字は、その強さ）';
        };
        sub.append(button('すすめの並び', 'sub2', () => { C.hillPlan(s, h).forEach((id, i) => { line[i] = id; }); draw(); }), button('選びなおす', 'sub2', pick)); draw(); const hd = el('div', 'vs5'); hd.append(el('b', '', 'いまの部'), el('b', '', h.y + '年目の夏')); $('shop').replaceChildren(head('5つの区間で、3つ勝てば越える', h.y + '年目の5人'), hd, box, n, b2, sub, button('走る', 'go push', () => res([h.y, [...line]]))); show('shop');
      }; pick();
    }));
    if (!v) return; const h = must(s.hall.filter(h => h.y === v[0]), 0), had = h.beat; if (!Array.isArray(v[1]) || v[1].length !== 5 || v[1].some(id => id && !C.by(s, id))) must([], 0); const o = C.hillRun(s, h, v[1], rng); if (replay()) return;
    await new Promise(res => {
      const box = el('div', 'hill5 end'); o.l.forEach((x, i) => { const d = el('div', x.ok ? 'ok' : 'ng'); d.style.animationDelay = .25 + i * .45 + 's'; d.append(el('b', '', C.AB[x.k]), who(x.by, x.by && C.by(s, x.by) && C.ab(C.by(s, x.by), x.k)), el('i', x.ok ? 'hi' : '', x.ok ? '勝ち' : '負け'), who(x.id, x.v)); box.append(d); });
      const c = card(o.won ? h.y + '年目の夏を、越えた！' : 'あの夏には、届かなかった', el('p', '', o.won ? '森下が、板の横に小さな丸をつけた。' + (had ? '' : '学校の評判が上がった。') : '板の前で、だれも帰ろうとしない。'), el('p', 'soft', '走った人は、その区間の力が少し伸びた')); c.classList.add('late');
      $('shop').replaceChildren(head(h.y + '年目の夏の5人に', o.n + '勝' + (5 - o.n) + '敗'), box, c, button('次へ', 'go push', res)); show('shop'); Snd.se(o.won ? 'good' : 'bad');
    });
  }
  /* 記録板の1行。fn があれば押せる */
  function gen(h, fn) { const d = fn ? button('', '', fn) : el('div'), t = el('span', '', h.y + '年目の夏'), f = el('div', 'five'); t.append(letter(C.power5(h))); if (h.beat) t.append(el('em', '', h.beat + '年目に越えた')); h.five.forEach(x => f.append(face(x.id))); d.className = 'gen'; d.append(t, f); return d; }
  /* 夏の引退：3年生の技を、後輩1人に託す */
  async function legacy() {
    const had = []; for (const { id } of s.team.filter(m => m.grade > 2)) {
      const g = P[id].trait, to = s.team.filter(m => m.grade < 3 && !had.includes(m.id) && !m.heir); if (!to.length) return;
      const o = await say('pass', id, [...T.LEGACY[id], '技「' + g.name + '」を、だれに託す？　' + g.text + '。'], to.map(m => ({ t: call(m.id) + '（' + m.grade + '年）', id: m.id, up: '登り ' + grade(C.ab(m, 'climb')) + '　平地 ' + grade(C.ab(m, 'flat')) + '　粘り ' + grade(C.ab(m, 'stam')) }))); had.push(o.id); C.inherit(s, id, o.id);
      if (!replay()) Snd.se('good'); await say('pass', o.id, [stamp(undefined, T.HEIR[o.id].replace('{o}', call(id))), stamp(undefined, call(o.id) + 'は、技「' + g.name + '」を受け継いだ。')]);
    }
  }
  /* 卒業の日：3年生が、後輩1人ずつに物を渡す */
  async function graduation() {
    const l = C.grads(s), had = []; if (!l.length) return say('school', 'mori', T.NOGRAD);
    for (const id of l) {
      const G = T.GRAD[id], x = s.left.find(x => x.id === id), own = x.job === T.WISH[id] && T.CUT[id], to = s.team.filter(m => !had.includes(m.id)), lines = ((s.talk[id] || 0) >= T.TALK[id].steps.length ? G.deep : G.plain).filter((_, i) => own || i !== T.CUT[id]); if (!own && x.job) lines.splice(1, 0, '春からは、「' + T.JOB[x.job].n + '」。{P}は、もう何度も自分に言い聞かせたらしい。'); // 決めた道に合わない言葉は出さない
      if (!to.length) { await say('spring', id, lines); continue; }
      const o = await say('spring', id, [...lines, '「' + G.item + '」を、だれに渡す？　' + Object.keys(G.x).map(k => C.BASE[k]).join('と') + 'が、少し伸びる。'], to.map(m => ({ t: call(m.id) + '（' + m.grade + '年）', id: m.id, up: Object.keys(G.x).map(k => C.BASE[k] + ' ' + Math.round(m.base[k])).join('　') }))), b = copy(); had.push(o.id); C.give(s, id, o.id);
      if (!replay()) Snd.se('good'); await say('spring', o.id, [stamp(undefined, T.GIVEN[o.id].replace('{o}', call(id)).replace('{i}', G.item)), change(b)].filter(Boolean));
    }
  }
  /* 1年の写真。話を最後まで聞いた子は、写り方が変わる */
  function photo() {
    return input(() => new Promise(res => {
      const all = [...C.grads(s), ...s.team.map(m => m.id)], heard = id => (s.talk[id] || 0) >= T.TALK[id].steps.length, big = 'kusunoki', ids = all.filter(id => id !== big), back = ids.length > 3 ? ids.splice(0, Math.ceil(ids.length / 2)) : [], pic = el('div', 'print'), says = all.filter(heard);
      if (all.includes(big) && heard(big)) ids.splice(ids.length >> 1, 0, big); // まん中に立つ
      const row = (l, c) => { const d = el('div', 'row ' + c); l.forEach(id => d.append(img(CUT(id)))); return d; }; pic.append(row(back, 'b'), row(ids, 'f'));
      const cap = el('p', 'cap', s.name + '監督　' + s.y + '年目の春'); cap.append(el('small', '', all.includes(big) && !heard(big) ? 'シャッターは、楠が押した。「おれ、撮るほうなんで」' : 'シャッターは、監督が押した'));
      $('photo').replaceChildren(el('div', 'frame'), el('div', 'says'), button('次へ', 'go push', () => res(0))); $('photo').children[0].append(pic, cap); if (says.length) $('photo').children[1].append(el('b', '', '写真のうらの寄せ書き')); says.forEach(id => { const p = el('p', '', T.TALK[id].photo); p.append(el('small', '', '　' + call(id))); $('photo').children[1].append(p); }); show('photo'); Snd.se('good');
    }));
  }
  async function finale() {
    const n = Math.min(...s.results.filter(o => R.RACES[o.id].keep).map(o => o.rank)); if (!replay()) Snd.bgm('result'); s.t = 23;
    await records(); await graduation(); await photo();
    const was = C.goalOf(s).goal, end = C.close(s), next = C.goalOf(s).goal, put = t => t.replace('{g}', was).replace('{h}', next);
    if (end.top) for (const [bg, who, lines] of T.CLOSE.top) await say(bg, who, lines); if (s.y === 1) for (const [bg, who, lines] of T.END[end.ok ? 'keep' : 'lose']) await say(bg, who, lines.map(t => fill(t, who, n))); else if (!end.top) for (const [bg, who, lines] of T.CLOSE[end.ok ? 'ok' : 'ng']) await say(bg, who, lines.map(put));
    await input(() => new Promise(res => {
      const g = el('div', 'folk'); s.team.forEach(m => { const b = el('button'); b.append(img(CUT(m.id)), el('span', '', call(m.id) + '　総合 ' + grade(C.overall(m)))); b.disabled = true; g.append(b); });
      const top = el('div', 'top'), big = el('p', 'big', n); big.append(el('small', '', '位（県の最高）')); top.append(img('cut_mori.webp', 'me'), el('h2', '', s.y + '年目が終わった'), big);
      $('result').replaceChildren(top, card(end.top ? '日本一！' : end.ch ? (end.ok ? '目標に届いた！' : '目標には、届かなかった') : end.ok ? '自転車部は、来年も続く' : 'あと1年だけ、待ってもらえることになった', el('p', '', '来年の目標は「' + next + '」。'), el('p', 'soft', '評判は、春に少し下がる。新しい年の走りで、取り返す。')), nums([['評判', C.TIER[C.tier(s)][1].replace('の学校', '')], ['全国', end.nat ? end.nat + '位' : '届かず'], ['残った部員', s.team.length + '人']]), card('今年の大会', calendar()), g, card('この1年', story()), button((s.y + 1) + '年目へ', 'go push', () => res(0))); show('result');
    }));
    if (s.y === 1 && !replay()) meta.n++; const y = C.nextYear(s, rng); if (!replay()) Snd.bgm('month'); await april(y);
  }

  /* ---------- 新入生 ---------- */
  /* 12月：走りを見てきた中学生5人から選び、だれと誘いに行くかを決める。顔は、まだ見えない（走る姿の影だけ） */
  async function scouting() {
    const l = C.scouts(s, rng), n = C.calls(s), nx = C.course(s, 'pref', s.plan);
    const v = await input(() => new Promise(res => {
      const on = [], best = c => s.team.reduce((a, m) => C.comes(s, c, m) > C.comes(s, c, a) ? m : a).id, hd = el('div', 'sh1 snow'), w = el('p', 'word'), g = el('div', 'kids'), go = button('', 'go push', () => res(on.map(x => [...x])));
      const draw = () => {
        const top = $('scout').scrollTop; g.replaceChildren(...l.map((c, i) => {
          const x = on.find(x => x[0] === i), d = el('div', 'kid' + (x ? ' sel' : '')), b = button('', '', () => { if (x) on.splice(on.indexOf(x), 1); else { if (on.length >= n) on.shift(); on.push([i, best(c)]); } draw(); }), t = el('div'), h = C.hope(C.comes(s, c, C.by(s, x ? x[1] : best(c)))), pic = el('div', 'shade'); pic.append(img('cut_' + c.face + '.webp'));
          t.append(el('b', '', c.epi), el('small', '', c.town), el('span', '', '「' + T.TYPE[c.type].see[c.q] + '」'), el('em', '', C.AIM[c.type].name + ' ' + '△○◎'[c.q]), el('em', '', '性格 ？')); b.append(pic, t, el('i', h === '来そう' ? 'hi' : h === '五分五分' ? 'mid' : '', h)); b.setAttribute('aria-pressed', !!x); d.append(b);
          if (x) { const r = el('div', 'by'); r.append(el('small', '', 'だれと誘いに行く？　同じ走りの先輩だと、話が合う')); s.team.forEach(m => { const f = button('', m.id === x[1] ? 'on' : '', () => { x[1] = m.id; draw(); }); f.append(face(m.id), el('span', '', call(m.id)), el('small', '', C.AIM[m.aim].name)); f.setAttribute('aria-pressed', m.id === x[1]); r.append(f); }); d.append(r); }
          return d;
        })); go.textContent = on.length ? on.length + '人に声をかける' : '声をかける人を選ぶ'; go.disabled = !on.length; $('scout').scrollTop = top;
      };
      hd.append(el('small', '', '12月　来年の春に向けて'), el('b', '', '中学生に会いに行く')); w.append(face('mori'), el('span', '', '「声をかけられるのは' + n + '人まで。来年の県予選は「' + nx.at + '」（' + nx.tag + '）。' + nx.course + 'の強い子が、ほしいです」')); draw(); const ft = el('div', 'ft2'); ft.append(go); $('scout').replaceChildren(hd, w, g, ft); show('scout');
    }));
    if (!Array.isArray(v) || !v.length || v.length > n || v.some(([i, id]) => !l[i] || !C.by(s, id))) must([], 0);
    for (const c of C.invite(s, v, rng)) { const h = C.hope(c.p), N = T.NATURE[c.nat]; await say('winter', null, [call(c.by) + 'と、' + c.town + 'へ行った。' + c.call + 'は、1人で走っていた。', N.meet, h === '来そう' ? '別れぎわ、' + c.call + 'はもう1度、こちらを振り返った。' : h === '五分五分' ? c.call + 'は、少し考えさせてほしい、と言った。' : '強い学校からも、声がかかっているらしい。']); }
  }
  /* 4月：だれが来たか */
  async function april(y) {
    const W = C.course(s, 'pref'), at = t => t.replaceAll('{n}', s.y), F = id => s.folk[id]; for (const [bg, who, lines] of T.NEXT) await say(bg, who, lines.map(at)); if (s.y === 4) await say('spring', 'mori', ['「北稜に、桐生さんの弟が入ったそうです。…お兄さんより速い、って」']);
    for (const id of y.came) await say('spring', id, [F(id).town + 'の' + call(id) + 'が、約束どおり来てくれた！', ...P[id].hi]); for (const o of y.not) await say('school', 'mori', [T.NOTCAME.replace('{o}', o)]);
    for (const id of y.own) await say('spring', id, [(y.not.length || y.came.length ? '声をかけていない子も、' : '') + '自分から入ってきた。' + F(id).town + 'の子だ。', ...P[id].hi]);
    await say('spring', 'mori', ['「部員は、' + s.team.length + '人になりました。主将は、' + call(s.capt) + 'さんです」', '「今年の目標は、“' + C.goalOf(s).goal + '”。…ほかの学校も、強くなってきます。行きましょう、監督」', '「今年の県予選は、「' + W.at + '」。' + { climb: '最後まで登り', sprint: '直線の勝負', flat: '風との勝負' }[W.end] + 'です」']); if (!replay()) await tour();
  }

  /* ---------- 題名から ---------- */
  function title(saved) {
    return new Promise(res => {
      show('title'); const fresh = button(saved ? 'はじめから' : meta.n ? 'もう1度、はじめから' : 'はじめる', saved ? 'sub2' : 'go', () => { if (!saved || fresh.dataset.ok) return res(false); fresh.dataset.ok = 1; fresh.textContent = 'いまの記録を消して、はじめから始める'; });
      $('start').replaceChildren(...(saved ? [button('続きから（' + saved.s.name + '監督・' + saved.s.y + '年目 ' + when(Math.min(23, saved.s.t)) + '）', 'go', () => res(true))] : []), fresh, sounds()); Snd.bgm('month');
    });
  }
  (async () => {
    setTimeout(() => window.Scene3D.make($('gl'), $('fx')).then(x => { scene = x; }, e => console.error(e)), 60); // 題名を先に出してから3Dを用意する
    window.Way.start(sight);
    window.touge = { get s() { return s; }, get scene() { return scene; }, get race() { return race; }, get r() { return r; } }; // 点検用
    let saved = null; try { saved = JSON.parse(await readSave() || 'null'); if (saved && saved.meta) Object.assign(meta, { bgm: saved.meta.bgm ?? 1, se: saved.meta.se ?? 1, n: saved.v >= 7 ? saved.meta.n : 0, fast: saved.meta.fast, saw: saved.meta.saw }); if (saved && (saved.v !== VER || !saved.s?.spec)) saved = null; } catch (e) { console.error(e); saved = null; } // 版が違えば、設定だけ引き継ぐ
    Snd.set(meta);
    for (;;) {
      if (await title(saved)) { s = C.load(saved.s); seed = saved.seed; base = { seed, s: JSON.stringify(s) }; picks = saved.picks; at = 0; }
      else { const [name, spec] = await setup(); seed = 1 + Math.floor(Math.random() * 2147483645); s = C.newGame(name, spec, rng); checkpoint(); }
      saved = null;
      for (;;) {
        try { if (s.t < 24) await turn(); else await finale(); }
        catch (e) { // 保存した選択をたどれなかったときだけ、札を使う前からやり直す
          console.error(e); if (!picks.length) throw e;
          s = C.load(JSON.parse(base.s)); seed = base.seed; race = r = null; picks = []; at = 0; keep(); continue;
        }
        checkpoint();
      }
    }
  })();
})();
