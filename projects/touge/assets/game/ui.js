// 画面と進行。決まり（数字）は core.js、文章は story.js・races.js、3D は scene.js
// 途中保存：月の初めの状態と乱数の種、その月に選んだものの列を残す。開き直すと、選んだ列を表示なしで流して同じ場面まで進める。
(function () {
  'use strict';
  const C = window.Core, $ = i => document.getElementById(i), P = C.PEOPLE;
  let s = null, scene = null, wake = null, race = null, r = null, km = 0;

  /* ---------- 乱数と途中保存 ---------- */
  let seed = 1, picks = [], at = 0, base = '';
  const rng = () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646;
  const replay = () => at < picks.length;
  const store = text => { if (window.Save) window.Save.postMessage(text); else try { localStorage.setItem('touge', text); } catch (e) { console.error(e); } };
  const keep = () => store(`{"v":1,"seed":${base.seed},"s":${base.s},"picks":${JSON.stringify(picks)}}`);
  function checkpoint() { base = { seed, s: JSON.stringify(s) }; picks = []; at = 0; keep(); }
  /* 選ぶところは必ずここを通す。返す値は番号か文字だけ */
  async function input(ask) {
    if (replay()) return picks[at++];
    const v = await ask(); picks.push(v); at++; keep(); return v;
  }
  const readSave = () => window.Save ? new Promise(res => { window.onSave = res; window.Save.postMessage('load'); }) : Promise.resolve(localStorage.getItem('touge'));

  /* ---------- 部品 ---------- */
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  const button = (text, cls, fn) => { const b = el('button', cls, text); b.onclick = fn; return b; };
  const press = (box, b) => [...box.children].forEach(x => x.setAttribute('aria-pressed', x === b));
  const TABS = { month: '今月', me: '自分', people: '人', record: '記録' };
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
  const rivalOf = () => race && race.noRival ? '黒沢' : '桐生';
  const fill = t => t.replace(/\{me\}/g, s.name).replace(/\{A\}/g, () => P[r && r.A || C.standing(s).other].call).replace(/\{R\}/g, rivalOf).replace(/\{C\}/g, () => race && race.noRival ? '黄緑' : '紫');
  const season = m => m >= 3 && m <= 4 ? 'spring' : m >= 9 && m <= 11 ? 'autumn' : m === 12 || m <= 2 ? 'winter' : 'pass';

  /* ---------- 会話 ---------- */
  async function say(bg, who, lines, opts) {
    if (replay()) return opts ? must(opts, await input()) : undefined;
    show('story'); $('story').style.backgroundImage = `url(bg_${bg}.jpg)`; $('opts').replaceChildren();
    $('face').hidden = $('who').hidden = !who;
    if (who) { $('face').style.backgroundImage = `url(${who}.jpg)`; $('who').textContent = P[who].name; }
    $('who').className = who === 'rival' ? 'r' : '';
    for (let i = 0; i < lines.length; i++) {
      const stay = opts && i === lines.length - 1;
      $('line').textContent = fill(lines[i]); $('tap').hidden = !!stay;
      if (stay) break;
      await new Promise(res => setTimeout(res, 180)); // 連打で読み飛ばさないように
      await new Promise(res => { $('story').onclick = res; }); $('story').onclick = null;
    }
    if (opts) return must(opts, await input(() => new Promise(res => opts.forEach((o, i) => $('opts').append(button(fill(o.t), 'o', ev => { ev.stopPropagation(); $('opts').replaceChildren(); res(i); }))))));
  }
  /* 更新で中身が変わり、保存した番号が合わなくなったとき（その月の初めに戻す） */
  const must = (list, i) => { if (!list[i]) throw new Error('保存と中身が合わない'); return list[i]; };
  const copy = () => ({ ab: { ...s.ab }, trust: s.trust, fatigue: s.fatigue, bond: { ...s.bond } });
  function change(b) {
    const out = [], put = (n, d) => { if (Math.abs(d) >= .1) out.push(n + (d > 0 ? ' ＋' : ' −') + +Math.abs(d).toFixed(1)); };
    for (const k in C.AB) put(C.AB[k], s.ab[k] - b.ab[k]);
    put('監督の信頼', s.trust - b.trust); put('疲れ', Math.round(s.fatigue - b.fatigue));
    for (const k in s.bond) put(P[k].call + 'との絆', s.bond[k] - b.bond[k]);
    return out.join('　');
  }
  async function event(e, who, bg) {
    const o = await say(bg || e.bg, who, e.lines, e.opts), b = copy();
    C.apply(s, o.fx); C.meet(s, who, e.ti); await say(bg || e.bg, who, [o.r, change(b)].filter(Boolean));
  }

  /* ---------- 入部 ---------- */
  function setup() {
    return new Promise(res => {
      show('setup'); let type = 'climb';
      const lab = el('label', '', '名前'), nm = el('input'), g = el('div', 'pick');
      lab.htmlFor = nm.id = 'nm'; nm.maxLength = 12; nm.placeholder = '青木'; nm.autocomplete = 'off';
      Object.entries(C.TYPES).forEach(([k, t]) => { const b = button(t.name, '', () => { type = k; press(g, b); }); b.append(el('small', '', t.text)); b.setAttribute('aria-pressed', k === type); g.append(b); });
      $('setup').replaceChildren(el('h2', '', '入部届'), lab, nm, el('p', '', '目指す選手'), g,
        el('p', 'soft', '選んだ力が少し伸びやすくなります。ほかの素質は、走るうちに分かってきます。'),
        button('持ち味を引いて、入部する', 'go push', () => { nm.blur(); res([nm.value, type]); }));
    });
  }
  async function intro() {
    await say('school', 'coach', ['山あいの町の県立高校、自転車部。部員は、お前を入れて8人。', '「久保寺だ。うちは強くない。だが、坂だけは売るほどある」']);
    await say('school', 'hayase', ['「おれ、早瀬 陸。同じ1年な。ゴール前なら誰にも負けねえ」']);
    await say('school', 'mori', ['「マネージャーの森下です。タイムも癖も、全部記録するからね」', '記録帳の1行目に、{me}の持ち味が書かれた。「' + C.GIFTS[s.gift].name + '」――' + C.GIFTS[s.gift].text + '。']);
    await say('school', 'ace', ['「3年の三枝だ。今年が最後の夏。…よろしくな、{me}」']);
  }

  /* ---------- 今月 ---------- */
  function month() {
    return new Promise(res => {
      let focus = null, power = 'mid'; const next = C.toRace(s), st = C.standing(s);
      const head = el('div', 'head'); head.append(el('span', 'mon', s.year + '年 ' + s.month + '月'), el('span', 'tag', !next ? '' : next.n ? next.name + 'まで あと' + next.n + 'か月' : '今月は ' + next.name));
      const cond = bars(el('div', 'card bars'), [['疲れ', s.fatigue, s.fatigue > 60 ? 'x' : 'w'], ['調子', s.form, '', C.formWord(s.form)], ['監督の信頼', s.trust, 'v']]);
      const note = el('p', 'soft', '伸ばす力を1つ選んでください。'), ok = button('この練習で行く', 'go push', () => res([focus, power])); ok.disabled = true;
      const risk = () => {
        if (!focus) return; ok.disabled = false;
        if (focus === 'rest') { note.textContent = '1か月、体を休めます。疲れが大きく抜けます。'; return; }
        const f = C.clamp(Math.max(0, s.fatigue - (s.gift === 'heal' ? 20 : 13)) + C.POWER[power].tire * (s.month === 7 ? 1.3 : 1), 0, 100), p = Math.round(C.injuryRisk(f) * 100);
        note.textContent = '練習のあとの疲れは' + Math.round(f) + '。' + (p ? 'けがの危険が' + p + '％あります。' : 'けがの心配はありません。');
      };
      const g = el('div', 'tr'), add = (k, b) => { b.onclick = () => { focus = k; press(g, b); risk(); }; b.setAttribute('aria-pressed', false); g.append(b); };
      Object.entries(C.AB).forEach(([k, n]) => {
        const b = button('', ''), sp = el('span', '', n);
        if (s.known.includes(k)) sp.append(el('em', '', '素質'));
        sp.append(el('b', '', Math.round(s.ab[k]))); b.append(sp, bar(s.ab[k])); add(k, b);
      });
      add('rest', button('休む', 'all'));
      $('month').replaceChildren(head, cond, el('p', 'soft', '部内 ' + st.rank + '番手（' + st.of + '人中）・' + C.roleName(s) + (s.month === 7 ? '　夏合宿で伸びが2倍' : '')), g,
        seg(Object.entries(C.POWER).map(([k, p]) => [k, p.name]), power, '練習の強さ', k => { power = k; risk(); }), note, ok);
      $('month').style.backgroundImage = `linear-gradient(#dff0e8d0,#dff0e8d0),url(bg_${s.month === 7 ? 'camp' : season(s.month)}.jpg)`;
      show('month');
    });
  }

  /* ---------- 自分・人・記録 ---------- */
  function me() {
    const st = C.standing(s), n = C.real(s), dl = el('dl');
    [['1時間出し続けられる力', n.ftp + ' W', '長い登りや逃げで効く'], ['体重1kgあたりの力', n.wkg + ' W/kg', '坂の速さはほぼこれで決まる'], ['5秒間の最大の力', n.peak + ' W', '最後の直線の速さ'], ['安静時の心拍', n.pulse + ' 回/分', '持久力がつくほど下がる'], ['身長と体重', n.h + ' cm・' + n.w + ' kg', '成長に合わせて増える'], ['この1年の走行距離', n.km.toLocaleString() + ' km', '4月に数え直す']]
      .forEach(([a, b, c]) => { const t = el('dt', '', a); t.append(el('small', '', c)); dl.append(t, el('dd', '', b)); });
    const more = el('details', 'card'); more.append(el('summary', '', '詳しく（本物の数値）'), dl);
    $('me').replaceChildren(el('h2', '', s.name + '　' + s.year + '年'),
      card('部内 ' + st.rank + '番手・' + C.roleName(s), el('p', 'soft', st.role === 'ace' ? 'チームが、自分を勝たせるために走る。' : st.role === 'sub' ? '大会には出られない。補給と下見でチームを助ける。欠員が出れば出番が来る。' : '仲間の先頭で、エースを助ける。いちばん高い力で、任される仕事が決まる。')),
      card('能力', bars(el('div', 'bars'), Object.keys(C.AB).map(k => [C.AB[k] + (s.known.includes(k) ? '（素質）' : ''), s.ab[k]]))),
      card('体と心', bars(el('div', 'bars'), [['疲れ', s.fatigue, s.fatigue > 60 ? 'x' : 'w'], ['調子', s.form, '', C.formWord(s.form)], ['監督の信頼', s.trust, 'v']])),
      card('持ち味「' + C.GIFTS[s.gift].name + '」', el('p', 'soft', C.GIFTS[s.gift].text), el('p', 'soft', '目指す選手：' + C.TYPES[s.type].name)), more);
  }
  const known = () => Object.keys(P).filter(k => ['hayase', 'ace', 'mori', 'coach', 'mother'].includes(k) || s.met.some(e => e.who === k));
  function people() {
    $('people').replaceChildren(el('h2', '', '出会った人'), ...known().map(k => {
      const c = el('article', 'card who'), img = el('img'), d = el('div'), log = s.met.filter(e => e.who === k), n = C.ARC[k] ? C.ARC[k].length : 0;
      img.src = k + '.jpg'; img.alt = '';
      d.append(el('b', '', P[k].name), el('p', 'soft', P[k].text), bars(el('div', 'bars'), [k === 'coach' ? ['信頼', s.trust, 'v'] : ['絆', s.bond[k]]]));
      if (n) d.append(el('p', 'soft', '2人の話 ' + (s.arc[k] || 0) + '／' + n));
      if (log.length) { const m = el('details'), ul = el('ul'); log.forEach(e => ul.append(el('li', '', e.y + '年' + e.m + '月　' + e.ti))); m.append(el('summary', '', 'これまでの出来事'), ul); d.append(m); }
      c.append(img, d); return c;
    }));
  }
  function years() {
    return [3, 2, 1].filter(y => s.log.some(e => e.y === y)).map(y => { const ul = el('ul'); s.log.filter(e => e.y === y).forEach(e => ul.append(el('li', '', e.m + '月　' + e.t))); return card(y + '年', ul); });
  }
  function record() {
    const solo = s.results.filter(o => o.me), wins = s.results.filter(o => o.me === 1).length, helped = s.results.filter(o => o.mode === 'lead' && o.ace === 1).length;
    $('record').replaceChildren(el('h2', '', '記録'), card('', el('p', '', '出走 ' + solo.length + '回・優勝 ' + wins + '回・仲間を勝たせた ' + helped + '回')), ...(s.log.length ? years() : [el('p', 'soft', 'レースに出ると、ここに年表ができていきます。')]));
  }
  const RENDER = { month() {}, me, people, record };
  Object.entries(TABS).forEach(([k, n]) => { const b = button(n, '', () => { RENDER[k](); show(k); }); b.dataset.t = k; $('nav').append(b); });

  /* ---------- レース ---------- */
  function profile() {
    const c = $('prof'), w = c.clientWidth, h = c.clientHeight, d = Math.min(devicePixelRatio || 1, 2), g = c.getContext('2d'), pr = race.prof, q = km / race.km;
    c.width = w * d; c.height = h * d; g.setTransform(d, 0, 0, d, 0, 0);
    const X = x => 8 + x * (w - 22), Y = x => { const i = Math.min(pr.length - 2, Math.floor(x * (pr.length - 1))), t = x * (pr.length - 1) - i; return h - 8 - (pr[i] + (pr[i + 1] - pr[i]) * t * t * (3 - 2 * t)) * (h - 34); };
    const hill = (e, col) => { g.beginPath(); g.moveTo(X(0), h); for (let i = 0; i <= 90; i++) g.lineTo(X(e * i / 90), Y(e * i / 90)); g.lineTo(X(e), h); g.fillStyle = col; g.fill(); };
    hill(1, '#a9d6a0'); hill(q, '#4d9a45');
    g.fillStyle = '#14323a'; C.beatsOf(r).forEach(b => { if (b.km > km) { g.beginPath(); g.arc(X(b.km / race.km), Y(b.km / race.km), 3, 0, 7); g.fill(); } });
    g.fillRect(X(1) - 1, Y(1) - 16, 2, 16); g.fillStyle = '#ff8a1f'; g.beginPath(); g.moveTo(X(1), Y(1) - 16); g.lineTo(X(1) + 10, Y(1) - 11); g.lineTo(X(1), Y(1) - 6); g.fill();
    g.beginPath(); g.arc(X(q), Y(q) - 7, 7, 0, 7); g.fillStyle = '#12806f'; g.fill(); g.lineWidth = 2.5; g.strokeStyle = '#fff'; g.stroke();
    const rest = race.km - km; $('rkm').textContent = rest <= 0 ? 'ゴール' : '残り ' + rest.toFixed(rest < 1 ? 1 : 0) + ' km';
    const rows = r.role === 'sub' ? [] : [['自分の脚', r.legs, r.legs < 25 ? 'x' : 'w']];
    if (r.role === 'ace') rows.push(['仲間の力', r.team]);
    else if (r.role) { const p = r.ace / race.need * 100; rows.push([fill('{A}の余力'), p, '', p >= 85 ? '勝てる' : p >= 65 ? '十分' : p >= 45 ? 'もう少し' : '苦しい']); }
    bars($('rbars'), rows);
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
    const from = km, t0 = performance.now(), id = setInterval(() => { km = from + (to - from) * Math.min(1, (performance.now() - t0) / 1450); profile(); }, 33);
    await wait(1500); clearInterval(id); km = to; profile();
  }
  async function ask(b) {
    const opts = b.opts.filter(o => C.able(s, r, o));
    const [i, sp] = await input(() => new Promise(res => {
      showRace(); let sp = 'mid'; const list = el('div', 'opts'), q = el('p', '', fill(b.q)), bless = b === race.final && C.blessed(s, r); q.id = 'q'; profile();
      const draw = () => list.replaceChildren(...opts.map((o, i) => {
        const no = o.disobey && !bless, p = C.chance(s, r, o, sp), m = el('div', 'm'), c = C.costOf(s, o, sp), bt = button(fill(o.t), no ? 'o d' : 'o', () => { $('ask').replaceChildren(); res([i, sp]); });
        m.append(el('span', '', C.AB[o.ab] + 'で勝負' + (c ? '　脚 −' + c : '') + (o.mate ? '　仲間の力 −' + o.mate : '') + (no ? '　指示に逆らう' : '')), el('b', '', s.ab.read >= 34 ? '見込み ' + Math.round(p * 100) + '％' : C.word(p)));
        bt.append(m); return bt;
      }));
      draw(); $('ask').replaceChildren(q, ...(opts.some(o => o.cost) ? [seg(Object.entries(C.SPEND).map(([k, v]) => [k, '脚 ' + v.name]), sp, '脚の使い方', k => { sp = k; draw(); })] : []), list);
    }));
    return [must(opts, i), sp];
  }
  async function play3d(o) {
    if (!scene || replay()) return;
    show('d3'); const kir = !race.noRival, name = rivalOf(), cams = $('cams');
    $('cutA').querySelector('img').src = r.A + '.jpg';
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    await scene.play({ ...o, rivalTeam: kir ? 1 : 3, rivalName: name, aceName: P[r.A].call.replace('先輩', ''), meName: s.year + '年・' + s.name, senior: r.A === 'ace', say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && c[2] === k && (k !== 'R' || kir); if (on) e.querySelector('b').textContent = c[3]; e.classList.toggle('on', on); } },
      lines: v => { $('lines').style.opacity = v ? 1 : 0; },
      hud: h => {
        $('left').textContent = h.left === null ? '最後の峠' : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m';
        $('gap').textContent = name + 'との差 ' + (h.gap > 0 ? '＋' : '−') + (Math.abs(h.gap) / h.v).toFixed(1) + ' 秒';
      } });
    show('race'); profile();
  }
  const ORDER = { ace: '監督「エースは{me}。お前のレースだ。仲間を、うまく使え」', mate: '監督「エースは{A}。{me}は、' };
  async function runRace(id) {
    race = C.RACES[id]; r = C.startRace(s, id, rng); km = 0; const last = C.finalOf(r);
    await say(race.solo ? race.bg : 'school', race.solo ? 'mori' : 'coach', [...race.intro,
      ...(!r.role ? [] : r.role === 'sub' ? ['監督「今回は{A}がエースだ。{me}、お前の目と声を貸せ」'] : r.role === 'ace' ? [ORDER.ace]
        : [(r.called ? '前の晩、部員の1人が熱を出した。監督「{me}、出番だ。準備はできているな」' : ORDER.mate + C.roleName(s) + 'だ。脚を、最後まで残させろ」')]), race.target]);
    if (!replay()) { show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); $('ask').replaceChildren(); profile(); }
    $('race').onclick = e => { if (wake && !e.target.closest('button')) wake(); };
    let o, sp, ok = true;
    for (const b of C.beatsOf(r)) {
      await ride(b.km); for (const l of b.say) await log(l);
      [o, sp] = await ask(b); const res = C.decide(s, r, o, sp, rng); ok = res.ok; await log('「' + o.t + '」');
      if (res.scene) await play3d({ type: 'follow', ok: res.ok, withAce: !!o.job });
      if (!replay()) profile(); await log(res.text, res.ok ? 'good' : 'bad');
    }
    if (last) {
      await ride(race.km - .5); for (const l of last.say) await log(l);
      if (r.role === 'mate' && C.kind(id) !== 'pref' && C.blessed(s, r)) await log(r.A === 'asahina' ? '朝比奈が振り返った。「主将が行ってください。脚、残ってますよね」' : '{A}が振り返った。「…お前が行け。脚、残ってるんだろ」');
      else await log(r.role === 'ace' ? '監督の声。「ここからは、お前が決めろ」' : '監督の声。「{A}で行け。お前は、全部使い切れ」');
      [o, sp] = await ask(last); ok = C.decide(s, r, o, sp, rng).ok;
    } else await ride(race.km);
    const out = C.finish(s, r, o, ok, rng);
    if (last) await play3d(o.mode === 'lead' ? { type: 'lead', win: out.ace === 1 } : { type: 'attack', win: out.me === 1 });
    $('race').onclick = null; await result(out); await after(out); race = r = null;
  }
  /* 開き直して同じ場面から始めるとき、レースの画面を出し直す */
  function showRace() { if (!replay() && $('race').hidden) { show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); profile(); } }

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
      show('result'); const g = el('div', 'two'), d = el('div', 'card'), kd = C.kind(o.id);
      const rank = (n, v) => { const c = el('div', 'card'), k = el('p', 'rank', v); k.append(el('small', '', '位')); c.append(el('p', 'soft', n), k); g.append(c); };
      if (o.me) rank(s.name, o.me); if (o.ace) rank(P[o.A].name, o.ace);
      const v = VERDICT[o.id] || VERDICT[kd] || VERDICT.short;
      d.append(el('p', '', kd === 'nat' && o.best === 1 ? '山あいの無名校が、日本一になった。' : (race.solo && o.id !== 'may' ? VERDICT.short : v)[o.good ? 0 : 1]), el('p', 'soft', '参加 ' + o.field + '人'));
      $('result').replaceChildren(el('h2', '', o.name), g, d, button('次へ', 'go push', res));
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
    const w = o.me === 1;
    if (race.solo) return say('school', 'coach', [o.id === 'may' ? (o.good ? '「悪くない。6月は、県予選だ」' : '「負け方を覚えたか。6月は、県予選だ」') : o.good ? C.pickOf(rng, ['「…よし」。監督の「よし」は、年に3回しか出ない。', '「今の走りを忘れるな。体で覚えておけ」']) : C.pickOf(rng, ['「どこで遅れたか、3つ書いて持ってこい」', '「負けた日の練習が、いちばん身になる」'])]);
    if (o.role === 'sub') await say('school', o.A, [o.best <= 3 ? '「見えてたよ、沿道の声。…あれがなきゃ、最後まで行けなかった」' : '「せっかく調べてもらったのに、悪い」。{A}は、紙を丁寧に折りたたんだ。']);
    else if (o.mode === 'lead') await say('pass', o.A, LEAD[o.A][o.ace === 1 ? 0 : 1]);
    else if (o.role === 'ace') await say('pass', o.A, w ? ['いちばん先に抱きついてきたのは、{A}だった。', '「やったな、エース！」'] : ['{A}が、黙って水をかけてくれた。涙と、区別がつかなくなった。']);
    else if (o.blessed) await say('pass', o.A, w ? ['{A}が泣いている。自分が勝ったときより、ずっと。'] : ['「負けたなあ」。{A}は、なぜか満足そうだった。']);
    else await say('school', 'coach', w ? ['監督は表彰台を見ない。「勝ったな。…それで、{A}はどこだ」', '拍手の中で、緑のジャージだけが静かだった。'] : ['「指示を破って、負けた。覚えておけ」', '帰りの車で、誰も口を開かなかった。']);
    if (!race.noRival && o.mode === 'self') await say('pass', 'rival', [RIVAL[s.year - 1][w ? 0 : 1]]);
  }

  /* ---------- 1か月 ---------- */
  const TRAIN = { spring: ['桜の残る川沿いを、列になって走る。', '新しい季節の風は、まだ少し冷たい。'], pass: ['学校の裏の峠を、毎日2本。', '田植えの済んだ田んぼに、自転車の影が並んで映る。', '放課後の峠道。ガードレールの向こうに、町の灯りがともる。'], autumn: ['落ち葉を踏む音が、車輪の下で鳴る。', '日が短くなった。帰り道は、いつも誰かのライトの後ろだ。'], winter: ['指の感覚がなくなるまで、平らな道を走りこむ。', '雪で外に出られない日は、体育館の隅で3時間、回し続けた。'] };
  async function oneMonth() {
    if (C.nth(s) === 0) await intro();
    if (s.year > 1 && s.month === 4) await say('spring', null, [s.year === 2 ? '2年の春。後ろを走っていたはずが、後ろに誰かがいる。' : '3年の春。部室のいちばん奥のロッカーが、自分の場所になった。', '部内 ' + C.standing(s).rank + '番手。今年の{me}は、「' + C.roleName(s) + '」から始まる。']);
    const camp = s.month === 7, bg = camp ? 'camp' : season(s.month), [focus, power] = await input(month), b = copy(), was = C.standing(s).role;
    const t = C.train(s, focus, power, rng, camp ? 2 : 1);
    const lines = [t.rest ? '走らない1か月。体の奥の重さが、少しずつ抜けていった。' : t.hurt ? '練習の終わりに、膝の裏へ鋭い痛みが走った。無理がたたって、2週間を休むことになった。' : camp ? '標高1000メートルの合宿所。朝も昼も夕方も、坂。' : C.pickOf(rng, TRAIN[bg]), change(b) + '　調子は「' + C.formWord(s.form) + '」'];
    const found = t.hint || (camp && s.talent.some(k => !s.known.includes(k)) ? C.reveal(s, s.talent.find(k => !s.known.includes(k))) : null);
    if (found) lines.push(found.text, '「' + C.AB[found.ab] + '」の素質に気づいた！');
    await say(bg, null, lines);
    const now = C.standing(s).role;
    if (now !== was) {
      if (now === 'ace') s.log.push({ y: s.year, m: s.month, t: 'エースになる' });
      await say('school', 'coach', [now === 'ace' ? '「今、この部でいちばん強いのは{me}だ。エースを任せる」' : now === 'sub' ? '「次の大会は、補欠だ。…ここからは、お前しだいだ」' : was === 'ace' ? '「エースは{A}に替える。強いほうが走る。それだけだ」' : '「補欠は卒業だ。列に入れ」']);
    }
    const e = C.mainEvent(s, rng); if (e) await event(e, e.who);
    if (s.year === 3 && s.month === 4) await advice();
    if (C.isFree(s)) {
      const list = C.company(s, rng), k = (await say(bg, null, ['練習のない週末。誰と過ごす？'], list.map(k => ({ k, t: P[k].name + '　' + (s.arc[k] ? '話の続き' : 'まだよく知らない') })))).k, a = C.nextArc(s, k);
      s.arc[k] = (s.arc[k] || 0) + 1; await event(a, k, ['spring', 'autumn', 'winter', 'pass'].includes(a.bg) ? season(s.month) : a.bg);
      if (!C.nextArc(s, k)) s.log.push({ y: s.year, m: s.month, t: P[k].call + 'と深く分かり合う' });
    }
    const id = C.raceOf(s); if (id) await runRace(id);
    C.nextMonth(s);
  }

  /* ---------- 進路 ---------- */
  const advice = () => { const st = C.standing(s); return say('school', 'mori', ['「進路のこと、調べてみたよ」。森下が、記録帳を開いた。', '「欧州の若手チームは、全国で3位以内。8位以内でも、監督の強い推薦があれば届く」', '「国内プロは、全国8位以内か、仲間を勝たせる走りが高く評価されるか」', '「いまの{me}は、部内' + st.rank + '番手。支える走りの評価は、' + (s.support >= 30 ? 'もう十分」' : s.support >= 18 ? 'あと少し」' : 'まだこれから」')]); };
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
    s.f.path = k; s.log.push({ y: 3, m: 9, t: '進路を決める：' + PATH[k].name }); s.f.done = true;
  }
  /* 深く付き合った人の、卒業の日 */
  const SPRING = {
    hayase: '「次の電柱まで」。最後の勝負は、2人とも勝ったと言い張った。', mori: '記録帳の最後の1ページに、「1番」と書いて渡してくれた。', coach: '「腕章は置いていけ。名前は、消えん」', mizuno: '卒業号の1面は、坂の上で笑っている写真だった。', mother: '弁当は、今日も2つあった。',
    rival: '20円が、机の引き出しに入っている。次に会う日まで、返さない。', ogochi: '港から電話が来た。声が大きすぎて、何も聞き取れなかった。', kamishiro: 'はがきが1枚。見たことのない峠の、夜明けの写真。', asahina: '「主将の後ろ、空けておいてください」。腕章は、朝比奈の腕にある。', kijima: '裏の峠を、木島が1度も足をつかずに登った。10日続けて。',
  };
  function ending() {
    return new Promise(res => {
      const grow = k => s.ab[k] - s.start[k], f = scene && scene.fps(), deep = Object.keys(s.arc).filter(k => s.arc[k] >= 2).sort((a, b) => s.bond[b] - s.bond[a]).slice(0, 5);
      const ab = bars(el('div', 'bars'), Object.keys(C.AB).sort((x, y) => grow(y) - grow(x)).map(k => [C.AB[k] + (s.known.includes(k) ? '（素質）' : ''), s.ab[k], '', Math.round(s.ab[k]) + '（＋' + Math.round(grow(k)) + '）']));
      $('result').replaceChildren(el('h2', '', '高校の3年間が終わった'), card('進む道', el('p', '', PATH[s.f.path].name)),
        ...(deep.length ? [card('それぞれの春', ...deep.map(k => { const p = el('p', 'fare'); p.append(el('b', '', P[k].call), el('span', '', SPRING[k])); return p; }))] : []), card('育った力', ab), ...years(),
        el('p', 'soft', 'テスト版はここまでです。卒業後の人生は、このあと作ります。' + (f ? '（3Dの滑らかさ：平均 ' + f.avg + '・遅いとき ' + f.low + ' コマ/秒）' : '')), button('もう一度、入部する', 'go', res));
      show('result');
    });
  }

  /* ---------- 題名から ---------- */
  function title(saved) {
    return new Promise(res => {
      show('title'); const box = $('start');
      const fresh = button(saved ? 'はじめから' : '自転車部に入る', saved ? 'sub2' : 'go', () => {
        if (!saved || fresh.dataset.ok) return res(false);
        fresh.dataset.ok = 1; fresh.textContent = 'いまの記録を消して、はじめから始める';
      });
      box.replaceChildren(...(saved ? [button('続きから（' + saved.s.name + '・' + saved.s.year + '年' + saved.s.month + '月）', 'go', () => res(true))] : []), fresh);
    });
  }
  (async () => {
    setTimeout(() => { try { scene = window.Scene3D.make($('gl')); } catch (e) { console.error(e); } }, 60); // 題名を先に出してから3Dを用意する
    window.touge = { get s() { return s; }, get scene() { return scene; } }; // 点検用
    let saved = null; try { saved = JSON.parse(await readSave() || 'null'); if (saved && saved.v !== 1) saved = null; } catch (e) { console.error(e); }
    const cont = await title(saved);
    if (cont) { s = saved.s; seed = saved.seed; base = { seed, s: JSON.stringify(s) }; picks = saved.picks; at = 0; }
    for (;;) {
      if (!s) { const [name, type] = await setup(); seed = 1 + Math.floor(Math.random() * 2147483645); s = C.newGame(name, type, rng); checkpoint(); }
      while (!s.f.done) {
        try { if (s.year === 3 && s.month === 9) await career(); else await oneMonth(); }
        catch (e) { // 保存した選択をたどれなかったときだけ、その月の初めからやり直す
          console.error(e); if (!picks.length) throw e;
          s = JSON.parse(base.s); seed = base.seed; race = r = null; picks = []; at = 0; keep(); continue;
        }
        checkpoint();
      }
      await ending(); s = null; store('null');
    }
  })();
})();
