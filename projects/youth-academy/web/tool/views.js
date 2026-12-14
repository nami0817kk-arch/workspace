// 画面の点検：ブラウザの代わりに jsdom で全画面を作り、例外が出ないか・必要な文字が出るか・操作が効くかを確かめる。
// 見た目（色・配置・絵）は確かめない。そこはブラウザで見る。
//   npm install --no-save jsdom && node tool/views.js
'use strict';
const fs = require('fs');
const path = require('path');
const { JSDOM } = require('jsdom');

const root = path.join(__dirname, '..');
const read = (f) => fs.readFileSync(path.join(root, 'src', f), 'utf8');
const html = read('shell.html')
  .replace('/*__CSS__*/', () => read('style.css'))
  .replace('/*__BOOT__*/', '')
  .replace('/*__DATA__*/', () => read('data.js'))
  .replace('/*__ENGINE__*/', () => read('engine.js'))
  .replace('/*__LIVE__*/', () => read('live.js')) // 画面の試合は一続きの試合（前はここに入れておらず、前の作りの画面を点検していた）
  .replace('/*__LIVEMATCH__*/', () => read('livematch.js'))
  .replace('/*__WORLD__*/', () => read('world.js'))
  .replace('/*__LEAGUE__*/', () => read('league.js'))
  .replace('/*__CLUB__*/', () => read('club.js'))
  .replace('/*__SCOUT__*/', () => read('scout.js'))
  .replace('/*__RENDER__*/', () => read('render.js'))
  .replace('/*__UI__*/', () => read('ui.js'))
  .replace('/*__VIEWS__*/', () => read('views.js'))
  .replace('/*__VIEWS2__*/', () => read('views2.js'))
  .replace('/*__EXTRA__*/', () => read('extra.js'))
  .replace('/*__MORE__*/', () => read('more.js'))
  .replace('/*__CORE__*/', () => read('core.js'))
  .replace('/*__LINEAGE__*/', () => read('lineage.js'))
  .replace('/*__RIVALS__*/', () => read('rivals.js'))
  .replace('/*__STORY__*/', () => read('story.js'))
  .replace('/*__MEMORY__*/', () => read('memory.js'))
  .replace('/*__CHAINS__*/', () => read('chains.js'))
  .replace('/*__CHAINS2__*/', () => read('chains2.js'))
  .replace('/*__EVENTS2__*/', () => read('events2.js'))
  .replace('/*__STAFF__*/', () => read('staff.js'))
  .replace('/*__SCOUT2__*/', () => read('scout2.js'))
  .replace('/*__CLUB5__*/', () => read('club5.js'))
  .replace('/*__LIFE__*/', () => read('life.js'))
  .replace('/*__FUNC__*/', () => read('func.js'))
  .replace('/*__PRONEWS__*/', () => read('pronews.js'))
  .replace('/*__STARACTS__*/', () => read('staracts.js'))
  .replace('/*__SHOP__*/', () => read('shop.js'))
  .replace('/*__GUIDE__*/', () => read('guide.js'))
  .replace('/*__BODY__*/', () => read('body.js'))
  .replace('/*__POS2__*/', () => read('pos2.js'))
  .replace('/*__TRAITS2__*/', () => read('traits2.js'))
  .replace('/*__PERSONA__*/', () => read('persona.js'))
  .replace('/*__COND2__*/', () => read('cond2.js'))
  .replace('/*__STARS2__*/', () => read('stars2.js'))
  .replace('/*__KADAI__*/', () => read('kadai.js'))
  .replace('/*__KIZUKI__*/', () => read('kizuki.js'))
  .replace('/*__TEAM2__*/', () => read('team2.js'))
  .replace('/*__RECORDS__*/', () => read('records.js'))
  .replace('/*__PAPER__*/', () => read('paper.js'))
  .replace('/*__FINISH__*/', () => read('finish.js'))
  .replace('/*__VIEWS3__*/', () => read('views3.js'))
  .replace('/*__IMGDATA__*/', () => read('imgdata.js'))
  .replace('/*__ART__*/', () => read('art.js'))
  .replace('/*__UIKITDATA__*/', () => read('uikitdata.js'))
  .replace('/*__UIKIT__*/', () => read('uikit.js'))
  .replace('/*__PORTRAIT__*/', () => read('portrait.js'));

let fails = 0;
const ok = (c, m) => {
  if (!c) {
    fails++;
    console.log('FAIL:', m);
  }
};
const errors = [];
const dom = new JSDOM(html, {
  runScripts: 'dangerously',
  pretendToBeVisual: true,
  url: 'http://localhost/',
  beforeParse(w) {
    // canvas は描かない（描画の呼び出しが落ちないことだけ確かめる）
    const ctx = new Proxy(function () {}, { get: (t, k) => (k === 'measureText' ? () => ({ width: 10 }) : k === 'createLinearGradient' || k === 'createRadialGradient' ? () => ({ addColorStop() {} }) : () => {}), set: () => true });
    w.HTMLCanvasElement.prototype.getContext = () => ctx;
    w.YA_DEV = true; // 開発用の道具（おまかせ進行・点検用）を出す
    w.addEventListener('error', (e) => errors.push(String(e.error || e.message)));
    const ce = w.console.error;
    w.console.error = (...a) => {
      errors.push(a.join(' '));
      ce(...a);
    };
    w.SVGElement.prototype.getScreenCTM = () => ({ inverse: () => ({}) });
    w.SVGSVGElement.prototype.createSVGPoint = () => ({ x: 0, y: 0, matrixTransform: () => ({ x: 34, y: 60 }) });
  },
});
const w = dom.window;
const d = w.document;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const btn = (t, scope) => [...(scope || d).querySelectorAll('button')].find((b) => b.textContent.includes(t) && !b.disabled);
// 記録タブの小タブは 卒業生・クラブの歩み・監督 の3つ（2026-12-09 簡素化。前は3つの群に7つ）
const ltab = (label) => {
  const find = () => [...d.querySelectorAll('#main .tabs button')].find((b) => b.textContent.trim() === label);
  const b = find();
  if (b) b.click();
  return !!b;
};
// 画面に出ている文字だけを見る（ページに埋め込んだスクリプトの文字を拾うと、何でも通ってしまう）
// 実在の大会・リーグ・賞の名前が画面に出ていないか（scout.js の YA.shown）。文字を見るたびに確かめ、最後にまとめて判定
const REAL = /高円宮|プレミアリーグ|プリンスリーグ|クラブユース選手権|Jユース|J[123]|天皇杯|ルヴァン|ACL|チャンピオンズリーグ|バロンドール|ゴールデンシュー|コパ・|ヤシン|W杯|ラ・リーガ|ブンデスリーガ|セリエ[AB]|リーグ・アン|エールディビジ|(学院|第一|[東南北]|工業|大付属|商業)高校/;
const realHits = new Set();
const txt = () => { const t = d.getElementById('app').textContent; const m = REAL.exec(t); if (m) realHits.add(t.slice(Math.max(0, m.index - 15), m.index + 25)); return t; };
const rail = (k) => btn(k, d.getElementById('rail')).click();
// 2026-11-25 選手の画面は一覧が全面。選手を押すと詳しい画面（小タブ プロフィール・育成・コーチの報告・成績・経歴）
const pOpen = (id) => { const rows = [...d.querySelectorAll('#main .ptable .prow')]; if (id) { const A0 = w.YA._ui.app; A0.pSel = id; A0._pSeen = id; A0.pOpen = true; w.YA._ui.render(); return; } if (rows[0]) rows[0].click(); };
const ptab = (n) => { const b = [...d.querySelectorAll('#main .ptabs button')].find((x) => x.textContent.trim() === n); if (b) b.click(); return !!b; };
// 2026-11-16 左の帯の最後は「ほか」（中は名鑑・記録・Bチーム・実績と引退・用語集・設定）

// 出来事が出ていたら、最初の選択肢で全部片付ける
async function clearEvents() {
  let n = 0;
  // 段5の演出（覚醒・課題の場面）が重なっていたら閉じる
  const fxOff = () => { for (const o of [...d.querySelectorAll('.fxov')]) { o.click(); o.click(); } };
  fxOff();
  while (d.querySelector('.sheet') && n++ < 10) {
    const s = d.querySelector('.sheet');
    // 気づきの場面（選手の目）：最初の選択肢 → 次へ／再開
    const kz = s.querySelector('.kzopt:not(.lock)');
    if (kz) { kz.click(); const go = s.querySelector('.kzgo'); if (go) go.click(); await sleep(10); continue; }
    const opts = [...s.querySelectorAll('button.btn')].filter((b) => !/次へ|閉じる|卒業|新しい年度/.test(b.textContent));
    const next = btn('次へ', s) || btn('閉じる', s) || btn('新しい年度へ', s);
    if (next) next.click();
    else if (opts.length) opts[0].click();
    await sleep(10);
    fxOff();
  }
  fxOff();
}

