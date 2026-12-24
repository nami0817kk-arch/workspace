# 峠の向こうへ（projects/touge）

自転車部の監督になって、廃部寸前の母校を何年もかけて強くするゲーム。iOS のみ・縦画面。中身の決定は企画書（メモリ cycling-life-game の URL）が正。
選手の一生を遊ぶ版（0.9.0+10 まで）は 0.10.0 で監督編に置き換えた。コードと絵は git の履歴（PR #1691）にある。

**いまあるのは1段目**：最後のレース → 監督1年目（24回＋大会6つ）→ 3月の結末。次は ②何年も続く部（新入生集め・自動の部員）③全国の学校を動かす ④人と学校（部費・声かけ）⑤日本一まで。

| 場所 | 中身 |
|---|---|
| `assets/game/core.js` | 決まりと数字（練習・信頼・出来事の選び方・布陣・無線・順位）。画面を持たない |
| `assets/game/races.js` | 大会7つと相手の強さ、途中の場面 `BEATS`、最後の勝負 `FINAL`（印の意味はファイルの先頭） |
| `assets/game/story.js` | 部員8人の初期値と性格、最後のレース `LAST`、就任、決まった時期の話 `MAIN`、いつでも起きる話 `SMALL`、結末 |
| `assets/game/ui.js` `index.html` | 画面と進行。練習（8人の割り当て）→ 結果 → 出来事か大会。タブは練習・部員・記録 |
| `assets/game/*.webp` `*.jpg` | `X.jpg` 丸い顔、`cut_X.webp` 会話で立つ人、`ride_X.webp` こぐ絵（10こま・3Dから `tool/race3d/sprite.mjs` で作る） |
| `assets/game/scene.js` | 3D。**`tool/race3d/` から作る。手で直さない**。`play({type, hero, ace, from, to, rank, env, …})`。`hero` は主役にする部員。途中は `rise` `hold` `crack` `wind` `follow`、最後は `self`（`rank` で分かれる）と `lead`（`rank` は送り出したエースの順位）。`pro: true` は青い服（最後のレース） |
| `tool/race3d/` | 3Dの元（three 0.170）。`main.js` 場面とカメラと人の見た目 `LOOKS`、`rider.js` `bike.js`、`world.js`、`look.js`。組み立ては `build.mjs`、人の形は `rider.py`（元の .vrm はリポジトリに入れない）、背景の絵は `art.py` |
| `assets/game/sound.js` | 曲4つと効果音。その場で合成する |
| `lib/main.dart` | 上を全画面の WebView で開く。途中保存の文字列をアプリ側に残す |
| `tool/core_test.mjs` | `node --test tool/core_test.mjs`。`BAL=1` を付けると遊び方ごとの成績が出る |
| `prototype/` | 最初の3D試作（アプリには入らない） |

- 弱虫ペダルのキャラ・学校名・名場面・技名は使わない
- `file://` で開くので、外部の CDN・フォントを読み込まない
- 能力は2段。**育てる力 `m.base`** 6つを練習で伸ばし、**場面の強さ `ab()`**（登り・平地・スプリント・粘り・下り・駆け引き）は `MIX` の2つの平均。大会の選択肢は場面の名前で書く
- 指示は `hears()`（信頼・性格・主将）で届くかが決まり、届かなければ本人の得意な動きを勝手にする。飛び出しが当たることもある
- 信頼と気持ちは `lift()` だけで動かす（高いほど上がりにくい）
- 部を残す条件は県の大会（6月・10月・3月）のどれかで4位以内。負けても終わりにしない
- 数字の狙い（テストが見張る）：考える人の存続75〜97%・全国20〜65%・春の優勝2〜35%、でたらめは存続30%未満、得意分野の差は15%未満。相手の強さは `races.js` の `foes`
- **途中保存（v7）**：半月の初めの状態と乱数の種、その半月に選んだものの列を残し、開き直すと同じ順に流して戻す。選ばせる所は必ず `input()` を通し、決まりに関わる乱数は `rng` だけを使う。**選択肢の中身や能力を変えたら、版を上げて列を捨てる**。v6 まで（選手編）は音の設定だけ引き継ぐ
- 部員の札（`.over`）の中で変えた練習は、進めるボタンを押すまで保存されない（目指す役割は保存される）
- まだ入れていないもの: 広告・課金

## TestFlight に上げる

`pubspec.yaml` の `+N` を1つ上げて master に入れ、
`gh workflow run touge-ios-release.yml --ref master -f upload_to_testflight=true`。
バンドルIDは `com.namiki.touge`、プロファイルは Secrets の `TOUGE_IOS_PROVISIONING_PROFILE_BASE64`。ほかの鍵は全アプリ共用。
