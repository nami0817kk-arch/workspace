// 画面。試合前の布陣・戦い方、試合中の進行と停止中の操作、試合後のふり返り。
(function () {
  'use strict';
  const YA = (globalThis.YA = globalThis.YA || {});
  const W = 68;
  const L = 105;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const POSN = { GK: 'GK', DF: 'DF', MF: 'MF', FW: 'FW' };
  // ポジションの札（色は大きな括り、文字は15個のうちの名前）
  const posChip = (p, label) => h('span', { class: 'pos ' + p.pos }, label || YA.POS_LABEL[p.main] || p.pos);
  // 適性の見え方：確かめていないうちは幅だけ（決定10）。向いている位置に気づいたら正確に出る
  function aptText(p, pos15) {
    const v = p.apt[pos15];
    if (p.bestKnown || pos15 === p.main || (p.subs && p.subs.indexOf(pos15) >= 0)) return YA.aptGrade(v) + Math.round(v);
    return Math.max(1, Math.round(v - 2)) + '〜' + Math.min(20, Math.round(v + 2));
  }
  // こなせるポジション（○以上）の札：登録・こなせる・（気づいていれば）本当に向いている
  function goodPosRow(p) {
    const list = YA.goodPositions(p).filter((q) => q === p.main || (p.subs && p.subs.indexOf(q) >= 0) || (p.bestKnown && q === p.best));
    if (list.indexOf(p.main) < 0) list.unshift(p.main);
    return h('span', { class: 'row', style: 'gap:3px;flex-wrap:wrap' }, list.map((q) => h('span', { class: 'aptchip' + (q === p.main ? ' cur' : ''), style: 'padding:1px 6px;font-size:11.5px' }, YA.POS_LABEL[q], h('b', {}, YA.aptLabel(p.apt[q])))));
  }
  function aptBlock(p) {
    if (p.pos === 'GK') return h('div', { class: 'note' }, 'GK（ほかのポジションの適性は、この版では見ません）');
    const top = [p.main].concat((p.subs || []).filter((q) => q !== p.main));
    if (p.bestKnown && top.indexOf(p.best) < 0) top.push(p.best);
    const row = h('div', { class: 'aptrow' }, top.map((q) => h('span', { class: 'aptchip' + (q === p.main ? ' cur' : '') + (p.bestKnown && q === p.best ? ' best' : '') }, YA.POS_LABEL[q], h('b', {}, aptText(p, q)), q === p.main ? h('span', { class: 'sub' }, '登録') : null)));
    const more = h('button', { class: 'btn sm', onclick: () => { if (YA._v) YA._v.modal((close) => aptModal(p, close)); } }, '全ポジション');
    return h('div', {}, h('div', { class: 'row', style: 'gap:5px;flex-wrap:wrap' }, row, more), h('div', { class: 'note', style: 'margin-top:2px' }, `利き足：${p.foot === 'R' ? '右' : p.foot === 'L' ? '左' : '両足'}（逆足の精度 ${p.ab['逆足の精度']}）` + (p.bestKnown ? `　向いているポジション：${YA.POS_LABEL[p.best]}` : '　本当に向いているポジションは、まだ分かっていません')));
  }
  function aptModal(p, close) {
    const g = h('div', { style: 'display:grid;grid-template-columns:repeat(5,1fr);gap:4px' }, YA.POS15.filter((q) => q !== 'GK').map((q) => h('div', { class: 'aptchip' + (q === p.main ? ' cur' : '') + (p.bestKnown && q === p.best ? ' best' : ''), style: 'justify-content:space-between;padding:6px 8px' }, YA.POS_LABEL[q], h('b', {}, aptText(p, q)))));
    return h('div', { class: 'sheet-in', style: 'flex:none;align-self:center;margin:auto;width:min(620px,96%);padding:12px;gap:7px' },
      h('div', { class: 'h' }, `${p.name} のポジション適性（1〜20）`), g,
      h('div', { class: 'note' }, '◎ 本職（17以上）・○ こなせる（14以上）・△ 不慣れ（10以上）・× 不向き。「〜」の幅は、まだ確かめていないという意味です。見る目の高い指導者や、試合での気づきで、本当に向いているポジションが分かってきます。向いていないポジションにも置けますが、力が出にくく、慣れるまで数か月かかります。'),
      h('button', { class: 'btn pri', onclick: close }, '閉じる'));
  }
  YA._apt = { posChip, aptBlock, goodPosRow };

  // DOM の append・prepend・replaceChildren は、null を「null」という文字にして画面に出してしまう。
  // 画面の組み立てでは「条件 ? 部品 : null」を多用するので、null・undefined・false は黙って捨てる
  if (globalThis.Element && !Element.prototype._yaSafe) {
    for (const k of ['append', 'prepend', 'replaceChildren']) {
      const orig = Element.prototype[k];
      Element.prototype[k] = function (...a) {
        return orig.apply(this, a.filter((x) => x != null && x !== false));
      };
    }
    Element.prototype._yaSafe = true;
  }

  // ---------- 小さな道具 ----------
  function h(tag, attrs, ...kids) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (v == null || v === false) continue;
      if (k === 'class') e.className = v;
      else if (k === 'style') e.style.cssText = v;
      else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
      else if (k === 'html') e.innerHTML = v;
      else if (k === 'why') e.dataset.why = v;
      // 押すと下に説明を出す（title の長押しは iPhone で見えない。2026-11-17 点検）
      else if (k === 'tip') { if (v) { e.dataset.tip = v; e.setAttribute('aria-label', v); } }
      else e.setAttribute(k, v === true ? '' : v);
    }
    for (const c of kids.flat()) if (c != null && c !== false) e.append(c.nodeType ? c : document.createTextNode(String(c)));
    return e;
  }
  // 短い知らせ（画面の下に2.5秒）
  YA.toast = function (msg) {
    try {
      let t = document.getElementById('ya-toast');
      if (!t) { t = document.createElement('div'); t.id = 'ya-toast'; t.style.cssText = 'position:fixed;left:50%;bottom:calc(14px + env(safe-area-inset-bottom,0px));transform:translateX(-50%);max-width:86%;background:rgba(20,32,58,.94);color:#fff;padding:9px 14px;border-radius:10px;font-size:13px;font-weight:700;z-index:99;box-shadow:0 4px 14px rgba(0,0,0,.35);transition:opacity .25s;pointer-events:none;text-align:center;line-height:1.45'; document.body.append(t); }
      t.textContent = msg;
      t.style.opacity = '1';
      clearTimeout(YA._toastT);
      YA._toastT = setTimeout(() => { t.style.opacity = '0'; }, 3500);
    } catch (e) { /* 画面が無い */ }
  };
  // 押せないボタン（pointer-events:none で指が通り抜ける）に触れたら、理由を出す
  try {
    document.addEventListener('click', (ev) => {
      if (ev.target && ev.target.closest && ev.target.closest('button:not([disabled])')) return;
      const x = ev.clientX, y = ev.clientY;
      for (const b of document.querySelectorAll('button[disabled]')) {
        const r = b.getBoundingClientRect();
        if (r.width && x >= r.left && x <= r.right && y >= r.top && y <= r.bottom) {
          YA.toast(b.dataset.why || 'いまは押せません');
          return;
        }
      }
      // 説明つきの札（tip）に触れたら、その説明を下に出す
      const tipEl = ev.target && ev.target.closest && ev.target.closest('[data-tip]');
      if (tipEl && !tipEl.closest('button')) YA.toast(tipEl.dataset.tip);
    }, true);
  } catch (e) { /* node での点検 */ }
  const svgNS = 'http://www.w3.org/2000/svg';
  function s(tag, attrs, ...kids) {
    const e = document.createElementNS(svgNS, tag);
    for (const [k, v] of Object.entries(attrs || {})) e.setAttribute(k, v);
    for (const c of kids.flat()) if (c != null) e.append(c.nodeType ? c : document.createTextNode(String(c)));
    return e;
  }

  // ---------- 保存（端末内。Flutter があればそちらにも写す） ----------
  const mem = {};
  const has = (o, k) => Object.prototype.hasOwnProperty.call(o, k);
  const store = {
    // 中身はあるのに読めなかった名前（壊れたセーブ）。黙って「無い」扱いにしない（loadCfg が見る）
    broken: {},
    get(k, d) {
      // この起動で書いた値を先に見る（消した＝null もそのまま。起動時に渡された古い値に戻らないように）
      if (has(mem, k)) return mem[k] != null ? mem[k] : d;
      let bad = false;
      try {
        if (globalThis.__BOOT && globalThis.__BOOT.store && globalThis.__BOOT.store[k] != null) return JSON.parse(globalThis.__BOOT.store[k]);
      } catch (e) { bad = true; }
      try {
        const v = localStorage.getItem('ya_' + k);
        if (v != null) return JSON.parse(v);
      } catch (e) { if (e instanceof SyntaxError) bad = true; }
      if (bad) store.broken[k] = true;
      return d;
    },
    // 書けたら true（端末の保存か Flutter への受け渡しのどちらかが通れば。Flutter 側で書けなければ saveFail が届く）
    set(k, v) {
      mem[k] = v;
      delete store.broken[k];
      let ok = false;
      let j;
      try {
        j = JSON.stringify(v);
      } catch (e) {
        return false;
      }
      try {
        localStorage.setItem('ya_' + k, j);
        ok = true;
      } catch (e) {}
      try {
        if (globalThis.YouthApp) { globalThis.YouthApp.postMessage(JSON.stringify({ k, v: j })); ok = true; }
      } catch (e) {}
      return ok;
    },
  };

  // ---------- アプリの状態 ----------
  const app = {
    tab: 'home',
    view: 'pre', // pre | play | result
    opp: 0,
    seed: (Date.now() % 100000) + 1,
    cfg: null, // 保存した布陣・役割・戦い方
    autoStop: true,
    speed: store.get('speed', '1'),
    selected: 0,
    ptab: 'tactic',
    match: null,
    last: null,
  };

  function newOurs() {
    if (app.w) return YA.teamFromWorld(app.w, 'A');
    const t = YA.makeOurs(1);
    if (app.cfg) applyCfg(t, app.cfg);
    return t;
  }
  // 試合前の布陣・役割・戦い方の変更を、名簿（世界）に書き戻す
  function persistTeam(t) {
    const w = app.w;
    if (!w) return;
    w.lineupA = JSON.parse(JSON.stringify(t.lineup));
    w.benchA = t.bench.slice();
    w.tactic = JSON.parse(JSON.stringify(t.tactic));
    w.formation = t.formation;
    YA.saveWorld();
  }
  function snapCfg(t) {
    return JSON.parse(JSON.stringify({ lineup: t.lineup, bench: t.bench, tactic: t.tactic, formation: t.formation }));
  }
  function applyCfg(t, c) {
    t.lineup = JSON.parse(JSON.stringify(c.lineup));
    t.bench = c.bench.slice();
    t.tactic = JSON.parse(JSON.stringify(c.tactic));
    t.formation = c.formation;
  }
  // 保存を開いたとき：役割は自動に、戦い方は型の既定値に（2026-11-28 選手の指示・つまみ・攻める方向・クロスの種類を画面から外した。
  // 前の保存で選んだ役割や変えた値が残っていたら直す。キッカーは残す）
  YA.tidyTactics = function (w) {
    [w.lineupA, w.lineupB].forEach((l) => (l || []).forEach((sl, i) => { YA.fixSlotRole(sl, i); if (YA.autoSlotRole) YA.autoSlotRole(sl, i, w.players[sl.pid]); }));
    if (w.tactic && YA.plainTactic) w.tactic = YA.plainTactic(w.tactic);
    w.autoRole = 1; // これ以降、試合のチームを作るたびに役割を自動で当てる（func.js の teamFromWorld）
  };
  function loadCfg() {
    const c = store.get('cfg', null);
    app.cfg = c && c.lineup && c.lineup.length === 11 && c.bench && c.bench.length === 9 ? c : null;
    app.autoStop = store.get('autoStop', true);
    app.stopOnScore = store.get('stopOnScore', false);
    app.slot = store.get('slot', 0);
    YA.sfx.on = store.get('sfx', true) !== false;
    if (YA.bgm) YA.bgm.on = store.get('bgm', true) !== false;
    if (YA.entSet) { YA.entSet(store.get('ent', null)); YA.shopStart(); }
    const key = YA.slotKey(app.slot);
    const sw = store.get(key, null);
    // 保存がなければ「新しく始める」画面（指導者の作成）から
    app.w = sw && sw.v >= YA.SAVE_V && sw.players && sw.lineupA ? sw : null;
    // 前の版（★と覚醒の鍵の仕組み）の保存は読み込まず、新しく始める（2026-11-26。新しく始める画面で一言出す）
    app.oldSave = !app.w && YA.isOldSave(sw);
    // 保存はあるのに読めない（壊れている・形が違う）ときは、黙って新しく始めない。選ばせる（views3 の newgame が出す）
    app.loadErr = !app.w && !app.oldSave && (sw != null || store.broken[key]) ? { slot: app.slot } : null;
    if (app.w) {
      if (!app.w.tut) app.w.tut = { on: false };
      YA.tidyTactics(app.w);
      YA.saveWorld();
    }
  }

  // ---------- 選手の表示 ----------
  // 長い名前を n 字までに切る（はみ出す分は「…」）。試合の上の帯で使う
  YA.clipName = (s, n) => { const a = [...String(s || '')]; return a.length > n ? a.slice(0, n - 1).join('') + '…' : a.join(''); };
  // 名字だけ。外国籍の子（「ジャック・ウィルソン」のように中黒でつなぐ名前）は最後の部分（2026-11-16 ボードで長く出て重なっていた）
  const surname = (p) => { const n = p.name.split(' ')[0]; return n.includes('・') ? n.split('・').pop() : n; };
  // 学年の印（自分のチームの選手だけ。相手は学年を持たない）
  const gtag = (p) => (p && p.grade ? h('span', { class: 'gtag g' + p.grade }, '高' + p.grade) : null);
  // 見えている性格だけ（persona.js：新入生の性格は時間をかけて見えてくる）
  const visP = (p) => (YA.persVisible ? YA.persVisible(p) : p.pers);
  function persText(p) {
    const pv = visP(p);
    const keys = Object.keys(pv).filter((g) => pv[g] !== 'ふつう');
    return keys.map((g) => pv[g]).join('・') || 'ふつう';
  }
  function persChips(p, all) {
    const pv = visP(p);
    const keys = Object.keys(pv).filter((g) => all || pv[g] !== 'ふつう');
    if (!keys.length) return [h('span', { class: 'chip gray' }, '性格：ふつう')];
    return keys.map((g) => h('span', { class: 'chip pers', tip: YA.PERS_NOTE[pv[g]] ? `${pv[g]}：${YA.PERS_NOTE[pv[g]]}` : '' }, pv[g]));
  }
  // 性格と、その意味（1行ずつ）
  function persExplain(p) {
    const pv = visP(p);
    const keys = Object.keys(pv).filter((g) => pv[g] !== 'ふつう');
    if (!keys.length) return h('div', { class: 'note' }, 'ふつう（目立った癖はない）');
    return h('div', {}, keys.map((g) => h('div', { class: 'row', style: 'gap:5px;margin-top:2px' }, h('span', { class: 'chip pers' }, pv[g]), h('span', { class: 'note' }, YA.PERS_NOTE[pv[g]] || ''))));
  }
  // 棒の濃い部分＝いまの値、薄い緑＝次の+1までの進み。右の緑＝今月の伸び、灰＝今年の伸び
  function abBar(name, v, gain, prog, yr) {
    const c = v >= 15 ? '#1a9d57' : v >= 11 ? '#2f7ed8' : v >= 8 ? '#8fa3c4' : '#c7d0e0';
    const pg = prog && v < 20 ? Math.min(0.99, prog) : 0;
    const bar = h('div', { class: 'bar', style: 'position:relative' }, h('i', { style: `width:${(v / 20) * 100}%;background:${c}` }));
    if (pg > 0.05) bar.append(h('i', { style: `position:absolute;left:${(v / 20) * 100}%;top:0;height:100%;width:${(pg / 20) * 100}%;background:#9bdcb4;border-radius:0 3px 3px 0` }));
    return h('div', { class: 'ab' }, h('b', {}, name), bar, h('em', { style: `color:${v >= 15 ? '#1a9d57' : 'inherit'}` }, v),
      gain ? h('span', { style: 'color:#1a9d57;font-weight:900;font-size:11px;width:20px' }, '+' + gain) : h('span', { style: 'width:20px' }),
      yr ? h('span', { style: 'color:#7b879b;font-weight:700;font-size:11px;width:22px' }, (yr > 0 ? '+' : '') + yr) : h('span', { style: 'width:22px' }));
  }
  // 金の特性に近いもの（効いた試合の数と能力）。世界の選手だけ（trUse を持つ。p.tu は戦術理解なので別名）
  function goldHint(p) {
    if (!YA.goldReady || !p.ab || !p.traits) return null;
    const c = p.traits.filter((x) => YA.GOLD && YA.GOLD[x] && !YA.isGold(p, x)).map((x) => [x, YA.goldReady(p, x)]).sort((a, b) => (b[1].used / YA.GOLD_USES + b[1].ab / YA.GOLD_AB) - (a[1].used / YA.GOLD_USES + a[1].ab / YA.GOLD_AB))[0];
    if (!c) return null;
    const aff = (YA.TRAIT_AFF[c[0]] || []).join('・');
    return h('div', { class: 'sub', style: 'margin-top:2px' }, `金まで：「${c[0]}」→「${YA.GOLD[c[0]]}」　効いた試合 ${Math.min(c[1].used, YA.GOLD_USES)}/${YA.GOLD_USES}・${aff}の平均 ${c[1].ab}/${YA.GOLD_AB}`);
  }
  function playerCard(t, p, opts) {
    opts = opts || {};
    const idx = t.lineup.findIndex((x) => x.pid === p.id);
    const posKey = p.pos;
    const isGK = p.pos === 'GK';
    const top = (isGK ? YA.AB_GK : YA.AB_FIELD).map((n) => [n, p.ab[n]]).sort((a, b) => b[1] - a[1]);
    const wrap = h('div', {});
    wrap.append(
      h('div', { class: 'row' }, posChip(p), h('div', { class: 'grow' }, h('div', { class: 'h' }, `${p.num}  ${p.name}`, p.grade ? `  （高${p.grade}）` : ''), h('div', { class: 'sub' }, `${p.height}cm  /  調子 ${p.form > 0 ? '+' : ''}${p.form}  /  自信 ${Math.round(p.conf)}  /  戦術理解 ${Math.round(p.tu == null ? 40 : p.tu)}` + (p.nation && p.nation !== '日本' ? `  /  ${p.nation}` : '')))),
      h('div', { style: 'margin-top:5px' }, h('div', { class: 'note' }, 'ポジションの適性'), aptBlock(p)),
      h('div', { style: 'margin-top:5px' }, h('div', { class: 'note' }, '性格'), persExplain(p)),
      h('div', { style: 'margin-top:5px' }, h('div', { class: 'note' }, '特性'), h('div', { class: 'row', style: 'flex-wrap:wrap;gap:3px' }, p.traits.length ? p.traits.map((x) => (YA.isGold(p, x) ? h('span', { class: 'chip gold', tip: '金の特性（もとは「' + x + '」・効き' + YA.GOLD_MULT + '倍）' }, '金 ' + YA.GOLD[x]) : h('span', { class: 'chip trait', tip: YA.GOLD && YA.GOLD[x] ? `${x}：使い込むと金の特性「${YA.GOLD[x]}」になれる` : '' }, x))) : h('span', { class: 'sub' }, 'なし')), goldHint(p)),
    );
    const list = opts.all ? (isGK ? YA.AB_GK.concat(['フィールド']) : YA.AB_FIELD) : top.slice(0, 8).map((x) => x[0]);
    if (opts.all) {
      const groups = isGK ? [['GK', YA.AB_GK]] : [['技術', YA.AB_TECH], ['頭', YA.AB_MENTAL], ['体', YA.AB_PHYS]];
      for (const [gn, ns] of groups) wrap.append(h('div', { class: 'note', style: 'margin:6px 0 2px;font-weight:800;color:var(--navy)' }, gn), h('div', { class: 'abg' }, ns.map((n) => abBar(n, p.ab[n], (YA.growthOf(p).month[n]) || (p.gain && p.gain[n]), p.prog && p.prog[n], YA.growthOf(p).year[n]))));
    } else {
      wrap.append(h('div', { class: 'note', style: 'margin:6px 0 2px;font-weight:800;color:var(--navy)' }, '目立つ能力'), h('div', { class: 'abg' }, list.map((n) => abBar(n, p.ab[n], (YA.growthOf(p).month[n]) || (p.gain && p.gain[n]), p.prog && p.prog[n], YA.growthOf(p).year[n]))));
    }
    return wrap;
  }

  // ---------- 布陣ボード（指で動かす・升目に吸い付く） ----------
  // 横向き（右へ攻める）。左サイドが上。相手陣の奥（92m より先）は使わないので切り落として、そのぶん大きく見せる
  const VIEW_LEN = 92;
  const TALL_K = 0.65, TALL_S = 0.8;
  function boardEl(t, opts) {
    // 縦画面（2026-12-04 縦だけにした）では縦長のピッチ（上が相手ゴール）に描く。芝と線は横の絵を回して描き、
    // 選手・名前・位置の札は回さずに縦の座標へ置く（字が横倒しにならない）。jsdom など matchMedia が無いときは横のまま
    const tall = !!(globalThis.matchMedia && globalThis.matchMedia('(orientation:portrait)').matches);
    // 縦のピッチは縦方向を TALL_K に詰める（2026-12-07「フォーメーションが大きすぎる」：幅いっぱいで高さ約500px→約300px）。丸と字は TALL_S 倍
    const K = tall ? TALL_K : 1;
    const wrap = h('div', { class: 'board' + (tall ? ' tall' : '') });
    const svg = s('svg', { viewBox: tall ? `-3 0 ${W + 6} ${(VIEW_LEN + 7) * K}` : `-3 -3 ${VIEW_LEN + 3} ${W + 6}`, preserveAspectRatio: 'xMidYMid meet' });
    // 横の絵の座標 (長さ方向, 幅方向) → 縦の絵：(幅方向, VIEW_LEN − 長さ方向)
    const pitch = tall ? s('g', { transform: `matrix(0 ${-K} 1 0 0 ${VIEW_LEN * K})` }) : svg;
    if (tall) svg.append(pitch);
    const stripes = 9;
    for (let i = 0; i < stripes; i++) pitch.append(s('rect', { x: -3 + ((VIEW_LEN + 3) / stripes) * i, y: -3, width: (VIEW_LEN + 3) / stripes + 0.1, height: W + 6, fill: i % 2 ? '#2f9a5f' : '#37a869' }));
    const ln = { stroke: 'rgba(255,255,255,.9)', 'stroke-width': 0.5, fill: 'none' };
    pitch.append(s('rect', Object.assign({ x: 0, y: 0, width: L, height: W }, ln)), s('line', Object.assign({ x1: L / 2, y1: 0, x2: L / 2, y2: W }, ln)), s('circle', Object.assign({ cx: L / 2, cy: W / 2, r: 9.15 }, ln)));
    pitch.append(s('rect', Object.assign({ x: 0, y: 13.84, width: 16.5, height: 40.32 }, ln)), s('rect', Object.assign({ x: 0, y: 24.84, width: 5.5, height: 18.32 }, ln)));
    svg.append(tall ? s('text', { x: W, y: 3.6, 'text-anchor': 'end', fill: 'rgba(255,255,255,.8)', 'font-size': 3, 'font-weight': 800 }, '▲ 攻める方向') : s('text', { x: VIEW_LEN - 1, y: 2.4, 'text-anchor': 'end', fill: 'rgba(255,255,255,.8)', 'font-size': 3, 'font-weight': 800 }, '攻める方向 ▶'));
    // 横の位置 x（0=左サイド）と縦の位置 y（0=自陣ゴール）→ 画面の座標（縦は上が相手ゴール）
    const at = tall ? (x, y) => ({ sx: x * W, sy: K * (VIEW_LEN - (4 + y * 78)) }) : (x, y) => ({ sx: 4 + y * 78, sy: x * W });
    // 置ける立ち位置（定番の布陣の位置を集めたもの）。動かしている間だけ、ポジション名つきで見える
    const grid = s('g', { opacity: 0.0, id: 'gridDots' });
    for (const sp of spots()) {
      const { sx, sy } = at(sp.x, sp.y);
      grid.append(s('circle', { cx: sx, cy: sy, r: 3.6, fill: 'rgba(255,255,255,.18)', stroke: '#fff', 'stroke-width': 0.35, 'stroke-dasharray': '1 0.8' }), s('text', { x: sx, y: sy + 1.1, 'text-anchor': 'middle', fill: '#fff', 'font-size': 2.8, 'font-weight': 800 }, YA.POS_LABEL[YA.pos15OfPoint(sp.x, sp.y)]));
    }
    svg.append(grid);
    const layer = s('g', {});
    svg.append(layer);
    wrap.append(svg);
    const colors = { GK: '#f39c12', DF: '#2f7ed8', MF: '#16a34a', FW: '#e0453a' };
    const lab = (y, fill, size, str) => s('text', { y, 'text-anchor': 'middle', fill, 'font-size': size, 'font-weight': 900, stroke: 'rgba(0,0,0,.55)', 'stroke-width': 0.8, 'paint-order': 'stroke' }, str);
    let drag = null;
    function draw() {
      layer.replaceChildren();
      // 名前と位置の札の重なりを避ける（2026-11-16「西村」と「岡田」などが重なっていた）。
      // 名前は丸の上が基本。すぐ上に別の子がいれば丸の下へ。位置の札は丸の右が基本で、右に近い子がいれば名前と反対側の下か上へ
      const pts = t.lineup.map((sl) => at(sl.x, sl.y));
      const overlays = [];
      const near = (i, fx) => pts.some((q, j) => j !== i && fx(q.sx - pts[i].sx, q.sy - pts[i].sy));
      // 名前の札どうしの重なりをほどく（2026-11-21：横に並んだ「小林」と「山本」がまだ重なっていた）。
      // まず上か下かを決め、札の箱が重なる組は下の子を反対側へ。それでも重なれば左右へ押し分ける
      const NAME_UP = -5.8, NAME_DOWN = 8.6;
      const nm = t.lineup.map((sl, i) => { const s0 = surname(t.players[sl.pid]); return { off: near(i, (dx, dy) => Math.abs(dx) < 11 && dy < 0 && dy > -13) ? NAME_DOWN : NAME_UP, dx: 0, w: s0.length * 3.4 + 1 }; });
      const hit = (i, j) => Math.abs((pts[i].sx + nm[i].dx) - (pts[j].sx + nm[j].dx)) < (nm[i].w + nm[j].w) / 2 && Math.abs((pts[i].sy + nm[i].off) - (pts[j].sy + nm[j].off)) < 3.8;
      for (let k = 0; k < 4; k++) for (let i = 0; i < nm.length; i++) for (let j = i + 1; j < nm.length; j++) {
        if (!hit(i, j)) continue;
        const b = pts[j].sy >= pts[i].sy ? j : i;
        nm[b].off = nm[b].off === NAME_UP ? NAME_DOWN : NAME_UP;
        if (!hit(i, j)) continue;
        nm[b].off = nm[b].off === NAME_UP ? NAME_DOWN : NAME_UP;
        const gap = (nm[i].w + nm[j].w) / 2 - Math.abs((pts[i].sx + nm[i].dx) - (pts[j].sx + nm[j].dx)) + 0.4;
        const sgn = pts[j].sx + nm[j].dx >= pts[i].sx + nm[i].dx ? 1 : -1;
        nm[i].dx -= sgn * gap / 2; nm[j].dx += sgn * gap / 2;
      }
      // 名前が隣の子の位置の札（丸の右の「CB◎20」）に重なるときも、上下を替えるか横へ逃がす
      const posBox = (j) => (near(j, (dx, dy) => dx > 0 && dx < 17 && Math.abs(dy) < 6) ? null : { x0: pts[j].sx + 5.1, x1: pts[j].sx + 16.5, y0: pts[j].sy - 1.4, y1: pts[j].sy + 1.8 });
      const onPos = (i, j) => { const q = posBox(j); if (!q) return false; const cx = pts[i].sx + nm[i].dx, cy = pts[i].sy + nm[i].off; return cx + nm[i].w / 2 > q.x0 && cx - nm[i].w / 2 < q.x1 && cy > q.y0 - 0.6 && cy - 3 < q.y1; };
      // ぶつかる数がいちばん少ない置き場所（上か下・左右に少しずらす）を選ぶ。ぶつからなければ動かさない
      const clash = (i) => nm.reduce((c, x, k) => c + (k !== i && (hit(i, k) || onPos(i, k)) ? 1 : 0), 0);
      for (let r = 0; r < 2; r++) for (let i = 0; i < nm.length; i++) {
        if (!clash(i)) continue;
        const o0 = nm[i].off, d0 = nm[i].dx;
        let best = null;
        for (const off of [o0, o0 === NAME_UP ? NAME_DOWN : NAME_UP]) for (const dd of [0, -3, 3, -6, 6, -9, 9]) {
          nm[i].off = off; nm[i].dx = d0 + dd;
          const c = clash(i);
          if (!best || c < best.c) best = { c, off, dx: d0 + dd };
          if (!c) break;
        }
        nm[i].off = best.off; nm[i].dx = best.dx;
      }
      t.lineup.forEach((sl, i) => {
        const p = t.players[sl.pid];
        const { sx, sy } = at(sl.x, sl.y);
        const nameBelow = nm[i].off === NAME_DOWN;
        const posAlt = near(i, (dx, dy) => dx > 0 && dx < 17 && Math.abs(dy) < 6);
        const pos = YA.posOfSlot(sl, i);
        const p15 = YA.pos15OfSlot(sl, i);
        const grade = YA.aptGrade(p.apt ? p.apt[p15] : 17);
        const sel = opts.selected && opts.selected() === i;
        const g = s('g', { transform: `translate(${sx} ${sy})${tall ? ` scale(${TALL_S})` : ''}`, style: 'cursor:grab' });
        if (sel) g.append(s('circle', { r: 6.6, fill: 'none', stroke: '#ffd54a', 'stroke-width': 1.2 }));
        // 適性が合っていない枠は、丸のふちを黄（△）・赤（×）にする
        const ring = grade === '×' ? '#ff4d4d' : grade === '△' ? '#ffd54a' : '#fff';
        g.append(s('circle', { r: 4.6, cx: 0.4, cy: 0.9, fill: 'rgba(0,0,0,.3)' }), s('circle', { r: 4.6, fill: colors[pos], stroke: ring, 'stroke-width': ring === '#fff' ? 0.9 : 1.5 }), s('text', { y: 1.7, 'text-anchor': 'middle', fill: '#fff', 'font-size': 4.6, 'font-weight': 900 }, p.num));
        { const tl = lab(nm[i].off, '#fff', 3.4, surname(p)); if (nm[i].dx) tl.setAttribute('x', nm[i].dx.toFixed(2)); tl.setAttribute('class', 'bname'); g.append(tl); }
        // ポジション名と適性は丸の右に（縦に並ぶ最終ラインでも、名前と重ならない）
        // GK も適性が合っていないときは記号を出す（ふちの色だけでは分からない。2026-11-17 点検）
        // 縦のボードで右のタッチライン際の子は、札が端で切れるので丸の左へ
        // （左にも近い子がいれば、丸の上か下へ）
        const edgeR = tall && !posAlt && sx > W - 12;
        const posLeft = edgeR && !near(i, (dx, dy) => dx < 0 && dx > -17 && Math.abs(dy) < 6);
        if (p15 !== 'GK' || grade === '△' || grade === '×') g.append(s('text', Object.assign({ x: 5.3, y: 1.1, 'text-anchor': 'start', fill: ring === '#fff' ? '#fff6c2' : ring, 'font-size': 2.8, 'font-weight': 900, stroke: 'rgba(0,0,0,.55)', 'stroke-width': 0.8, 'paint-order': 'stroke' }, posAlt || (edgeR && !posLeft) ?{ x: 0, y: nameBelow ? -5.6 : 8.2, 'text-anchor': 'middle' } : posLeft ? { x: -5.3, 'text-anchor': 'end' } : {}),YA.POS_LABEL[p15] + (p15 === 'GK' ? grade : YA.aptLabel(p.apt ? p.apt[p15] : 17))));
        // 役割は 2026-11-28 から自動（選ぶ画面をなくした）なので、ボードには出さない（showRole を渡したときだけ）
        if (opts.showRole && opts.showRole()) {
          // 役割の札は濃い下地を敷いて、隣の子の名前と重なっても読めるように（2026-11-16「ゴールキ…・守」が名前に重なっていた）
          const fit = YA.Match.prototype.roleFit.call(null, t, i);
          // 長い役割名は切らずに決まった短い名前で（2026-11-18 ユーザビリティ8：「ゴールキ…」と切れていた）
          const txt = YA.roleShort(sl.role) + (YA.DUTY[sl.duty] ? '・' + YA.DUTY[sl.duty].short : '');
          const ty = p15 === 'GK' ? 1.1 : posAlt ? 1.1 : 4.3;
          // 札はほかの子の上に重ねるので、あとでまとめて最後に描く（選手の並びの順番は変えない）
          overlays.push({ sel, el: s('g', { transform: `translate(${sx} ${sy})`, 'pointer-events': 'none' }, s('rect', { x: 4.9, y: ty - 2.3, width: txt.length * 2.3 + 1, height: 3.1, rx: 0.8, fill: 'rgba(12,28,56,.88)' }),
            s('text', { x: 5.4, y: ty, 'text-anchor': 'start', fill: fit < 0 ? '#ffb3b3' : fit > 0 ? '#fff3b0' : '#e8f5ec', 'font-size': 2.3, 'font-weight': 800 }, txt)) });
        }
        g.addEventListener('pointerdown', (ev) => {
          ev.preventDefault();
          g.setPointerCapture(ev.pointerId);
          drag = { i, g, moved: false };
          opts.onSelect && opts.onSelect(i);
          grid.setAttribute('opacity', 0.6);
        });
        g.addEventListener('pointermove', (ev) => {
          if (!drag || drag.i !== i) return;
          const pt = svg.createSVGPoint();
          pt.x = ev.clientX;
          pt.y = ev.clientY;
          const q = pt.matrixTransform(svg.getScreenCTM().inverse());
          // いちばん近い立ち位置に吸い付く
          let best = null;
          let bd = 1e9;
          for (const sp of spots()) {
            const a2 = at(sp.x, sp.y);
            const d = Math.hypot(a2.sx - q.x, a2.sy - q.y);
            if (d < bd) { bd = d; best = sp; }
          }
          if (!best) return;
          drag.sp = best;
          drag.moved = true;
          const a3 = at(best.x, best.y);
          g.setAttribute('transform', `translate(${a3.sx} ${a3.sy})${tall ? ` scale(${TALL_S})` : ''}`);
        });
        const up = () => {
          if (!drag || drag.i !== i) return;
          grid.setAttribute('opacity', 0);
          if (drag.moved && drag.sp) {
            const nx = drag.sp.x;
            const ny = drag.sp.y;
            const other = t.lineup.findIndex((x, j) => j !== i && Math.abs(x.x - nx) < 0.02 && Math.abs(x.y - ny) < 0.02);
            if (other >= 0) {
              t.lineup[other].x = t.lineup[i].x;
              t.lineup[other].y = t.lineup[i].y;
              fixRole(t, other);
            }
            t.lineup[i].x = nx;
            t.lineup[i].y = clamp(ny, 0.01, 0.97);
            fixRole(t, i);
            t.formation = 'カスタム';
            opts.onChange && opts.onChange();
          }
          drag = null;
          draw();
        };
        g.addEventListener('pointerup', up);
        g.addEventListener('pointercancel', up);
        layer.append(g);
      });
      // 役割の札は最後に（選んでいる子の札がいちばん上）
      for (const o of overlays.sort((a, b) => a.sel - b.sel)) layer.append(o.el);
    }
    draw();
    wrap.redraw = draw;
    return wrap;
  }
  // 役割は自動（得意な役割か位置の既定。2026-11-28 選手の指示をなくした）
  function fixRole(t, i) {
    const sl = t.lineup[i];
    YA.fixSlotRole(sl, i);
    if (YA.autoSlotRole) YA.autoSlotRole(sl, i, t.players[sl.pid]);
  }
  // 置ける立ち位置：定番の布陣の位置（GKを除く）を重ならないよう集めたもの
  let SPOTS = null;
  function spots() {
    if (SPOTS) return SPOTS;
    SPOTS = [];
    for (const fm of Object.values(YA.FORMATIONS)) for (const sp of fm) {
      if (sp.y < 0.08) continue;
      if (!SPOTS.some((q) => Math.abs(q.x - sp.x) < 0.06 && Math.abs(q.y - sp.y) < 0.05)) SPOTS.push({ x: sp.x, y: sp.y });
    }
    return SPOTS;
  }
  // おまかせ編成：いまの布陣の枠に、Aの動ける選手から「力×その位置の適性」で11人を選ぶ（役割は自動で当たる）
  function autoSquad(t) {
    const ok = (p) => p.inj <= 0 && !(p.away > 0) && !(p.suspend > 0);
    const fm = t.lineup.map((s2) => ({ x: s2.x, y: s2.y }));
    const w = app.w;
    // Aの20人から選ぶ（Bは入れない）
    const all = w ? Object.values(w.players).filter((p) => p.team === 'A') : Object.values(t.players);
    const pool = all.filter(ok);
    if (!pool.some((p) => p.pos === 'GK')) {
      const g = all.filter((p) => p.pos === 'GK')[0];
      if (g) pool.push(g);
    }
    const lineup = YA.fillSlots(fm, pool);
    const rest = all.filter((p) => !lineup.some((l) => l && l.pid === p.id)).sort((a, b) => ok(b) - ok(a) || YA.ovr(b) - YA.ovr(a));
    // ベンチ9人：控えのGKを1人は入れる
    const gk = rest.find((p) => p.pos === 'GK' && ok(p));
    const bench = (gk ? [gk] : []).concat(rest.filter((p) => p !== gk)).slice(0, 9).map((p) => p.id);
    if (w) {
      persistTeam(t);
      w.lineupA = lineup;
      w.benchA = bench;
      w.lineupA.forEach((sl, i) => { YA.fixSlotRole(sl, i); YA.autoSlotRole(sl, i, w.players[sl.pid]); });
      YA.saveWorld();
    } else {
      t.lineup = lineup;
      t.bench = bench;
      t.lineup.forEach((_, i) => fixRole(t, i));
    }
  }
  // 適性の合っていない先発（○未満）
  function offPos(t) {
    return t.lineup.map((sl, i) => ({ i, p: t.players[sl.pid], p15: YA.pos15OfSlot(sl, i) })).filter((x) => x.p && x.p.apt && x.p.apt[x.p15] < 14);
  }

  // 定番の形を当てはめる。近い選手が近い位置に入る
  function applyFormation(t, name) {
    const fm = YA.FORMATIONS[name];
    const cur = t.lineup.map((s2, i) => ({ i, pid: s2.pid, p: t.players[s2.pid], role: s2.role }));
    const left = cur.slice();
    const out = new Array(11);
    // GKを先に。ほかは、その位置の適性が一番高い選手を置く
    const order = fm.map((_, k) => k).sort((a1, b1) => (YA.pos15OfSlot(fm[a1], a1) === 'GK' ? -1 : 0) - (YA.pos15OfSlot(fm[b1], b1) === 'GK' ? -1 : 0));
    for (const k of order) {
      const p15 = YA.pos15OfSlot(fm[k], k);
      let bi = -1;
      let bv = -1e9;
      left.forEach((c, j) => {
        if ((c.p.pos === 'GK') !== (p15 === 'GK')) return;
        const v = (c.p.apt ? c.p.apt[p15] : 10) + (c.p.main === p15 ? 0.4 : 0);
        if (v > bv) { bv = v; bi = j; }
      });
      if (bi < 0) bi = 0;
      const c = left.splice(bi, 1)[0];
      out[k] = { pid: c.pid, x: fm[k].x, y: fm[k].y, role: c.role };
    }
    t.lineup = out;
    t.lineup.forEach((_, i) => fixRole(t, i));
    t.formation = name;
  }

  // ---------- 小さな窓（確かめる・選ぶ・型）。2026-11-17 ----------
  // 窓は #main の上に重ねる。ボタンは高さ40px
  function smallSheet(build) {
    const main = document.getElementById('main');
    const sheet = h('div', { class: 'sheet', style: 'z-index:30' });
    const close = () => sheet.remove();
    sheet.append(h('div', { class: 'sheet-in', style: 'flex:none;align-self:center;margin:auto;width:min(440px,95%);max-height:94%;overflow:auto;padding:12px;gap:8px' }, build(close)));
    main.append(sheet);
    return close;
  }
  // 確かめてから進める（取り消せない操作の前に）
  YA.confirmBox = function (text, okLabel, onOk, onCancel) {
    smallSheet((close) => h('div', { style: 'display:flex;flex-direction:column;gap:10px' }, h('div', { class: 'h' }, text),
      h('div', { class: 'row', style: 'gap:8px;justify-content:flex-end' },
        h('button', { class: 'btn', style: 'min-height:40px;min-width:90px', onclick: () => { close(); if (onCancel) onCancel(); } }, 'やめる'),
        h('button', { class: 'btn pri', style: 'min-height:40px;min-width:110px', onclick: () => { close(); onOk(); } }, okLabel))));
  };
  // 一覧から1つ選ぶ。items: [{ label, on, onclick }]
  YA.pickModal = function (title, items) {
    smallSheet((close) => h('div', { style: 'display:flex;flex-direction:column;gap:8px' }, h('div', { class: 'h' }, title),
      h('div', { style: 'display:grid;grid-template-columns:repeat(3,1fr);gap:6px' }, items.map((it) => h('button', { class: 'btn' + (it.on ? ' on' : ''), style: 'min-height:40px', onclick: () => { close(); it.onclick(); } }, it.label))),
      h('button', { class: 'btn', style: 'min-height:40px', onclick: close }, '閉じる')));
  };
  // 型を3つ持つ窓（試合の布陣・練習のメニューで同じ形）：型を選んで「呼び出す」か「ここに保存」。
  // 空の型は呼び出せない（理由を出す）、保存してある型への保存は上書きを確かめる
  YA.slotModal = function (o) {
    smallSheet((close) => h('div', { style: 'display:flex;flex-direction:column;gap:8px' }, h('div', { class: 'h' }, o.title || '型'),
      ...[0, 1, 2].map((k) => h('div', { class: 'row', style: 'gap:6px;align-items:center' },
        h('b', { style: 'width:44px' }, '型' + (k + 1)), h('span', { class: 'sub grow' }, o.filled[k] ? '保存あり' : '空'),
        h('button', { class: 'btn', style: 'min-height:40px', disabled: !o.filled[k], why: '型' + (k + 1) + 'はまだ空です。先に「ここに保存」してください', onclick: () => { close(); o.onLoad(k); } }, '呼び出す'),
        h('button', { class: 'btn', style: 'min-height:40px', onclick: () => { close(); if (o.filled[k]) YA.confirmBox('型' + (k + 1) + 'に保存してある内容を上書きしますか？', '上書きする', () => o.onSave(k)); else o.onSave(k); } }, 'ここに保存'))),
      h('button', { class: 'btn', style: 'min-height:40px', onclick: close }, '閉じる')));
  };

  // ---------- 戦術パネル（試合前と停止中で共通） ----------
  function tacticPanel(t, o) {
    const root = h('div', { class: o.sheet ? 'sheet-body' : 'pre-body' });
    const st = { tab: o.tabs[0][0], sel: 0, pick: null, subOut: null, subIn: null, talkTarget: 'team', msgs: [] };
    if (o.state) Object.assign(st, o.state);
    if (!o.tabs.some((x) => x[0] === st.tab)) st.tab = o.tabs[0][0];
    let board;
    const right = h('div', { class: 'panel' });
    const tabs = h('div', { class: 'tabs' });
    const body = h('div', { class: 'card pbody' });
    right.append(tabs, body);

    const leftWrap = h('div', { class: 'boardwrap' });
    const fmRow = h('div', { class: 'fm-row' });
    function onChange() {
      st.pick = null; // ドラッグで動かしたあとは選択を外す
      o.onChange && o.onChange();
      renderBody();
      renderFm();
    }
    // ボードの子を押す：試合前は入れ替え（「戦術」へ）、試合中は「布陣」でその子の適性を見る
    board = boardEl(t, { selected: () => st.sel, onSelect: (i) => {
      if (o.tabs.some((x) => x[0] === 'squad')) { if (st.tab !== 'squad') { st.tab = 'squad'; renderTabs(); } handlePick({ k: 'L', i }); return; }
      st.sel = i; if (o.tabs.some((x) => x[0] === 'form') && st.tab !== 'form' && st.tab !== 'sub') { st.tab = 'form'; renderTabs(); } renderBody(); board.redraw();
    }, onChange });
    leftWrap.append(board, fmRow);
    // 布陣の行（2026-11-17：布陣は選ぶ形の1つのボタン。どれも高さ34px以上）。2026-11-28 型の保存（3つ）と役割の表示は外した
    // 布陣を変える前の並びを1回分だけ覚えて「元に戻す」で戻す（選手ごとに位置を戻すので、交代のあとでも崩れない）
    const snap = () => ({ formation: t.formation, by: Object.fromEntries(t.lineup.map((x) => [x.pid, { x: x.x, y: x.y }])) });
    const short11 = () => t.lineup.length < 11;
    const BTN = 'min-height:34px;font-size:11px;padding:2px 6px';
    function renderFm() {
      fmRow.replaceChildren(
        h('button', { class: 'btn sm pri', style: BTN, disabled: short11(), why: '退場者がいるので、おまかせ編成は使えません', onclick: () => { st.undo = snap(); autoSquad(t); st.pick = null; st.msgs = ['おまかせで11人を決めました（力とポジションの適性から）']; if (app.w) { render(); return; } onChange(); board.redraw(); } }, 'おまかせ編成'),
        h('button', { class: 'btn sm', style: BTN, disabled: short11(), why: '退場者がいるので、布陣の形は選べません（ボードで動かせます）', onclick: () => pickFormation() }, '布陣：' + (t.formation || 'カスタム') + ' ▾'),
        h('button', { class: 'btn sm', style: BTN, disabled: !st.undo, why: '戻せる変更がありません（布陣・おまかせを変えたあとに1回だけ戻せます）', onclick: () => { const u = st.undo; st.undo = null; t.lineup.forEach((x, i) => { const v = u.by[x.pid]; if (v) { x.x = v.x; x.y = v.y; } fixRole(t, i); }); t.formation = u.formation; st.msgs = ['布陣を元に戻しました']; board.redraw(); onChange(); } }, '元に戻す'),
      );
    }
    function pickFormation() {
      YA.pickModal('布陣を選ぶ', Object.keys(YA.FORMATIONS).map((n) => ({ label: n, on: t.formation === n, onclick: () => { st.undo = snap(); applyFormation(t, n); st.msgs = ['布陣を「' + n + '」にしました（「元に戻す」で戻せます）']; onChange(); board.redraw(); } })));
    }

    function renderTabs() {
      tabs.replaceChildren(...o.tabs.map(([k, label]) => h('button', { class: 'btn' + (st.tab === k ? ' on' : ''), onclick: () => { st.tab = k; renderTabs(); renderBody(); } }, label)));
    }
    const msgBox = () => (st.msgs.length ? h('div', { class: 'msglog' }, st.msgs.slice(-4).map((m) => h('div', {}, m))) : null);

    function renderBody() {
      body.replaceChildren();
      const sl = t.lineup[st.sel];
      const p = t.players[sl.pid];
      // 戦い方の型と相性（2026-11-28 つまみ・攻める方向・クロスの種類は外した。型を選ぶと型の既定値）。setPieces が真ならキッカーの欄も（試合中の「戦い方」）
      function renderTactic(setPieces) {
        const cur0 = YA.tacType(t.tactic);
        const setType = (n) => { o.match ? o.match.setType(t, n) : (t.tactic = YA.plainTactic(Object.assign({}, t.tactic, { type: n }))); onChange(); };
        const cur = YA.tacticFitOf(t, cur0);
        const pf = YA.TAC_PROFILE[cur0];
        const rep = t.tactRep != null ? t.tactRep : 1;
        const wk = pf ? cur.abs.slice().sort((x, y) => x[1] - y[1]).slice(0, 2).map((x) => `${x[0]}${x[1].toFixed(1)}`).join('・') : '';
        const why = pf ? `${pf.why}。大事な能力：${pf.abs.join('・')}（先発で低いのは ${wk}）` : '';
        if (!setPieces) {
          // 試合前：型は布陣と同じく1つのボタンから選ぶ（2026-11-28 スクロールを減らす。6つのボタンが2段になっていた）
          body.append(h('div', { class: 'row tacrow', style: 'gap:6px;align-items:center;flex-wrap:wrap' }, h('b', { class: 'h', style: 'flex:none' }, '戦い方の型'),
            h('button', { class: 'btn sm on', style: 'min-height:32px', onclick: () => YA.pickModal('戦い方の型を選ぶ（○◎は先発との相性）', Object.keys(YA.TACTICS).map((n) => ({ label: n + ' ' + YA.tacticFitOf(t, n).mark, on: cur0 === n, onclick: () => setType(n) }))) }, (cur0 || 'ポゼッション') + ' ▾'),
            h('span', { class: 'chip trait' }, '相性 ' + cur.mark), h('span', { class: 'sub' }, `浸透 ${Math.round(rep * 100)}%`)));
          if (why) body.append(h('div', { class: 'note', style: 'margin:2px 0 4px;color:var(--ink)' }, why));
          return;
        }
        body.append(h('div', { class: 'h' }, '戦い方の型'), h('div', { class: 'fm-row tacrow', style: 'margin:3px 0 4px;flex-wrap:wrap' }, Object.keys(YA.TACTICS).map((n) => h('button', { class: 'btn sm' + (cur0 === n ? ' on' : ''), onclick: () => setType(n) }, n + ' ' + YA.tacticFitOf(t, n).mark))));
        if (pf) body.append(h('div', { class: 'insight', style: 'margin-bottom:4px;padding:4px 8px;font-size:11px;line-height:1.4' }, h('b', {}, `先発との相性 ${cur.mark}`), '　' + why));
        body.append(h('div', { class: 'h', style: 'margin-top:6px' }, 'セットプレーのキッカー'), kickSel('fk', 'フリーキック'), kickSel('ck', 'コーナー'), kickSel('pk', 'PK'));
        body.append(h('div', { class: 'note', style: 'margin-top:4px' }, `戦い方の浸透 ${Math.round(rep * 100)}%（同じ戦い方を続けるほど型どおりに動く。変えると下がる）`));
      }
      // キッカーの選択（先発から。空なら得意な子）
      function kickSel(key, label) {
        const onPitch = t.lineup.map((x) => t.players[x.pid]);
        const s2 = h('select', { style: 'flex:1;min-width:0;padding:4px;border:1px solid #b9c7de;border-radius:8px;font:inherit' }, h('option', { value: '' }, '自動（得意な選手）'), onPitch.map((p) => h('option', { value: p.id }, `${p.num} ${p.name}`)));
        s2.value = t.tactic[key] && onPitch.some((p) => p.id === t.tactic[key]) ? t.tactic[key] : '';
        s2.addEventListener('change', () => { t.tactic[key] = s2.value || null; o.onChange && o.onChange(); });
        return h('div', { class: 'row', style: 'gap:6px;margin:3px 0' }, h('span', { style: 'width:74px;flex:none;font-weight:800' }, label), s2);
      }
      // 役割の担当（2026-11-28 「セットプレー」から改名）：キッカー3つ・キャプテンと副キャプテン・PK 戦の順番。左右2列でスクロールなしに
      function renderSet() {
        const w = app.w;
        const left = h('div', { style: 'flex:1;min-width:0' });
        left.append(h('div', { class: 'h' }, 'セットプレーのキッカー'), kickSel('fk', 'フリーキック'), kickSel('ck', 'コーナー'), kickSel('pk', 'PK'));
        if (w && YA.setCaptain) {
          // キャプテンを決める（選手の画面のボタンからここへ移した）。候補は A の20人
          const pool = t.lineup.map((x) => t.players[x.pid]).concat(t.bench.map((id) => t.players[id])).filter(Boolean);
          const capSel = (key, label) => {
            const other = key === 'captain' ? w.vice : w.captain;
            const list = pool.filter((p) => p.id !== other || p.id === w[key]);
            const curP = w[key] && w.players[w[key]];
            if (curP && !list.some((p) => p.id === curP.id)) list.unshift(curP);
            const s2 = h('select', { 'data-cap': key, style: 'flex:1;min-width:0;padding:4px;border:1px solid #b9c7de;border-radius:8px;font:inherit' }, curP ? null : h('option', { value: '', disabled: true }, '（まだ決めていない）'), list.map((p) => h('option', { value: p.id }, `${p.num} ${p.name}`)));
            s2.value = curP ? curP.id : '';
            s2.addEventListener('change', () => {
              if (!s2.value || s2.value === w[key]) return;
              st.msgs = [YA.setCaptain(w, s2.value, key === 'vice' ? 'vice' : 'captain')];
              for (const q of Object.values(w.players)) { q.isCap = w.captain === q.id; q.isVice = w.vice === q.id; }
              YA.saveWorld();
              renderBody();
            });
            return h('div', { class: 'row', style: 'gap:6px;margin:3px 0' }, h('span', { style: 'width:74px;flex:none;font-weight:800' }, label), s2);
          };
          left.append(h('div', { class: 'h', style: 'margin-top:8px' }, 'キャプテン', h('span', { class: 'note', style: 'font-weight:400;margin-left:6px' }, '替えると前の子は少し落ち込む')), capSel('captain', 'キャプテン'), capSel('vice', '副キャプテン'));
        }
        const right = h('div', { style: 'flex:1;min-width:0' });
        if (w && YA.pkToggle) {
          const ord = (w.pkOrder || []).filter((id) => w.players[id]);
          const onPitch = t.lineup.map((x) => t.players[x.pid]);
          right.append(h('div', { class: 'h' }, `PK戦の順番（${ord.length}/5）`), h('div', { class: 'note' }, '大会の引き分けの PK 戦で蹴る順。押すと入れる・外す'));
          right.append(h('div', { class: 'pkrow', style: 'margin-top:4px;display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:3px' }, onPitch.concat(t.bench.map((id) => t.players[id])).filter(Boolean).filter((p) => p.pos !== 'GK').map((p) => { const k = ord.indexOf(p.id); return h('button', { class: 'btn sm' + (k >= 0 ? ' on' : ''), style: 'min-height:28px;padding:0 3px;font-size:11px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis', onclick:() => { const r = YA.pkToggle(w, w.players[p.id] || p); st.msgs = [r.msg]; YA.saveWorld(); renderBody(); } }, (k >= 0 ? (k + 1) + '. ' : '') + p.num + ' ' + surname(p)); })));
        }
        body.append(h('div', { class: 'row setcols', style: 'gap:12px;align-items:flex-start' }, left, right));
      }
      if (st.tab === 'tactic') {
        renderTactic(true);
      } else if (st.tab === 'set') {
        renderSet();
      } else if (st.tab === 'squad') {
        // 試合前の「戦術」（2026-11-28）：戦い方の型と相性・展開ごとの指示を上に小さく、続けて先発の入れ替え（布陣の形は左下）
        renderTactic(false);
        if (app.w && YA.condEl) body.append(YA.condEl(app.w));
        body.append(h('div', { style: 'margin-top:6px;border-top:1px dashed var(--line);padding-top:6px' }));
        renderSquad();
      } else if (st.tab === 'form') {
        // 試合中の「布陣」（2026-11-28 役割の選択は外した。役割は得意な役割か位置の既定で自動）
        const p15 = YA.pos15OfSlot(sl, st.sel);
        body.append(h('div', { class: 'row', style: 'gap:6px;margin-bottom:4px' }, posChip(p), h('b', {}, `${p.num} ${p.name}`), h('span', { class: 'sub grow' }, `${p.height}cm ／ 自信 ${Math.round(p.conf)} ／ 利き足 ${p.foot === 'R' ? '右' : p.foot === 'L' ? '左' : '両'}`)), aptBlock(p));
        const pen0 = YA.slotPenalty(p, p15);
        body.append(h('div', { class: 'note', style: 'margin-top:4px;color:' + (pen0 > 0.06 ? '#b02020' : 'var(--sub)') }, `いまの位置：${YA.POS_LABEL[p15]}（${YA.POS_NAME[p15]}）` + (p.main !== p15 ? `。登録は${YA.POS_LABEL[p.main]}、${YA.POS_LABEL[p15]}の適性は${aptText(p, p15)}` + (pen0 > 0.06 ? 'で、力が出にくい配置です' : pen0 < -0.01 ? '。向いている配置で、少し力が出ます' : '') : '') + `。役割は「${sl.role}」（得意な役割か位置の既定で自動）`));
        const off = offPos(t);
        if (off.length) body.append(h('div', { class: 'note', style: 'color:#b02020;margin-top:2px' }, '適性の合っていない先発：' + off.map((x) => `${x.p.num} ${surname(x.p)}（${YA.POS_LABEL[x.p15]}${YA.aptLabel(x.p.apt[x.p15])}）`).join('、')));
        body.append(h('div', { class: 'note', style: 'margin-top:2px' }, 'ボードの子をドラッグで動かすと位置が変わります。形は左下の「布陣」から。'));
        body.append(h('div', { style: 'margin-top:6px;border-top:1px dashed var(--line);padding-top:6px' }, playerCard(t, p)));
      } else if (st.tab === 'sub') {
        const m = o.match;
        const left = 5 - t.subsUsed;
        const win = 3 - t.windowsUsed + (t._winOpen ? 1 : 0);
        body.append(h('div', { class: 'row' }, h('div', { class: 'h grow' }, `交代  あと${left}人 / 機会あと${m && m.isHalf() ? '（ハーフタイムは数えない）' : win + '回'}`), h('button', { class: 'btn pri sm', disabled: !(st.subOut && st.subIn), why: '下げる子と入れる子を、両方選んでください', onclick: () => { const inId = st.subIn; const r = m.substitute(t, st.subOut, st.subIn); if (!r.ok) st.msgs = [r.msg]; else { const si = t.lineup.findIndex((x) => x.pid === inId); if (si >= 0) fixRole(t, si); st.msgs = ['交代しました']; st.subOut = st.subIn = null; board.redraw(); o.onChange && o.onChange(); } renderTabs(); renderBody(); } }, '交代する')));
        const cols = h('div', { class: 'row subcols', style: 'align-items:flex-start;gap:8px;margin-top:6px' });
        const lo = h('div', { class: 'grow plist' }, h('div', { class: 'note' }, '下げる選手（ピッチ）'));
        t.lineup.forEach((x, i) => {
          const q = t.players[x.pid];
          const pc = YA.posOfSlot(x, i);
          lo.append(h('button', { class: 'pitem' + (st.subOut === q.id ? ' on' : ''), onclick: () => { st.subOut = q.id; renderBody(); } }, posChip(q, YA.POS_LABEL[YA.pos15OfSlot(x, i)]), h('span', { class: 'num' }, q.num), h('span', { class: 'nm grow' }, surname(q)), gtag(q), h('div', { class: 'bar stam' }, h('i', { style: `width:${q.stam}%;background:${q.stam < 45 ? '#d63a3a' : q.stam < 70 ? '#f0a020' : '#1a9d57'}` }))));
        });
        const li = h('div', { class: 'grow plist' }, h('div', { class: 'note' }, '入れる選手（ベンチ）'));
        // 下げる選手を選ぶと、その位置への適性が高い順にベンチを並べる（FM風）
        const outI = st.subOut ? t.lineup.findIndex((x) => x.pid === st.subOut) : -1;
        const outP15 = outI >= 0 ? YA.pos15OfSlot(t.lineup[outI], outI) : null;
        const outGK = outP15 === 'GK';
        const benchP = t.bench.map((bid) => t.players[bid]);
        if (outP15) benchP.sort((a, b) => ((b.pos === 'GK') === outGK) - ((a.pos === 'GK') === outGK) || ((b.apt && b.apt[outP15]) || 0) - ((a.apt && a.apt[outP15]) || 0));
        benchP.forEach((q) => {
          const ok = !outP15 || (q.pos === 'GK') === outGK;
          const aptv = outP15 && q.apt ? q.apt[outP15] : null;
          // 一度下げた子は灰色で押せない（2026-11-17：前はもう一度出られた）
          li.append(h('button', { class: 'pitem' + (st.subIn === q.id ? ' on' : ''), style: q.off ? 'opacity:.35;background:#e3e7ee' : ok ? '' : 'opacity:.35', disabled: !!q.off, why: q.sentOff ? '退場した選手は出られません' : '一度下げた選手は、もう出られません', onclick: () => { st.subIn = q.id; renderBody(); } }, posChip(q), h('span', { class: 'num' }, q.num), h('span', { class: 'nm grow' }, surname(q)), gtag(q), q.off ? h('span', { class: 'chip gray', style: 'font-size:10.5px' }, '交代済み') : null,
            aptv != null ? h('span', { class: 'chip ' + (aptv >= 14 ? 'trait' : 'gray'), style: 'font-size:10.5px' }, '適' + aptv) : h('span', { class: 'sub', style: 'font-size:10.5px' }, q.traits.slice(0, 1).join('')),
            q.inj > 0 ? h('span', { class: 'fit bad' }, '怪') : null));
        });
        cols.append(lo, li);
        body.append(cols);
        const sel = st.subIn ? t.players[st.subIn] : null;
        if (sel) body.append(h('div', { style: 'margin-top:6px;border-top:1px dashed var(--line);padding-top:6px' }, playerCard(t, sel)));
      } else if (st.tab === 'talk') {
        // 指示・声かけ（2026-11-28 「指示」と「声かけ」を1つに）：相手を1つ選んで、声かけ（全体か1人）と1人への指示
        const m = o.match;
        const on = t.lineup.map((x) => t.players[x.pid]);
        if (st.talkTarget !== 'team' && !on.some((q) => q.id === st.talkTarget)) st.talkTarget = 'team';
        const tg = st.talkTarget;
        body.append(h('div', { class: 'fm-row', style: 'margin:0 0 4px;flex-wrap:wrap' }, h('button', { class: 'btn sm' + (tg === 'team' ? ' on' : ''), onclick: () => { st.talkTarget = 'team'; renderBody(); } }, 'チーム全体'), on.map((q) => h('button', { class: 'btn sm' + (tg === q.id ? ' on' : ''), onclick: () => { st.talkTarget = q.id; renderBody(); } }, q.num + ' ' + surname(q)))));
        const q = tg === 'team' ? null : t.players[tg];
        const cur = q ? t.instr[q.id] : null;
        if (q) body.append(h('div', { class: 'row', style: 'gap:3px;flex-wrap:wrap' }, h('b', {}, `${q.num} ${q.name}`), persChips(q, false), h('span', { class: 'sub' }, `自信 ${Math.round(q.conf)}`), cur ? h('span', { class: 'chip instr' }, '指示中：' + (cur.dribble ? '仕掛けろ' : cur.back ? '下がって守れ' : cur.shoot ? 'シュートを打て' : cur.mark ? '付け' : '')) : null));
        const say = (k) => { const r = m.shout(t, q ? q.id : null, k); st.msgs.push(r.msg); o.onChange && o.onChange(); renderBody(); };
        const give = (k, target) => { const r = m.instruct(t, q.id, k, target); st.msgs.push(r.msg); renderBody(); };
        const noOne = '指示は1人に出します。上で選手を選んでください';
        body.append(h('div', { class: 'row', style: 'gap:6px;margin-top:6px;align-items:center;flex-wrap:wrap' }, h('b', { style: 'width:52px;flex:none' }, '声かけ'), [['fire', '激励'], ['calm', '落ち着け'], ['praise', '褒める'], ['scold', '叱る']].map(([k, n]) => h('button', { class: 'btn sm', onclick: () => say(k) }, n))));
        body.append(h('div', { class: 'row', style: 'gap:6px;margin-top:4px;align-items:center;flex-wrap:wrap' }, h('b', { style: 'width:52px;flex:none' }, '指示'), [['dribble', '仕掛けろ'], ['back', '下がって守れ'], ['shoot', 'シュートを打て'], ['clear', '指示を外す']].map(([k, n]) => h('button', { class: 'btn sm', disabled: !q, why: noOne, onclick: () => give(k) }, n))));
        const opp = m.other(t);
        body.append(h('div', { class: 'row', style: 'gap:4px;margin-top:4px;align-items:center;flex-wrap:wrap' }, h('b', { style: 'width:52px;flex:none;font-size:11px' }, '付かせる'), opp.lineup.slice(1).map((x) => { const z = opp.players[x.pid]; return h('button', { class: 'btn sm', disabled: !q, why: noOne, onclick: () => give('mark', z.id) }, z.num + ' ' + surname(z)); })));
        body.append(h('div', { class: 'note', style: 'margin-top:4px' }, '声かけは性格しだいで調子や自信が上下します（同じ相手には8分あける）。頑固な子やマイペースな子は指示を聞き流すことがあります。'));
        body.append(msgBox());
      } else if (st.tab === 'opp') {
        // 相手の説明は上の帯に出ているので、ここは分析だけ（2026-11-28 スクロールを減らす）
        body.append(h('div', { class: 'h' }, '相手の分析'));
        const oo = o.opp;
        const ot = o.oppTeam;
        const lvl = app.w && YA.analysisLevel ? YA.analysisLevel(app.w) : 2;
        const lines = app.w && YA.analysis ? YA.analysis(app.w, ot, oo) : [`型：${ot.tactic.type} / 布陣：${ot.formation}`];
        body.append(h('div', { class: 'plist' }, lines.map((l) => h('div', { class: 'insight', style: 'margin-bottom:2px;padding:3px 8px;font-size:11.5px;line-height:1.35' }, l))));
        // 相手の先発：位置・力・特性（2026-11-16 名前の一覧だけだった）。分析の段階で見える量が変わる：1＝位置、2＝力の目安と特性、3＝力の数字。要注意の子に印
        const keyIds = new Set(ot.lineup.slice(1).map((x) => ot.players[x.pid]).sort((a2, b2) => YA.ovr(b2) - YA.ovr(a2)).slice(0, lvl >= 2 ? 3 : lvl >= 1 ? 1 : 0).map((q) => q.id));
        body.append(h('div', { class: 'note', style: 'margin-top:6px' }, lvl >= 3 ? '先発（分析担当が詳しく調べた）' : lvl >= 2 ? '先発（力は目安）' : lvl >= 1 ? '先発（位置まで。分析の担当が育つと力と特性も見える）' : '先発（分析の担当がいないので、名前だけ）'));
        // 2026-11-28 スクロールを減らす：先発は2列に
        body.append(h('div', { class: 'plist opplist', style: 'margin-top:2px;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:3px 6px' }, ot.lineup.map((x, i) => {
          const q = ot.players[x.pid];
          const p15 = YA.pos15OfSlot(x, i);
          const r = YA.rating(q);
          const rTxt = lvl >= 3 ? String(r) : lvl >= 2 ? `${Math.floor(r / 10) * 10}台` : '';
          return h('div', { class: 'pitem', style: 'cursor:default;gap:4px;min-width:0' + (keyIds.has(q.id) ? ';background:#fff4e5;border-color:#f0a020' : ''), tip: lvl >= 2 ? q.name + '：' + q.traits.join('・') : q.name },
            lvl >= 1 ? posChip({ pos: YA.posOfSlot(x, i), main: p15 }) : null,
            h('span', { class: 'num' }, q.num), h('span', { class: 'nm', style: 'flex:none' }, surname(q)),
            keyIds.has(q.id) ? h('span', { class: 'fit bad', style: 'flex:none' }, '要注意') : null,
            h('span', { class: 'sub grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:10.5px' }, lvl >= 2 ? q.traits.join('・') : ''),
            rTxt ? h('b', { style: 'flex:none;width:34px;text-align:right' }, rTxt) : null);
        })));
      }
      if (st.tab !== 'talk' && st.msgs.length) body.append(msgBox());
    }
    // ---------- 編成（FM風）：ピッチの先発・ベンチ・控え外を、タップで入れ替える ----------
    const slotIsGK = (i) => YA.pos15OfSlot(t.lineup[i], i) === 'GK';
    function pickPlayer(x) {
      return x.k === 'L' ? t.players[t.lineup[x.i].pid] : x.k === 'B' ? t.players[x.id] : app.w && app.w.players[x.id];
    }
    function say(msg) {
      st.msgs = [msg];
    }
    const samePick = (a, x) => a.k === x.k && a.i === x.i && a.id === x.id;
    function handlePick(x) {
      const a = st.pick;
      if (!a) {
        st.pick = x;
        if (x.k === 'L') st.sel = x.i;
        renderBody();
        board.redraw();
        return;
      }
      if (samePick(a, x)) {
        st.pick = null;
        renderBody();
        board.redraw();
        return;
      }
      const order = { B: 0, L: 1, R: 2 };
      const [P, Q] = order[a.k] <= order[x.k] ? [a, x] : [x, a];
      const pp = pickPlayer(P);
      const pq = pickPlayer(Q);
      const bad = (slotX, pl) => slotX && slotX.k === 'L' && (slotIsGK(slotX.i) !== (pl.pos === 'GK') || pl.inj > 0 || pl.away > 0);
      if (P.k === 'B' && Q.k === 'B') {
        const i1 = t.bench.indexOf(P.id);
        const i2 = t.bench.indexOf(Q.id);
        t.bench[i1] = Q.id;
        t.bench[i2] = P.id;
      } else if (P.k === 'B' && Q.k === 'L') {
        if (bad(Q, pp)) {
          say(pp.inj > 0 ? `${pp.name}は怪我で出られません` : 'GKの枠はGKと入れ替えてください');
          renderBody();
          return;
        }
        const bi = t.bench.indexOf(P.id);
        t.bench[bi] = t.lineup[Q.i].pid;
        t.lineup[Q.i].pid = P.id;
        fixRole(t, Q.i);
        say(`${pp.name} ⇄ ${pq.name}`);
      } else if (P.k === 'L' && Q.k === 'L') {
        if (slotIsGK(P.i) !== slotIsGK(Q.i)) {
          say('GKの枠は、GKどうしでだけ入れ替えられます');
          renderBody();
          return;
        }
        const tmp = t.lineup[P.i].pid;
        t.lineup[P.i].pid = t.lineup[Q.i].pid;
        t.lineup[Q.i].pid = tmp;
        fixRole(t, P.i);
        fixRole(t, Q.i);
        say(`${pp.name} ⇄ ${pq.name}`);
      } else if (Q.k === 'R' && app.w) {
        // 控え外の選手を、ベンチか先発に入れる（名簿の側を書き換えて作り直す）
        const slot = P;
        const w = app.w;
        const r = w.players[Q.id];
        if (slot.k === 'L' && (slotIsGK(slot.i) !== (r.pos === 'GK') || r.inj > 0)) {
          say(r.inj > 0 ? `${r.name}は怪我で出られません` : 'GKの枠はGKと入れ替えてください');
          renderBody();
          return;
        }
        persistTeam(t);
        let d;
        if (slot.k === 'L') {
          const s2 = w.lineupA[slot.i];
          d = w.players[s2.pid];
          s2.pid = r.id;
        } else {
          const bi = w.benchA.indexOf(slot.id);
          d = w.players[slot.id];
          w.benchA[bi] = r.id;
        }
        if (r.team === 'B') {
          const li = w.lineupB.findIndex((s2) => s2.pid === r.id);
          if (li >= 0) {
            w.lineupB[li].pid = d.id;
            YA.fixSlotRole(w.lineupB[li], li);
          }
          const bi2 = (w.benchB || []).indexOf(r.id);
          if (bi2 >= 0) w.benchB[bi2] = d.id;
          else if (li < 0) w.benchB = (w.benchB || []).concat([d.id]);
          r.team = 'A';
          d.team = 'B';
        }
        w.lineupA.forEach((s2, i2) => YA.fixSlotRole(s2, i2));
        YA.saveWorld();
        st.pick = null;
        say(`${r.name}を${slot.k === 'L' ? '先発' : 'ベンチ'}に入れました（${d.name}は控え外）`);
        render();
        return;
      } else {
        st.pick = x;
        renderBody();
        return;
      }
      st.pick = null;
      board.redraw();
      onChange();
    }
    function cell(p, x, p15) {
      const on = st.pick && samePick(st.pick, x);
      const compat = !st.pick || st.pick.k !== 'L' || slotIsGK(st.pick.i) === (p.pos === 'GK');
      const aptv = p15 && p.apt ? p.apt[p15] : null;
      const tired = Math.round(p.fat || 0);
      return h('button', { class: 'pitem sq' + (on ? ' on' : ''), style: compat ? '' : 'opacity:.3', onclick: () => handlePick(x) },
        posChip(p), h('span', { class: 'num' }, p.num), h('span', { class: 'nm grow', style: 'overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:2.6em' }, surname(p)), gtag(p),
        aptv != null ? h('span', { class: 'chip ' + (aptv >= 14 ? 'trait' : 'gray'), style: 'font-size:10.5px' }, YA.aptLabel(aptv)) : null,
        h('b', { style: 'width:26px;text-align:right' }, YA.rating(p)),
        p.inj > 0 ? h('span', { class: 'fit bad' }, '怪') : h('div', { class: 'bar stam', style: 'width:22px' }, h('i', { style: `width:${100 - tired}%;background:${tired > 60 ? '#d63a3a' : tired > 40 ? '#f0a020' : '#1a9d57'}` })));
    }
    function renderSquad() {
      const pk = st.pick;
      const pp = pk ? pickPlayer(pk) : null;
      const p15 = pk && pk.k === 'L' ? YA.pos15OfSlot(t.lineup[pk.i], pk.i) : null;
      const top = h('div', { class: 'card', style: 'padding:5px 8px;margin-bottom:5px;background:#f5f8fd' });
      if (pp) {
        const sl2 = pk.k === 'L' ? t.lineup[pk.i] : null;
        top.append(h('div', { class: 'row', style: 'gap:6px' }, posChip(pp), h('b', {}, `${pp.num} ${pp.name}`), gtag(pp), h('span', { class: 'sub' }, `能力${YA.rating(pp)}／疲れ${Math.round(pp.fat || 0)}`), sl2 ? h('span', { class: 'sub' }, '位置 ' + YA.POS_LABEL[YA.pos15OfSlot(sl2, pk.i)] + ' ' + YA.aptLabel(pp.apt ? pp.apt[YA.pos15OfSlot(sl2, pk.i)] : 17)) : null, h('span', { class: 'grow' }),
          h('button',{ class: 'btn sm', onclick: () => { st.pick = null; renderBody(); board.redraw(); } }, '解除')));
        top.append(h('div', { class: 'note', style: 'margin-top:2px' }, '入れ替える相手（ピッチの選手・ベンチ・控え外）をタップ'));
      } else top.append(h('div', { class: 'note' }, '1人タップ → 入れ替える相手をタップ（ピッチ・ベンチ・控え外）。迷ったら「おまかせ編成」。'));
      const off = offPos(t);
      if (off.length) top.append(h('div', { class: 'note', style: 'color:#b02020;margin-top:2px' }, '適性の合っていない先発：' + off.map((x) => `${x.p.num} ${surname(x.p)}（${YA.POS_LABEL[x.p15]}${YA.aptLabel(x.p.apt[x.p15])}・本職${YA.POS_LABEL[x.p.main]}）`).join('、')));
      if (st.msgs.length) top.append(h('div', { class: 'note', style: 'color:var(--ink);margin-top:2px' }, st.msgs[st.msgs.length - 1]));
      body.append(top);
      const bench = t.bench.map((id) => t.players[id]).filter(Boolean);
      if (pk && pk.k === 'L') {
        const want = slotIsGK(pk.i) ? 0 : 1;
        const g = (p) => (p.pos === 'GK' ? 0 : 1);
        bench.sort((a, b) => (g(b) === want) - (g(a) === want) || ((b.apt && b.apt[p15]) || 0) - ((a.apt && a.apt[p15]) || 0));
      }
      body.append(h('div', { class: 'h' }, `ベンチ（${bench.length}人）`), h('div', { class: 'sqgrid' }, bench.map((p) => cell(p, { k: 'B', id: p.id }, p15))));
      if (app.w) {
        const inSq = new Set(t.lineup.map((s2) => s2.pid).concat(t.bench));
        const rest = Object.values(app.w.players).filter((p) => !inSq.has(p.id)).sort((a, b) => (a.team === 'A' ? 0 : 1) - (b.team === 'A' ? 0 : 1) || YA.ovr(b) - YA.ovr(a));
        st.resF = st.resF || 'all';
        // 控え外は入れ替える子を選んでいるときか「見る」を押したときだけ開く（2026-11-28 スクロールを減らす）
        const open = !!(st.resOpen || pk);
        body.append(h('div', { class: 'row', style: 'margin-top:6px;gap:5px' }, h('div', { class: 'h grow' }, `控え外（${rest.length}人）`), ...(open ? [['all', '全員'], ['A', 'A'], ['B', 'B']].map(([k, n]) => h('button', { class: 'btn sm' + (st.resF === k ? ' on' : ''), onclick: () => { st.resF = k; renderBody(); } }, n)) : []), pk ? null : h('button', { class: 'btn sm', onclick: () => { st.resOpen = !st.resOpen; renderBody(); } }, open ? '閉じる' : '見る ▾')));
        if (open) {
          const shown = rest.filter((p) => st.resF === 'all' || p.team === st.resF);
          body.append(h('div', { class: 'sqgrid' }, shown.map((p) => cell(p, { k: 'R', id: p.id }, p15))));
          body.append(h('div', { class: 'note', style: 'margin-top:3px' }, 'Bの選手を入れると、入れ替わった選手はBチームに回ります。'));
        }
      }
    }
    renderTabs();
    renderFm();
    renderBody();
    root.append(leftWrap, right);
    root.refresh = () => { board.redraw(); renderTabs(); renderBody(); };
    root.state = st;
    return root;
  }

  // ---------- 画面の枠（左の縦タブ） ----------
  const TABS = [['home', 'ホーム', '⌂'], ['players', '選手', '☺'], ['train', '練習', '✎'], ['match', '試合', '⚽'], ['club', 'クラブ', '▦'], ['lineage', '記録', '❖']];
  function renderRail() {
    const rail = document.getElementById('rail');
    let todoTabs = null;
    try { todoTabs = app.w && app.view !== 'play' && YA.todoTabs ? YA.todoTabs(app.w) : null; } catch (er) { todoTabs = null; }
    rail.replaceChildren(h('div', { class: 'logo' }, 'ユースの', h('br'), '系譜'), ...TABS.map(([k, n, ic]) => h('button', { class: 'tab' + (app.tab === k ? ' on' : ''), onclick: () => { if (app.view === 'play') return; if (k === 'players') app.pOpen = false; app.tab = k; render(); } }, h('i', { class: 'ic ic-' + k }, ic), n, todoTabs && todoTabs.has(k) && app.tab !== k ? h('b', { class: 'tdot', 'aria-label': 'やり残しあり' }) : null)), app.w && app.view !== 'play' ? h('button', { class: 'tab tiphelp', style: 'margin-top:auto;min-height:30px', 'aria-label': 'この画面のガイド', onclick: () => (YA.showGuide ? YA.showGuide() : YA.coachTipAgain()) }, h('i', { class: 'ic ic-help', style: 'font-size:15px' }, '？')) : null, h('button', { class: 'tab' + (app.tab === 'more' ? ' on' : ''), style: (app.w && app.view !== 'play' ? '' : 'margin-top:auto'), onclick: () => { if (app.view === 'play') return; app.tab = 'more'; render(); } }, h('i', { class: 'ic ic-more' }, '☰'), 'ほか')); // 2026-11-16 案A：中は名鑑・記録・Bチーム・実績と引退・用語集・設定なので「ほか」に
  }
  // ボードの札に出す役割の短い名前（5字まで。切れ字の「…」を出さない）
  YA.ROLE_SHORT = { ゴールキーパー: 'GK', スイーパーキーパー: 'SWキーパー', センターディフェンダー: 'CB', ボールプレイングDF: '組立DF', ノーナンセンスCB: '堅実CB', ワイドCB: 'ワイドCB', フルバック: 'FB', インバーテッドフルバック: '偽SB', ウイングバック: 'WB', インバーテッドウイングバック: '偽WB', プレイメイキングウイングバック: '組立WB', アンカーマン: 'アンカー', ディフェンシブMF: '守備MF', ボール奪取MF: '奪取MF', ハーフバック: 'HB', ディープライイングプレイメーカー: '底の司令塔', セグンドボランチ: '2列目ボラ', セントラルMF: 'CM', ボックス・トゥ・ボックスMF: 'BtoB', アドバンスドプレイメーカー: '前の司令塔', メッツァラ: 'メッツァラ', ローミングプレイメーカー: '動く司令塔', ワイドMF: 'ワイドMF', ディフェンシブウインガー: '守備WG', ワイドプレイメーカー: '外の司令塔', インサイドフォワード: '内FW', インサイドウイング: '内WG', ラウムドイター: '空間屋', アタッキングMF: '攻撃MF', エンガンチェ: 'エンガンチェ', シャドーストライカー: 'シャドー', トレクァルティスタ: 'トレクァ', フリーロール: '自由', ディープライイングフォワード: '下がるFW', フォルスナイン: '偽9番', アドバンスドフォワード: '裏抜けFW', コンプリートフォワード: '万能FW', ポーチャー: 'ポーチャー', プレッシングフォワード: '守備FW', ターゲットフォワード: '的FW' };
  YA.roleShort = (r) => YA.ROLE_SHORT[r] || (r && r.length > 5 ? r.slice(0, 5) : r || '');
  let renderKey = '';
  let lastTipKey = null;
  // いまの画面のコーチの一言を読み返す（左の「？」）
  YA.coachTipAgain = function () {
    if (!app.w) return;
    const key = YA.coachKey ? YA.coachKey(app.tab) : app.tab;
    const t = app.tab === 'more' ? (YA.COACH_TIPS_MORE || {})[key.slice(5)] || (YA.COACH_TIPS || {}).more : (YA.COACH_TIPS || {})[app.tab];
    if (t && YA.toast) YA.toast(t);
  };
  function render() {
    const root = document.getElementById('app');
    root.classList.toggle('full', app.view === 'play');
    if (YA.bgm) YA.bgm.setMode(app.view === 'play' ? 'match' : 'home');
    if (YA.flushAd && app.view !== 'play') YA.flushAd();
    renderRail();
    const main = document.getElementById('main');
    // 同じ画面のまま作り直すとき（ボタンを押した直後など）は、スクロール位置を覚えておいて戻す
    const sameView = renderKey === app.tab + '|' + app.view + '|' + (app.ct || '');
    const scrollers = () => [...main.querySelectorAll('.pbody, .scroll, .plist, .sheet-in')].filter((e) => e.scrollHeight > e.clientHeight + 2 && /auto|scroll/.test(getComputedStyle(e).overflowY));
    const keep = sameView ? scrollers().map((e) => e.scrollTop) : [];
    renderKey = app.tab + '|' + app.view + '|' + (app.ct || '');
    const restore = () => { if (keep.length) scrollers().forEach((e, i) => { if (keep[i]) e.scrollTop = keep[i]; }); };
    main.replaceChildren();
    cleanupPlay();
    // 新しく始めた・復元した世界にも、役割の自動と戦い方の既定値を当てる（読み込み時の loadCfg を通らないので）
    if (app.w && !app.w.autoRole && app.w.lineupA) YA.tidyTactics(app.w);
    if (!app.w) {
      root.classList.add('full');
      YA.views.newgame(main);
      restore();
      return;
    }
    if (app.w.retired) {
      root.classList.add('full');
      YA.views.retired(main);
      restore();
      return;
    }
    if (app.tab === 'match') {
      if (app.view === 'pre') viewPre(main);
      else if (app.view === 'play') viewPlay(main);
      else viewResult(main);
    } else if (YA.views && YA.views[app.tab]) YA.views[app.tab](main);
    else viewPlaceholder(main);
    // 最初の1か月の案内（決定77）
    const tt = app.view !== 'play' ? YA.tutorialText(app.w) : null;
    const ct0 = app.w && app.view !== 'play' && YA.coachTip ? YA.coachTip(app.w, app.tab) : null;
    if (tt && !ct0) main.prepend(h('div', { class: 'tut' }, h('span', { class: 'tutb' }, '案内'), h('span', { class: 'grow' }, tt), h('button', { class: 'btn sm', onclick: () => { app.w.tut.on = false; YA.saveWorld(); render(); } }, '消す')));
    // 画面ごとのコーチの一言（決定128）：初めて開いたときだけ
    // 案内と重なるときは、コーチの一言を先に出す（縦が狭いので1本ずつ）
    const ct = ct0;
    // 一度出した一言は、別の画面へ移ったら「見た」にする（2026-11-18 ユーザビリティ5：開くたびに高さ40を取っていた）。
    // 読み返したいときは左の「？」
    const ckey = app.w && YA.coachKey ? YA.coachKey(app.tab) : app.tab;
    if (app.w && lastTipKey && lastTipKey !== ckey) { app.w.coachSeen = app.w.coachSeen || {}; app.w.coachSeen[lastTipKey] = 1; }
    lastTipKey = ct ? ckey : null;
    // 小タブは横に送られて隠れることがあるので、いま選んでいる小タブを見える所へ（ユーザビリティ18）
    for (const tb of main.querySelectorAll('.tabs')) { const on = tb.querySelector('.btn.on'); if (on && tb.scrollWidth > tb.clientWidth + 2) tb.scrollLeft = Math.max(0, on.offsetLeft - tb.offsetLeft - 24); }
    if (ct) main.prepend(h('div', { class: 'tut coach' }, h('span', { class: 'tutb' }, 'コーチ'), h('span', { class: 'grow' }, ct), h('button', { class: 'btn sm', onclick: () => { app.w.coachSeen[YA.coachKey ? YA.coachKey(app.tab) : app.tab] = 1; YA.saveWorld(); render(); } }, 'わかった')));
    // 最初の説明（決定128）：始めたときに数枚。設定から読み返せる
    if (app.w && !app.w.introSeen && app.view !== 'play' && YA.showIntro) YA.showIntro();
    restore();
  }

  function viewPlaceholder(main) {
    const info = {
      home: ['ホーム', '今週やること・お知らせ・会話・日程。「次の週へ」「次の試合まで」で進めます。'],
      train: ['練習', '曜日ごとのメニュー、選手ごとの重点と特性練習、休ませる、練習試合。'],
      club: ['クラブ', '予算・スタッフ・施設・信頼度・契約・トップ・スカウトとセレクション・U-15。'],
      more: ['ほか', '名鑑・記録・年表・ショップ・設定。'],
    }[app.tab];
    main.append(h('div', { class: 'card big-note grow' }, h('div', { class: 'h', style: 'font-size:16px' }, info[0]), h('p', {}, info[1]), h('p', { class: 'sub' }, 'この試作は「試合」だけを遊べます。ほかの画面は、試合が面白いと分かってから作ります。'), h('button', { class: 'btn pri', onclick: () => { app.tab = 'match'; render(); } }, '試合へ')));
  }

  // ---------- 選手一覧 ----------
  function viewPlayers(main) {
    const t = newOurs();
    const all = t.lineup.map((x) => t.players[x.pid]).concat(t.bench.map((id) => t.players[id]));
    const sel = clamp(app.pSel || 0, 0, all.length - 1);
    const list = h('div', { class: 'card pbody scroll', style: 'width:200px;flex:none;padding:6px' }, h('div', { class: 'plist' }, all.map((q, i) => h('button', { class: 'pitem' + (i === sel ? ' on' : ''), onclick: () => { app.pSel = i; render(); } }, posChip(q), h('span', { class: 'num' }, q.num), h('span', { class: 'nm grow' }, q.name), gtag(q), i < 11 ? h('span', { class: 'chip gray' }, 'A') : null))));
    const detail = h('div', { class: 'card pbody' }, playerCard(t, all[sel], { all: true }));
    main.append(h('div', { class: 'row', style: 'flex:1;min-height:0;align-items:stretch' }, list, detail));
  }

  // ---------- 試合前 ----------
  let preState = null;
  function viewPre(main) {
    const t = newOurs();
    const w = app.w;
    // 2026-11-28 フリー対戦はなくした：試合ができるのは今週の試合だけ。試合のない週・試合のあとは布陣と戦い方を整えるだけ
    const sched = !!(w && w.phase === 'match');
    const opp = sched ? YA.opponentOf(w) : null;
    const oppTeam = sched ? YA.makeOpponent(opp, w.seed + w.week * 7 + w.year) : null;
    const wrap = h('div', { class: 'pre' });
    const top = h('div', { class: 'pre-top' });
    const noWhy = !w ? '試合はありません' : w.phase === 'after' ? '今週の試合は終わりました。次の週へ進めてください' : w.phase === 'event' ? '先に今週の出来事を片付けてください' : '今週の試合はまだです（ホームで「この週で行く」を押すと試合になります）';
    if (sched) {
      top.append(h('div', { class: 'opp on', style: 'cursor:default;min-width:0' }, h('b', { style: 'display:flex;align-items:center;gap:5px;min-width:0;overflow:hidden;white-space:nowrap;text-overflow:ellipsis' }, YA.emblemEl(app.w, opp.name, 20) || h('span', { class: 'sw', style: 'background:' + opp.color }), `${opp.kindLabel || ''}  ${opp.home ? 'ホーム' : 'アウェイ'}  vs ${opp.name}`), h('span', {}, opp.desc)));
    } else top.append(h('div', { class: 'opp on', style: 'cursor:default;min-width:0' }, h('b', {}, '今週の試合はありません'), h('span', {}, noWhy + '。布陣と戦い方はここで整えておけます。')));
    const kick = h('div', { class: 'kick' },
      h('button', { class: 'btn pri', style: 'flex:1;font-size:14px', disabled: !sched, why: noWhy, onclick: () => { persistTeam(t); startMatch(t, oppTeam, opp, sched); } }, 'キックオフ'),
      // 見ずに結果まで進める。試合中の「結果まで」と名前をそろえ、確かめてから進める（2026-11-17）
      h('button', { class: 'btn sm', style: 'margin-left:10px', disabled: !sched, why: noWhy, onclick: () => { persistTeam(t); YA.confirmBox('試合を見ずに、結果まで進めますか？（交代・指示はできません）', () => simulateAll(t, oppTeam, opp, sched), { yes: '結果まで進める', skip: 'skipmatch' }); } }, '結果まで'));
    top.append(kick);
    // A／B の切り替え（2026-11-25：「ほか」にあった Bチームの指揮をここへ）
    if (w && YA.bBlock) top.prepend(h('div', { class: 'row abtog', style: 'gap:3px;align-self:center;flex:none' }, h('button', { class: 'btn sm' + (!app.preB ? ' on' : ''), onclick: () => { app.preB = false; render(); } }, 'Aチーム'), h('button', { class: 'btn sm' + (app.preB ? ' on' : ''), onclick: () => { app.preB = true; render(); } }, 'Bチーム')));
    if (w && app.preB && YA.bBlock) {
      const bb = h('div', { class: 'card pbody', style: 'flex:1;min-height:0' });
      YA.bBlock(bb);
      wrap.append(top, bb);
      main.append(wrap);
      return;
    }
    // 2026-11-28 機能の整理：戦術（戦い方の型と相性・展開ごとの指示・先発の入れ替え。布陣の形は左下）・役割の担当（キッカー・キャプテン・PK 戦）・相手。
    // 選手の指示（役割と任務）の小タブはなくした（役割は自動）。相手は今週の試合があるときだけ
    const panel = tacticPanel(t, { tabs: [['squad', '戦術'], ['set', '役割の担当']].concat(sched ? [['opp', '相手']] : []), opp, oppTeam, onChange: () => { persistTeam(t); }, state: preState || {} });
    preState = panel.state;
    wrap.append(top, panel);
    main.append(wrap);
  }

  // ---------- 試合中 ----------
  let play = null;
  function cleanupPlay() {
    if (play && play.raf) cancelAnimationFrame(play.raf);
    if (play && play.R && play.R.dispose) play.R.dispose();
    if (play) globalThis.removeEventListener('resize', play.onResize);
    play = null;
  }
  function finishMatch(m, e) {
    const summary = e && e.summary ? e.summary : m.summary();
    if (m.scheduled && !m.applied && app.w) {
      m.applied = true;
      YA.applyMatch(app.w, m, 'A', m.opp, true);
      app.w.phase = 'after';
      app.w.matchDone = true;
      YA.saveWorld();
    }
    app.last = { m, summary };
  }
  // 一続きの試合（2026-11-23。live.js）。端末の store 'liveMatch' を false にすると前の作り（見どころを確率で作る）に戻る
  YA.liveOn = () => !!YA.Live && store.get('liveMatch', true) !== false;
  function startMatch(t, oppTeam, opp, sched) {
    app.seed = (app.seed * 1103515245 + 12345) % 2147483647;
    const m = new YA.Match({ seed: sched ? app.w.seed + app.w.week * 3 + app.w.year : app.seed, home: t, away: oppTeam, settings: { autoStop: app.autoStop, stopOnScore: !!app.stopOnScore, live: YA.liveOn() } }); // 見せ方は場面の図（liveview.js）。動きの記録は取らない
    m.opp = opp;
    m.scheduled = !!sched;
    app.match = m;
    app.view = 'play';
    render();
  }

  // 見ずに最後まで回す。止まる節目は無視し、交代・指示はしない（布陣と戦い方は試合前のまま）
  function simulateAll(t, oppTeam, opp, sched) {
    app.seed = (app.seed * 1103515245 + 12345) % 2147483647;
    const m = new YA.Match({ seed: sched ? app.w.seed + app.w.week * 3 + app.w.year : app.seed, home: t, away: oppTeam, settings: { autoStop: false, live: YA.liveOn() } });
    m.opp = opp;
    m.scheduled = !!sched;
    let e;
    let g = 0;
    while (!m.finished && g++ < 5000) {
      const ev = m.step();
      if (ev.type === 'full') e = ev;
    }
    app.match = m;
    finishMatch(m, e);
    app.view = 'result';
    render();
  }

  // 試合を見る速さ：[キー, ボタンの字, 倍率]。「見どころ」は場面のあいだの時間を飛ばす
  const SPEEDS = [['0.5', '½×', 0.5], ['1', '1×', 1], ['2', '2×', 2], ['4', '4×', 4], ['hl', '見どころ', 1]];
  function viewPlay(main) {
    const m = app.match;
    const wrap = h('div', { class: 'play' });
    const scoreHome = h('span', { class: 'sc' }, '0');
    const scoreAway = h('span', { class: 'sc' }, '0');
    const clock = h('div', { class: 'clock' }, "0'");
    const stopBtn = h('button', { class: 'btn pri sm', style: 'min-height:34px;min-width:70px' }, '止める');
    const autoBtn = h('button', { class: 'btn sm', style: 'min-height:34px;white-space:nowrap' });
    // 「結果まで」は確かめてから。止めるボタンから離して、時計の隣に置く（2026-11-17：前は確かめずに試合を飛ばし、止めるの2つ隣だった）
    const skipNow = () => { cleanupPlay(); let e; let g = 0; while (!m.finished && g++ < 5000) { const ev = m.step(); if (ev.type === 'full') e = ev; } finishMatch(m, e); app.view = 'result'; render(); };
    const skipBtn = h('button', { class: 'btn sm', style: 'min-height:34px;white-space:nowrap', onclick: () => { if (!play) return; const was = play.paused; play.paused = true; YA.confirmBox('残りを見ずに、結果まで進めますか？（交代・指示はできません）', skipNow, { yes: '結果まで進める', skip: 'skipmatch', no: () => { if (play) play.paused = was; } }); } }, '結果まで');
    const speeds = h('div', { class: 'speeds' });
    // 上の帯の名前は短く切る（2026-11-28 相手の名前が長いと、右端の「止める」が 844px の画面の外に切れていた）
    const tnEl = (s) => h('span', { class: 'tn', style: 'max-width:62px;flex:none' }, YA.clipName(s, 5));
    const top = h('div', { class: 'topbar', style: 'min-width:0' }, h('div', { class: 'scoreboard', style: 'flex:none' }, YA.emblemEl(app.w, m.home.name, 18), tnEl(m.home.short), scoreHome, h('span', { style: 'color:#8fa3c4' }, '-'), scoreAway, tnEl(m.away.short), YA.emblemEl(app.w, m.away.name, 18)), clock, skipBtn, h('div', { class: 'grow', style: 'min-width:0' }), speeds, autoBtn, stopBtn);
    stopBtn.style.flex = 'none';
    const stage = h('div', { class: 'stage' });
    const cv = h('canvas', {});
    const sceneHead = h('div', { class: 'scene-head' });
    // 速さのボタンはボードの外（上の帯）に出した（2026-11-16 ボードを大きく）
    const ctl = h('div', { class: 'ctl' });
    const bannerBox = h('div', {});
    // 一続きの試合は図を出さない（2026-11-24「俯瞰図はいらない」）。左に実況の流れ、右に試合の数字
    const textMode = !!m.live;
    const feed = h('div', { class: 'feed' });
    const mstat = h('div', { class: 'mstat' });
    // 選手ごとの採点（2026-11-24「選手個々の評価も見れる」）。試合中に動く。上のボタンで自分と相手を切り替える
    const mrate = h('div', { class: 'mrate' });
    let rateSide = 'home';
    let rateOpen = null; // 押した選手の細かい数を、その行の下に開く
    const sumSt = (t) => { const o = { pa: 0, pc: 0, ta: 0, tk: 0, ic: 0, y: 0, r: 0 }; for (const id of Object.keys(t.players)) { const q = t.players[id]; const x = q.st || {}; o.pa += x.pa || 0; o.pc += x.pc || 0; o.ta += x.ta || 0; o.tk += x.tk || 0; o.ic += x.ic || 0; if (q.sentOff) o.r++; else if (q.yellow) o.y++; } return o; };
    const pct = (a, b) => (b > 0 ? Math.round((a / b) * 100) + '%' : '-');
    if (textMode) {
      stage.classList.add('text');
      stage.append(feed, mrate, mstat);
    } else stage.append(cv, sceneHead, ctl, bannerBox);
    const commMin = h('span', { class: 'min' }, "0'");
    // 開始の文は実際に蹴る側（2026-11-17：前はいつもこちらの攻撃と出ていた）
    const koText = 'キックオフ。' + (m.kickoffSide === 'away' ? m.away.short : m.home.short) + 'のボールで試合が始まります';
    const commTx = h('span', { class: 'tx' }, koText);
    // 1つ前の実況も小さく残す（2026-11-21「今の形を向上」：最新の1行だけで、少し前が見返せなかった）
    const commPrev = h('span', { class: 'prev' }, '');
    const comm = h('div', { class: 'comm' }, commMin, h('div', { class: 'cl' }, commTx, commPrev), h('span', { class: 'sub', style: 'font-size:11px;flex:none' }, 'タップで経過'));
    if (textMode) wrap.append(top, stage);
    else wrap.append(top, stage, comm);
    main.append(wrap);

    // 図を出さないときは、場面の時間だけを数える
    const R = textMode ? { t: 0, update(dt) { this.t += dt; }, startScene() { this.t = 0; }, endScene() {}, draw() {}, resize() {}, basePositions() { return null; } } : new YA.Renderer(cv);
    if (!textMode) R.setMatch(m);
    const S = (play = { m, R, mode: 'idle', clock: 0, paused: false, sheet: null, raf: 0, last: 0, shown: 0, pendingStop: false, speed: app.speed });
    S.onResize = () => R.resize();
    globalThis.addEventListener('resize', S.onResize);
    setTimeout(() => R.resize(), 0);

    function refreshSpeeds() {
      speeds.replaceChildren(...SPEEDS.map(([k, n]) => h('button', { class: S.speed === k ? 'on' : '', onclick: () => { S.speed = k; app.speed = k; store.set('speed', k); refreshSpeeds(); } }, n)));
    }
    refreshSpeeds();
    // 自動停止は3段：切る／失点と節目だけ（既定）／得点でも止める（2026-11-17：前は自分の得点でも必ず止まった）
    function refreshAuto() {
      autoBtn.replaceChildren(h('span', { class: 'auto-lbl' }, '自動停止 '), !m.settings.autoStop ? '切' : m.settings.stopOnScore ? '得点も' : '失点時'); // 小さい画面では「自動停止」の字を隠す
      autoBtn.classList.toggle('on', m.settings.autoStop);
    }
    autoBtn.onclick = () => {
      const st0 = !m.settings.autoStop ? 0 : m.settings.stopOnScore ? 2 : 1;
      const nx = (st0 + 1) % 3;
      m.settings.autoStop = nx > 0;
      m.settings.stopOnScore = nx === 2;
      app.autoStop = m.settings.autoStop;
      app.stopOnScore = m.settings.stopOnScore;
      store.set('autoStop', app.autoStop);
      store.set('stopOnScore', app.stopOnScore);
      refreshAuto();
    };
    refreshAuto();
    let commLast = '';
    const setComm = (min, tx) => {
      if (tx !== commTx.textContent && commTx.textContent) commPrev.textContent = commLast + ' ' + commTx.textContent;
      commLast = commMin.textContent;
      commMin.textContent = min + "'";
      commTx.textContent = tx;
    };
    const logBox = () => {
      const ex = stage.querySelector('.logpop');
      if (ex) return ex.remove();
      stage.append(h('div', { class: 'logpop', onclick: (e) => e.currentTarget.remove() }, m.log.slice(-10).reverse().map((l) => h('div', {}, h('b', {}, (l.ml || l.minute) + "'"), l.text))));
    };
    comm.onclick = logBox;
    // 実況の流れ：新しいものを上に足す。見どころは札（playScene が作る）で出すので、ここでは飛ばす
    let logShown = 0;
    const scorers = [];
    const feedAdd = (el) => { feed.prepend(el); while (feed.children.length > 60) feed.lastChild.remove(); };
    const statRow = (name, a, b) => h('div', { class: 'srow' }, h('b', {}, String(a)), h('span', {}, name), h('b', {}, String(b)));
    const updText = () => {
      for (; logShown < m.log.length; logShown++) {
        const l = m.log[logShown];
        if (l.scene != null || !l.text) continue;
        feedAdd(h('div', { class: 'fl' + (l.kind === 'flow' ? '' : ' key') }, h('b', {}, (l.ml || l.minute) + "'"), h('span', {}, l.text)));
      }
      const rt = rateSide === 'home' ? m.home : m.away;
      const rcls = (v) => (v >= 7 ? ' hi' : v < 5.5 ? ' lo' : '');
      mrate.replaceChildren(
        h('div', { class: 'rtabs' }, [['home', m.home.short], ['away', m.away.short]].map(([k, n]) => h('button', { class: rateSide === k ? 'on' : '', onclick: () => { rateSide = k; updText(); } }, n))),
        ...rt.lineup.map((sl) => rt.players[sl.pid]).filter(Boolean).map((p) => {
          const v = Math.max(3, Math.min(10, p.st.rating));
          const x = p.st;
          const row = h('div', { class: 'rrow' + (rateOpen === p.id ? ' on' : ''), onclick: () => { rateOpen = rateOpen === p.id ? null : p.id; updText(); } }, h('i', {}, String(p.num)), h('span', {}, surname(p)), p.sentOff ? h('em', { class: 'cr' }) : p.yellow ? h('em', { class: 'cy' }) : null, x.goals ? h('em', {}, '⚽' + (x.goals > 1 ? x.goals : '')) : null, h('b', { class: rcls(v).trim() }, v.toFixed(1)));
          if (rateOpen !== p.id) return row;
          const cell = (n, val) => h('div', {}, h('small', {}, n), h('b', {}, String(val)));
          return [row, h('div', { class: 'rdet' }, cell('パス', (x.pc || 0) + '/' + (x.pa || 0)), cell('成功率', pct(x.pc || 0, x.pa || 0)), cell('シュート', x.shots || 0), cell('得点', x.goals || 0), cell('アシスト', x.assists || 0), cell('タックル', (x.tk || 0) + '/' + (x.ta || 0)), cell('パスカット', x.ic || 0), x.saves ? cell('セーブ', x.saves) : null)];
        }).flat()
      );
      const ps = m.live.poss;
      const tot = ps.home + ps.away;
      const hp = tot > 0 ? Math.round((ps.home / tot) * 100) : 50;
      const sh = sumSt(m.home);
      const sa = sumSt(m.away);
      mstat.replaceChildren(
        h('div', { class: 'shead' }, h('span', {}, m.home.short), h('span', {}, m.away.short)),
        h('div', { class: 'sbar' }, h('i', { style: 'width:' + hp + '%' })),
        statRow('ボール保持', hp + '%', 100 - hp + '%'),
        statRow('シュート', m.stats.home.shots, m.stats.away.shots),
        statRow('枠内', m.stats.home.onTarget, m.stats.away.onTarget),
        statRow('パス', sh.pa, sa.pa),
        statRow('パス成功率', pct(sh.pc, sh.pa), pct(sa.pc, sa.pa)),
        statRow('タックル', sh.tk, sa.tk),
        statRow('パスカット', sh.ic, sa.ic),
        statRow('CK', m.stats.home.corners || 0, m.stats.away.corners || 0),
        statRow('ファウル', m.stats.home.fouls || 0, m.stats.away.fouls || 0),
        statRow('オフサイド', m.stats.home.offside || 0, m.stats.away.offside || 0),
        statRow('警告・退場', sh.y + '・' + sh.r, sa.y + '・' + sa.r),
        h('div', { class: 'sgoals' }, scorers.length ? scorers.map((g) => h('div', { class: g.side === 'away' ? 'ag' : '' }, g.text)) : h('div', { class: 'none' }, '得点はまだありません'))
      );
    };
    const upd = () => {
      scoreHome.textContent = m.score.home;
      scoreAway.textContent = m.score.away;
      clock.textContent = m.minLabel() + "'";
      if (textMode) updText();
    };

    function openSheet(reason) {
      S.paused = true;
      stopBtn.textContent = '再開';
      const titles = { half: '前半終了。ハーフタイム', conceded: '失点。立て直す', scored: '得点。流れを保つ', late: '残り15分', user: '試合を止めています' };
      const sheet = h('div', { class: 'sheet' });
      const inn = h('div', { class: 'sheet-in' });
      const panelBox = h('div', { style: 'flex:1;min-height:0;display:flex' });
      const close = () => { m.closeWindow(m.home); sheet.remove(); S.sheet = null; S.paused = false; S.stopWait = false; stopBtn.textContent = '止める'; stopBtn.disabled = false; };
      const subChip = h('span', { class: 'chip gray' }, `交代 あと${5 - m.home.subsUsed}人`);
      const head = h('div', { class: 'sheet-top' }, h('div', { class: 'reason' }, `${m.minLabel()}'  ${titles[reason] || ''}   ${m.score.home} - ${m.score.away}`), subChip, h('button', { class: 'btn pri', style: 'min-width:92px', onclick: close }, '再開'));
      const panel = tacticPanel(m.home, { sheet: true, match: m, tabs: [['sub', '交代'], ['form', '布陣'], ['tactic', '戦い方'], ['talk', '指示・声かけ']], onChange: () => { upd(); subChip.textContent = `交代 あと${5 - m.home.subsUsed}人`; if (!textMode) S.R.base = S.R.basePositions(); }, state: S.panelState });
      S.panelState = panel.state;
      panelBox.append(panel);
      panel.style.cssText = 'flex:1;min-height:0';
      inn.append(head, panelBox);
      sheet.append(inn);
      stage.parentElement.parentElement.append(sheet);
      S.sheet = sheet;
    }

    stopBtn.onclick = () => {
      if (S.sheet) return;
      if (S.paused) return;
      if (S.mode === 'scene') {
        m.requestStop();
        S.stopWait = true;
        stopBtn.textContent = '場面のあとで…';
        stopBtn.disabled = true;
      } else {
        m.requestStop();
        S.stopWait = true;
        S.acc = 99;
      }
    };

    // 場面の再生
    function playScene(sc) {
      S.mode = 'scene';
      S.sc = sc;
      S.tagShown = 0;
      S.beatShown = -1;
      R.startScene(sc);
      R.poss = sc.side;
      if (textMode) {
        // 見どころの札：実況が1行ずつ足されていく。終わっても流れの中に残る
        S.card = h('div', { class: 'fcard' + (sc.side === 'away' ? ' ag' : '') }, h('div', { class: 'fhead' }, h('b', {}, (sc.ml || sc.minute) + "'"), (sc.side === 'home' ? m.home.short : m.away.short) + 'の' + sc.typeName), h('div', { class: 'fbeats' }), h('div', { class: 'tagrow' }));
        feedAdd(S.card);
        feed.scrollTop = 0;
        S.tags = fxToShow(sc);
        return;
      }
      sceneHead.replaceChildren(h('div', { class: 'scene-title' }, h('b', {}, (sc.ml || sc.minute) + "'"), sc.typeName), h('div', { class: 'tagrow' }));
      // 札は攻めているゴールと反対の隅へ（2026-11-23：左のゴールを攻める場面で、左上の札がシュートやセーブを隠していた）。ホームは右、アウェイは左へ攻める
      sceneHead.classList.toggle('right', sc.side === 'away');
      const tags = fxToShow(sc);
      S.tags = tags;
      bannerBox.replaceChildren();
    }
    function fxToShow(sc) {
      return sc.fxShow;
    }
    function endScene() {
      const sc = S.sc;
      S.mode = 'idle';
      const lastBeat = sc.beats[sc.beats.length - 1].text;
      setComm(sc.ml || sc.minute, lastBeat);
      if (sc.goal) {
        const sp = (sc.side === 'home' ? m.home : m.away).players[sc.scorer];
        const asp = sc.assist ? (sc.side === 'home' ? m.home : m.away).players[sc.assist] : null;
        if (textMode) {
          scorers.push({ side: sc.side, text: (sc.ml || sc.minute) + "' " + surname(sp) + (asp ? '（' + surname(asp) + '）' : '') });
          S.card.append(h('div', { class: 'fgoal' }, h('b', {}, sc.side === 'home' ? 'GOAL!' : '失点'), `${sp.num}番 ${sp.name}` + (asp ? `（アシスト ${surname(asp)}）` : '')));
        } else bannerBox.replaceChildren(h('div', { class: 'banner' + (sc.side === 'away' ? ' opp' : '') }, h('div', { class: 'big' }, sc.side === 'home' ? 'GOAL!' : '失点'), h('div', { class: 'small' }, `${sp.num}番 ${sp.name}` + (asp ? `（アシスト ${surname(asp)}）` : ''))));
        S.hold = (YA.MOVE.celeb || 2.6) - 0.4; // 得点の喜び（render の celeb）が終わるまで次へ進まない
        YA.sfx.play(sc.side === 'home' ? 'goal' : 'concede');
      } else {
        S.hold = textMode ? 1.2 : 0.5; // 字で読むので、次へ進む前に少し長く置く
        YA.sfx.play(sc.outcome === 'saved' ? 'save' : sc.outcome === 'missed' || sc.outcome === 'post' ? 'miss' : null);
      }
      upd();
      S.holdScene = true;
    }

    // 気づきの場面（2026-11-27 段3）：課題の後半の子が出ていれば、決めた時間に試合を止めて「選手の目」を出す。
    // 選んだ中身は試合が終わってから反映する（applyMatch）。ふだんの試合画面には図を出さない（止まった図はこの場面だけ）
    if (m.scheduled && app.w && YA.kizukiPlan && m._kzPlan === undefined) m._kzPlan = YA.kizukiPlan(app.w, m);
    function kzCheck() {
      const P = m._kzPlan;
      if (!P || P.done || m._kz || m.min < P.min) return false;
      P.done = true;
      const ev = YA.kizukiLiveScene(app.w, m, P);
      if (!ev) return false; // 交代・退場でもうピッチにいない（出ていれば試合のあとに出る）
      S.paused = true;
      YA._v.modal((close) => YA.kizukiScreen(app.w, ev, {
        live: true,
        onPick: (role) => { m._kz = { e: ev, role }; return YA.kizukiDescribe(app.w, ev, role); },
        onDone: () => { close(); S.paused = false; S.last = 0; },
      }));
      return true;
    }
    function handle(e) {
      if (e.type === 'tick') {
        upd();
        if (e.text) setComm(e.ml || e.minute, e.text);
        else commMin.textContent = (e.ml || e.minute) + "'";
        if (e.card) YA.sfx.play('whistle');
        if (e.text && e.key) {
          S.hold = 0.6;
          YA.sfx.play('whistle');
        }
        kzCheck();
      } else if (e.type === 'scene') {
        upd();
        playScene(e.scene);
      } else if (e.type === 'stop') {
        upd();
        R.endScene();
        sceneHead.replaceChildren();
        openSheet(e.reason);
      } else if (e.type === 'full') {
        upd();
        YA.sfx.play('whistle');
        finishMatch(m, e);
        app.view = 'result';
        render();
      }
    }

    S.acc = 0;
    // 速さ：絵の動き・時計・場面がすべて同じ倍率で進む。速いときは物理を細かく刻む
    const speedK = () => (SPEEDS.find((x) => x[0] === S.speed) || ['1', '', 1])[2];
    const runR = (t) => {
      for (let left = t; left > 1e-6; left -= 1 / 50) R.update(Math.min(left, 1 / 50));
    };
    function frame(ts) {
      S.raf = requestAnimationFrame(frame);
      const dt = Math.min(0.05, ((ts - (S.last || ts)) / 1000) || 0.016);
      S.last = ts;
      if (!S.paused) {
        if (S.mode === 'scene') {
          runR(dt * speedK());
          const sc = S.sc;
          // 実況の進み
          for (let i = S.beatShown + 1; i < sc.beats.length; i++) if (R.t >= sc.beats[i].at) { setComm(sc.ml || sc.minute, sc.beats[i].text); S.beatShown = i; if (textMode) S.card.querySelector('.fbeats').append(h('div', { class: i === sc.beats.length - 1 ? 'last' : '' }, sc.beats[i].text)); }
          // 効いた特性・性格の札（少し遅れて出す）
          const row = (textMode ? S.card : sceneHead).querySelector('.tagrow');
          while (S.tagShown < S.tags.length && R.t >= 1.3 + S.tagShown * 0.55) {
            const f = S.tags[S.tagShown++];
            row.append(h('div', { class: 'tag' }, h('span', { class: 'chip ' + f.kind }, f.kind === 'trait' ? '特性' : f.kind === 'gold' ? '金特性' : f.kind === 'awake' ? '覚醒' : f.kind === 'pers' ? '性格' : f.kind === 'habit' ? '癖' : f.kind === 'combo' ? '組み合わせ' : '指示'), h('span', {}, f.tag), h('small', {}, `${f.num}番 ${surname({ name: f.name })}` + (f.text ? `：${f.text}` : ''))));
          }
          if (R.t >= sc.dur) endScene();
        } else {
          runR(S.speed === 'hl' ? dt : dt * speedK()); // 見どころは合間を飛ばすだけで、動きは等倍
          if (S.hold > 0) S.hold -= dt;
          else {
            if (S.holdScene) {
              S.holdScene = false;
              R.endScene();
              sceneHead.replaceChildren();
              bannerBox.replaceChildren();
            }
            S.acc += S.speed === 'hl' ? dt : dt * speedK();
            const need = S.speed === 'hl' ? 0.035 : 0.8;
            if (S.acc >= need) {
              // 次の1分が見どころで、攻める側がまだボールを持っていなければ、時計を最大3秒待つ（絵は動き続け、攻める側が奪い返す）。
              // 2026-11-23「見どころの入りで急に奪われる」：合間は1分0.8秒しかなく、入りの直前に相手が持っていて急につないでいた。「見どころ」の速さでは待たない
              const nx = S.speed !== 'hl' && m.keyIdx && m.keyIdx.indexOf(m.ti + 1) >= 0;
              const ns = nx && m.nextSide ? m.nextSide() : null;
              if (ns && (S.leadWait || 0) < 3 && (!R.owner || (R.teamOf(R.owner) === m.home) !== (ns === 'home'))) S.leadWait = (S.leadWait || 0) + dt * speedK();
              else {
                S.leadWait = 0;
                S.acc = 0;
                handle(m.step());
              }
            }
          }
        }
      } else R.update(0.0001);
      R.draw();
    }
    S.raf = requestAnimationFrame(frame);
    YA.sfx.play('whistle');
    // 場面のあとで止める：場面が終わったら次の step が stop を返す
    setComm(0, koText);
    if (textMode) { feedAdd(h('div', { class: 'fl key' }, h('b', {}, "0'"), h('span', {}, koText))); updText(); }
  }

  // ---------- 試合後 ----------
  // 2026-11-25 画面の構成の作り直し（ユーザー決定・FM の試合の報告寄り）：小タブ 概要／選手／チーム／流れ。
  //   攻めた方向・奪った位置の図は外し、数字（左・中・右の割合など）で「チーム」に出す
  function viewResult(main) {
    const { m, summary } = app.last;
    const wrap = h('div', { class: 'result' });
    const win = summary.score.home > summary.score.away;
    const draw = summary.score.home === summary.score.away;
    wrap.append(
      h('div', { class: 'res-top' }, h('div', { class: 'res-score' }, YA.emblemEl(app.w, m.home.name, 24), h('span', {}, m.home.short), h('b', {}, `${summary.score.home} - ${summary.score.away}`), h('span', {}, m.away.short), YA.emblemEl(app.w, m.away.name, 24)), h('div', { class: 'h grow', style: 'font-size:15px' }, win ? '勝利' : draw ? '引き分け' : '敗戦'), m.scheduled ? h('button', { class: 'btn pri', style: 'min-width:110px', onclick: () => { app.view = 'pre'; preState = null; app.tab = 'home'; render(); } }, 'ホームへ（次の週へ）') : h('button', { class: 'btn', onclick: () => { app.view = 'pre'; preState = null; render(); } }, '試合前の画面へ')),
    );
    const NB = YA.matchNumbers ? YA.matchNumbers(m) : null;
    const hasExp = !!(m.scheduled && app.w);
    // 段4（2026-11-27）：A の公式戦のあとは、最初のページをスポーツ新聞の一面に（paper.js）。数字は次のページから
    const paper = YA.paperOfMatch ? YA.paperOfMatch(app.w, m) : null;
    // 2026-11-28 「チーム」と「流れ」を1つ「チームと流れ」に（左に数字の比較・右に見どころと実況）
    const RT = (paper ? [['np', '新聞']] : []).concat([['ov', '概要'], ['pl', '選手'], ['tf', 'チームと流れ']]);
    if (app._rtFor !== m) { app._rtFor = m; app.rt = RT[0][0]; } // 新しい試合の結果は最初のページから
    app.rt = RT.some((x) => x[0] === app.rt) ? app.rt : RT[0][0];
    const tabs = h('div', { class: 'tabs rtabs2' });
    const body = h('div', { class: 'card pbody', style: 'flex:1;min-height:0' });
    const show = () => {
      tabs.replaceChildren(...RT.map(([k, n]) => h('button', { class: 'btn sm' + (app.rt === k ? ' on' : ''), onclick: () => { app.rt = k; show(); } }, n)));
      body.replaceChildren(app.rt === 'np' && paper ? YA.paperEl(app.w, paper) : app.rt === 'pl' ? playersPane() : app.rt === 'tf' ? teamFlowPane() : overviewPane());
      body.classList.toggle('npbody', app.rt === 'np' && !!paper);
      body.scrollTop = 0;
    };
    // 概要：得点・最優秀・コーチの一言（効いた戦術と気づき）
    function overviewPane() {
      const box = h('div', { style: 'display:flex;gap:10px;align-items:flex-start;flex-wrap:wrap' });
      const left = h('div', { style: 'flex:1;min-width:240px;display:flex;flex-direction:column;gap:6px' });
      const goals = m.scenes.filter((sc) => sc.goal).map((sc) => { const t = sc.side === 'home' ? m.home : m.away; const sp = t.players[sc.scorer]; const ap = sc.assist ? t.players[sc.assist] : null; return { side: sc.side, k: sc.ml || sc.minute, t: sp ? `${surname(sp)}${ap ? `（${surname(ap)}）` : ''}` : 'オウンゴール' }; });
      left.append(h('div', { class: 'h' }, '得点'), goals.length ? h('div', { style: 'display:grid;grid-template-columns:1fr 1fr;gap:2px 12px' }, h('div', {}, goals.filter((g) => g.side === 'home').map((g) => h('div', { style: 'font-size:12.5px' }, h('b', {}, g.k + "' "), g.t))), h('div', { style: 'text-align:right' }, goals.filter((g) => g.side === 'away').map((g) => h('div', { style: 'font-size:12.5px;color:#a83224' }, g.t, h('b', {}, ' ' + g.k + "'"))))) : h('div', { class: 'note' }, '得点はありませんでした'));
      const all = Object.values(m.home.players).concat(Object.values(m.away.players)).filter((p) => p.st && p.st.minutes > 0).sort((a, b) => b.st.rating - a.st.rating);
      const mom = all[0];
      if (mom) { const mine = !!m.home.players[mom.id]; left.append(h('div', { class: 'h', style: 'margin-top:4px' }, 'この試合の最優秀'), h('div', { class: 'row', style: 'gap:6px' }, posChip(mom), h('b', {}, `${mom.num} ${mom.name}`), h('span', { class: 'sub' }, mine ? m.home.short : m.away.short), h('b', { style: 'margin-left:auto;font-size:15px' }, mom.st.rating.toFixed(1)))); }
      left.append(h('div', { class: 'h', style: 'margin-top:4px' }, '採点（上位）'), h('div', { class: 'plist' }, summary.rated.slice(0, 5).map((p) => h('div', { class: 'pitem', style: 'cursor:default' }, posChip(p), h('span', { class: 'nm grow' }, `${p.num} ${surname(p)}`), p.st.goals ? h('span', { class: 'chip gray' }, `${p.st.goals}得点`) : null, h('b', {}, p.st.rating.toFixed(1))))));
      const right = h('div', { style: 'width:300px;max-width:100%;display:flex;flex-direction:column;gap:4px' });
      right.append(h('div', { class: 'h' }, '気づき（コーチの一言）'));
      for (const n of summary.notes) right.append(h('div', { class: 'insight bad' }, n.text));
      if (NB) right.append(h('div', { class: 'insight' }, h('span', { class: 'chip instr' }, '戦術'), ' ' + NB.tactic));
      // 特性・性格が効いた回数（子ごとに1行。2026-11-21 品質）
      const cnt = {};
      for (const sc of m.scenes) for (const f of sc.fx) {
        if (!m.home.players[f.pid]) continue;
        const k = f.pid + '|' + f.tag + '|' + f.kind;
        cnt[k] = cnt[k] || { f, n: 0, g: 0 };
        cnt[k].n++;
        if (sc.goal && sc.side === 'home') cnt[k].g++;
      }
      const byP = {};
      for (const c of Object.values(cnt)) { const b = (byP[c.f.pid] = byP[c.f.pid] || { f: c.f, list: [], n: 0, g: 0 }); b.list.push(c); b.n += c.n; b.g += c.g; }
      const ins = Object.values(byP).sort((a, b) => b.g - a.g || b.n - a.n).slice(0, 5);
      if (!ins.length) right.append(h('div', { class: 'note' }, 'この試合は、特性や性格が目立つ場面がありませんでした。'));
      for (const b of ins) { b.list.sort((x, y) => y.g - x.g || y.n - x.n); right.append(h('div', { class: 'insight', 'data-insight-player': '' }, h('b', {}, `${b.f.num}番 ${surname({ name: b.f.name })}`), '：' + b.list.slice(0, 3).map((c) => `「${c.f.tag}」${c.n}回`).join('・') + (b.list.length > 3 ? ` ほか${b.list.length - 3}つ` : '') + 'が効いた' + (b.g ? `（得点に${b.g}回）` : ''))); }
      // ライバル監督の一言（試合のあと。club5.js が残したもの）
      const rv = app.w && (app.w.inbox || []).slice(-6).reverse().find((n) => n.year === app.w.year && n.week === app.w.week && / → /.test(String(n.text)));
      if (rv) right.append(h('div', { class: 'note', style: 'color:var(--ink)' }, '相手の監督：' + String(rv.text).split(' → ').pop()));
      box.append(left, right);
      return box;
    }
    // 選手：両チーム全員の採点と数字の表
    function playersPane() {
      const box = h('div', { class: 'plpane' });
      app.rside = app.rside === 'away' ? 'away' : 'home';
      const t = app.rside === 'away' ? m.away : m.home;
      box.append(h('div', { class: 'row', style: 'gap:4px;margin-bottom:4px' }, ...[['home', m.home.short], ['away', m.away.short]].map(([k, n]) => h('button', { class: 'btn sm' + (app.rside === k ? ' on' : ''), onclick: () => { app.rside = k; show(); } }, n))));
      const th = (tx, wd) => h('b', { style: `width:${wd}px;flex:none;text-align:right;font-size:11px` }, tx);
      box.append(h('div', { class: 'pitem plhd', style: 'cursor:default;gap:5px;background:#f5f8fd' }, h('span', { class: 'grow', style: 'font-size:11px;font-weight:800' }, '選手'), th('分', 26), th('採点', 30), th('パス', 58), th('シュート', 48), th('タックル', 52), th('カット', 34), th('セーブ', 34), th('札', 20)));
      const ps = Object.values(t.players).filter((p) => p.st && p.st.minutes > 0).sort((a, b) => b.st.rating - a.st.rating);
      const td = (tx, wd) => h('span', { style: `width:${wd}px;flex:none;text-align:right;font-size:11px` }, tx);
      const cardOf = (p) => { const cs = (m.cards || []).filter((c) => c.pid === p.id); return cs.some((c) => c.kind !== 'Y') ? '退' : cs.length ? '黄' : ''; };
      box.append(h('div', { class: 'plist plrows' }, ps.map((p) => { const x = p.st; const pct = x.pa ? Math.round(((x.pc || 0) / x.pa) * 100) + '%' : '-'; const c = cardOf(p); return h('div', { class: 'pitem', style: 'cursor:default;gap:5px' }, posChip(p), h('span', { class: 'nm grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:11px' }, `${p.num} ${surname(p)}`), td(Math.round(x.minutes), 26), h('b', { style: 'width:30px;flex:none;text-align:right;font-size:11px' }, x.rating.toFixed(1)), td(x.pa ? `${x.pc || 0}/${x.pa} ${pct}` : '-', 58), td((x.shots || 0) + (x.goals ? `（${x.goals}点）` : ''), 48), td(x.ta ? `${x.tk || 0}/${x.ta}` : x.tk || 0, 52), td(x.ic || 0, 34), td(x.saves || 0, 34), h('span', { style: 'width:20px;flex:none;text-align:right;font-size:11px;font-weight:900;color:' + (c === '退' ? '#d62828' : '#b08a00') }, c)); })));
      if (hasExp && t === m.home) box.append(expPane());
      return box;
    }
    // 試合でもらった経験：出場した選手ごとに、何がどれだけ増えたかを並べる
    function expPane() {
      const box = h('div', { class: 'exppane', style: 'margin-top:8px' });
      box.append(h('div', { class: 'h' }, '試合の経験'), h('div', { class: 'note', style: 'margin-bottom:4px' }, '出た時間と採点で、自信・戦術理解・頭の経験値が増えます。頭の経験値は、次の週の成長（判断・予測など）に入ります。'));
      const rows = Object.keys(m.home.players).map((id) => app.w.players[id]).filter((p) => p && p.lm && p.lm.y === app.w.year && p.lm.w === app.w.week).sort((a, b) => b.lm.mins - a.lm.mins || b.lm.rating - a.lm.rating);
      if (!rows.length) box.append(h('div', { class: 'note' }, '経験の記録がありません'));
      const sg = (v, u) => (v > 0 ? '+' : '') + v + (u || '');
      box.append(h('div', { class: 'plist' }, rows.map((p) => h('div', { class: 'pitem', style: 'cursor:default;gap:5px;font-size:11px' }, posChip(p), h('span', { class: 'nm grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, `${p.num} ${surname(p)}`), h('span', { class: 'sub', style: 'width:34px' }, p.lm.mins + '分'), h('b', { style: 'width:26px' }, p.lm.rating.toFixed(1)), h('span', { class: 'chip trait', style: 'font-size:11px' }, '頭 +' + p.lm.xp), h('span', { class: 'sub', style: 'width:50px' }, '自信' + sg(p.lm.conf)), h('span', { class: 'sub', style: 'width:54px' }, '戦術' + sg(p.lm.tu)), p.lm.state ? h('span', { class: 'fit ' + (p.lm.state === 'peak' ? 'good' : 'bad') }, p.lm.state === 'peak' ? '伸び盛り' : '壁') : null))));
      return box;
    }
    // チーム：両チームの数字の比較
    function teamPane() {
      const sum = (t) => { const o = { pa: 0, pc: 0, ta: 0, tk: 0, ic: 0 }; for (const p of Object.values(t.players)) { const x = p.st || {}; o.pa += x.pa || 0; o.pc += x.pc || 0; o.ta += x.ta || 0; o.tk += x.tk || 0; o.ic += x.ic || 0; } return o; };
      const a = sum(m.home), b = sum(m.away);
      const sh = m.stats.home, sa = m.stats.away;
      const cs = m.cards || [];
      const cn = (sd, k) => cs.filter((c) => c.side === sd && (k === 'Y' ? c.kind === 'Y' : c.kind !== 'Y')).length;
      const ps = m.live && m.live.poss ? m.live.poss : null;
      const hp = NB ? NB.poss : ps && ps.home + ps.away > 0 ? Math.round((ps.home / (ps.home + ps.away)) * 100) : 50;
      const pct = (x, y) => (y > 0 ? Math.round((x / y) * 100) + '%' : '-');
      const rows = [['ボール保持', hp + '%', 100 - hp + '%'], ['シュート', sh.shots, sa.shots], ['枠内', sh.onTarget, sa.onTarget], ['パス', a.pa, b.pa], ['パス成功率', pct(a.pc, a.pa), pct(b.pc, b.pa)], ['タックル', a.tk, b.tk], ['パスカット', a.ic, b.ic], ['CK', sh.corners || 0, sa.corners || 0], ['ファウル', sh.fouls || 0, sa.fouls || 0], ['オフサイド', sh.offside || 0, sa.offside || 0], ['イエロー', cn('home', 'Y'), cn('away', 'Y')], ['退場', cn('home', 'R'), cn('away', 'R')]];
      if (NB) rows.push(['相手陣で奪った', NB.won, '-']);
      const box = h('div', { style: 'max-width:520px;margin:0 auto' });
      box.append(h('div', { class: 'row', style: 'justify-content:space-between;font-weight:900;color:var(--navy);font-size:13px;margin-bottom:4px' }, h('span', {}, m.home.short), h('span', {}, m.away.short)));
      box.append(h('div', { style: 'height:8px;border-radius:5px;background:#c8402f;overflow:hidden;margin-bottom:6px' }, h('i', { style: `display:block;height:100%;width:${hp}%;background:#1f6feb` })));
      for (const [n, x, y] of rows) box.append(h('div', { class: 'row tmrow', style: 'justify-content:space-between;border-bottom:1px dashed var(--line);padding:3px 0;font-size:12.5px' }, h('b', { style: 'width:70px' }, String(x)), h('span', { class: 'sub' }, n), h('b', { style: 'width:70px;text-align:right' }, String(y))));
      if (NB) box.append(h('div', { class: 'h', style: 'margin-top:8px' }, '攻めた方向（' + m.home.short + '）'), h('div', { class: 'row', style: 'gap:14px;justify-content:center;font-size:13px' }, ...['左', '中央', '右'].map((k) => h('span', {}, k + ' ', h('b', {}, NB.dir[k] + '%')))));
      return box;
    }
    // チームと流れ：左に数字の比較、右に見どころと実況（列ごとにスクロール）
    function teamFlowPane() {
      const l = teamPane();
      l.style.cssText = 'width:290px;flex:none;overflow-y:auto;min-height:0;padding-right:4px';
      l.querySelectorAll('.tmrow').forEach((r) => { r.style.padding = '2px 0'; r.style.fontSize = '12px'; });
      const r = flowPane();
      r.style.cssText = 'flex:1;min-width:0;overflow-y:auto;min-height:0';
      return h('div', { class: 'tfpane', style: 'display:flex;gap:12px;align-items:stretch;height:100%;min-height:0' }, l, r);
    }
    // 流れ：見どころ・カードを時刻順に、そのあと実況のすべて
    function flowPane() {
      const box = h('div', {});
      const tl = h('div', { class: 'tl' });
      for (const sc of m.scenes) {
        const lastBeat = sc.beats[sc.beats.length - 1].text;
        const tags = sc.fxShow.map((f) => h('span', { class: 'chip ' + f.kind }, `${f.num}番 ${f.tag}`));
        tl.append(h('div', { class: 'it' + (sc.goal ? (sc.side === 'home' ? ' goal' : ' ogoal') : '') }, h('div', { class: 'm' }, (sc.ml || sc.minute) + "'"), h('div', { class: 'tx' }, h('span', { class: 'nm' }, (sc.side === 'home' ? m.home.short : m.away.short) + ' ' + sc.typeName), ' ', lastBeat, h('div', { class: 'tags' }, tags))));
      }
      for (const c of m.cards || []) {
        const tm = c.side === 'home' ? m.home : m.away;
        const p = tm.players[c.pid];
        if (!p) continue;
        tl.append(h('div', { class: 'it' }, h('div', { class: 'm' }, c.ml + "'"), h('div', { class: 'tx' }, h('span', { class: 'nm' }, tm.short + (c.kind === 'Y' ? ' イエロー' : ' 退場')), ' ', h('span', { style: 'display:inline-block;width:8px;height:11px;border-radius:1px;vertical-align:-1px;margin-right:4px;background:' + (c.kind === 'Y' ? '#f2c400' : '#d62828') }), p.num + '番 ' + surname(p) + (c.second ? '（2枚目）' : ''))));
      }
      const items = [...tl.children].map((el, i) => ({ el, i, k: (() => { const t0 = el.querySelector('.m').textContent.replace("'", ''); const [x, y] = t0.split('+'); return +x + (+y || 0) / 100; })() }));
      items.sort((x, y) => x.k - y.k || x.i - y.i).forEach((x) => tl.append(x.el));
      box.append(h('div', { class: 'h' }, '見どころ'), tl);
      const lg = (m.log || []).filter((l) => l.scene == null && l.text);
      if (lg.length) box.append(h('div', { class: 'h', style: 'margin-top:8px' }, '実況'), h('div', { style: 'display:flex;flex-direction:column;gap:1px' }, lg.map((l) => h('div', { style: 'font-size:11.5px;color:#5a6a84' }, h('b', { style: 'color:var(--navy);margin-right:6px' }, (l.ml || l.minute) + "'"), l.text))));
      return box;
    }
    show();
    wrap.append(tabs, h('div', { class: 'res-body', style: 'flex:1;min-height:0;display:flex' }, body));
    main.append(wrap);
  }

  YA.start = function () {
    loadCfg();
    // ボタンを押したときの小さな音
    YA.applyFontScale(store.get('fs', 1));
    document.addEventListener('click', (e) => { if (YA.bgm) YA.bgm.unlock(); if (e.target.closest && e.target.closest('button')) YA.sfx.play('tap'); });
    render();
  };
  YA._ui = { app, render, store, h, playerCard, persChips, abBar, surname, persText, newOurs, persistTeam, goldHint };
})();
