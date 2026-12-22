// 画面と進行。決まり（数字）は core.js、3D は scene.js
(function () {
  'use strict';
  const C = window.Core, $ = i => document.getElementById(i), rng = Math.random;
  const PEOPLE = { hayase: '早瀬 陸', ace: '三枝 航', mori: '森下 灯', coach: '久保寺監督', rival: '桐生 蓮' };
  let s = null, scene = null, wake = null;

  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  const button = (text, cls, fn) => { const b = el('button', cls, text); b.onclick = fn; return b; };
  const press = (box, b) => [...box.children].forEach(x => x.setAttribute('aria-pressed', x === b));
  const show = id => { document.querySelectorAll('.scr').forEach(e => { e.hidden = e.id !== id; }); $(id).scrollTop = 0; };
  /* 待つ。レース中は画面のタップで早められる */
  const wait = ms => new Promise(r => { const end = () => { clearTimeout(id); wake = null; r(); }, id = setTimeout(end, ms); wake = end; });
  const bar = (v, cls) => { const b = el('div', 'bar ' + (cls || '')), i = el('i'); i.style.width = C.clamp(v, 0, 100) + '%'; b.append(i); return b; };
  function bars(box, rows) { box.replaceChildren(); rows.forEach(([n, v, c, t]) => box.append(el('span', '', n), bar(v, c), el('b', '', t ?? Math.round(v)))); return box; }
  function seg(items, cur, label, fn) {
    const g = el('div', 'seg'); g.setAttribute('role', 'group'); g.setAttribute('aria-label', label);
    items.forEach(([k, t]) => { const b = button(t, '', () => { press(g, b); fn(k); }); b.setAttribute('aria-pressed', k === cur); g.append(b); });
    return g;
  }

  /* ---------- 会話 ---------- */
  async function say(bg, who, lines, opts) {
    show('story'); $('story').style.backgroundImage = `url(bg_${bg}.jpg)`; $('opts').replaceChildren();
    $('face').hidden = $('who').hidden = !who;
    if (who) $('face').style.backgroundImage = `url(${who}.jpg)`;
    $('who').textContent = PEOPLE[who] || ''; $('who').className = who === 'rival' ? 'r' : '';
    for (let i = 0; i < lines.length; i++) {
      const stay = opts && i === lines.length - 1;
      $('line').textContent = lines[i]; $('tap').hidden = !!stay;
      if (stay) break;
      await new Promise(r => setTimeout(r, 180)); // 連打で読み飛ばさないように
      await new Promise(r => { $('story').onclick = r; }); $('story').onclick = null;
    }
    if (opts) return new Promise(r => opts.forEach(o => $('opts').append(button(o.t, 'o', ev => { ev.stopPropagation(); $('opts').replaceChildren(); r(o); }))));
  }
  const copy = () => ({ ab: { ...s.ab }, trust: s.trust, fatigue: s.fatigue, bond: { ...s.bond } });
  function change(b) {
    const out = [], put = (n, d) => { if (Math.abs(d) >= .1) out.push(n + (d > 0 ? ' ＋' : ' −') + +Math.abs(d).toFixed(1)); };
    for (const k in C.AB) put(C.AB[k], s.ab[k] - b.ab[k]);
    put('監督の信頼', s.trust - b.trust); put('疲れ', Math.round(s.fatigue - b.fatigue));
    for (const k in s.bond) put(PEOPLE[k].split(' ')[0] + 'との絆', s.bond[k] - b.bond[k]);
    return out.join('　');
  }
  async function event(list) {
    const e = C.pickOf(rng, list), o = await say(e.bg, e.who, e.lines, e.opts), b = copy();
    C.apply(s, o.fx); await say(e.bg, e.who, [o.r, change(b)].filter(Boolean));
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

  /* ---------- 月の画面 ---------- */
  function month() {
    return new Promise(res => {
      show('month'); let focus = null, power = 'mid';
      const next = { 4: '市民ヒルクライムまで あと1か月', 5: '今月は 市民ヒルクライム', 6: '今月は 県予選', 7: '夏合宿：練習の伸びが2倍', 8: s.qualified ? '今月は 夏の全国' : '今月は 高原ロード' };
      const head = el('div', 'head'); head.append(el('span', 'mon', s.month + '月'), el('span', 'tag', next[s.month]));
      const st = bars(el('div', 'card bars'), [['疲れ', s.fatigue, s.fatigue > 60 ? 'x' : 'w'], ['調子', s.form, '', C.formWord(s.form)], ['監督の信頼', s.trust, 'v']]);
      const note = el('p', 'soft', '伸ばす力を1つ選んでください。'), ok = button('この練習で行く', 'go push', () => res([focus, power])); ok.disabled = true;
      const risk = () => {
        if (!focus) return; ok.disabled = false;
        if (focus === 'rest') { note.textContent = '1か月、体を休めます。疲れが大きく抜けます。'; return; }
        const f = C.clamp(Math.max(0, s.fatigue - (s.gift === 'heal' ? 20 : 13)) + C.POWER[power].tire * (s.month === 7 ? 1.3 : 1), 0, 100), r = Math.round(C.injuryRisk(f) * 100);
        note.textContent = '練習のあとの疲れは' + Math.round(f) + '。' + (r ? 'けがの危険が' + r + '％あります。' : 'けがの心配はありません。');
      };
      const g = el('div', 'tr'), add = (k, b) => { b.onclick = () => { focus = k; press(g, b); risk(); }; b.setAttribute('aria-pressed', false); g.append(b); };
      Object.entries(C.AB).forEach(([k, n]) => {
        const b = button('', ''), sp = el('span', '', n);
        if (s.known.includes(k)) sp.append(el('em', '', '素質'));
        sp.append(el('b', '', Math.round(s.ab[k]))); b.append(sp, bar(s.ab[k])); add(k, b);
      });
      add('rest', button('休む', 'all'));
      $('month').replaceChildren(head, st, el('p', 'soft', '持ち味「' + C.GIFTS[s.gift].name + '」：' + C.GIFTS[s.gift].text), g,
        seg(Object.entries(C.POWER).map(([k, p]) => [k, p.name]), power, '練習の強さ', k => { power = k; risk(); }), note, ok);
    });
  }

  /* ---------- レース ---------- */
  let race, r, km = 0;
  function profile() {
    const c = $('prof'), w = c.clientWidth, h = c.clientHeight, d = Math.min(devicePixelRatio || 1, 2), g = c.getContext('2d'), pr = race.prof, q = km / race.km;
    c.width = w * d; c.height = h * d; g.setTransform(d, 0, 0, d, 0, 0);
    const X = x => 8 + x * (w - 22), Y = x => { const i = Math.min(pr.length - 2, Math.floor(x * (pr.length - 1))), t = x * (pr.length - 1) - i; return h - 8 - (pr[i] + (pr[i + 1] - pr[i]) * t * t * (3 - 2 * t)) * (h - 34); };
    const hill = (e, col) => { g.beginPath(); g.moveTo(X(0), h); for (let i = 0; i <= 90; i++) g.lineTo(X(e * i / 90), Y(e * i / 90)); g.lineTo(X(e), h); g.fillStyle = col; g.fill(); };
    hill(1, '#a9d6a0'); hill(q, '#4d9a45');
    g.fillStyle = '#14323a'; race.beats.forEach(b => { if (b.km > km) { g.beginPath(); g.arc(X(b.km / race.km), Y(b.km / race.km), 3, 0, 7); g.fill(); } });
    g.fillRect(X(1) - 1, Y(1) - 16, 2, 16); g.fillStyle = '#ff8a1f'; g.beginPath(); g.moveTo(X(1), Y(1) - 16); g.lineTo(X(1) + 10, Y(1) - 11); g.lineTo(X(1), Y(1) - 6); g.fill();
    g.beginPath(); g.arc(X(q), Y(q) - 7, 7, 0, 7); g.fillStyle = '#12806f'; g.fill(); g.lineWidth = 2.5; g.strokeStyle = '#fff'; g.stroke();
    const rest = race.km - km; $('rkm').textContent = rest <= 0 ? 'ゴール' : '残り ' + rest.toFixed(rest < 1 ? 1 : 0) + ' km';
    const rows = [['自分の脚', r.legs, r.legs < 25 ? 'x' : 'w']];
    if (!race.solo) { const p = r.ace / race.need * 100; rows.push(['三枝の余力', p, '', p >= 85 ? '勝てる' : p >= 65 ? '十分' : p >= 45 ? 'もう少し' : '苦しい']); }
    bars($('rbars'), rows);
  }
  async function log(text, cls) {
    const box = $('log'); [...box.children].forEach(p => p.classList.add('old')); box.append(el('p', cls, text));
    while (box.children.length > 5) box.firstChild.remove();
    await wait(700 + text.length * 42);
  }
  async function ride(to) {
    const from = km, t0 = performance.now(), id = setInterval(() => { km = from + (to - from) * Math.min(1, (performance.now() - t0) / 1450); profile(); }, 33);
    await wait(1500); clearInterval(id); km = to; profile();
  }
  function ask(b) {
    return new Promise(res => {
      let sp = 'mid'; const list = el('div', 'opts'), q = el('p', '', b.q), bless = b === race.final && C.blessed(s, r); q.id = 'q';
      const draw = () => list.replaceChildren(...b.opts.filter(o => C.able(s, o)).map(o => {
        const no = o.disobey && !bless, p = C.chance(s, r, o, sp), m = el('div', 'm'), bt = button(o.t, no ? 'o d' : 'o', () => { $('ask').replaceChildren(); res([o, sp]); });
        m.append(el('span', '', C.AB[o.ab] + 'で勝負　脚 −' + C.costOf(s, o, sp) + (no ? '　指示に逆らう' : '')), el('b', '', s.ab.read >= 34 ? '見込み ' + Math.round(p * 100) + '％' : C.word(p)));
        bt.append(m); return bt;
      }));
      draw(); $('ask').replaceChildren(q, seg(Object.entries(C.SPEND).map(([k, v]) => [k, '脚 ' + v.name]), sp, '脚の使い方', k => { sp = k; draw(); }), list);
    });
  }
  async function play3d(o) {
    if (!scene) return;
    show('d3'); const kir = !race.noRival, name = kir ? '桐生' : '黒沢', cams = $('cams');
    cams.replaceChildren(...[['auto', '自動'], ['back', '後ろ'], ['side', '横'], ['front', '正面']].map(([k, n]) => { const b = button(n, '', () => { scene.camera(k); press(cams, b); }); b.setAttribute('aria-pressed', k === 'auto'); return b; }), button('とばす', '', () => scene.stop()));
    await scene.play({ ...o, rivalTeam: kir ? 1 : 3, rivalName: name, aceName: '三枝', say: x => { $('say').textContent = x; },
      cut: c => { for (const k of ['H', 'R', 'A']) { const e = $('cut' + k), on = !!c && c[2] === k && (k !== 'R' || kir); if (on) e.querySelector('b').textContent = c[3]; e.classList.toggle('on', on); } },
      lines: v => { $('lines').style.opacity = v ? 1 : 0; },
      hud: h => {
        $('left').textContent = h.left === null ? '最後の峠' : h.over ? 'ゴール' : '残り ' + Math.round(h.left * 50) * 10 + ' m';
        $('gap').textContent = name + 'との差 ' + (h.gap > 0 ? '＋' : '−') + (Math.abs(h.gap) / h.v).toFixed(1) + ' 秒';
      } });
    show('race'); profile();
  }
  async function runRace(id) {
    race = C.RACES[id]; r = C.startRace(s, id); km = 0;
    await say(race.solo ? 'pass' : 'school', race.solo ? 'mori' : 'coach', [...race.intro, race.target]);
    show('race'); $('rname').textContent = race.name; $('log').replaceChildren(); $('ask').replaceChildren(); profile();
    $('race').onclick = e => { if (wake && !e.target.closest('button')) wake(); };
    let o, sp, ok = true;
    for (const b of race.beats) {
      await ride(b.km); for (const l of b.say) await log(l);
      [o, sp] = await ask(b); const res = C.decide(s, r, o, sp, rng); await log('「' + o.t + '」');
      if (res.scene) await play3d({ type: 'follow', ok: res.ok, withAce: !!o.job });
      profile(); await log(res.text, res.ok ? 'good' : 'bad');
    }
    if (race.final) {
      await ride(race.km - .5); for (const l of race.final.say) await log(l);
      if (id !== 'pref') await log(C.blessed(s, r) ? '三枝先輩が振り返った。「…お前が行け。脚、残ってるんだろ」' : '監督の声。「三枝で行け。お前は、全部使い切れ」');
      [o, sp] = await ask(race.final); ok = C.decide(s, r, o, sp, rng).ok;
    } else await ride(race.km);
    const out = C.finish(s, r, o, ok, rng);
    if (race.final) await play3d(o.mode === 'lead' ? { type: 'lead', win: out.ace === 1 } : { type: 'attack', win: out.me === 1 });
    $('race').onclick = null; await result(out); await after(out);
  }
  const VERDICT = {
    may: ['目標の20位以内に入った。森下の記録帳に、花まるがついた。', '目標には届かなかった。でも、坂の苦しさは体が覚えた。'],
    pref: ['3位以内。夏の全国への切符をつかんだ！', '3位以内に届かなかった。三枝先輩の全国は、ここで終わった。'],
    nat: ['8位以内、入賞。表彰台の端で、緑のジャージが光った。', '入賞には届かなかった。それでも、全国の坂を最後まで登りきった。'],
    last: ['小さな大会の、小さな表彰台。先輩は、子どものように笑った。', '表彰台には届かなかった。先輩は、ゴールのあとも長く空を見ていた。'],
  };
  function result(o) {
    return new Promise(res => {
      show('result'); const g = el('div', 'two'), d = el('div', 'card');
      const card = (n, v) => { const c = el('div', 'card'), k = el('p', 'rank', v); k.append(el('small', '', '位')); c.append(el('p', 'soft', n), k); g.append(c); };
      card(s.name, o.me); if (o.ace) card('三枝 航', o.ace);
      d.append(el('p', '', o.id === 'nat' && o.best === 1 ? '山あいの無名校が、日本一になった。' : VERDICT[o.id][o.good ? 0 : 1]), el('p', 'soft', '参加 ' + o.field + '人'));
      $('result').replaceChildren(el('h2', '', o.name), g, d, button('次へ', 'go push', res));
    });
  }
  async function after(o) {
    if (o.id === 'may') return say('school', 'coach', [o.good ? '「悪くない。6月は、三枝の前を走れ」' : '「負け方を覚えたか。6月は、三枝の前を走れ」']);
    if (o.mode === 'lead') await say('pass', 'ace', o.ace === 1 ? ['「見たか！ おれ、勝ったぞ！」', '先輩は自転車を放り出して、真っ先にこちらへ走ってきた。', '「お前の背中、でかかったよ」'] : ['「悪い。届かなかった」', '先輩は謝って、それから背中をたたいた。「でも、最高の発射だった」']);
    else if (o.blessed) await say('pass', 'ace', o.me === 1 ? ['先輩が泣いている。自分が勝ったときより、ずっと。', '「言っただろ。お前が行けって」'] : ['「負けたなあ」。先輩は、なぜか満足そうだった。', '「来年は勝て。おれの分まで、とは言わない。お前の分だ」']);
    else await say('school', 'coach', o.me === 1 ? ['監督は表彰台を見ない。「勝ったな。…それで、三枝はどこだ」', '拍手の中で、緑のジャージだけが静かだった。'] : ['「指示を破って、負けた。覚えておけ」', '帰りの車で、誰も口を開かなかった。']);
    if (!race.noRival && o.mode === 'self') await say('pass', 'rival', [o.me === 1 ? '「…名前、もう一度聞かせろ。次は、忘れない」' : '「1年で、ここまで来るのか」。桐生は、初めてこちらを正面から見た。']);
  }

  /* ---------- 春から夏まで ---------- */
  async function year() {
    const [name, type] = await setup(); s = C.newGame(name, type, rng);
    await say('school', 'coach', ['山あいの町の県立高校、自転車部。部員は、お前を入れて8人。', '「久保寺だ。うちは強くない。だが、坂だけは売るほどある」']);
    await say('school', 'hayase', ['「おれ、早瀬 陸。同じ1年な。ゴール前なら誰にも負けねえ」']);
    await say('school', 'mori', ['「マネージャーの森下です。タイムも癖も、全部記録するからね」', '記録帳の1行目に、' + s.name + 'の持ち味が書かれた。「' + C.GIFTS[s.gift].name + '」――' + C.GIFTS[s.gift].text + '。']);
    await say('school', 'ace', ['「3年の三枝だ。今年が最後の夏。…よろしくな、' + s.name + '」']);
    for (s.month = 4; s.month <= 8; s.month++) {
      const camp = s.month === 7, bg = camp ? 'camp' : 'pass', [focus, power] = await month(), b = copy(), t = C.train(s, focus, power, rng, camp ? 2 : 1);
      const lines = [t.rest ? '走らない1か月。体の奥の重さが、少しずつ抜けていった。' : t.hurt ? '練習の終わりに、膝の裏へ鋭い痛みが走った。無理がたたって、2週間を休むことになった。' : camp ? '標高1000メートルの合宿所。朝も昼も夕方も、坂。' : C.pickOf(rng, ['学校の裏の峠を、毎日2本。', '田植えの済んだ田んぼに、8台の影が映る。', '放課後の峠道。ガードレールの向こうに、町の灯りがともる。']), change(b) + '　調子は「' + C.formWord(s.form) + '」'];
      const found = t.hint || (camp && s.talent.some(k => !s.known.includes(k)) ? C.reveal(s, s.talent.find(k => !s.known.includes(k))) : null);
      if (found) lines.push(found.text, '「' + C.AB[found.ab] + '」の素質に気づいた！');
      await say(bg, null, lines); await event(C.EVENTS[s.month]);
      const id = C.raceOf(s); if (id) await runRace(id);
    }
    await ending();
  }
  function ending() {
    return new Promise(res => {
      show('result'); const grow = k => s.ab[k] - s.start[k], ul = el('ul'), f = scene && scene.fps();
      const card = (t, body) => { const c = el('div', 'card'); c.append(el('b', '', t), body); return c; };
      s.results.forEach(o => ul.append(el('li', '', o.name.split('　')[0] + '　' + s.name + ' ' + o.me + '位' + (o.ace ? '／三枝 ' + o.ace + '位' : ''))));
      const ab = bars(el('div', 'bars'), Object.keys(C.AB).sort((x, y) => grow(y) - grow(x)).map(k => [C.AB[k] + (s.known.includes(k) ? '（素質）' : ''), s.ab[k], '', Math.round(s.ab[k]) + '（＋' + Math.round(grow(k)) + '）']));
      const tie = bars(el('div', 'bars'), [['監督の信頼', s.trust, 'v'], ['三枝', s.bond.ace], ['早瀬', s.bond.hayase], ['森下', s.bond.mori], ['桐生', s.bond.rival, 'v']]);
      $('result').replaceChildren(el('h2', '', '1年の夏が終わった'), card('戦績', ul), card('育った力', ab), card('人とのつながり', tie),
        el('p', 'soft', '三枝先輩は引退し、9月から新しいチームが始まる。テスト版はここまでです。' + (f ? '（3Dの滑らかさ：平均 ' + f.avg + '・遅いとき ' + f.low + ' コマ/秒）' : '')), button('もう一度、入部する', 'go push', res));
    });
  }

  (async () => {
    show('title');
    setTimeout(() => { try { scene = window.Scene3D.make($('gl')); } catch (e) { console.error(e); } }, 60); // 題名を先に出してから3Dを用意する
    window.touge = { get s() { return s; }, get scene() { return scene; } }; // 点検用
    await new Promise(res => { $('start').onclick = res; });
    for (;;) await year();
  })();
})();
