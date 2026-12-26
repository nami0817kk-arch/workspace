# ゴルフ人生（projects/golf-life）

「ゴルフ人生 〜親から子へ、一打の物語〜」。10歳からの人生を1年ずつ進み、大会の3ホールを立体のコースで自分で打つ iOS の Flutter アプリ。公開名義は「つるはし社」。
広告と課金を入れる前に、リポジトリ直下の `docs/app-pitfalls.md` を読む。

## 今の状態

0.12.0 で相手5人（女子の人生では3人が女子）を、別々の顔・髪・体格・ズボンの色にした。
0.11.0 で成長を作り直した（節目の技・必殺技・打ち方で力が伸びる・伸びた差の絵。2026-12-26 ユーザー「必殺技はあり」）。
0.10.0 で立体の試合の人と景色を作り直した（VRoid の男女・Poly Haven の木と岩と空・見物の人・海の入り江）。
0.9.0 で「数字を選んで進める」形をやめ、「自分で打つ」形に作り替えた（2026-12-26。前の形は「面白い点がない」、立体の試作は「もう1回打ちたいと思った」「この方向性」）。前の形は git の 0.8.2 にある。
**入っているのは10歳〜高校卒業（9年）。まだ無いもの：プロテスト・プロ・引退・子に継ぐ（次の段）、広告、課金、英語。**

1年 ＝ 場面（3つから1つ選ぶと力が1つ伸びる）→ 大会（3ホール。同点なら延長）→ 勝てばクラブを2本から1本 → その日いちばん良かったことに合う力が1つ伸びる（自分では選ばない）。
力は C（3回）でいつも効く技、B（5回）で必殺技、S（7回）で必殺技が強くなる。必殺技は会心3回でたまり、1打だけ使える。輪を大きく外すと不発。中学からは氷室・黒瀬・天野も、最後のホールで1度使う。
効き目は `phys.js` の `skill`・`shot`・`farK`・`tightK`、名前と説明は `text.dart` の `ultTexts`、「ふつうに出る回数」は `life.dart` の `_usual`。
相手は 父 → 翔太 → 氷室 → 黒瀬 → 氷室 → 天野 → 氷室 → 天野 → 氷室。コースは町（小学生）・海・山の3つ、3ホールずつ。

- `lib/text.dart` … アプリの画面の文は全部ここ（`test/text_test.dart` が見張る）。女子のときの言い換えは `girlWords`
- `lib/game/life.dart` … 人生の進行（画面を持たない）。年ごとの表 `years`、力3つ、クラブ11本、立体の試合に渡す設定 `match()`、途中保存の形
- `lib/life_screen.dart` 1年の画面 ／ `lib/match_screen.dart` 立体の試合を映す WebView ／ `lib/main.dart` 題名 ／ `lib/name.dart` 性別と名前 ／ `lib/grew.dart` 伸びた差と覚えた技の絵 ／ `lib/theme.dart` 色と部品 ／ `lib/save.dart` 端末への保存
- `assets/golf/` … 立体の試合（素の JS と three.js 0.160.0。通信なしで動く）
  - `phys.js` 地形と球の動き・コース9ホール・相手の考え方（絵を持たないので node でも動く）
  - `golfer.js` 打つ人の骨の動き・表情・サンバイザー・クラブ ／ `man_*.js` 人の形と絵（手で直さない。大会に出る人の分だけ読み込む）。VRoid Studio で作った10人を `tool/golf/vrm.py` が詰め替える。頭・手足の長さと太さ、ズボンの色は、その中の `WHO` で決める。シャツ・髪・帽子の色は試合の側（`life.dart` の `_looks`）で付く
  - `nature.js` 木・草・岩・影・水・空の描き方 ／ `art.js` その絵の素（手で直さない）。`tool/golf/trees.py`（Blender。木を8方向から焼く。出力の SIZE 行を `size.txt` に残す）→ `rocks.py`（Blender）→ `tex.py`（芝）→ `pack.py`
  - 絵の元はリポジトリの外、この PC の `dev/game-assets/golf-life/`。木・岩・空は Poly Haven（CC0）を `get_ph.py` で落としたもの、人は `vroid/`（`.vroid` が元、`.vrm` が書き出し。相手8人は `boy.vroid`・`girl.vroid` の「顔セット」と「髪セット」を選び替えて書き出しただけで、`.vroid` は無い。VRoid Studio は `dev/tools/VRoidStudio/`）。VRoid の部品は、特別な条件の付いていないものだけを使う
  - 絵の質の物差しは「みんゴルの質」（2026-12-26 ユーザー）。重い機種では `game.js` の `ease` が、細かさと芝の数を自動で落とす
  - `props.js` 見せ場（見物の人・看板・ロープ・花・灯台・帆船）。球には当たらない。海の入り江は `phys.js` の `coves`
  - `world.js` 絵 ／ `game.js` 1打の流れ・指・カメラ・音 ／ `index.html` 枠と札
  - アプリが `golf.play(設定)` を呼び、JS が `ready`・`hole`（ホールごとの打数）・`done` を `Golf` へ返す。試合の途中でやめると、終えたホールの次から始まる
  - ブラウザで `index.html` を開くと、アプリ無しで1大会を試せる

