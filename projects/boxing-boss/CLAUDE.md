# boxing-boss（ボクシング会長：世界王者を育てろ / Boxing Boss: Build a Champion）

東京の下町の無名ジムの**会長兼セコンド**になり、若手を集めて育て、日本王者→東洋→世界王者を目指す。
Flutter の iOS アプリ（縦画面・日本語と英語・無料＋広告＋課金2つ）。

## 正（決まっていること）

- 企画書（Claude Docs）: https://claude.ai/artifact/QdXeqn6V5HMB8KvesNScro
- 試合のリングの試作（three.js）: `C:\Users\なみ\dev\game-assets\boxing\prototype.html`、公開 https://claude.ai/artifact/WhGksd9y1XncEoWmEquwnW
  - **リングは「体を1つにする」作り直しの途中で止めている**（2026-11-28 比べるページ https://claude.ai/artifact/RJRiTwjPz5LaDDnNHsYxSx ）。
    2026-11-29 ユーザー「試合以外のところを先作ろう」で、育成・経営・画面を先に作る。リングはあとでアプリ内のページとしてつなぐ。
- 作る順番（2026-11-29 承認）: 1 土台 → 2 ホーム → 3 選手（一覧・詳しい画面・週の献立） → 4 試合（届いた話・申し込み・日程・結果） → 5 ジム（お金・設備・トレーナー・スカウト） → 6 記録（ランキング・王者・殿堂・宿敵）。
  1つできるごとに画面を撮って見せる。顔の絵は Gemini で作る（ユーザー許可済み）。今は仮の顔（`lib/ui/face.dart`）。

## 作り

- 仕組みは `lib/game/` の純 Dart（Flutter 非依存）、`test/game/` で固定。保存は `toJson`/`fromJson`（既定値あり、壊れていたら読まない）。
- 乱数は `Rng`（xorshift32、状態を保存）。同じ種なら同じ流れになることをテストで見ている。
- 文字は `tr('日本語', 'English')` でその場に両方書く（`lib/game/lang.dart`）。初めは端末の言語で決める。
- 能力15個（1〜20）はリングの試作と同じ並び（jab〜heart）。階級は日本の17階級。ライセンスは C級4回戦→4勝でB級→2勝でA級。
- 1週の練習は月〜土の6枠（ミット・スパーリング・走り込み・サンドバッグ・休み）。日曜の休みで疲れが28抜ける（`Fighter.weeklyRecovery`）。疲れ70超で怪我が起きやすい。
- 見た目：濃い灰色の地＋赤（大事なボタン）と金（16以上の能力・王者）。数字は Noto Sans JP の太字（同梱）。

## 試合・経営（2026-11-29 に作った）

- 試合は `lib/game/bout.dart`：1ラウンド30場面。作戦5つ×狙い3つ、合間の手当て2つまで、ラウンド中の声かけ3回（信頼で聞く）、相手の弱み4種（見抜くと効く）、KO/TKO/判定/負傷判定、ジャッジ3人の10点法。結果だけは `runToEnd`（両者とも同じ作戦の決め方。会長不在で当たりが少し落ちる）
- 経歴とジムは `lib/game/career.dart`（`extension Career on Game`）：試合の話・申し込み・王座・報酬（ジムは3分の1）・スポンサー・設備・トレーナー・スカウト・引退・階級
- ランキングは `lib/game/world.dart`：自分の選手がいる階級だけ、日本10・東洋太平洋15・世界15と王者を種から作る。名前のある選手（Npc）は能力を保存せず、種と強さから毎回作る
- 釣り合いは `test/game/career_test.dart` の自動プレイ（5年×8つ：日本王座7つ・資金切れ0）。同じ力どうしの試合は自分の側がわずかに有利（相手の弱みがあるため）
- 画面：ホーム・選手・試合（`fights_screen.dart`／見る試合は `bout_screen.dart`）・ジム（`gym_screen.dart`）・記録（`records_screen.dart`）
- iPhone：バンドルID `com.namiki.boxingBoss`、iPhone だけ・縦だけ、表示名「ボクシング会長」、アイコンは Gemini（元絵は game-assets/boxing/icon）。TestFlight は `boxing-boss-ios-release.yml`（広告・課金なし）。Secret `BOXING_BOSS_IOS_PROVISIONING_PROFILE_BASE64` が要る

## 手元で動かす

```bash
export PATH="$PATH:/c/Users/Public/flutter/bin" PUB_CACHE='C:\Users\Public\pubcache' TEMP='C:\Users\Public\bt' TMP='C:\Users\Public\bt'
subst W: 'C:\Users\なみ\dev\wt-boxing-boss'   # 作業ツリーに合わせる
cd /w/projects/boxing-boss && dart analyze lib test && flutter test test/game
flutter build web --release   # 画面の確認は build/web を http.server で開く（launch.json の boxing-boss）
```

テストの合否は CI（`.github/workflows/boxing-boss-ci.yml`）。
