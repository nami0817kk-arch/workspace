# 一人の兵士（仮題。アプリの登録は塔の意志・七国の玉座のもの）

**2026-12-28 から中身を「一人の兵士」（立体の戦場で戦うゲーム）に替えた。** 正は `game-assets/shichikoku/heishi/`。
`python app.py <この場所>/assets/game/heishi.html` で28本を1枚の HTML にまとめて写し、`python apptest.py` で保存・再開・一時停止・振動を確かめる。
保存の鍵は `heishi-2`・`heishi-rec`・`heishi-hard`・`heishi-blood`・`heishi-music`。縦でも横でも遊べる。下の説明のうち `ou/`・`kuni/`・`shichi-save`・横画面だけ、は前の版の話。

春秋戦国の国取りゲームの試作を、iPhone で遊ぶための入れ物アプリ。
ゲーム本体は HTML で、Flutter 側は全画面の WebView で開くだけ。
2026-12-17 に前のゲーム「塔の意志」をこのブランチから外した（master と git の履歴には残っている）。

- バンドルID: `com.namiki.tounoishi`（iPhone のみ・横画面）
- 正: リポジトリの外の `game-assets/shichikoku/`（企画書.md と、国取り版の `kuni/`＝data.js・core.js・ui.*）。`kuni/` で `node sim.js`（釣り合い）・`python build.py`・`python check.py`（通しの確認）を回して作り、`assets/game/shichikoku.html` へ写す
- 保存: ゲームは `window.TouStore` 経由でアプリ側（shared_preferences）にも保存し、起動時に `window.__boot` で戻す（鍵は `shichi-save`）
- 下の広告と課金は前のゲームの仕組みで、今のゲームからは呼んでいない（広告なし・国の買い切りと決めた。買い切りを作るときに直す）
- 広告と課金（0.3.0 から。ひかりの指名 `projects/hikari7/app` を写して絞ったもの。触る前に `docs/app-pitfalls.md` を読む）
  - 全画面広告だけ。ゲームが頼んだときに出す: 負けて結果画面を出す前（`finishTower()`）と、塔が1階伸びる前（`grow()`）。リワード広告と ATT は入れない
  - 課金は非消耗型1つ「広告を消す」（370円、`com.namiki.tounoishi.removeads`）。買うと全画面広告が出ない。タイトルに「広告を消す（値段）」「購入を復元」、買った後は「広告なし」
  - Dart 側: `lib/monetization/`（ad_service・purchase_service・monetization）と `lib/game/bridge.dart`。購入の受け取りは `onDelivered` の1か所、受け取り後に completePurchase。広告は55分で捨て、読み込みと表示は Completer で待つ
  - ゲームとの約束: 窓口は JS チャンネル `TouApp`（無ければブラウザとみなし何もしない）。ゲームから `{type:'inter',at:'lose'|'grow'}`・`prepInter`・`buy`・`restore`・`refresh`。ゲームから `{type:'haptic',kind}` で掘った時の振動。裏に回る時はアプリが `window.__pause()`（止めて保存）を呼ぶ。アプリから `touSetApp({adFree,price,canBuy,storeOk,msg?})`・`touAdShowing()`・`touInterDone()`。ゲーム側は `appInter(at,next)`（5秒で表示が始まらなければ進める）・`appPrep()`・`renderShop()`
  - AdMob の ID は既定で Google のテスト用。本番は CI が Secrets `TOUNOISHI_ADMOB_APP_ID_IOS`・`TOUNOISHI_ADMOB_INTERSTITIAL_IOS` で差し替える（未設定ならビルドは止まる）
  - 検査は `test/monetization_test.dart`

## ビルドと TestFlight

`.github/workflows/tounoishi-ios-release.yml`（goso-boat のものを写した版。AdMob の本番IDの検査と差し替えはあり、法務ページと app-ads.txt の検査はまだ無い。App Store に出す前に goso-boat から写す）。

```
gh workflow run tounoishi-ios-release.yml --repo nami0817kk-arch/workspace --ref <branch> -f upload_to_testflight=true
```

- ビルドの前に法務ページ（https://tounoishi.pages.dev の privacy・support・terms）と app-ads.txt を確かめる。サイトを公開する前の TestFlight だけ `-f skip_site_check=true`（App Store に出すビルドでは使わない）

- ビルド番号は `pubspec.yaml` の `+N`。同じ番号は二度上げられない
- 要る Secrets: 共通の `IOS_DIST_CERT_*`・`IOS_TEAM_ID`・`APPSTORE_API_*` と、このアプリの `TOUNOISHI_IOS_PROVISIONING_PROFILE_BASE64`・`TOUNOISHI_ADMOB_APP_ID_IOS`・`TOUNOISHI_ADMOB_INTERSTITIAL_IOS`
- App Store Connect にアプリが無いと、アップロードが `Cannot determine the Apple ID from Bundle ID` で落ちる
