# ゴルフ人生（projects/golf-life）

「ゴルフ人生 〜親から子へ、一打の物語〜」。10歳から引退までの一生を1か月ずつ選んで生きる iOS の Flutter アプリ。公開名義は「つるはし社」。
広告と課金を入れる前に、リポジトリ直下の `docs/app-pitfalls.md` を読む。

## 今の状態

作る順番は「勝負どころ1大会 → 1年分 → 1人の人生 → 女子ツアーとプロ以外の道 → 絵と文章 → 広告と課金」。**今は1番目の「1大会」だけ。**
大会が面白いと決まるまで、先の段階を作らない。

- `lib/text.dart` … 画面の文は全部ここ（`test/text_test.dart` が見張る）
- `lib/game/data.dart` … 能力12個・試作の4人・3つの大会
- `lib/game/scenes.dart` … 勝負どころの場面15個。図の地形と、選択肢の数字
- `lib/game/tournament.dart` … 4日間の大会の計算（画面を持たない）
- `lib/course.dart` … 上から見たコースの図（水彩風にコードで描く） ／ `lib/main.dart` … 画面

## 決まり（変えるときはユーザーに聞く）

- 1打ずつ打つアクションは作らない。1大会で選ぶのは勝負どころの3〜5回（予選落ちは2回、プレーオフは別に1回）
- 成功しやすさは「有利・五分・きびしい」の言葉で見せ、数字は出さない
- 実在の選手名・大会名・コース名は使わない。今の大会名は仮で、商標は未調査
- 最初の版は日本語だけ。英語はあとで `lib/text.dart` を訳して足す

## 数字を変えるとき

`test/tournament_test.dart` が優勝と予選落ちの割合を4通りの選び方で出す。
場面に合わせて選ぶ人がいちばん勝ち、「いつも安全」「いつも攻め」がそれに届かない形を保つ。

## テストと画面の確認

- 合否は CI（`golf-life-ci.yml`）
- 画面の絵は `flutter test tool/shots.dart --update-goldens` で `build/shots/` に出る
- アイコンは仮（`tool/make_icon.py`）

## TestFlight

`gh workflow run golf-life-ios-release.yml --ref master -f upload_to_testflight=true`

バンドルID は `com.namiki.golfLife`。アプリごとに要るのは次の3つで、ほかの鍵は他のアプリと共用。

1. Apple Developer の App ID（`com.namiki.golfLife`）
2. App Store 用のプロビジョニングプロファイル → Secrets の `GOLF_LIFE_IOS_PROVISIONING_PROFILE_BASE64`（Git Bash の `base64 -w0` で作る。PowerShell は改行が混じって落ちる）
3. App Store Connect のアプリ

同じビルド番号は二度上げられない。上げるたびに `pubspec.yaml` の `+N` を増やす。
