# 陣形の勇者（仮題）

ヴァンパイアサバイバーズ×デッキのゲームの試作を、iPhone の TestFlight で遊ぶための入れ物。
ゲーム本体は HTML の試作（`assets/game/index.html`）で、Flutter の WebView で全画面に開くだけ。
作りは `projects/tounoishi` を写した（法務ページはまだ無い）。

- ゲーム本体の正: 公開リポジトリの外の `dev/game-assets/shokan/`（`index-v31.html` を直し、`gemini/build.py` で `index.html` を作る）。
  直したら `python tool/sync_game.py <index.html>` で assets へ写す。試作ページ（Artifact）は作らず、直接 TestFlight に上げる（2026-12-17 ユーザー指示）
- 保存: ゲームの localStorage（`shokan-yamafuda-v2` と `shokan-mute`）を、同梱 HTML の頭の仕掛けが
  `ShokanStore` でアプリ側にも渡す。起動時に戻す（`lib/main.dart`）。名前を変えたら `storeKeys`・`tool/sync_game.py`・テストの3か所
- バンドルID: `com.namiki.shokan`。プロファイルは Secrets の `SHOKAN_IOS_PROVISIONING_PROFILE_BASE64`
- TestFlight へ: `pubspec.yaml` の `+N` を上げて master へ →
  `gh workflow run shokan-ios-release.yml --repo nami0817kk-arch/workspace --ref master -f upload_to_testflight=true`
- テストは CI（`shokan-ci.yml`）。WebView は動かせないので、同梱物と保存の窓口の約束を確かめる

## 広告と課金（0.16.0 から。塔の意志を写したもの。触る前に `docs/app-pitfalls.md` を読む）

- 2026-12-19 決定: 課金は非消耗型1つ「広告を消す」（370円、`com.namiki.shokan.removeads`）だけ。全画面広告は2か所だけ：1周の結果を出す前（`gameOver` の `appInter('end',…)`）と、4戦目に勝ったあと道を選ぶ前（`endBattle` の `appInter('mid',nextLeg)`）。前の広告から3分あける（`INTER_GAP`）。バナー・リワード・ATT は入れない
- Dart 側: `lib/monetization/`（ad_service・purchase_service・monetization）と `lib/game/bridge.dart`。購入の受け取りは `onDelivered` の1か所
- ゲームとの約束: 窓口は JS チャンネル `ShokanApp`（無ければブラウザとみなし何もしない）。ゲームから `{type:'inter',at:'end'|'mid'}`・`prepInter`（戦いの開始）・`buy`・`restore`・`refresh`。アプリから `shkSetApp({adFree,price,canBuy,storeOk,msg?})`・`shkAdShowing()`・`shkInterDone()`。タイトルの `#tshop` に「広告を消す」「購入を復元」
- AdMob の ID は既定で Google のテスト用。本番は iOS リリースの CI が Secrets `SHOKAN_ADMOB_APP_ID_IOS`・`SHOKAN_ADMOB_INTERSTITIAL_IOS` で差し替える。**今は未登録ならテスト用IDのまま通す**（App Store に出す前に止める形へ戻す）
- 公開ページ: https://jinkei-no-yusha.pages.dev（`site/`・`legal/`、`.github/workflows/shokan-site.yml` が master への push で出す。shokan.pages.dev は他人が使用中）。タイトルからプライバシーポリシーとサポートへ外のブラウザで開く
- 検査は `test/monetization_test.dart`
