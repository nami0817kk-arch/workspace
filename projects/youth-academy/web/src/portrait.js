// 縦画面（2026-12-04 ユーザー「縦画面の方が人気みたい」→「おすすめ」＝縦だけにする）。
// 横 844×390 で作った画面を、縦 390×844 で使えるように並べ替える。左の縦の帯は下のタブの帯に、2〜3列は1列に積む。
// 縦か横かは画面の向き（orientation）で決める。アプリは縦に固定する（Flutter 側）。
(function () {
  const YA = (globalThis.YA = globalThis.YA || {});
  const css = `
@media (orientation:portrait){
  /* 外枠：下にタブの帯（親指で押せる高さ）。上は端末の安全域 */
  #app{flex-direction:column}
  #main{order:1;padding:calc(6px + var(--sat)) calc(8px + var(--sar)) 6px calc(8px + var(--sal))}
  #rail{order:2;width:auto;height:auto;flex:none;flex-direction:row;gap:0;align-items:stretch;padding:2px calc(2px + var(--sar)) calc(2px + var(--sab)) calc(2px + var(--sal));
    background:linear-gradient(180deg,#13254a,#081226);box-shadow:inset 0 1px 0 rgba(232,194,100,.5),0 -4px 12px rgba(0,0,0,.55)}
  #rail .logo{display:none}
  #rail button.tab{flex:1;min-width:0;margin:2px 1px;min-height:52px;padding:5px 0 3px;font-size:10.5px;border-radius:10px}
  #rail button.tab i.ic{width:26px;height:26px}
  #rail button.tab.on::before{left:10px;right:10px;top:-2px;bottom:auto;width:auto;height:3px;border-radius:0 0 3px 3px}
  #rail button.tiphelp{margin-top:0!important;min-height:52px!important}
  #rail .tdot{right:calc(50% - 16px)}

  /* ホーム：上から お知らせ → 週と大きなボタン・今週の試合 → やり残し → 課題の5人 */
  .home{overflow-y:auto;-webkit-overflow-scrolling:touch}
  .home-wrap{flex-direction:column;flex:none!important;min-height:auto!important}
  .home-left,.home-mid{width:auto!important;min-width:0!important;flex:none!important;overflow:visible!important}
  .home .kband{display:grid!important;grid-template-columns:1fr 1fr;gap:6px!important;overflow:visible!important}
  .home .kband>:first-child{grid-column:1 / -1}
  .home .kband>span.sub{grid-column:1 / -1;white-space:normal}
  .home .kband .kfree{max-width:none!important}
  .home .kband>*{min-width:0}

  /* ===== 選手・練習（担当A がここに書く） ===== */
  /* 外枠の直し（担当A が見つけた）：縦の flex で #main の min-height が auto のままだと、中のスクロール欄（選手の一覧・練習の個人の表）が
     中身の高さまで伸び、下のタブの帯が画面の外（y=2387）へ押し出されていた。0 にして画面の高さに収める */
  #main{min-height:0}
  /* 選手の一覧：1人1枚のカード（DOM は views.js の viewPlayers）。並べ替えの札は折り返す */
  .ptable .prow{min-height:auto!important}
  .ptable .prow .face,.ptable .prow img{flex:none}
  .plhead .btn{flex:none}
  /* 詳しい画面：小タブ4つは横1列で同じ幅、押せる高さ */
  .ptabs{display:grid!important;grid-template-columns:repeat(3,minmax(0,1fr));gap:3px!important;overflow:visible!important;flex:none}
  .ptabs .btn{min-width:0!important;min-height:38px!important;padding:0 2px!important;font-size:12px!important;white-space:normal!important;line-height:1.15;justify-content:center;text-align:center}
  .pdetail{overflow-y:auto;-webkit-overflow-scrolling:touch}
  /* プロフィール：1列に積んだので、横画面で1行に切っていた文は折り返して全部読む */
  .pprof .ovsec,.pprof .ovsec *{white-space:normal!important;text-overflow:clip!important}
  .pprof .ovsec{overflow:visible!important}
  .pprof .phid{flex-wrap:wrap!important}
  .pprof .ovstats1,.pprof .ovchips1,.pprof .ovinfo,.pprof .ovtext{overflow:visible!important;display:block}
  .pdetail .abtable{gap:0 10px!important}
  .pdetail .abrow{font-size:12px!important;line-height:1.6!important}
  .pdetail .abrow span{overflow:visible!important;text-overflow:clip!important}
  /* コーチの報告：長所と課題・事情・伸びの札は折り返す */
  .prep .ovpc>*{white-space:normal!important;overflow:visible!important}
  .prep .pbg>div:last-child{display:block!important;-webkit-line-clamp:unset!important;overflow:visible!important}
  .prep .pgrowth>div{flex-wrap:wrap;white-space:normal!important}
  .prep .pcond .sub{white-space:normal!important}
  .prep .ppos>div{white-space:normal!important}
  .prep .pfoot>*{min-width:0}
  .prep .btn.sm{min-height:34px!important}
  /* 育成：面談と過ごすは縦に、働きかけは2列の札 */
  .ptalk .btn{min-height:40px!important}
  /* 練習：帯は折り返す。下の「この週で行く」の帯は残す */
  .ttabs{flex:none}
  .ttabs .btn{min-height:36px!important}
  .bulk .btn,.trbody .card .btn.sm{min-height:34px}
  .trfoot{flex:none}

  /* ===== 選手・練習 ここまで ===== */



  /* ===== 試合（担当B がここに書く） ===== */
  /* 試合前：上に A/B とキックオフ・結果まで、その下に今週の相手。ボードは縦長のピッチ（ui.js の boardEl が縦に描く）を幅いっぱい、
     その下に小タブの中身。画面全体を縦にスクロールする（中の欄は伸ばしたまま） */
  #main{min-height:0} /* 縦の flex で中身の高さまで伸び、下のタブの帯が画面の外へ押し出されていた */
  .pre{overflow-y:auto;overflow-x:hidden;-webkit-overflow-scrolling:touch}
  .pre>*{flex:none}
  .pre-top{flex-wrap:wrap}
  .pre-top .abtog{order:1;align-self:stretch!important}
  .pre-top .abtog .btn{min-height:40px}
  .pre-top .kick{order:2;flex:1;flex-direction:row;gap:6px;min-width:0}
  .pre-top .kick .btn{min-height:40px;margin-left:0!important}
  .pre-top .opp{order:3;flex:1 1 100%}
  .pre-body{flex-direction:column;flex:none;min-height:auto}
  .boardwrap{width:auto;min-width:0;max-width:none}
  .board.tall{flex:none;width:100%;aspect-ratio:74 / 64.35} /* ui.js の TALL_K=0.65 に合わせる */
  .boardwrap .fm-row{flex-wrap:nowrap}
  .boardwrap .fm-row .btn{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .pre .panel{flex:none;min-height:auto}
  .pre .panel>.pbody{flex:none;overflow:visible}
  /* 役割の担当：キッカー・キャプテン と PK 戦の順番 の2列を縦に（選ぶ欄の字が切れていた） */
  .setcols{flex-direction:column;align-items:stretch!important}
  .setcols .pkrow{grid-template-columns:repeat(4,minmax(0,1fr))!important}
  /* 相手の先発は1列に（2列だと特性が「足元…」と切れていた） */
  .opplist{grid-template-columns:1fr!important}
  /* 押す所は高さ34px以上（PK の順番・型・選ぶ欄が28〜32px だった） */
  .pre .pbody .btn,.sheet .pbody .btn{min-height:36px!important}
  .pre .pbody select,.sheet .pbody select{min-height:36px!important;height:auto!important}

  /* 試合中（実況の文字だけ。図は出さない）：上の帯を2段（スコア・時計・止める ／ 速さ・自動停止・結果まで）、
     その下に実況の流れを大きく、いちばん下に採点（左）と試合の数字（右）を並べる。どの欄も中でスクロール */
  .play .topbar{flex-wrap:wrap;height:auto;row-gap:5px}
  .play .topbar .scoreboard{order:1;flex:1 1 0!important;min-width:0;height:36px;justify-content:center}
  .play .topbar .clock{order:2;height:36px}
  .play .topbar>.btn.pri{order:3;min-height:36px!important}
  .play .topbar>.grow{order:4;flex:1 1 100%!important;height:0}
  .play .topbar .speeds{order:5;flex:1;min-width:0}
  .play .topbar .speeds button{flex:1;min-width:0;padding:0 2px}
  .play .topbar>:nth-child(6){order:6;flex:none} /* 自動停止 */
  .play .topbar>:nth-child(3){order:7;flex:none} /* 結果まで（止めるから離す） */
  .stage.text{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);grid-template-rows:minmax(0,1fr) 300px;gap:6px}
  .stage.text .feed{grid-column:1 / -1;min-height:0}
  .stage.text .mrate,.stage.text .mstat{width:auto;min-width:0;min-height:0}
  .mrate .rtabs button{min-height:36px}
  /* 止めたときのパネル：上に理由・交代の残り・再開、続けて布陣ボード（縦）と小タブの中身。パネル全体を縦にスクロール */
  .sheet-in{overflow-y:auto;overflow-x:hidden;-webkit-overflow-scrolling:touch}
  .sheet-in>*{flex:none!important}
  .sheet-top{flex-wrap:wrap;row-gap:4px}
  .sheet-top .reason{flex:1 1 100%;color:var(--gold-l)} /* 紺の字が夜の地に沈んで読めなかった */
  .sheet-top .chip{margin-right:auto}
  .sheet-top>.btn{min-height:40px}
  .sheet-body{flex-direction:column;flex:1 1 0%!important;min-width:0;min-height:auto!important} /* 包みの div が横の flex なので幅はここで決める */
  .sheet .board.tall{width:min(100%,calc(52vh * 74 / 64.35));align-self:center} /* 止めたときは小タブの中身が早く見えるよう少し小さく */
  .sheet .panel{flex:none;min-height:auto}
  .sheet .panel>.pbody{flex:none;overflow:visible}
  /* 交代：下げる選手（ピッチ）と入れる選手（ベンチ）を上下に（2列だと名字が1字に切れていた） */
  .subcols{flex-direction:column;align-items:stretch!important}
  .subcols>.plist{width:100%}
  .sheet .pbody>.row:has(+ .subcols){position:sticky;top:-6px;z-index:3;background:var(--paper);padding:4px 0;margin:-4px 0 0} /* 選んでから押す「交代する」をいつも見える所に */

  /* 試合後：上のスコアは幅いっぱい、その下に結果とホームへのボタン */
  .res-top{flex-wrap:wrap;row-gap:6px}
  .res-score{flex:1 1 100%;justify-content:center;min-width:0;padding:6px 12px}
  .res-score span{min-width:0;flex:0 1 auto;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-weight:800}
  .res-score b{flex:none;white-space:nowrap}
  .res-top>.btn{min-height:40px}
  /* 新聞（paper.js の .np）：縦の紙面に組み直す。見出し → 写真とスコア → 記事（2段組）→ 採点の表 → ほかの会場（小さな記事） */
  .np-main{display:flex;flex-direction:column;gap:8px}
  .np-left{border-right:0;padding-right:0;border-bottom:1px solid #b9ad95;padding-bottom:7px;order:1}
  .np-mid{display:contents}
  .np-body{order:2;font-size:12.5px;line-height:1.55}
  .np-side{order:3;border-left:0;padding-left:0;border-top:1px solid #b9ad95;padding-top:6px}
  .np-smalls{order:4;border-top:1px solid #b9ad95;padding-top:6px;display:flex;flex-direction:column;gap:4px;font-size:12px;line-height:1.5}
  .np-photo{gap:10px}
  .np-face,.np-face img{width:96px;height:96px}
  .np-sc b{font-size:34px}
  .np-sc small{font-size:12px;white-space:normal}
  .np-sub{font-size:12.5px}
  .np-rr{grid-template-columns:30px minmax(0,1fr) 34px minmax(0,1.3fr);font-size:12.5px;line-height:1.5}
  .np-rr small{font-size:11.5px}
  .np-bh{font-size:12px}
  .np-mast{flex-wrap:wrap;row-gap:2px}
  .np-date{flex:1 1 100%;margin-left:0;white-space:normal}
  /* 概要：右の欄（気づき）も幅いっぱい */
  .res-body .pbody>div>div[style*="width:300px"]{width:auto!important;flex:1 1 100%}
  /* 選手：1人を2行に（上＝位置・名前・分・採点、下＝パス・シュート・タックル・カット・セーブ・札）。見出しも同じ並び */
  .plpane .plhd,.plpane .plrows>.pitem{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:1px 2px;align-items:baseline}
  .plpane .plhd>*,.plpane .plrows>.pitem>*{width:auto!important;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .plpane .plhd>:nth-child(1){grid-area:1 / 1 / 2 / 5;text-align:left}
  .plpane .plhd>:nth-child(2),.plpane .plrows>.pitem>:nth-child(3){grid-area:1 / 6}
  .plpane .plhd>:nth-child(3),.plpane .plrows>.pitem>:nth-child(4){grid-area:1 / 7}
  .plpane .plhd>:nth-child(4),.plpane .plrows>.pitem>:nth-child(5){grid-area:2 / 1 / 3 / 3}
  .plpane .plhd>:nth-child(5),.plpane .plrows>.pitem>:nth-child(6){grid-area:2 / 3 / 3 / 5}
  .plpane .plhd>:nth-child(6),.plpane .plrows>.pitem>:nth-child(7){grid-area:2 / 5}
  .plpane .plhd>:nth-child(7),.plpane .plrows>.pitem>:nth-child(8){grid-area:2 / 6}
  .plpane .plhd>:nth-child(8),.plpane .plrows>.pitem>:nth-child(9){grid-area:2 / 7}
  .plpane .plhd>:nth-child(9),.plpane .plrows>.pitem>:nth-child(10){grid-area:1 / 5}
  .plpane .plrows>.pitem>:nth-child(1){grid-area:1 / 1;justify-self:start}
  .plpane .plrows>.pitem>:nth-child(2){grid-area:1 / 2 / 2 / 5;font-size:12.5px!important}
  .plpane .plrows>.pitem>:nth-child(4){font-size:13px!important}
  .plpane .plhd>*{font-size:10.5px!important;letter-spacing:-.3px}
  .exppane .pitem{flex-wrap:wrap;row-gap:2px}
  /* チームと流れ：数字の比較 → 見どころと実況 を縦に */
  .tfpane{flex-direction:column;height:auto!important}
  .tfpane>div{width:auto!important;overflow:visible!important;padding-right:0!important}

  /* 覚醒の演出・課題の場面（finish.js の .fxov）：狭い幅で字が収まるように。特性は札と名前を2段、課題の場面は顔を上に */
  .awk-in{max-width:100%}
  .awk-form{font-size:22px;line-height:1.3}
  .awk-trait{flex-direction:column;align-items:center;gap:2px;font-size:17px}
  .awk-say{max-width:100%}
  .awk-say span{font-size:15px}
  .kzs-in{flex-direction:column;align-items:stretch;text-align:center;gap:8px;padding:14px;border-left:0;border-top:6px solid #f0a020;max-width:100%}
  .kzs.gaveup .kzs-in{border-top-color:#7a8aa6}
  .kzs-in .face{align-self:center}

  /* 選手の目（kizuki.js の .kzbox）：上の帯は2段、上にピッチの図（縦に伸ばした 500×440）を幅いっぱい、
     下に顔・心の声・コーチの一言・A〜D。結果の画面（「見えた。」）も同じ並び。箱の中を縦にスクロール */
  .kzbar{flex-wrap:wrap;height:auto;min-height:32px;row-gap:2px;padding:5px 10px;white-space:normal}
  .kzbar .kztn{max-width:120px;white-space:nowrap}
  .kzbar .kzstop{margin-left:0;flex:1 1 100%;white-space:normal;text-align:center}
  .kzmain{flex-direction:column;overflow-y:auto;overflow-x:hidden;-webkit-overflow-scrolling:touch}
  .kzpitch{flex:none;width:100%;aspect-ratio:500 / 440}
  .kzpitch .kznm{font-size:15px}
  .kzpitch .kzlt{font-size:17px}
  .kzside{width:auto!important;flex:none;overflow:visible}
  .kzopt{min-height:42px;font-size:13.5px}
  .kzres{flex:none;overflow:visible}
  .kzlockmsg{position:static;flex:none;margin:0 8px;max-width:none} /* 下の A〜D を隠さないよう、箱のいちばん下に */

  /* ===== 試合 ここまで ===== */



  /* ===== クラブ・記録・ほか・窓（担当C がここに書く） ===== */
  /* 外枠の高さ：#main が中身の高さまで伸びて下のタブの帯が画面の外へ押し出されていた。中の .pbody がスクロールする */
  #main{min-height:0}

  /* 群（クラブ・人・大会 など）と小タブ：横1列だと 390 に入らない。群を1段目、小タブを2段目に、どちらも幅いっぱいに割る */
  .ctabs,.ltabs{flex-wrap:wrap;overflow:visible!important;row-gap:4px}
  .ctabs>.grps,.ltabs>.grps{flex:1 1 100%!important;margin-right:0!important}
  .ctabs>.grps>.btn,.ltabs>.grps>.btn{flex:1!important;min-height:34px}
  .ctabs>.btn,.ltabs>.btn{flex:1 1 0;min-width:0;min-height:34px;padding-left:4px;padding-right:4px;white-space:nowrap}
  .ltabs>span{display:none}
  .morev>.tabs{overflow:visible}
  .morev>.tabs>.btn{flex:1 1 0;min-width:0;min-height:34px;padding-left:4px;padding-right:4px}

  /* 左右2列 → 縦に積む（クラブの概要・予算と施設・トップ・スタッフ・スカウト・順位表、記録のクラブの歩み・実績と図鑑） */
  .cols2,.lcols{flex-direction:column;align-items:stretch!important}
  .cols2>div,.lcols>div{width:100%;flex:none!important}
  /* 記録の2列は左右それぞれがスクロールしていた。縦では外の .pbody 1つでスクロールする */
  .linv>.pbody div[style*="min-height:0"]{flex:none!important;min-height:auto!important}
  .linv>.pbody .scroll{overflow:visible!important}
  .morev>.pbody .scroll{flex:none!important;min-height:auto!important;overflow:visible!important}

  /* クラブ：ポジション別の人数は 15 列 → 8 列の2段 */
  .pcgrid{grid-template-columns:repeat(8,1fr)!important}

  /* 新しく始める：指導者を作る・クラブを選ぶの2列 → 縦。画面全体が1つでスクロールする */
  .ngview{overflow-y:auto;-webkit-overflow-scrolling:touch;padding-bottom:calc(10px + var(--sab))}
  .ngview>.nghead{flex-wrap:wrap;flex:none;position:sticky;top:0;z-index:2}
  .ngview>.nghead>.h{flex-basis:100%}
  .ngview>.nghead>.btn{flex:1}
  .ngcols{flex-direction:column;flex:none!important;min-height:auto!important}
  .ngcols>.pbody{flex:none!important;overflow:visible}
  .ngpts{grid-template-columns:1fr!important}

  /* クラブ：入団の時期の3枚は、名前と札を縦に */
  .seasongrid .row{flex-direction:column;align-items:flex-start;gap:2px}
  /* 順位表（ユースのリーグ・トップのリーグ）：分と敗の列を外し、クラブ名に幅を回す */
  .clubv .tcol.c1,.clubv .tcol.c2{display:none}
  .clubv .tcol{width:30px!important}

  /* 見出しと絞り込みの札が1行のとき、見出しが縦に潰れていた（名鑑・実績）。見出しを1行に取る */
  .linv .row[style*="flex-wrap"]>.h.grow,.morev .row[style*="flex-wrap"]>.h.grow{flex-basis:100%}
  /* 名鑑の1行：名前と経歴を幅いっぱいに、通算・札は次の行へ */
  .alrow{flex-wrap:wrap;row-gap:3px}
  .alrow>.grow{flex:1 1 calc(100% - 72px)!important}
  .alrow>.grow~*{margin-left:auto}
  .alrow>.grow~*~*{margin-left:0}
  .linv .pitem .nm.grow{min-width:0;white-space:normal}
  /* 設定 → お知らせの重さ：2列 → 1列 */
  .ntgrid{grid-template-columns:1fr!important}
  /* 遊び方：左の章の列 → 上に3列の札、下に中身 */
  .howto{flex-direction:column;align-items:stretch!important}
  .howto>.col{width:auto!important;display:grid!important;grid-template-columns:repeat(3,minmax(0,1fr));gap:4px!important}
  .howto>.col>.btn{min-height:34px;padding-left:5px;padding-right:5px;white-space:normal;line-height:1.2}

  /* 経歴のページ（YA.careerPage）：年ごとの成績は横スクロールの表だった。1年を2〜3行に畳む */
  .cpstats{overflow:visible!important}
  .cpstats>.plist{min-width:0!important}
  .cpstats .pitem{flex-wrap:wrap;row-gap:1px}
  .cpstats .cphead .cpclub,.cpstats .cphead .cptitle{display:none}
  .cpstats .cprow .cpclub{order:10;flex:1 1 100%!important;white-space:normal!important;color:var(--sub)}
  .cpstats .cprow .cptitle{order:11;flex:1 1 100%!important;width:auto!important}
  .cpstats .cprow .cptitle.none{display:none}
  /* ユース時代の成績（大会ごと。records.js）：大会の列を残りの幅に。342px あって 338px の枠から少しはみ出していた */
  .comptbl{overflow-x:visible!important}
  .comptbl .row>span:nth-child(2){width:auto!important;flex:1 1 0!important;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}

  /* 窓：幅は画面いっぱい近くまで。中身が長ければ窓の中でスクロール */
  .sheet .sheet-in{max-width:100%}
  /* 出来事の窓：左に人と台詞・右に選ぶボタン → 上に人と台詞、下に選ぶボタン。窓ごとスクロール */
  .evbox{overflow-y:auto;max-height:94%!important}
  .evcols{flex-direction:column;flex:none!important;min-height:auto!important}
  .evcols>.scroll{flex:none!important;min-height:auto!important;overflow:visible!important}
  .evcols .btn{min-height:40px}
  /* ガイドの窓：見出しと2つのボタンを2段に */
  .guide>.ghead{flex-wrap:wrap;row-gap:6px}
  .guide>.ghead>.h.grow{flex:1 1 60%}
  .guide>.ghead>.btn{flex:1 1 40%;min-height:36px}
  /* 課題を出す窓：10の札は2列のまま、押しやすい高さに */
  .kpick .kcard{min-height:64px!important}
  .kpick .kcard>.row{flex-wrap:wrap;row-gap:2px}
  .kpick .kcard>.row>b{white-space:nowrap}
  /* オリジナル選手を作る窓（shop.js）：特性・性格の札も押す所なので34px以上 */
  .origmk button{min-height:34px!important}
  /* 窓の中の大きな選ぶボタン（指導者としての成長など）：右端の「10 → 11」を折り返さない */
  .sheet-in>.btn>b:last-child{white-space:nowrap;flex:none}
  /* 記録・クラブの押せる行は34px以上に */
  .linv button.pitem,.clubv button.pitem,.morev button.pitem{min-height:36px!important}
  .kpick .kopt{min-height:44px!important;white-space:normal}

  /* ===== クラブ・記録・ほか・窓 ここまで ===== */
  .home .nbar{white-space:normal}
}`;
  YA.PORTRAIT_CSS = css;
  if (typeof document !== 'undefined' && document.head && !document.getElementById('portrait')) {
    const st = document.createElement('style');
    st.id = 'portrait';
    st.textContent = css;
    document.head.append(st);
  }
})();
