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