絵は Gemini で作った水彩（`assets/art/`）。元絵と切り出しの道具は、この PC の `dev/game-assets/golf-life/` にある。今の画面で使っていない絵は、プロの段で使う。
見出しの書体は、使う字だけに削ったしっぽり明朝。`lib/text.dart` に新しい漢字を足したら `test/text_test.dart` が抜けを見張る。打ち込んだ名前には無い字があるので、名前は見出しの書体にしない。

## 決まり（変えるときはユーザーに聞く）

- 打つ感触（下へ引く・輪が重なったら離す・会心・球を追うカメラ）は、ユーザーが「もう1回打ちたい」と言った形。変えない
- 場面の文は数行。力は数字と S〜F の段（B 76）で見せる。段の物差し（`Life.gradeOf`）は一生変えない
- **選ぶのは1回押すだけ。押す所は画面の下半分。** 確かめる一手間は、新しい人生の開始だけ
- 名字は家で受け継ぐ（次の段で使う）
- 実在の選手名・大会名・コース名は使わない。手本にしたゲームのキャラや名前・画面をまねしない。今の大会名は仮で、商標は未調査
- 賭ける手・ガチャは作らない
- 途中保存はコース・クラブ・年を番号や名前で持つ。`HOLES`・`foeNames`・`years` の並びを変えない
- 最初の版は日本語だけ

## 難しさを変えるとき

`node tool/golf/measure.js 60`（約12分。後ろに年齢を並べると、その年だけ）が、年ごとの勝つ割合を腕前3通りで出す。つまみは `years` の `sd`（相手の間合いのばらつき）と `foePow`。
今の値：ふつうの腕（100ミリ秒）で 10歳8割 → 12歳7割 → 14〜16歳5割 → 17・18歳4割強。力の伸びと必殺技は入り、クラブの効き目は入っていない。

## テストと画面の確認

- 合否は CI（`golf-life-ci.yml`）。立体の試合の中身は CI では動かない。`assets/golf/` を直したらブラウザで1大会を最後まで回す
- 画面の絵は `flutter test tool/shots.dart --update-goldens` で `build/shots/` に出る（`GIRL=1` で女子、`LOSE=1` で負けたとき）
- アイコンは題名の絵から切り出す（`tool/make_icon.py`）

## TestFlight

`gh workflow run golf-life-ios-release.yml --ref master -f upload_to_testflight=true`

バンドルID は `com.namiki.golfLife`。アプリごとに要るのは次の3つで、ほかの鍵は他のアプリと共用。

1. Apple Developer の App ID（`com.namiki.golfLife`）
2. App Store 用のプロビジョニングプロファイル → Secrets の `GOLF_LIFE_IOS_PROVISIONING_PROFILE_BASE64`（Git Bash の `base64 -w0` で作る。PowerShell は改行が混じって落ちる）
3. App Store Connect のアプリ

同じビルド番号は二度上げられない。上げるたびに `pubspec.yaml` の `+N` を増やす。
