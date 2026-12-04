// クラブ運営・スカウト・順位と日程・年度はじめの画面・選手の追加操作・名鑑と記録。
(function () {
  'use strict';
  const YA = (globalThis.YA = globalThis.YA || {});
  const U = () => YA._ui;
  const V = () => YA._v;
  const h = (...a) => U().h(...a);
  const W = () => U().app.w;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const save = () => YA.saveWorld();
  const rerender = () => U().render();

  const meter = (v, color) => h('div', { class: 'bar', style: 'height:9px;width:100%' }, h('i', { style: `width:${clamp(v, 0, 100)}%;background:${color || '#1f6feb'}` }));
  const card = (...k) => h('div', { class: 'card', style: 'padding:9px 11px;margin-bottom:6px' }, ...k);
  const title = (t) => h('div', { class: 'h', style: 'margin-bottom:4px' }, t);

  // ---------- 年度はじめ・契約・指導者の成長（ホームで出す画面）----------
  YA.promptsFor = function () {
    const w = W();
    if (w.pendingContract) return contractModal();
    if (w.pendingCoach) return coachModal();
    if (w.yearIntro) return yearIntroModal();
  };
  function box(inner) {
    return h('div', { class: 'sheet-in', style: 'flex:none;align-self:center;margin:auto;width:min(700px,97%);max-height:96%;padding:12px;gap:7px;overflow:auto' }, ...inner);
  }
  // 契約満了（3年ごと）：何が起きているか・選べる道・それぞれで何が変わるかを、1画面で分かるように
  function contractModal() {
    const w = W();
    const last = w.club.eval[w.club.eval.length - 1];
    const lowTrust = w.club.trust < 30, badEval = !!(last && last.letter === 'D');
    const refuse = lowTrust || badEval;
    const why = [badEval ? '直近の評価がD' : '', lowTrust ? `信頼度が${Math.round(w.club.trust)}（30未満）` : ''].filter(Boolean).join('・');
    const rec = refuse ? 1 : 0; // おすすめ：更新できるなら更新
    V().modal(() => box([
      h('div', { class: 'h', style: 'font-size:17px' }, '3年の契約が終わりました'),
      h('div', { class: 'note', style: 'color:var(--ink)' }, `${w.clubName}との契約が満了しました。直近の評価 ${last ? last.letter : '-'}・クラブからの信頼度 ${Math.round(w.club.trust)}。下のどれか1つを選ぶと、次の年度が始まります。`),
      // 1. 更新
      h('div', { class: 'card', style: 'padding:8px 10px;border:2px solid ' + (refuse ? '#d0d6e2' : '#1f6feb') },
        h('div', { class: 'row' }, h('b', { class: 'grow', style: 'font-size:14px' }, `① ${w.clubName}で続ける（3年）`), !refuse ? h('span', { class: 'chip trait' }, 'おすすめ') : null),
        h('div', { class: 'note' }, 'いまの33人・スタッフ・施設・予算をそのまま引き継ぎます。'),
        refuse
          ? h('div', { class: 'note', style: 'color:#c0392b;font-weight:700;margin-top:4px' }, `クラブが更新を断っています（${why}）。②の誘いから選んでください。`)
          : h('button', { class: 'btn pri', style: 'width:100%;padding:10px;margin-top:5px;font-size:14px', onclick: () => { YA.renewContract(w); save(); rerender(); } }, `${w.clubName}と更新する`)),
      // 2. 移る
      h('div', { class: 'h', style: 'margin-top:4px' }, `② ほかのクラブへ移る${refuse ? '（いずれかを選んでください）' : ''}`),
      h('div', { class: 'note' }, '移ると、選手33人・スタッフ・施設は新しいクラブのものになります。指導者の評判・卒業生の名鑑・実績は持っていけます。'),
      ...w.pendingContract.offers.map((o, i) => h('div', { class: 'card', style: 'padding:7px 10px;display:flex;align-items:center;gap:8px;' + (refuse && i === rec ? 'border:2px solid #1f6feb' : '') },
        h('div', { class: 'grow', style: 'min-width:0' }, h('b', {}, o.name), h('div', { class: 'note' }, `${YA.TIER_NAME[o.tier]}・予算およそ${YA.yen(o.budget)}${o.note ? '・' + o.note : ''}`)),
        refuse && i === rec ? h('span', { class: 'chip trait' }, 'おすすめ') : null,
        h('button', { class: 'btn', style: 'flex:none;padding:9px 14px', onclick: () => { YA.moveTo(w, o, '契約満了で移りました。'); save(); rerender(); } }, 'ここへ移る'))),
    ]));
  }
  function coachModal() {
    const w = W();
    V().modal(() => box([
      h('div', { class: 'h', style: 'font-size:16px' }, '指導者としての成長'),
      h('div', { class: 'note' }, `指導者の経験が積み上がりました（いま${YA.licenseOf(w)}）。伸ばす力を1つ選んでください。`),
      ...YA.COACH_ABS.map(([k, n, note]) => h('button', { class: 'btn', style: 'justify-content:space-between;padding:9px', onclick: () => { w.coach[k] = Math.min(20, w.coach[k] + 1); w.pendingCoach = false; save(); rerender(); } }, h('span', {}, h('b', {}, n), '　', h('span', { class: 'sub', style: 'font-weight:600' }, note)), h('b', {}, `${w.coach[k]} → ${w.coach[k] + 1}`))),
    ]));
  }
  function yearIntroModal() {
    const w = W();
    const c = w.club;
    V().modal((close) => {
      const bx = box([]);
      const draw = () => {
        const lv = YA.trustLevel(w);
        bx.replaceChildren(
          h('div', { class: 'h', style: 'font-size:16px' }, `${w.year}年目の始まり：クラブの目標と、チームの約束事`),
          h('div', { class: 'note' }, `${w.clubName}（${YA.TIER_NAME[c.tier]}・${YA.levelNames(w)[w.league.level - 1]}）。信頼度は${YA.CLUB_TRUST_NAME[lv]}（${Math.round(c.trust)}）。目標を変えられる数：あと${c.goalChanges}つ`),
          ...c.goals.map((g, i) => h('div', { class: 'card', style: 'padding:4px 10px;display:flex;align-items:center;gap:6px' }, h('span', { class: 'chip trait' }, YA.GOAL_DEF[g.k].label), h('span', { class: 'grow', style: 'font-weight:700' }, YA.goalText(g)), h('button', { class: 'btn sm', disabled: c.goalChanges <= 0, why: '目標を変えられる回数が残っていません（信頼度が上がると増えます）', onclick: () => { YA.changeGoal(w, i, -1); draw(); } }, '易しく'), h('button', { class: 'btn sm', disabled: c.goalChanges <= 0, why: '目標を変えられる回数が残っていません（信頼度が上がると増えます）', onclick: () => { YA.changeGoal(w, i, 1); draw(); } }, '難しく'))),
          h('div', { class: 'note', style: c.goalChanges <= 0 ? 'color:#c0392b;font-weight:700' : '' }, c.goalChanges <= 0 ? `いまは目標を変えられません（変えられる数が0。信頼度が「${YA.CLUB_TRUST_NAME[lv]}」のため）。このまま「この1年を始める」を押してください。` : '難しい目標を達成すると評価が上がります。信頼度が低いと、目標はそのまま受け入れるしかありません。'),
          h('div', { class: 'h', style: 'margin-top:4px' }, `チームの約束事（3つまで：${w.rules.length}）`),
          h('div', { class: 'fm-row' }, YA.RULES.map((r) => h('button', { class: 'btn sm' + (w.rules.indexOf(r) >= 0 ? ' on' : ''), onclick: () => { const i = w.rules.indexOf(r); if (i >= 0) w.rules.splice(i, 1); else if (w.rules.length < 3) w.rules.push(r); draw(); } }, r))),
          h('div', { class: 'note' }, '約束を守ると規律が上がります。違反した子を「約束どおり」に処分すると、規律がより上がります。'),
          h('button', { class: 'btn pri', style: 'padding:9px;margin-top:4px', onclick: () => { w.yearIntro = false; save(); close(); rerender(); } }, 'この1年を始める'),
        );
      };
      draw();
      return bx;
    });
  }

  // ---------- ホームの追加カード（合宿・セレクションの案内）----------
  YA.homeExtra = function () {
    const w = W();
    const s = YA.SCHED(w.week);
    if (w.phase !== 'plan') return null;
    if (s.t === 'camp') {
      const opts = YA.campOptions(w);
      const cur = w.campChoice || 'none';
      return h('div', { class: 'card', style: 'padding:7px 9px;background:#fff7d6' }, h('div', { class: 'h' }, '夏合宿・遠征の週'), ...opts.map((o) => h('button', { class: 'btn sm' + (cur === o.k ? ' on' : ''), style: 'width:100%;justify-content:space-between;margin-top:3px', disabled: !o.ok, why: o.why || '予算が足りません', onclick: () => { w.campChoice = o.k; save(); rerender(); } }, o.label, h('span', { class: 'sub', style: cur === o.k ? 'color:#fff' : '' }, o.ok ? `費用${YA.yen(o.cost)}` : o.why))));
    }
    const wn = YA.scoutWindow(w);
    if (wn.int || wn.sel) return h('div', { class: 'card', style: 'padding:7px 9px;background:#eaf2ff' }, h('div', { class: 'h' }, wn.int ? '内部昇格の時期（11月）' : 'セレクションの時期（1月）'), h('div', { class: 'note' }, 'クラブ → スカウト で、入れる子を選べます。この期間のうちに決めます。'), h('button', { class: 'btn sm', onclick: () => { U().app.tab = 'club'; U().app.ct = wn.int ? 'int' : 'sel'; rerender(); } }, wn.int ? '内部昇格を開く' : 'セレクションを開く'));
    return null;
  };

  // ---------- クラブ ----------
  // 2026-11-25 画面の構成の作り直し（ユーザー決定・FM 寄り）：小タブを3つの群に。
  //   クラブ（概要・予算と施設・トップ）／人（スタッフ・スカウト・内部昇格・セレクション）／大会（順位表・日程と結果）
  const SUBS = [['over', '概要'], ['money', '予算と施設'], ['top', 'トップ'], ['staff', 'スタッフ'], ['scout', 'スカウト'], ['int', '内部昇格'], ['sel', 'セレクション'], ['table', '順位表'], ['sched', '日程と結果']];
  const CGRP = [['club', 'クラブ', ['over', 'money', 'top']], ['people', '人', ['staff', 'scout', 'int', 'sel']], ['comp', '大会', ['table', 'sched']]];
  function viewClub(main) {
    const w = W();
    const ui = U().app;
    if (!SUBS.some((x) => x[0] === ui.ct)) ui.ct = 'over';
    const marks = Object.assign({}, YA.clubMarks(w), YA.todoSubs ? YA.todoSubs(w) : {});
    const grpOf = (k) => (CGRP.find((g) => g[2].indexOf(k) >= 0) || CGRP[0])[0];
    const g0 = grpOf(ui.ct);
    const tabs = h('div', { class: 'tabs ctabs', style: 'flex:none;align-items:center' },
      // 群の札は既存の部品で（2026-11-28：選んでいる札を白い地で直に書いていて、夜の見た目で白く浮いていた）。選んでいる群は青い台（.on）
      h('div', { class: 'row grps', style: 'gap:3px;flex:none;margin-right:6px' }, ...CGRP.map(([gk, gn, ks]) => h('button', { class: 'btn sm grp' + (g0 === gk ? ' on' : ''), style: 'flex:none', onclick: () => { ui.ct = ks[0]; rerender(); } }, gn, ks.some((k) => marks[k]) && g0 !== gk ? h('b', { class: 'subdot', 'aria-label': 'やり残しあり' }) : null))),
      ...SUBS.filter(([k]) => grpOf(k) === g0).map(([k, n]) => h('button', { class: 'btn' + (ui.ct === k ? ' on' : ''), title: marks[k] || '', onclick: () => { ui.ct = k; rerender(); } }, n, marks[k] ? h('b', { class: 'subdot', 'aria-label': marks[k] }) : null)));
    const body = h('div', { class: 'card pbody', style: 'flex:1;min-height:0' });
    ({ over: over, top: topView, money: money, staff: staff, int: (b, w2) => recruit(b, w2, 'int'), scout: (b, w2) => recruit(b, w2, 'scout'), sel: (b, w2) => recruit(b, w2, 'sel'), table: table, sched: sched })[ui.ct](body, w);
    main.append(h('div', { class: 'clubv', style: 'flex:1;min-height:0;display:flex;flex-direction:column;gap:6px' }, tabs, body));
  }
  // 日程と結果（2026-11-25）：A と B の試合の結果
  function sched(body, w) {
    const res = (xs, title0) => card(title(title0), xs.length ? h('div', { class: 'plist', style: 'gap:2px' }, xs.map((r) => h('div', { class: 'pitem', style: 'cursor:default;gap:6px;font-size:12px;min-height:0;padding:3px 8px' }, h('span', { class: 'sub', style: 'width:110px;flex:none' }, YA.ywName(r.year, r.week)), h('span', { class: 'chip ' + (r.gf > r.ga ? 'trait' : r.gf < r.ga ? 'gray' : 'pers'), style: 'flex:none;font-size:11px' }, r.gf > r.ga ? '勝' : r.gf < r.ga ? '負' : '分'), h('b', { style: 'width:44px;flex:none;text-align:center' }, r.gf + '-' + r.ga), h('span', { class: 'grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, r.opp + (r.kind ? '（' + r.kind + '）' : ''))))) : h('div', { class: 'note' }, 'まだ試合がありません'));
    const A = (w.results || []).filter((r) => r.year === w.year).slice().reverse();
    const B = (w.resultsB || []).filter((r) => r.year === w.year).slice().reverse();
    const opp = YA.matchOf(w) ? YA.opponentOf(w) : null;
    body.append(card(title('次の試合'), h('div', { class: 'note', style: 'color:var(--ink)' }, opp ? YA.wkName(w.week) + '　vs ' + opp.name + '（' + (opp.home ? 'ホーム' : 'アウェイ') + '）' : '今週は試合がありません')));
    body.append(h('div', { style: 'display:flex;gap:8px;align-items:flex-start;flex-wrap:wrap' }, h('div', { style: 'flex:1;min-width:280px' }, res(A, 'Aチームの結果（' + w.year + '年目）')), h('div', { style: 'flex:1;min-width:280px' }, res(B, 'Bチームの結果（' + w.year + '年目）'))));
  }

  // 概要（2026-11-28 機能の整理：指導の方針と中長期の計画をなくした。2列とも下にはみ出していたので、札と文を詰めた）
  //   左：クラブ（信頼度・評判・契約・解任）・トップ・今年の目標・要望と約束　右：チームの雰囲気と働きかけ・評価の履歴・強化部長
  function over(body, w) {
    const c = w.club;
    const lv = YA.trustLevel(w);
    const rank = YA.myRank(w);
    const avg = YA.developNow(w); // 育成の目標は総合力の伸びで数える（club.js）
    const g1 = Object.values(w.players).filter((p) => p.grade === 1).reduce((s, p) => s + (p.minsA || 0), 0);
    const mrow = (label, v, color) => h('div', { class: 'row', style: 'gap:6px;margin-top:3px' }, h('span', { class: 'note', style: 'width:150px;flex:none;color:var(--ink)' }, label), h('div', { class: 'grow' }, meter(v, color)));
    const left = h('div', { style: 'flex:1;min-width:0' });
    left.append(
      card(h('div', { class: 'row' }, h('b', { class: 'grow' }, w.clubName), h('span', { class: 'chip gray' }, `${YA.TIER_NAME[c.tier]} / ${YA.levelNames(w)[w.league.level - 1]}`)),
        mrow(`信頼度：${YA.CLUB_TRUST_NAME[lv]}（${Math.round(c.trust)}）`, c.trust, c.trust >= 70 ? '#1a9d57' : c.trust >= 40 ? '#1f6feb' : '#d63a3a'),
        mrow(`評判：${Math.round(c.rep)}`, c.rep, '#e6a800'),
        h('div', { class: 'note', style: 'margin-top:4px' }, `契約 あと${c.contract.left}年・指導者 ${YA.licenseOf(w)}（教える${w.coach.teach}・見る目${w.coach.eye}・話す${w.coach.talk}・戦術${w.coach.tactic}）。信頼度が高いと、スタッフと予算を自分で決められます`),
        h('div', { class: 'row', style: 'margin-top:3px;gap:6px' }, h('span', { class: 'note grow' }, '解任（切り替えは最初の2週だけ）'), h('button', { class: 'btn sm' + (c.noFire ? ' on' : ''), disabled: !(w.year === 1 && w.week <= 2), why: '解任のあり・なしを変えられるのは、最初の2週だけです', onclick: () => { c.noFire = !c.noFire; save(); rerender(); } }, c.noFire ? '解任なし' : '解任あり'))),
      (w.top && YA.topNow ? (() => { const tn = YA.topNow(w); return card(h('div', { class: 'row', style: 'gap:6px' }, h('b', { style: 'flex:none' }, 'トップチーム'), h('span', { class: 'note grow', style: 'color:var(--ink);min-width:0' }, w.top.name + '：' + tn.league + ' 第' + tn.round + '節 ' + tn.rank + '位'), h('button', { class: 'btn sm', style: 'flex:none', onclick: () => { U().app.ct = 'top'; rerender(); } }, 'トップへ'))); })() : null),
      card(title(`今年の目標（${w.year}年目）`),
        ...c.goals.map((g) => {
          const now = g.k === 'result' ? `いま${rank}位` : g.k === 'develop' ? `いま平均+${avg.toFixed(1)}` : `いま${Math.round(g1)}分`;
          return h('div', { class: 'row', style: 'padding:1px 0' }, h('span', { class: 'chip trait' }, YA.GOAL_DEF[g.k].label), h('span', { class: 'grow', style: 'font-size:11.5px' }, YA.goalText(g)), h('span', { class: 'sub' }, now));
        })),
      card(h('div', { class: 'row', style: 'gap:6px' }, h('b', { style: 'flex:none' }, 'クラブの要望・約束'), h('span', { class: 'note grow' }, c.reqYoung > 0 ? `若手を使う約束があと${c.reqYoung}週ある` : '今は特にありません（要望は出来事として届きます）'))));
    const right = h('div', { style: 'flex:1;min-width:0' });
    const tc = YA.teamCardEl ? YA.teamCardEl(w) : null;
    if (tc) { tc.style.margin = '0 0 6px'; right.append(tc); }
    // 評価の履歴は直近3年（それより前は 記録 → 監督の経歴）
    const ev = c.eval.slice().reverse();
    right.append(card(title('評価の履歴'), ...(ev.length ? ev.slice(0, 3).map((e) => h('div', { class: 'row', style: 'padding:1px 0' }, h('span', { class: 'chip ' + (e.letter <= 'A' ? 'trait' : 'gray'), style: 'font-size:13px;min-width:26px;justify-content:center' }, e.letter), h('span', { class: 'sub' }, `${e.year}年目`), h('span', { class: 'grow', style: 'font-size:11px' }, e.goals.map((g) => `${g.label}${g.ok ? '○' : g.score ? '△' : '×'}`).join(' ')), h('span', { class: 'sub' }, `${e.rank}位`))) : [h('div', { class: 'note' }, 'まだ評価はありません（年度末に出ます）')]),
      ev.length > 3 ? h('div', { class: 'note' }, `ほか${ev.length - 3}年分は 記録 → 監督の経歴`) : null));
    if (YA.directorOf) right.append(card(h('div', { class: 'row', style: 'gap:6px' }, h('b', { style: 'flex:none' }, '強化部長'), h('span', { class: 'note grow', style: 'color:var(--ink)' }, `${YA.directorOf(w).name}（${YA.directorOf(w).pers}）／あなたとの関係：${YA.STAFF_REL_NAME ? YA.STAFF_REL_NAME[1 + Math.min(4, Math.floor(clamp(YA.directorOf(w).rel, 0, 100) / 20))] : ''}`))));
    body.append(h('div', { class: 'cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, left, right));
  }

  function money(body, w) {
    const c = w.club;
    const b = YA.budget(w);
    const lv = YA.trustLevel(w);
    const info = { low: '信頼度が低いので、配分はクラブが決めています（要望を出せるだけ）', mid: '信頼度が中くらいなので、スカウトと遠征の配分だけ変えられます', high: '信頼度が高いので、配分を自分で決められます' }[lv];
    const left = h('div', { style: 'flex:1;min-width:0' });
    left.append(card(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px' }, h('b', { class: 'grow', style: 'white-space:nowrap' }, `今年の予算 ${b.total}万円`), h('span', { class: 'chip gray' }, (c.saleIn ? `トップの売却 ${c.saleIn}万円を含む・` : '') + `育成基金へ ${c.solidarityLast || 0}万円（連帯貢献金の半分）`)),
      h('div', { class: 'note' }, `スタッフの給料 ${YA.yen(b.salaries)} → 残り ${YA.yen(b.free)}を配分`),
      // 2026-11-23：各欄にスカウト・合宿の「予備を足した使える上限」を出していて、合計が残りを超えて見えた。欄は配分した額だけにして、予備は分けて書く
      h('div', { class: 'note' }, `配分しなかった ${YA.yen(b.reserve)} は予備（いま ${YA.yen(b.reserveLeft)}）。スカウトと合宿で足りないときに使われる`), h('div', { class: 'note', style: 'color:var(--blue-d);margin-top:3px' }, info)));
    for (const [k, n, note] of [['scout', 'スカウト', '候補の報告が増え、見に行ける'], ['camp', '合宿・遠征', '夏の合宿（16週・8月）に使う'], ['facility', '施設', '積み立てて回復力が上がる']]) {
      const can = YA.canAlloc(w, k);
      const inp = h('input', { type: 'range', min: 0, max: 60, value: c.alloc[k], disabled: !can, style: 'flex:1' });
      const baseOf = (bb) => (k === 'scout' ? bb.scoutBase : k === 'camp' ? bb.campBase : bb.facility);
      const lab = h('b', { style: 'width:62px;text-align:right;white-space:nowrap' }, YA.yen(baseOf(b)));
      inp.addEventListener('input', () => { YA.setAlloc(w, k, +inp.value); lab.textContent = YA.yen(baseOf(YA.budget(w))); });
      inp.addEventListener('change', () => { save(); rerender(); });
      left.append(card(h('div', { class: 'row' }, h('b', { style: 'width:72px' }, n), inp, h('span', { class: 'sub', style: 'width:34px' }, c.alloc[k] + '%'), lab), h('div', { class: 'note' }, note + (can ? '' : '（変更不可）'))));
    }
    const dorm = Object.values(w.players).filter((p) => p.dorm).length;
    const fl = YA.facilityLevel(w);
    const right = h('div', { style: 'flex:1;min-width:0' });
    right.append(card(title('施設'), h('div', { class: 'note' }, `施設レベル ${fl}（積み立て ${YA.yen(Math.round(c.facPts || 0))}／${YA.yen(600)}で次のレベル）`), meter(((c.facPts || 0) % 600) / 6, '#16a34a'),
      h('div', { class: 'note', style: 'margin-top:6px' }, `寮生 ${dorm}人。寮生は体を作りやすいがホームシックがある。自宅生は家庭の出来事と通学の疲れがある。`),
      h('div', { class: 'note', style: 'margin-top:6px' }, `今年の合宿費：${YA.yen(c.spent.camp || 0)}（予備込みの上限 ${YA.yen(b.camp)}）。スカウトの経費：${YA.yen(c.spent.scout || 0)}（予備込みの上限 ${YA.yen(b.scout)}）`)));
    // 育成基金（2026-11-28 機能の整理：記録 → クラブの歴史から移した。中身は lineage.js の YA.fundCardEl）
    if (YA.fundCardEl) right.append(YA.fundCardEl(w));
    body.append(h('div', { class: 'cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, left, right));
  }

  // 練習に関わる役の効き方（腕前で言い方を変える）。いなければ鈍る
  const fxWord = (s) => (!s ? '' : s.ab >= 15 ? 'よく' : s.ab >= 10 ? '' : '少しだけ');
  const COACH_FX = {
    技術コーチ: (s) => s ? `技術の能力が${fxWord(s)}伸びやすい` : 'いないので技術の伸びが少し鈍る',
    戦術コーチ: (s) => s ? `頭の能力と戦術理解が${fxWord(s)}伸びやすい` : 'いないので頭の伸びが少し鈍る',
    体コーチ: (s) => s ? `体の能力が${fxWord(s)}伸び、怪我もしにくい` : 'いないので体の伸びが少し鈍る',
    GKコーチ: (s) => s ? `GKの能力が${fxWord(s)}伸びやすい（GKは別メニュー）` : 'いないのでGKの伸びが少し鈍る',
    トレーナー: (s) => s ? `疲れが${fxWord(s)}抜けやすく、怪我が減る` : 'いないので疲れが抜けにくい',
  };
  YA.staffFxLine = (w, role) => (COACH_FX[role] ? COACH_FX[role]((w.club.staff || []).find((x) => x.role === role)) : '');
  function staff(body, w) {
    const c = w.club;
    const left = h('div', { style: 'flex:1;min-width:0' });
    left.append(title(`いまのスタッフ（給料の合計 ${YA.yen(c.staff.reduce((s, x) => s + x.salary, 0))}）`), h('div', { class: 'note' }, '役の札を押すと、何に効くかが出ます'));
    for (const role of YA.ROLES_STAFF) {
      const s = c.staff.find((x) => x.role === role);
      // 1人1行（2026-11-18 ユーザビリティ13：役の説明・人柄が文章で続いて長かった）。役の効き目は札を押すと出る
      left.append(h('div', { class: 'pitem', style: 'cursor:default;flex-wrap:wrap;row-gap:1px' }, h('span', { class: 'chip pers', 'data-tip': YA.STAFF_NOTE[role], style: 'width:84px;justify-content:center;flex:none' }, role), s ? h('b', { class: 'grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, s.name + (s.ob ? '（OB）' : '')) : h('span', { class: 'grow sub' }, '不在'), s ? h('span', { class: 'chip trait', style: 'flex:none' }, '能力 ' + s.ab) : null, s ? h('span', { class: 'sub', style: 'width:58px;text-align:right;flex:none' }, YA.yen(s.salary)) : null, s && YA.staffLine ? h('div', { class: 'note', style: 'flex-basis:100%;padding-left:90px;line-height:1.3' }, YA.staffLine(s)) : null,
        // 練習に関わる役は効き方を一言で（2026-11-28 機能の整理：練習の「コーチ」小タブで見せていたものをここへ）
        COACH_FX[role] ? h('div', { class: 'note staff-fx', style: 'flex-basis:100%;padding-left:90px;line-height:1.3;color:var(--ink)' }, '効き方：' + COACH_FX[role](s)) : null));
    }
    const right = h('div', { style: 'flex:1;min-width:0' });
    const lv = YA.trustLevel(w);
    const left2 = YA.staffChangesLeft(w);
    right.append(title('スタッフ候補'), h('div', { class: 'note', style: 'margin-bottom:5px' }, lv === 'low' ? '信頼度が低いので、スタッフはクラブが決めます' : lv === 'mid' ? `信頼度が中くらいなので、今年あと${left2}人だけ入れ替えられます` : '信頼度が高いので、自由に入れ替えられます'));
    const msg = h('div', { class: 'msglog' });
    const mk = w.market.slice().sort((a, b) => YA.ROLES_STAFF.indexOf(a.role) - YA.ROLES_STAFF.indexOf(b.role) || b.ab - a.ab);
    let lastRole = null;
    for (const m of mk) right.append(m.role !== lastRole ? h('div', { class: 'note', style: 'margin-top:4px;font-weight:800;color:var(--navy)' }, (lastRole = m.role) + (w.club.staff.find((x) => x.role === m.role) ? `（いま ${w.club.staff.find((x) => x.role === m.role).name}・能力${w.club.staff.find((x) => x.role === m.role).ab}）` : '（いまはいない）')) : '', h('div', { class: 'pitem', 'data-role': m.role, style: 'cursor:default' }, h('b', { class: 'grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, m.name + (m.ob ? '（OB）' : '')), h('span', { class: 'chip trait', style: 'flex:none' }, '能力 ' + m.ab), h('button', { class: 'btn sm', disabled: left2 <= 0, why: YA.trustLevel(w) === 'low' ? '信頼度が低いので、スタッフはクラブが決めます' : '今年スタッフを入れ替えられる回数を使い切りました', onclick: () => {
      // 採用は確かめてから（2026-11-17 点検：押すと今のスタッフが黙って入れ替わり、結果も出なかった）
      const cur0 = w.club.staff.find((x) => x.role === m.role);
      const n0 = YA.staffChangesLeft(w);
      const rest = n0 >= 99 ? '' : `（今年の入れ替えはあと${n0}回 → ${n0 - 1}回）`;
      YA.confirmBox(cur0 ? `${cur0.name}さんと${m.name}さんを入れ替えますか` : `${m.name}さんを${m.role}に迎えますか`, () => {
        const r = YA.hire(w, m.id);
        if (r.ok) { save(); rerender(); YA.toast(r.msg + (cur0 ? `（${cur0.name}さんはクラブを離れました）` : '')); } else { YA.toast(r.msg); msg.replaceChildren(h('div', {}, r.msg)); }
      }, { yes: cur0 ? '入れ替える' : '迎える', danger: !!cur0, note: `給料 ${YA.yen(m.salary)}・能力 ${m.ab}${rest}` + (cur0 ? `。${cur0.name}さんはクラブを離れ、戻せません。` : '') });
    } }, '採用')));
    // いまの同じ役のスタッフとの差だけを、採用の左に（2026-11-16 → 2026-11-18 1行に）
    for (const row of right.querySelectorAll('.pitem')) {
      const nm = row.querySelector('b').textContent.replace('（OB）', '');
      const m = mk.find((x) => x.name === nm);
      if (!m) continue;
      const cur = w.club.staff.find((x) => x.role === m.role);
      const d = cur ? m.ab - cur.ab : m.ab, ds = cur ? m.salary - cur.salary : m.salary;
      row.insertBefore(h('span', { style: 'flex:none;font-size:11.5px;white-space:nowrap' }, h('b', { style: 'color:' + (d > 0 ? '#1e6b37' : d < 0 ? '#b02020' : 'inherit') }, `${d > 0 ? '+' : ''}${d}`), h('span', { class: 'sub' }, `・給料${ds >= 0 ? '+' : '−'}${YA.yen(Math.abs(ds))}`)), row.querySelector('button'));
    }
    right.append(msg);
    body.append(h('div', { class: 'cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, left, right));
  }

  // ---------- トップチーム：部・順位の履歴・選手（生え抜きに印）。ユースの子がトップの中でどのあたりか ----------
  function topView(body, w) {
    const sq = YA.topSquad(w);
    const t = w.top;
    const ac = sq.filter((x) => x.academy).length;
    const last = t.hist[t.hist.length - 1];
    const left = h('div', { style: 'flex:1.25;min-width:0' });
    left.append(h('div', { class: 'row', style: 'gap:6px;flex-wrap:wrap;margin-bottom:4px' }, YA.emblemEl(w, w.clubName, 22), h('b', { style: 'font-size:15px' }, t.name), h('span', { class: 'chip trait' }, YA.J_NAME[t.j]), last ? h('span', { class: 'chip gray' }, `昨季 ${YA.J_NAME[last.j]} ${last.rank}位`) : null, h('span', { class: 'chip pers' }, `生え抜き ${ac}人／${sq.length}人`)));
    left.append(h('div', { class: 'note', style: 'margin-bottom:4px' }, `トップに上がった子は、ここでプロとしてプレーします。登録に入れるのは総合力 ${YA.topCutLine(w)} ほどから、主力は ${sq[5] ? sq[5].rating : '-'} ほどから。`));
    left.append(h('div', { class: 'plist' }, sq.map((x, i) => h('div', { class: 'pitem', style: 'cursor:default;' + (x.academy ? 'background:#fff7d6;border-color:#f0cf55' : '') },
      h('span', { class: 'sub', style: 'width:18px' }, i + 1),
      h('span', { class: 'pos ' + (YA.GROUP[x.pos] || x.pos) }, YA.POS_LABEL[x.pos] || x.pos),
      h('span', { class: 'nm grow' }, x.name),
      x.academy ? h('span', { class: 'chip trait' }, 'ユース出身') : null,
      h('span', { class: 'sub' }, `${x.age}歳`),
      h('b', { style: 'width:30px;text-align:right' }, x.rating),
      h('span', { class: 'sub', style: 'width:52px' }, i < 11 ? '主力' : i < 18 ? '控え' : '若手・控え')))));
    const right = h('div', { style: 'flex:1;min-width:0' });
    const now = YA.topNow(w);
    right.append(card(h('div', { class: 'row' }, h('b', { class: 'grow' }, `${now.league}　第${now.round}節`), h('span', { class: 'chip trait' }, `${now.rank}位・勝点${now.pts}`)),
      h('div', { class: 'pitem', style: 'cursor:default;background:none;font-size:11px;color:var(--sub);font-weight:800' }, h('span', { style: 'width:18px' }, '順'), h('span', { class: 'grow' }, 'クラブ'), ...['勝', '分', '敗', '差', '点'].map((x, i) => h('span', { class: 'tcol c' + i, style: 'width:24px;text-align:right' }, x))),
      ...now.rows.map((x) => h('div', { class: 'pitem', style: 'cursor:default;font-size:11px;padding-top:1px;padding-bottom:1px;' + (x.me ? 'background:#fff7d6;border-color:#f0cf55' : '') + (x.rank <= 2 && now.j > 1 ? 'box-shadow:inset 3px 0 #16a34a;' : '') + (x.rank >= 18 && now.j < 3 ? 'box-shadow:inset 3px 0 #d63a3a;' : '') }, h('b', { style: 'width:18px' }, x.rank), h('span', { class: 'nm grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, x.name), ...[x.w, x.d, x.l, x.gd, x.pts].map((v, i) => h(i === 4 ? 'b' : 'span', { class: 'tcol c' + i, style: 'width:24px;text-align:right' }, v)))),
      h('div', { class: 'note', style: 'margin-top:3px' }, (now.j > 1 ? '上位2つは昇格（緑）。' : '') + (now.j < 3 ? '下位3つは降格（赤）。' : '') + 'ユースの1年に合わせて節が進みます。')));
    right.append(card(title('順位の履歴'), ...(t.hist.length ? t.hist.slice().reverse().map((x) => h('div', { class: 'row', style: 'padding:2px 0' }, h('span', { class: 'sub', style: 'width:54px' }, `${x.y}年目`), h('span', { class: 'grow' }, YA.J_NAME[x.j]), h('b', {}, `${x.rank}位`))) : [h('div', { class: 'note' }, '1年目の終わりに、最初の順位が出ます')])));
    // ユースのいちばん力のある子たちが、トップの中で何番目くらいか
    const tops = Object.values(w.players).sort((a, b) => YA.rating(b) - YA.rating(a)).slice(0, 5);
    right.append(card(title('ユースの上位とトップの差'), ...tops.map((p) => { const k = YA.topRankFor(w, p); return h('div', { class: 'row', style: 'padding:2px 0;gap:5px' }, h('span', { class: 'pos ' + p.pos }, YA.POS_LABEL[p.main] || p.pos), h('span', { class: 'grow' }, `${p.name}（高${p.grade}）`), h('b', {}, YA.rating(p)), h('span', { class: 'sub', style: 'white-space:nowrap' }, `トップの${k.n}番手`)); }),
      h('div', { class: 'note', style: 'margin-top:3px' }, `トップの主力と並ぶ力（総合力${YA.earlyProLine(w)}ほど）になると、卒業を待たずにプロ契約の打診が来ます。`)));
    body.append(h('div', { class: 'cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, left, right));
    if (YA.topCoachEl) { const tc = h('div', { class: 'card', style: 'padding:6px 9px;margin-top:6px;display:flex;flex-direction:column' }); YA.topCoachEl(tc, w); body.append(tc); }
  }

  // ---------- スカウト ----------
  function candCard(w, c, actions) {
    const v = YA.candView(w, c);
    return h('div', { class: 'card', style: 'padding:7px 9px;margin-bottom:5px' },
      h('div', { class: 'row', style: 'flex-wrap:wrap;row-gap:3px' }, h('span', { class: 'pos ' + v.pos }, v.label || v.pos), YA.faceEl(w, c.p, 28), h('b', { class: 'grow', style: 'white-space:nowrap' }, v.name), h('span', { class: 'chip gray' }, YA.CAND_KIND[c.kind]), h('span', { class: 'chip trait' }, 'ランク ' + v.rank), c.where ? h('span', { class: 'chip gray' }, c.where) : null, c.rival && c.status === 'open' ? h('span', { class: 'fit bad' }, YA.rivalLabel(w, c)) : null, v.nation ? h('span', { class: 'chip trait' }, v.nation) : null),
      h('div', { class: 'row', style: 'flex-wrap:wrap;gap:5px;margin-top:3px' }, h('span', { class: 'chip trait' }, v.exact ? `総合力 ${YA.rate(v.ovr[0])}` : `総合力 ${YA.rate(v.ovr[0])}〜${YA.rate(v.ovr[1])}`), v.future != null ? h('span', { class: 'chip trait' }, `将来 ${v.future}`) : h('span', { class: 'chip gray' }, '伸びしろ ', YA.starsEl(v.stars)), h('span', { class: 'chip gray' }, `${v.height}cm`), v.traits ? (v.traits.length ? v.traits.map((t) => h('span', { class: 'chip trait' }, t)) : h('span', { class: 'sub' }, '特性なし')) : h('span', { class: 'sub' }, '特性：?'), v.pers ? Object.values(v.pers).filter((x) => x !== 'ふつう').slice(0, 4).map((x) => h('span', { class: 'chip pers' }, x)) : h('span', { class: 'sub' }, '性格：?')),
      v.hunch ? h('div', { class: 'note', style: 'margin-top:3px;color:#8a5a00;font-weight:800' }, 'スカウトの見立て：' + v.hunch.text + '（外れることもあります）') : null,
      (YA.boostButton && w.scouting && c.kind === 'scout') ? YA.boostButton(w, c, rerender) : null,
      h('div', { class: 'row', style: 'margin-top:4px;flex-wrap:wrap;row-gap:4px' }, h('span', { class: 'sub grow', style: 'min-width:150px' }, '見えている度合い：' + '●'.repeat(c.seen) + '○'.repeat(3 - c.seen) + '（' + (v.rangeWord || '') + '）'), c.rival && (c.status === 'open' || c.status === 'offered') && !c.rivalBeat ? h('button', { class: 'btn sm', onclick: () => { const r = YA.rivalFight(w, c.id); if (r.ok) { save(); rerender(); } } }, '先に会う（' + YA.yen(15) + '）') : null, c.rivalBeat && c.status !== 'signed' ? h('span', { class: 'chip trait' }, '先に会った') : null, actions));
  }
  // 入団の暦：内部昇格は11月、スカウトは4〜11月に月3回まで（返事は12月）、セレクションは1月に決まる
  const SEASON = [
    ['int', '内部昇格', '11月', (w) => (w.week < 25 ? 'まだ' : w.week <= 27 ? '受付中' : '決定済み')],
    ['scout', 'スカウト', '声かけは4〜11月・返事は12月', (w) => (w.week <= 27 ? '受付中' : w.week === 28 ? '返事が届いた' : '来年度の下見')],
    ['sel', 'セレクション', '1月', (w) => (w.week < 31 ? 'まだ' : w.week <= 34 ? '受付中' : '決定済み')],
  ];
  // ポジション別の人数（登録）：今いる人数と、来年（高3が卒業し、決まった子が入る）の人数
  const PC_ORDER = ['GK', 'CB', 'LB', 'RB', 'LWB', 'RWB', 'DM', 'CM', 'LM', 'RM', 'AM', 'LW', 'RW', 'SS', 'ST'];
  YA.posCounts = function (w) {
    const ps = Object.values(w.players);
    const inc = w.scouting ? w.scouting.cands.filter((c) => c.status === 'signed' || c.status === 'offered').map((c) => c.p) : [];
    return PC_ORDER.map((q) => {
      const now = ps.filter((p) => p.main === q).length;
      const out = ps.filter((p) => p.main === q && p.grade === 3).length;
      const inn = inc.filter((p) => p.main === q).length;
      return { pos: q, now, out, inn, next: now - out + inn };
    });
  };
  function posCountGrid(w) {
    const rows = YA.posCounts(w);
    return h('div', { class: 'card', style: 'padding:5px 7px;margin-bottom:6px' },
      h('div', {}, h('b', {}, 'ポジション別の人数（登録）'), h('div', { class: 'sub' }, '上：今の人数　下：来年（高3の卒業と、決まった新入生を差し引き）')),
      h('div', { class: 'pcgrid', style: 'display:grid;grid-template-columns:repeat(15,1fr);gap:3px;margin-top:4px' }, rows.map((r) => {
        // 足りない位置は色だけでなく「不足」の札も（2026-11-17 点検）。来年の人数は11px
        const short = r.next <= 0 && ['GK', 'CB', 'LB', 'RB', 'DM', 'CM', 'ST'].indexOf(r.pos) >= 0;
        return h('div', { class: 'poscount' + (short ? ' short' : ''), style: 'text-align:center;border-radius:7px;padding:2px 0;background:' + (short ? '#ffe3e3' : '#f2f6fc') },
          h('div', { style: 'font-size:11px;font-weight:800;color:var(--sub);white-space:nowrap' }, YA.POS_LABEL[r.pos]),
          h('div', { style: 'font-size:15px;font-weight:900;line-height:1.1' }, r.now),
          h('div', { style: 'font-size:11px;font-weight:700;color:' + (r.next < r.now ? '#b02020' : r.next > r.now ? '#16794a' : 'var(--sub)') }, '→' + r.next),
          short ? h('div', { style: 'font-size:11px;font-weight:900;color:#b02020;line-height:1.2' }, '不足') : null);
      })));
  }
  YA.posCountGrid = posCountGrid;
  function recruit(body, w, kind) {
    const S = w.scouting;
    const wn = YA.scoutWindow(w);
    const msg = h('div', { class: 'msglog' });
    const say = (r) => { msg.replaceChildren(h('div', {}, r.msg)); if (r.ok) { save(); rerender(); } };
    const b = YA.budget(w);
    const heldN = (k) => S.cands.filter((c) => (c.status === 'signed' || c.status === 'offered') && (!k || c.kind === k)).length;
    body.append(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:6px;margin-bottom:6px' }, h('span', { class: 'chip trait' }, `来年の高1 ${heldN()}/${YA.GRADE_N || 11}人`), h('span', { class: 'chip gray' }, `内部昇格 ${heldN('int')}/8`), h('span', { class: 'chip gray' }, `スカウト ${heldN('scout')}/3`), h('span', { class: 'chip gray' }, `セレクション ${heldN('sel')}/3`), h('span', { class: 'chip gray' }, `スカウト経費 ${YA.yen(w.club.spent.scout || 0)}／${YA.yen(b.scout)}`), h('span', { class: 'chip gray' }, `見る目 ${Math.round(YA.eyeLevel(w))}`), h('span', { class: 'note', style: 'flex-basis:100%' }, '決めた子は来年の高1です。足りない分は一般入団で埋まります（合わせて12人まで）')));
    body.append(h('div', { class: 'seasongrid', style: 'display:grid;grid-template-columns:repeat(3,1fr);gap:5px;margin-bottom:6px' }, SEASON.map(([k, n, when, st]) => {
      const now = st(w);
      return h('button', { class: 'card', style: 'padding:5px 8px;margin:0;text-align:left;cursor:pointer;font:inherit;' + (k === kind ? 'outline:2px solid var(--blue);' : '') + (now === '受付中' ? 'background:#eaf2ff;border-color:#9fc0f0' : ''), onclick: () => { U().app.ct = k; rerender(); } }, h('div', { class: 'row' }, h('b', { class: 'grow' }, n), h('span', { class: 'chip ' + (now === '受付中' ? 'trait' : 'gray') }, now)), h('div', { class: 'note' }, when));
    })));
    const pcg = posCountGrid(w);
    if (kind !== 'scout') body.append(pcg);
    else { const g = pcg.querySelector('.pcgrid'); if (g) g.style.gridTemplateColumns = 'repeat(8,1fr)'; }
    // スカウトに出る（栄冠ナイン風：行き先を選んで出る。月3回まで）
    const left = YA.scoutActsLeft(w);
    const panel = h('div', { class: 'card', style: 'padding:7px 9px;margin-bottom:6px' });
    let tgt = body;
    const sec = (t, k, list, mk) => { tgt.append(title(t)); if (!list.length) tgt.append(h('div', { class: 'note', style: 'margin-bottom:6px' }, k)); list.forEach((c) => tgt.append(mk(c))); };
    // 決める・取り消す（期間内だけ）
    const decide = (c, yes, signedLabel) => (c.status === 'signed'
      ? (wn[c.kind] ? h('button', { class: 'btn sm on', onclick: () => { YA.unsign(w, c.id); save(); rerender(); } }, `${signedLabel}（取り消す）`) : h('span', { class: 'fit good' }, signedLabel))
      : c.status === 'open' ? h('button', { class: 'btn sm', disabled: !wn[c.kind], why: c.kind === 'int' ? '内部昇格を決められるのは11月です' : c.kind === 'sel' ? 'セレクションの合否を決められるのは1月です' : '声をかけられるのは4〜11月です', onclick: () => say(YA.signCand(w, c.id)) }, yes) : null);
    if (kind === 'int') {
      sec('U-15の内部昇格（11月に8人まで決める）', S.intOpen ? '' : '11月になると、中3の20人が練習に参加して候補になります', S.cands.filter((c) => c.kind === 'int'), (c) => candCard(w, c, decide(c, '昇格させる', '昇格決定')));
      body.append(msg);
      return;
    }
    if (kind === 'sel') {
      selSection();
      body.append(msg);
      return;
    }
    panel.append(h('div', { class: 'row' }, h('b', { class: 'grow' }, 'スカウトに出る'), wn.explore ? h('span', { class: 'chip trait' }, `今月あと ${'●'.repeat(left)}${'○'.repeat(YA.SCOUT_PER_MONTH - left)}`) : h('span', { class: 'chip gray' }, '返事の週（出られません）')));
    panel.append(h('div', { style: 'display:grid;grid-template-columns:1fr;gap:5px;margin-top:5px' }, YA.DEST_ORDER.map((k) => {
      const D = YA.DESTS[k];
      return h('button', { class: 'btn', style: 'flex-direction:column;align-items:flex-start;gap:2px;min-height:52px;text-align:left;white-space:normal', disabled: !wn.explore || left <= 0, why: !wn.explore ? '返事が届く週は、スカウトに出られません' : '今月のスカウトの回数を使い切りました。来月また出られます', onclick: () => say(YA.scoutOut(w, k)) }, h('span', {}, h('b', {}, D.name), h('span', { class: 'sub' }, `　${YA.yen(D.cost)}`)), h('span', { class: 'sub', style: 'font-weight:600;font-size:10.5px' }, D.note));
    })));
    panel.append(h('div', { class: 'note', style: 'margin-top:4px' }, wn.scout ? '会えた子は下の「スカウトの報告」に並びます。見に行く（10万円）も今月の1回を使います。声をかけた子の返事は12月に届きます' : wn.explore ? '今の時期に会えた子は来年度の候補になり、4月から声をかけられます。見に行って見える範囲を広げておけます' : '今週はスカウトの返事が届く週です'));
    // 左に「出かける」と人数、右に「会った子の報告」（2026-11-18 ユーザビリティ14：報告が画面のいちばん下にあった）
    const colL = h('div', { style: 'flex:0.9;min-width:0' }, panel, pcg);
    const colR = h('div', { style: 'flex:1.1;min-width:0' });
    body.append(h('div', { class: 'scoutcols cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, colL, colR));
    tgt = colR;
    // スカウトの報告
    sec('スカウトの報告（会った子に声をかける。3人まで・返事は12月）', 'まだ会った子はいません。上の行き先を選んでスカウトに出てください', S.cands.filter((c) => c.kind === 'scout' && c.status !== 'passed').reverse(), (c) => candCard(w, c, h('div', { class: 'row' },
      c.status === 'declined' ? h('span', { class: 'fit bad' }, '断られた') : null,
      c.status === 'signed' ? h('span', { class: 'fit good' }, '入団決定') : null,
      c.status === 'offered' ? h('button', { class: 'btn sm on', disabled: !wn.scout, why: '声をかける期間（4〜11月）が終わったので、取り消せません', onclick: () => { YA.unsign(w, c.id); save(); rerender(); } }, '声をかけた（返事は12月）') : null,
      c.status === 'open' ? h('button', { class: 'btn sm', disabled: !wn.explore || left <= 0, why: !wn.explore ? '返事が届く週は、見に行けません' : '今月のスカウトの回数を使い切りました', onclick: () => say(YA.scoutVisit(w, c.id)) }, '見に行く（10万円）') : null,
      c.status === 'open' ? h('button', { class: 'btn sm', onclick: () => say(YA.passCand(w, c.id)) }, '見送る') : null,
      c.status === 'open' && c.next ? h('span', { class: 'chip gray' }, '来年度の候補（4月から）') : null,
      c.status === 'open' && !c.next ? h('button', { class: 'btn sm pri', disabled: !wn.scout, why: '声をかけられるのは4〜11月です（12月以降に会えた子は来年度の候補）', onclick: () => say(YA.signCand(w, c.id)) }, '声をかける') : null)));
    body.append(msg);
    function selSection() {
    if (S.selOpen) {
      if (wn.sel || S.testsDone) {
        const tests = h('div', { class: 'card', style: 'padding:7px 9px;margin-bottom:5px;background:#eaf2ff' });
        const picked = S.testsPick || [];
        tests.append(h('div', { class: 'h' }, `セレクション：テストの内容を決める（${YA.testDays(w)}つまで）`));
        if (S.testsDone) tests.append(h('div', { class: 'note' }, `実施済み：${S.tests.join('・')}。見える情報が増えました`));
        else {
          tests.append(h('div', { class: 'fm-row', style: 'margin:4px 0' }, YA.TESTS.map(([k, n]) => h('button', { class: 'btn sm' + (picked.indexOf(k) >= 0 ? ' on' : ''), onclick: () => { const i = picked.indexOf(k); if (i >= 0) picked.splice(i, 1); else if (picked.length < YA.testDays(w)) picked.push(k); S.testsPick = picked; rerender(); } }, k, h('span', { class: 'sub', style: 'font-weight:600;font-size:10.5px' }, n)))));
          tests.append(h('button', { class: 'btn pri sm', disabled: !picked.length, why: '先に、テストの内容を選んでください', onclick: () => { YA.runSelection(w, picked); save(); rerender(); } }, 'セレクションを実施する'));
        }
        body.append(tests);
      }
      sec(`セレクションの応募者（1月に3人まで合格にする・${S.cands.filter((c) => c.kind === 'sel').length}人）`, '', S.cands.filter((c) => c.kind === 'sel'), (c) => candCard(w, c, decide(c, '合格にする', '合格')));
    } else sec('セレクション（1月に3人まで合格にする）', '1月になると、応募者が来ます（14人ほど）', [], () => null);
    }
  }

  // ---------- 順位と日程 ----------
  function table(body, w) {
    const rows = YA.standings(w);
    const L = w.league;
    const left = h('div', { style: 'flex:1.3;min-width:0' });
    left.append(title(`${YA.levelNames(w)[L.level - 1]}　${w.year}年目（${L.done}/22節）`));
    left.append(h('div', { class: 'pitem', style: 'background:none;font-size:11px;color:var(--sub);font-weight:800' }, h('span', { style: 'width:20px' }, '順'), h('span', { class: 'grow' }, 'チーム'), ...['勝', '分', '敗', '得失', '点'].map((x, i) => h('span', { class: 'tcol c' + i, style: 'width:32px;text-align:right' }, x))));
    // 自分の行は太字と色、昇格の圏は緑・降格の圏は赤の線（2026-11-18 ユーザビリティ15）
    const nLv = YA.levelNames(w).length;
    for (const r of rows) left.append(h('div', { class: 'pitem' + (r.me ? ' me' : ''), style: 'cursor:default;' + (r.me ? 'background:#fff1b8;border-color:#e0b400;font-weight:900;' : '') + (r.rank <= 2 && L.level > 1 ? 'box-shadow:inset 4px 0 #16a34a;' : '') + (r.rank >= rows.length - 1 && L.level < nLv ? 'box-shadow:inset 4px 0 #d63a3a;' : '') + (r.rank === 2 && L.level > 1 ? 'border-bottom:2px solid #16a34a;' : '') }, h('b', { style: 'width:20px' }, r.rank), YA.emblemEl(w, r.name, 16), h('span', { class: 'nm grow', style: 'overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, r.name), ...[r.w, r.d, r.l, r.gd, r.p].map((x, i) => h(i === 4 ? 'b' : 'span', { class: 'tcol c' + i, style: 'width:32px;text-align:right' }, x))));
    left.append(h('div', { class: 'note', style: 'margin-top:4px' }, (L.level > 1 ? '緑の線＝上位2チームは翌年に一つ上のリーグへ。' : '') + (L.level < nLv ? '赤の線＝下位2チームは一つ下のリーグへ。' : '') + 'いまの位置は黄色の行。'));
    const right = h('div', { style: 'flex:1;min-width:0' });
    const cupRow = (name, c) => h('div', { class: 'row', style: 'padding:3px 0' }, h('b', { style: 'width:104px' }, name), h('span', { class: 'grow' }, c.result ? c.result : c.alive ? (c.round ? `${c.round}回戦を突破中` : 'これから') : ''));
    right.append(card(title('大会'), cupRow(YA.CUP_NAME.summer, w.cup.summer), cupRow(YA.CUP_NAME.winter, w.cup.winter), h('div', { class: 'note' }, '夏はグループ戦3試合（13〜15週）、上位2つが決勝トーナメントへ。冬は負けたら終わりのトーナメント（27〜30週）。')));
    // 今年の日程：月ごとの縦の表。今週に当たる行に印（2026-11-16 1段落の長い文だった）
    {
      const SCH = [[1, 12, 'リーグ前半'], [13, 15, (YA.CUP_NAME && YA.CUP_NAME.summer) || '夏の大会'], [16, 16, '夏合宿・遠征'], [17, 26, 'リーグ後半'], [27, 30, (YA.CUP_NAME && YA.CUP_NAME.winter) || '冬の大会'], [25, 27, '内部昇格（中3の練習参加）'], [1, 27, 'スカウト（声をかけるのは4〜11月）'], [28, 28, 'スカウトの返事'], [31, 34, 'セレクション'], [40, 40, '卒業式']].sort((x, y) => x[0] - y[0] || x[1] - y[1]);
      const mon = (wk) => YA.calendar(wk).month;
      const rowsS = SCH.map(([s0, s1, t]) => {
        const now = w.week >= s0 && w.week <= s1;
        const m0 = mon(s0), m1 = mon(s1);
        return h('div', { class: 'pitem', style: 'cursor:default;gap:6px;flex-wrap:wrap;row-gap:0;padding:3px 8px;min-height:0;font-size:11.5px;' + (now ? 'background:#fff7d6;border-color:#f0cf55;font-weight:800' : '') },
          h('span', { style: 'width:62px;flex:none' }, s0 === s1 ? `${s0}週` : `${s0}〜${s1}週`),
          h('span', { class: 'sub', style: 'width:58px;flex:none' }, m0 === m1 ? m0 : `${m0}〜${m1}`),
          h('span', { class: 'grow', style: 'min-width:110px' }, t), now ? h('span', { class: 'chip trait', style: 'font-size:11px;padding:0 5px' }, '今') : null);
      });
      right.append(card(title(`今年の日程（いま${YA.wkName(w.week)}）`), h('div', { class: 'plist', style: 'gap:2px' }, rowsS)));
    }
    right.append(card(title('通算の対戦成績'), ...(Object.keys(w.h2h || {}).length ? Object.entries(w.h2h).slice(-6).map(([n, v]) => h('div', { class: 'row', style: 'padding:2px 0;font-size:11px' }, h('span', { class: 'grow' }, n), h('span', { class: 'sub' }, `${v[0]}勝${v[1]}分${v[2]}敗`))) : [h('div', { class: 'note' }, 'まだありません')])));
    body.append(h('div', { class: 'cols2', style: 'display:flex;gap:8px;align-items:flex-start' }, left, right));
  }

  // ---------- 選手の追加操作 ----------
  YA.playerExtras = function (w, sel) {
    const wrap = h('div', { style: 'margin-top:8px;border-top:1px dashed var(--line);padding-top:6px' });
    const msg = h('div', { class: 'msglog' });
    const say = (t) => { msg.replaceChildren(h('div', {}, t)); save(); };
    wrap.append(h('div', { class: 'h' }, 'チームでの役割'));
    wrap.append(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px;margin:4px 0' },
      h('span', { class: 'chip gray' }, sel.dorm ? '寮生' : '自宅生'),
      h('button', { class: 'btn sm' + (w.captain === sel.id ? ' on' : ''), onclick: () => { say(YA.setCaptain(w, sel.id, 'captain')); rerender(); } }, w.captain === sel.id ? 'キャプテン' : 'キャプテンにする'),
      h('button', { class: 'btn sm' + (w.vice === sel.id ? ' on' : ''), onclick: () => { say(YA.setCaptain(w, sel.id, 'vice')); rerender(); } }, w.vice === sel.id ? '副キャプテン' : '副キャプテンにする'),
      sel.nat ? h('span', { class: 'chip trait' }, `代表 ${sel.nat}回`) : null));
    // ポジション変更（15個から選ぶ。向いていない位置にも変えられる）
    const POSG = [['守備', ['CB', 'LB', 'RB', 'LWB', 'RWB']], ['中盤', ['DM', 'CM', 'LM', 'RM', 'AM']], ['攻撃', ['LW', 'RW', 'SS', 'ST']]];
    wrap.append(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px;margin:4px 0' }, h('span', { class: 'sub' }, `登録：${YA.POS_LABEL[sel.main]}／向いているポジション：` + (sel.bestKnown || sel.pos === 'GK' ? YA.POS_LABEL[sel.best] : '？（見る目や試合で分かってきます）')), sel.adapt > 0 ? h('span', { class: 'fit bad' }, `慣れるまで${sel.adapt}週`) : null));
    if (sel.pos !== 'GK') for (const [gn, list] of POSG) wrap.append(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:3px;margin:2px 0' }, h('span', { class: 'sub', style: 'width:30px' }, gn), list.filter((x) => x !== sel.main).map((x) => h('button', { class: 'btn sm', style: 'padding:2px 7px', onclick: () => { const r = YA.changePos(w, sel.id, x); say(r.msg); rerender(); } }, YA.POS_LABEL[x]))));
    // 関係
    const rel = YA.relOf(w, sel.id);
    if (rel.length) wrap.append(h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px' }, h('span', { class: 'sub' }, '関係：'), rel.map((x) => h('span', { class: 'chip ' + (x.k === 'friend' ? 'trait' : 'instr') }, (x.k === 'friend' ? '仲良し ' : 'ライバル ') + x.other.name.split(' ')[0]))));
    wrap.append(msg);
    return wrap;
  };


  // 卒業生のいちばんの勲章（一覧の札に出す）
  YA.alumniHighlight = function (a) {
    const aw = (a.awards || []).map((x) => x.name);
    if (aw.includes('バロンドール')) { const n = aw.filter((x) => x === 'バロンドール').length; return 'バロンドール' + (n > 1 ? `×${n}` : ''); }
    if (a.bdBest && a.bdBest <= 10) return `バロンドール${a.bdBest}位`;
    for (const k of ['ゴールデンシュー（欧州得点王）', 'ヤシン・トロフィー（世界最優秀GK）', 'コパ・トロフィー（21歳以下の最優秀）', 'バロンドール候補（30人）', 'W杯出場', 'アジア年間最優秀選手', '年間MVP', '得点王', 'ベストイレブン', '新人王']) {
      const n = aw.filter((x) => x === k || x.endsWith(' ' + k)).length;
      if (n) return k.replace(/（.*）/, '') + (n > 1 ? `×${n}` : '');
    }
    if (a.bdBest) return `バロンドール${a.bdBest}位`;
    if (a.nat) return `日本代表${a.nat}回`;
    if (a.u21) return 'U-21代表';
    return null;
  };
  // 卒業後の経歴：年ごとのクラブ・リーグ・出場・得点・タイトル・賞
  function alumniCareer(a) {
    const ss = (a.seasons || []).slice().reverse();
    const count = (list) => { const m = {}; for (const x of list) m[x.name] = (m[x.name] || 0) + 1; return Object.entries(m).map(([k, n]) => k + (n > 1 ? ` ×${n}` : '')); };
    V().modal((close) => h('div', { class: 'sheet-in', style: 'flex:none;align-self:center;margin:auto;width:min(720px,97%);max-height:96%;padding:10px 12px;gap:6px;overflow:auto' },
      h('div', { class: 'row', style: 'gap:6px' }, h('span', { class: 'pos ' + a.pos }, YA.POS_LABEL[a.main] || a.pos), h('b', { style: 'font-size:15px' }, a.name), h('span', { class: 'sub' }, (a.status === 'left' ? `${a.year}年目に退団` : `${a.year}年卒`) + (a.age != null ? `・いま${a.age}歳` : '') + (a.retired ? '（' + YA.retireWord(a) + '）' : '')), h('span', { class: 'grow' }), h('button', { class: 'btn sm', onclick: close }, '閉じる')),
      h('div', { class: 'note' }, a.status === 'left' ? '在学中に退団した子です。' : `いま：${a.club || '-'}${a.league ? '（' + a.league + '）' : ''}　卒業時：${a.note || ''}　総合力 ${YA.rate(a.ovr)}（${YA.levelOf(YA.rate(a.ovr))}）`),
      h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px' },
        h('span', { class: 'chip trait' }, a.pos === 'GK' ? `通算 ${a.apps}試合・完封${a.cleans || 0}` : `通算 ${a.apps}試合・${a.goals}得点・${a.assists || 0}アシスト`),
        a.bdBest ? h('span', { class: 'chip trait' }, a.bdBest === 1 ? `バロンドール ${(a.awards || []).filter((x) => x.name === 'バロンドール').length}回` : `バロンドール 最高${a.bdBest}位`) : null,
        a.nat ? h('span', { class: 'chip trait' }, `日本代表 ${a.nat}回` + (a.natGoals ? `・${a.natGoals}得点` : '')) : null,
        a.u21 ? h('span', { class: 'chip gray' }, `U-21代表 ${a.u21}回`) : null,
        a.youthCaps ? h('span', { class: 'chip gray' }, `ユース年代の代表 ${a.youthCaps}回`) : null,
        a.transfers ? h('span', { class: 'chip gray' }, `移籍 ${a.transfers}回`) : null),
      (a.titles || []).length ? h('div', {}, h('div', { class: 'h' }, `タイトル（${a.titles.length}）`), h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px' }, count(a.titles).map((x) => h('span', { class: 'chip trait' }, x)))) : null,
      (a.awards || []).length ? h('div', {}, h('div', { class: 'h' }, '個人の賞・代表'), h('div', { class: 'row', style: 'flex-wrap:wrap;gap:4px' }, count(a.awards).map((x) => h('span', { class: 'chip pers' }, x)))) : null,
      h('div', { class: 'h' }, '年ごとの経歴'),
      ss.length ? h('div', { class: 'plist' },
        h('div', { class: 'pitem', style: 'cursor:default;background:none;font-size:11px;color:var(--sub);font-weight:800' }, h('span', { style: 'width:46px' }, '年'), h('span', { style: 'width:34px' }, '年齢'), h('span', { class: 'grow' }, 'クラブ（リーグ）'), h('span', { style: 'width:36px;text-align:right' }, '出場'), ...(a.pos === 'GK' ? [h('span', { style: 'width:36px;text-align:right' }, '完封'), h('span', { style: 'width:36px' })] : [h('span', { style: 'width:36px;text-align:right' }, '得点'), h('span', { style: 'width:36px;text-align:right' }, 'アシスト')]), h('span', { style: 'width:190px' }, 'タイトル・賞')),
        ss.map((x) => h('div', { class: 'pitem', style: 'cursor:default;font-size:11px' }, h('span', { style: 'width:46px' }, `${x.y}年目`), h('span', { style: 'width:34px' }, `${x.age}歳`), h('span', { class: 'grow', style: 'min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, `${x.club}（${x.league}）`), h('b', { style: 'width:36px;text-align:right' }, x.apps), ...(a.pos === 'GK' ? [h('b', { style: 'width:36px;text-align:right' }, x.cleans != null ? x.cleans : '―'), h('span', { style: 'width:36px' })] : [h('b', { style: 'width:36px;text-align:right' }, x.goals), h('b', { style: 'width:36px;text-align:right' }, x.assists != null ? x.assists : '―')]), h('span', { style: 'width:190px;font-size:11px' }, x.titles.concat(x.awards).join('・') || '―'))))
        : h('div', { class: 'note' }, 'まだ記録はありません。卒業から1年たつと、ここに年ごとの経歴が並びます。'),
    ));
  }

  // ---------- ほか：名鑑・記録・設定 ----------
  function viewMore(main) {
    const w = W();
    const ui = U().app;
    // 卒業生名鑑と実績は系譜タブにまとめた（2026-11-18 ユーザビリティ7：2つのタブに同じ画面があった）。名鑑は系譜タブがここを借りて出す
    // 2026-11-25 画面の構成の作り直し（ユーザー決定）：ショップ・設定・遊び方（用語集も）・引退。
    // クラブ史は記録 → クラブの歴史へ、Bチームは試合前の A／B の切り替えへ移した（記録がクラブ史を借りて出すので 'rec' の中身は残す）
    if (U().app.tab === 'more' && (!ui.mt || ['rec', 'bteam', 'help'].indexOf(ui.mt) >= 0 || (ui.mt === 'alumni' && !(w && w.retired)))) ui.mt = ui.mt === 'help' ? 'howto' : 'set';
    ui.mt = ui.mt || 'set';
    const tabs = h('div', { class: 'tabs' }, [['shop', 'ショップ'], ['set', '設定'], ['howto', '遊び方'], ['ach', '引退']].map(([k, n]) => h('button', { class: 'btn' + (ui.mt === k ? ' on' : ''), onclick: () => { ui.mt = k; rerender(); } }, n)));
    const body = h('div', { class: 'card pbody', style: 'flex:1;min-height:0' });
    if (ui.mt === 'alumni') {
      // 絞り込み：全員・プロ・海外・代表・タイトル
      ui.af = ui.af || 'all';
      // 2026-11-28 機能の整理：殿堂は小タブをやめ、ここの絞り込みに（中身は lineage.js の YA.hallListEl）
      const AF = [['all', '全員'], ['fav', '追っている子'], ['pro', 'プロ'], ['abroad', '海外'], ['nat', '代表'], ['title', 'タイトル・賞'], ['hall', '殿堂'], ['retired', '引退']];
      if (ui.af === 'hall' && YA.hallListEl) {
        body.append(h('div', { class: 'row afrow', style: 'gap:4px;flex-wrap:wrap' }, h('div', { class: 'h grow' }, `卒業生と退団者（${w.alumni.length}人）`), ...AF.map(([k, n]) => h('button', { class: 'btn sm' + (ui.af === k ? ' on' : ''), onclick: () => { ui.af = k; rerender(); } }, n))));
        body.append(h('div', { class: 'scroll', style: 'flex:1;min-height:0;margin-top:4px' }, YA.hallListEl(w)));
        main.append(h('div', { class: 'morev', style: 'flex:1;min-height:0;display:flex;flex-direction:column;gap:6px' }, tabs, body));
        return;
      }
      const pass = (a) => ui.af === 'all' || (ui.af === 'fav' && a.fav) || (ui.af === 'retired' && a.retired) || (ui.af === 'pro' && a.status === 'pro') || (ui.af === 'abroad' && a.abroad) || (ui.af === 'nat' && a.nat > 0) || (ui.af === 'title' && ((a.titles || []).length || (a.awards || []).length));
      ui.aq = ui.aq || '';
      const gens = [...new Set(w.alumni.map((a) => a.year))].sort((x, y) => y - x);
      const al = w.alumni.slice().reverse().filter(pass).filter((a) => (!ui.ay || a.year === ui.ay) && (!ui.aq || a.name.indexOf(ui.aq) >= 0 || String(a.club || '').indexOf(ui.aq) >= 0));
      body.append(h('div', { class: 'row afrow', style: 'gap:4px;flex-wrap:wrap' }, h('div', { class: 'h grow' }, `卒業生と退団者（${w.alumni.length}人）`), ...AF.map(([k, n]) => h('button', { class: 'btn sm' + (ui.af === k ? ' on' : ''), onclick: () => { ui.af = k; rerender(); } }, n))));
      const q = h('input', { type: 'text', value: ui.aq, placeholder: '名前・クラブで探す', style: 'flex:1;padding:5px 8px;border:1px solid #b9c7de;border-radius:8px;font:inherit' });
      q.addEventListener('change', () => { ui.aq = q.value.trim(); rerender(); });
      q.addEventListener('pointerdown', (e) => e.stopPropagation());
      const gs = h('select', { style: 'padding:5px;min-height:34px;border:1px solid #b9c7de;border-radius:8px;font:inherit' }, h('option', { value: '' }, 'すべての代'), ...gens.map((y) => h('option', { value: y, selected: ui.ay === y }, `${y}年目卒`)));
      gs.addEventListener('change', () => { ui.ay = gs.value ? +gs.value : null; rerender(); });
      body.append(h('div', { class: 'row', style: 'gap:5px;margin-top:4px' }, q, gs));
      body.append(h('div', { class: 'note' }, 'タップすると、その後の年表が見られます。追う・連絡する・試合を観に行くもここから。'));
      body.append(h('div', { class: 'plist', style: 'margin-top:5px' }, al.map((a) => {
        const top = YA.alumniHighlight(a);
        return h('button', { class: 'pitem alrow', style: 'align-items:flex-start', onclick: () => (YA.alumniModal ? YA.alumniModal(w, a) : alumniCareer(a)) }, a.fav ? h('b', { style: 'color:#e6a800' }, '◎') : null, h('span', { class: 'pos ' + a.pos }, YA.POS_LABEL[a.main] || a.pos),
          h('div', { class: 'grow', style: 'text-align:left;min-width:0' }, h('b', {}, a.name), h('div', { class: 'note' }, (a.status === 'left' ? '退団' : `${a.year}年卒・${a.age}歳`) + (a.club ? `・${a.club}` : '') + (a.league && a.status !== 'left' ? `（${a.league}）` : '') + (a.retired ? '・引退' : '')), YA.alumniTagline && YA.alumniTagline(a) ? h('div', { class: 'tagline', style: 'font-size:11.5px;color:var(--ink)' }, YA.alumniTagline(a)) : null),
          (a.status === 'pro' || a.status === 'univ') && a.apps > 0 ? h('span', { class: 'sub', style: 'font-size:11.5px;white-space:nowrap' }, `通算${YA.statLine(a, a.pos === 'GK')}`) : null, // 卒業したばかりで0試合の子には出さない
          (a.titles || []).length ? h('span', { class: 'chip trait' }, `タイトル${a.titles.length}`) : null,
          top ? h('span', { class: 'chip pers' }, top) : null,
          h('span', { class: 'chip ' + (a.status === 'pro' ? 'trait' : 'gray') }, a.status === 'pro' ? (a.abroad ? '海外' : 'プロ') : a.status === 'univ' ? '大学' : a.status === 'left' ? '退団' : '社会人'));
      })));
      if (!al.length) body.append(h('div', { class: 'note', style: 'margin-top:6px' }, w.alumni.length ? '当てはまる卒業生はいません。' : '最初の卒業式（1年目の終わり）で、ここに並びます。卒業後も毎年、活躍が更新されます。'));
    } else if (ui.mt === 'rec') {
      body.append(title('主な記録'), h('div', { class: 'row', style: 'flex-wrap:wrap;gap:5px;margin-bottom:6px' }, h('span', { class: 'chip trait' }, `Aチーム ${w.rec.w}勝${w.rec.d}分${w.rec.l}敗`), h('span', { class: 'chip gray' }, `プロ入り ${w.alumni.filter((a) => a.status === 'pro').length}人`), h('span', { class: 'chip gray' }, `代表経験 ${w.alumni.filter((a) => a.nat).length}人`), h('span', { class: 'chip gray' }, `育成基金へ ${w.club.solidarityLast || 0}万円（今年度・連帯貢献金の半分）`)));
      body.append(title('獲得した大会'), ...(w.trophies && w.trophies.length ? w.trophies.map((t) => h('div', { class: 'pitem', style: 'cursor:default' }, h('span', { class: 'chip trait' }, t.rank), h('span', { class: 'nm grow' }, t.name), h('span', { class: 'sub' }, `${t.year}年目`))) : [h('div', { class: 'note' }, 'まだありません')]));
      body.append(title('リーグの履歴'), ...((w.leagueHist || []).slice().reverse().map((x) => h('div', { class: 'pitem', style: 'cursor:default' }, h('span', { class: 'sub', style: 'width:54px' }, `${x.year}年目`), h('span', { class: 'nm grow' }, YA.levelNames(w)[x.level - 1]), h('b', {}, `${x.rank}位（勝点${x.pts}）`)))));
      body.append(title('最近の試合'), ...w.results.slice(-10).reverse().map((r) => h('div', { class: 'pitem', style: 'cursor:default' }, h('span', { class: 'sub', style: 'width:104px;flex:none' }, YA.ywName(r.year, r.week)), h('span', { class: 'nm grow' }, (r.kind ? r.kind + ' ' : '') + r.opp), h('b', { style: `color:${r.gf > r.ga ? '#1a9d57' : r.gf < r.ga ? '#d63a3a' : 'inherit'}` }, `${r.gf}-${r.ga}`))));
      if (YA.recordBookEl) body.append(YA.recordBookEl(w));
    } else if (ui.mt === 'shop') {
      if (YA.shopBlock) YA.shopBlock(body);
    } else if (ui.mt === 'howto') {
      if (YA.howtoEl) body.append(YA.howtoEl());
      if (YA.glossaryEl) body.append(h('div', { class: 'h', style: 'margin-top:10px' }, '用語集'), YA.glossaryEl());
    } else if (ui.mt === 'help') {
      if (YA.glossaryEl) body.append(YA.glossaryEl());
    } else if (ui.mt === 'bteam') {
      YA.bBlock(body);
    } else if (ui.mt === 'ach') {
      YA.achBlock(body, { retireOnly: true });
    } else if (typeof YA.settingsBlock === 'function') {
      YA.settingsBlock(body);
    } else {
      body.append(h('div', { class: 'h' }, '設定'));
      body.append(h('div', { class: 'row', style: 'margin:6px 0' }, h('span', { class: 'grow' }, '試合の自動停止（前半終了・得点・失点・残り15分）'), h('button', { class: 'btn sm' + (ui.autoStop ? ' on' : ''), onclick: () => { ui.autoStop = !ui.autoStop; U().store.set('autoStop', ui.autoStop); rerender(); } }, ui.autoStop ? 'ON' : 'OFF')));
      body.append(h('div', { class: 'h', style: 'margin-top:12px' }, '最初からやり直す'), h('div', { class: 'note' }, '33人も成績も消えて、新しい世界が始まります。'), h('button', { class: 'btn', style: 'margin-top:5px;color:#b02020', onclick: () => YA.confirmBox('本当に最初からやり直しますか', () => { ui.w = YA.newWorld((Date.now() % 90000) + 7); ui.view = 'pre'; ui.pSel = null; ui.tab = 'home'; save(); rerender(); }, { yes: 'やり直す', danger: true, note: '33人も成績も消えて、元に戻せません。' }) }, '最初からやり直す'));
    }
    main.append(h('div', { class: 'morev', style: 'flex:1;min-height:0;display:flex;flex-direction:column;gap:6px' }, tabs, body));
  }

  YA.views = Object.assign(YA.views || {}, { club: viewClub, more: viewMore });
})();
