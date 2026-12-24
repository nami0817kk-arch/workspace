# 峠の向こうへ（projects/touge）

自転車ロードレースの人生ゲーム。iOS のみ・縦画面。**高校の入部〜引退（最長41歳）〜2周目**まで通る。中身の決定は企画書（メモリ cycling-life-game の URL）が正。

| 場所 | 中身 |
|---|---|
| `assets/game/core.js` | 決まりと数字（練習・立場・レースの勝率・進路）。画面を持たない |
| `assets/game/races.js` `story.js` | レースの中身と、会話・出来事の文章（`{A}`＝いまのエースなど。印の意味は各ファイルの先頭） |
| `assets/game/road.js` | レースの途中の場面・作戦・その日の条件・相手の狙い・不運・人からもらう特技の選択肢（名前は `Road`） |
| `assets/game/extra.js` | 特技・悪い癖・賭けの出来事・部の事情（2周目から1つ付く） |
| `assets/game/career.js` | 卒業後と2周目の決まり（チームの段・契約の交渉・お金・けがと心・衰え・呼び名・受けつぎ）。`Career.begin()` から先は `s.pro` がある |
| `assets/game/prorace.js` `prostory.js` | 卒業後のレース18と途中の場面・賞／人物・出来事・その後（`FATE`）・呼び名32（`TITLES`、上から順に当てはめる）・2周目（`HEIR`） |
| `assets/game/ui-pro.js` | 卒業後と2周目の画面（`ProUI(X)`）。部品は `ui.js` から受け取る |
| `assets/game/ui.js` `index.html` | 画面と進行。今月→`#train`（練習の結果）→会話、の順。能力の文字（A〜G）は `grade()`、本物の数値は「詳しく」 |
| `assets/game/*.webp` | 画面に立つ人の絵。`ride_*`（横からこぐ・10こま横並び・全員左向き）`me_front`（正面でこぐ）`me_*`（主人公の表情）は `tool/race3d/sprite.mjs` で3Dから、`cut_*` は人の jpg の切り抜き。末尾 `_p`＝卒業後の青いチーム、`_c`＝私服（同じチームなら `_p`、ちがえば `_c`。`ui.js` の `dress()`） |
| `assets/game/scene.js` | 勝負どころの3D。**`tool/race3d/` から作る。手で直さない**。`play({type, from, to, rank, env, …})`。途中は `rise`（前へ上がる）`hold`（耐える）`crack`（ちぎれかける）`wind`（先輩の前で風を受ける）`follow`（相手の仕掛け）、最後は `self`（自分の `rank` で映像が分かれる）と `lead`（`rank` は送り出したエースの順位）。卒業後は `pro: true`（青い服）と `rival`（kiryu・matteo・kamishiro）。env は `clear` `rain` `fog` `high` `sunset` |
| `tool/race3d/` | 3Dの元（three 0.170）。`main.js` 場面とカメラ、`rider.js` `bike.js` 選手、`world.js` 景色と天気、`look.js` 塗り方。組み立ては `build.mjs`、人の形は `rider.py`（VRoid の配布モデルから。元の .vrm はリポジトリに入れない）、背景の絵は `art.py` |
| `assets/game/sound.js` | 曲4つと効果音。素材ファイルは無く、その場で合成する |
| `lib/main.dart` | 上を全画面の WebView で開く。途中保存の文字列をアプリ側に残す |
| `tool/core_test.mjs` | `node --test tool/core_test.mjs`。`BAL=1` を付けると遊び方ごとの勝率が出る |
| `prototype/` | 最初の3D試作（見た目を決めたもの。アプリには入らない） |

- 弱虫ペダルのキャラ・学校名・名場面・技名は使わない
- `file://` で開くので、外部の CDN・フォントを読み込まない
- 数字を変えたら `BAL=1` で勝率を見る（支える遊び方が予選を通りやすく、自分だけ勝ちに行く遊び方は厳しい、が狙い）
- 能力は2段。**育てる力 `s.base`**（スピード・パワー・スタミナ・テクニック・判断力・精神力）を経験点（脚・体・頭）で買い、**場面の強さ `s.ab`**（登り climb・平地 flat・スプリント sprint・粘り stam・下り tech・駆け引き read）は `MIX` の2つの平均で決まる。`s.ab` は `derive()` だけが書く。レースの選択肢・賭け・出来事の `fx` は場面の名前で書く（`fx` は、その場面のもとになる力を買う経験点になる）
- 特性 `s.trait`（`extra.js` の `TRAITS`）は体質・性格・走りから1つずつの生まれつき。体質は初めから、ほかは遊ぶうちに分かる（`s.found`）。効き目は分かる前からある。特技は後から覚えるもの。分かってしばらくすると専用の話（`story.js` の `TALE`）が1度起き、伸ばし方を a・b から選ぶ（`s.twist`、効き目は `core.js` の `by()`）。まわりのひと言は `REACT`
- レースのあとの振り返りは `r.trace`（`decide` がためる）から `review()` が作る。「必要だったのは」は見込み7割に要る強さ
- 冬の目標（`aims`・`closeAim`、文は `WINTER`）は12月の初めに選び1月の終わりに試す。狙えば半分以上届く、がテストの条件
- レースの選択肢の能力は偏らせない（読み69・スプリント16だったのを直した）。1つの場面の選択肢を全部同じ能力にしない。特技は、能力を上げるのと同じ効き目のものを足さない
- 能力平均の狙い：考えて鍛える60・でたらめ50・軽い練習だけ45（テストが見張る）
- **途中保存**：半月の初めの状態と乱数の種、その半月に選んだ番号の列を残し、開き直すと同じ順に流して戻す。だから、選ばせる所は必ず `input()` を通し、決まりに関わる乱数は `rng` だけを使う（`Math.random` を混ぜると、開き直したときに結果が変わる）。保存は v6（v2〜v5 は読めるが、選んだ番号の列は捨てて半月の初めから。`upgrade()` が、無くした特技の経験点を返し、場面の強さから育てる力の近い値を作る）。**選択肢の中身や能力を変えたら、版を上げて列を捨てる**
- **卒業後**：1年＝冬（計画・目標・お金）＋春・夏・秋の大会。調子の山は2回で、山の大会は長く、ほかは短いレース。`s.month` は 1・4・7・10。能力の伸びは `price()`、大会の難しさは `prorace.js` の `HARD` で動かす。テストの狙いは、全盛期の能力が鍛える人78・でたらめ69、鍛える人の大レースの勝率12〜35%
- 引退レース（`bye`）は通算の優勝に数えない。終えた人は `meta.hall`（60人まで）に残り、2周目と「これまでの選手」が読む
- まだ入れていないもの: 広告・課金

## TestFlight に上げる

`pubspec.yaml` の `+N` を1つ上げて master に入れ、
`gh workflow run touge-ios-release.yml --ref master -f upload_to_testflight=true`。
バンドルIDは `com.namiki.touge`、プロファイルは Secrets の `TOUGE_IOS_PROVISIONING_PROFILE_BASE64`。ほかの鍵は全アプリ共用。
