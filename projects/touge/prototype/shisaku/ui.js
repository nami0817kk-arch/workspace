// 監督編の画面と進行。決まり（数字）は core.js、文章は story.js・races.js、3D は scene.js、音は sound.js
// 途中保存：札を使う前の状態と乱数の種、そのあと選んだものの列を残す。開き直すと、選んだ列を表示なしで流して同じ場面まで進める。
(function () {
  'use strict';
  const C = window.Core, T = window.Story, R = window.Races, $ = i => document.getElementById(i), P = T.PEOPLE, K = C.K, Snd = window.Sound;
  let s = null, scene = null, wake = null, race = null, r = null;

  /* ---------- 乱数と途中保存 ---------- */
  const VER = 41; let seed = 1, picks = [], at = 0, base = '', meta = { n: 0, bgm: 1, se: 1 }; // meta は学校をまたいで残る（終えた回数・音）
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
  let home = 'month'; const OVER = ['story', 'train', 'call']; // home=1つ目のタブが開く画面（月の初めは練習、札を選ぶ間は日程） OVER=画面を替えず、日程の画面の上に重ねるもの
  function show(id) {
    const over = OVER.includes(id); if (over) paint(); if ($(over ? 'days' : id).hidden) { const w = $('wipe'); w.className = ''; void w.offsetWidth; w.className = 'on'; } // 画面が替わる時だけ、斜めの線が走る
    document.querySelectorAll('.scr').forEach(e => { e.hidden = e.id !== id && !(over && e.id === 'days'); }); $(id).scrollTop = 0;
    if (id !== 'race' && scene) scene.stop(); $('nav').hidden = !TABS[id] && !(id === 'days' && home === 'days'); [...$('nav').children].forEach(b => { const m = b.dataset.t === 'month'; b.setAttribute('aria-current', m ? id === home : b.dataset.t === id); if (m) b.textContent = home === 'days' ? '日程' : '練習'; });
  }
  /* 待つ。レース中は画面のタップで早められる */
  const quick = ms => race && meta.fast ? ms * .6 : ms; // 大会の速さ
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
  const A = id => s?.folk?.[id]?.face || id; // 絵の名前。2年目からの人は、顔の番号（n1〜n24）
  const face = k => img(A(k) + '.jpg', 'fc');
  const rider = (k, pose = 'ride') => { const d = el('div', 'ride'); d.append(img(pose + '_' + A(k) + '.webp')); return d; }; // こぐ絵。up=立ちこぎ low=伏せる
  const grade = v => 'GFEDCBAS'[C.clamp(Math.floor(v / 10) - 2, 0, 7)], letter = v => { const g = grade(v); return el('b', 'g g' + g, g); }; // 30でF、10ごとに1つ上がり、90からS
  const mark = v => { const d = el('span', 'mk'); d.append(letter(v), el('u', '', Math.floor(v))); return d; }; // 文字と数字
  const CUT = k => 'cut_' + A(k) + '.webp', call = id => P[id].call, chip = (t, c) => el('span', 'chip ' + (c || ''), t), nums = rows => { const d = el('div', 'nums'); rows.forEach(([n, v]) => { const c = el('div', 'card'); c.append(el('b', '', v), n); d.append(c); }); return d; };
  /* 学年の小さな札。o=顔の左上に重ねる */
  const gr = (m, o) => el('u', 'gr' + (o ? ' o' : ''), m.grade + '年'), cut = (id, m) => CUT(MOOD.has(A(id) + '_' + m) ? A(id) + '_' + m : id);
  /* 文の {…} を置きかえる。who は {P}、n は {n} */
  const fill = (t, who, n) => t.replace(/\{(me|S|P|E|B|R|n)\}/g, (_, k) => k === 'me' ? s.name : k === 'S' ? C.SPEC[s.spec].name : k === 'n' ? n : k === 'P' ? call(who) : k === 'E' ? (r.line.ace ? call(r.line.ace) : 'エース') : k === 'B' ? (r.line.brk ? call(r.line.brk) : '逃げ役') : race.foe.call);
  const when = t => C.month(t) + '月 ' + (t % 2 ? '後半' : '前半'), season = m => m === 4 ? 'spring' : m === 7 ? 'camp' : m >= 9 && m <= 11 ? 'autumn' : m === 12 || m <= 3 ? 'winter' : 'pass', raceSeason = () => C.month(s.t) === 3 ? 'spring' : season(C.month(s.t)), scape = () => `url(bg_${raceSeason()}.jpg)`;
  const tireWord = m => m.hurt ? 'けが　あと' + m.hurt * 3 + '日' : C.shown(m) > 65 ? 'くたくた' : C.shown(m) > 45 ? '疲れ気味' : C.shown(m) > 25 ? 'ふつう' : '元気';
  const moodWord = m => m.mood >= 75 ? '絶好調' : m.mood >= 55 ? '前向き' : m.mood >= 38 ? 'ふつう' : m.mood >= 22 ? '元気がない' : '辞めそう';

  /* ---------- 会話 ---------- */
  /* lines は文字か、部品（change・stamp が返すもの） */
  const MARKS = /^(?:@(\w+) ?)?([~!]?)([\s\S]*)$/, MOOD = new Set(['ace', 'iguchi', 'hayase', 'togawa', 'kusunoki', 'asahina', 'kijima', 'ashida', ...T.FACES].flatMap(k => ['smile', 'sad', 'fire'].map(m => k + '_' + m)).concat('mori_sad')); let stopAt = null; // MOOD=絵のある表情
  async function say(bg, who, lines, opts, name) {
    if (replay()) return opts ? must(opts, await input()) : undefined;
    show('story'); $('days').querySelector('.field').style.setProperty('--bg', `url(bg_${bg}.jpg)`); $('opts').replaceChildren(); $('when').hidden = stopAt == null; if (stopAt != null) $('when').replaceChildren(icon(stopAt), C.DAY[stopAt].name === 'ふつう' ? 'いつもの日' : (C.DAY[stopAt].name + 'の日').replace('前の日', '前').replace('来るの日', '来た日'));
    $('who').hidden = !who; const f = $('face'), foe = who === 'rival' ? R.ACES.kiryu : who?.pic && who, mine = foe ? foe.pic : who ? CUT(who) : '', look = (src, turn) => { const pic = src ? `url(${src})` : 'none'; if (f.dataset.k === pic) return; f.dataset.k = pic; f.style.backgroundImage = pic; f.style.animation = 'none'; void f.offsetWidth; f.style.animation = turn ? 'kawaru .18s ease-out' : ''; }; look(mine);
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
      if (o.get) { const k = T.TALK[who].get[o.get], m = C.by(s, who), g = K.TRAIT[C.owns(m, k) && C.aimOf(m, k) || k], d = el('div', 'm'); d.append(el('span', '', g.t), el('b', 'odd hi', '特性　' + g.n)); b.append(d); }
      $('opts').append(b);
    }))));
  }
  const copy = () => ({ team: Object.fromEntries(s.team.map(m => [m.id, { trust: m.trust, mood: m.mood, fatigue: m.fatigue, base: { ...m.base } }])), bond: { ...s.bond } });
  /* 出来事で動いたもの。4人以上が同じ向きに動いたら「みんな」にまとめる */
  function change(b) {
    const out = el('div', 'chips'), put = (n, up, c) => { const e = chip(n + (up ? ' ↑' : ' ↓'), up ? c : 'down'); e.style.animationDelay = out.childElementCount * .09 + 's'; out.append(e); };
    const each = (get, n, c, flip) => { const l = s.team.filter(m => b.team[m.id]).map(m => [m.id, get(m) - get(b.team[m.id])]).filter(x => Math.abs(x[1]) >= .3); for (const up of [true, false]) { const g = l.filter(x => x[1] > 0 === up); if (g.length > 3) put('みんなの' + n, flip ? !up : up, c); else g.forEach(x => put(call(x[0]) + 'の' + n, flip ? !up : up, c)); } };
    each(m => m.trust, '信頼', 'head_'); each(m => m.mood, '気持ち', 'bond'); each(m => m.fatigue, '体力', 'hp', true);
    for (const k in C.AB) { const l = s.team.filter(m => b.team[m.id] && m.base[k] - b.team[m.id].base[k] >= .5); if (l.length > 3) put('みんなの' + C.AB[k], true, 'body'); else l.forEach(m => put(call(m.id) + '　' + C.AB[k], true, 'body')); }
    const p = Object.keys(s.bond).filter(k => s.bond[k] - (b.bond[k] ?? 20) >= 1); if (p.length > 3) put('みんなの仲', true, 'leg'); else p.forEach(k => put(k.split('-').map(call).join('と') + 'の仲', true, 'leg'));
    return out.childElementCount ? out : null;
  }
  const stamp = (ok, text) => { const d = el('div'); if (ok !== undefined) d.append(el('b', 'ban' + (ok ? '' : ' x'), ok ? '届いた！' : '届かない…')); d.append(el('span', 'r', text)); return d; };
  const acted = o => o.t ? [/^「[^」]*」$/.test(o.t) ? '監督' + o.t : o.t] : []; // 選ばせない話で、監督がした事
  /* 止まった日の短い話 */
  async function stop(e) {
    stopAt = s.day.d; const b = copy(), bg = e.bg === 'pass' ? season(C.month(s.t)) : e.bg, ask = C.asks(e), o = ask ? await say(bg, e.who, e.lines, e.opts) : C.flow(s, e, rng), v = C.settle(s, e, o);
    const c = change(b); await say(bg, e.who, [...(ask ? [] : [...e.lines, ...acted(o)]), ...(o.r ? [stamp(undefined, fill(o.r, e.who) + (e.talk === undefined ? '' : '（' + call(e.who) + 'の話　' + (e.talk + 1) + '／' + T.TALK[e.who].steps.length + '）'))] : []), ...(c ? [c] : [])]); if (v?.tip) await tipped(v.tip); stopAt = null;
  }
  async function event(e) {
    const b = copy(), quit = e.id.startsWith('quit-'), bg = ['pass', 'spring', 'autumn', 'winter'].includes(e.bg) ? season(C.month(s.t)) : e.bg, ask = C.asks(e), o = ask ? await say(bg, e.who, e.lines, C.choices(s, e)) : C.flow(s, e, rng), v = C.settle(s, e, o), won = ask ? v.ok : undefined;
    if (won !== undefined && !replay()) Snd.se(won ? 'good' : 'bad');
    await say(bg, e.who, [...(ask ? [] : [...e.lines, ...acted(o)]), stamp(won, fill(v.r, e.who)), change(b)].filter(Boolean)); if (quit && !C.by(s, e.who)) await say('school', 'mori', ['@sad 森下が、記録帳のページを、そっと閉じた。「…残りは、' + s.team.length + '人です」']);
  }

  /* ---------- 名前と、得意分野 ---------- */
  function setup() {
    return new Promise(res => {
      for (const k of ['bg_room.jpg', ...Object.keys(T.WISH).map(k => cut(k))]) new Image().src = k; // 次の画面で、部員の絵が遅れないように
      show('setup'); const lab = el('label', '', '監督の名前'), nm = el('input'), box = el('div', 'pick'), aim = el('div', 'sgoal'); aim.append(el('p', '', '6月の県予選で3位以内なら、夏の全国へ。届かなければ、そこで3年生は引退する。'), img('me_calm_p.webp', 'pic')); lab.htmlFor = nm.id = 'nm'; nm.maxLength = 12; nm.placeholder = '青木'; nm.autocomplete = 'off'; let spec = 'climb';
      box.append(...Object.entries(C.SPEC).map(([k, v]) => { const b = button(v.name, '', () => { spec = k; press(box, b); }); b.append(...v.menu.map(x => el('small', '', menuName(x)))); b.setAttribute('aria-pressed', k === spec); return b; }));
      $('setup').replaceChildren(el('h2', '', '母校の監督になる'), aim, lab, nm, el('p', '', '得意分野を1つ選ぶ'), box, el('p', 'soft', '選んだ2つの練習は、部員がいつもより伸びます。「作戦」は、大会の指示も通りやすくなります。'), button('就任する', 'go push', () => { nm.blur(); res([nm.value.trim() || nm.placeholder, spec]); }));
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
    spark: '<path class="w" d="M12 2a7 7 0 0 0-4 12.700V18h8v-3.300A7 7 0 0 0 12 2z"/><path d="M9 21.500h6"/><path class="c" d="m13 5-4 5.500h3L11 14l4-5.500h-3z"/>',
    dare: '<path class="w" d="M1.500 21 9 7l4 6 2.500-4L22.500 21z"/><path class="c" d="M9 7V1.500l6 2.200L9 6z"/>',
    crash: '<path class="c" d="m12 1.500 2.500 6 6-2.500-2.500 6 5 3-6 1.500.500 6-5.500-3.500L6.500 22 7 15.500l-6-1.500 5-3L3.500 5l6 2.500z"/><path d="M12 8.500v4.500M12 16.300v.1"/>',
    fight: '<circle class="w" cx="6.500" cy="9" r="4.500"/><circle class="w" cx="17.500" cy="9" r="4.500"/><path class="c" d="m13 12-3 4.500h3L11.500 21l4.500-6h-3z"/>',
    flu: '<path class="w" d="M10 3a2.500 2.500 0 0 1 5 0v10a5 5 0 1 1-5 0z"/><circle class="c" cx="12.500" cy="17" r="2.500"/><path d="M12.500 15V7"/>',
    race: '<path d="M5 22V2.5"/><path class="w" d="M5 3h16v11H5z"/><path fill="#111" stroke="none" d="M5 3h4v3.700H5zM13 3h4v3.700h-4zM9 6.700h4v3.700H9zM17 6.700h4v3.700h-4zM5 10.400h4V14H5zM13 10.400h4V14h-4z"/>',
    '': '<circle class="w" cx="12" cy="12" r="9.5"/><circle class="c" cx="12" cy="12" r="2.5"/><path d="M12 2.5v7M12 14.5v7M2.5 12h7M14.5 12h7"/>',
  };
  const icon = k => { const e = el('span', 'ico'); e.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true">' + ICON[k] + '</svg>'; return e; }, tint = d => d === 'race' ? ' race' : d === 'drill' || d === 'dare' ? ' gold' : C.DAY[d].good ? ' good' : d ? ' bad' : '';
  const SHORT = { climb: '登り', sprint: 'もがき', flat: '平地', stam: '距離', rec: '流し', tech: '下り', read: '集団', rest: '休み' }, MINI = { climb: '登り', flat: '平地', sprint: 'スプ', stam: 'スタ', rec: '回復', tech: 'テク', read: '読み' }; // 個人練習と、力の短い名前
  /* いまの力から、次の文字まで。pct=棒の長さ soon=もうすぐ上がる */
  const pct = v => v < 30 ? v / .3 : v >= 90 ? 100 : v % 10 * 10, soon = (m, k) => { const v = C.ab(m, k); return v < 90 && !C.full(m, k) && (v < 30 ? 30 - v : 10 - v % 10) <= 3; }, next = v => 'GFEDCBAS'[Math.min(7, 'GFEDCBAS'.indexOf(grade(v)) + 1)];
  const LANE = [['峠', ['climb'], 'up'], ['川沿い', ['flat', 'sprint', 'stam', 'read', 'rec'], ''], ['川沿い', ['flat', 'sprint'], ''], ['遠出', ['stam', 'read', 'rec'], ''], ['下り', ['tech'], 'low']], POSE = { climb: 'up', sprint: 'up', flat: 'low', stam: 'ride', rec: 'ride', tech: 'low', read: 'ride' };
  const isRace = i => i % 3 === 2 && !!C.raceAt(s.t - s.t % 2 + (i > 2 ? 1 : 0), s); let painted = '';
  const pin = (p, box) => { const e = box.querySelector('#me'); if (e) e.style.left = p ? (p - .5) / 6 * 100 + '%' : '5%'; };
  /* 日程の画面。上は今月の6日ぶんの道、中は個人練習ごとに分かれて走る部員、deck=下の段。deck が無い時は、まだ描いていなければ描く */
  function paint(deck) {
    const now = s.t + '-' + s.p, box = $('days'); box.querySelectorAll('.pop').forEach(e => e.remove()); if (!deck && painted === now) return; painted = now;
    const sn = season(C.month(s.t)), road = el('div', 'route'), field = el('div', 'field ' + sn), t0 = s.t - s.t % 2, nx = C.nextRace(s), who = s.capt && C.by(s, s.capt) ? s.capt : s.team[0]?.id, tags = el('div', 'tags');
    const spot = (d, h, i, w) => { const g = isRace(i), e = el('div', 'spot' + (i < s.p ? ' past' : '') + tint(g ? 'race' : d)), ic = el('i', h ? 'hs' : ''); e.dataset.i = i; if (w !== undefined) e.dataset.w = w; ic.append(h ? face(h) : icon(g ? 'race' : d)); e.append(ic, el('span', '', g ? '大会' : h ? call(h) : C.DAY[d].name)); return e; };
    [0, 3].forEach(b => { const u = t0 + (b ? 1 : 0), F = s.fork[u]; if (!s.road[u]) return; if (!F) return road.append(...s.road[u].map((d, i) => spot(d, s.host[u][i], b + i))); const k = el('div', 'fork'); F.forEach((x, w) => { const r = button('', '', () => onWay?.(w)); r.setAttribute('aria-label', WAYN[w]); r.disabled = C.forkAt(s) !== u; r.append(el('em', '', WAYN[w][0]), ...x.d.map((d, i) => spot(d, x.h[i], b + i, w))); k.append(r); }); road.classList.add('split'); road.append(k); });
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
  /* 伸びやすさ。1か月たつまでは、だれにも分からない */
  const known = id => { const m = C.by(s, id); return s.t > 1 && m?.sp ? '伸び' + C.pace(m) : ''; };
  /* 札を1枚選ぶ。下の段は、森下のひと言と手札（評判で4〜6枚）。分かれ道の手前では、行く道も選ぶ */
  function choose() {
    return new Promise(res => {
      let on = -1, way = 0; const box = $('days'), deck = el('div', 'deck'), w = el('p', 'word'), many = s.hand.length > 4, hand = el('div', 'hand h' + s.hand.length), go = button('札を選んでください', 'go', () => step()), pct1 = x => Math.round(x * 100) + '%', plus = x => s.t < 2 ? '＋？' : '＋' + Math.round(x); // 1か月たつまで、だれがどれだけ伸びるかは分からない
      const stopOf = c => { const a = C.land(s, c, way); return isRace(a.to - 1) ? 'race' : a.d; };
      const tip = () => {
        const u = C.forkAt(s); if (u != null && u % 2 === (s.p > 0 ? 1 : 0) && s.hand.some(c => s.fork[C.land(s, c).u])) return '道が分かれます。「山の道」は良い日も悪い日も多く、「川の道」は静かです。上の道を押すと、行くほうを選べます';
        const d = ['spark', 'drill', 'coach', 'camp', 'scout', 'bath', 'gift'].find(d => !(d === 'scout' && s.f.scout) && s.hand.some(c => stopOf(c) === d)), c = s.t && d && s.hand.find(c => stopOf(c) === d), near = s.team.find(m => C.work(m) !== 'rest' && soon(m, C.work(m)));
        return (c ? c.n + '日の札で、「' + C.DAY[d].name + '」に止まれます。' : '札の日数だけ進んで、札の人が大きく伸びます。' + (s.t < 2 ? 'だれがよく伸びるかは、まだ分かりません。' : '')) + (near ? call(near.id) + 'さん、' + C.AB[C.work(near)] + 'がもうすぐ上がります' : c ? '' : '止まった日のことも起きます');
      };
      function draw() {
        const at = on < 0 ? null : C.land(s, s.hand[on], way), u = C.forkAt(s); box.querySelectorAll('.spot').forEach(e => e.classList.toggle('on', !!at && +e.dataset.i === at.to - 1 && (e.dataset.w === undefined || +e.dataset.w === (at.u === u ? way : 0)))); box.querySelectorAll('.fork').forEach(f => [...f.children].forEach((b, i) => b.setAttribute('aria-pressed', !b.disabled && i === way))); w.replaceChildren(face(at?.who || 'mori'));
        if (!at) w.append(el('span', '', tip()));
        else { const c = s.hand[on], k = stopOf(c), z = C.peek(s, c, way), d = el('span'), q = el('span', 'dk' + tint(k), k === 'race' ? '大会の日。必ず止まる' : k === 'spark' ? 'ひらめき：' + C.AB[c.k] + 'が、さらに' + plus(z.big) : k === 'dare' ? '峠の挑戦：成功' + pct1(z.p) + '。できれば、さらに' + plus(z.big) + '。失敗すると、けが' + (z.late ? '（県予選に間に合わない）' : '') : k === 'crash' ? '落車：' + pct1(z.p) + 'で、けが' + (z.late ? '。県予選に間に合わない' : '。1か月半休む') : at.who ? (x => C.jobOf(x).n + 'の' + call(x.id) + '：' + C.jobOf(x).t[C.jobLv(s, x) - 1])(s.left.find(x => x.id === at.who)) : C.DAY[k].name + '：' + T.DAYS[k].text); q.prepend(icon(k)); d.append(el('b', '', call(c.who) + 'の' + C.AB[c.k] + 'が、' + plus(z.up) + (s.t > 1 && VK.includes(c.k) ? '　速さ＋' + C.Q.gainV(c.k, z.up).toFixed(1) + 'km/h' : '') + (known(c.who) ? '（' + known(c.who) + '）' : '')), q); w.append(d); }
        hand.replaceChildren(...s.hand.map((c, i) => { const d = stopOf(c), b = button('', c.k + tint(d), () => { on = i; draw(); }), sm = el('small', '', d === 'race' ? '大会' : C.DAY[d].name), p = el('div', 'cp'); p.append(rider(c.who, POSE[c.k])); const z = C.peek(s, c, way); p.append(el('em', '', d === 'dare' || d === 'crash' ? pct1(z.p) : plus(z.up + z.big))); sm.prepend(icon(d)); b.setAttribute('aria-pressed', on === i); b.append(p, el('b', '', c.n), el('span', '', call(c.who)), el('span', 'k', SHORT[c.k]), sm); return b; }));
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
  const about = c => c.type === 'ask' ? menuName(c.k) + 'がいい' : c.type === 'pair' ? call(c.with) + 'と練習したい' : c.type === 'hurt' ? (c.n > 1 ? '次は、けがをする' : '痛めかけ。休ませたい') : c.n > 1 ? '次は、辞めると言いだす' : '元気がない';
  function hint(nx) {
    if (word) return word; const name = l => l.map(call).slice(0, 3).join('と'), bad = s.cards.filter(c => BADGE.includes(c.type) && !C.answers(s, c, draft)), last = bad.filter(c => c.n > 1), hot = s.team.filter(m => view(m).risk > .03);
    if (last.length) return '「' + name(last.map(c => c.id)) + '、前からです。今月も見逃したら、もう…」';
    if (bad.length) return '「' + name(bad.map(c => c.id)) + (bad[0].type === 'hurt' ? 'の走り方が、変です。休ませませんか？」' : '、元気がないです。休むか、好きな練習を」');
    if (hot.length) return '「' + name(hot.map(m => m.id)) + '、このままだと、どこか痛めそうです」';
    const ask = s.cards.filter(c => !C.answers(s, c, draft)); if (ask.length && places().length > 2) return ask.length > 1 ? ask.map(c => call(c.id) + '：' + about(c)).join('\n') : '「' + call(ask[0].id) + 'さんは、' + about(ask[0]) + 'そうです。押して、聞いてあげてください」';
    if (nx && nx.n < 2) return power === 'low' ? '「今月は大会です。軽めなら、疲れを抜いて走れますね」' : '「今月は大会です。軽めにすると、疲れを抜いて走れます」';
    if (s.hw && !s.hw.done[0] && C.by(s, s.hw.id) && draft[s.hw.id] !== s.hw.ab) return '「宿題は、' + call(s.hw.id) + 'の「' + C.AB[s.hw.ab] + '」を ' + hwUp(s.hw) + ' にすることです。' + menuName(s.hw.ab) + 'は、どうですか？」';
    if (ask.length) return '「何か言いたそうな子がいます。押して、聞いてあげてください」';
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
    if (s.team.length > 8) { const per = Math.ceil(s.team.length / 3), all = [...back, ...rest]; return [all.slice(0, per), all.slice(per, per * 2), all.slice(per * 2)]; } // 9人からは3列
    return [back, rest];
  }
  /* 個人練習の上の半分：選んだ1人と、今月ねらう力。下に並ぶ顔で、ほかの人に替えられる */
  const isHw = (m, k) => s.hw?.id === m.id && s.hw.ab === k && !s.hw.done[0];
  function focus(m) {
    const k = m.hurt ? 'rest' : draft[m.id], box = el('div', 'room focus'), pic = el('div', 'fp'), inf = el('div', 'inf'), row = el('div', 'fr'), h = C.held(s, m, k), t = el('b', 'nm', call(m.id)), state = tireWord(m) + '・' + moodWord(m); pic.style.backgroundImage = `url(${CUT(m.id)})`; t.append(el('small', '', m.grade + '年・' + C.AIM[m.aim].name)); inf.append(t, el('span', 'soft', '今月のねらい'), ...(s.hw?.id === m.id && !s.hw.done[0] ? [el('small', 'y', '宿題：' + C.AB[s.hw.ab] + 'を ' + hwUp(s.hw) + ' に')] : []));
    if (k === 'rest') inf.append(el('b', 'to', m.hurt ? 'けがを治す' : '休む'), el('small', '', state));
    else { const v = C.ab(m, k), d = el('div', 'to'), up = soon(m, k); d.append(C.AB[k], mark(v)); if (v < 90 && !C.full(m, k)) d.append('→', el('b', 'g g' + next(v), next(v))); inf.append(d, bar(pct(v), up ? 'w' : ''), el('small', up ? 'y' : '', up ? 'もうすぐ上がる' : state), C.full(m, k) ? el('small', 'r', 'いまが限界') : el('small', h === 2 ? 'g2' : h > 2 ? 'r' : '', h === 2 ? '2か月目　伸び1.3倍' : h > 2 ? '続けすぎ　伸び0.8倍' : '来月も続けると1.3倍')); }
    inf.append(button('詳しく', 'more', () => person(m)));
    s.team.forEach(o => { const c = C.cardOf(s, o.id), b = button('', '', () => { sel = o.id; drawMonth(); }); b.setAttribute('aria-pressed', o === m); b.setAttribute('aria-label', call(o.id)); b.append(face(o.id)); if (c && !C.answers(s, c, draft)) b.append(el('i', '', '!')); row.append(b); }); box.append(pic, inf, row); return box;
  }
  function room() {
    if (sel) return focus(C.by(s, sel));
    const rows = places(), box = el('div', 'room' + (rows.length > 2 ? ' r3' : ''));
    rows.forEach((l, row) => l.forEach((id, i) => {
      const m = C.by(s, id), c = C.cardOf(s, id), k = draft[id], v = view(m), low = m.hurt || C.shown(m) > 65, x = (i + .5) / l.length * 100, b = button('', 'm' + (row === rows.length - 1 ? ' f' : '') + (low ? ' tired' : m.mood < 35 ? ' down' : '') + (sel ? sel === id ? ' sel' : ' dim' : ''), () => { sel = sel === id ? null : id; drawMonth(); }), tg = el('span', 'tg' + (low || v.risk > .03 ? ' x' : ''), call(id));
      b.style.left = x + '%'; b.style.setProperty('--row', rows.length - 1 - row); b.setAttribute('aria-label', call(id) + '、' + (m.hurt ? tireWord(m) : menuName(k)) + (c ? '、' + about(c) : '')); if (s.capt === id) tg.prepend(el('em', '', '主')); if (inPair(id)) tg.prepend(el('em', 'du', '組'));
      tg.append(gr(m, 1), el('small', '', m.hurt ? 'けが あと' + m.hurt * 3 + '日' : menuName(k)), bar(100 - C.shown(m), low ? 'x' : C.shown(m) > 45 ? 'w' : '')); const h = C.held(s, m, k), up = k !== 'rest' && soon(m, k), bd = m.hurt || k === 'rest' ? '' : up ? next(C.ab(m, k)) + '目前' : isHw(m, k) ? '宿題' : C.full(m, k) ? '限界' : h === 2 ? '2か月目' : h > 2 ? '続けすぎ' : ''; b.append(img(CUT(id)), tg); if (bd) b.append(el('span', 'bd' + (up ? ' y' : h > 2 || C.full(m, k) ? ' r' : ''), bd)); box.append(b);
      /* 9人からは吹き出しが前の列の顔を隠すので、印だけ付ける。言っていることは森下の欄に出る */
      if (c && !sel && rows.length > 2) b.append(el('em', 'mk' + (C.answers(s, c, draft) ? ' ok' : BADGE.includes(c.type) ? ' r' : ''), C.answers(s, c, draft) ? '○' : '！'));
      else if (c && !sel) {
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
    ft.append(el('p', 'word' + (c ? ' c' : ''), c ? call(c.id) + '「' + speak(T.CARD[c.id][c.type], c) + '」　' + (c.id === m.id ? about(c) : '同じ練習で応える') : m.hurt ? 'けがが治るまで、練習はできない。' : P[m.id].text.replace(/^\d年生。/, '')));
    if (!m.hurt) for (const k in C.MENU) {
      const M = C.MENU[k], v = C.outlook(s, m, k, power, mates(m.id, k), !!s.pair?.includes(m.id)), hit = c && C.answers(s, c, { ...draft, [m.id]: k }), who = s.team.filter(x => x.id !== m.id && !x.hurt && draft[x.id] === k), b = button('', hit ? 'w' : '', () => { draft[m.id] = k; if (s.pair?.includes(m.id)) C.together(s, draft, m.id); word = ''; drawMonth(); });
      const nb = el('b', '', M.name), H = C.held(s, m, k); if (k !== 'rest') nb.append(mark(C.ab(m, k))); b.append(nb, el('small', '', k === 'rest' ? '体力が戻る' : Object.keys(M.w).filter(x => M.w[x] > .2).map(x => C.AB[x] + (P[m.id].gift.includes(x) ? '◎' : '')).join('・')), el('small', v.risk > .03 ? 'bad' : '', v.risk > .03 ? '痛めるかも ' + Math.round(v.risk * 100) + '％' : k !== 'rest' && C.full(m, k) ? 'いまが限界' : H === 2 ? '2か月目 1.3倍' : H > 2 ? '続けすぎ 0.8倍' : isHw(m, k) ? '宿題' : who.length && k !== 'rest' ? who.slice(0, 3).map(x => call(x.id)).join('・') + 'と一緒' : '')); b.setAttribute('aria-pressed', draft[m.id] === k); g.append(b);
    }
    g.append(button('決めた', 'shut', back)); ft.append(g);
  }
  const closeSheet = () => document.querySelectorAll('.over').forEach(e => e.remove());
  /* 特性の小さな札。[名前, 説明, 色, コツの数] を、必殺・赤・金・青・コツの順に返す */
  function tags(m) {
    const out = [], D = C.styleOf(m), q = k => '「' + K.SPELL[k].n + '」', l = C.lacks(m); if (m.style) out.push([D.n, '（' + D.y + '）' + D.t + '。ただし、' + D.w, 'sp']);
    else out.push(['？？？', C.may(s, m).map(q).join('か') + 'が眠っている。いまの練習なら' + q(C.nextSpell(s, m)) + '。' + (l.length ? '目覚めるまでに：' + l.join('、') : '準備はできた。' + { push: '大会で追い込まれた時に', flash: '大会で突然', calm: 'ふだんの練習で' }[C.wakeBy(s, m)] + '目覚める'), 'sp no']);
    for (const k of [...m.tr].sort((a, b) => !!K.RED[b] - !!K.RED[a] || !!K.GOLD[b] - !!K.GOLD[a])) { const X = K.TRAIT[k]; out.push(K.RED[k] ? [X.n, X.t + '。特訓で消せる。大会で結果を出すと「' + K.BLUE[X.of].n + '」に変わる（' + m.over + '／3）', 'red'] : [X.n, X.t, K.GOLD[k] ? 'gd' : 'bl']); }
    for (const k in m.kn) if (m.kn[k]) { const X = K.TRAIT[k]; out.push([X.n, m.kn[k] > 2 ? 'あとは、大会で：' + X.do : (X.do || 'もとの特性のコツを、大会でつかむ') + '（あと' + (3 - m.kn[k]) + 'つで特性になる）', 'ko', m.kn[k]]); }
    return out;
  }
  const tagOf = ([n, , c, k], fn) => { const b = fn ? button('', 'pt ' + c, fn) : el('span', 'pt ' + c); b.append((c.startsWith('sp') ? '必殺　' : '') + n); if (k) b.append(el('i', '', k + '/3')); return b; };
  /* 名前の札。色は目指す役割 */
  const plate = m => el('span', 'np r-' + m.aim, call(m.id)), EFFECT = { climb: '登りの区間で、速い', flat: '平地と、風の強い区間で、速い', sprint: 'スプリントの区間と、最後の直線で、速い', stam: '長い道で強く、脚が減りにくい', rec: '遅れても戻りやすく、練習の疲れが早く抜ける', tech: '下りと雨で速く、集団で脚を使わない', read: '相手の狙いを、先に読む' };
  const VK = ['climb', 'flat', 'sprint', 'tech'], fresh = (k, v) => C.Q.speedOf(k, v).toFixed(1); // 速さで見せる力と、元気な時の限界の速さ
  const life = m => [['体力', 100 - C.shown(m), C.shown(m) > 65 ? 'x' : '', tireWord(m)], ['気持ち', m.mood, m.mood < 30 ? 'x' : 'w', moodWord(m)], ['信頼', m.trust, 'v', C.trustWord(m.trust)]];
  const seg2 = (names, on, fn) => { const d = el('div', 'dtabs'); names.forEach((n, i) => { const b = button(n, '', () => fn(i)); b.setAttribute('aria-pressed', i === on); d.append(b); }); return d; };
  /* 向いている役目（合う順に上から3つ）と、それぞれに要る力。エースは、次の大会のコースで見る */
  function jobs(m) {
    const id = C.nextRace(s)?.id || 'pref', u = el('div', 'fitl'), l = Object.keys(C.SLOT).filter(k => !['mt2', 'w2'].includes(k)).map(k => [k, C.fit(s, id, m, k)]).sort((a, b) => b[1] - a[1]).slice(0, 3);
    for (const [k, v] of l) { const d = el('div'), h = el('b', '', C.SLOT[k].name); h.append(mark(v)); d.append(h, el('small', '', C.SLOT[k].text), pw(m, need3(id, k))); u.append(d); } return card('向いている役目と、要る力', u);
  }
  /* 部員1人の画面。page=0 選手能力（左に7つの力、右に特性のマス）、1 成績、2 プロフィール。o=練習の外で開く時の { L 並べる部員, done 閉じた後, go ボタンの字, head 見出し } */
  function person(m, page = 0, o = {}) {
    closeSheet(); const p = P[m.id], L = o.L || (tab === 'people' ? ranked() : s.team), at = L.indexOf(m), over = el('div', 'over dt'), box = el('div', 'box'), hd = el('div', 'dhd', o.head || '選手データ'), strip = el('div', 'dst'), pn = el('div', 'dpn'), body = el('div', 'dbody'), ft = el('div', 'dft'), ex = el('p', 'dex'), close = () => { over.remove(); if (o.done) o.done(); else if (tab === 'month') drawMonth(); else RENDER[tab](); }, move = n => person(L[(at + n + L.length) % L.length], page, o);
    over.setAttribute('role', 'dialog'); over.setAttribute('aria-label', p.name); hd.append(el('small', '', p.name + (L[1] ? '　' + (at + 1) + '／' + L.length : '')));
    L.forEach(x => { const b = button('', '', () => person(x, page, o)); b.append(plate(x)); b.setAttribute('aria-pressed', x === m); strip.append(b); });
    if (!page) {
      const pf = el('div', 'dpf'), a = el('div', 'a'), q = el('div', 'q'), pic = el('div', 'im'), c = el('div', 'c'), md = el('div', 'dmd'), ab = el('div', 'dab'), gr2 = el('div', 'dgr'), W = C.walls(m), all = tags(m), say = (b, n, x) => { over.querySelectorAll('.sel').forEach(e => e.classList.remove('sel')); b.classList.add('sel'); ex.replaceChildren(el('b', '', n), '　' + x); };
      q.append(el('b', '', m.grade + '年'), el('b', 'star', '★' + Math.round(C.overall(m)))); a.append(plate(m), q); pic.append(img(CUT(m.id))); if (s.capt === m.id) pic.append(el('i', '', '主将')); for (const [k, x] of [['伸び', known(m.id) || '？'], ['調子', moodWord(m)], ['体力', tireWord(m)], ['信頼', C.trustWord(m.trust)]]) { const d = el('div'); d.append(el('span', 'pl', k), el('b', '', x)); c.append(d); } pf.append(a, pic, c);
      for (const k in C.AB) { const v = C.ab(m, k), wall = W.includes(k), up = p.gift.includes(k), dn = p.weak === k, up1 = m.from ? Math.floor(v) - Math.floor(m.from[k]) : 0, num = el('span', 'n', Math.floor(v)), b = button('', '', () => say(b, C.AB[k] + '　' + grade(v) + ' ' + Math.floor(v), EFFECT[k] + '。' + (VK.includes(k) ? '限界は' + fresh(k, v) + 'km/h' + (up1 > 0 ? '（4月は' + fresh(k, m.from[k]) + '）' : '') + '。' : '') + (up ? '得意な力。' : dn ? '苦手な力。' : '') + (wall ? 'いまが限界。こえるには：' + K.WALL[k] : '上限は' + m.cap[k]) + (up1 > 0 ? '。4月から＋' + up1 : ''))); if (up1 > 0) num.append(el('i', '', '＋' + up1)); b.append(el('span', 'pl' + (wall ? ' wall' : up ? ' up' : dn ? ' dn' : ''), C.AB[k]), letter(v), num); ab.append(b); }
      const chips = all.map(x => { const b = tagOf(x, () => say(b, x[0], x[1])); return b; }), first = Math.min(1, all.length - 1); gr2.append(...chips); for (let i = all.length; i < 15 || i % 2 === 0; i++) gr2.append(el('span', 'pt'));
      say(chips[first], all[first][0], all[first][1]); md.append(ab, gr2); body.append(pf, md);
    } else if (page === 1) {
      const l = m.rec || [], n = f => l.filter(f).length, sum = el('div', 'dsum'), tb = el('div', 'drec'); for (const [k, x] of [['大会', l.length + '回'], ['エース', n(x => x.k === 'ace') + '回'], ['3位以内', n(x => x.n < 4) + '回'], ['最高', l.length ? Math.min(...l.map(x => x.n)) + '位' : '—']]) { const d = el('div'); d.append(el('span', 'pl', k), el('b', '', x)); sum.append(d); }
      for (const x of [...l].reverse()) { const d = el('div', x.n < 4 ? 'top3' : ''); d.append(el('small', '', x.y + '年目 ' + C.month(x.t) + '月'), el('b', '', R.RACES[x.id].name.split('　')[0]), el('span', 'pl', C.SLOT[x.k].name), el('em', '', x.n + '位')); tb.append(d); }
      body.append(sum, l.length ? tb : el('p', 'soft', 'これから出る大会が、ここに残る'));
    } else {
      const near = s.team.filter(x => x !== m).map(x => [x.id, C.bond(s, m.id, x.id)]).sort((a, b) => b[1] - a[1]).slice(0, 3), w = C.walls(m); body.classList.add('pad');
      body.append(card(p.name + '　' + m.grade + '年', el('p', '', p.nature + '。' + p.text.replace(/^\d年生。/, ''))), ...(act && !o.done ? [card('目指す役割（おまかせの練習が変わる）', seg(Object.entries(C.AIM).map(([k, a]) => [k, a.name]), m.aim, '目指す役割', k => act?.(['aim', m.id, k, { ...draft }, power, tab, s.pair])))] : [card('目指す役割', el('p', '', C.AIM[m.aim].name))]), ...(m.got ? [] : [card('本人の話', el('p', '', (s.talk[m.id] || 0) + '／' + T.TALK[m.id].steps.length + '回聞いた（信頼が上がると、止まった日に話しに来る）'))]), jobs(m), card('仲がいい', el('p', '', near.map(x => (x[1] >= C.DUO ? '★' : '') + call(x[0]) + ' ' + Math.round(x[1])).join('　')), el('p', 'soft', '★は、大会で合わせ技が使える')), ...w.map(k => card(C.AB[k] + 'の壁', el('p', '', 'いまが限界。こえるには：' + K.WALL[k]))));
    }
    const a = button('◀', '', () => move(-1)), z = button('▶', '', () => move(1)); a.setAttribute('aria-label', '前の部員'); z.setAttribute('aria-label', '次の部員'); const back = button(o.go || (o.L || tab !== 'people' ? '閉じる' : '一覧へ戻る'), '', close); if (L[1]) ft.append(a, back, z); else { ft.append(back); ft.classList.add('one'); strip.hidden = true; }
    pn.append(seg2(['選手能力', '成績', 'プロフィール'], page, i => person(m, i, o)), body); box.append(hd, strip, pn, ...(page ? [] : [ex]), ft); over.append(box); document.body.append(over);
  }
  /* 練習を決めるまで。目指す役割は何度でも変えられる */
  async function plan() {
    for (;;) {
      const v = await input(month); if (v[0] !== 'aim') return v;
      const m = must([C.by(s, v[1])], 0); m.aim = v[2]; for (const x of s.team) if (v[3][x.id]) x.menu = v[3][x.id]; s.power = v[4]; s.pair = v[6] || null;
      if (!replay()) { setTimeout(() => { if (v[5] !== 'month') { tab = v[5]; RENDER[tab](); show(tab); } person(m, 2); }); } // 開いていた札に戻す
    }
  }
  /* 結果の下の段。1人ずつの伸び（6つの力の合計。小数まで） */
  function mini(t, skip) {
    const l = s.team.filter(m => m.id !== skip), d = el('div', 'mini' + (l.length > 8 ? ' two2' : '')); d.style.setProperty('--n', Math.ceil(l.length / 2));
    for (const m of l) {
      const u = t.up.filter(u => u.id === m.id), n = u.reduce((a, x) => a + (x.x || 0), 0), x = el('div', '', call(m.id)); x.prepend(gr(m, 1), face(m.id));
      x.append(el('b', m.hurt ? 'bad' : '', m.hurt ? 'けが' : u.some(x => x.back) ? '復帰' : n ? '＋' + n.toFixed(1) : C.work(m) === 'rest' ? '休み' : '—')); d.append(x);
    }
    return d;
  }
  const STAR = { wake: '{n}の必殺が目覚めた！', ok: '{n}の願いに応えた', care: '{n}の顔色が戻った', up: '{n}が伸びた！', lead: '{n}が伸びた！', pair: '{n}と{o}、息が合う', duo: '{n}と{o}、合わせ技！', back: '{n}が戻ってきた！', hurt: '{n}がけがをした…' };
  /* 技の名前（漢字の上にカタカナの読み） */
  const skill = D => { const r = el('ruby', '', D.n); r.append(el('rt', '', D.y)); return r; };
  /* 1人を大きく見せる。cls=色合い head=書き文字 said=本人のひと言 rows=下の段に並べるもの */
  function big(id, cls, head, said, ...rows) {
    if (replay()) return;
    return new Promise(res => {
      const box = $('train'), h1 = el('b', 'head'), cd = el('div', 'card'), low = el('div', 'low'); cd.append(...rows, el('span', 'tap', 'タップで次へ')); low.append(el('p', 'said', said), cd);
      box.className = 'scr star ' + cls; box.replaceChildren(el('div', 'rays'), img(cut(id, cls === 'hurt' ? 'sad' : 'smile'), 'hero'), h1, low); h1.append(head); show('train'); Snd.se(cls === 'hurt' ? 'bad' : 'good'); setTimeout(() => { box.onclick = () => { box.onclick = null; res(); }; }, 350);
    });
  }
  const what = (n, t) => { const p = el('p', 'what'); p.append(typeof n === 'string' ? el('b', '', n) : n, el('span', '', t)); return p; };
  /* コツや特性が進んだ。t=core.js の tip() の返り値 */
  const tipLine = t => call(t.id) + 'が、「' + K.TRAIT[t.k].n + '」のコツをつかんだ（' + t.n + '／3）' + (t.n > 2 ? '。あとは大会で：' + K.TRAIT[t.k].do : '');
  const tipped = t => t.done ? big(t.id, 'ok', K.GOLD[t.k] ? '金の特性に目覚めた！' : '特性を覚えた！', T.CARD[t.id].done.drill, what('「' + K.TRAIT[t.k].n + '」', K.TRAIT[t.k].t)) : say('school', t.id, [stamp(undefined, tipLine(t))]);
  /* 同じ失敗。1回目は知らせるだけ、2回目で赤い特性が付く */
  const slipped = x => { const D = K.RED[x.k]; return say('school', x.id, x.on ? [D.say.replace('{P}', call(x.id)), stamp(undefined, call(x.id) + 'に、赤い特性「' + D.n + '」が付いた。' + D.t + '。特訓の日に消せる。大会で3回結果を出すと、「' + K.BLUE[D.of].n + '」に変わる。')] : [stamp(undefined, call(x.id) + 'に、赤い特性「' + D.n + '」が付きそうだ。もう1度同じことが起きると、付いてしまう。')]); };
  /* 特訓の日：名乗り出た3人から、1人を選ぶ */
  async function drilling(plus = 0, who) {
    const l = C.drills(s, rng, plus); if (!l.length) return;
    const o = must(l, await input(() => new Promise(res => {
      const box = el('div', 'rows drill'); l.forEach((o, i) => { const D = K.TRAIT[o.cure || o.to], b = button('', '', () => res(i)), d = el('div'), h = el('b', '', call(o.id) + '「' + speak(T.CARD[o.id].drill, {}) + '」'), p = el('em', 'pc' + (o.p >= .7 ? ' hi' : o.p < .45 ? ' lo' : ''), o.cure || o.p >= 1 ? '必ず' : Math.round(o.p * 100) + '%'); b.append(gr(C.by(s, o.id), 1)); d.append(h, el('span', '', o.cure ? '赤い特性「' + D.n + '」を消す' : (K.GOLD[o.to] ? '金のコツ「' : 'コツ「') + D.n + '」' + '●'.repeat(C.by(s, o.id).kn[o.to] || 0) + '○'.repeat(3 - (C.by(s, o.id).kn[o.to] || 0))), el('small', '', o.cure ? 'いまは、' + D.t : D.t)); b.append(face(o.id), d, p); box.append(b); });
      const sh = el('div', 'sheet2'); sh.append(el('h2', '', who ? call(who) + 'が、1人だけ見てくれる' : '特訓の日。だれを見る？'), el('p', 'soft', '見られるのは1人だけ。できればコツが2つ、失敗でも1つ。3つたまると特性になる。'), box); $('call').replaceChildren(sh); show('call');
    }))), v = C.drill(s, o, rng);
    if (o.cure) return big(o.id, 'ok', '赤い特性が消えた！', T.CARD[o.id].done.care, what('「' + K.RED[o.cure].n + '」が消えた', 'もう、' + K.RED[o.cure].t + 'ことはない'));
    if (v.tip.done) return tipped(v.tip); return big(o.id, v.ok ? 'ok' : 'hurt', v.ok ? 'コツをつかんだ！' : 'あと少し…！', v.ok ? T.CARD[o.id].done.drill : K.SAY[o.id][0], what('「' + K.TRAIT[v.tip.k].n + '」　' + '●'.repeat(v.tip.n) + '○'.repeat(3 - v.tip.n), v.tip.n > 2 ? 'あとは、大会で：' + K.TRAIT[v.tip.k].do : 'あと' + (3 - v.tip.n) + 'つで特性になる。' + K.TRAIT[v.tip.k].t));
  }
  /* 結果の下の段：8人の、ねらった力の伸び。黄色が今回のぶん */
  function gains(t) {
    const d = el('div', 'deck gain'); d.append(...s.team.map(m => {
      const [k, a, b] = t.aim[m.id], x = el('div', '', call(m.id)), up = k !== 'rest' && grade(a) !== grade(b), n = t.up.filter(u => u.id === m.id).reduce((p, u) => p + (u.x || 0), 0), g = bar(k === 'rest' ? 0 : pct(b)); x.prepend(gr(m, 1), face(m.id));
      if (k !== 'rest') { const y = el('s'), w = up ? 0 : pct(a); y.style.cssText = `left:${w}%;width:${Math.max(3, pct(b) - w)}%`; g.append(y); }
      x.append(g, el('b', m.hurt ? 'bad' : up ? 'up' : '', m.hurt ? 'けが' : t.up.some(u => u.id === m.id && u.back) ? '復帰' : k === 'rest' ? '休み' : up ? C.AB[k] + ' ' + grade(b) : n < .05 ? '—' : SHORT[k] + ' ＋' + n.toFixed(1))); return x;
    })); return d;
  }
  /* 練習の結果。けが・★・合わせ技だけは画面いっぱい、ほかは日程の画面に枠で重ねる。だれも動かなかった回は、走る部員に文だけ重ねる */
  function trained(t, days) {
    if (replay()) return;
    return new Promise(res => {
      const x = t.star, bg = season(C.month(s.t)), wide = x && ['hurt', 'wake', 'duo'].includes(x.type), next = b => { setTimeout(() => { b.onclick = () => { b.onclick = null; res(); }; }, 350); }, tap = el('span', 'tap', (days ? '大会まで続けた分　' : '') + 'タップで次へ'), g = el('div', 'got'), put = (n, ...v) => { const d = el('div'), b = el('span'); b.append(...v); d.append(n, b); g.append(d); }; let head, line;
      if (x) {
        const sum = {}, a = grade(x.from), b = grade(x.to); t.up.forEach(u => { if (u.id === x.id && u.b) sum[u.b] = (sum[u.b] || 0) + u.n; });
        head = el('b', 'head', STAR[x.type].replace('{n}', call(x.id)).replace('{o}', x.with ? call(x.with) : '')); line = el('p', wide ? 'said' : '', speak(T.CARD[x.id].done[x.type === 'lead' ? 'ok' : x.type === 'duo' ? 'pair' : x.type === 'wake' ? 'up' : x.type], x)); if (x.type === 'wake') line.textContent = K.SAY[x.id][1];
        if (x.type === 'wake') { const D = C.styleOf(C.by(s, x.id)); g.className = 'got w1'; put(skill(D), D.t); }
        else { put(C.AB[x.k], ...(a === b ? [mark(x.to), Math.round(x.to - x.from) > 0 ? '＋' + Math.round(x.to - x.from) : ''] : [letter(x.from), ' → ', letter(x.to)])); if (x.type === 'hurt') put('休む', '1か月'); else if (x.type === 'duo') put('仲', Math.round(C.bond(s, x.id, x.with))); else Object.keys(sum).filter(k => k !== x.k).sort((p, q) => sum[q] - sum[p]).slice(0, 1).forEach(k => put(C.AB[k], '＋' + sum[k])); }
      }
      if (wide) {
        const box = $('train'), cd = el('div', 'card' + (x.type === 'wake' ? ' rk' : '')), low = el('div', 'low'); cd.append(g, mini(t, x.id), tap); low.append(line, cd);
        box.className = 'scr star ' + x.type; box.replaceChildren(el('div', 'rays'), img(cut(x.id, x.type === 'hurt' ? 'sad' : 'smile'), 'hero'), head, low); show('train'); Snd.se(x.type === 'hurt' ? 'bad' : x.type === 'wake' ? 'good' : 'grow'); return next(box);
      }
      home = ''; paint(gains(t)); const box = $('days'), pop = el('div', 'pop' + (x ? ' dim' : '')), msg = el('div', 'msg'), top = s.team.some(m => C.work(m) !== 'rest') ? s.day.k : '';
      if (x) { const w = el('div', 'win'); w.style.backgroundImage = `url(${cut(x.id, 'smile')}),url(bg_${bg}.jpg)`; w.append(head); msg.append(line, g); pop.append(w); }
      if (t.home) msg.prepend(el('p', 'y', '宿題をやりとげた！　全員の気持ちが上がった')); if (!x) msg.append(el('b', '', days ? '大会まで、練習を続けた' : top ? 'チーム練習「' + menuName(top) + '」' + s.day.n + '日' : '休み'), el('p', '', days ? '' : !top ? '走れる人がいない。部室が、めずらしく静かだった。' : s.day.d ? T.DAYS[s.day.d].say : T.LINES[bg][(s.t * 3 + s.p) % T.LINES[bg].length]));
      msg.append(tap); pop.append(msg); box.querySelector('.field').append(pop); show('days'); Snd.se('grow'); next(box);
    });
  }

  /* ---------- 部員・記録 ---------- */
  /* 部員の一覧。sheet=0 能力、1 特性、2 調子・仲。by=並べる力（無ければ学年順のまま） */
  let sheet = 0, by = '';
  const ranked = () => by && !sheet ? [...s.team].sort((a, b) => C.ab(b, by) - C.ab(a, by)) : s.team;
  function people() {
    const box = $('people'), hd = el('div', 'dhd', '部員 ' + s.team.length + '人'), list = el('div', 'dlist' + (sheet ? ' v' + sheet : '')), low = el('div', 'dlow'); hd.append(el('small', '', sheet ? '押すと、選手データ' : by ? 'もう1度押すと、元の順' : '力の名前を押すと、強い順'));
    if (!sheet) { const th = el('div', 'th'); th.append(el('span', '', '名前')); for (const k in C.AB) { const b = button(MINI[k], '', () => { by = by === k ? '' : k; people(); }); b.setAttribute('aria-pressed', by === k); b.setAttribute('aria-label', C.AB[k] + 'の強い順'); th.append(b); } list.append(th); }
    for (const m of ranked()) {
      const b = button('', 'tr', () => person(m)), n = el('div', 'nm'), w = el('div'); w.append(plate(m), el('small', m.hurt ? 'bad' : '', m.hurt ? 'けが' : m.grade + '年' + (s.capt === m.id ? '・主将' : ''))); n.append(face(m.id), w); b.append(n);
      if (!sheet) for (const k in C.AB) { const v = C.ab(m, k), c = el('span', by === k ? 'on' : ''); c.append(letter(v), el('u', '', Math.floor(v))); b.append(c); }
      else if (sheet === 1) { const c = el('div', 'dtl'); c.append(...tags(m).map(x => tagOf(x))); b.append(c); } else b.append(bars(el('div', 'bars'), life(m)));
      list.append(b);
    }
    if (sheet === 2) {
      const pairs = s.team.flatMap((a, i) => s.team.slice(i + 1).map(b => [a.id, b.id, C.bond(s, a.id, b.id)])).sort((a, b) => b[2] - a[2]).slice(0, 5);
      low.append(card('仲のいい2人', el('p', 'soft', '仲が' + C.DUO + 'になると、大会で合わせ技が使える。練習の「2人組」で深まる。'), bars(el('div', 'bars'), pairs.map(([a, b, n]) => [(n >= C.DUO ? '★' : '') + call(a) + 'と' + call(b), n, 'v']))), ...(C.alumni(s).length ? [card('町にいる卒業生　' + C.alumni(s).length + '人', el('p', 'soft', '日程の道に顔が出た日に止まると、力を貸してくれる。人数が増えるほど、よく会う。'), (() => { const d = el('div', 'jobs'); C.alumni(s).reverse().forEach(x => { const e = el('div'), J = C.jobOf(x), n = C.jobLv(s, x), t = el('span', '', call(x.id)), b = el('div'); t.append(el('u', 'gr', x.y + '年目卒')); b.append(t, el('b', '', J.n + (n > 1 ? '' : '（見習い）')), el('small', '', J.t[n - 1])); e.append(face(x.id), b); d.append(e); }); return d; })())] : []), ...(s.left.length ? [card('部を離れた人', ...[...new Set(s.left.map(x => x.y))].reverse().map(y => el('p', '', (s.y > 1 ? y + '年目：' : '') + s.left.filter(x => x.y === y).map(x => call(x.id) + '（' + (x.why === '引退' && y < s.y ? '卒業' : x.why) + '）').join('、'))))] : []));
    }
    const key = el('div', 'dkey'), pn = el('div', 'dpn'); key.append(...Object.keys(C.AIM).map(k => el('span', 'np r-' + k, C.AIM[k].name))); pn.append(seg2(['能力', '特性', '調子・仲'], sheet, i => { sheet = i; people(); box.scrollTop = 0; }), list); box.replaceChildren(hd, pn, key, low);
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
    return [top, ...(s.past.length ? [card('部の歩み', rows)] : []), ...(s.hall.length ? [card('裏の峠の記録板', el('p', 'soft', '夏に走った部員。3月に、いまの部で挑める。'), ...[...s.hall].reverse().map(h => gen(h)))] : []), card('部の道具', box, el('p', 'soft', pay == null ? '今年の部費は、使い終わった。' : '次の部費は' + C.month(pay) + '月。いまの評判なら、道具' + C.TIER[n][2] + 'つ分。評判は、大会の目標に届くか、宿題をやりとげると上がる。')), card('切り抜き帳' + (s.clips.length ? '　' + s.clips.length + '枚' : ''), ...(s.clips.length ? [...s.clips].reverse().map(clip) : [el('p', 'soft', '大会のあと、新聞に載ると、ここに残る。')]))];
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
  /* 7つの力の見くらべ。外の線がS */
  function radar(v) {
    const ks = Object.keys(C.AB), at = (i, x) => { const a = i * Math.PI * 2 / 7 - Math.PI / 2, d = C.clamp((x - 20) / 70, .06, 1) * 46; return (75 + Math.cos(a) * d).toFixed(1) + ',' + (62 + Math.sin(a) * d).toFixed(1); }, poly = (f, c) => `<polygon points="${ks.map((k, i) => at(i, f(k))).join(' ')}" ${c}/>`, b = el('div', 'radar');
    b.innerHTML = `<svg viewBox="-18 0 190 124" aria-hidden="true">${[90, 60].map(x => poly(() => x, 'fill="none" stroke="#111" stroke-width="' + (x > 80 ? 1.6 : .5) + '"')).join('')}${poly(k => v.foe[k], `fill="${R.COLOR[v.top]}99" stroke="#111" stroke-width="1"`)}${poly(k => v.us[k].v, 'fill="#13a67caa" stroke="#0c6b5c" stroke-width="1.6"')}${ks.map((k, i) => { const a = i * Math.PI * 2 / 7 - Math.PI / 2; return `<text x="${75 + Math.cos(a) * 52}" y="${65 + Math.sin(a) * 54}" text-anchor="${i ? i < 4 ? 'start' : 'end' : 'middle'}">${MINI[k]}</text>`; }).join('')}</svg>`; return b;
  }
  /* 主役の6校との見くらべ。選ぶものは無い */
  function versus(id, pre) {
    if (replay()) return; const D = C.course(s, id), v = C.versus(s, id, pre), ace = C.lineup(s, id).ace, F = D.foe, met = s.vs[F.id], avg = f => Object.keys(C.AB).reduce((a, k) => a + f(k), 0) / 7;
    return new Promise(res => {
      const top = el('div', 'vtop'), ttl = el('div', 'vt'), l = el('div', 'vf'), rr = el('div', 'vf r'), mid = el('div', 'vb'), a = el('span', '', '得意な人'), b = el('span', 'r', '6校の平均'), low = el('div', 'vl'), sp = el('div', 'spots'), l1 = [...v.spots].sort((x, y) => y.d - x.d), ends = l1[0].ab === l1.at(-1).ab ? [l1.at(-1)] : [l1[0], l1.at(-1)];
      top.style.backgroundImage = `url(bg_${season(C.month(s.t)) === 'spring' ? 'pass' : season(C.month(s.t))}.jpg)`; const n = D.name.split('　'); ttl.append(el('small', '', C.month(s.t) + '月' + (s.t % 2 ? '後半' : '前半') + (n[1] ? '　' + n[1] : '')), el('b', '', n[0]), el('small', '', D.at + '（' + D.tag + '）　' + AIMS(D)));
      if (ace) l.style.backgroundImage = `url(${cut(ace, 'fire')})`; rr.style.backgroundImage = `url(${F.pic})`; top.append(l, rr, ttl, el('b', 'vs', '対'), el('span', 'vn', ace ? call(ace) : ''), el('span', 'vn r', F.call + ' ' + F.grade + '年')); if (met) top.append(el('span', 'vr', met.w + '勝' + met.l + '敗'));
      a.append(mark(avg(k => v.us[k].v))); b.append(mark(avg(k => v.foe[k]))); mid.append(a, b);
      sp.append(el('b', '', '勝負どころ')); for (const x of ends) { const ng = x === l1.at(-1), m = v.us[x.ab].id, p = el('p', ng ? 'ng' : ''); p.append(el('i', '', ng ? '苦しい' : '狙い目'), el('b', '', x.last ? x.ti : C.ZONE[x.ab] + 'の区間'), el('small', '', m ? call(m) + ' ' + grade(v.us[x.ab].v) + '　6校は ' + grade(v.foe[x.ab]) : '走れる人がいない')); sp.append(p); }
      low.append(radar(v), sp); const f = el('div', 'vh'); if (s.hw) f.append(el('b', '', '宿題'), tasks(s.hw)); else f.append(el('p', 'word', '森下「狙いを持って動くのは、この6校です。だれに追わせるか、考えておきましょう」')); const all = el('div', 'six'); all.append(...v.six.map(x => tile(x.n, grade(x.v), x.style)));
      $('versus').replaceChildren(top, mid, low, all, f, button('走る人を決める', 'go push', res)); show('versus'); Snd.se('kick');
    });
  }

  /* ---------- 布陣 ---------- */
  /* 道の高さの絵。q を渡すと、いまの場所に印が立つ */
  function hill(pr, q) {
    const n = pr.length - 1, y = i => 46 - pr[i] * 40, d = pr.map((v, i) => i ? `C${(i - .5) / n * 300} ${y(i - 1)} ${(i - .5) / n * 300} ${y(i)} ${i / n * 300} ${y(i)}` : `M0 ${y(0)}`).join(''), b = el('div', 'hill');
    b.innerHTML = `<svg viewBox="0 0 300 50" preserveAspectRatio="none" aria-hidden="true"><path d="${d}V50H0Z"/></svg>`; if (q != null) { const i = el('i'); i.style.left = q * 100 + '%'; b.append(i); } return b;
  }
  const ROLE = { ace: 'エース', lead: '最後の引き', mt: '坂', mt2: '坂', w1: '平地', w2: '平地', brk: '逃げ', cap: 'まとめ' }, AIMS = D => D.keep ? C.KEEP + '位で存続' + (D.id === 'pref' ? '・' + C.NAT + '位で全国' : '') : '目標 ' + D.goal + '位以内', CLOSE = 45; // CLOSE=仲がいいと呼ぶ値
  /* 役目に要る力と、その人の文字。重い順 */
  const need3 = (id, k) => Object.entries(C.needs(s, id, k)).sort((a, b) => b[1] - a[1]).map(x => x[0]), pw = (m, l) => { const d = el('span', 'pw'); for (const k of l) { const i = el('i', '', C.AB[k]); i.append(letter(C.ab(m, k))); d.append(i); } return d; };
  /* ◎と▲。力が部で何番目かと、疲れだけで書く */
  function points(id, k, m) {
    const l = need3(id, k), at = a => 1 + s.team.filter(x => C.ab(x, a) > C.ab(m, a)).length, by = [...l].sort((a, b) => at(a) - at(b)), n = at(by[0]), z = by.at(-1), w = at(z);
    return [C.AB[by[0]] + 'が、部で' + (n < 2 ? 'いちばん' : n + '番目') + (VK.includes(by[0]) ? '（限界' + fresh(by[0], C.ab(m, by[0])) + 'km/h）' : ''), C.shown(m) > 45 ? tireWord(m) : w > 2 && z !== by[0] ? C.AB[z] + 'は、部で' + w + '番目' : ''];
  }
  const good2 = (g, b) => { const p = el('small', 'gb'); p.append(el('i', 'g1', '◎ ' + g)); if (b) p.append(el('i', 'b1', '▲ ' + b)); return p; };
  /* 布陣（0.52.0）。①エースだけ選ぶ ②ほかの7人は自動。役目を押すと、向いている順に選び直せる。「くわしく」で、並び順・機材・作戦も自分で決める lineupDeep() */
  async function lineup(id, pre) {
    const D = C.course(s, id), all = C.riders(s, id), rec = C.lineup(s, id).ace, gear = C.bestGear(s, id, pre), plan = { climb: 'climb', sprint: 'sprint' }[D.end] || 'away'; let ace = rec, line, page = 1, box = $('lineup'), draw;
    const head = (n, t) => { const h = el('div', 'eh'); h.append(el('b', '', D.name.split('　')[0]), el('span', '', AIMS(D)), el('i', '', n + '／2')); return [h, el('p', 'eg', t)]; }, talk = t => { const d = el('div', 'esay'); d.append(face('mori'), el('p', '', t)); return d; };
    const row = (k, m, on, fn, tag) => { const b = button('', 'o', fn), d = el('div'), h = el('b', '', call(m.id) + ' '), [g, x] = points(id, k, m); h.append(mark(C.fit(s, id, m, k)), gr(m)); d.append(h, pw(m, need3(id, k)), good2(g, x)); b.setAttribute('aria-pressed', on); b.append(face(m.id), d); if (tag) b.append(el('em', 'osu', tag)); return b; };
    const wants = k => need3(id, k).map(a => C.AB[a]).join('と');
    function swap(k) { // 役目1つを、だれにするか
      const o = el('div', 'over'), c = el('div', 'esheet'), l = all.filter(m => m.id !== line.ace).sort((a, b) => C.fit(s, id, b, k) - C.fit(s, id, a, k)), x = button('閉じる', 'sub2', () => o.remove()); c.append(el('h3', '', C.SLOT[k].name), el('p', '', C.SLOT[k].text + '。要る力は、' + wants(k)));
      l.forEach((m, i) => { const was = Object.keys(line).find(q => line[q] === m.id), b = row(k, m, line[k] === m.id, () => { const a = line[k]; if (was) line[was] = a; line[k] = m.id; o.remove(); draw(); }, was && was !== k ? 'いまは' + C.SLOT[was].name : was ? '' : '控え'); if (!i) b.classList.add('top1'); c.append(b); }); c.append(x); o.onclick = e => { if (e.target === o) o.remove(); }; o.append(c); document.body.append(o);
    }
    return new Promise(res => {
      draw = () => {
        const low = el('div', 'elow'); box.className = 'scr ease'; box.scrollTop = 0;
        if (page < 2) {
          const c = el('div', 'eco'), l = [...all].sort((a, b) => C.fit(s, id, b, 'ace') - C.fit(s, id, a, 'ace')).slice(0, 3); c.append(D.text + '。', el('br'), '勝つのは ', el('b', '', wants('ace') + 'が強い人')); low.append(c, hill(D.prof), talk('「最後に勝負するエースを、1人だけ決めてください。ほかの人は、その人のために走ります」'), el('h3', '', 'エースは、だれにする？'), ...l.map(m => row('ace', m, m.id === ace, () => { ace = m.id; draw(); }, m.id === rec ? '森下のおすすめ' : '')));
          low.append(button(call(ace) + 'にまかせる', 'go', () => { line = C.lineup(s, id, ace); page = 2; draw(); })); box.replaceChildren(...head(1, '①　エースを決める'), low);
        } else {
          low.append(talk('「' + call(line.ace) + 'を勝たせる並びにしました。このままで大丈夫です」')); const u = el('div', 'erole');
          for (const k in C.SLOT) { const m = line[k] && C.by(s, line[k]); if (!m) continue; const b = button('', k === 'ace' ? 'e' : '', () => k === 'ace' ? (page = 1, draw()) : swap(k)), d = el('div'), h = el('b', '', call(m.id)); h.prepend(el('em', '', C.SLOT[k].name)); d.append(h, el('small', '', C.SLOT[k].text), pw(m, need3(id, k))); b.append(face(m.id), d, el('u', '', '替える')); u.append(b); }
          low.append(u, el('p', 'soft', '車輪は「' + C.GEAR[gear].name + '」' + (D.big ? '、作戦は「' + C.Q.PLAN[plan].n + '」' : '') + 'を選んであります')); const f = el('div', 'efoot'); f.append(button('この' + Object.values(line).filter(Boolean).length + '人で走る', 'go', () => res(['line', { ...line }, gear, D.big ? plan : ''])), button('くわしく', 'sub2', () => { box.className = 'scr'; lineupDeep(id, pre, line, gear, plan).then(res); })); low.append(f); box.replaceChildren(...head(2, '②　ほかの役目は、森下が決めました'), low);
        }
      }; draw(); show('lineup');
    });
  }
  function lineupDeep(id, pre, line, gear, plan) {
    return new Promise(res => {
      const D = C.course(s, id), all = C.riders(s, id), keys = Object.keys(C.SLOT); let on = null; // plan=作戦 on=押している人
      const fit = (m, k) => C.fit(s, id, m, k), slotOf = id => keys.find(k => line[k] === id);
      /* この大会で、覚えられそうなコツ */
      const near1 = m => { const l = Object.keys(K.BLUE), k = l.find(k => m.kn[k]) || l.find(k => !C.owns(m, k) && K.BLUE[k].aim.includes(m.aim)); return k ? K.BLUE[k].do + 'と、「' + K.BLUE[k].n + '」のコツになる' : ''; };
      /* 森下のひと言。いちばん大事なこと1つ */
      const word = () => {
        if (on) { const m = C.by(s, on); return call(on) + '（' + tireWord(m) + '・信頼は' + C.trustWord(m.trust) + '）　' + keys.filter(k => !['w2', 'mt2'].includes(k)).map(k => ROLE[k] + grade(fit(m, k))).join('　') + '。' + [m.style ? '必殺「' + C.styleOf(m).n + '」' : near1(m), '入れ替える人を押す'].filter(Boolean).join('。'); }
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
        const st = el('div', 'stage'); st.style.backgroundImage = scape(); const hd = el('div', 'hd'), info = el('div', 'card'), low = el('div', 'low2'), out = all.filter(m => !slotOf(m.id)), bench = el('div', 'bench' + (all.length > 8 ? ' four' : ''));
        hd.append(el('span', 'pill', D.name.split('　')[0] + '　' + D.km + 'km'), el('span', 'pill s', AIMS(D))); info.append(el('p', '', D.text + '。エースに要る力：' + D.course), hill(D.prof)); st.append(hd, info, el('div', 'way'));
        keys.forEach((k, i) => {
          const m = line[k] && C.by(s, line[k]), b = button('', 'tg p r' + i % 2 + (k === 'ace' ? ' e' : '') + (m && on === m.id ? ' sel' : ''), () => { if (m || on) tap(m ? m.id : null, k); }), n = line[keys[i + 1]], W = 100 / keys.length; b.style.left = (i >> 1) * 25 + '%'; // 札は4人×2段（上、下、上…の順）
          if (m) { const x = rider(m.id); x.style.left = (i + .5) * W + '%'; x.firstChild.style.animationDelay = -.19 * i + 's'; st.append(x); b.append(gr(m, 1)); }
          b.append(el('small', '', C.SLOT[k].name), m ? call(m.id) : 'いない', ...(m ? [mark(fit(m, k)), bar(100 - C.shown(m), C.shown(m) > 65 ? 'x' : C.shown(m) > 45 ? 'w' : '')] : [])); b.setAttribute('aria-label', C.SLOT[k].name + '、' + (m ? call(m.id) + '、' + tireWord(m) : 'いない')); st.append(b);
          if (m && n && C.bond(s, m.id, n) >= CLOSE) { const h = el('span', 'hug', '仲がいい'); h.style.left = (i + 1) * W + '%'; st.append(h); }
        });
        out.forEach(m => { const k = keys.reduce((a, x) => fit(m, x) > fit(m, a) ? x : a), b = button('', on === m.id ? 'sel' : '', () => tap(m.id)), t = el('span', '', call(m.id)); t.append(el('small', '', C.shown(m) > 45 ? tireWord(m) : ROLE[k] + ' ' + grade(fit(m, k)))); b.append(gr(m, 1), face(m.id), t); bench.append(b); });
        if (out.length) low.append(card('', el('span', 'soft', '控え（2人を続けて押すと入れ替わる）'), bench)); low.append(el('p', 'word', word())); if (on) { const m = C.by(s, on); low.append(button(call(on) + 'の選手データを見る', 'sub2', () => person(m, 0, { L: all, done() {} }))); }
        { const at = pre.beats.filter((b, i) => pre.walk?.[i]), walk = at.length > 5 ? '下見したので、引かない人の脚が減りにくい' : at.length ? '◎は下見した区間。引かない人の脚が減りにくい' : pre.all ? '' : '日程で「下見」に止まると、全部分かり、脚も減りにくい', h = pre.beats.map((b, i) => { const e = el('span', !pre.known[i] ? 'q' : C.GEAR[gear].ab.includes(b.ab) ? 'hit' : '', pre.known[i] ? C.ZONE[b.ab] : '？'); if (at.length < 6 && pre.walk?.[i]) e.append(el('i', '', '◎')); return e; }), c = el('div', 'sect'), n = el('p', 'soft', C.GEAR[gear].text), mk = g => pre.beats.forEach((b, i) => { if (pre.known[i]) h[i].className = C.GEAR[g].ab.includes(b.ab) ? 'hit' : ''; }); c.append(...h);
          low.append(card('コースの下見　' + (pre.all ? '天気は' + (pre.env === 'rain' ? '雨' : '雨の心配なし') : D.env.includes('rain') ? '雨かもしれない' : '雨の心配なし'), c, seg(Object.entries(C.GEAR).map(([k, g]) => [k, g.name]), gear, '機材', k => { gear = k; n.textContent = C.GEAR[k].text; mk(k); }), n, walk && el('p', 'soft', walk))); }
        if (D.big) { const n = el('p', 'soft', C.Q.PLAN[plan].t); low.append(card('作戦　指示を出さない時の、森下の動かし方', seg(Object.entries(C.Q.PLAN).map(([k, x]) => [k, x.n]), plan, '作戦', k => { plan = k; n.textContent = C.Q.PLAN[k].t; }), n, el('p', 'soft', '走り出したら、監督の指示が先'))); }
        low.append(button('この' + keys.filter(k => line[k]).length + '人で走る', 'go', () => res(['line', { ...line }, gear, D.big ? plan : '']))); $('lineup').replaceChildren(st, low);
      }
      draw(); show('lineup');
    });
  }

  /* ---------- レース。上から、コースの形・横から見た道・森下の声・8人の札・指示。決まりは race.js（docs/race-jiyuu.md） ---------- */
  let land = {}, shown3 = {}, run = null; // land=いまの景色 shown3=この大会で出した大きな絵の種類 run=走っている間の画面の状態（決まりには使わない）
  /* 走る人の絵。こぐ・立ちこぎ・伏せる・脚が尽きた、の4枚を重ね、data-pose で1枚だけ見せる */
  const rider4 = k => { const e = rider(k), w = el('span'); w.append(e.firstChild, ...['up_', 'low_', 'out_'].map(p => img(p + A(k) + '.webp'))); e.append(w, el('em', '', call(k))); e.classList.add('q'); e.dataset.k = k; return e; };
  const mood = q => q.legs > 65 ? '余裕' : q.legs > 42 ? 'きつそう' : q.legs > 20 ? '苦しい' : '限界', dot = n => R.COLOR[n];
  const tile = (n, right, sub) => { const d = el('div'); d.style.borderLeftColor = dot(n) === '#ffffff' ? '#c9ced2' : dot(n); d.append(el('u', '', right), el('b', '', n), el('small', '', sub)); return d; };
  /* 画面に出す距離。決まりの中は どの大会も40なので、大会の長さに直す（最後の5は、そのまま5km） */
  const unit = () => (race.km - 5) / (C.Q.LEN - 5), left = () => { const l = C.Q.left(r); return l <= 5 ? l : 5 + (l - 5) * unit(); };
  /* 画面のまんなか。ふだんは集団。うちが1人もいない時は、エース（いなければ、いちばん近い人）の所を写す */
  const middle = () => { if (C.Q.inn(r).length) return 0; const l = r.ids.filter(k => !r.men[k].out).map(k => r.men[k].x); return !l.length ? 0 : r.men[r.ace].out ? l.reduce((a, x) => Math.abs(x) < Math.abs(a) ? x : a) : r.men[r.ace].x; }, seen4 = (k, c) => !r.men[k].out && (c ? Math.abs(r.men[k].x - c) < 4 : r.men[k].x === 0);
  /* 道の上の部員。いちばん前が引く人、うしろへ、エースを守る人・エース・休む人 */
  function pack() {
    const p = $('pack'), M = r.men; if (!p.firstChild) p.append(...r.ids.map(rider4)); const W = k => M[k].order === 'pull' ? 3 : M[k].order === 'guard' ? 2 : k === r.ace ? 1 : 0, mid = middle(), key = r.ace + r.ids.filter(k => W(k) > 2); if (p.key !== key || performance.now() - p.at > 4000) { p.key = key; p.at = performance.now(); p.w = Object.fromEntries(r.ids.map(k => [k, W(k)])); } /* 並び直すのは、引く人が替わった時か4秒に1度 */ const seat = r.ids.filter(k => seen4(k, mid)).sort((a, b) => p.w[a] - p.w[b]), z = C.Q.zone(r);
    for (const e of p.children) {
      const k = e.dataset.k, m = M[k], i = seat.indexOf(k), n = seat.length; if (n > 2 && Math.abs(i - e.dataset.i) > 1) { e.classList.remove('mv'); void e.offsetWidth; e.classList.add('mv'); } e.dataset.i = i; e.style.left = i < 0 ? m.x > mid && !m.out ? '135%' : '-35%' : 48 + (i - (n - 1) / 2) * Math.min(76 / (n - 1 || 1), 24) + '%'; e.style.zIndex = i + 1; e.style.setProperty('--sp', (60 / (Math.round(C.Q.rpm(r, k) / 8) * 8)).toFixed(2) + 's'); e.dataset.pose = m.legs < 22 ? 'tired' : z.ab === 'climb' ? 'up' : m.order === 'rest' && k !== r.ace ? '' : 'low';
      e.classList.toggle('star', k === r.ace); e.classList.toggle('hi', n > 5 && i % 2 === 1); e.classList.toggle('gust', i === n - 1 && m.order === 'pull'); if (m.dead && !e.classList.contains('bye')) { e.classList.add('bye'); e.append(img('bye_' + A(k) + '.webp')); } else if (!m.dead && e.classList.contains('bye')) { e.classList.remove('bye'); e.lastChild.remove(); }
    }
  }
  /* コースの形の上に、各校の先頭と、うちの部員がいる所を、前ほど右に並べる。下の字は集団との差。うちは別れた数だけ出し、エースのいる所は赤
     本当の差は図では見えないほど小さいので、1秒を1.6ドットに広げ、重なる時はずらす */
  function marks() {
    const Q = C.Q, box = $('marks'), W = box.clientWidth, cx = r.km / Q.LEN * W, near0 = x => x > -2 && x < 0 ? 0 : x, white = ['#ffffff', '#f2c230', '#39a9e0', '#b7d63a'], was = box.was || {}; box.was = {};
    const all = [...r.ids.filter(k => !r.men[k].out).map(k => ({ k, x: near0(r.men[k].x) })), ...Q.rivals(r).map(n => ({ n, x: near0(r.sch[n].x) }))]; if (!all.some(e => !e.x)) all.push({ x: 0 }); all.sort((a, b) => b.x - a.x);
    let l; for (const gap of [5, 9, 15, 25, 99]) { // 入りきらない時は、近い所どうしをまとめる
      const g = []; for (const e of all) { const h = g.at(-1)?.[0].x; h === e.x || h * e.x > 0 && h - e.x < gap ? g.at(-1).push(e) : g.push([e]); } const us = g.filter(h => h.some(e => e.k)).length;
      l = g.reverse().map(h => {
        const d = el('div'), c = el('p'), n = h.filter(e => e.k).length, a = h.some(e => e.k === r.ace), x = h[0].x; if (n) c.append(el('b', us > 1 && a ? 'a' : '', us < 2 ? 'うち' : a ? 'エース' + (n > 1 ? '＋' + (n - 1) : '') : 'うち' + n + '人'));
        for (const e of h) if (e.n) { const i = el('i', '', e.n[0]); i.style.background = dot(e.n); if (white.includes(dot(e.n))) i.style.color = '#111'; c.append(i); } d.append(c, el('small', '', x ? (x > 0 ? '＋' : '－') + Math.ceil(Math.abs(x)) + '秒' : '集団')); return { d, h, t: x, at: clamp1(cx + x * 1.6, 0, W) };
      });
      box.replaceChildren(...l.map(e => e.d)); for (const e of l) { e.w = e.d.offsetWidth + 3; e.x = e.at - e.w / 2; } if (l.reduce((a, e) => a + e.w, 4) <= W) break;
    }
    const o = l.findIndex(e => !e.t); for (let i = o - 1; i >= 0; i--) l[i].x = Math.min(l[i].x, l[i + 1].x - l[i].w); for (let i = o + 1; i < l.length; i++) l[i].x = Math.max(l[i].x, l[i - 1].x + l[i - 1].w); // 集団の印は、赤い線の所に置く
    let lim = 2; for (const e of l) { e.x = Math.max(e.x, lim); lim = e.x + e.w; } lim = W - 2; for (const e of [...l].reverse()) { e.x = Math.min(e.x, lim - e.w); lim = e.x; }
    for (const e of l) { const id = e.h[0].k || e.h[0].n || '-', from = was[id]; e.d.style.left = e.x + 'px'; for (const q of e.h) box.was[q.k || q.n || '-'] = e.x; if (from !== undefined && Math.abs(from - e.x) > 1) e.d.animate?.([{ transform: `translateX(${from - e.x}px)` }, { transform: 'none' }], 600); }
    const e = l.find(e => !e.t); return (e.x + (e.w - 3) / 2) / W * 100; // 赤い線は、ここから本当の位置へ引く
  }
  const clamp1 = (x, a, b) => Math.max(a, Math.min(b, x));
  /* コースの形と、いまの位置 */
  function course() {
    const L = C.Q.LEN, w = (L - 5) / r.beats.length; let h = 40, x = 0; const p = [[0, h]]; for (const [ab, d] of [...r.beats.map(b => [b.ab, w]), [r.end, 5]]) { x += d; h += { climb: 9, tech: -9 }[ab] || 0; p.push([x, h]); } const top1 = Math.max(...p.map(a => a[1])), lo = Math.min(...p.map(a => a[1])) - Math.max(0, 20 - top1 + Math.min(...p.map(a => a[1]))) / 2, k = 46 / Math.max(20, top1 - lo), d = p.map(a => a[0] / L * 100 + ' ' + (80 - (a[1] - lo) * k)).join(' L');
    $('prof').innerHTML = `<defs><clipPath id="pc"><rect id="cr" width="0" height="92"/></clipPath></defs><path d="M0 92 L${d} L100 92Z" fill="#cfe0d8"/><path d="M0 92 L${d} L100 92Z" fill="#13a67c" clip-path="url(#pc)"/><path d="M${d}" fill="none" stroke="#111" stroke-width="3" vector-effect="non-scaling-stroke"/><path id="cur" fill="none" stroke="#c9342b" stroke-width="3" vector-effect="non-scaling-stroke"/>`;
  }
  /* 8人の札。いまの指示と、残りの脚。● は監督が指示した人 */
  const v1 = x => x.toFixed(1), over1 = k => r.men[k].x <= 0 && !r.men[k].out && +v1(C.Q.limit(r, k)) < +v1(C.Q.speed(r));
  /* 見ている人（押した人。いなければエース）のメーター */
  function meter() {
    const Q = C.Q, k = run.sel.length === 1 ? run.sel[0] : r.ace, m = r.men[k], put = (t, x, u, c) => { const e = el('span', c, t); e.append(el('b', '', x), u); return e; };
    $('meter').replaceChildren(put('集団', v1(Q.speed(r)), 'km/h'), ...(m.out ? [] : [m.x > 0 ? put(call(k), v1(Q.speed(r, k)), 'km/h') : put(call(k) + 'の限界', v1(Q.limit(r, k)), '', over1(k) ? 'x' : ''), put('回転', Q.rpm(r, k), '')]));
  }
  const DOING = { pull: '引く', go: '前へ', guard: '守る', rest: '休む' };
  const lim = k => { const e = el('span', 'lim' + (over1(k) ? ' x' : '')); e.append(el('small', '', '限界'), v1(C.Q.limit(r, k))); return e; };
  /* 相手の6校。いまの速さと、限界（前や後ろにいる時は、集団との差） */
  function foes6() {
    const Q = C.Q, now = v1(Q.speed(r)), box = el('div', 'six'); for (const n of Q.rivals(r)) {
      const q = r.sch[n], v = v1(Q.speed(r, n)), low = !q.x && !r.dash && +v1(Q.limitN(r, n)) < +now, gap = q.x > 0 ? '前' + Math.ceil(q.x) + '秒' : '後' + Math.ceil(-q.x) + '秒';
      const d = tile(n, v, q.x ? gap + (q.x > 0 && q.legs <= 42 ? '・' + mood(q) : v === now ? '' : (+v > +now) === (q.x > 0) ? '・広がる' : '・縮まる') : r.dash ? '集団' : '限界 ' + v1(Q.limitN(r, n)) + ({ pull: '・引く', chase: '・追う' }[q.act] || '')); if (low) d.className = 'x'; box.append(d);
    } return box;
  }
  function squad() {
    const Q = C.Q, sp = Q.spells(r).map(x => x.who), star = k => k === r.ace; $('squad').replaceChildren(...r.ids.map(k => {
      const m = r.men[k], n = Math.round(m.legs), on = run.sel.includes(k), t = m.out ? '終わり' : m.x > 0 ? m.order === 'rest' ? '戻る' : '前' + Math.ceil(m.x) + '秒' : m.x < -2 ? '後' + Math.ceil(-m.x) + '秒' : m.x < 0 && m.order === 'rest' ? '追う' : DOING[m.order], can = sp.includes(k);
      const b = button('', ['x-' + m.order, m.mine && 'mine', star(k) && 'ace', can && 'can', m.out && 'out'].filter(Boolean).join(' '), () => { run.sel = on ? run.sel.filter(x => x !== k) : [...run.sel, k]; run.paused = true; draw(); }); b.disabled = !!m.out || !!r.dash; b.setAttribute('aria-pressed', on); b.setAttribute('aria-label', call(k) + '、' + t + '、脚' + n + (m.out ? '' : '、限界の速さ' + v1(C.Q.limit(r, k)) + 'キロ') + (star(k) ? '、エース' : '') + (can ? '、必殺が使える' : ''));
      b.append(face(k), el('b', '', call(k)), el('i', '', t), bar(n, n < 22 ? 'x' : n < 48 ? 'w' : ''), ...(m.out ? [] : [lim(k)]), ...(star(k) ? [el('em', '', 'エース')] : []), ...(can ? [el('s', '', '★')] : []), ...(run.sp?.k === k && performance.now() < run.sp.to ? [el('u', '', run.sp.n)] : [])); return b;
    }));
  }
  /* 指示の4つ。脚の減りは、進める計算と同じ式で出す */
  const DO = { pull: '先頭で速く走る', go: '集団から逃げる', guard: 'エースの風よけ', rest: '脚をためる' };
  const hear = h => el('b', 'hear ' + (h >= .8 ? 'hi' : h < .6 ? 'lo' : ''), h >= .8 ? 'よく聞く' : h >= .6 ? 'たぶん聞く' : '聞かないかも');
  const row3 = l => { const d = el('div', 'row3'); for (const [t, c, fn, off] of l) { const b = button(t, c, fn); b.disabled = !!off; d.append(b); } return d; };
  const send = (...c) => { run.cmd = c; run.sel = []; run.paused = false; run.kick(); };
  function deck() {
    const d = $('ask'), Q = C.Q, l = r.dash ? [] : run.sel; if (!l.length) {
      const h = el('div', 'hint'), sp = [1, 2, 4], v = meta.fast || 0; h.append(el('b', '', r.dash ? 'もう、指示は届かない。あとは、信じるだけ' : run.paused ? '止まっています' : '部員を押すと、時間が止まって指示が出せる'), el('span', '', r.dash ? 'ゴールの時に見えている順番が、そのまま順位になる。' : '相手の速さ（km/h）。赤は、限界をこえている学校'), foes6());
      d.replaceChildren(h, row3([['全員おまかせ', '', () => send('o', r.ids, 'auto'), r.dash || !r.ids.some(k => r.men[k].mine)], ['速さ ×' + sp[v], '', () => { meta.fast = (v + 1) % 3; keepMeta(); deck(); }], [run.paused ? '進める ▶' : '止める', 'main', () => { run.paused = !run.paused; run.kick(); draw(); }]])); return;
    }
    const one = l.length < 2 && l[0], z = Q.zone(r), i = el('div', 'info'), spell = one && Q.spells(r).find(x => x.who === one), on = k => r.on[k] && r.i <= r.on[k].z, stuck = on('calm') || l.every(k => on('engine') && r.on.engine.who === k);
    i.append(...(one ? [plate(C.by(s, one)), ...r.fx(one, z.ab, l.every(k => r.men[k].order === 'pull') ? 'pull' : 'wait').slice(0, 1).map(t => el('span', 'fx ' + (K.RED[t] ? 'red' : K.GOLD[t] ? 'gd' : 'bl'), K.TRAIT[t].n))] : [el('span', '', l.map(call).join('・') + 'へ')]), ...(one ? [el('span', '', '脚 ' + Math.round(r.men[one].legs))] : []), hear(Math.min(...l.map(k => C.hears(s, r, k)))));
    const sub = el('div', 'abs'); if (spell) { const D = K.SPELL[spell.id], b = button('', 'sp', () => send('s', one)); b.append(el('b', '', '必殺「' + D.n + '」'), el('small', '', '　' + D.t + '。ただし、' + D.w)); sub.append(b); } else if (one) for (const k in C.AB) { const e = el('span', k === z.ab ? 'hot' : '', { sprint: 'スプ', stam: 'スタ', rec: '回復', tech: 'テク' }[k] || C.AB[k]); e.append(letter(C.ab(C.by(s, one), k))); sub.append(e); } else sub.append(el('span', '', '同じ指示を、まとめて出す。数字は、1人ずつの脚の減り'));
    const four = el('div', 'four'), km = Math.min(5, Math.max(1, left())), u = Q.left(r) <= 5 ? 1 : unit(); for (const k in DO) {
      const who = l.filter(x => !Q.cant(r, x, k)), late = k === 'pull' && l.every(x => r.men[x].x < 0), c = Math.round((who.length ? who : l).reduce((a, x) => a + Q.cost(r, x, k), 0) / (who.length || 1) / u * km), back = k === 'rest' && l.some(x => r.men[x].x > 0), b = button('', '', () => send('o', who, k)); b.disabled = stuck || !who.length; b.setAttribute('aria-pressed', l.every(x => r.men[x].order === k));
      b.append(el('b', '', back ? '戻る' : k === 'go' && l.some(x => r.men[x].x > 0) ? '逃げる' : late ? '追う' : Q.ORDER[k]), el('small', '', who.length ? back ? '集団を待つ' : late ? '集団へ急ぐ' : k === 'pull' && who.some(x => !r.men[x].x) ? (v => { const n = Q.ifDrop(r, v); return n.length ? (n.length > 1 ? n.length + '校' : n[0]) + 'が限界' : v1(v) + 'km/hに'; })(Q.ifPull(r, who.filter(x => !r.men[x].x))) : k === 'go' && !r.men[who[0]].x ? v1(Math.max(...who.map(x => Q.ifGo(r, x)))) + 'km/hで' : DO[k] : Q.cant(r, l[0], k)), el('u', c <= 0 ? 'up' : '', Math.round(km) + 'kmで ' + (c ? c < 0 ? '＋' : '－' : '±') + Math.abs(c))); four.append(b);
    }
    d.replaceChildren(i, sub, four, row3([['やめる', '', () => { run.sel = []; run.paused = false; run.kick(); draw(); }], ['おまかせ', '', () => send('o', l, 'auto')], ['エースにする', '', () => send('a', one), !one || one === r.ace]]));
  }
  const scenery = () => { const z = C.Q.zone(r), a = race.end === 'sprint' || race.end === 'flat'; land = { ti: z.ti, ab: z.ab, kind: z.last ? a ? 'town' : 'last' : LAND[z.ti] || 'paddy', env: z.env || r.env, sand: z.ti === '砂の浮いた下り', wind: z.wind }; $('race').dataset.ab = z.ab; };
  function draw() { if (replay()) return; scenery(); $('race').classList.toggle('stop', run.paused); const x = C.Q.LEN && r.km / C.Q.LEN * 100; $('cr').setAttribute('width', x); $('rk').textContent = land.ti; $('rkm').textContent = r.dash ? (r.over ? '最後の直線' : 'あと ' + Math.round(C.Q.left(r) * 1000) + 'm') + '　' + C.Q.place(r) + '番手' : 'あと ' + Math.ceil(left()) + 'km'; $('cur').setAttribute('d', `M${marks()} 0 L${x} 26 V92`); pack(); meter(); squad(); deck(); }
  /* 話す人。森下か、部員 */
  const tell = (t, k = 'mori', n = 4) => { run.hold = n; $('crew').replaceChildren(face(k), el('p', '', t)); };
  /* 1度見た演出は、短くする */
  function seen(k) { const l = meta.saw ??= [], had = l.includes(k); if (!had) { l.push(k); keepMeta(); } return had; }
  /* 漫画の大きな絵。上に顔、下に走る姿。cls=dim（離れていく） */
  async function cutin(k, title, text, { cls = '', p = 'up', look = 'fire', pic, color, mate } = {}) {
    if (replay()) return; showRace(); const c = $('cut'), a = el('div', 'a'), b = el('div', 'b'), h = el('h2'); a.append(img(pic || cut(k, look), pic && 'pic')); if (!pic) { const e = rider4(k); e.dataset.pose = p; if (mate) { const f = rider4(mate); f.dataset.pose = p; f.classList.add('mate'); b.append(f); } b.append(e); } if (color) b.style.setProperty('--c', color); h.append(title); c.className = cls; c.replaceChildren(a, b, h, el('p', '', text)); c.hidden = false; Snd.se(cls === 'dim' ? 'bad' : 'kick'); await wait(seen(k + h.textContent) ? 2100 : 3500); c.hidden = true;
  }
  /* 必殺のほかの大きな絵は、1つの大会で2回まで。同じ種類は1回だけ */
  const roomy = k => !shown3[k] && Object.keys(shown3).length < 2 && (shown3[k] = 1);
  const PLAY = { launch: '発射！', sly: 'すきをついた！', join: '追いついた！', bait: 'おとり成功！', duo: '2人で逃げる！', fan: '斜めの列！' }, dotted = t => t + (/[！。」]$/.test(t) ? '' : '。');
  /* 続けて起きた同じ事は、まとめて言う。2人目からの文を返す */
  const GROUP = { back: 'が、集団に戻った！', gone: 'が、脚を使い切って、隊列から離れた。' };
  function grouped(t, k) { const g = run.grp, w = g && g.t === t && r.km - g.at < 2 ? [...g.w, k] : [k]; run.grp = { t, w, at: r.km }; return w.length > 1 ? call(w[0]) + 'たち' + w.length + '人' + GROUP[t] : ''; }
  /* 起きた事を、順に見せる */
  async function news() {
    for (; run.shown < r.feed.length; run.shown++) {
      const e = r.feed[run.shown], k = e.who, p = land.ab === 'climb' ? 'up' : 'low'; draw();
      if (e.k === 'spell') { await spelled(k, K.SPELL[e.id], call(k) + 'の必殺「' + K.SPELL[e.id].n + '」！　' + (e.t ? dotted(e.t) : '')); continue; }
      if (e.k === 'play') { if (roomy(e.id)) await cutin(k, PLAY[e.id], dotted(e.t.replace(/^[^　]*！　/, '')), { p, mate: e.mate }); else { const b = el('b', '', e.t); $('pop').replaceChildren(b); setTimeout(() => b.remove(), 2600); Snd.se('good'); } tell(dotted(e.t), k); continue; }
      const many = e.k === 'back' ? grouped('back', k) : /隊列から離れた/.test(e.t) ? grouped('gone', k) : ''; if (many) { Snd.se(e.k === 'back' ? 'good' : 'bad'); tell(many, run.grp.w[0]); continue; }
      if (e.k === 'us' && e.hit && roomy('send')) await cutin(k, '飛び出した！', call(k) + T.RIDE[k].go, { p: 'low' }); if (e.k === 'back' && roomy('back')) await cutin(k, '追いついた！', call(k) + (K.BACK[k] || K.BACK.any)); if (e.k === 'spent' && roomy('spent')) await cutin(k, 'あとは、頼む', call(k) + 'は、脚を使い切るまで走った。', { p: 'tired' });
      if (e.k === 'foe' && e.hit && k === race.foe.school && race.foe.pic && roomy('foe')) await cutin(race.foe.key, '仕掛けてきた！', dotted(e.t), { pic: race.foe.pic, color: dot(k) });
      Snd.se(['back', 'got', 'us'].includes(e.k) ? 'good' : ['bad', 'foe'].includes(e.k) ? 'bad' : 'tap'); tell(dotted(e.t), r.men[k] ? k : 'mori', e.k === 'read' ? 6 : 4);
    }
  }
  /* 必殺は、実況の欄と、その部員の札にだけ出す（ユーザー指示。画面いっぱいの絵にしない）。2秒だけ止めて、読めるようにする */
  async function spelled(k, D, t, n = 6) { run.sp = { k, n: D.n, to: performance.now() + 5000 }; Snd.se('kick'); tell(t, k, n); squad(); await wait(2000); }
  /* 必殺が目覚めた時 */
  async function awake(id) { const D = C.styleOf(C.by(s, id)); await spelled(id, D, call(id) + 'の必殺「' + D.n + '」が目覚めた。' + D.t + '。', 7); }
  const paper = (...k) => { const d = el('div'); d.append(...k); $('sheet').replaceChildren(d); $('sheet').hidden = false; };
  /* はじめての大会で1度だけ出す、指示の説明 */
  const howto = () => new Promise(res => {
    const u = el('ul', 'how4'); for (const [b, t] of [['引く', '先頭で速く走る。みんなが疲れる。'], ['飛び出す', '集団から逃げる。追う相手が疲れる。2人だと楽になる。'], ['守る', 'エースの風よけ。遅れたら迎えに行く。'], ['休む', '後ろで脚をためる。'], ['限界', 'ついていける速さ。力と残りの脚で決まる。集団の方が速いと赤くなり、脚が早く減る。'], ['相手の限界', '登りで集団の方が速いと、遅れる。「引く」でふり落とせる。'], ['● と ★', '指示した人と、必殺が使える人。']]) { const li = el('li'); li.append(el('b', '', b), el('span', '', t)); u.append(li); }
    paper(el('h2', '', '好きな時に、好きな人へ'), el('p', '', 'レースは止まらずに進む。部員を押すと時間が止まり、指示が出せる。続けて何人か押せば、まとめて出せる。'), u, el('p', '', 'うちのだれかが、いちばん先にゴールすれば勝ち。何もしなければ、森下の作戦で走る。'), button('スタート', 'go', () => { $('sheet').hidden = true; res(); }));
  });
  /* 残り5kmの1回だけは、必ず選ぶ。だれで・どこから。返すのは [だれ, どこから] */
  const lastAsk = () => new Promise(res => {
    const Q = C.Q, tip = Q.advise(r), T1 = { far: '脚が多く残っている時に強い', mid: '平地の速さで押し切る', near: '最後の速さで抜く。引く人が要る' }; let { who, kick } = tip; const best = k => Math.max(...Object.keys(Q.KICK).map(x => Q.worth(r, k, x, 1.5)));
    const l = [...Q.live(r)].sort((a, b) => best(b) - best(a)).slice(0, 4); if (!l.includes(who)) l.unshift(who); if (Q.live(r).includes(r.ace) && !l.includes(r.ace)) l.splice(-1, 1, r.ace);
    const show1 = () => {
      const a = el('div', 'pick'), b = el('div', 'pick'), m = C.by(s, who), rec = on => on ? [el('em', 'osu', 'おすすめ')] : [], y = $('sheet').firstChild?.scrollTop || 0, opt = (box, on, fn, ...k) => { const e = button('', '', fn); e.setAttribute('aria-pressed', on); e.append(...k); box.append(e); }, ab = (k, id) => { const u = el('u', '', C.AB[k] + ' '); u.append(letter(C.ab(C.by(s, id), k))); return u; };
      for (const k of l) { const x = r.men[k], t = el('span'); t.append(el('b', '', call(k)), el('small', '', (x.x > 0 ? '集団の' + Math.ceil(x.x) + '秒前' : x.x < 0 ? '集団の' + Math.ceil(-x.x) + '秒後ろ' : '集団の中') + '　脚 ' + Math.round(x.legs))); opt(a, k === who, () => { who = k; if (kick === 'bolt' && !Q.bolts(r).includes(k)) kick = 'near'; show1(); }, face(k), t, ab(race.end, k), ...rec(k === tip.who)); }
      for (const k in Q.KICK) { const t = el('span'); t.append(el('b', '', Q.KICK[k].n), el('small', '', T1[k])); opt(b, k === kick, () => { kick = k; show1(); }, t, ab(Q.KICK[k].ab, who), ...rec(who === tip.who && k === tip.kick)); }
      if (Q.bolts(r).includes(who)) { const D = K.SPELL.bolt, t = el('span'); t.append(el('b', '', '必殺「' + D.n + '」'), el('small', '', D.t)); opt(b, kick === 'bolt', () => { kick = 'bolt'; show1(); }, t); }
      paper(el('h2', '', '残り5km。だれで勝負する？'), a, el('h2', '', 'どこから全力で行く？'), b, button('これで行く', 'go', () => { $('sheet').hidden = true; res([who, kick]); })); $('sheet').firstChild.scrollTop = y;
    }; show1();
  });
  /* 区間ごとの景色（way.js の KIND） */
  const LAND = { 川沿いの横風: 'river', 濡れた市街地: 'town', にらみ合い: 'town', 川沿いの一本道: 'river', 裏の峠の入り口: 'forest', '1つ目の峠': 'forest', 最後の峠の入り口: 'forest', 砂の浮いた下り: 'down', 最後の登り: 'last', 石だたみの坂: 'town', 細くなる道: 'town', 海ぞいの長い道: 'river', つづら折りの下り: 'down', パンクの音: 'forest', '2つ目の峠': 'forest', 最後の直線の手前: 'town', 海風の橋: 'river', 最後の直線: 'town' };
  /* 横から見た道の様子。毎コマ way.js が読む */
  function sight() {
    if (!race || !r?.sch || !run || !land.ti || $('race').hidden || $('race').classList.contains('film') || !$('cut').hidden) return null; const Q = C.Q, pos = { [C.US]: middle() }; for (const n in r.sch) pos[n] = r.sch[n].x; for (const x of r.rest) pos[x.n] = x.x;
    return { ...land, id: r.i + land.ti, race, season: raceSeason(), run: !run.paused && $('sheet').hidden, act: r.pace > 3 ? 'go' : '', top: Q.rivals(r).find(n => r.sch[n].x === 0 && r.sch[n].act !== 'sit') || '', pos, us: C.US, color: R.COLOR, alone: !Q.inn(r).length, left: left() };
  }
  function openRace() { $('race').classList.remove('film'); show('race'); for (const k of ['pack', 'pop', 'crew']) $(k).replaceChildren(); $('sheet').hidden = $('cut').hidden = true; course(); draw(); $('race').onclick = e => { if (wake && !e.target.closest('button:not(:disabled)')) wake(); }; }
  /* 開き直して同じ場面から始めるとき、レースの画面を出し直す */
  function showRace() { if (!replay() && $('race').hidden) { Snd.bgm(r.step ? 'climb' : 'race'); openRace(); } }
  async function play3d(o) {
    if (!scene || replay()) return;
    showRace(); $('race').classList.add('film'); if (o.type !== 'lead') Snd.hush(); else Snd.se('kick'); const L = r.out.order.map(x => x[0]), by1 = L[o.rank === 1 ? 1 : o.rank < 4 ? o.rank - 2 : 0], foe = by1 === race.foe.school ? race.foe : { key: 'foe' + L.indexOf(by1) % 4, call: by1, school: by1 }, name = foe.call, me = o.hero ? call(o.hero) : s.name, cams = $('cams');
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    const legs = r.men[o.hero].legs;
    await scene.play({ field: 80, ...o, hero: o.hero && A(o.hero), ace: o.ace && A(o.ace), mate: o.mate && A(o.mate), mateName: o.mate && call(o.mate), env: r.env || 'clear', rival: foe.key, color: R.HUE[foe.school], dye: ['kiryu', 'kamishiro'].includes(foe.key) ? null : R.COLOR[foe.school], dyeTop: R.COLOR[L[0]], se: k => Snd.se(k), rivalName: name, aceName: o.ace ? call(o.ace) : '', meName: me, say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && (c[2] === k || (c[2] === 'M' && k === 'A')), who = k === 'H' ? o.hero : c?.[2] === 'M' ? o.mate : o.ace; if (on) { e.querySelector('img')?.remove(); if (k === 'R') { if (foe.pic) e.append(img(foe.pic)); } else if (who) e.append(img(CUT(who))); e.querySelector('i').textContent = k === 'H' ? me : k === 'R' ? name : call(who); e.querySelector('b').textContent = c[3]; } e.classList.toggle('on', on); } },
      hud: h => { $('left').textContent = h.left === null ? land.ti : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m'; $('gap').textContent = (h.who === 5 ? call(o.ace) + ' ' : '') + (h.over ? h.place + '位' : h.place + '番手') + (h.over || h.lag === null || h.lag < .05 ? '' : '　先頭と ' + h.lag.toFixed(1) + ' 秒'); Snd.ride({ v: h.v, legs, left: h.left }); } });
    Snd.ride(null); $('race').classList.remove('film');
  }
  const ENV = { rain: '空は低い。ゴールまで、雨が降り続くらしい。', fog: '道は霧で、20メートル先が見えない。', high: '標高が高い。いつもより、息が浅くなる。', sunset: 'ゴールは夕方。最後の道は、西日に染まる。' };
  async function runRace(id) {
    race = C.course(s, id); const F = race.foe; if (race.big && !s.vs[F.id]) await say(race.way === 'own' ? 'pass' : season(C.month(s.t)), F, [F.school + 'のジャージが、近づいてきた。', F.meet]);
    const pre = C.survey(s, id, rng); if (race.big) await versus(id, pre); const [, line, gear, plan] = await input(() => lineup(id, pre)); if (!C.GEAR[gear] || (plan && !C.Q.PLAN[plan])) must([], 0); r = C.start(s, id, line, rng, pre, gear, plan);
    const fin = s.team.filter(m => C.ending(s, m)), top = fin.find(m => m.id === s.capt) || fin[0]; land = {}; if (top) await say(id === 'nat' ? 'camp' : season(C.month(s.t)), top.id, (T.LASTRUN[top.id]?.pre || T.LASTRUN.any[s.y % 3].pre)[id]);
    await say(id === 'nat' ? 'camp' : season(C.month(s.t)), 'mori', [ENV[r.env] || ['空は晴れ。風は、少しだけ。', '雲が、ゆっくり流れている。走るには、いい日だ。', 'よく晴れた。ゴールの旗が、小さくゆれている。'][(s.y + s.results.length) % 3], ...(s.results.length || s.y > 1 ? [] : ['「全部の学校が、1つの集団で走ります。最後の5kmで、エースが勝負します」', '「それまでは、みんなでエースを風から守って、脚を残します。脚は、走るための元気です」', '「何もしなければ、わたしの作戦で走ります。監督は、好きな時に、好きな人へ指示を出してください」']), ['「無線、つながってます。…監督、みんなを、お願いします」', '「無線、よし。補給、よし。…わたしの心臓だけ、よくないです」', '「みんな、こっちを見てます。監督、何か言ってあげてください」', '「記録帳、新しいページを開きました。いい字で書けますように」'][(s.y + s.results.length + 3) % 4]]);
    await drive();
    const out = C.finish(s, r, rng);
    if (r.hero) await play3d({ type: 'self', hero: r.hero, mate: !r.held && r.mate, rank: out.rank, from: out.rank, sprint: race.end !== 'climb', ...C.Q.gaps(r) });
    leaveRace(); await result(out); race = r = run = null; land = {}; await after(out);
  }
  const leaveRace = () => { if (!replay()) { $('race').onclick = null; Snd.ride(null); Snd.bgm('result'); } };
  /* スタートからゴールまで。監督がした事を [歩数, 何, …] で1つずつ残す（o 指示・a エースを替える・s 必殺・fin 残り5km・- 区間の変わり目・end ゴール）。
     開き直すと、同じ歩数まで表示なしで進めて、同じ事をする */
  /* 何も起きていない間は、2倍の速さで進める：全員が集団にいて、指示も、相手の動きも、終わりの15も遠い */
  const quiet = () => r.km < 25 && !run.sel.length && r.ids.every(k => r.men[k].out || !r.men[k].x && !r.men[k].mine) && C.Q.rivals(r).every(n => !r.sch[n].x && r.sch[n].act === 'sit' && !r.sch[n].next);
  async function drive() {
    const Q = C.Q, now = () => Math.round(r.km / Q.STEP), told = new Set(), fill2 = t => fill(t).replace('{H}', () => call(r.hap?.who || r.ace)); let at1 = 0; shown3 = {}; run = { sel: [], paused: false, cmd: null, shown: 0, hold: 0, zone: -1, kick() {} };
    const nap = t => new Promise(res => { const id = setTimeout(res, t); run.kick = () => { clearTimeout(id); res(); }; });
    async function live() {
      showRace(); if (run.zone < 0) { if (!seen('free')) await howto(); tell('「無線、つながってます。監督、みんなをお願いします」'); }
      for (;;) {
        await news(); draw(); if (!$('crew').firstChild) tell(Q.hint(r) || '「みんな、いい感じです」'); if (run.cmd) { const c = run.cmd; run.cmd = null; return [now(), ...c]; } if (r.over) return [now(), 'end']; if (r.i !== at1) return [now(), '-'];
        if (r.i === r.beats.length && !r.fin) { Snd.bgm('climb'); Snd.ride(null); return [now(), 'fin', ...await lastAsk()]; }
        if (run.paused) { Snd.ride(null); await new Promise(res => { run.kick = res; }); continue; }
        Snd.ride({ v: 5 + r.pace, legs: Math.round(r.men[r.ace].legs), left: null }); const calm = quiet(); await nap(850 / [1, 2, 4][meta.fast || 0] / (calm ? 2 : 1)); if (run.paused || run.cmd) continue;
        const w = C.tick(s, r); if (w) { draw(); await awake(w); } if (r.z0 !== run.zone) { run.zone = r.z0; const b = r.beats[r.z0]; tell(b ? b.hap && !r.hap.who ? b.ti : fill2(b.say[0]) : race.last || fill(R.FINAL[race.end].say), 'mori', 6); } else if ((run.hold -= calm ? .5 : 1) <= 0) { const h = Q.hint(r); if (h) tell(h, 'mori', 6); }
      }
    }
    for (;;) {
      const re = replay(), [n, k, a, b] = await input(live); if (!(n >= now() && n <= Q.LEN / Q.STEP)) must([], 0); while (now() < n) C.tick(s, r); let no = [];
      if (k === 'end') { if (!r.over) must([], 0); break; } if (k === '-') at1 = r.i; else if (k === 'o') { if (!Array.isArray(a) || !a.every(x => r.men[x]) || !(Q.ORDER[b] || b === 'auto')) must([], 0); no = C.order(s, r, a, b); } else if (k === 'fin') { if (!r.men[a] || !(Q.KICK[b] || b === 'bolt')) must([], 0); Q.decide(r, { who: a, kick: b }); } else if (!r.men[a]) must([], 0); else if (k === 'a') Q.setAce(r, a); else if (Q.spells(r).some(x => x.who === a)) Q.cast(r, a); else must([], 0);
      if (re) { run.shown = r.feed.length; run.zone = r.z0; at1 = r.i; continue; }
      if (no.length) { Snd.se('bad'); tell(no.map(call).join('と') + 'は、うなずかない。指示を聞かなかった。', no[0]); } else if (k === 'a') tell(call(a) + 'をエースにした。森下が、みんなに伝えた。', a); else if (k === 'fin') tell('「最後まで、指示は出せます。『引く』の人がいると、' + call(a) + 'さんが楽になります」', 'mori', 6);
      else if (k === 'o' && b !== 'auto' && !told.has(a[0])) { const m = C.by(s, a[0]), x = C.recall(r, m, Q.zone(r).ab), T1 = T.RIDE[m.id]; told.add(m.id); tell(x ? T1[x[0]].replace('{k}', x[1]) : T1[b === 'go' ? 'go' : b === 'rest' ? 'save' : 'keep'], m.id); } else if (k === 'o') tell(b === 'auto' ? '「ここからは、わたしの作戦で走ります」' : a.map(call).join('と') + 'が、うなずいた。', b === 'auto' ? 'mori' : a[0]);
    }
    if (replay()) return; const at = Q.place(r); draw(); tell(at < 2 ? call(r.hero) + 'が、先頭で最後の直線へ！' : call(r.hero) + 'が、' + at + '番手で最後の直線へ！', r.hero); await wait(1600); Snd.ride(null); const h = r.hero, pal = r.train.reduce((a, k) => !a || C.bond(s, k, h) > C.bond(s, a, h) ? k : a, ''), duo = pal && !r.held && C.bond(s, pal, h) >= C.DUO; r.mate = pal;
    if (r.held) await cutin(h, '前のまま、来た！', '前で逃げていた' + call(h) + 'が、' + call(r.held) + 'より先に、最後の直線へ入ってきた。', { p: 'low' }); else if (pal) await cutin(duo ? pal : h, duo ? P[pal].duo : '託された', duo ? call(pal) + P[pal].last : r.train.map(call).join('・') + 'が、残りの脚を全部、' + call(h) + 'の前で使った。'); else if (!scene) await cutin(h, '踏み切った！', 'ゴールの線が見える。もう、だれも声を出していない。');
  }
  /* 大会の目あて。部が残る4位と、全国へ行く3位は別々に出す */
  function aims(o) {
    const D = R.RACES[o.id], u = el('ul', 'aims'), put = (ok, n, t) => { const li = el('li', ok ? 'ok' : ''); li.append(el('i', '', ok ? '○' : '×'), el('span', '', n), el('b', '', t || (ok ? '届いた' : '届かず'))); u.append(li); };
    if (s.ch) { put(o.good, '目標の' + D.goal + '位以内'); if (o.id === 'pref') put(o.rank <= C.NAT, C.NAT + '位以内で、夏の全国へ'); if (D.big) put(C.goalOf(s).ok(s), '今年の目標「' + C.goalOf(s).goal + '」', C.goalOf(s).ok(s) ? '' : 'まだ'); } else if (!D.keep) put(o.good, '目標の' + D.goal + '位以内'); else { const k = o.rank <= C.KEEP; if (o.id !== 'pref') put(k || s.f.keep, C.KEEP + '位以内で、部が残る', !k && s.f.keep && 'もう決まっている'); if (o.id === 'pref') put(o.rank <= C.NAT, C.NAT + '位以内で、夏の全国へ'); }
    return u;
  }
  /* 1人ずつの働き */
  const ACT = { pull: '集団を引いた', chase: '前を追った', ally: 'ほかの学校と逃げた', send: '前へ飛び出した', fetch: '仲間を助けに行った' };
  function did(o, w) {
    const g = []; for (const a of w.acts) { const ally = (a.as || a.k) === 'ally', k = ally ? 'send' : a.as || a.k, q = g.find(q => q.k === k && (k === 'send' ? q.i >= a.i - 1 : 1)); if (!q) g.push({ k, ally, i: a.i, l: [a.ti] }); else { q.i = a.i; q.ally ||= ally; if (!q.l.includes(a.ti)) q.l.push(a.ti); } } const x = g.map(({ k, l, ally }) => k === 'send' && l.length > 1 ? '「' + l[0] + '」で飛び出して、「' + l.at(-1) + '」まで' + (ally ? 'ほかの学校と' : '') + '前を走った' : '「' + l.join('」「') + '」で' + ACT[ally ? 'ally' : k]); if (w.back) x.push('1人で追って、集団に戻った'); else if (w.fell) x.push('途中で、集団から離れた'); if (w.guard) x.unshift('エースを、' + Math.round(R.RACES[o.id].km / o.segs.length * w.guard) + 'km守った'); if (w.gave) x.push('最後に' + call(w.gave) + 'を送り出した'); if (w.duel) x.push('最後の5kmを、勝負した'); if (w.held) x.push('前で逃げ続けて、うちで最初にゴールした'); return x.join('。') || '集団の中で、風を分け合った';
  }
  /* 区間ごとの、集団の速さに足りなかった力。いちばん苦しかった所と、その理由 */
  function losses(o) {
    const w = C.worst(o), m = w.id && call(w.id), max = Math.max(12, ...o.segs.map(x => x.lack)), g = el('div', 'loss');
    if (o.segs[0]?.kv) return speeds(o); // 前の版の保存には速さが無い
    o.segs.forEach(x => { const d = Math.round(x.lack), e = el('div', !d ? 'up' : x === w ? 'w' : ''), b = el('i'); b.style.height = 4 + x.lack / max * 60 + 'px'; e.append(el('b', '', d || '○'), b, el('small', '', x.end ? x.ti : C.ZONE[x.ab])); e.setAttribute('aria-label', x.ti + '、' + (d ? d + '足りなかった' : '足りていた')); g.append(e); });
    const WHY = { deaf: () => '指示が、' + m + 'に届かなかった。信頼が上がると、届きやすくなる。', tired: () => '入る前から、脚が' + Math.round(w.leg) + 'しか残っていなかった。', weak: () => 'うちの「' + C.AB[w.ab] + '」は、平均 ' + grade(w.v) + '。6校は ' + grade(w.foe) + 'くらい。' };
    return card('いちばん苦しかった所', g, el('p', '', Math.round(w.lack) ? '「' + w.ti + '」。' + WHY[C.reason(w)]() : 'どの区間も、集団の速さについていけた。'), el('p', 'soft', '棒は、集団の速さに足りなかった力。○は足りていた所'));
  }
  /* 区間ごとの、集団の速さとエースの限界。赤は、限界をこえた所 */
  function speeds(o) {
    const g = el('div', 'spd'), w = o.segs.filter(x => x.kv).reduce((a, x) => x.kv - x.kl > a.kv - a.kl ? x : a), d = w.kv - w.kl, top = o.work.filter(w => w.push > .2).sort((a, b) => b.push - a.push)[0]; g.append(el('small', '', ''), el('small', '', '集団'), el('small', '', 'エースの限界'));
    for (const x of o.segs) if (x.kv) g.append(el('span', '', x.ti + (x.end ? '（最後）' : '')), el('b', 'n', v1(x.kv)), el('b', +v1(x.kl) < +v1(x.kv) ? 'x' : '', v1(x.kl)));
    return card('区間ごとの速さ（km/h）', g, el('p', '', d > .05 ? 'いちばん苦しかったのは「' + w.ti + '」。エースの限界を、' + v1(d) + 'km/h こえていた。' + (w.leg < 40 ? '脚が残っていなかった。' : '「' + C.AB[w.ab] + '」が伸びると、限界が上がる。') : 'どの区間も、エースは限界の中で走れた。'), ...(top ? [el('p', '', call(top.id) + 'が引いて、集団をいちばん速くした（' + top.pushAt + '　＋' + v1(top.push) + 'km/h）。')] : []));
  }
  /* 着いた順。上の6校と、うち */
  function goals(o) { const u = el('ol', 'goal'); o.order.forEach((n, i) => { if (i > 5 && n !== C.US) return; const li = el('li', n === C.US ? 'me' : ''), c = el('i'); c.style.background = dot(n); li.append(el('b', '', i + 1), c, n === C.US ? 'うち' + (o.ace ? '（' + call(o.ace) + '）' : '') : n + (n === o.foe.school ? '（' + o.foe.call + '）' : '')); u.append(li); }); return u; }
  function logs(o) { const u = el('ul', 'logs'), l = []; for (const [a, t] of o.log) { const [, w, x] = /^([^、]+)(が、集団(?:から遅れた|に戻った))$/.exec(t) || [], q = x && l.find(q => q[0] === a && q[2] === x), y = /^(.+)を、つかまえた$/.exec(t)?.[1], z = y && l.findLast(e => e[0] === a && e[1] === y + 'が、飛び出した'), v = z && l.find(e => e[0] === a && e[3] === y); if (v) { l.splice(l.indexOf(z), 1); v[1] = y + 'の飛び出しを、' + ++v[4] + '回つかまえた'; } else if (z) { z[1] = y + 'の飛び出しを、つかまえた'; z[3] = y; z[4] = 1; } else if (q) q[1] = q[1].slice(0, -x.length) + '・' + w + x; else l.push([a, t, x]); } l.forEach(([a, t], i) => { const li = el('li'); li.append(el('b', '', l[i - 1]?.[0] === a ? '' : a), el('span', '', t)); u.append(li); }); return u; }
  function result(o) {
    if (replay()) return;
    return new Promise(res => {
      show('result'); const top = el('div', 'top' + (o.good ? '' : ' sad')); top.style.backgroundImage = scape(); const big = el('p', 'big' + (o.rank === 1 ? ' w' : ''), o.rank), tl = el('ol', 'pts2'); big.append(el('small', '', '位／' + o.of + '校')); const gl = R.RACES[o.id].goal;
      top.append(...(o.ace ? [img(cut(o.ace, o.good ? 'smile' : 'sad'), 'me')] : []), el('h2', '', o.name.split('　')[0]), big, ...(o.lack > 0 ? [el('span', 'lack', gl + '位まで ' + o.lack + '秒')] : []));
      o.work.forEach(w => { const li = el('li', 'wk'), q = el('span', '', did(o, w)), m = C.by(s, w.id), n = el('b', '', m ? '' : call(w.id)); if (m) n.append(plate(m), el('small', '', m.grade + '年')); for (const x of o.grew[w.id] || []) n.append(' ', el('em', '', C.AB[x.b] + ' +' + x.n)); q.prepend(n); li.append(face(w.id), q); tl.append(li); });
      const hw = [], add = (t, ...b) => { const c = card(t, ...b); c.classList.add('hwc'); hw.push(c); }; if (o.old) add('前の宿題' + (o.old.done[0] && o.old.done[1] ? '　全部できた！' : ''), tasks(o.old, 1), ...(o.old.done[1] ? [el('p', 'soft', '1つできるごとに、全員の気持ちと評判が上がる')] : [])); if (o.hw) add('次の大会までの宿題', tasks(o.hw), el('p', 'soft', '①は個人練習で選べる。②は「' + R.RACES[o.hw.race].name.split('　')[0] + '」で'));
      $('result').replaceChildren(top, card('', aims(o), el('p', '', verdict(o))), card('着いた順', goals(o)), card('この大会で起きた事', logs(o)), losses(o), ...hw, ...(o.clip ? [clip(o.clip)] : []), card('走った部員の働き', tl), button(o.hw ? '宿題をもらう' : '次へ', 'go push', res));
    });
  }
  const verdict = o => o.rank === 1 ? '緑のジャージが、いちばん高い所に立った。' : o.id === 'pref' ? (o.rank <= 3 ? '3位以内。夏の全国への切符をつかんだ！' : o.good ? '4位。全国には1つ足りなかった。' + (s.ch ? 'この1つが、遠い。' : 'でも、部を残す条件は満たした。') : '3位以内には届かなかった。3年生の全国は、ここで終わった。') : o.id === 'nat' ? (o.good ? '全国の舞台で、最後まで戦った。山あいの学校の名前が、場内に流れた。' : '全国は遠かった。それでも、全員がゴールまで走りきった。') : R.RACES[o.id].keep ? (o.good ? '県で' + o.rank + '位。もう、弱い学校とは呼ばれない。' : '4位以内には届かなかった。何が足りないかは、もう分かっている。') : o.id === 'last' ? (o.good ? '3年生の最後のゴールに、緑のジャージが間に合った。' : '小さな大会の、大きな区切り。3年生が、最後のゴールを越えた。') : o.good ? '小さな大会の、小さな手ごたえ。' : '思ったようには、走れなかった。';
  async function after(o) {
    const nth = (s.y + s.results.length) % 3, bg = season(C.month(s.t)), F = R.RACES[o.id].big && o.foe, v = F && s.vs[F.id]; if (F) await say(bg, F, [F[o.won ? 'lose' : 'win'][(o.won ? v.l + v.w : v.l) % 2], ...(F.grade > 2 && o.id !== 'spring' ? [F.call + 'たち3年生は、この夏で引退する。' + (v.w + v.l > 1 ? 'うちとは、' + v.w + '勝' + v.l + '敗だった。' : ''), F.bye[+(v.w >= v.l)]] : [])]);
    const kn = o.tips.filter(t => !t.done); if (kn.length) await say(bg, 'mori', [s.y < 2 && s.results.length < 2 ? '「大会で、コツをつかんだ人がいます。3つたまると、特性になります」' : ['「記録帳から、いい所だけ抜き出しました」', '「今日、コツをつかんだのは、この人たちです」', '「走りながら、覚えたこともあるみたいです」'][nth], kn.reduce((d, t) => { const r = el('div', 'kn'); r.append(el('b', '', call(t.id)), el('span', '', K.TRAIT[t.k].n), el('i', '', '●'.repeat(t.n) + '○'.repeat(3 - t.n))); if (t.n > 2) r.append(el('small', '', 'あとは大会で：' + K.TRAIT[t.k].do)); d.append(r); return d; }, el('div'))]); for (const t of o.tips) if (t.done) await tipped(t);
    if (o.broke) await big(o.broke.id, 'ok', '壁をこえた！', T.CARD[o.broke.id].done.up, what('「' + C.AB[o.broke.k] + '」の限界が上がった', 'まだ、伸びる')); if (o.turned) await big(o.turned.id, 'ok', '乗りこえた！', T.CARD[o.turned.id].done.up, what('「' + K.BLUE[o.turned.k].n + '」', '赤い特性「' + K.RED[o.turned.red].n + '」が、青に変わった。' + K.BLUE[o.turned.k].t)); if (o.slip) await slipped(o.slip);
    if (o.ace && C.by(s, o.ace) && !C.ending(s, C.by(s, o.ace))) await say(bg, o.ace, [(o.good ? '@smile' : '@sad') + P[o.ace][o.good ? 'win' : 'lose'][nth]]);
    const said = new Set(); for (const m of s.team.filter(m => C.ending(s, m)).sort((a, b) => (b.id === s.capt) - (a.id === s.capt))) { const L = T.LASTRUN[m.id] || T.LASTRUN.any[s.y % 3], l = o.line.includes(m.id) ? L.rode[+!o.good] : L.sat; if (!said.has(l)) await say(bg, m.id, l); said.add(l); }
    const hero = o.bold.find(b => b.ok && b.id !== o.ace && C.by(s, b.id)); if (hero) await say(bg, hero.id, ['@smile' + P[hero.id].win[nth], '指示は、聞かなかった。それでも、あの動きが順位を上げた。…叱るか、ほめるか、少し迷った。']);
    const out = s.team.find(m => m.out > 1 && !m.hurt && !C.ending(s, m)); if (out) await say('school', out.id, T.BENCH[nth]);
    if (!s.ch && o.id !== 'pref' && R.RACES[o.id].keep && o.rank <= C.KEEP && s.results.filter(x => R.RACES[x.id].keep && x.rank <= C.KEEP).length === 1) await say('school', 'agent', ['職員室の前で、教頭先生が立ち止まった。', '「…' + o.rank + '位、ですか。約束は守ります。3月の廃部の話は、なしにしましょう」']);
    if (o.id === 'pref' && o.rank <= 3) await say('school', 'mori', ['「全国です！　監督、わたしたち、全国に行くんです！」', '記録帳の上に、涙が落ちて、字がにじんだ。']);
  }

  /* 止まった日の運命を見せる。話をしたら true（ふだんの話は、その日は出さない） */
  async function fated(f) {
    const bg = season(C.month(s.t)), n = call(f.id), ab = C.AB[f.k], up = () => f.to - f.mid < 1 ? what('「' + ab + '」は、いまの限界', '大会で殻をやぶれば、まだ伸びる。ほかの力は伸びた') : what('「' + ab + '」　' + Math.floor(f.mid) + ' → ' + Math.floor(f.to), C.by(s, f.id).sp > 1.6 && s.t > 1 ? '天才の伸び方だ' : '一気に、伸びた'), out = f.late ? '県予選には、間に合わない' : '県予選には、間に合う';
    if (f.d === 'spark') { await big(f.id, 'ok', 'ひらめいた！', T.CARD[f.id].done.up, up()); return true; }
    if (f.d === 'dare') { await say(bg, f.id, ['{P}が、裏の峠を1人で登っていく。頂上で、森下が時計を見ている。', '成功の見込みは、' + Math.round(f.p * 100) + '%。…影が、最後の曲がり角に見えた。']); await (f.ok ? big(f.id, 'ok', '峠をこえた！', T.CARD[f.id].done.up, up()) : big(f.id, 'hurt', '頂上の手前で、転んだ…', T.CARD[f.id].done.hurt, what('1か月半、休む', out))); return true; }
    if (f.d === 'crash') { if (f.ok) await say(bg, f.id, ['@sad 下り坂で、{P}の前輪がすべった。', '!「…だいじょうぶです。ひじを、すりむいただけ」', stamp(undefined, 'けがは、なかった（見込みは' + Math.round(f.p * 100) + '%だった）')]); else await big(f.id, 'hurt', n + 'が、落車した…', T.CARD[f.id].done.hurt, what('1か月半、休む', out)); return true; }
    if (f.d === 'fight') { await say('school', f.id, f.with ? ['@sad 部室の戸が、大きな音で閉まった。{P}と' + call(f.with) + 'が、言い合いになっている。', '理由は、だれも話さない。' + call(f.with) + 'は、先に帰った。', stamp(undefined, n + 'と' + call(f.with) + 'の仲が、大きく下がった。全員の気持ちも下がった')] : ['{P}が、だれとも話さない。']); return true; }
    if (f.d === 'flu') { await say('school', f.id, ['@sad {P}が、毛布にくるまっている。せきが、部室の外まで聞こえる。', stamp(undefined, n + 'の体力が、大きく減った。全員も疲れた')]); return true; }
  }
  /* 5月：1か月の記録で、だれが伸びる子かが分かる */
  async function records1() { const l = [...s.team].sort((a, b) => b.sp - a.sp), a = l[0], z = l.at(-1); await say('school', 'mori', ['「1か月、全員の記録をつけてみました。…これ、見てください」', '「{P}さんの線だけ、角度が違うんです。測りまちがいかと思って、3回測りました」'], undefined, a.id); await big(a.id, 'ok', call(a.id) + 'は、天才だ', T.CARD[a.id].done.up, what('伸びやすさ「天才」', '同じ練習でも、ほかの人よりずっと大きく伸びる')); await say('school', 'mori', ['@sad 「{P}さんは、…時間がかかりそうです。本人には、言わないでください」', stamp(undefined, '全員の伸びやすさは、選手データで見られる')], undefined, z.id); }
  /* 県予選のあと。3位以内なら夏は続く。届かなければ、3年生はその日で引退する */
  async function summer() {
    const o = s.results.at(-1), ok = o.rank <= C.NAT, old = s.team.filter(m => m.grade > 2), bg = season(C.month(s.t)), lead = [...s.team].sort((a, b) => b.sp - a.sp)[0], tot = m => C.overall(m), was = m => { const x = { ...m, base: m.from, tr: m.tr }; return C.overall(x); };
    if (ok) await say(bg, 'mori', ['「全国です…！　監督、わたしたちの夏、まだ終わりません！」']);
    else { await say(bg, 'mori', ['@sad 掲示板の前から、人がいなくなった。', '@sad 「…全国は、上の3校です。3年生は、これで引退になります」']); for (const m of old) await say(bg, m.id, (T.LASTRUN[m.id] || T.LASTRUN.any[0])[o.line?.includes(m.id) ?? !m.hurt ? 'rode' : 'sat'][o.line?.includes(m.id) ?? !m.hurt ? 1 : 0]); if (C.by(s, 'ace')) await say('pass', 'ace', T.RETIRE.slice(0, 2)); }
    await input(() => new Promise(res => {
      meta.tries = (meta.tries || 0) + 1; meta.best = Math.min(meta.best || 99, o.rank); keepMeta(); const top = el('div', 'top' + (ok ? '' : ' sad')), big1 = el('p', 'big' + (o.rank === 1 ? ' w' : ''), o.rank), u = el('ul', 'cal'); big1.append(el('small', '', '位（県予選）')); top.append(img(cut(old[0]?.id || s.capt, ok ? 'smile' : 'sad'), 'me'), el('h2', '', ok ? '夏は、まだ終わらない' : old.map(m => call(m.id)).join('と') + 'の夏が終わった'), big1);
      [...s.team].sort((a, b) => tot(b) - was(b) - tot(a) + was(a)).forEach(m => { const li = el('li', m === lead ? 'maj' : ''); const bk = VK.reduce((a, k) => C.Q.gainV(k, C.ab(m, k) - m.from[k]) > C.Q.gainV(a, C.ab(m, a) - m.from[a]) ? k : a); li.append(el('span', '', call(m.id)), el('span', '', C.pace(m) + (m.hurt ? '・けが' : '') + '　' + C.AB[bk] + ' ' + fresh(bk, m.from[bk]) + '→' + fresh(bk, C.ab(m, bk)) + 'km/h'), el('b', '', '★' + Math.round(was(m)) + ' → ' + Math.round(tot(m)))); u.append(li); });
      $('result').replaceChildren(top, card(ok ? '全国への切符を、つかんだ' : o.lack > 0 ? '3位まで、あと' + o.lack + '秒だった' : '3位には、届かなかった', el('p', '', 'ここまで' + meta.tries + '回、いちばん良い順位は' + meta.best + '位。'), el('p', 'soft', 'だれが天才かは、毎回変わる。')), card('4月から、どれだけ伸びたか', u), card('この3か月', story()), button('もう1度、4月から', 'go push', () => res(0))); show('result');
    }));
  }

  /* ---------- 札1枚ぶん ---------- 月の初めなら個人練習を決める → 札で進む → 半月の終わりなら大会か出来事 */
  async function turn() {
    if (!s.set) {
      if (s.t === 2 && !s.f.rec1) { await records1(); s.f.rec1 = 1; }
      for (const x of C.seniors(s)) await career(x);
      if (s.t === C.SCOUT && s.sent !== s.y) await scouting();
      const fund = C.funds(s); if (fund) { const l = await input(() => shop(fund)); if (l.length !== fund || new Set(l).size !== fund || l.some(k => !C.sale(s).includes(k))) must([], 0); C.buy(s, l); }
      C.open(s, rng);
      if (s.skip) C.assign(s, C.same(s), s.power);
      else { const v = await plan(); if (!C.POWER[v[2]]) must([], 0); s.pair = v[3] || null; C.assign(s, v[1], v[2]); if (v[0] === 'skip') { s.skip = 1; s.sum = []; s.from = {}; s.star = null; } } // skip=次の大会まで、札もおまかせ
    }
    C.deal(s, rng); const n = s.skip ? C.autoCard(s) : await input(choose); must(s.hand, n % 10); C.play(s, n); const t = C.run(s, rng), f = C.fate(s, rng); if (f) { if (f.mid - f.from >= .5 && (!t.star || t.star.type === 'up')) t.star = { p: 7, type: 'lead', id: f.id, k: f.k, from: f.from, to: f.mid }; const a = t.aim[f.id]; if (a[0] === f.k) a[2] = f.to; } const id = C.due(s) && C.raceAt(s.t, s), hurt = t.star?.type === 'hurt'; let days = 0;
    if (s.sum) { s.sum.push(...t.up); for (const k in t.aim) { const a = t.aim[k], o = s.from[k]; if (o && o[0] === a[0]) a[1] = o[1]; s.from[k] = a; } if (t.home) s.from.home = 1; if (t.star && !(s.star?.p > t.star.p)) s.star = t.star; if (id || hurt) { days = 1; t.up = s.sum; t.star = s.star; t.home = s.from.home; s.sum = null; } } // 続けて進めている間は、大会の前（かけがの時）にまとめて見せる
    if (!s.sum) { const m = f?.hurt && C.by(s, f.id), h = m?.hurt; if (m) m.hurt = 0; await trained(t, days); if (m) m.hurt = h; } /* 転ぶ場面より先に「けが」と出さない */ const told = f && await fated(f);
    const wall = t.wall.find(w => C.by(s, w.id) && C.work(C.by(s, w.id)) === w.k); if (wall && !s.skip) await say(season(C.month(s.t)), 'mori', ['「{P}さんの' + C.AB[wall.k] + '、ここが限界みたいです。…でも、大会で1つ殻をやぶれば、まだ伸びます」', stamp(undefined, '壁をこえるには：' + K.WALL[wall.k])], undefined, wall.id);
    if (t.tip) { if (t.tip.done) await tipped(t.tip); else await say('school', t.tip.id, [stamp(undefined, call(t.tip.from) + (t.tip.met ? 'が、道の横で走り方を見せてくれた。' : 'と組んだ1か月。') + tipLine(t.tip))]); } if (t.slip) await slipped(t.slip); if (hurt) s.skip = 0; const met = told || s.day.d === 'drill' || s.skip ? null : C.stopOf(s, rng); if (met) await stop(met); if (s.day.d === 'drill' || s.day.pro) await drilling(s.day.pro, s.day.who); await care();
    if (!C.due(s)) return;
    if (id) { s.skip = 0; await runRace(id); if (id === 'pref') { await summer(); return 'end'; } } else { if (C.campAt(s)) await camping(); const e = C.eventOf(s, rng); if (e) await event(e); }
    if (s.t === 9) { const o3 = s.team.filter(m => m.grade > 2)[0]; if (C.by(s, 'ace')) await say('pass', 'ace', T.RETIRE); else if (s.y > 1 && o3) await say('pass', o3.id, T.RETIRE2[s.y % 3]); C.retire(s); }
    C.next(s);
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
    const l = C.careers(s, x, rng), o = await say('autumn', x.id, ['夏に引退した{P}が、部室の前で待っていた。進路の話だ。', T.JOB[x.wish].want, ['「監督は、どう思いますか」', '「まだ、だれにも言ってないんです」', '「反対されたら、考え直します。…少しだけ」'][(s.y + s.left.indexOf(x)) % 3]], l.map(k => ({ t: '「' + T.JOB[k].n + '」をすすめる' + (k === x.wish ? '（本人の希望）' : ''), k, up: '来年から、道で会うと：' + T.JOB[k].t[0] + (k === x.wish ? '。1年早く一人前になる' : '') }))); C.hire(s, x, o.k);
    if (!replay()) Snd.se('good'); await say('autumn', x.id, ['@smile' + (o.k === x.wish ? ['「…はい。監督に、そう言ってほしかったんです」', '「それ、ずっと言えなかったやつです」。{P}は、やっと息をついた。', '{P}は何も言わずに、かばんから折り目のついた案内を出した。もう、調べてあった。'][(s.y + s.left.indexOf(x)) % 3] : ['{P}は、しばらく窓の外を見て、うなずいた。「…考えてなかった。でも、やってみたいです」', '「そんなふうに見えてたんですか」。{P}は、少し笑って、その名前をノートに書いた。', '「一晩、考えさせてください」。次の朝、{P}は同じ場所で待っていた。「やります」'][(s.y + s.left.indexOf(x)) % 3]), stamp(undefined, call(x.id) + 'は、春から「' + T.JOB[o.k].n + '」になる。')]);
  }
  /* 夏と冬の合宿。3日とも、練習と組む2人の札を1枚ずつ選ぶ */
  async function camping() {
    const D = T.CAMP[C.campAt(s)], picks = [];
    /* 選んだ札で、最後に何が付きそうか */
    const see = k => {
      if (k === 'rest') return '全員の体力と気持ちが戻る。コツと仲には、つながらない'; const e = C.campEnd(s, [...picks, k]), n = id => call(id), kn = x => '「' + K.BLUE[x].n + '」のコツ'; if (e.k) return e.ids.length ? e.ids.map(n).join('と') + 'が、' + kn(e.k) + 'を2つつかむ' + (picks.length < 2 ? '。明日も重ねれば、もう1人' : '') : kn(e.k) + 'は、もう要る人がいない';
      if (e.all) return '3日とも違う練習。全員の仲が深まる'; if (picks.length > 1) return '力は伸びるが、コツは付かない'; const f = C.campEnd(s, [...picks, k, k]); return f.ids.length ? '明日も「' + C.AB[k] + '」なら、' + n(f.ids[0]) + 'が' + kn(f.k) + 'を2つつかむ。3日とも変えれば、全員の仲が深まる' : '3日とも変えれば、全員の仲が深まる';
    };
    while (picks.length < 3) {
      const l = C.campHand(s, picks, rng), c = must(l, await input(() => new Promise(res => {
        let on = -1; const hd = el('div', 'sh1 low'), days = el('div', 'nights'), w = el('p', 'word'), g = el('div', 'tools camp'), go = button('', 'go push', () => res(on)), hp = 100 - s.team.reduce((a, m) => a + C.shown(m), 0) / s.team.length;
        hd.style.backgroundImage = `linear-gradient(#0000 30%,#0009),url(bg_${D.bg}.jpg)`; hd.append(el('small', '', D.name + '　3日のうち' + (picks.length + 1) + '日目'), el('b', '', '今日は、何をする？'));
        [0, 1, 2].forEach(i => { const k = picks[i]; days.append(el('span', k ? 'ok' : i === picks.length ? 'on' : '', (i + 1) + '日目　' + (k ? SHORT[k] : i === picks.length ? '今日' : '—'))); });
        const draw = () => {
          g.replaceChildren(...l.map((c, i) => { const b = button('', on === i ? 'sel' : '', () => { on = i; draw(); }), two = el('div', 'duo'), rest = c.k === 'rest'; two.append(...c.two.map(id => face(id))); b.append(el('b', '', rest ? (D.bg === 'camp' ? '川で遊ぶ' : '雪合戦') : menuName(c.k)), two, el('small', '', c.two.length ? c.two.map(call).join('と') : ''), el('em', '', rest ? '体力が戻る' : Object.keys(C.MENU[c.k].w).filter(x => C.MENU[c.k].w[x] > .2).map(x => C.AB[x]).join('・'))); b.setAttribute('aria-pressed', on === i); return b; }));
          w.replaceChildren(face('mori'), el('span', '', on < 0 ? (picks.length ? '「組んだ2人は、仲が深まります。同じ練習を重ねるか、変えるか。…どうします？」' : '「' + D.hi + 'そうです。練習と、組む2人を選んでください」') : see(l[on].k))); go.textContent = on < 0 ? '札を選んでください' : 'これにする'; go.disabled = on < 0;
        };
        draw(); $('shop').replaceChildren(hd, days, bars(el('div', 'bars'), [['みんなの体力', hp, hp < 35 ? 'x' : hp < 55 ? 'w' : '']]), w, g, go); show('shop');
      })));
      C.campDay(s, c); picks.push(c.k); if (c.two[1]) await say(D.bg, null, [D[c.k][(picks.filter(k => k === c.k).length - 1) % 2].replaceAll('{a}', call(c.two[0])).replaceAll('{b}', call(c.two[1]))]);
    }
    const e = C.campOver(s, picks); for (const t of e.tips || []) if (t) await tipped(t); if (e.all) await say(D.bg, 'mori', ['帰りの車は、行きよりずっとうるさかった。', stamp(undefined, '3日で、全員の仲が深まった。')]);
  }
  /* 3月：裏の峠の記録板。どの夏の5人に挑むかと、だれがどの区間を走るかを決める */
  async function records() {
    if (!s.hall.length || !s.team.length) return; const bg = 'url(bg_pass.jpg)', head = (a, b) => { const h = el('div', 'sh1 low'); h.style.backgroundImage = 'linear-gradient(#0000 30%,#0009),' + bg; h.append(el('small', '', a), el('b', '', b)); return h; }, who = (id, v) => { const d = el('div', 'hw1'); if (id) d.append(face(id)); const t = el('span', '', id ? call(id) : 'いない'); if (id) t.append(letter(v)); d.append(t); return d; }, tier = o => o >= .65 ? '有利' : o > .4 ? '五分' : '不利';
    if (s.y === 1) await say('pass', 'mori', ['春の大会が終わった。裏の峠の入り口に、森下が板を立てている。', '「記録板です。夏に走った人の速さを、ここに残します」', '「毎年、3月に挑むんです。…前の自分たちに、勝てるかどうか」']);
    const v = await input(() => new Promise(res => {
      const pick = () => { const g = el('div', 'gens'); [...s.hall].reverse().forEach(h => g.append(gen(h, () => set(h)))); $('shop').replaceChildren(head('3月　裏の峠の記録板', 'どの夏に挑む？'), el('p', 'soft', 'その夏に走った部員と、5つの区間を1人ずつ競う。3つ勝てば越える。越えると全員の気持ちが上がり、初めて越えた夏なら学校の評判も上がる。文字は、その夏の強さ。'), g, button('今年は、挑まない', 'sub2', () => res(0))); show('shop'); };
      const set = h => {
        const X = C.holders(h), line = C.hillPlan(s, h); let on = 0; const box = el('div', 'hill5'), b2 = el('div', 'pickd'), n = el('p', 'soft'), sub = el('div', 'fin2');
        const draw = () => {
          box.replaceChildren(...X.map((x, i) => { const o = C.beatOdds(s, x, line[i]), b = button('', on === i ? 'sel' : '', () => { on = i; draw(); }), m = line[i] && C.by(s, line[i]); b.append(el('b', '', C.AB[x.k]), who(line[i], m && C.ab(m, x.k)), el('i', o >= .65 ? 'hi' : o > .4 ? 'mid' : '', tier(o)), who(x.id, x.v)); b.setAttribute('aria-pressed', on === i); return b; }));
          b2.replaceChildren(...s.team.map(m => { const at = line.indexOf(m.id), b = button('', '', () => { if (at >= 0) line[at] = line[on]; line[on] = m.id; on = (on + 1) % 5; draw(); }); b.setAttribute('aria-pressed', at === on); b.append(gr(m, 1), face(m.id), el('b', '', call(m.id)), mark(C.ab(m, X[on].k)), el('small', '', at < 0 ? '控え' : C.AB[X[at].k])); return b; })); n.textContent = '「' + C.AB[X[on].k] + '」を走る人を選ぶ（文字は、その強さ）';
        };
        sub.append(button('すすめの並び', 'sub2', () => { C.hillPlan(s, h).forEach((id, i) => { line[i] = id; }); draw(); }), button('選びなおす', 'sub2', pick)); draw(); const hd = el('div', 'vs5'); hd.append(el('b', '', 'いまの部'), el('b', '', h.y + '年目の夏')); $('shop').replaceChildren(head('5つの区間で、3つ勝てば越える', h.y + '年目の夏'), hd, box, n, b2, sub, button('走る', 'go push', () => res([h.y, [...line]]))); show('shop');
      }; pick();
    }));
    if (!v) return; const h = must(s.hall.filter(h => h.y === v[0]), 0), had = h.beat; if (!Array.isArray(v[1]) || v[1].length !== 5 || v[1].some(id => id && !C.by(s, id))) must([], 0); const o = C.hillRun(s, h, v[1], rng); if (replay()) return;
    await new Promise(res => {
      const box = el('div', 'hill5 end'); o.l.forEach((x, i) => { const d = el('div', x.ok ? 'ok' : 'ng'); d.style.animationDelay = .25 + i * .45 + 's'; d.append(el('b', '', C.AB[x.k]), who(x.by, x.by && C.by(s, x.by) && C.ab(C.by(s, x.by), x.k)), el('i', x.ok ? 'hi' : '', x.ok ? '勝ち' : '負け'), who(x.id, x.v)); box.append(d); });
      const c = card(o.won ? h.y + '年目の夏を、越えた！' : 'あの夏には、届かなかった', el('p', '', o.won ? '森下が、板の横に小さな丸をつけた。' + (had ? '' : '学校の評判が上がった。') : '板の前で、だれも帰ろうとしない。'), el('p', 'soft', '走った人は、その区間の力が少し伸びた')); c.classList.add('late');
      $('shop').replaceChildren(head(h.y + '年目の夏に', o.n + '勝' + (5 - o.n) + '敗'), box, c, button('次へ', 'go push', res)); show('shop'); Snd.se(o.won ? 'good' : 'bad');
    });
  }
  /* 記録板の1行。fn があれば押せる */
  function gen(h, fn) { const d = fn ? button('', '', fn) : el('div'), t = el('span', '', h.y + '年目の夏'), f = el('div', 'five'); t.append(letter(C.power5(h))); if (h.beat) t.append(el('em', '', h.beat + '年目に越えた')); h.five.forEach(x => f.append(face(x.id))); d.className = 'gen'; d.append(t, f); return d; }
  /* 卒業の日：3年生が、後輩1人ずつに物を渡す */
  async function graduation() {
    const l = C.grads(s), had = []; let at3 = 0; if (!l.length) return say('school', 'mori', T.NOGRAD);
    for (const id of l) {
      const G = T.GRAD[id], x = s.left.find(x => x.id === id), own = x.job === T.WISH[id] && T.CUT[id], to = s.team.filter(m => !had.includes(m.id)), lines = ((s.talk[id] || 0) >= T.TALK[id].steps.length ? G.deep : G.plain).filter((_, i) => own || i !== T.CUT[id]); if (!own && x.job) lines.splice(1, 0, '春からは、「' + T.JOB[x.job].n + '」。' + ['{P}は、もう何度も自分に言い聞かせたらしい。', '{P}は、その名前を、少し照れながら言った。', '家族がいちばん驚いたと、{P}は笑った。'][at3++ % 3]); // 決めた道に合わない言葉は出さない
      if (!to.length) { await say('spring', id, lines); continue; }
      const o = await say('spring', id, [...lines, '「' + G.item + '」を、だれに渡す？　' + Object.keys(G.x).map(k => C.AB[k]).join('と') + 'が、少し伸びる。'], to.map(m => ({ t: call(m.id) + '（' + m.grade + '年）', id: m.id, up: Object.keys(G.x).map(k => C.AB[k] + ' ' + Math.round(m.base[k])).join('　') }))), b = copy(); had.push(o.id); C.give(s, id, o.id);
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
          t.append(el('b', '', c.epi), el('small', '', c.town), el('span', '', '「' + T.TYPE[c.type].see[c.q][l.slice(0, l.indexOf(c)).filter(x => x.type === c.type && x.q === c.q).length % 3] + '」'), el('em', '', C.AIM[c.type].name + ' ' + '△○◎'[c.q]), el('em', '', '性格 ？')); b.append(pic, t, el('i', h === '来そう' ? 'hi' : h === '五分五分' ? 'mid' : '', h)); b.setAttribute('aria-pressed', !!x); d.append(b);
          if (x) { const r = el('div', 'by'); r.append(el('small', '', 'だれと誘いに行く？　同じ走りの先輩だと、話が合う')); s.team.forEach(m => { const f = button('', m.id === x[1] ? 'on' : '', () => { x[1] = m.id; draw(); }); f.append(face(m.id), el('span', '', call(m.id)), el('small', '', C.AIM[m.aim].name)); f.setAttribute('aria-pressed', m.id === x[1]); r.append(f); }); d.append(r); }
          return d;
        })); go.textContent = on.length ? on.length + '人に声をかける' : '声をかける人を選ぶ'; go.disabled = !on.length; $('scout').scrollTop = top;
      };
      hd.append(el('small', '', '12月　来年の春に向けて'), el('b', '', '中学生に会いに行く')); w.append(face('mori'), el('span', '', '「声をかけられるのは' + n + '人まで。来年の県予選は「' + nx.at + '」（' + nx.tag + '）。' + nx.course + 'の強い子が、ほしいです」')); draw(); const ft = el('div', 'ft2'); ft.append(go); $('scout').replaceChildren(hd, w, g, ft); show('scout');
    }));
    if (!Array.isArray(v) || !v.length || v.length > n || v.some(([i, id]) => !l[i] || !C.by(s, id))) must([], 0);
    let seen3 = 0; for (const c of C.invite(s, v, rng)) { const h = C.hope(c.p), N = T.NATURE[c.nat]; await say('winter', null, [call(c.by) + 'と、' + c.town + 'へ行った。' + c.call + ['は、1人で走っていた。', 'は、校門の前で待っていた。', 'は、自転車のチェーンに油をさしていた。'][seen3++ % 3], N.meet, h === '来そう' ? '別れぎわ、' + c.call + 'はもう1度、こちらを振り返った。' : h === '五分五分' ? c.call + 'は、少し考えさせてほしい、と言った。' : '強い学校からも、声がかかっているらしい。']); }
  }
  /* 4月：だれが来たか */
  /* 入った子の選手データを1枚見せる */
  const join = id => replay() ? 0 : new Promise(res => { const m = C.by(s, id); person(m, 0, { L: [m], done: res, go: 'これから、よろしく', head: '新入部員' }); });
  async function april(y) {
    const W = C.course(s, 'pref'), at = t => t.replaceAll('{n}', s.y), F = id => s.folk[id]; for (const [bg, who, lines] of T.NEXT) await say(bg, who, lines.map(at)); if (s.y === 4) await say('spring', 'mori', ['「北稜に、桐生さんの弟が入ったそうです。…お兄さんより速い、って」']);
    for (const id of y.came) await say('spring', id, [F(id).town + 'の' + call(id) + 'が、約束どおり来てくれた！', ...P[id].hi]), await join(id); for (const o of y.not) await say('school', 'mori', ['@sad ' + T.NOTCAME.replace('{o}', o)]);
    for (const id of y.own) await say('spring', id, [id !== y.own[0] ? 'もう1人、自分から来た子がいる。' + F(id).town + 'の子だ。' : (y.not.length || y.came.length ? '声をかけていない子も、' : '') + '自分から入ってきた。' + F(id).town + 'の子だ。', ...P[id].hi]), await join(id);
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
    let saved = null; try { saved = JSON.parse((await readSave() || 'null').replace(/"face":"n(\d+)"/g, (_, n) => `"face":"n${(n - 1) % T.FACES.length + 1}"`)); if (saved && saved.meta) Object.assign(meta, { bgm: saved.meta.bgm ?? 1, se: saved.meta.se ?? 1, n: saved.v >= 7 ? saved.meta.n : 0, fast: saved.meta.fast, deep: saved.meta.deep, saw: saved.meta.saw, tries: saved.meta.tries, best: saved.meta.best }); if ([35, 36, 37, 38].includes(saved?.v)) Object.assign(saved, { v: VER, picks: [] }); if (saved && (saved.v !== VER || !saved.s?.spec)) saved = null; } catch (e) { console.error(e); saved = null; } // 35 は指示の形だけが違うので、選んだ列を捨てて続きから。ほかの版は、設定だけ引き継ぐ。顔は、0.46の保存に n32 まであるので、今ある数に丸める
    Snd.set(meta);
    for (;;) {
      if (await title(saved)) { s = C.load(saved.s); seed = saved.seed; base = { seed, s: JSON.stringify(s) }; picks = saved.picks; at = 0; }
      else { const [name, spec] = await setup(); seed = 1 + Math.floor(Math.random() * 2147483645); s = C.newGame(name, spec, rng); checkpoint(); }
      saved = null;
      for (;;) {
        try { if (s.t >= 24) await finale(); else if (await turn() === 'end') { seed = 1 + Math.floor(Math.random() * 2147483645); s = C.newGame(s.name, s.spec, rng); painted = ''; } }
        catch (e) { // 保存した選択をたどれなかったときだけ、札を使う前からやり直す
          console.error(e); if (!picks.length) throw e;
          s = C.load(JSON.parse(base.s)); seed = base.seed; race = r = null; picks = []; at = 0; keep(); continue;
        }
        checkpoint();
      }
    }
  })();
})();
