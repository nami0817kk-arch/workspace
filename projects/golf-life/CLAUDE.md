# ゴルフ人生（projects/golf-life）

「ゴルフ人生 〜親から子へ、一打の物語〜」。10歳から引退までの一生を1か月ずつ選んで生きる iOS の Flutter アプリ。公開名義は「つるはし社」。
広告と課金を入れる前に、リポジトリ直下の `docs/app-pitfalls.md` を読む。

## 今の状態

一生（10歳〜引退）と、子か弟子に継ぐ2代目以降、女子の主人公まで入っている。**まだ無いもの：広告、課金、動画でのやり直し、英語。**

流れ：10歳〜14歳の5場面 → 高校3年（1か月ずつ） → 高3の9月に一次、11月に最終。落ちたら研修生か、働きながら翌年へ。教える道を選ぶと、短い場面を経て終わる。
プロになると下部ツアー → 国内ツアー → 海外の大会。初舞台と、首位争いの最終日（年1回まで）だけ自分で戦い、ほかは結果だけ出る。引退は自分で決める（50歳で必ず終わる）。
終わると一代記が出て、特性1つ・夢・お金（生まれる家）・人の関係が次の代へ渡る。

- `lib/text.dart` … 画面の文は全部ここ（`test/text_test.dart` が見張る）
- `lib/game/data.dart` … 能力12個・球筋・性格・隠れた素質・特性・主人公の作り方・大会
- `lib/game/career.dart` … 人生の進行。月の練習と過ごし方、お金、課題、特性、キャディ、ライバル3人、場面（`Beat`）の列、途中保存の書き出し
- `lib/game/pro.dart` … プロの一生。日程・賞金・衰え・お金の使い道・一度きりの場面（`_Scene`）・引退・次の代へ渡すもの（`Legacy`）
- `lib/game/scenes.dart` … 勝負どころの場面19個。図の地形と、選択肢の数字
- `lib/game/tournament.dart` … 2日間の大会の計算。作戦・集中力・続きの一打・相手との差（画面を持たない）
- `lib/main.dart` 題名と主人公選び ／ `lib/year.dart` 月・場面・人生のまとめ ／ `lib/play.dart` 大会 ／ `lib/course.dart` 上から見た図 ／ `lib/theme.dart` 色と部品 ／ `lib/save.dart` 端末への途中保存

絵は Gemini で作った水彩（`assets/art/`）。元絵と切り出しの道具は、この PC の `dev/game-assets/golf-life/` にある。
見出しの書体は、使う字だけに削ったしっぽり明朝。`lib/text.dart` に新しい漢字を足したら `test/text_test.dart` が抜けを見張る。

## 決まり（変えるときはユーザーに聞く）

- 1打ずつ打つアクションは作らない。1大会で選ぶのは勝負どころの数回だけ
- 成功しやすさは「有利・五分・きびしい」の言葉で見せ、数字は出さない
- 月の画面に出すのは「次の大会・今の課題・選ぶもの」だけ。残りは「自分を見る」へ
- 実在の選手名・大会名・コース名は使わない。今の大会名は仮で、商標は未調査
- 画面に出す文は `hero.say()`、絵は `hero.art()`（顔は `career.face()`）を通す。性別と世代で、父が母や師匠に、氷室が次の代の氷室に替わる。言い換え表の左の句は `text.dart` の元の文と一字一句同じにする
- 途中保存は月の初めごと。大会（`events`）と特性（`Trait`）などは番号で保存するので、並びを変えない。形を変えたら `Career.saveVersion` を上げる
- 最初の版は日本語だけ。英語はあとで `lib/text.dart` を訳して足す

## 数字を変えるとき

`test/tournament_test.dart` が優勝の割合を選び方ごとに、`test/career_test.dart` がプロテストの合格率と大会の成績を出す。
目安は、考えて過ごす人の現役合格が5割ほど、でたらめなら1割ほど。
プロの一生の目安は、考えて過ごす人で国内優勝が平均5〜8勝・海外で勝つ人が2〜3割、いろいろ試す人で1勝ほど、でたらめならほぼ0勝。30歳前後が山になる。
状況を読んで選ぶ人がいちばん勝ち、「いつも安全」「いつも攻め」がそれに届かない形を保つ。

## テストと画面の確認

- 合否は CI（`golf-life-ci.yml`）
- 画面の絵は `flutter test tool/shots.dart --update-goldens` で `build/shots/` に出る（`SEED=8` で展開、`HEIR=1` で2代目の女子）
- アイコンは題名の絵から切り出す（`tool/make_icon.py`）

## TestFlight

`gh workflow run golf-life-ios-release.yml --ref master -f upload_to_testflight=true`

バンドルID は `com.namiki.golfLife`。アプリごとに要るのは次の3つで、ほかの鍵は他のアプリと共用。

1. Apple Developer の App ID（`com.namiki.golfLife`）
2. App Store 用のプロビジョニングプロファイル → Secrets の `GOLF_LIFE_IOS_PROVISIONING_PROFILE_BASE64`（Git Bash の `base64 -w0` で作る。PowerShell は改行が混じって落ちる）
3. App Store Connect のアプリ

同じビルド番号は二度上げられない。上げるたびに `pubspec.yaml` の `+N` を増やす。
