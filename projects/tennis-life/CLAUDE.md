# テニス人生（projects/tennis-life）

「テニス人生：プロ選手育成シミュレーション」（Tennis Life Story: Career Sim）。12歳から引退までの一生を育てる iOS の Flutter アプリ。公開名義は「つるはし社」。
広告と課金を入れる前に、リポジトリ直下の `docs/app-pitfalls.md` を読む。

## 今の状態

作る順番は「試合1つ → 1年分 → 1周 → 絵と文章 → 英語の見直し → 広告と課金」。**今は2番目の「1年分」まで。**
画面の見た目は 2026-12-24 に、3D の打ち合い＋決定的瞬間の大きな絵で作り直した（0.5.0）。女性の主人公の絵は、性別を選べるようにする「1周」で足す。
18歳のプロ1年目を9回に分け、毎回「練習1つ（と強さ）」と「大会1つ」を選ぶ。合間の小さな大会はまとめて結果だけ。上級ツアー・最終戦・国・12歳からの話は「1周」で作る。

- `lib/game/data.dart` … 能力8つ・型4つ・打ち方と決め技・相手の癖・土地の個性・勝負どころの場面
- `lib/game/match.dart` … 試合の計算。`draw` で結果だけ決め、打ち合いを見せてから `settle` でスコアに入れる
- `lib/game/rally.dart` … 勝負どころの打ち合い（3〜4打と実況）
- `lib/game/tour.dart` … 大会の段階と日程・順位・壁・相手の顔ぶれとライバル
- 町の思い出 … `Event.town`（保存に使うので変えない）ごとに `Season.marks` へ1つ残る（初めて勝った・優勝・苦い負け・晴らした）。大会を選ぶ画面の「行く理由」は `Season.reasonsFor`（1〜2つ）
- `lib/game/people.dart` … コーチ・目標・才能・痛み・出来事・課題・「初めて」の文
- `lib/game/talk.dart` … 4人（コーチ・ノア・母・トレーナー）と話す場面と、本拠地のひとこと。場面の `id` は保存に使うので変えない
- `lib/game/year.dart` … 1年の流れ。季節（`Phase`）・家で見る4大大会・写真（`Snap`・`Photo`）・来年の目標（`Aim`）。写真の種類の名前は保存と 3D に使うので変えない
- `lib/year_view.dart` … テレビの場面と年末の写真の画面、会場と本拠地の姿（`venueOf`・`homeOf`）
- `lib/talk_view.dart` … 話す場面の画面。3D が動かない端末では絵で進む
- `lib/game/season.dart` … 1年の計算と保存の形。画面を持たない
- `lib/lesson_view.dart` … 練習を決めたあとの4〜5秒の場面と、ひとこと・成果
- `lib/season_screen.dart` … 1年の画面（本拠地 → 練習 → 大会 → 対戦の前 → 結果） ／ `lib/radar.dart` … 能力の図
- `lib/match_screen.dart` … 試合の画面。得点・選択肢・ボタンは Flutter で、3D の上に重ねる
- `lib/stage.dart` … 3D の舞台（`assets/match.html`）を映す WebView。1つを使い回し、試合と、本拠地・練習・対戦前の背景（`Backdrop`）が順に使う。動かない端末とテストでは絵だけで進む
- `tool/match3d/` … 3D の元（three.js）。**直したら束ね直す**: three@0.170.0 と esbuild をリポジトリの外に入れ、`NODE_PATH=<その node_modules> node tool/match3d/build.mjs` → `assets/match.html`。
  アプリとのやり取りは `main.js` の先頭と `const stage` にある。ブラウザで `assets/` を配信し、`stage.open(...)` などをコンソールから呼ぶと1場面ずつ確かめられる。
  試合の外の背景は `stage.scene`。相手の体つき・髪・服・かぶりものは、型と番号から `lookOf`（`main.js`）が決める。
  選手は `people.py` が VRoid 公式の CC0 モデル（Base_Male・HairSample_Male・fumiriya の髪だけ）から `people.glb` へ作る。話す女性（ミラ・ユナ・母）は、同じ `people.py` に `women` を付けて Base_Female・HairSample_Female（CC0）から `women.glb` へ作り、服の絵は `people.glb` のものを使う。元の VRM と足の運び（Quaternius UAL・CC0）はリポジトリの外（`dev/game-assets/tennis-life/`）。
  打つ姿勢は `pose.js`、体と表情は `body.js`、陰影は `look.js`、コートと球は `court.js`、客は `crowd.js`、話す部屋（ロッカールーム・治療室・家）は `room.js`、話す人の姿は `main.js` の `FOLK`、土地の景色（山・海・砂丘・町・屋内）と空の色は `land.js`、会場の大きさ（0 下部・1 ツアー・2 4大大会）は `court.js` の `BUILD`、本拠地（3 古い町のコート・4 クラブ・5 自分のコート・6 直した町のコート）と季節の空は `base.js`、音は `sound.js`（CC0。出どころは `sfx/README.md`）。three.js は MIT
