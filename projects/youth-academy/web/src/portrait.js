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
  .home .kband>*{min-width:0}

  /* ===== 選手・練習（担当A がここに書く） ===== */

  /* ===== 選手・練習 ここまで ===== */



  /* ===== 試合（担当B がここに書く） ===== */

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
