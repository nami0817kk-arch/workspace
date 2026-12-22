# テニス人生（projects/tennis-life）

「テニス人生：プロ選手育成シミュレーション」（Tennis Life Story: Career Sim）。12歳から引退までの一生を育てる iOS の Flutter アプリ。公開名義は「つるはし社」。
広告と課金を入れる前に、リポジトリ直下の `docs/app-pitfalls.md` を読む。

## 今の状態

作る順番は「試合1つ → 1年分 → 1周 → 絵と文章 → 英語の見直し → 広告と課金」。**今は1番目の「試合1つ」だけ。**
試合が面白いと決まるまで、先の段階を作らない。

- `lib/game/data.dart` … 能力8つ・型4つ・打ち方・勝負どころの場面・相手の表
- `lib/game/match.dart` … 試合の計算（画面を持たない）
- `lib/court.dart` … 上から見たコートの図 ／ `lib/main.dart` … 画面

## 決まり（変えるときはユーザーに聞く）

- ラリーを操作するアクションは作らない。1試合で選ぶのは勝負どころの3〜5回だけ
- 成功率は「有利・五分・不利」の言葉で見せ、数字は出さない
- 試合は男女とも3セット。実在の選手名・大会名は使わない
- 文は必ず `tr('日本語', 'English')` か `Say('日本語', 'English')` で、日英を隣に書く

## テストと画面の確認

- 合否は CI（`tennis-life-ci.yml`）。`test/match_test.dart` は勝率の表も出すので、数字を変えたら見る
- 画面の絵は `flutter test tool/shots.dart --update-goldens` で `build/shots/` に出る
- アイコンは仮（`tool/make_icon.py`）

## TestFlight

`gh workflow run tennis-life-ios-release.yml --ref master -f upload_to_testflight=true`

バンドルID は `com.namiki.tennisLife`。アプリごとに要るのは次の3つで、ほかの鍵は他のアプリと共用。

1. Apple Developer の App ID（`com.namiki.tennisLife`）
2. App Store 用のプロビジョニングプロファイル → Secrets の `TENNIS_LIFE_IOS_PROVISIONING_PROFILE_BASE64`（Git Bash の `base64 -w0` で作る。PowerShell は改行が混じって落ちる）
3. App Store Connect のアプリ

同じビルド番号は二度上げられない。上げるたびに `pubspec.yaml` の `+N` を増やす。