(async () => {
  await sleep(100);
  const A = w.YA._ui.app;
  // 効果音の呼び出しを記録する（jsdom に WebAudio は無いので、鳴らす種類だけ見る）
  const sfxLog = [];
  { const p0 = w.YA.sfx.play.bind(w.YA.sfx); w.YA.sfx.play = (k) => { sfxLog.push(k); return p0(k); }; }
  // 新しく始める：指導者を作る・クラブを選ぶ
  ok(txt().includes('指導者を作る') && txt().includes('最初のクラブを選ぶ') && txt().includes('この指導者で始める') && !A.w, '保存がなければ新しく始める画面');
  w.YA._ui.store.set('legacy', { runs: 1, people: [{ name: '遠藤 光', pos: 'MF', main: 'CM', ovr: 13, bond: 5, form: null, mem: [{ y: 1, w: 3, g: 1, k: 'wall', c: 'warm', q: '必ず越えられる' }], year: 2, club: 'X', from: '前のクラブ' }] });
  w.YA._ui.render();
  ok(txt().includes('前の人生の教え子') && txt().includes('遠藤 光') && txt().includes('待って'), '前の人生の教え子が、新しく始める画面に出る（記憶の言葉つき）');
  btn('連れていかない').click();
  ok(txt().includes('連れていく'), '教え子を選べる');
  const nameBox = d.querySelector('input[type=text]');
  nameBox.value = 'テスト監督';
  nameBox.dispatchEvent(new w.Event('input', { bubbles: true }));
  btn('高校で指導していた').click();
  for (let i = 0; i < 3; i++) [...d.querySelectorAll('#main button')].filter((b) => b.textContent === '＋')[0].click();
  btn('千葉 ジェフィーズU-18').click();
  btn('この指導者で始める').click();
  await sleep(50);
  ok(A.w && A.w.coachName === 'テスト監督' && A.w.club.tier === 2 && A.w.clubName.indexOf('千葉') >= 0 && A.w.coach.exp === 3, '選んだ内容で世界が始まる');
  // 最初の説明（決定128）：数枚で、飛ばせる
  ok(!!d.querySelector('.sheet.intro') && txt().includes('はじめに 1/') && !!btn('飛ばす'), '最初の説明が出る');
  btn('次へ').click();
  ok(txt().includes('全員を見て、課題を出す'), '説明を次へ進められる');
  btn('飛ばす').click();
  ok(!d.querySelector('.sheet.intro') && A.w.introSeen, '説明を飛ばせる');
  ok(!!d.querySelector('.tut.coach') && /チームの重点/.test(d.querySelector('.tut.coach').textContent), '初めての画面でコーチの一言');
  btn('わかった').click();
  ok(!d.querySelector('.tut.coach'), 'コーチの一言は二度目から出ない');
  // 年度はじめ：クラブの目標と約束事
  ok(txt().includes('クラブの目標') && txt().includes('この1年を始める') && txt().includes('易しく'), '年度はじめの目標の画面');
  btn('挨拶と片付けを徹底する').click();
  btn('この1年を始める').click();
  ok(!d.querySelector('.sheet') && A.w.rules.length === 1 && !A.w.yearIntro, '目標と約束事を決めて始める');
  // 始めたらすぐ練習を組める（最初のセレクションはない）。入団の暦はホームに案内が出る
  ok(!A.w.firstSel && Object.values(A.w.players).filter((p) => p.grade === 1).length === 11, '始めた時点で高1が11人いる');
  // 2026-12-09 簡素化：ホームのやり残しの欄はなくした（スカウトの画面へは、クラブのタブから）
  ok(!btn('スカウトに出る') && !d.querySelector('#main .todo'), 'ホームにやり残しの欄が無い');
  A.tab = 'club'; A.ct = 'intake'; w.YA._ui.render();
  ok(A.tab === 'club' && A.ct === 'intake' && txt().includes('スカウトの報告') && txt().includes('内部昇格') && txt().includes('セレクション'), '入団の画面に3つの報告が出る');
  // 2026-12-09 簡素化：行き先を選んで出かける操作は無い。担当が回って、会った子が報告に並ぶ
  ok(!btn('地元の中学・クラブ') && !btn('見に行く') && !btn('見送る') && !btn('先に会う') && txt().includes('担当のスカウトが毎月まわっています'), 'スカウトに出かける・見に行く・見送る操作が無い');
  A.ct = 'over'; A.tab = 'home'; rail('ホーム');
  // ホーム
  ok(txt().includes('1年目') && txt().includes('4月第1週') && txt().includes('リーグ'), 'ホームに年と週');
  ok(!!btn('この週で行く') && !btn('練習を組む') && !btn('練習やスカウトを見てから進む'), 'ホームの操作（練習を組むボタンは無い）');
  ok(!!d.querySelector('.tut:not(.coach)') && /練習/.test(d.querySelector('.tut:not(.coach)').textContent), '最初の1か月の案内が出る');
  ok(txt().includes('おまかせ進行') && !!btn('1年') && !!btn('次の試合まで'), 'おまかせ進行のボタン');
  {
    const Y = dom.window.YA;
    dom.window.YA_DEV = false;
    ok(Y.devOn() === false && Y.simCard() === null, '開発用の道具は ?dev が無いと出ない');
    dom.window.YA_DEV = true;
    ok(Y.devOn() === true, '開発用の道具は有効にすると出る');
  }
  // 2026-12-09 簡素化：お知らせの一覧（.nbar）とやり残しの欄をなくした。上から 手を打つ知らせ（無い週は出さない）・週とクラブ・チームの重点・大きなボタン・今週の試合・課題の5人
  ok(!txt().includes('今週気にかけたい子') && !d.querySelector('#main .home-right') && !d.querySelector('#main .nbar') && !d.querySelector('#main .home-mid') && !txt().includes('やり残し') && !txt().includes('お知らせ') && txt().includes('チームの重点') && txt().includes('今週の試合') && !!d.querySelector('#main .kband'), 'ホームの欄（お知らせの一覧・やり残しは無い。重点・今週の試合・課題の5人）');
  ok(!txt().includes('次の実績') && !txt().includes('今週の伸び') && !txt().includes('ご褒美の動画') && typeof w.YA.openNotices === 'undefined', 'ホームに外したものは出ない・お知らせの一覧の窓は無い');
  // 手を打つ知らせ：主力の怪我・出場停止・退団だけ、上に1行。読むだけの知らせは出さない
  {
    ok(!d.querySelector('#main .hact'), '手を打つ知らせが無い週は、1行を出さない');
    const ap = Object.values(A.w.players).find((p) => p.team === 'A');
    const push = (text, pid, tier) => A.w.inbox.push({ year: A.w.year, week: A.w.week, text, pid: pid || null, tier: tier || 1 });
    push('卒業生の山田 太郎がJ1でデビューしました'); push('練習日誌：みんな元気', null, 3); push(`今月の選手の動き：${ap.name}が伸び盛り`, null, 2);
    w.YA._ui.render();
    ok(!d.querySelector('#main .hact'), '読むだけの知らせ（卒業生の近況・練習日誌・月のまとめ）はホームに出ない');
    ap.inj = 5;
    push(`${ap.num}番 ${ap.name} が試合で怪我。全治5週`, ap.id);
    w.YA._ui.render();
    const hl = d.querySelector('#main .hact');
    ok(!!hl && hl.textContent.includes(ap.name) && hl.textContent.includes('怪我') && d.querySelectorAll('#main .hact').length === 1 && d.querySelector('#main .home').firstElementChild === hl, '主力の怪我はホームのいちばん上に1行');
    hl.click();
    ok(A.tab === 'players' && A.pSel === ap.id && !!d.querySelector('#main .pdetail'), '手を打つ知らせを押すとその子へ');
    ap.inj = 0;
    A.tab = 'home'; A.pOpen = false; A.pTab = 'prof'; w.YA._ui.render();
    ok(!d.querySelector('#main .hact'), '治った子の怪我の知らせは出ない');
    const bp = Object.values(A.w.players).find((p) => p.team === 'B' && !p.star);
    bp.inj = 4; push(`${bp.num}番 ${bp.name} が練習中に怪我。全治4週`, bp.id);
    w.YA._ui.render();
    ok(!d.querySelector('#main .hact'), 'B の子（課題中でない）の怪我は出ない');
    bp.inj = 0;
    push(`${ap.num}番 ${ap.name} が退場。次の試合は出場停止`, ap.id); push('9番 だれか が、チームを去った');
    w.YA._ui.render();
    ok(!!d.querySelector('#main .hact') && /去った/.test(d.querySelector('#main .hact').textContent) && /ほか1件/.test(d.querySelector('#main .hact').textContent), '出場停止・退団も出る（いちばん新しいもの＋ほかの件数）');
    A.w.inbox.splice(A.w.inbox.length - 7, 7);
    w.YA._ui.render();
  }
  // 週を進めるボタン：言葉は1つ、ホームと練習で同じ大きさ
  const goHome = btn('この週で行く');
  ok(!!goHome && goHome.style.minHeight === '42px' && goHome.style.fontSize === '15.5px' && !btn('週を進める'), 'ホームの「この週で行く」（42px・15.5px、ほかの言い方が無い）');
  // 練習（2026-12-09 簡素化）：「練習」タブ・月〜金のマス・個人の欄をなくした。選ぶのはホームのチームの重点1つだけ（変えるまで続く）
  {
    const tabs = [...d.querySelectorAll('#rail button.tab')].map((b) => b.textContent.replace(/[^ぁ-んァ-ヶー一-龠]/g, ''));
    ok(tabs.join(',') === 'ホーム,選手,試合,クラブ,記録,ほか' && !d.querySelector('#rail .tiphelp') && !d.querySelector('#rail .tdot'), '下の帯は6つ（練習と「？」は無い・赤い点も無い） ' + tabs.join(','));
    ok(!w.YA.views.train && !d.querySelector('#main .ttabs') && !['月', '火', '水', '木'].some((x) => [...d.querySelectorAll('#main button')].some((b) => b.textContent.trim().startsWith(x))), '練習の画面（月〜金のマス）は無い');
    const fb = [...d.querySelectorAll('#main .hfocus button')];
    ok(fb.length === Object.keys(w.YA.TEAM_FOCUS).length && fb.every((b) => !b.classList.contains('on')), 'ホームにチームの重点の札（はじめは選んでいない）');
    const go = btn('この週で行く');
    ok(!!(go.compareDocumentPosition(d.querySelector('#main .hfocus')) & 2), 'チームの重点は「この週で行く」の上');
    btn('攻撃の形', d.querySelector('#main .hfocus')).click();
    ok(A.w.plan.teamFocus === '攻撃の形' && d.querySelector('#main .hfocus button.on').textContent === '攻撃の形' && /オフザボール/.test(d.querySelector('#main .hfocus').textContent), 'チームの重点を選べる（伸びやすい能力が出る）');
    w.YA.autoPlan(A.w);
    ok(A.w.plan.teamFocus === '攻撃の形' && A.w.plan.days.length === 5, '練習をおまかせで組み直しても、重点は変えるまで続く');
  }
  // 選手
  rail('選手');
  // 2026-12-04 縦画面だけに：10列の見出しは 390px に入らないので、一覧は1人1枚のカード、並べ替えは上の「並び」の札にした
  { const hd = d.querySelector('#main .plhead'); ok(!!hd && ['位置', '総合', '調子', '疲れ', '今季', '今週'].every((x) => hd.textContent.includes(x)) && /伸び|将来/.test(hd.textContent), '選手一覧の並べ替えの札（2026-12-04 縦画面）'); }
  { const r0 = d.querySelector('#main .ptable .prow'); ok(!!r0 && !!r0.querySelector('.prow1 .nm') && !!r0.querySelector('.prow1 .povr') && !!r0.querySelector('.prow2') && /高[123]/.test(r0.querySelector('.prow2').textContent) && /伸び|将来/.test(r0.textContent) && /調子/.test(r0.textContent) && /疲れ/.test(r0.textContent), '選手一覧は1人1枚のカード（名前・総合の段と、学年・伸び・調子・疲れの段）'); }
  ok(!d.querySelector('#main .pdetail') && d.querySelectorAll('#main .ptable .prow').length === Object.keys(A.w.players).length, '左の帯の「選手」は一覧だけ（詳しい画面は押してから）');
  { const hb = [...d.querySelectorAll('#main .plhead button')].find((b) => b.textContent.startsWith('総合')); hb.click(); const r1 = [...d.querySelectorAll('#main .ptable .prow')].map((e) => +e.querySelector('.povr').textContent); ok(r1.every((v, i) => i === 0 || r1[i - 1] >= v), '並びの「総合」で総合力の高い順'); hb && [...d.querySelectorAll('#main .plhead button')].find((b) => b.textContent.startsWith('総合')).click(); const r2 = [...d.querySelectorAll('#main .ptable .prow')].map((e) => +e.querySelector('.povr').textContent); ok(r2.every((v, i) => i === 0 || r2[i - 1] <= v), 'もう一度押すと逆順'); const sp0 = d.querySelector('select[title="並び替え"]'); sp0.value = 'pos'; sp0.dispatchEvent(new w.Event('change')); }
  pOpen();
  ok(!!d.querySelector('#main .pdetail') && !!btn('‹ 一覧') && !!d.querySelector('#main .ptabs'), '一覧の選手を押すと詳しい画面（一覧へ戻るボタン）');
  // 2026-11-28 機能の整理：小タブは4つ（成績と経歴を1つに）。プロフィールに能力の表と概要の2列、直近の試合はなくした（成績と経歴にある）
  ok([...d.querySelectorAll('#main .ptabs button')].map((b) => b.textContent.trim()).join(',') === 'プロフィール,コーチの報告,成績と経歴', '詳しい画面の小タブ3つ（プロフィール・コーチの報告・成績と経歴。育成は 2026-12-09 になくした）');
  ok(!!d.querySelector('#main .pdetail .abtable') && d.querySelector('#main .pdetail .abtable').textContent.includes('頭'), 'プロフィールの左に能力の数字の表（2026-11-25「出す」）');
  ok(['プロフィール', '特性', 'ポジション'].every((t) => d.querySelector('#main .pdetail').textContent.includes(t)) && !d.querySelector('#main .pdetail').textContent.includes('直近の試合') && !d.querySelector('#main .pdetail .ovform'), 'プロフィールに情報・特性・ポジション（直近の試合は無い）');
  // 上の帯：操作（Bに回す・比べる）は2行目の右、◀ ▶ の左。「…」と PK キッカーは無い
  {
    const r2 = d.querySelector('#main .phead .phead2');
    const acts = r2 && r2.querySelector('.pacts');
    const ab = acts ? [...acts.querySelectorAll('button')].map((b) => b.textContent.trim()) : [];
    ok(!!acts && /^(Bに回す|Aに上げる)$/.test(ab[0]) && ab[1] === '比べる' && ab[2] === '◀' && ab[3] === '▶', '帯の2行目の右に Bに回す・比べる・◀ ▶ ' + ab.join(','));
    ok(!btn('…', d.querySelector('#main .phead')) && !txt().includes('PK戦のキッカー'), '帯に「…」も PK キッカーも無い');
  }
  { const n0 = A.pSel; btn('▶', d.querySelector('#main .phead')).click(); ok(A.pSel !== n0 && !!d.querySelector('#main .pdetail'), '▶で次の選手'); btn('◀', d.querySelector('#main .phead')).click(); ok(A.pSel === n0, '◀で前の選手'); }
  // 2026-12-09 簡素化：「育成」の小タブ（面談・課題中の子と過ごす）は無い
  ok(!ptab('育成') && !d.querySelector('#main .ptalk') && !d.querySelector('#main .msglog') && typeof w.YA.starActsEl === 'function', '育成の小タブ・面談・働きかけの欄は無い（中の関数は残す）');
  ptab('コーチの報告');
  ok(txt().includes('コーチの見立て') && txt().includes('伸び悩みの診断') && txt().includes('調子と性格') && txt().includes('事情') && txt().includes('ポジション'), 'コーチの報告に見立て・診断・調子と性格・事情・ポジション');
  ok(w.YA.wkName(1) === '4月第1週' && /^\d+年目 \d+月第\d週$/.test(w.YA.ywName(2, 11)), '週の呼び方は「4月第1週」の形（2026-11-21） ' + w.YA.ywName(2, 11));
  {
    // コーチの見立て（長所と課題の言葉）はコーチの報告に、概要の残り（プロフィール・ポジションの図・状態・試合・特性・体格…）はプロフィールに
    const rp = d.querySelector('#main .pdetail .preport');
    ok(!!rp && rp.querySelectorAll('.ovpc .pro').length >= 1 && rp.querySelectorAll('.ovpc .con').length >= 1 && !rp.querySelector('.abtable'), '長所と短所を言葉で（コーチの報告）');
    ptab('プロフィール');
    const ov = d.querySelector('#main .pdetail .overview');
    ok(!!ov && ['プロフィール', 'ポジション', '試合', '特性'].every((t) => ov.textContent.includes(t)) && !ov.textContent.includes('コーチの見立て'), '概要（プロフィール・ポジション・試合・特性）はプロフィールに');
    {
      // 2026-12-09「プロフィールの状態は不要」「ポジションと能力さき」：状態の欄は無く、プロフィールとポジション → 能力 → … → 試合 の順
      const hs = [...ov.children].map((x) => (x.querySelector('.ovh') || {}).textContent || '');
      const at = (t) => hs.findIndex((x) => x.startsWith(t));
      ok(at('状態') < 0 && !ov.querySelector('svg.wk8') && at('プロフィール') === 0 && at('能力') === 1 && at('特性') > at('能力') && at('試合') > at('特性'), 'プロフィールに状態は無く、プロフィールとポジション → 能力 → 特性 → 試合 の順 ' + hs.join('/'));
    }
    // 2026-11-20 選手を構成する要素：体格・誕生日・出身・仲間・性格と相性
    ok(!!ov && ['体格', '誕生日', '出身', '仲間', '性格と相性', 'cm', 'kg'].every((t) => ov.textContent.includes(t)), '概要に体格・誕生日・出身・仲間・性格と相性 ' + ['体格', '誕生日', '出身', '仲間', '性格と相性'].filter((t) => !(ov && ov.textContent.includes(t))).join('・'));
    ok(!!ov && /適性20/.test(ov.textContent), '概要のポジションに適性20の位置');
    ok(!!ov && !!ov.querySelector('svg.posmap circle'), '概要にポジションの図');
    const W0 = w.YA._ui.app.w;
    // どの子の見立ても、言葉のつながりが崩れない（「確かストライカー」「不安定うえ」が出ていた）
    const bad = Object.values(W0.players).map((p) => w.YA.coachReport(W0, p)).filter((t) => /うえ、|確か[^な]|苦手こと|がちこと|がち[^な]|undefined|NaN/.test(t));
    ok(bad.length === 0, 'コーチの見立ての文がつながる ' + (bad[0] || ''));
    ok(Object.values(W0.players).every((p) => !/\d{2,}/.test(w.YA.futureWords(W0, p))), '将来の見立ては水準の名前だけ（数字なし）');
    ptab('プロフィール');
    ok(!!d.querySelector('#main .pdetail .abtable .abrow'), '能力の数字はプロフィールに出す');
    // 直近の試合の採点（p.rl）：A・B とも残り、5つまで
    const w2 = w.YA.newWorld(23);
    for (let k = 0; k < 8; k++) w.YA.simulate(w2, { until: 'week', stopOnImportant: false });
    const rls = Object.values(w2.players).map((p) => p.rl || []);
    ok(rls.some((r) => r.some((x) => x.t === 'A')) && rls.some((r) => r.some((x) => x.t === 'B')), '直近の採点は A と B の試合で残る');
    ok(rls.every((r) => r.length <= 5 && r.every((x) => x.r >= 3 && x.r <= 10)), '直近の採点は5つまで・3〜10');
  }
  ptab('コーチの報告');
  ok(txt().includes('調子') && txt().includes('コーチの一言'), '選手の調子（コーチの報告）');
  ok(![...d.querySelectorAll('#main .chip.gray')].some((c) => c.textContent === 'ふつう'), '性格に「ふつう」の札を並べない（2026-11-16）');
  // 2026-11-17：長押しの説明は iPhone で見えない。札は押すと下に説明が出る（tip）
  {
    ok(![...d.querySelectorAll('#main .chip[title]')].some((c) => c.getAttribute('title')), '選手の画面の札に長押しの説明（title）を使わない');
    const pc = d.querySelector('#main .chip.pers[data-tip]') || d.querySelector('#main span[data-tip]');
    if (pc) {
      pc.dispatchEvent(new w.MouseEvent('click', { bubbles: true }));
      const t = d.getElementById('ya-toast');
      ok(!!t && t.textContent === pc.dataset.tip, '説明つきの札を押すと、下にその説明が出る');
    } else ok(false, '説明つきの札が見つからない');
    const fut = [...d.querySelectorAll('#main .chip.trait')].find((c) => c.textContent.startsWith('伸びしろ'));
    ok(!!fut && !!fut.dataset.tip && !/\d/.test(fut.textContent), '伸びしろは押すと説明、星で出す');
  }
  // 進路は高3だけに出す（2026-11-28）。2026-12-09 からコーチの報告の下。高3の子を開いて確かめ、元の子に戻す
  {
    const back = A.pSel;
    ok((A.w.players[back].grade === 3) === txt().includes('本人の希望'), '進路の行は高3だけ');
    const g3 = Object.values(A.w.players).find((p) => p.grade === 3);
    A.pSel = g3.id; A._pSeen = g3.id; w.YA._ui.render(); ptab('コーチの報告');
    ok(txt().includes('本人の希望') && txt().includes('トップへの近さ'), '高3の進路（希望・トップへの近さ）はコーチの報告に');
    A.pSel = back; A._pSeen = back; w.YA._ui.render(); ptab('コーチの報告');
  }
  // 課題を出す（2026-11-26）：コーチの報告の一番上に手がかり欄。10種類の札 → 中身 → 確かめて出す
  {
    const sp = A.w.players[A.pSel];
    sp.inj = 0; sp.fat = 10; sp.kd = null; sp.kEnd = null; sp.star = false;
    w.YA._ui.render();
    ptab('コーチの報告');
    const kb = d.querySelector('#main .kadaibox');
    ok(!!kb && ['手がかり', 'コーチの見立て', '本人の言葉', '試合の場面', '？'].every((t) => kb.textContent.includes(t)) && !!btn('課題を出す', kb), '詳しい画面（コーチの報告の一番上）に手がかり欄と「課題を出す」');
    { const mc = d.getElementById('main').cloneNode(true); mc.querySelectorAll('.stars').forEach((x) => x.remove()); ok(!/★|覚醒の鍵|鍵のヒント/.test(mc.textContent), '選手の詳しい画面に★（伸びしろの星を除く）・覚醒の鍵・鍵のヒントの言葉が無い ' + (/.{0,20}★.{0,10}/.exec(mc.textContent) || [''])[0]); }
    btn('課題を出す', kb).click();
    let sh = [...d.querySelectorAll('.sheet')].pop();
    const cards = sh ? [...sh.querySelectorAll('.kcard')] : [];
    ok(cards.length === 10 && cards.every((c) => /\d+〜\d+週/.test(c.textContent)), '課題を出す画面に10種類の札（説明と期間） ' + cards.length);
    const pc = cards.find((b) => !b.disabled && /封印|役割|舞台|競わせる|組ませる|武器/.test(b.textContent));
    pc.click();
    sh = [...d.querySelectorAll('.sheet')].pop();
    const kopts = sh ? [...sh.querySelectorAll('.kopt')] : [];
    ok(kopts.length >= 2, '中身を選べる ' + kopts.length);
    kopts[0].click();
    sh = [...d.querySelectorAll('.sheet')].pop();
    ok(sh && /課題「.+」を出しますか/.test(sh.textContent), '確かめてから出す ' + (sh && sh.textContent.slice(0, 60)));
    btn('課題を出す', sh).click();
    ok(sp.kd && sp.star && errors.length === 0 && !d.querySelector('.sheet'), '課題が出る ' + errors.slice(0, 2).join('|'));
    // 2026-11-27 段5：課題を出したら、本人の顔と一言の短い場面（タップで閉じる）
    {
      const gs = d.querySelector('.fxov.kzs.give');
      ok(!!gs && gs.textContent.includes(sp.name) && /課題を出した/.test(gs.textContent) && /「[^」]+」/.test(gs.textContent) && !!gs.querySelector('img.face'), '課題を出すと本人の顔と一言の場面 ' + (gs && gs.textContent.slice(0, 60)));
      if (gs) gs.click();
      ok(!d.querySelector('.fxov.kzs'), '課題の場面はタップで閉じる');
    }
    ptab('コーチの報告');
    const kb2 = d.querySelector('#main .kadaibox');
    console.log(`  課題の画面：札${cards.length}・中身${kopts.length}・出した課題「${w.YA.kadaiLabel(A.w, sp.kd.t, sp.kd.c)}」・手がかり欄「${kb2 ? kb2.textContent.slice(0, 40) : ''}…」`);
    ok(kb2 && /\d+\/\d+週/.test(kb2.textContent) && !!btn('やめる', kb2) && /課題：/.test(kb2.textContent), '課題中は進み具合（N/M週・様子）と「やめる」');
    // 手がかりの文そのもの（「今の場所が合っているのか、少し気になる子」など）は除いて見る（2026-11-28：乱数でこの文が出ると落ちていた）
    { const kc = kb2.cloneNode(true); kc.querySelectorAll('.kclue').forEach((x) => x.remove()); ok(!/合って|外れ/.test(kc.textContent), '合っているかは画面に出さない'); }
    // 気づきの場面（2026-11-27 段3）：選手の目（練習の紅白戦）・鍵の手は押せず理由が赤い札で出る・正しい手で「見えた。」→ 覚醒の窓。日常の会話は出来事の窓
    {
      const Y = w.YA;
      const W = A.w;
      let nKz = 0;
      const K = (c, m) => { nKz++; ok(c, '気づきの画面：' + m); };
      const kid = Object.values(W.players).find((p) => p.pos !== 'GK' && p.id !== sp.id && !p.kd && !p.awake);
      kid.kd = { t: 'eye', c: null, w0: W.year * 40 + W.week - 8, len: 12, fit: 'yes' }; kid.star = true; W.kzW = null;
      const e = Y.kizukiMake(W, kid, 'prac');
      W.kzNow = [e];
      A.tab = 'home'; A.holdPrompts = false;
      Y._ui.render();
      const box = d.querySelector('.sheet .kzbox');
      K(!!box && !!box.querySelector('svg.kzsvg') && box.querySelectorAll('.kzpin').length >= 3 && box.querySelectorAll('.kzopt:not(.lock)').length === 3 && !!box.querySelector('.kzopt.lock'), '試合のあとの列に場面があると、ホームで選手の目が出る（図・光る3つ・鍵の手）');
      K(/紅白戦/.test(box.textContent) && box.textContent.includes(kid.name) && /時間が止まった/.test(box.textContent) && !!box.querySelector('img.face') && !/undefined|NaN|\{\w\}/.test(box.textContent), '紅白戦・名前・心の声・今の顔の絵が出る');
      K(!box.querySelector('[class*=timer]') && !/秒/.test(box.querySelector('.kzbar').textContent), '時間の制限はない');
      const lockB = box.querySelector('.kzopt.lock');
      lockB.click();
      const lm = box.querySelector('.kzlockmsg');
      K(lm && !lm.hidden && /課題/.test(lm.textContent) && kid.kd && !box.querySelector('.kzres'), '鍵の手は選べず、押すと理由が赤い札で出る ' + (lm && lm.textContent));
      K(!lockB.disabled || !!lockB.dataset.why, '鍵の手のボタンにも理由がある');
      const okKey = box._view.opts.find((o) => o.role === 'ok').key;
      box.querySelector(`.kzopt[data-k="${okKey}"]`).click();
      K(box.querySelector('.kzres h2') && box.querySelector('.kzres h2').textContent === '見えた。' && kid.awake && !kid.kd, '正しい手を選ぶと「見えた。」で覚醒する');
      // 2026-11-27 段5：「見えた。」で画面が一瞬白く光り、気づきの音
      K(!!d.querySelector('.fxflash') && sfxLog.includes('kizuki'), '「見えた。」で画面が白く光る（選手の目）・気づきの音');
      box.querySelector('.kzgo').click();
      // 覚醒は画面いっぱいの演出が先に重なる：覚醒 → 形の名前 → 覚醒の特性 → 本人の一言。1回目のタップで全部出し、2回目で閉じる
      const awk = d.querySelector('.fxov.awk');
      K(!!awk && ['.awk-big', '.awk-form', '.awk-trait', '.awk-say'].every((c) => !!awk.querySelector(c)) && awk.querySelector('.awk-big').textContent === '覚醒' && awk.textContent.includes(kid.aw.form) && awk.textContent.includes(kid.aw.trait) && /「[^」]+」/.test(awk.querySelector('.awk-say').textContent) && sfxLog.includes('awake'), '覚醒は画面いっぱい（覚醒・形・特性・一言）と覚醒の音');
      const order = ['.awk-big', '.awk-form', '.awk-trait', '.awk-say'].map((c) => parseFloat((awk.querySelector(c).style.animationDelay || w.getComputedStyle(awk.querySelector(c)).animationDelay || '0').replace(/[^\d.]/g, '')) || 0);
      K(order.every((x, i) => i === 0 || x >= order[i - 1]), '覚醒の演出は順に出る ' + order.join(','));
      awk.click();
      K(awk.classList.contains('all') && !!d.querySelector('.fxov.awk'), '1回目のタップで全部出る（飛ばせる）');
      awk.click();
      K(!d.querySelector('.fxov.awk'), '2回目のタップで閉じる');
      const aw = d.querySelector('.sheet');
      K(aw && /覚醒/.test(aw.textContent) && aw.textContent.includes(kid.aw.trait), '続けて今の覚醒の窓が出る');
      await clearEvents();
      // 日常の会話
      const kid2 = Object.values(W.players).find((p) => p.pos !== 'GK' && !p.kd && !p.awake && p.id !== kid.id && p.id !== sp.id);
      kid2.kd = { t: 'captain', c: null, w0: W.year * 40 + W.week - 8, len: 12, fit: 'half' }; kid2.star = true; W.kzW = null;
      const e2 = Y.kizukiMake(W, kid2, 'talk');
      W.kzNow = [e2];
      Y._ui.render();
      const ev = d.querySelector('.sheet .evbox');
      const tv = Y.kizukiTalkView(W, e2);
      K(ev && /気づき/.test(ev.textContent) && /日常：(寮|帰り道|ロッカー)で/.test(ev.textContent) && tv.opts.every((o) => ev.textContent.includes(o.text)), '日常の会話は出来事の窓（左に人と台詞・右に3つの言葉）');
      const okT = tv.opts.find((o) => o.role === 'ok').text;
      [...ev.querySelectorAll('button')].find((b) => b.textContent.includes(okT)).click();
      K(/何かが違う/.test(d.querySelector('.sheet').textContent) && kid2.kd && kid2.kd.ng, '合わない課題で正しい言葉 → 何かが違う（手がかり+1）');
      K(!/\+\s*\d/.test(d.querySelector('.sheet').textContent), '気づきの結果の札に「+1」のような数字が出ない');
      await clearEvents();
      // 試合の途中の場面（画面で見る A の試合）：「▶ 再開」で戻る。選んだ中身は試合のあとに反映
      kid2.kd.ng = false; kid2.kd.fit = 'yes'; W.kzW = null;
      const m = { min: 63, minLabel: () => '63', score: { home: 1, away: 1 }, away: { short: '相手' }, home: { onPitch: new Set([kid2.id]), players: { [kid2.id]: {} } } };
      const e3 = Y.kizukiLiveScene(W, m, { pid: kid2.id, min: 63 });
      let picked = null, resumed = false;
      const close = Y._v.modal((c) => Y.kizukiScreen(W, e3, { live: true, onPick: (role) => { picked = role; return Y.kizukiDescribe(W, e3, role); }, onDone: () => { resumed = true; } }));
      const lb = d.querySelector('.sheet .kzbox');
      K(/後半18分/.test(lb.textContent) && /1 - 1/.test(lb.textContent), '試合の途中の場面は、時間と点が出る');
      const k3 = lb._view.opts.find((o) => o.role === 'ok').key;
      lb.querySelector(`.kzopt[data-k="${k3}"]`).click();
      K(picked === 'ok' && kid2.kd && !kid2.awake && /再開/.test(lb.textContent) && /試合のあと/.test(lb.textContent), '試合の途中で選んでも、その場では反映しない（「▶ 再開」・試合のあとに反映）');
      lb.querySelector('.kzgo').click();
      close();
      K(resumed, '「▶ 再開」で試合へ戻る');
      kid.star = false; kid2.kd = null; kid2.star = false; W.kzNow = []; W.forced = [];
      console.log(`  気づきの画面：点検 ${nKz}件`);
      ok(nKz >= 12 && errors.length === 0, '気づきの画面の点検が全部走った ' + nKz + ' ' + errors.slice(0, 2).join('|'));
      A.tab = 'players'; A.pSel = sp.id; A._pSeen = sp.id; A.pOpen = true; A.pTab = 'rep';
      Y._ui.render();
    }
    // 段5 文章と演出の仕上げ（2026-11-27。finish.js）：出来事の結果に数字が出ず口調の一言・大事なお知らせの一言・あきらめの場面・おまかせで演出が出ない
    {
      const Y = w.YA;
      const W = A.w;
      let nF = 0;
      const F = (c, m) => { nF++; ok(c, '仕上げの画面：' + m); };
      // 出来事の結果（節目の会話）：数字の札が無く、本人の口調の一言
      const q = Object.values(W.players).find((p) => p.id !== sp.id && !p.kd && Y.toneOf(p) !== '無口');
      W.events = [{ id: 'ms', pid: q.id, ms: 'debut', week: W.week, year: W.year }]; W.phase = 'event'; W.kzNow = [];
      A.tab = 'home'; A.holdPrompts = false;
      Y._ui.render();
      const ev = d.querySelector('.sheet .evbox');
      F(!!ev && /初めての出場/.test(ev.textContent), '節目の会話の窓が出る');
      const ob = ev ? [...ev.querySelectorAll('button.btn')].find((b) => /肩をたたく/.test(b.textContent)) : null;
      if (ob) ob.click();
      const res = d.querySelector('.sheet .evres');
      const sh1 = d.querySelector('.sheet');
      F(!!res && /「[^」]+」/.test(res.textContent) && !Y.FX_NUM.test(sh1.textContent) && !/自信：高いほど/.test(sh1.textContent), '出来事の結果に「自信 +5」が出ず、本人の口調の一言 ' + (res && res.textContent));
      F(res && !new RegExp('^' + q.name.split(' ')[0] + 'は、' + q.name.split(' ')[0]).test(res.textContent), '結果の文で名前が二重にならない');
      await clearEvents();
      W.phase = 'after';
      // 大事なお知らせの一言は中の記録に残す（2026-12-09 簡素化：お知らせの一覧の窓はなくした。画面には出さない）
      Y.noteTier(W, 1, `${q.num}番 ${q.name} が練習中に怪我。全治6週`, q.id);
      const nn = W.inbox[W.inbox.length - 1];
      F(!!nn.say && /「[^」]+」/.test(nn.say), 'お知らせに一言が付く ' + nn.say);
      F(!d.querySelector('.noticewin') && !d.querySelector('#main .nsay'), 'お知らせの一覧の窓は無い');
      // 課題をあきらめた場面：週の中で積まれ、ホームで本人の顔と一言・あきらめの音
      Y.fxPush(W, { k: 'gaveup', pid: q.id, nm: '封印（ドリブル）', t: '本当は、前で勝負したいんです' });
      Y._ui.render();
      const gs = d.querySelector('.fxov.kzs.gaveup');
      F(!!gs && gs.textContent.includes(q.name) && /課題をあきらめた/.test(gs.textContent) && /打ち明けた言葉/.test(gs.textContent) && sfxLog.includes('giveup'), 'あきらめた場面（顔・一言・打ち明けた言葉）とあきらめの音');
      if (gs) gs.click();
      F(!d.querySelector('.fxov') && !(W.fxQ || []).length, 'あきらめの場面はタップで閉じ、もう出ない');
      // 日常の会話で覚醒：画面が光る
      const fl0 = sfxLog.filter((k) => k === 'kizuki').length;
      const kid3 = Object.values(W.players).find((p) => p.pos !== 'GK' && !p.kd && !p.awake && p.id !== sp.id && p.id !== q.id);
      kid3.kd = { t: 'captain', c: null, w0: W.year * 40 + W.week - 8, len: 12, fit: 'yes' }; kid3.star = true; W.kzW = null;
      const e4 = Y.kizukiMake(W, kid3, 'talk');
      W.kzNow = [e4];
      Y._ui.render();
      const tv4 = Y.kizukiTalkView(W, e4);
      const okT4 = tv4.opts.find((o) => o.role === 'ok').text;
      [...d.querySelectorAll('.sheet .evbox button')].find((b) => b.textContent.includes(okT4)).click();
      F(!!d.querySelector('.fxflash') && sfxLog.filter((k) => k === 'kizuki').length > fl0 && kid3.awake, '日常の会話の「見えた。」でも画面が光る');
      await clearEvents();
      F(!d.querySelector('.fxov') && !d.querySelector('.sheet'), '覚醒の演出と窓を片付けられる');
      kid3.star = false; W.kzNow = []; W.forced = []; W.events = [];
      // おまかせ進行：演出を出さず止まらない（覚醒・あきらめが起きても）
      const a0 = sfxLog.length;
      const ov0 = d.querySelectorAll('.fxov').length;
      const W2 = Y.testStart({ seed: 11, tier: 2 }).w;
      const r2 = Y.simulate(W2, { until: 'year', stopOnImportant: false });
      F(!r2.stopped && d.querySelectorAll('.fxov').length === ov0 && sfxLog.length === a0 && !(W2.fxQ || []).length, 'おまかせ進行では演出も音も出ず、止まらない（年の覚醒 ' + ((W2.awakeN && W2.awakeN.n) || 0) + '人）');
      // 新聞は出るときに紙が広がる（CSS のアニメーション）
      F(/\.np\{[^}]*animation:npOpen/.test(d.querySelector('style').textContent) && /@keyframes npOpen/.test(d.querySelector('style').textContent), '新聞の紙が広がる動き（.np の animation）');
      console.log(`  仕上げの画面：点検 ${nF}件`);
      ok(nF >= 11 && errors.length === 0, '仕上げの画面の点検が全部走った ' + nF + ' ' + errors.slice(0, 2).join('|'));
      A.tab = 'players'; A.pSel = sp.id; A._pSeen = sp.id; A.pOpen = true; A.pTab = 'rep';
      Y._ui.render();
    }
    A.w.saUsed = null;
    w.YA._ui.render();
    // 2026-12-09 簡素化：課題中の子と過ごす働きかけ（12種）の画面はなくした。信頼は課題の進み（毎週）と気づきの場面で動く
    {
      const Y = w.YA, kp = A.w.players[A.pSel];
      ok(!ptab('育成') && !txt().includes('課題中の子と過ごす') && !btn('ご飯に連れて行く'), '課題中の子と過ごす欄は無い');
      if (kp.kd) {
        const t0 = (kp.tr = 50);
        Y.kadaiWeek(A.w);
        ok(kp.kd ? Math.abs(kp.tr - (t0 + Y.KADAI_TRUST_WEEK)) < 1e-9 : true, '課題中は信頼が毎週少し上がる ' + kp.tr);
        if (kp.kd) {
          const ev = Y.kizukiMake(A.w, kp, 'talk') || Y.kizukiMake(A.w, kp, 'prac');
          const keep = JSON.stringify(kp), t1 = kp.tr;
          Y.kizukiSettle(A.w, ev, 'bad');
          ok(kp.tr === t1 + Y.KZ_TRUST.bad && Y.KZ_TRUST.bad < 0 && Y.KZ_TRUST.awake > 0 && Y.KZ_TRUST.clue > 0, '気づきの場面で間違えると信頼が下がる（正しい手は上がる） ' + kp.tr);
          Object.assign(kp, JSON.parse(keep)); A.w.kzLog.pop();
        }
      } else ok(false, '課題中の子を開いていない');
      w.YA._ui.render();
    }
  }
  // 絞り込みは選択欄1つ（2026-11-18）。選ぶと一覧が絞られ、件数が選択肢に出る
  {
    btn('‹ 一覧').click();
    const fs = d.querySelector('select[title="絞り込み"]');
    ok(!!fs && fs.options.length === 12 && /GK（\d+）/.test(fs.textContent), '選手の絞り込みは選択欄1つで件数つき');
    const pick = (v) => { fs.value = v; fs.dispatchEvent(new w.Event('change')); };
    pick('GK');
    ok([...d.querySelectorAll('.plist.scroll .pitem')].every((b) => /GK/.test(b.textContent)), 'GKで絞ると GK だけ');
    pick('star');
    ok([...d.querySelectorAll('.plist.scroll .pitem')].length >= 1 && [...d.querySelectorAll('.plist.scroll .pitem')].every((b) => !!b.querySelector('.kchip')), '「課題中」で絞ると課題中の子だけ（課題の名前の札）');
    ok([...fs.options].some((o) => /課題中/.test(o.textContent)) && ![...fs.options].some((o) => /★/.test(o.textContent)), '絞り込みは「★」でなく「課題中」');
    pick('inj');
    pick('all');
    ok(d.querySelectorAll('.plist.scroll .pitem').length === Object.keys(A.w.players).length, '全員に戻る');
    // 名前は詳しい画面の帯に出る（2026-11-18）
    pOpen(A.pSel);
    const sp = A.w.players[A.pSel];
    ok(!!d.querySelector('#main .pname') && d.querySelector('#main .pname').textContent.includes(sp.name), '選手の帯に名前');
    // A・Bの入れ替えは帯の中（2026-11-28 から2行目の右に「比べる」と並ぶ。名前は1行目）
    { const sb = btn('Bに回す') || btn('Aに上げる'); ok(!!sb && !!sb.closest('#main .phead .phead2 .pacts') && !!d.querySelector('#main .phead .phead1 .pname'), '選手の帯：名前は1行目、Bに回すは2行目の操作の所'); }
  }
  btn('Bに回す') || btn('Aに上げる');
  rail('クラブ');
  // 2026-12-09 簡素化：クラブの小タブは 概要・入団・大会 の3つ（群なし）
  const csub = (n) => { const b = [...d.querySelectorAll('#main .tabs button')].find((x) => x.textContent.trim() === n); if (b) b.click(); return !!b; };
  { const ts = [...d.querySelectorAll('#main .tabs button')].map((b) => b.textContent.trim()); ok(ts.join('・') === '概要・入団・大会' && !d.querySelector('#main .tabs button.grp'), 'クラブの小タブは3つ（概要・入団・大会） ' + ts.join('・')); }
  csub('概要');
  ok(txt().includes('トップチーム') && /第\d+節 \d+位/.test(txt()) && txt().includes('生え抜き') && /トップの\d+番手/.test(txt()), 'クラブの概要にトップチームの様子（順位・生え抜き・ユースの上位との差）');
  { const tr = [...d.querySelectorAll('#main .topreq')].map((e) => e.textContent); ok(tr.length >= 1 && tr.length <= 2 && /^監督 /.test(tr[0]), '監督の注文はトップの様子の中に1〜2行 ' + tr.join('|')); }
  ok(txt().includes('信頼度') && txt().includes('評判') && txt().includes('今年の目標') && txt().includes('評価の履歴') && txt().includes('強化部長') && !txt().includes('undefined'), 'クラブの概要（順位・信頼度・目標と評価）');
  // なくしたもの：スタッフの雇用・施設への投資・育成基金・雰囲気への働きかけ・予算の数字・方針と計画
  ok(!btn('チーム全員で話す') && !txt().includes('チームの雰囲気') && !btn('採用') && !txt().includes('スタッフ候補') && !txt().includes('今年の予算') && !txt().includes('育成基金') && !txt().includes('施設レベル') && !d.querySelector('#main .fundcard') && !d.querySelector('#main input[type=range]') && !/\d万円/.test(txt()) && !txt().includes('指導の方針') && !txt().includes('中長期の計画'), 'クラブの概要に、スタッフ・施設・基金・雰囲気の操作と予算の数字が無い');
  {
    const pol = w.YA.policyOf(A.w);
    ok(Object.values(pol).every((v) => v === null) && !w.YA.GUIDE['club:over'].ops.join('').includes('方針'), '方針は選ばなければ中立（null）・ガイドに方針が無い');
  }
  // 前の小タブの名前で来ても開ける（ほかの画面のボタン・前の版のセーブ）
  for (const [o, n] of [['money', 'over'], ['staff', 'over'], ['top', 'over'], ['scout', 'intake'], ['int', 'intake'], ['sel', 'intake'], ['table', 'comp'], ['sched', 'comp']]) { A.ct = o; w.YA._ui.render(); ok(A.ct === n && errors.length === 0, '前の小タブ ' + o + ' は ' + n + ' で開く'); }
  // スタッフと基金は自動：年度はじめに腕が動き、辞めても知らせない・基金は週のはじめに使われる
  {
    const Y = w.YA;
    const w2 = Y.newWorld(31);
    const ab0 = w2.club.staff.map((x) => x.ab).join(',');
    Y.staffAuto(w2);
    ok(w2.club.staff.map((x) => x.ab).join(',') === ab0, '1年目（評価がまだ無い）はスタッフの腕を動かさない');
    w2.club.eval.push({ year: 1, letter: 'S', goals: [], rank: 1 }); w2.club.rep = 95; w2.club.total = 9000;
    const sum = () => w2.club.staff.reduce((t, x) => t + x.ab, 0);
    const s0 = sum(); for (let y = 2; y < 8; y++) { w2.year = y; Y.staffAuto(w2); }
    const up = sum();
    ok(up > s0 && w2.club.staff.every((x) => x.salary === Y.salaryOf(x.ab)), '評判と評価が高いと、スタッフの腕が年ごとに少しずつ上がる ' + s0 + '→' + up);
    w2.club.eval.push({ year: 8, letter: 'D', goals: [], rank: 12 }); w2.club.rep = 5;
    for (let y = 8; y < 20; y++) { w2.year = y; Y.staffAuto(w2); }
    ok(sum() < up, '評判と評価が落ちると下がりもする ' + up + '→' + sum());
    const n0 = (w2.inbox || []).length;
    Y.staffLeave(w2, w2.club.staff[0], '試し');
    ok(w2.club.staff.length === 7 && (w2.inbox || []).length === n0, 'スタッフが入れ替わっても知らせを出さない');
    w2.fund = 5000; Y.intakeAuto(w2);
    ok(w2.fund < 5000, '育成基金は画面に出さず、週のはじめに自動で使う ' + w2.fund);
  }
  // 入団：報告を1つの画面に。内部昇格・スカウト・セレクションを切り替える
  csub('入団');
  await sleep(10);
  ok(txt().includes('来年の高1') && ['内部昇格', 'スカウト', 'セレクション'].every((n) => [...d.querySelectorAll('#main .seasongrid button')].some((b) => b.textContent.includes(n))) && txt().includes('ポジション別の人数'), '入団の画面（3つの報告の切り替えとポジション別の人数）');
  ok(!txt().includes('スカウトに出る') && !txt().includes('スカウト経費') && !btn('セレクションを実施する') && !/\d万円/.test(txt()), '入団の画面に、出かける操作・テストを組む操作・お金の数字が無い');
  // 見出しと注記が横に並んで1文字ずつ縦に崩れない（2026-11-21 品質）
  { const tall = [...d.querySelectorAll('#main .sub, #main b')].filter((e) => /^(見えている度合い|ポジション別の人数)/.test(e.textContent) && e.getBoundingClientRect().height > 30); ok(!tall.length, '入団の見出しが縦に崩れない ' + tall.map((e) => e.textContent.slice(0, 10)).join('/')); }
  // 年3回の報告：11月 内部昇格・11月まで スカウト（返事は12月）・1月 セレクション。期限まで選ばなければ担当が決める
  {
    const Y = w.YA;
    const keepW = A.w;
    const wi = Y.newWorld(77);
    const held = (k) => wi.scouting.cands.filter((c) => c.kind === k && (c.status === 'signed' || c.status === 'offered')).length;
    wi.week = 5;
    ok(Y.intakeDue(wi) === null, '選ぶ時期でなければ YA.intakeDue は null');
    Y.intakeAuto(wi);
    ok(wi.scouting.cands.some((c) => c.kind === 'scout') && !(wi.forced || []).some((e) => e.id === 'meet'), '週のはじめに担当のスカウトが自動で回る');
    const n1 = wi.scouting.cands.length; Y.intakeAuto(wi);
    ok(wi.scouting.cands.length === n1, '同じ週に2度は回らない');
    wi.week = 25; Y.openInternal(wi, true);
    const due = Y.intakeDue(wi);
    ok(due && due.tab === 'club' && due.sub === 'intake' && /内部昇格とスカウトの報告/.test(due.text) && due.kinds.join() === 'int,scout', '11月は内部昇格とスカウトの報告を選べる ' + (due && due.text));
    A.w = wi; A.tab = 'club'; A.ct = due.sub; A.it = null; w.YA._ui.render();
    ok(A.it === 'int' && txt().includes('内部昇格の報告') && !!btn('昇格させる') && !!d.querySelector('#main .ctabs .subdot'), '入団を開くと、いま選べる報告（内部昇格）が出て、小タブに赤い点');
    btn('昇格させる').click();
    ok(held('int') === 1 && /スカウトの報告/.test(Y.intakeDue(wi).text) && !/内部昇格/.test(Y.intakeDue(wi).text), '1人選ぶと、その報告は知らせから外れる');
    [...d.querySelectorAll('#main .seasongrid button')].find((b) => b.textContent.includes('スカウト')).click();
    ok(txt().includes('スカウトの報告') && !!btn('声をかける') && txt().includes('見えている度合い') && !btn('見に行く'), 'スカウトの報告から声をかける子を選ぶ（見に行く操作は無い）');
    for (let i = 0; i < 3; i++) { const b = btn('声をかける'); if (b) b.click(); }
    ok(held('scout') === 3 && !(wi.forced || []).some((e) => e.id === 'meet') && !(wi.events || []).some((e) => e.id === 'meet'), '声をかけるのは3人まで・家族に会って口説く場面は出ない ' + held('scout'));
    { const b = [...d.querySelectorAll('#main button')].find((x) => x.textContent === '声をかける'); if (b) { b.click(); ok(held('scout') === 3, '4人目には声をかけられない'); } }
    // 返事は自動：評判と担当の腕で決まる
    const off = wi.scouting.cands.filter((c) => c.status === 'offered');
    wi.week = 28; Y.resolveOffers(wi);
    ok(off.every((c) => (c.status === 'signed' || c.status === 'declined') && [1, 0.3, -0.3].includes(c.pitchFit) && !c.pitch), '12月に返事が自動で届く（口説き方は選ばない）');
    { const c = off[0]; const lo = Object.assign({}, wi, { club: Object.assign({}, wi.club, { rep: 5, staff: wi.club.staff.map((x) => (x.role === 'スカウト' ? Object.assign({}, x, { ab: 4 }) : x)) }) }); const hi = Object.assign({}, wi, { club: Object.assign({}, wi.club, { rep: 95, staff: wi.club.staff.map((x) => (x.role === 'スカウト' ? Object.assign({}, x, { ab: 18 }) : x)) }) });
      let nl = 0, nh = 0; for (let i = 0; i < 200; i++) { const cc = { id: 'cx' + i }; if (Y.autoPitchFit(lo, cc) === 1) nl++; if (Y.autoPitchFit(hi, cc) === 1) nh++; }
      ok(nh > nl * 2 && Y.autoPitchFit(wi, c) === Y.autoPitchFit(wi, c), '評判と担当の腕が高いほど来てくれやすい（選手ごとの乱数で、毎回同じ） ' + nl + '/' + nh); }
    // セレクション：テストは担当が組む
    wi.week = 31; Y.openSelection(wi);
    ok(wi.scouting.testsDone && /セレクションの報告/.test(Y.intakeDue(wi).text), '1月はセレクションの報告（テストは担当が組む）');
    A.it = null; w.YA._ui.render();
    ok(A.it === 'sel' && !!btn('合格にする') && !btn('セレクションを実施する'), 'セレクションの報告から合格にする子を選ぶ');
    for (let i = 0; i < 4; i++) { const b = btn('合格にする'); if (b) b.click(); }
    ok(held('sel') <= 3 && held('sel') >= 1, '合格は3人まで ' + held('sel'));
    // 期限まで1人も選ばなければ、担当が決める
    const wj = Y.newWorld(78);
    wj.week = 8; Y.intakeAuto(wj);
    wj.week = 25; Y.openInternal(wj, true);
    const heldJ = (k) => wj.scouting.cands.filter((c) => c.kind === k && (c.status === 'signed' || c.status === 'offered')).length;
    wj.week = 26; Y.intakeAuto(wj);
    ok(heldJ('int') === 0 && heldJ('scout') === 0, '期限の前の週は、担当は決めない');
    wj.week = 27; Y.intakeAuto(wj);
    ok(heldJ('int') === 5 && heldJ('scout') >= 1 && Y.intakeDue(wj) === null, '期限の週まで選ばなければ、担当が内部昇格とスカウトを決める ' + heldJ('int') + '/' + heldJ('scout'));
    wj.week = 31; Y.openSelection(wj); wj.week = 34; Y.intakeAuto(wj);
    ok(heldJ('sel') >= 1 && heldJ('sel') <= 3, '期限の週まで選ばなければ、担当がセレクションの合格を決める ' + heldJ('sel'));
    ok(errors.length === 0, '入団の報告で例外なし: ' + errors.slice(0, 2).join('|'));
    A.w = keepW; A.tab = 'club'; A.ct = 'intake'; A.it = 'sel'; w.YA._ui.render();
  }
  csub('大会');
  await sleep(10);
  ok(txt().includes('U-18 全国リーグ') || txt().includes('U-18 地域リーグ') || txt().includes('県リーグ'), '大会：順位表');
  ok(/今年の日程（いま\d+月第\d+週）/.test(txt()) && txt().includes('セレクション') && txt().includes('卒業式') && [...d.querySelectorAll('#main .chip')].some((c) => c.textContent === '今'), '今年の日程は表で、今週の行に印（2026-11-16）');
  ok(txt().includes('次の試合') && txt().includes('Aチームの結果') && txt().includes('Bチームの結果'), '大会：日程と結果も同じ画面');
  // ポジション別の人数：足りない位置は「不足」の札、字は11px以上
  {
    csub('入団');
    await sleep(10);
    const cells = [...d.querySelectorAll('#main .poscount')];
    ok(cells.length === 15 && cells.every((c) => [...c.children].every((e) => parseFloat(e.style.fontSize) >= 11)), 'ポジション別の人数の字は11px以上 ' + cells.length);
    ok(cells.filter((c) => c.classList.contains('short')).every((c) => c.textContent.includes('不足')), '足りない位置は色だけでなく「不足」');
  }
  rail('ほか');
  // 2026-11-25 ほかは ショップ・設定・遊び方・引退（クラブ史は記録へ、Bチームは試合前へ）
  ok(['ショップ', '設定', '遊び方'].every((n) => !!btn(n, d.querySelector('#main .tabs'))) && !btn('引退', d.querySelector('#main .tabs')) && !btn('クラブ史', d.querySelector('#main .tabs')) && !btn('Bチーム', d.querySelector('#main .tabs')), 'ほかの小タブ3つ（引退は設定の下）');
  btn('設定', d.getElementById('main')).click();
  ok(!btn('卒業生名鑑', d.querySelector('#main .tabs')), 'ほかに卒業生名鑑の重複が無い（系譜にまとめた）');

  // 選手のいない出来事（クラブの要望・スタッフの引き抜き）でも、画面が開いて選べる
  for (const [id, x] of [['club', 0], ['club', 1], ['club', 2], ['poach', 0]]) {
    A.w.phase = 'event';
    A.w.events = [{ id, pid: null, x, week: A.w.week, year: A.w.year }];
    rail('ホーム');
    ok(!!d.querySelector('.sheet') && txt().includes('出来事'), '選手のいない出来事の画面が開く ' + id + x);
    const o1 = [...d.querySelectorAll('.sheet button.btn')][0];
    o1.click();
    await sleep(10);
    ok(!!btn('閉じる', d.querySelector('.sheet')), '選んだあとの画面 ' + id + x);
    btn('閉じる', d.querySelector('.sheet')).click();
    ok(A.w.phase === 'match' || A.w.phase === 'after', '片付けたら先へ進める ' + id + x);
  }
  // 選手の出来事：説明と接し方が出て、選んだあとの画面に「null」などが出ない
  {
    const pid = A.w.lineupA[5].pid;
    for (const id of ['rival', 'hot', 'unrest', 'senpai', 'homesick', 'lowconf']) {
      A.w.phase = 'event';
      A.w.events = [{ id, pid, week: A.w.week, year: A.w.year }];
      rail('ホーム');
      const sh = d.querySelector('.sheet');
      ok(!!sh && sh.textContent.includes(w.YA.EVENT_ABOUT[id]) && /寄り添う|厳しく|背中を押す|任せる/.test(sh.textContent), '出来事に説明と接し方が出る ' + id);
      [...sh.querySelectorAll('button.btn')][0].click();
      await sleep(10);
      ok(!/null|undefined|NaN/.test(d.querySelector('.sheet').textContent), '出来事の結果に null などが出ない ' + id);
      btn('閉じる', d.querySelector('.sheet')).click();
    }
  }
  A.w.phase = 'plan';
  rail('ホーム');

  // 1週目：練習を確定 → 出来事 → 試合
  rail('ホーム');
  btn('この週で行く').click();
  await sleep(20);
  await clearEvents();
  ok(A.w.phase === 'match', '出来事のあとは試合 ' + A.w.phase);
  ok(txt().includes('試合へ'), '試合へのボタン');
  btn('試合へ（').click();
  ok(txt().includes('キックオフ') && txt().includes('vs') && txt().includes('結果まで'), '今週の試合の前の画面');
  // 簡素化（2026-12-09）：試合前は小タブなしの1画面。残すのは 先発の入れ替え（おまかせ編成）・布陣・戦い方の型1つ。
  // キッカー・PK 戦の順番・キャプテン・展開ごとの指示・相手の小タブ・A／B の切り替えはなくした（自動）
  { const names = [...d.querySelectorAll('#main .tabs button')].map((b) => b.textContent.trim()); ok(names.length === 0 && !d.querySelector('#main .pre .tabs'), '試合前に小タブが無い ' + names.join('/')); }
  ok(!btn('フリー対戦') && !btn('今週の試合へ戻る') && !txt().includes('フリー対戦'), '試合前にフリー対戦が無い');
  ok(!btn('Aチーム') && !btn('Bチーム') && !d.querySelector('#main .abtog') && !!btn('キックオフ') && !!btn('結果まで'), '試合前に A／B の切り替えが無く、キックオフ・結果まで');
  ok(txt().includes('ベンチ（9人）') && txt().includes('戦い方の型') && !!btn('おまかせ編成') && !!btn('布陣：') && !!d.querySelector('#main .board'), '試合前の1画面に ピッチ・布陣とおまかせ編成・戦い方の型・ベンチ');
  ok(['展開ごとの指示', 'セットプレーのキッカー', 'PK戦の順番', 'キャプテン', '相手の分析', 'Bチームの指揮'].every((x) => !txt().includes(x)) && d.querySelectorAll('#main select').length === 0, '試合前にキッカー・PK 戦の順番・キャプテン・展開ごとの指示・相手の分析が無い');
  { // 並び順：上から キックオフ → 相手 → ピッチ → 布陣とおまかせ編成 → 戦い方の型 → ベンチ → 控え外
    const pos = (el) => (el ? [...d.querySelectorAll('#main *')].indexOf(el) : -1);
    const seq = [btn('キックオフ'), d.querySelector('#main .board'), btn('おまかせ編成'), d.querySelector('#main .tacrow'), d.querySelector('#main .sqgrid')].map(pos);
    ok(seq.every((v, i) => v >= 0 && (i === 0 || v > seq[i - 1])) && !!d.querySelector('#main .pre-top .opp') && d.querySelector('#main .pre-top .opp').textContent.includes('vs'), '試合前の並び：キックオフ・相手 → ピッチ → 布陣とおまかせ編成 → 戦い方の型 → ベンチ ' + seq.join(','));
  }
  ok(!d.querySelector('#main input[type=range]') && ![...d.querySelectorAll('#main .h, .sheet .h')].some((e) => /攻める方向|クロスの種類/.test(e.textContent)) && ![...d.querySelectorAll('#main button')].some((b) => /^型/.test(b.textContent.trim()) || b.textContent.trim() === '役割'),'戦術につまみ・攻める方向・クロス・型の保存・役割の表示が無い');
  { // 前の保存に展開ごとの指示・キッカー・PK 戦の順番・B チームの指揮が残っていても、読み込みの片付けで消えて効かない
    const Y = w.YA, W = A.w;
    const ids = W.lineupA.map((s) => s.pid);
    const tac0 = W.tactic;
    W.cond = { lose: 'ハイプレス', win: '堅守' }; W.tactic = Object.assign(Y.plainTactic(W.tactic), { fk: ids[5], ck: ids[6], pk: ids[7] }); W.pkOrder = ids.slice(1, 6); W.bCtl = { form: '4-4-2', tactic: 'カウンター', policy: 'manual', formKept: '4-4-2' }; W.simpV = 0;
    w.YA._ui.render();
    const t0 = Y.teamFromWorld(W, 'A');
    ok(!W.cond.lose && !W.cond.win && !(t0._cond && (t0._cond.lose || t0._cond.win)), '古い保存の展開ごとの指示は効かない（中立）');
    ok(W.tactic.fk == null && W.tactic.ck == null && W.tactic.pk == null && t0.tactic.fk == null && W.pkOrder.length === 0 && Y.pkBonus(W) === 0, '古い保存のキッカーと PK 戦の順番は消える（自動）');
    ok(!W.bCtl && Y.teamFromWorld(W, 'B').tactic.type === t0.tactic.type && W.simpV === 1, '古い保存の B チームの指揮は消える（B は自動・戦い方は A と同じ）');
    // キャプテンは自動：試合のチームを作るたびに先発から決まる。課題「主将を任せる」の子が先発にいればその子
    W.captain = null; W.vice = null;
    const t1 = Y.teamFromWorld(W, 'A');
    const capP = Object.values(t1.players).filter((p) => p.isCap);
    ok(!!W.captain && !!W.vice && W.captain !== W.vice && ids.includes(W.captain) && capP.length === 1 && capP[0].id === W.captain, 'キャプテンは先発から自動で決まり、試合のチームに印が付く');
    const best = ids.map((id) => W.players[id]).sort((a, b) => Y.capScore(b) - Y.capScore(a))[0];
    ok(Y.capScore(W.players[W.captain]) === Y.capScore(best), 'キャプテンはまとめる力のいちばん高い先発');
    const kid = W.players[ids.find((id) => id !== W.captain && !W.players[id].kd)];
    if (kid) { const c0 = kid.conf, o0 = W.players[W.captain].conf; kid.kd = { t: 'captain', c: null, w0: W.year * 40 + W.week, len: 12, fit: 'half' }; const oldCap = W.captain; Y.teamFromWorld(W, 'A'); ok(W.captain === kid.id && kid.conf === c0 && W.players[oldCap].conf === o0, '課題「主将を任せる」の子が先発にいればキャプテン（替わっても自信は動かない）'); delete kid.kd; Y.teamFromWorld(W, 'A'); }
    if (!tac0) W.tactic = tac0;
  }
  // 役割は自動：得意な役割がその位置で使えればそれ、なければ位置の既定
  {
    const t0 = w.YA.teamFromWorld(A.w, 'A');
    const bad = t0.lineup.filter((s, i) => { const p = t0.players[s.pid]; const rs = w.YA.rolesAt(s, i); return s.role !== (p.favRole && rs.includes(p.favRole) ? p.favRole : rs[0]) || s.duty !== w.YA.defaultDuty(s.role); });
    ok(bad.length === 0 && A.w.lineupA.every((s, i) => s.role === t0.lineup[i].role), '役割は得意な役割か位置の既定で自動に当たる ' + bad.length);
  }
  // 相手の特徴は上の2行だけ（相手の小タブ・先発の一覧はなくした）
  ok(!d.querySelector('#main .opplist') && !txt().includes('要注意') && d.querySelectorAll('#main .pre-top .opp').length === 1, '相手は上の帯だけ（先発の一覧・要注意の印は無い）');
  // 編成（FM風）：先発・ベンチ・控え外を、タップ→タップで入れ替える
  // おまかせ編成：押すと11人がそろい、適性の合わない先発が減る
  {
    btn('おまかせ編成').click();
    await sleep(10);
    const lu = A.w.lineupA;
    ok(lu.length === 11 && new Set(lu.map((s) => s.pid)).size === 11 && A.w.players[lu[0].pid].pos === 'GK', 'おまかせ編成で11人とGKがそろう');
    const off = lu.filter((s, i) => A.w.players[s.pid].apt[d.defaultView.YA.pos15OfSlot(s, i)] < 14).length;
    ok(off <= 1, 'おまかせ編成では、適性の合わない先発がほとんどいない（Aに本職がいないときだけ） ' + off);
  }
  ok(txt().includes('ベンチ（9人）') && txt().includes('控え外') && d.querySelectorAll('.pitem.sq').length >= 9, '編成の画面');
  {
    const names = () => [...d.querySelectorAll('.pitem.sq')].slice(0, 9).map((b) => b.textContent);
    const n0 = names();
    d.querySelectorAll('.pitem.sq')[0].click();
    d.querySelectorAll('.pitem.sq')[1].click();
    const n1 = names();
    ok(n1[0] === n0[1] && n1[1] === n0[0], 'ベンチどうしを入れ替えられる');
    // ベンチ → 先発（ピッチ）：同じ位置の選手と入れ替わる
    const gs = [...d.querySelectorAll('.board svg g')].filter((g) => g.getAttribute('transform'));
    const lu0 = A.w.lineupA.map((s) => s.pid);
    const bn = A.w.benchA.slice();
    const cands = [...d.querySelectorAll('.pitem.sq')].slice(0, 9);
    const fb = cands.find((b) => !b.textContent.includes('GK'));
    fb.click();
    gs[5].setPointerCapture = () => {};
    gs[5].dispatchEvent(new w.Event('pointerdown', { bubbles: true }));
    gs[5].dispatchEvent(new w.Event('pointerup', { bubbles: true }));
    ok(!A.panelErr, 'ピッチの選手をタップできる');
    const nowL = A.w.lineupA.map((s) => s.pid);
    ok(nowL[5] !== lu0[5] && A.w.benchA.includes(lu0[5]), 'ベンチの選手と先発が入れ替わる');
    ok(nowL.length === 11 && new Set(nowL.concat(A.w.benchA)).size === 20, '入れ替え後も先発11＋ベンチ9で重複なし');
    {
      // 2026-12-09「スタメンと控えが変えにくい」：ピッチの子を先に押すと、入れ替える相手の一覧が出て、選ぶとそのまま入れ替わる
      const tap = (g) => { g.setPointerCapture = () => {}; g.dispatchEvent(new w.Event('pointerdown', { bubbles: true })); g.dispatchEvent(new w.Event('pointerup', { bubbles: true })); };
      const g2 = () => [...d.querySelectorAll('.board svg g')].filter((g) => g.getAttribute('transform'));
      const before = A.w.lineupA.map((s) => s.pid);
      tap(g2()[6]);
      const sh = d.querySelector('.swapsheet');
      const rows = sh ? [...sh.querySelectorAll('.swaprow')] : [];
      const gkSlot = A.w.players[before[6]].pos === 'GK';
      ok(!!sh && rows.length >= 8 && /と入れ替える/.test(sh.textContent) && rows.every((r) => r.textContent.includes('GK') === gkSlot) && rows.some((r) => r.textContent.includes('ベンチ')) && rows.some((r) => r.textContent.includes('控え外')), 'ピッチの子を押すと、入れ替える相手（ベンチと控え外）の一覧が出る ' + rows.length);
      const first = rows.find((r) => r.textContent.includes('ベンチ') && !r.textContent.includes('怪'));
      first.click();
      const after = A.w.lineupA.map((s) => s.pid);
      ok(!d.querySelector('.swapsheet') && after[6] !== before[6] && A.w.benchA.includes(before[6]) && new Set(after.concat(A.w.benchA)).size === 20, '一覧から選ぶと先発と入れ替わり、一覧は閉じる');
      tap(g2()[6]);
      btn('やめる', d.querySelector('.swapsheet')).click();
      ok(!d.querySelector('.swapsheet') && !d.querySelector('.sheet') && !btn('解除'), '「やめる」で一覧が閉じ、選択も外れる');
    }
    // 控え外：ふだんは閉じている（2026-11-28 スクロールを減らす）。「見る」で開いて、選んで入れ替える
    ok(d.querySelectorAll('.pitem.sq').length === 9 && !!btn('見る ▾'), '控え外はふだん閉じている');
    btn('見る ▾').click();
    const res = [...d.querySelectorAll('.pitem.sq')].slice(9);
    ok(res.length >= 10, '控え外の選手が並ぶ ' + res.length);
    // 控え外 → ベンチ：Bの選手を入れると、入れ替わった選手はBに回り、Bの並びからも抜ける
    const bpick = [...d.querySelectorAll('.pitem.sq')].slice(0, 9).find((b) => !b.textContent.includes('GK'));
    const rpick = [...d.querySelectorAll('.pitem.sq')].slice(9).find((b) => !b.textContent.includes('GK') && !b.textContent.includes('怪'));
    const inB = (id) => A.w.lineupB.some((s) => s.pid === id) || A.w.benchB.includes(id);
    const benchBefore = A.w.benchA.slice();
    bpick.click();
    rpick.click();
    const outId = benchBefore.find((id) => !A.w.benchA.includes(id));
    const inId = A.w.benchA.find((id) => !benchBefore.includes(id));
    ok(outId && inId, '控え外の選手がベンチに入る');
    if (outId && inId) {
      const pin = A.w.players[inId];
      const pout = A.w.players[outId];
      ok(pin.team === 'A' && pout.team === 'B', '入った選手はA・外れた選手はB');
      ok(!inB(inId) && inB(outId), 'Bの並びも入れ替わる（Bに入ったままの選手が出ない）');
      ok(new Set(A.w.lineupA.map((s) => s.pid).concat(A.w.benchA)).size === 20, '控え外から入れたあとも重複なし');
    }
  }
  ok(txt().includes('浸透') && txt().includes('相性'), '戦術に相性と浸透');
  // 型は1つのボタンから一覧で選ぶ。選ぶと型の既定値（つまみの値は型どおり）
  {
    const tbtn = () => [...d.querySelectorAll('#main .tacrow button')].find((b) => / ▾$/.test(b.textContent));
    tbtn().click();
    btn('カウンター', d.querySelector('.sheet')).click();
    const tc = A.w.tactic;
    ok(tc.type === 'カウンター' && w.YA.KNOBS.every(([k]) => tc[k] === w.YA.TACTICS['カウンター'][k]) && !tc.dir && tbtn().textContent.includes('カウンター'), '型を選ぶと型の既定値になる');
    tbtn().click();
    btn('ポゼッション', d.querySelector('.sheet')).click();
    ok(A.w.tactic.type === 'ポゼッション', '型を戻せる');
  }
  // 布陣は「布陣：」のボタンから一覧で選ぶ。変えたら「元に戻す」で1回戻せる（2026-11-17）
  for (const f of ['4-4-2', '3-5-2', '4-2-3-1', '5-3-2', '4-3-3']) {
    btn('布陣：').click();
    btn(f, d.querySelector('.sheet')).click();
    ok(d.querySelectorAll('.board svg g').length >= 11, '形を変えても11人 ' + f);
  }
  ok(!!btn('元に戻す'), '布陣を変えたあとは「元に戻す」が押せる');
  btn('元に戻す').click();
  ok(!btn('元に戻す'), '元に戻すは1回だけ');
  // 古い保存：つまみ・攻める方向・クロス・選んだ役割が残っていても、例外なく型の既定値と自動の役割に戻る
  {
    const save = JSON.parse(JSON.stringify(A.w));
    A.w.tactic = Object.assign({}, A.w.tactic, { type: 'カスタム', baseType: '堅守', tempo: 0.99, press: 0.01, dir: 1, crossType: 'high' });
    A.w.lineupA[5].role = 'なにか古い役割'; A.w.lineupA[5].duty = 'xx';
    w.YA.tidyTactics(A.w);
    const W = A.w;
    ok(W.tactic.type === '堅守' && W.tactic.tempo === w.YA.TACTICS['堅守'].tempo && !W.tactic.dir && !W.tactic.crossType && W.tactic.fk == null, '古い保存のつまみ・方向・クロスは型の既定値に戻る（キッカーの指定も消える）');
    ok(w.YA.rolesAt(W.lineupA[5], 5).includes(W.lineupA[5].role) && !!w.YA.ROLE_DEF[W.lineupA[5].role], '古い保存の役割も自動に直る');
    ok(errors.length === 0, '古い保存で例外が出ない ' + errors.slice(0, 2).join('|'));
    A.tab = 'match'; A.view = 'pre';
    w.YA._ui.render();
  }

  // 縦画面（2026-12-04 縦だけにした）：布陣ボードは縦長のピッチ（上が相手ゴール）、字は回さない。
  // jsdom には matchMedia が無い（＝横のまま描く）ので、ここだけ縦を装って描き直す
  {
    const mm0 = w.matchMedia;
    w.matchMedia = (q) => ({ matches: /portrait/.test(q), media: q, addListener() {}, removeListener() {} });
    w.YA._ui.render();
    const sv = d.querySelector('.board.tall svg');
    const vb = sv ? sv.getAttribute('viewBox').split(' ').map(Number) : [];
    // 2026-12-07「フォーメーションが大きすぎる」で縦を詰めたので、幅より低い。縦の描き方（上が相手ゴール）かは viewBox の起点で見る
    ok(!!sv && vb[0] === -3 && vb[1] === 0 && vb[3] < 70, '縦画面の布陣ボードは縦の描き方で、高さを詰めてある ' + vb.join(' '));
    const gs = sv ? [...sv.querySelectorAll('g[style*="grab"]')] : [];
    const ty = (g) => +(/translate\(([-\d.]+) ([-\d.]+)\)/.exec(g.getAttribute('transform')) || [0, 0, 0])[2];
    const T = w.YA._ui.newOurs();
    const gi = T.lineup.findIndex((s, i) => w.YA.posOfSlot(s, i) === 'GK');
    const gkNum = gi >= 0 ? String(T.players[T.lineup[gi].pid].num) : '?';
    const gk = gs.find((g) => g.querySelector('text') && g.querySelector('text').textContent === gkNum && ty(g) === Math.max(...gs.map(ty)));
    ok(gs.length === 11 && !!gk && !gs.some((g) => (g.getAttribute('transform') || '').includes('rotate')), '縦のボード：11人・いちばん下が GK（自陣ゴールが下）・選手の札は回さない');
    ok(txt().includes('▲ 攻める方向') && errors.length === 0, '縦のボードに「▲ 攻める方向」・例外なし ' + errors.slice(0, 2).join('|'));
    w.matchMedia = mm0;
    w.YA._ui.render();
  }

  // 試合中
  btn('キックオフ').click();
  await sleep(300);
  ok(!d.querySelector('.stage canvas') && !!d.querySelector('.feed') && !!d.querySelector('.mstat') && !!d.querySelector('.scoreboard'), '試合の画面（図は出さず、実況の流れと数字）');
  ok(txt().includes('止める') && !txt().includes('自動停止') && txt().includes('結果まで'), '止めるボタン・結果まで（自動停止のボタンは無い）');
  ok(A.match.settings.autoStop === false && A.match.settings.stopOnScore === false, '試合は勝手に止まらない（自動停止は切ってある）');
  ok([...d.querySelectorAll('.scoreboard .tn')].every((e) => [...e.textContent].length <= 5) && w.YA.clipName('ノースウィンド学院高校', 5) === 'ノースウ…' && w.YA.clipName('鹿島北', 5) === '鹿島北', '上の帯のチーム名は5字までに切る（「止める」が画面の外に出ない）');
  ok(!!d.querySelector('.feed .fl') && txt().includes('ボール保持'), '実況の流れに開始の1行・右に試合の数字');
  ok(d.querySelectorAll('.mrate .rrow').length === 11 && /^\d+\.\d$/.test(d.querySelector('.mrate .rrow b').textContent), '試合中に選手ごとの採点が11人ぶん出る');
  ok(['パス成功率', 'タックル', 'CK', 'ファウル', 'オフサイド'].every((x) => d.querySelector('.mstat').textContent.includes(x)), '試合中に細かい数（パス・タックル・CK・ファウル・オフサイド）');
  d.querySelector('.mrate .rrow').click();
  ok(!!d.querySelector('.mrate .rdet') && d.querySelector('.mrate .rdet').textContent.includes('成功率'), '採点の行を押すと、その選手の細かい数が開く');
  d.querySelector('.mrate .rrow').click();
  ok(!d.querySelector('.mrate .rdet'), 'もう一度押すと閉じる');
  { const bs = () => d.querySelectorAll('.mrate .rtabs button'); bs()[1].click(); ok(d.querySelectorAll('.mrate .rrow').length === 11 && bs()[1].classList.contains('on'), '採点は相手チームにも切り替えられる'); bs()[0].click(); }
  btn('見どころ').click();
  btn('止める').click();
  let n = 0;
  while (!d.querySelector('.sheet') && n++ < 100) await sleep(50);
  ok(!!d.querySelector('.sheet'), '止めたら操作パネルが開く');
  // 簡素化（2026-12-09）：止めたら 交代・戦い方 の2つだけ。布陣（ボード）・役割・指示・声かけ・キッカーは無い
  { const names = [...d.querySelectorAll('.sheet .tabs button')].map((b) => b.textContent.trim()); ok(names.join('/') === '交代/戦い方', '止めたら交代と戦い方だけ ' + names.join('/')); }
  ok(!d.querySelector('.sheet .board') && !d.querySelector('.sheet svg') && ![...d.querySelectorAll('.sheet button')].some((b) => /^布陣|おまかせ編成|元に戻す/.test(b.textContent.trim())), '止めたパネルに布陣ボードも布陣のボタンも無い');
  { // 「▶ 再開」はスクロールする欄の外（上の帯）にある＝中身が長くても画面の外へ流れない
    const rb = btn('▶ 再開', d.querySelector('.sheet'));
    ok(!!rb && !!rb.closest('.sheet-top') && !rb.closest('.stopbody') && !!d.querySelector('.sheet.stopsheet .sheet-in > .stopbody .pbody') && /\.stopsheet \.sheet-in\{overflow:hidden\}/.test(d.documentElement.innerHTML) && /\.stopsheet \.sheet-in>\.stopbody\{[^}]*overflow-y:auto/.test(d.documentElement.innerHTML), '「▶ 再開」は上の帯に固定で、スクロールするのは小タブの中身だけ');
  }
  for (const k of ['交代', '戦い方']) {
    [...d.querySelectorAll('.sheet .tabs button')].find((b) => b.textContent.trim() === k).click();
    await sleep(10);
    const st = d.querySelector('.sheet').textContent;
    if (k === '戦い方') ok(!d.querySelector('.sheet input[type=range]') && !d.querySelector('.sheet select') && ['セットプレーのキッカー', '攻める方向', 'クロスの種類', '激励', '仕掛けろ', '付かせる', '役割は「'].every((x) => !st.includes(x)) && d.querySelectorAll('.sheet .tacrow button').length === Object.keys(w.YA.TACTICS).length, '止めたときの戦い方は型の切り替えだけ（キッカー・指示・声かけは無い）');
    if (k === '交代') ok(st.includes('下げる選手') && st.includes('入れる選手') && !st.includes('激励'), '止めたときの交代');
  }
  { // 型の切り替えは試合に入る
    btn('戦い方', d.querySelector('.sheet .tabs')).click();
    const cur0 = A.match.home.tactic.type;
    const other = Object.keys(w.YA.TACTICS).find((n) => n !== cur0);
    [...d.querySelectorAll('.sheet .tacrow button')].find((b) => b.textContent.trim().startsWith(other)).click();
    ok(A.match.home.tactic.type === other, '止めて戦い方の型を切り替えられる ' + cur0 + '→' + other);
    [...d.querySelectorAll('.sheet .tacrow button')].find((b) => b.textContent.trim().startsWith(cur0)).click();
  }
  btn('交代', d.querySelector('.sheet .tabs')).click();
  const items = [...d.querySelectorAll('.sheet .pitem')];
  items[10].click();
  items.filter((b) => b.querySelector('.pos.FW'))[3].click();
  const subBtn = btn('交代する'); // 試合の進み具合で交代の画面が出ないことがある（時間任せの試験）ので、あるときだけ押す
  if (subBtn) subBtn.click();
  btn('▶ 再開', d.querySelector('.sheet')).click();
  ok(!d.querySelector('.sheet'), '再開でパネルが閉じる');
  { // 勝手に止まらない：前半終了・失点・残り15分を越えても、操作パネルは開かない（止まるのは「止める」と気づきの場面だけ）
    const m = A.match; let g = 0, stops = 0;
    // 世界は写しを使う：名簿の選手をそのまま使うと、途中の試合の得点・出場時間に混ざり、新聞が作れず時々落ちた
    const m2 = new w.YA.Match({ seed: 4242, home: w.YA.teamFromWorld(JSON.parse(JSON.stringify(A.w)), 'A'), away: w.YA.makeOpponent(w.YA.opponentOf(A.w), 9), settings: Object.assign({}, m.settings) });
    while (!m2.finished && g++ < 5000) { if (m2.step().type === 'stop') stops++; }
    ok(m2.finished && stops === 0, '試合と同じ設定で最後まで回しても、自動では1回も止まらない ' + stops);
  }
  btn('結果まで').click();
  ok(txt().includes('結果まで進めますか'), '結果までは確かめてから進む');
  // 2026-11-21「確認タブ毎回出るの面倒」：やめると試合は止まる前の状態に戻り、「次回から聞かない」を選べる
  {
    btn('やめる', d.querySelector('.sheet')).click();
    ok(!d.querySelector('.sheet'), '結果までの確認は「やめる」で閉じる');
    btn('結果まで').click();
    const cb = d.querySelector('.sheet input[type=checkbox]');
    ok(!!cb && txt().includes('次回から聞かない'), '結果までの確認に「次回から聞かない」');
    cb.checked = true; cb.dispatchEvent(new w.Event('change'));
  }
  btn('結果まで進める').click();
  ok(w.YA._ui.store.get('ask.skipmatch', true) === false, '「次回から聞かない」を選ぶと覚える');
  // 段4（2026-11-27）：A の公式戦のあとは、最初のページがスポーツ新聞の一面。「概要」から先は試合の数字
  {
    const tabs = [...d.querySelectorAll('#main .rtabs2 button')].map((b) => b.textContent.trim());
    const np = d.querySelector('#main .np');
    ok(tabs[0] === '新聞' && !!np && np.textContent.includes(w.YA.PAPER_NAME) && !!np.querySelector('.np-hd') && np.querySelectorAll('.np-rr').length >= 11 && np.querySelectorAll('.np-body p').length >= 3 && !!np.querySelector('.np-face img, .np-noface') && np.querySelectorAll('.np-small').length >= 1, '新聞の画面：試合後の最初のページは新聞の一面（見出し・記事・採点・写真・小さな記事）');
    ok(!/undefined|NaN|null|\[object/.test(np.textContent), '新聞の画面：紙面の文が崩れない');
    const P = A.w.papers[A.w.papers.length - 1];
    ok(np.querySelector('.np-sc b').textContent === `${A.w.results.slice(-1)[0].gf}-${A.w.results.slice(-1)[0].ga}` && P.y === A.w.year && P.wk === A.w.week, '新聞の画面：紙面のスコアが試合の結果と同じ');
    [...d.querySelectorAll('#main .rtabs2 button')].find((b) => b.textContent.trim() === '概要').click();
    ok(!d.querySelector('#main .np') && [...d.querySelectorAll('#main .rtabs2 button')].find((b) => b.classList.contains('on')).textContent.trim() === '概要', '新聞の画面：「概要」で数字のページへ切り替わる');
  }
  { const names = [...d.querySelectorAll('#main .rtabs2 button')].map((b) => b.textContent.trim()); ok(names.join('/') === '新聞/概要' && txt().includes('気づき') && txt().includes('採点') && txt().includes('得点'), '試合後の小タブは 新聞・概要 の2つ ' + names.join('/')); }
  // 気づき：効いた特性は子ごとに1行（同じ子が2行に出ない）。不満などの指摘が先（2026-11-21 品質）
  { const ip = [...d.querySelectorAll('[data-insight-player] b')].map((e) => e.textContent); ok(new Set(ip).size === ip.length && !/回効いた/.test(txt()), '気づきは子ごとに1行 ' + ip.join('/'));
    const all = [...d.querySelectorAll('.insight')], fb = all.findIndex((e) => e.classList.contains('bad')), fp = all.findIndex((e) => e.hasAttribute('data-insight-player')); ok(fb < 0 || fp < 0 || fb < fp, '気づき：大事な指摘が上'); }
  // 簡素化（2026-12-09）：選手ごとの採点は概要の中。「選手」「チームと流れ」のページは無い
  ok(!!d.querySelector('#main .ovpane .plpane') && d.querySelectorAll('#main .plpane .plrows .pitem').length >= 11 && txt().includes('選手ごとの採点') && txt().includes('タックル') && txt().includes('セーブ') && txt().includes('試合の経験'), '試合後の概要に選手ごとの採点と数字・試合の経験');
  ok(!d.querySelector('#main .tfpane') && !d.querySelector('#main svg') && !txt().includes('見どころ') && !txt().includes('攻めた方向'), '試合後に「チームと流れ」の中身（数字の比較・見どころ・実況）は無い');
  { const bs = [...d.querySelectorAll('#main .plpane > .row button')]; bs[1].click(); ok(d.querySelectorAll('#main .plpane .plrows .pitem').length >= 11 && !txt().includes('試合の経験') && [...d.querySelectorAll('#main .rtabs2 button')].find((b) => b.classList.contains('on')).textContent.trim() === '概要', '概要の採点は相手チームにも切り替えられる'); [...d.querySelectorAll('#main .plpane > .row button')][0].click(); }
  { // 新聞が無い試合（A の公式戦でない）は概要だけで、小タブの帯も出さない
    const pm0 = w.YA.paperOfMatch; w.YA.paperOfMatch = () => null; w.YA._ui.render();
    ok(!d.querySelector('#main .rtabs2') && !d.querySelector('#main .np') && !!d.querySelector('#main .ovpane .plpane') && txt().includes('気づき'), '新聞が無い試合のあとは概要だけ（小タブなし）');
    w.YA.paperOfMatch = pm0; w.YA._ui.render();
    [...d.querySelectorAll('#main .rtabs2 button')].find((b) => b.textContent.trim() === '概要').click();
  }
  ok(A.w.phase === 'after' && A.w.rec.w + A.w.rec.d + A.w.rec.l === 1, '試合の結果が名簿の世界に入る');
  // 段4 新聞：載った記事は選手の「経歴」に残り、そこから紙面を開ける。卒業生の経歴のページにも出る
  {
    const Y = w.YA, W = A.w;
    let nNp = 0;
    const N = (c, m) => { nNp++; ok(c, '新聞の画面：' + m); };
    const P = W.papers[W.papers.length - 1];
    A.tab = 'players'; A.pSel = P.main; A._pSeen = P.main; A.pOpen = true; A.pTab = 'hist';
    Y._ui.render();
    const item = d.querySelector('#main .np-item.main');
    N(txt().includes('新聞の記事') && !!item && item.textContent.includes(Y.paperText(W, P).hd), '主役の子の経歴に記事（見出し）が出る');
    btn('紙面を開く', item).click();
    N(!!d.querySelector('.sheet .np') && d.querySelector('.sheet .np-hd').textContent.replace(/\s/g, '') === Y.paperText(W, P).hd.replace(/\s|　/g, ''), '経歴から紙面を開ける');
    btn('閉じる', d.querySelector('.sheet')).click();
    N(!d.querySelector('.sheet'), '紙面の窓を閉じられる');
    const W2 = JSON.parse(JSON.stringify(W));
    const al = Y.alumniEntry(W2, W2.players[P.main]);
    N((al.press || []).some((e) => e.m && e.i === P.id), '卒業するとき記事を持っていく');
    Y.careerPage(W, al);
    const cp = d.querySelector('.sheet');
    N(!!cp && cp.textContent.includes('新聞の記事') && cp.textContent.includes(Y.paperText(W, P).hd), '卒業生の経歴のページで記事を読み返せる');
    [...cp.querySelectorAll('button')].filter((b) => /閉じる/.test(b.textContent)).forEach((b) => b.click());
    while (d.querySelector('.sheet')) d.querySelector('.sheet').remove();
    console.log(`  新聞の画面：点検 ${nNp}件`);
    ok(nNp === 5 && errors.length === 0, '新聞の画面の点検が全部走った ' + errors.slice(0, 2).join('|'));
    A.tab = 'match'; A.pOpen = false;
    Y._ui.render();
  }
  btn('ホームへ（次の週へ）').click();
  ok(txt().includes('次の週へ') && txt().includes('試合が終わりました'), '試合後のホーム');
  // 「次の週へ ▶」1回で次の週の練習まで進む。2026-12-09 簡素化：練習は自動なので月が替わっても続けて進み、「練習やスカウトを見てから進む」は無い
  ok(!!btn('次の週へ ▶') && !btn('練習やスカウトを見てから進む') && w.YA.weekChainable(A.w) && w.YA.weekChainable(Object.assign({}, A.w, { week: 4 })), '「次の週へ ▶」で練習まで進める（月の変わり目も）');
  w.YA.endWeek(A.w); w.YA._ui.render(); // 点検の続きのため、ここだけ週のはじめで止める
  ok(A.w.week === 2 && A.w.phase === 'plan', '次の週へ進む（週のはじめ）');
  {
    // 押したら1回で週のはじめを通り越す（出来事か試合か週の終わりまで）
    const saved = JSON.stringify(A.w);
    A.w.phase = 'after'; A.w.matchDone = true;
    w.YA._ui.render();
    rail('ホーム');
    btn('次の週へ ▶').click();
    ok(A.w.week === 3 && A.w.phase !== 'plan', '「次の週へ ▶」1回で練習まで進む ' + A.w.phase);
    if (d.querySelector('.sheet')) d.querySelector('.sheet').remove();
    A.w = JSON.parse(saved);
    w.YA._ui.render();
  }

  // 試合のない週：1年を最後まで進めて、卒業式と入学
  A.w.week = 40;
  YA_startEnd();
  async function YA_startEnd() {
    rail('ホーム');
    btn('この週で行く').click();
    await sleep(20);
    await clearEvents();
    ok(A.w.phase === 'after', '試合のない週 ' + A.w.phase);
    btn('卒業式へ').click();
    await sleep(20);
    ok(txt().includes('卒業式') && A.w.year === 2 && A.w.week === 1, '卒業式で次の年へ');
    ok(txt().includes('今年の評価'), '卒業式に年末の評価が出る');
    btn('新しい年度へ').click();
    ok(txt().includes('伸ばす力を1つ選んでください'), '指導者の成長の選択');
    btn('教える力').click();
    ok(txt().includes('2年目の始まり'), '次の年の目標の画面');
    btn('この1年を始める').click();
    ok(txt().includes('2年目'), '2年目のホーム');
    // おまかせ進行：1週・1年（結果の画面が出る）
    btn('1週').click();
    await sleep(300);
    ok(txt().includes('おまかせ進行の結果') && !!btn('閉じる', d.querySelector('.sheet')), 'おまかせ進行の結果の画面');
    btn('閉じる', d.querySelector('.sheet')).click();
    await clearEvents();
    rail('ホーム');
    const yb = [...d.querySelectorAll('#main button')].find((b) => b.textContent === '1年');
    A.simStop = false;
    A.w.phase = A.w.phase === 'match' || A.w.phase === 'after' || A.w.phase === 'event' ? A.w.phase : 'plan';
    rail('ホーム');
    [...d.querySelectorAll('#main button')].find((b) => b.textContent === '1年').click();
    await sleep(2500);
    ok(txt().includes('おまかせ進行の結果') && txt().includes('年末の評価'), '1年おまかせの結果の画面');
    btn('閉じる', d.querySelector('.sheet')).click();
    ok(A.w.year >= 3, '1年おまかせで年度が進む ' + A.w.year);
    // 設定：セーブ枠・書き出し・復元・効果音
    rail('ほか');
    btn('設定', d.getElementById('main')).click();
    // 2026-12-09「他画面をシンプルに」：設定は小タブなしの1画面。お知らせの重さ・名前の書き換え・書き出しと復元は無い
    ok(!d.querySelector('.settabs') && ['文字の大きさ', '効果音', 'BGM', 'セーブ枠', '最初からやり直す', '引退する'].every((x) => txt().includes(x)) && !btn('書き出す') && !btn('復元する') && !txt().includes('お知らせの重さ') && !txt().includes('名前の書き換え') && !btn('読み返す'), '設定は1画面（文字の大きさ・効果音・BGM・セーブ枠・やり直す・引退）');
    {
      const ab = d.querySelector('[data-ask="skipmatch"]');
      ok(!!ab && ab.textContent === '出さない', '設定に「結果まで」の確認（聞かないにしたものだけ出る）');
      ab.click();
      ok(w.YA._ui.store.get('ask.skipmatch', true) === true && !d.querySelector('[data-ask="skipmatch"]'), '設定で「結果まで」の確認を出すに戻せる（戻すと行は消える）');
    }
    ok(txt().includes('点検用：新しい世界でシミュレーション') && !!btn('実行') && !!btn('10年'), '点検用シミュレーションの設定');
    const before = JSON.stringify(A.w.year) + A.w.clubName;
    btn('実行').click();
    for (let i = 0; i < 400 && !txt().includes('平均：順位'); i++) await sleep(100);
    ok(txt().includes('平均：順位') && txt().includes('想定') && txt().includes('評価の内訳'), '点検用シミュレーションの結果の表');
    btn('閉じる', d.querySelector('.sheet')).click();
    ok(JSON.stringify(A.w.year) + A.w.clubName === before, '点検用はいまの遊びに影響しない');
    rail('記録');
    ltab('名鑑');
    ok(d.querySelectorAll('#main .pitem').length >= 12, '卒業生が名鑑に並ぶ');
    // 段2：設定の文字の大きさ
    rail('ほか');
    btn('設定', d.getElementById('main')).click();
    ok(txt().includes('文字の大きさ'), '設定に文字の大きさ');
    btn('大', d.getElementById('main')).click();
    ok(d.getElementById('app').style.zoom !== '', '文字の大きさが変わる');
    btn('標準', d.getElementById('main')).click();
    rail('試合');
    ok(!d.querySelector('#main .abtog') && !btn('Bチーム') && !txt().includes('Bチームの指揮') && !txt().includes('起用方針') && !A.w.bCtl, 'Bチームの指揮は無い（B は先発も戦い方も自動）');
    rail('ほか');
    btn('設定', d.querySelector('#main .tabs')).click();
    ok(txt().includes('引退する') && !txt().includes('リーグ優勝を1回'), '引退は設定の一番下（実績の一覧は記録へ）');
    // 取り返せない操作の確認：確定は動詞の赤いボタン、「やめる」が主ボタン（2026-11-17）
    {
      btn('引退する', d.getElementById('main')).click();
      const sh = d.querySelector('.sheet');
      const yes = sh && [...sh.querySelectorAll('button')].find((b) => b.textContent === '引退する');
      const no = sh && [...sh.querySelectorAll('button')].find((b) => b.textContent === 'やめる');
      ok(!!yes && yes.classList.contains('danger') && !yes.classList.contains('pri') && !!no && no.classList.contains('pri') && ![...sh.querySelectorAll('button')].some((b) => b.textContent === 'はい'), '引退の確認：「引退する」は赤、「やめる」が主ボタン、「はい」は無い');
      if (no) no.click();
      ok(!d.querySelector('.sheet') && !A.w.retired, 'やめるで閉じ、何も起きない');
    }
    // 2段目その1：系譜タブ（決定139）
    {
      rail('記録');
      // 2026-12-09 簡素化：記録の小タブは 卒業生・クラブの歩み・監督 の3つ。便り・ライバル監督・移籍の画面は無い
      { const ts = [...d.querySelectorAll('#main .tabs button')].map((b) => b.textContent.trim()); ok(A.tab === 'lineage' && ts.join('・') === '卒業生・クラブの歩み・監督' && !d.querySelector('#main .tabs button.grp') && txt().includes('殿堂'), '記録の小タブは3つ（卒業生・クラブの歩み・監督） ' + ts.join('・')); }
      ok(ltab('クラブの歩み') && txt().includes('年表') && txt().includes('主な記録') && txt().includes('リーグの履歴') && txt().includes('クラブ史') && /実績 \d+\/\d+/.test(txt()) && txt().includes('次の実績') && txt().includes('覚醒の図鑑') && errors.length === 0, 'クラブの歩み＝年表・クラブ史・実績・図鑑を1つに ' + errors.slice(0, 2).join('|'));
      ok(!txt().includes('育成基金'), 'クラブの歩みに育成基金の数字が無い');
      ok(ltab('監督') && txt().includes('監督の経歴') && txt().includes('年ごとの評価') && txt().includes('指導者') && txt().includes('送り出した卒業生') && errors.length === 0, '監督＝経歴（年ごとの評価・送り出した卒業生）');
      ok(!ltab('系譜図') && !d.querySelector('.lin-svg') && ![...d.querySelectorAll('#rail button')].some((b) => b.textContent.includes('系譜')), '系譜図が無く、帯は「記録」');
      ok(!ltab('便り') && !ltab('ライバル') && !ltab('移籍') && !txt().includes('名物のライバル監督') && !txt().includes('クラブ移籍'), '便り・ライバル監督・移籍の画面が無い');
      for (const [o, n] of [['letters', 'alumni'], ['rival', 'career'], ['move', 'career'], ['achdex', 'story'], ['chron', 'story']]) { A.lt = o; w.YA._ui.render(); ok(A.lt === n && errors.length === 0, '前の小タブ ' + o + ' は ' + n + ' で開く'); }
      // 卒業生の窓は読むだけ（追う・連絡する・観に行く操作は無い）
      {
        ltab('卒業生');
        ok(!btn('追っている子', d.getElementById('main')) && !/追う・連絡/.test(txt()), '名鑑の絞り込みに「追っている子」が無い');
        const row = d.querySelector('#main .alrow');
        if (row) {
          row.click();
          const sh = [...d.querySelectorAll('.sheet')].pop();
          ok(!!sh && !!btn('経歴をまとめて見る', sh) && !btn('この子を追う', sh) && !btn('連絡する', sh) && !btn('試合を観に行く', sh) && sh.textContent.includes('その後の年表'), '卒業生の窓は読むだけ（経歴のページへは行ける）');
          btn('経歴をまとめて見る', sh).click();
          const sh2 = [...d.querySelectorAll('.sheet')].pop();
          ok(sh2 !== sh && sh2.textContent.includes('ユース時代') && errors.length === 0, '名鑑から経歴のページが開く');
          for (const x of [...d.querySelectorAll('.sheet')]) x.remove();
        } else console.log('  （卒業生がまだいないので、窓の点検は飛ばす）');
      }
      // 卒業生の成績の表：得点・アシスト・出場とバロンドール。GK は完封（2026-11-15）
      {
        const fa = { pos: 'FW', apps: 60, goals: 20, assists: 9, titles: [], awards: [{ y: 3, name: 'バロンドール 4位' }, { y: 3, name: 'ラ・リーガ アシスト王' }], bdBest: 4, seasons: [{ y: 3, club: 'ロイヤル・マドリード', league: 'ラ・リーガ', apps: 30, goals: 12, assists: 5, bd: 4, titles: [], awards: [] }] };
        const e1 = w.YA.alumniStats(A.w, fa).textContent;
        ok(['出場 60', '得点 20', 'アシスト 9', '世界最優秀選手賞 最高4位', 'アシスト王', 'ロイヤル・マドリード'].every((x) => e1.includes(x)), '卒業生の成績の表（得点・アシスト・バロンドール）');
        const gk = { pos: 'GK', apps: 40, goals: 0, assists: 0, cleans: 14, titles: [], awards: [], seasons: [{ y: 3, club: 'FCバルセロナ', league: 'ラ・リーガ', apps: 30, goals: 0, assists: 0, cleans: 11, titles: [], awards: [] }] };
        const e2 = w.YA.alumniStats(A.w, gk).textContent;
        ok(e2.includes('完封 14') && !e2.includes('得点') && !e2.includes('アシスト'), 'GK の成績は完封で、得点・アシストを出さない');
        // 経歴をまとめたページ（2026-11-15）
        const ca = Object.assign({}, fa, { name: '経歴 試し', year: 2, age: 24, status: 'pro', abroad: true, club: 'ロイヤル・マドリード', league: 'ラ・リーガ', ovr: 17.6, ovr0: 13.5, main: 'ST', star: true, transfers: 1, feeTotal: 52000, valueMax: 90000,
          rHist: [{ y: 1, g: 1, r: 70 }, { y: 2, g: 2, r: 88 }], cs: { apps: 40, goals: 22, assists: 7 }, form: '点取り屋', traits: ['決定力'], note: 'プロ契約',
          moves: [{ y: 4, age: 21, from: '川崎 フロンティエラ', fromLg: 'J1リーグ', to: 'ロイヤル・マドリード', toLg: 'ラ・リーガ', fee: 52000, share: 780, abroad: true }],
          titles: [{ y: 4, name: 'ラ・リーガ優勝' }], mem: [{ y: 1, w: 3, k: 'star', q: 'ここで一番になる' }] });
        ca.seasons = [{ y: 4, age: 21, club: 'ロイヤル・マドリード', league: 'ラ・リーガ', apps: 30, goals: 12, assists: 5, value: 90000, bd: 4, titles: ['ラ・リーガ優勝'], awards: ['バロンドール 4位'] }];
        const before = d.querySelectorAll('.sheet').length;
        w.YA.careerPage(A.w, ca);
        const sheets = d.querySelectorAll('.sheet');
        const e3 = sheets[sheets.length - 1].textContent;
        ok(errors.length === 0 && sheets.length === before + 1, '経歴のページが開く: ' + errors.slice(0, 2).join('|'));
        ok(['ユース時代', '高1 70', 'Aの公式戦 40試合', '覚醒：点取り屋', '年ごとの成績', '市場価値', '9億円', '移籍の歴史', '川崎 フロンティエラ → ロイヤル・マドリード', '5.2億円', '移籍金の合計 5.2億円', 'タイトルと賞', 'ユースでの思い出', 'ここで一番になる', '世界最優秀選手賞 最高4位'].every((x) => e3.includes(x)), '経歴のページに、ユース時代・年ごとの成績・市場価値・移籍金・賞・思い出が出る');
        // 卒業生の紹介文（2026-11-18「概要欄が薄い、もっと文章で」）：経歴のページの上に2段落
        ok(e3.includes('どんな子だったか') && e3.includes('卒業してから') && e3.includes('「点取り屋」に目覚めた') && e3.includes('高1で70だった総合力') && e3.includes('ロイヤル・マドリード（スペイン1部）へ移った'), '経歴のページに、ユース時代とその後の紹介文が出る');
        sheets[sheets.length - 1].remove();
        {
          const sa = Object.assign({}, ca, { route: 'セレクション', joinY: 2, pers: ['寡黙'], bg: 'bropro', capt: true, awY: 3, youthCaps: 2, bond: 5,
            mem: [{ y: 3, k: 'path', c: 'univ', wish: 'abroad' }, { y: 3, k: 'grad', q: '監督に会えてよかった' }] });
          const st = w.YA.alumniStory(A.w, sa);
          ok(['2年目にセレクションを勝ち抜いて入ってきた', 'キャプテン', '性格は寡黙', '兄がプロ', '3年目に「点取り屋」に目覚めた', 'Aの公式戦には40試合に出て、22得点・7アシスト', '海外を望んだが、大学の道を選ばせた', '「監督に会えてよかった」', '絆は深い'].every((x) => st.youth.includes(x)), '紹介文（ユース時代）に、入団・性格・事情・伸び・覚醒・成績・進路・言葉・絆が入る: ' + st.youth);
          ok(['卒業から1年', '通算', '移籍金 5.2億円', 'タイトルは'].every((x) => st.after.includes(x)), '紹介文（その後）に、年数・通算・移籍・タイトルが入る: ' + st.after);
          ok(/^「点取り屋」に目覚めた、.+のST$/.test(w.YA.alumniTagline(sa)),'名鑑のひとこと紹介: ' + w.YA.alumniTagline(sa));
          const bare = w.YA.alumniStory(A.w, { name: '古い 記録', pos: 'DF', main: 'CB', year: 2, ovr: 10, status: 'amateur', club: '社会人', league: '社会人リーグ', traits: [] });
          ok(bare.youth.includes('監督が来たときには、もうチームにいた') && errors.length === 0, '記録の少ない古い卒業生でも紹介文が作れる: ' + bare.youth);
        }
      }
      // やり残し（2026-11-18）は 2026-12-09 の簡素化でなくした：ホームの欄・タブの印・締め切りの週に止める窓は出ない
      {
        const keepW = A.w, keepTab = A.tab;
        const tw = w.YA.newWorld(11);
        tw.introSeen = true;
        // ★の締め切りはなくなったので、11月の内部昇格（27週が締め切り）で見る
        tw.week = 27; tw.phase = 'after'; tw.matchDone = true; tw.events = [];
        const L = w.YA.todoList(tw);
        ok(L.some((x) => x.id === 'int' && x.hard && x.left === 0) && !L.some((x) => x.id === 'star'), '締め切りの週の内部昇格は、締め切りのやり残しになる（★の締め切りはない）');
        A.w = tw; A.tab = 'home'; w.YA._ui.render();
        ok(!d.querySelector('.todo') && !txt().includes('やり残し') && !d.querySelector('#rail .tdot'), '締め切りの週でも、ホームにやり残しの欄・帯の赤い点は出ない');
        const band = d.querySelector('.kband');
        console.log('  ホームの帯：' + (band ? band.textContent : '(なし)'));
        ok(band && band.textContent.includes('課題の5人') && band.textContent.includes('課題を出せる枠があと5つ'), 'ホームに「課題の5人」の帯（空き枠の数）');
        btn('次の週へ').click();
        ok(![...d.querySelectorAll('.sheet')].some((s) => s.textContent.includes('この週で締め切られるもの')) && (tw.week === 28 || tw.phase !== 'after'), '締め切りの週でも「次の週へ」は止めずに進む');
        d.querySelectorAll('.sheet').forEach((s) => s.remove());
        tw.week = 27; tw.phase = 'after';
        ok(w.YA.todoDue(tw).some((x) => x.id === 'int'), '11月の最後の週は、内部昇格が締め切りのやり残しになる');
        tw.week = 12;
        ok(!w.YA.todoDue(tw).length, '締め切りのない週は止めない');
        // 2026-11-25：降格の年は C より上にしない・強化部長の注文は年ごとに変える
        {
          const Y = w.YA;
          const ew = Y.newWorld(77, Y.makeStart({}));
          ew.club.goals.forEach((g) => { if (g.k === 'develop') g.x = -99; if (g.k === 'promise') g.t = 0; });
          ew.leagueEndMove = 1;
          const t0 = ew.club.trust;
          const er = Y.evaluate(ew).rec;
          ok(er.releg && (er.letter === 'C' || er.letter === 'D') && ew.club.trust <= t0 - 8, `降格の年は育成と約束が届いても C 以下・信頼度が大きく下がる（${er.letter}・${Math.round(t0)}→${Math.round(ew.club.trust)}）`);
          ok(Y.directorAsk(ew, er).id === 'up', '降格の次の年は「1年で上のリーグに戻して」');
          ew.leagueEndMove = 0;
          const seen = [];
          for (let i = 0; i < 6; i++) {
            const rec = { letter: 'B', goals: [{ k: 'result', ok: true }, { k: 'develop', ok: true }, { k: 'promise', ok: true }] };
            ew.year = 2 + i;
            const a = Y.directorAsk(ew, rec);
            ok(a.id !== ew.club.dirAsk, `強化部長の注文は前の年と続けて同じにしない（${ew.year}年目：${a.id}）`);
            ew.club.dirAsk = a.id; seen.push(a.id);
          }
          ok(new Set(seen).size >= 3, `目標に届いた年の注文は入れ替わる（${seen.join(',')}）`);
          // 2026-11-26：知らせるだけのものは「必ず止める」から「お知らせ」へ下げる
          const nn = (t) => { Y.noteTier(ew, 1, t); return ew.inbox[ew.inbox.length - 1].tier; };
          ok(nn('9番 山田 太郎の「スルーパス」が、金の特性「針の穴を通すパス」に変わった（効きが1.6倍）') === 2 && nn('3年目が終わりました。12人が卒業し、新しい高1の12人が入団しました') === 2 && nn('リーグ戦が終わりました。最終順位は5位') === 2, '金の特性・年度の終わり・リーグの最終順位は「お知らせ」');
          ok(nn('9番 山田 太郎 が試合で怪我。全治4週') === 1 && nn('リーグ戦が終わりました。最終順位は12位（最下位。来年は一つ下のリーグへ降格）') === 1, '怪我と降格は「必ず止める」のまま');
          // 1週の手応えの物差しは、その週に選べることを数える
          ok(Y.weekActs(ew) >= 1, `その週に選べることを数える（${Y.weekActs(ew)}）`);
          const sr = Y.simulate(ew, { until: 'week', stopOnImportant: false });
          ok(sr.metrics.picksPerWeek >= 1 && sr.metrics.picksPerWeek !== 3, `1週に選べる数は決め打ちの3ではない（${sr.metrics.picksPerWeek}）`);
        }
        // 2026-11-25「やり残しが何も出ない」→ 期限ものの下に今週やれること（灰色の札）
        tw.phase = 'plan'; tw.week = 35;
        const sp = Object.values(tw.players).filter((p) => p.grade === 1 && p.inj <= 0).slice(0, 2);
        sp.forEach((p) => { p.star = true; p.talk = null; });
        const tired = Object.values(tw.players).filter((p) => p.inj <= 0).slice(0, 3);
        tired.forEach((p) => { p.fat = 85; p.rest = null; });
        tw.plan.days[0] = { menu: tw.plan.days[0].menu === '休み' ? '技術' : tw.plan.days[0].menu, int: 'hard' };
        if (!w.YA.MENUS[tw.plan.days[0].menu] || !(w.YA.MENUS[tw.plan.days[0].menu].fat > 0)) tw.plan.days[0].menu = Object.keys(w.YA.MENUS).find((k) => w.YA.MENUS[k].fat > 0);
        for (let k = 35; k < 40 && w.YA.todoList(tw).length; k++) tw.week = k;
        const SL = w.YA.todoSoft(tw).map((x) => x.id);
        ok(!w.YA.todoList(tw).length && !['talkw', 'staract', 'plan', 'talk', 'yplan'].some((k) => SL.includes(k)) && SL.includes('kadai'), '数える元（YA.todoSoft）から、なくした操作（面談・課題中の子と過ごす・練習の見直し・育成計画）が消えている ' + SL.join(','));
        A.w = tw; A.tab = 'home'; w.YA._ui.render();
        ok(!d.querySelector('.todo') && !d.querySelector('.home-mid') && !d.querySelector('#rail .tdot'), 'ホームに今週やれることの欄は無い');
        for (let k = 5; k < 27 && !w.YA.matchOf(tw); k++) tw.week = k;
        tw.phase = 'match';
        w.YA.pickLineup(tw, 'A', tw.formation || '4-3-3');
        const xp = tw.players[tw.lineupA[0].pid];
        xp.fat = 90; xp.inj = 0;
        const XI = w.YA.todoSoft(tw).find((x) => x.id === 'xi');
        ok(!!w.YA.matchOf(tw) && XI && XI.t.includes(xp.name.split(' ')[0]), '試合の週は先発の疲れた子を知らせる');
        A.w = keepW; A.tab = keepTab; w.YA._ui.render();
        ok(errors.length === 0, 'やり残しで例外なし: ' + errors.slice(0, 2).join('|'));
      }
      for (const n of ['クラブの歩み', '監督', '卒業生']) {
        ok(ltab(n), n + 'の小タブがある');
        ok(errors.length === 0, n + 'の画面で例外なし: ' + errors.slice(0, 2).join('|'));
      }
      // 殿堂は名鑑の絞り込み（2026-11-28）
      {
        ltab('名鑑');
        btn('殿堂', d.getElementById('main')).click();
        ok(A.af === 'hall' && /殿堂（正式 \d+人・候補 \d+人）/.test(txt()) && errors.length === 0, '名鑑の絞り込み「殿堂」で殿堂の一覧');
        btn('全員', d.getElementById('main')).click();
        A.lt = 'hall'; w.YA._ui.render();
        ok(A.lt === 'alumni' && A.af === 'hall' && errors.length === 0, '前の小タブ（殿堂）を覚えていても名鑑の殿堂へ');
        A.lt = 'fund'; w.YA._ui.render();
        ok(A.lt === 'story' && errors.length === 0, '前の小タブ（育成基金）を覚えていても開ける');
        A.af = 'all'; ltab('卒業生');
      }
      {
        rail('記録');
        ltab('クラブの歩み');
        ok(![...d.querySelectorAll('#main .card[title]')].some((c) => c.getAttribute('title')), '図鑑の手がかりは title ではなく本文に');
        ok(d.querySelectorAll('#main .chip[data-tip]').length > 0 && !d.querySelector('#main .chip[title]'), '実績の銅銀金の札は押すと名前が出る');
      }
      ltab('クラブの歩み');
      ok(txt().includes('覚醒の図鑑 ') && txt().includes('/80') && txt().includes('？'), '図鑑：80種が並び、未発見は？');
      ok(txt().includes('/72') && txt().includes('銅'), '実績は72個の銅銀金');
      ok(d.querySelectorAll('#main .st-ach .plist > .pitem').length === 24, '実績は銅銀金を1行にまとめて24行（2026-11-16。11-20 に図鑑の40/60/80種を足した）');
      { const g = [...d.querySelectorAll('#main .st-dex div')].find((e) => e.style.display === 'grid'); ok(!!g && g.children.length === 80 && g.style.gridTemplateColumns.includes('repeat(3'), '図鑑は札・80種（2026-11-20。11-28 実績と並べて3列）'); }
      rail('ホーム');
      ok(!txt().includes('系譜図') && !d.querySelector('.lin-svg') && !txt().includes('次の実績'), 'ホームに系譜の小窓も次の実績も無い（2026-11-25 次の実績は記録へ）');
      rail('ほか');
      ok(txt().includes('設定') || txt().includes('実績と引退'), '歯車から設定へ');
    }
    rail('選手');
    pOpen();
    ptab('コーチの報告');
    // 2026-11-28：キャプテンは試合前の「役割の担当」へ移した。選手画面にはポジション変更だけ（押すと窓）
    {
      const fp = Object.values(A.w.players).find((p) => p.pos !== 'GK');
      A.pSel = fp.id; A._pSeen = fp.id; A.pOpen = true; A.pTab = 'rep'; w.YA._ui.render();
      ok(!btn('キャプテンにする') && !btn('副キャプテン') && txt().includes('ポジション'), '選手画面にキャプテンのボタンが無い・ポジションはある');
      btn('変える', d.querySelector('#main .ppos')).click();
      const sh = d.querySelector('.sheet');
      ok(!!sh && /ポジションを変える/.test(sh.textContent) && sh.querySelectorAll('button').length >= 13, 'ポジションを変える窓が開く（13の位置）');
      if (sh) btn('閉じる', sh).click();
    }
    rail('試合');
    ok(txt().includes('キックオフ'), '試合の前の画面');
    // 2026-11-28 フリー対戦はなくした：試合のない週はキックオフ・結果までが押せず、理由がある
    if (A.w.phase !== 'match') { const kb = [...d.querySelectorAll('#main button')].filter((b) => /キックオフ|結果まで/.test(b.textContent)); ok(kb.length === 2 && kb.every((b) => b.disabled && b.dataset.why) && txt().includes('今週の試合はありません') && !txt().includes('フリー対戦'), '試合のない週はキックオフ・結果までが押せない（理由つき）'); }
    ok(errors.length === 0, '例外: ' + errors.slice(0, 3).join(' | '));
    // 金の特性：詳しい画面に金の札と、金までの進み具合が出る
    {
      const gp = Object.values(A.w.players).find((p) => p.pos !== 'GK');
      gp.traits = ['スルーパス', 'ボール奪取'];
      gp.gold = ['スルーパス'];
      gp.trUse = { ボール奪取: 4 };
      A.pSel = gp.id; A.tab = 'players'; w.YA._ui.render();
      ptab('プロフィール');
      ok(!!d.querySelector('.chip.gold') && txt().includes('金 針の穴を通すパス'), '金の特性の札が出る');
      ok(txt().includes('金まで：「ボール奪取」→「ボールハンター」') && txt().includes('4/' + w.YA.GOLD_USES), '金までの進み具合が出る');
    }
    // 先発をBに下げる：代わりに入る子を選ぶ画面が出て、選ぶと入れ替わる
    {
      const sid = A.w.lineupA[4].pid;
      A.pSel = sid; A.tab = 'players'; w.YA._ui.render();
      btn('Bに回す').click();
      const sh = d.querySelector('.sheet');
      ok(!!sh && sh.textContent.includes('先発に入る子を選ぶ'), '先発をBに下げると、代わりを選ぶ画面が出る');
      const first = sh && sh.querySelector('.pitem');
      if (first) first.click();
      ok(A.w.players[sid].team === 'B' && !A.w.lineupA.some((s) => s.pid === sid) && A.w.lineupA.length === 11, '選ぶと先発が入れ替わり、下げた子はBへ');
      ok(A.w.benchA.length === 9 && new Set(A.w.lineupA.map((s) => s.pid).concat(A.w.benchA)).size === 20, '入れ替えのあともAは20人で重ならない');
    }
    // 契約満了の画面：分かりやすく、押せる。更新を断られたときは理由が出る
    {
      d.querySelectorAll('.sheet').forEach((s) => s.remove());
      A.w.pendingContract = { offers: w.YA.moveOffers(A.w) };
      A.tab = 'home';
      w.YA._ui.render();
      await sleep(20);
      ok(txt().includes('3年の契約が終わりました') && txt().includes('で続ける') && txt().includes('ここへ移る') && txt().includes('持っていけます'), '契約満了の画面に、選べる道と何が変わるかが出る');
      const t0 = A.w.club.trust; A.w.club.trust = 10;
      d.querySelectorAll('.sheet').forEach((s) => s.remove());
      w.YA._ui.render();
      await sleep(20);
      ok(txt().includes('クラブが更新を断っています') && txt().includes('30未満'), '更新できないときは理由が出る');
      const mv = btn('ここへ移る');
      if (mv) mv.click();
      await sleep(20);
      ok(!A.w.pendingContract && !txt().includes('3年の契約が終わりました'), '「ここへ移る」を押すと先へ進める');
      A.w.club.trust = Math.max(t0, 50);
    }
    // 押せないボタンには、触れたときに出す理由（data-why）がある
    {
      const noWhy = () => [...d.querySelectorAll('#app button[disabled]')].filter((b) => !b.dataset.why).map((b) => b.textContent.trim().slice(0, 16));
      const bad = [];
      for (const k of ['ホーム', '選手', 'クラブ']) { rail(k); await sleep(10); bad.push(...noWhy()); }
      for (const k of ['予算と施設', 'スタッフ', 'スカウト', 'セレクション', '内部昇格', '概要']) { const bb = btn(k); if (bb) { bb.click(); await sleep(10); bad.push(...noWhy()); } }
      ok(bad.length === 0, '押せないボタンには理由がある: ' + bad.slice(0, 5).join('|'));
      ok(typeof w.YA.toast === 'function', '押せないボタンに触れたら理由を出す仕組みがある');
    }
    // 機能面の画面
    rail('選手');
    await sleep(10);
    const sortSel = d.querySelector('select[title="並び替え"]');
    ok(!!sortSel && sortSel.options.length === 7, '選手一覧に並び替え');
    if (sortSel) { sortSel.value = 'ovr'; sortSel.dispatchEvent(new w.Event('change')); }
    await sleep(10);
    pOpen();
    // 2026-12-09 簡素化：育成の小タブごとなくした（育成計画・癖を直す・面談・働きかけは画面に無い）
    ok(!ptab('育成') && !txt().includes('話す・過ごす') && !txt().includes('今年の育成計画') && !txt().includes('位置の転向練習') && !txt().includes('癖を直す'), '選手の画面に育成の小タブ・育成計画・癖を直すは無い');
    ptab('成績と経歴');
    ok(txt().includes('今季の A') && (txt().includes('最近のこと') || txt().includes('まだ思い出はありません')), '成績と経歴は1つの小タブ');
    ok(!btn('…') && !btn('名前を変える'), '「…」は無い（名前は変えられない）');
    btn('比べる', d.querySelector('#main .phead')).click();
    ok(!!d.querySelector('.sheet') && txt().includes('比べる子を選ぶ'), '比べる画面が開く');
    const sh2 = d.querySelector('.sheet');
    const first2 = sh2 && sh2.querySelector('.pitem');
    if (first2) first2.click();
    ok(txt().includes('総合力') && txt().includes('別の子と比べる'), '2人の比較が出る');
    if (btn('閉じる')) btn('閉じる').click();
    rail('ほか');
    btn('遊び方', d.querySelector('#main .tabs')).click(); ok(!txt().includes('用語集') && !!d.querySelector('#main .howto') && !txt().includes('覚醒の鍵'), '遊び方に用語集は無い');
    // ---------- ガイド（2026-11-19「各操作や画面のガイドを充実させて」） ----------
    {
      const Y = w.YA;
      const app = Y._ui.app;
      // どの画面・小タブにもガイドがある
      const keys = ['home', 'players', 'pre', 'play', 'result', 'club:over', 'club:intake', 'club:comp', 'lineage:alumni', 'lineage:story', 'lineage:career', 'more:howto', 'more:rec', 'more:bteam', 'more:set', 'more:shop'];
      const miss = keys.filter((k) => { const g = Y.GUIDE[k]; return !g || !g.t || !g.what; });
      ok(!miss.length, 'ガイド: 全画面に見出しと説明: ' + miss.join(','));
      ok(Y.guideKey({ tab: 'club', ct: 'intake' }) === 'club:intake' && Y.guideKey({ tab: 'more', mt: 'set' }) === 'more:set' && Y.guideKey({ tab: 'match', view: 'pre' }) === 'pre', 'ガイド: 小タブまで鍵を作る');
      ok(Y.guideOf({ tab: 'lineage', lt: 'rival' }) === Y.GUIDE.lineage, 'ガイド: 個別が無い小タブはタブのガイド');
      // 2026-12-09 簡素化：無くした操作がガイドと遊び方に残っていない
      { const gt = JSON.stringify([Y.GUIDE['club:over'], Y.GUIDE['club:intake'], Y.GUIDE['club:comp'], Y.GUIDE.lineage, Y.GUIDE['lineage:alumni'], Y.GUIDE['lineage:story'], Y.GUIDE['lineage:career']]) + JSON.stringify(Y.HOWTO.filter((x) => ['クラブ運営', '系譜', '進路と卒業'].includes(x[0])));
        const bad = ['出かける', '見に行く', '口説', '雇う', '入れ替える', '予算の配分', '育成基金', '働きかけ', '便り', 'ライバル', '追う', '連絡する', '観に行く'].filter((x) => gt.includes(x));
        ok(!bad.length && !Y.GUIDE['club:scout'] && !Y.GUIDE['club:staff'] && !Y.GUIDE['club:money'], 'ガイド: クラブ・入団・記録の無くした操作の記述が無い ' + bad.join(',')); }
      // 2026-12-09 簡素化：下の帯の「？」は外した。ガイドの中身は ほか → 遊び方 の最後の章「画面ごとのガイド」に残す
      ok(!Y.GUIDE.train && !/練習」タブ|やり残し|面談は1人|育成：話す/.test(JSON.stringify([Y.GUIDE.home, Y.GUIDE.players, Y.HOWTO, Y.INTRO, Y.COACH_TIPS])) && !Y.COACH_TIPS.train, 'ガイド・遊び方・最初の説明に、なくした操作（練習タブ・やり残し・面談）の記述が無い');
      for (const tb of ['ホーム', 'クラブ']) { rail(tb); ok(!d.querySelector('#rail .tiphelp'), 'ガイド: ' + tb + 'の帯に？は無い'); }
      rail('ほか');
      btn('遊び方', d.querySelector('#main .tabs')).click();
      await sleep(5);
      ok(app.tab === 'more' && app.mt === 'howto' && d.querySelector('.howto'), 'ガイド: ほか → 遊び方');
      ok(d.querySelectorAll('.howto .col button').length === Y.HOWTO.length + 1 && Y.HOWTO.length >= 9, 'ガイド: 遊び方の章が並ぶ（最後に画面ごとのガイド）');
      btn(`${Y.HOWTO.length + 1}. 画面ごとのガイド`).click();
      await sleep(5);
      ok(/【ホーム】/.test(d.querySelector('.howto').textContent) && /【選手】/.test(d.querySelector('.howto').textContent) && /チームの重点/.test(d.querySelector('.howto').textContent), 'ガイド: 画面ごとのガイドを遊び方で読める');
      btn('9. ショップ').click();
      await sleep(5);
      ok(/購入を復元/.test(d.querySelector('.howto').textContent), 'ガイド: 遊び方にショップの章');
      ok(errors.length === 0, 'ガイドで例外なし: ' + errors.slice(0, 2).join('|'));
      app.hw = 0;
    }
    rail('ホーム');
    ok(!d.querySelector('#main .nbar') && !txt().includes('留める'), 'ホームにお知らせの一覧は無い');
    ok(errors.length === 0, '機能面の画面で例外なし: ' + errors.slice(0, 2).join('|'));
    // ---------- 課金・保存の画面（2026-11-17 課金の点検） ----------
    {
      const Y = w.YA;
      const posted = [];
      w.YouthApp = { postMessage: (m) => posted.push(JSON.parse(m)) };
      Y.shopPrices = {};
      rail('ほか');
      btn('設定', d.getElementById('main')).click();
      await sleep(10);
      ok(/セーブ枠（いま\d枠・無料は1枠）/.test(txt()), '課金: セーブ枠の見出しは「いまN枠・無料は1枠」');
      ok(/最後に保存できた時刻|まだ保存していません/.test(txt()), '課金: 設定に最後に保存できた時刻');
      for (const b of d.querySelectorAll('button[data-page]')) b.click();
      ok(posted.filter((m) => m.cmd === 'open').map((m) => m.page).join() === 'privacy,terms,support', '設定からプライバシーポリシー・利用規約・サポートを開ける');
      btn('ショップ', d.querySelector('#main .tabs')).click();
      await sleep(10);
      ok(txt().includes('ご褒美の動画'), 'ほか → ショップにご褒美の動画（ホームから移した）');
      const buyBtn = d.querySelector('button[data-pid="youth_remove_ads"]');
      ok(buyBtn && buyBtn.disabled && /ストアに接続中/.test(buyBtn.dataset.why || '') && !/円/.test(buyBtn.textContent), '課金: 価格が取れていない商品は値段を出さず押せない（理由つき）');
      ok(posted.some((m) => m.cmd === 'prices'), '課金: ショップを開いたら価格を取り直す');
      Y.onNative({ ev: 'prices', map: { youth_remove_ads: '¥610', youth_keen_eye: '¥800', youth_save_slot: '¥250', youth_ticket_1: '¥250', youth_ticket_3: '¥610' } });
      const buy2 = d.querySelector('button[data-pid="youth_remove_ads"]');
      ok(buy2 && !buy2.disabled && buy2.textContent === '¥610', '課金: 価格が届いたら買える');
      Y.onNative({ ev: 'ent', v: { slots: 4, tickets: 2, used: 0, spent: [] } });
      const sb = d.querySelector('button[data-pid="youth_save_slot"]');
      ok(sb && sb.disabled && /5枠/.test(sb.dataset.why || ''), '課金: セーブ枠が上限なら押せない（理由つき）');
      // ショップのガイド（2026-11-19）：買い方・商品ごとの「買うと／使う場所」・持っている商品の行き先
      ok(d.querySelector('.shophow') && /Apple の購入画面/.test(d.querySelector('.shophow').textContent), 'ガイド: ショップに買い方');
      ok(d.querySelectorAll('.sguide').length === Y.SHOP.length && [...d.querySelectorAll('.sguide')].every((e) => /^使う場所：./.test(e.textContent)), 'ガイド: 商品ごとに使う場所');
      ok([...d.querySelectorAll('.sgo')].some((b) => b.textContent === '作る場所へ') && [...d.querySelectorAll('.sgo')].some((b) => b.textContent === 'セーブ枠を見る'), 'ガイド: 持っている商品に使う場所へのボタン');
      Y.onNative({ ev: 'purchase', id: 'youth_ticket_1', outcome: 'purchased' });
      ok(/オリジナル選手チケット（1枚）」が届きました。.*オリジナル選手を作る/.test(Y.shopMsg), 'ガイド: 買ったあとに使う場所を知らせる');
      Y.onNative({ ev: 'purchase', id: 'youth_ticket_1', outcome: 'canceled' });
      ok(Y.shopMsg === Y.PURCHASE_MSG.canceled, 'ガイド: 取りやめは元の文のまま');
      // オリジナル選手：3人そろっていたら作れない
      A.w.originals = [{ name: 'あ', pos: 'CM', stars: 3 }, { name: 'い', pos: 'CM', stars: 3 }, { name: 'う', pos: 'CM', stars: 3 }];
      Y._ui.render();
      const ob = btn('オリジナル選手を作る') || [...d.querySelectorAll('button')].find((b) => b.textContent === 'オリジナル選手を作る');
      ok(ob && ob.disabled && /3人まで/.test(ob.dataset.why || ''), '課金: オリジナル選手が3人そろっていたら作るボタンは押せない（理由つき）');
      A.w.originals = [];
      Y._ui.render();
      const ob2 = [...d.querySelectorAll('button')].find((b) => b.textContent === 'オリジナル選手を作る');
      ob2.click();
      d.querySelector('.sheet input[type=text]').value = '迎え 太郎';
      d.querySelector('.sheet input[type=text]').dispatchEvent(new w.Event('input', { bubbles: true }));
      // 数字で作る：能力のスライダー・将来の総合力・特性3つ・覚醒の形
      const sh = d.querySelector('.sheet');
      ok(sh.querySelectorAll('input[data-ab]').length === Y.AB_FIELD.length, '数字で作る: 能力をすべて1つずつ決められる（' + sh.querySelectorAll('input[data-ab]').length + '個）');
      const fin = sh.querySelector('input[data-ab="フィニッシュ"]');
      fin.value = '18'; fin.dispatchEvent(new w.Event('input', { bubbles: true }));
      ok(fin.parentNode.textContent.indexOf('18') >= 0, '数字で作る: 動かした数がその場で出る');
      const fut = sh.querySelector('input[data-fut]');
      ok(fut && fut.max === '200', '数字で作る: 将来の総合力は200まで');
      fut.value = '190'; fut.dispatchEvent(new w.Event('input', { bubbles: true }));
      ok(/190（/.test(sh.textContent), '数字で作る: 将来の数と水準がその場で出る');
      for (let i = 0; i < 3; i++) d.querySelector('.sheet button[data-tr]:not(.on):not([disabled])').click();
      const trFull = d.querySelector('.sheet button[data-tr]:not(.on)');
      ok(d.querySelectorAll('.sheet button[data-tr].on').length === 3 && trFull.disabled && /3つまで/.test(trFull.dataset.why || ''), '数字で作る: 特性は3つまで（4つ目は理由つきで押せない）');
      d.querySelector('.sheet button[data-form]').click();
      ok(d.querySelector('.sheet button[data-form].on') && /特性「/.test(d.querySelector('.sheet').textContent), '数字で作る: 覚醒の形を選ぶと中身が出る');
      posted.length = 0;
      btn('この子を迎える').click();
      await sleep(10);
      ok(A.w.originals.length === 1 && A.w.originals[0].serial === 1 && posted.some((m) => m.cmd === 'useTicket') && posted.findIndex((m) => m.k === Y.slotKey(A.slot || 0)) < posted.findIndex((m) => m.cmd === 'useTicket'), '課金: 予約を保存してからチケットを使う（通し番号つき）');
      ok(Y.ent.tickets === 1 && Y.ent.used === 1, '課金: 使ったチケットを数える');
      const og = A.w.originals[0];
      ok(og.ab && og.ab['フィニッシュ'] === 18 && og.fut === 190 && og.traits.length === 3 && !!og.form, '数字で作る: 決めた能力・将来・特性・覚醒の形が予定に残る');
      // 見抜く目：選手の一覧と概要に将来の総合力の数字
      const eye0 = Y.ent.eye;
      Y.ent.eye = false;
      const tab0 = A.tab; A.tab = 'players'; Y._ui.render();
      ok(!/→\d{2,3}/.test(txt()), '見抜く目: 持っていなければ一覧は星のまま');
      Y.ent.eye = true; A.pOpen = false; Y._ui.render();
      const listHas = /→\d{2,3}/.test(txt());
      pOpen();
      ok(listHas && /将来 \d{2,3}/.test(txt()), '見抜く目: 一覧と帯に将来の総合力が数字で出る');
      Y.ent.eye = eye0; A.tab = tab0; Y._ui.render();
      ok([...d.querySelectorAll('#app button[disabled]')].every((b) => b.dataset.why), '課金: ショップの押せないボタンに理由がある');
      // 控えに戻す確認に、オリジナル選手の扱い
      const bakBtn = btn('控え（年度はじめ）に戻す');
      if (bakBtn) { bakBtn.click(); ok(/予約したオリジナル選手も戻ります/.test(d.querySelector('.sheet').textContent), '課金: 控えに戻す確認に、予約したオリジナル選手の扱い'); btn('やめる', d.querySelector('.sheet')).click(); }
      // 裏に回ったら、まとめ書きを待たずにすぐ保存する
      posted.length = 0;
      Y.saveWorld();
      Object.defineProperty(d, 'hidden', { configurable: true, get: () => true });
      d.dispatchEvent(new w.Event('visibilitychange'));
      ok(posted.some((m) => m.k === Y.slotKey(A.slot || 0)), '課金: 裏に回ったらすぐ保存を書き出す');
      Object.defineProperty(d, 'hidden', { configurable: true, get: () => false });
      posted.length = 0;
      w.dispatchEvent(new w.Event('pagehide'));
      ok(posted.some((m) => m.k === Y.slotKey(A.slot || 0)), '課金: 閉じるとき（pagehide）も保存を書き出す');
      // 保存に失敗し続けたら知らせる
      Y.saveState.warned = false; Y.saveState.nativeFails = 0;
      Y.onNative({ ev: 'saveFail' });
      Y.onNative({ ev: 'saveFail' });
      const toast = d.getElementById('ya-toast');
      ok(toast && /保存できませんでした/.test(toast.textContent), '課金: 保存に続けて失敗したら「保存できませんでした」');
      // ご褒美の動画：読み直しの後に届いた控えも受け取る
      const pl = Object.values(A.w.players)[0];
      pl.fat = 40;
      posted.length = 0;
      Y.onNative({ ev: 'adUnclaimed', list: [{ tag: 555, reward: { k: 'rest' } }] });
      ok(pl.fat === 28 && posted.some((m) => m.cmd === 'adClaimed' && m.tag === 555), '課金: 読み直しの前に見終えた動画の特典が渡り、控えを消す');
      Y.onNative({ ev: 'adDone', tag: 555, result: 'earned', reward: { k: 'rest' } });
      ok(pl.fat === 28, '課金: 同じ動画の特典は二度渡らない');
      // 空き枠で新しく始めたら、前の枠に戻れる
      const slotNow = A.slot || 0;
      if (A.tab !== 'more' || A.mt !== 'set') { A.tab = 'more'; A.mt = 'set'; A.st = 'save'; Y._ui.render(); }
      const empty = [...d.querySelectorAll('#main button')].find((b) => b.textContent === '新しく始める');
      if (empty) {
        empty.click();
        await sleep(10);
        ok(!A.w && !!btn('やめて前の枠'), '課金: 空き枠で始めかけたら「やめて前の枠に戻る」');
        btn('やめて前の枠').click();
        await sleep(10);
        ok(A.w && (A.slot || 0) === slotNow, '課金: 前の枠に戻れる');
      } else ok(false, '課金: 空き枠の「新しく始める」が無い');
      // 読めないセーブは、黙って新しく始めない
      const wsave = A.w;
      A.w = null;
      A.loadErr = { slot: slotNow };
      Y._ui.render();
      ok(txt().includes('セーブを読めませんでした') && !!btn('新しく始める') && txt().includes('控え（年度はじめ）に戻す'), '課金: セーブが読めないときは控えに戻すか新しく始めるかを選ばせる');
      ok([...d.querySelectorAll('#app button[disabled]')].every((b) => b.dataset.why), '課金: 読めないときの画面の押せないボタンに理由がある');
      A.loadErr = null;
      A.w = wsave;
      Y.entSet(null);
      Y.shopPrices = {};
      delete w.YouthApp;
      rail('ホーム');
      ok(errors.length === 0, '課金の画面で例外なし: ' + errors.slice(0, 2).join('|'));
    }
    // 引退のまとめに遺産ポイントが出る
    A.w.retired = { year: A.w.year, week: A.w.week };
    w.YA._ui.render();
    ok(txt().includes('付いてきてくれる教え子') && errors.length === 0, '引退のまとめに、次の人生に付いてくる教え子が出る: ' + errors.slice(0, 2).join('|'));
    // 引退後は行き止まりにしない：名鑑・系譜・セーブ枠へ。新しく始めるは確かめてから
    {
      const wr = A.w;
      btn('新しく始める').click();
      ok(d.querySelector('.sheet') && /新しく始めますか/.test(d.querySelector('.sheet').textContent) && A.w === wr, '引退後の「新しく始める」は確かめてから');
      btn('やめる', d.querySelector('.sheet')).click();
      btn('名鑑・記録を見る').click();
      await sleep(10);
      ok(txt().includes('卒業生') && !!btn('まとめに戻る'), '引退後も名鑑が見られる');
      [...d.querySelectorAll('button')].find((b) => b.textContent.trim() === '記録').click();
      await sleep(10);
      ok(errors.length === 0, '引退後に記録を開いて例外なし: ' + errors.slice(0, 2).join('|'));
      btn('まとめに戻る').click();
      btn('セーブ枠').click();
      ok(d.querySelector('.sheet') && /セーブ枠（いま/.test(d.querySelector('.sheet').textContent), '引退後にセーブ枠を開ける');
      btn('閉じる', d.querySelector('.sheet')).click();
    }
    // 描き直してもスクロールの位置が戻らない（2026-12-14）：縦画面でスクロールする欄ごとに、下げてから描き直す
    {
      const was = { w: A.w, tab: A.tab, view: A.view, pOpen: A.pOpen };
      A.w = w.YA.newWorld(4217, w.YA.makeStart({ name: '高瀬', career: 'grind', club: 2 }));
      const kept = (sel, set) => {
        set(); w.YA._ui.render();
        const a = d.querySelector('#main ' + sel);
        if (a) { a.scrollTop = 120; w.YA._ui.render(); }
        const b = d.querySelector('#main ' + sel);
        ok(!!a && a !== b && b.scrollTop === 120, '描き直してもスクロールが戻らない: ' + sel);
      };
      kept('.home', () => { A.tab = 'home'; A.view = 'pre'; });
      kept('.plist', () => { A.tab = 'players'; A.pOpen = false; });
      d.querySelector('#main .plist').scrollTop = 300;
      d.querySelector('#main .plist .pitem').click();
      A.pOpen = false; w.YA._ui.render();
      ok(d.querySelector('#main .plist').scrollTop === 300, '選手を見て戻ると、一覧は元の位置');
      d.querySelector('#main .plist').scrollTop = 0; w.YA._ui.render();
      ok(d.querySelector('#main .plist').scrollTop === 0, '一覧を上へ戻したあと、前の位置に飛ばない');
      kept('.pre', () => { A.tab = 'match'; A.view = 'pre'; A.w.phase = 'match'; });
      kept('.ngview', () => { A.w = null; });
      A.w = was.w; A.tab = was.tab; A.view = was.view; A.pOpen = was.pOpen; w.YA._ui.render();
    }
    // 見た目の部品「夜のスタジアム」（2026-11-28。uikit.js）：部品の絵が全部あり、左の帯のアイコン・直書きの明るい地の読み替えが効く
    {
      const Y = dom.window.YA;
      const need = ['btn_gold', 'btn_blue', 'btn_navy', 'btn_red', 'btn_gold_on', 'btn_blue_on', 'btn_navy_on', 'btn_red_on', 'card', 'tab_on', 'tab_off', 'ic_home', 'ic_players', 'ic_train', 'ic_match', 'ic_club', 'ic_lineage', 'ic_help', 'ic_more'];
      ok(need.every((k) => /^data:image\/webp;base64,/.test((Y.UIKIT || {})[k] || '')), '部品の絵がそろっている');
      ok(!!d.getElementById('uikit') && /border-image/.test(d.getElementById('uikit').textContent), '部品の CSS が入っている');
      ok(d.querySelectorAll('#rail i.ic').length === 6, '下の帯のアイコンに印の class（2026-12-09 から6つ）');
      const t = d.createElement('div');
      t.setAttribute('style', 'background:#fff8e1;color:#7a5a00');
      const k = d.createElement('span');
      k.className = 'chip';
      k.setAttribute('style', 'background:#fde7c4;color:#8a5a00');
      t.append(k);
      Y.nightify(t);
      ok(t.style.backgroundColor !== 'rgb(255, 248, 225)' && t.style.color !== 'rgb(122, 90, 0)', '直書きの明るい地と暗い字を夜の色に: ' + t.getAttribute('style'));
      ok(k.style.backgroundColor === 'rgb(253, 231, 196)', '札（chip）は明るいまま');
    }
    ok(!realHits.size, '実在の大会・リーグ・賞の名前が画面に出ない ' + [...realHits].slice(0, 5).join(' ｜ '));
    { const S = w.YA.shown, all = w.YA.ABROAD_LEAGUES.map((x) => S(x[1]));
      ok(all.every((x) => /[12]部$/.test(x)) && new Set(all).size === all.length, '海外のリーグはどれも「国名＋部」で重ならない');
      ok(S('高円宮杯U-18 プレミアリーグEAST') === 'U-18 全国リーグ EAST' && S('プレミアリーグ優勝') === 'イングランド1部優勝' && S('オーストリア・ブンデスリーガ') === 'オーストリア1部' && S('バロンドール 4位') === '世界最優秀選手賞 4位' && S('前橋商業高校') === '前橋凛央高校' && S('八王子大付属高校') === '八王子煌陵高校', '名前の置き換え（長い名前が先）'); }
    console.log(fails ? '失敗 ' + fails : '画面の点検: すべて通過');
    process.exit(fails ? 1 : 0);
  }
})();
