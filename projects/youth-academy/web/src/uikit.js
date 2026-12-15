// 見た目の部品「夜のスタジアム」（2026-11-28 ユーザー「全体的にボタンとかの質を上げたい、Gemini 使って」→ 方向は夜のスタジアム）。
// 部品の絵は Gemini で作った原本（art/ui_sheet*.jpg）から tool/art/build_uikit.py が切り出し、uikitdata.js の YA.UIKIT に入っている。
// 絵は縁と質感だけに使い、文字は HTML のまま（border-image の9分割で、どの大きさのボタンにも合わせる）。
(function () {
  const YA = (globalThis.YA = globalThis.YA || {});
  const K = YA.UIKIT || {};
  const u = (k) => (K[k] ? `url("${K[k]}")` : 'none');
  // ボタンの台：縁の厚み（絵の px → 画面の px）
  const plate = (k) => `border-style:solid;border-color:transparent;border-image:${u(k)} 18 24 24 24 fill / 8px 10px 10px 10px stretch;background:none`;
  // 2026-12-09 ユーザー「画面もう少し明るくして」→ 紺のまま、地・札・字を一段ずつ明るくした
  const css = `
:root{
  --bg:#0a1530; --paper:#14254a; --ink:#ffffff; --sub:#d3dff5; --line:rgba(214,178,92,.30);
  --gold:#e8c264; --gold-l:#ffe08a; --gold-d:#a8822e; --night:#172a50; --night2:#23406f;
  --shadow:0 3px 10px rgba(0,0,0,.45); --shadow-s:0 2px 6px rgba(0,0,0,.4);
}
html,body{background:var(--bg)}
:root{color-scheme:dark}
::-webkit-scrollbar{width:6px;height:6px}::-webkit-scrollbar-track{background:transparent}::-webkit-scrollbar-thumb{background:rgba(232,194,100,.45);border-radius:3px}
body{background:var(--bg)}
#app{background:inherit}

/* 左の帯：紺の金属と金のアイコン */
#rail{background:var(--paper);box-shadow:inset -1px 0 0 rgba(232,194,100,.45),3px 0 10px rgba(0,0,0,.5)}
#rail .logo{color:var(--gold-l);text-shadow:0 1px 0 #000}
#rail button.tab{color:var(--ink)}
#rail button.tab i.ic{display:block;width:24px;height:24px;font-size:0;background-position:center;background-size:contain;background-repeat:no-repeat;opacity:.85}
#rail button.tab.on{background:linear-gradient(180deg,rgba(232,194,100,.22),rgba(232,194,100,.06));color:#fff;box-shadow:inset 0 0 0 1px rgba(232,194,100,.55),0 0 12px rgba(232,194,100,.18)}
#rail button.tab.on::before{background:linear-gradient(180deg,var(--gold-l),var(--gold-d))}
#rail button.tab.on i.ic{opacity:1;filter:drop-shadow(0 0 4px rgba(247,220,140,.6))}
#rail button.tiphelp i.ic{width:20px;height:20px}
${['home', 'players', 'train', 'match', 'club', 'lineage', 'help', 'more'].map((k) => `#rail i.ic-${k}{background-image:${u('ic_' + k)}}`).join('\n')}

/* カード：濃紺の板＋金の縁（角の飾り）。縁の絵は中身に少し重ねる */
.card{background:var(--paper);border:3px solid transparent;border-image:${u('card')} 34 / 15px stretch;border-radius:10px;box-shadow:0 4px 14px rgba(0,0,0,.45);color:var(--ink)}
/* 試合中・試合後（実況・採点・数字・時計） */
.feed,.mrate,.mstat,.clock,.comm,.logpop{background:var(--paper);border:1px solid rgba(232,194,100,.32);color:var(--ink)}
.feed .fl,.mrate .rrow i,.mrate .rdet small,.mstat .srow,.mstat .sgoals .none,.fcard .tag small,.comm .prev{color:var(--sub)}.feed .fl.key,.fhead,.fbeats,.mrate .rrow,.mstat .srow b,.mstat .shead,.mstat .sgoals,.mrate .rdet b,.comm,.fcard .tag{color:var(--ink)}
.feed .fl b,.fhead b,.comm .min{background:rgba(232,194,100,.22);color:var(--gold-l)}
.fcard{background:rgba(70,130,240,.12);border-color:rgba(110,160,255,.4)}.fcard.ag{background:rgba(214,58,58,.12);border-color:rgba(240,110,100,.45)}
.fcard .tag{background:rgba(255,255,255,.08);border-color:rgba(255,255,255,.14)}
.mrate .rtabs button{background:rgba(255,255,255,.06);color:var(--ink);border-color:rgba(232,194,100,.25)}
.mrate .rtabs button.on{background:linear-gradient(180deg,var(--gold-l),var(--gold));color:#3a2700;border-color:var(--gold)}
.mrate .rrow.on,.mrate .rdet{background:rgba(232,194,100,.1)}
.mrate .rrow b.hi{color:#5fd98f}.mrate .rrow b.lo{color:#ff8a7a}
.mstat .sgoals .ag{color:#ff8a7a}
.scoreboard,.res-score,.speeds{background:linear-gradient(180deg,#1a2f57,#0b1630);border:1px solid rgba(232,194,100,.45)}
.tag{background:#1e3560;color:var(--ink)}
.tl .it.goal{background:rgba(232,194,100,.16);border-color:rgba(232,194,100,.5)}.tl .it.ogoal{background:rgba(214,58,58,.16);border-color:rgba(240,110,100,.45)}
.msglog{color:var(--ink)}.msglog div{background:rgba(80,140,240,.14)}
.nsay{background:rgba(232,194,100,.14);color:#f3e6c0}
.aptchip{background:rgba(255,255,255,.06)}.aptchip.cur{background:rgba(232,194,100,.2)}.aptchip.best{background:rgba(60,200,120,.18)}
.gline.tip{background:rgba(232,194,100,.12)}
.ovstats>div{background:rgba(255,255,255,.05)}.ovstats b{color:var(--gold-l)}
.stars .on{color:var(--gold-l)}.stars .mid{color:#c3cde0}.stars .off{color:#8794b3}
/* 黄色の札の上の星（伸びしろ）は濃い字のまま */
.chip .stars .on{color:#3a2700}.chip .stars .mid{color:#8a6a1a}.chip .stars .off{color:rgba(58,39,0,.6)}
.np-item{color:#1b1712}
/* 2026-12-14 ユーザー「文字読みにくい」「色合いも」→ 濃い紺の無地・白い字・字を一段大きく（案A）。位置の札は字とのちがいが出る色に */
.pos.GK{background:#ffb648;color:#2b1700}.pos.DF{background:#1f62b8}.pos.MF{background:#0f7a3c}.pos.FW{background:#c2362f}
::placeholder{color:#c3cde0;opacity:1}
.fit.mid{background:rgba(255,255,255,.12);color:var(--ink)}.fit.good{background:rgba(60,200,120,.2);color:#7fe0a6}.fit.bad{background:rgba(214,58,58,.22);color:#ff9a8c}

/* 板の中の板は飾りを付けず細い線だけ（金の縁が重なって重たくならないように） */
.card .card,.pbody .card,.sheet-in .card{border:1px solid rgba(232,194,100,.24);border-image:none;background:#1d3260;box-shadow:none}
.h{color:var(--gold-l)}
.sub,.note{color:var(--sub)}

/* 板の中の板の行は、板と同じ色で境目が消えるので少し明るく */
.card .card .pitem,.card .card .rolecard,.ovsec .pitem{background:#2a4277}
/* ボタン：絵の台。ふつう＝紺、決める＝金、青、取り返せない＝赤 */
.btn{${plate('btn_navy')};color:#eef3ff;box-shadow:none;text-shadow:0 1px 1px rgba(0,0,0,.6)}
.btn:active{border-image-source:${u('btn_navy_on')};transform:translateY(1px);box-shadow:none}
.btn.pri{border-image-source:${u('btn_gold')};color:#1a1000;text-shadow:none;font-weight:800;box-shadow:none} /* 金の台に茶色の字と明るい影でにじんで読みにくかった（12-15） */
.btn.pri:active{border-image-source:${u('btn_gold_on')};box-shadow:none}
.btn.blue,.btn.on{border-image-source:${u('btn_blue')};color:#fff;box-shadow:none}
.btn.blue:active,.btn.on:active{border-image-source:${u('btn_blue_on')}}
.btn.danger{border-image-source:${u('btn_red')};color:#fff;box-shadow:none}
.btn.danger:active{border-image-source:${u('btn_red_on')};box-shadow:none}
.btn.sm{border-image-width:7px 9px 9px 9px}
.btn[disabled]{opacity:.38;filter:saturate(.4)}

/* 小タブ：札の形。選んでいるものは金 */
.tabs .btn{border-image:${u('tab_off')} 14 40 4 40 fill / 6px 14px 2px 14px stretch;color:var(--ink)}
.tabs .btn.on{border-image-source:${u('tab_on')};color:#3a2700;text-shadow:none}
.tabs .btn:active{transform:none}

/* 一覧の行・小さな箱：夜の色に */
.pitem,.rolecard,.ovsec,.tl .it,.opp{background:#1d3260;color:var(--ink)}
.pitem.on,.rolecard.on,.opp.on{background:rgba(232,194,100,.14);border-color:var(--gold)}
.pitem .num,.rolecard b,.opp b,.ovh,.tl .m,.tl .tx .nm,.aptchip{color:var(--gold-l)}
.tut{background:linear-gradient(90deg,rgba(232,194,100,.16),rgba(232,194,100,.05));border:1px solid rgba(232,194,100,.45);color:#f3e6c0}
.tut.coach{background:linear-gradient(90deg,rgba(80,140,240,.2),rgba(80,140,240,.06));border-color:rgba(120,170,255,.45);color:#dce8ff}
.insight{background:rgba(232,194,100,.12);color:var(--ink)}
.insight.bad{background:rgba(214,58,58,.16)}
.bar{background:rgba(255,255,255,.1)}
.sheet{background:rgba(3,8,18,.7)}
.sheet-in{background:var(--paper);border:1px solid rgba(232,194,100,.35)}
.subdot{box-shadow:0 0 0 2px #172a50}
[data-tip]{text-decoration-color:rgba(255,255,255,.35)}

.card.todo{border:1px solid rgba(232,194,100,.5)!important;border-image:none!important}
.card.todo .pitem{border:1px solid rgba(232,194,100,.22)}
.card.kband{border-image-width:10px}
/* 直に書いた紺の字（color:var(--navy)）は金の字に */
#main [style*="color: var(--navy)"]:not(.chip):not(.pos),.sheet [style*="color: var(--navy)"]:not(.chip):not(.pos){color:var(--gold-l)!important}
`;
  YA.UIKIT_CSS = css;

  // 画面の中で直に書いた色（style="background:#fff8e1;color:#7a5a00" など）を夜の色に読み替える。
  // 明るい地 → 同じ色合いの暗い地、暗い字 → 同じ色合いの明るい字。色の意味（黄＝注意・赤＝危ない）は残る。
  // 札・位置の印・新聞の紙面・選手の目の白い吹き出しなど、明るいままの部品は外す。
  const KEEP = '.np,.np-win,.chip,.pos,.fit,.gtag,.kzthink,.kzopt,.kzsay,.kzs-in,.face,.emb,svg,canvas,.btn,.subdot,.tdot,.dot,.bar';
  const rgb = (s) => { const m = /rgba?\(\s*(\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?/.exec(s || ''); return m ? [+m[1], +m[2], +m[3], m[4] == null ? 1 : +m[4]] : null; };
  const hsl = ([r, g, b]) => { r /= 255; g /= 255; b /= 255; const mx = Math.max(r, g, b), mn = Math.min(r, g, b); let h = 0, s = 0; const l = (mx + mn) / 2; if (mx !== mn) { const d = mx - mn; s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn); h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; h *= 60; } return [h, s, l]; };
  const lum = ([r, g, b]) => (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  function nightOne(el) {
    if (!el.style || !el.getAttribute('style') || el._nt === el.getAttribute('style')) return;
    if (el.closest && el.closest(KEEP)) return;
    const st = el.style;
    const bg = rgb(st.backgroundColor);
    if (bg && bg[3] > 0.3 && lum(bg) > 0.72) {
      const [h, s] = hsl(bg);
      st.backgroundColor = s < 0.15 ? 'rgba(255,255,255,.06)' : `hsla(${Math.round(h)},${Math.round(Math.min(60, s * 70))}%,40%,.22)`;
    }
    const bc = rgb(st.borderColor);
    if (bc && lum(bc) > 0.6) { const [h, s] = hsl(bc); st.borderColor = s < 0.15 ? 'rgba(255,255,255,.14)' : `hsla(${Math.round(h)},${Math.round(Math.min(70, s * 80))}%,55%,.45)`; }
    const fg = rgb(st.color);
    if (fg && lum(fg) < 0.5) { const [h, s] = hsl(fg); st.color = s < 0.15 ? 'var(--ink)' : `hsl(${Math.round(h)},${Math.round(Math.min(85, s * 100))}%,74%)`; }
    el._nt = el.getAttribute('style');
  }
  YA.nightify = function (root) {
    if (!root || !root.querySelectorAll) return;
    if (root.nodeType === 1) nightOne(root);
    root.querySelectorAll('[style]').forEach(nightOne);
  };

  if (typeof document !== 'undefined' && document.head && !document.getElementById('uikit')) {
    const st = document.createElement('style');
    st.id = 'uikit';
    st.textContent = css;
    document.head.append(st);
    if (typeof MutationObserver !== 'undefined') {
      const mo = new MutationObserver((list) => { for (const r of list) for (const n of r.addedNodes) if (n.nodeType === 1) YA.nightify(n); });
      const go = () => { mo.observe(document.body, { childList: true, subtree: true }); YA.nightify(document.body); };
      if (document.body) go(); else document.addEventListener('DOMContentLoaded', go);
    }
  }
})();