- `lib/ui.dart` … 色・字・札・ボタン・画面の骨組み（`page`・全面に絵を敷く `poster`）。新しい画面もここの部品で作る
- `assets/art/` … Gemini の絵（文字やロゴが混じっていないことを見てから入れる）。足したら `ui.dart` の `artNames` にも書く
- `assets/fonts/` … Noto Sans JP（OFL）を使う字だけに削ったもの。**文を足したら `PYTHONUTF8=1 python tool/make_fonts.py`**（忘れると `test/font_test.dart` が落ちる）
- 保存は進むたびに `SharedPreferences` の `season` へ。試合の途中は保存しない（その試合の前に戻る）

## 決まり（変えるときはユーザーに聞く）

- ラリーを操作するアクションは作らない。1試合で選ぶのは勝負どころの3〜5回だけ
- 成功率は「有利・五分・不利」の言葉で見せ、数字は出さない
- 1年目の勝率は5割前後、年に約20大会。自分で戦うのは、互角以上の相手・ライバル・決勝・4大大会だけ
- ふだん選ぶのは「練習」と「大会」の2つだけ。コーチと目標は年の始め、家族・契約・けがは起きたときだけ
- 練習で「できること」（`Skill`）が増え、合う場面の打ち方が置き換わる。能力ごとに2段＋決め技で、どちらを覚えるかはコーチと才能で分かれる。画面には次の1つと近さの言葉だけ出す
- 練習には「つかむ日」「噛み合わない日」がある。噛み合わなかった練習に続けて取り組むと必ず越えられる
- 疲れは数字で見せず「軽い・ふつう・重い・限界」（`Load`）と姿で見せる。限界ではトレーナーが止めるが、押し切ることはできる
- 4人との近さ（`bonds`）は数字で見せず、言葉と表情だけで伝える。深まってもふだんの能力は上げず、できることが増える（決め技・ノアとの練習・母の応援・痛みの前ぶれ）
- 近さは練習と大会の選び方と返事で決まる。3つ目の選択は増やさない。全員には好かれない。コーチとトレーナーはすれ違うと去り、ノアと母は疎遠になっても戻れる
- 大会を選ぶ画面は、点や費用より先に「行く理由」を1〜2つ見せる。会場の姿は大会の段階と土地の個性で決まる（`year_view.dart` の `venueOf`）。町を歩く場面は作らない
- 話す場面は1年に6回まで（「話がある」は別）。同じ場面は一生に二度出ない
- お金の使い道（母のテレビ・クラブ・子どものコート・自分のコート）は、景色と人の話だけを変える。強さに効くのは同行する人だけで、道具や設備は売らない。話が来るのは、払っても $5,000 残るときだけ
- 時期ごとに空と木とひとことが変わる。選ぶものは増やさない。4大大会の月は夕焼けになり、4人の言葉も張りつめる。出られない4大大会を家のテレビで見る場面は年2回まで
- 年末は「今年の写真3枚 → いちばん近い人と過ごす → 来年の目標と組む人」の順。写真は `album` に一生たまり、引退のときのアルバムになる
- コーチ・トレーナーとの「いつか一緒に世界を回る」約束は、初めて同行した遠征で果たされる。同行できる順位の条件は変えない
- 新聞の見出しは「初めて」の場面でだけ出す
- 去年の点を守る仕組みは `results` に入っている（効くのは2年目から）
- 試合は男女とも3セット。実在の選手名・大会名は使わない
- 選んだ打ち方の結果はアプリが先に決め、3D はそれを演じるだけ。演じている間に画面を押すと決着へ飛ぶ
- 本拠地から、練習と大会を2画面に分ける。黄色は「次に押すもの」と「選んだ印」と決め技だけに使う
- 文は必ず `tr('日本語', 'English')` か `Say('日本語', 'English')` で、日英を隣に書く

## テストと画面の確認

- 合否は CI（`tennis-life-ci.yml`）。`test/match_test.dart` は勝率の表も出すので、数字を変えたら見る
- `test/season_test.dart` は遊び方8通りで1年を800回ずつ回し、順位・勝率・優勝・残高の表を出す。**「考えて選ぶ」より良い決まった手（休むだけ・追い込むだけ・課題を無視など）が出たら落ちる**
- 画面の絵は `flutter test tool/shots.dart --update-goldens` で `build/shots/` に出る
- アイコンは仮（`tool/make_icon.py`）

## TestFlight

`gh workflow run tennis-life-ios-release.yml --ref master -f upload_to_testflight=true`

バンドルID は `com.namiki.tennisLife`。アプリごとに要るのは次の3つで、ほかの鍵は他のアプリと共用。

1. Apple Developer の App ID（`com.namiki.tennisLife`）
2. App Store 用のプロビジョニングプロファイル → Secrets の `TENNIS_LIFE_IOS_PROVISIONING_PROFILE_BASE64`（Git Bash の `base64 -w0` で作る。PowerShell は改行が混じって落ちる）
3. App Store Connect のアプリ

同じビルド番号は二度上げられない。上げるたびに `pubspec.yaml` の `+N` を増やす。
