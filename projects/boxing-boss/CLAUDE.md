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

## 2026-11-29 に会話で決めたコンセプト（7段で作る）

正は記憶 `boxing-gym-game.md` の「1機能ずつコンセプトを会話で決める」以下。要点:

1. **選手の土台**（済み）: 型8つ（`lib/game/persona.dart` の `Style`。相性は当たる確率に ±0.03）・身長とリーチ（相手も階級に合わせる）・早熟/普通/晩成（隠れている）・能力ごとの衰え・性格は隠れていて試合や付き合いで分かり、出来事で付いたり外れたりする・やる気・先輩・部位ごとの傷み（拳・目の上・あご・腰・目の奥。医師の検査で半年見える。目の奥60で引退を勧める）・始め方（継ぐ/ゼロから）と会長の経歴4つ。王者の強さは日本12.5・東洋14・世界16（7%で絶対王者18以上）＋階級の差（`classDepth`）
2. **練習**（済み）: 練習11種＋技の練習（`Train`）・決め技6つ・合宿2つ・一度きりの練習（`lib/game/training.dart`）・型を寄せる（`aimStyle`、シャドーが強い）・減量の進め方3つと計量失敗。釣り合いは `test/game/long_test.dart`（自動プレイは階級を上げ、早めに落とし、技を覚える。15年で世界王者 7/8・初戴冠は5〜13年目。お金が余りすぎる分は6段目で直す）
3. **スカウト**（済み）: `lib/game/scout.dart`（`extension ScoutWork`、状態は `Game.scoutState`）。行き先7つ（評判で開く）・1週に2回動ける（見に行く・通う・口説く。元営業マンは3回）・望み5つ×台詞（刺さると+30）×条件（契約金・寮・デビューの約束・担当）・宿敵の横取り→相手のジムで育って日本ランキングに名前付きで入る（`Npc.fixedName`）・いじめられっ子の飛び込み（2年に一度ほど）と物語の知らせ・不満（やる気・約束破り）で移籍を言い出す／王者に大手の引き抜き。画面は `lib/ui/scout_screen.dart`
4. **試合の組み方**（済み）: 王座は `Belt`（`lib/game/world.dart`。日本・東洋・世界4団体 UBC/GBA/IPBF/WBL＝架空）。`ClassWorld.champs` は Belt ごと、古い保存の 'world' は w0 に読み替え。世界王者は他団体と統一戦、40週戦わないと剥奪。交渉は `lib/game/promo.dart`（報酬+25%・地元・3週あと・再戦の約束。1度だけ、求めるほど流れる）・敵地はジャッジが相手寄り・自主興行（評判35から、会場3つ・テレビ55から・6週後・収支）
5. **試合本番**（済み）: 合間にかける言葉3つ（`Word`。励ます・叱る・落ち着かせる。性格と信頼で効き目が変わり、逆効果もある）・手当ては体のこと3つ・自分の選手は数字でなく様子（`mySigns`）・採点は見立て（`scoreRead`、担当トレーナーの腕で正しさが変わる）・結果だけでも山場（ダウン・深い傷・終盤の接戦）で「リングに向かいますか？」（`runUntilDrama`→`BoutScreen(existing:)`）
6. **ジム経営**（済み）: 建物 `Premises`（雑居ビル6人/練習生40→駅前12人/100（評判40・300万）→自社ビル20人/200（評判70・6000万））・練習生の層 `Layer`（子ども・ダイエット・プロ志望、練習生1人あたり週1300円の経費）・トレーナーの得意 `Spec` 5つ・人柄 `Temper`（性格と相性）・教えられる技・経験で腕が上がる・借金（足りなければ借りる、利子週0.2%、上限を超えると山場→選手を売る／設備を手放す／ジムをたたむ）。世界戦は機会を絞った（話0.15・申し込み0.55倍）。15年で世界王者0〜5人・初戴冠5〜13年目、お金は0.2〜5億と幅が大きい
7. **一代記と宿敵・最初の導き**（済み）: `lib/game/legacy.dart`（状態は `Game.legacy`）。会長の年齢（経歴で38〜52歳から）・65歳で知らせ・75歳で強制的に退く・退くと一番腕のいいトレーナーが次の代の会長・会長の腕（経験で0〜10、口説きと信頼に効く）・年表 `Era`（継いだ・王座・統一・移転・殿堂・雪辱・代替わり）・宿敵の選手に負けると因縁 `Feud`→因縁の再戦の話と会見の挑発、勝てば雪辱・宿敵の選手が王者になると知らせ。最初の導きは5段（選手の画面→入門→次の週→試合の話（最初の相手は格下で、すぐ来る）→試合）、各画面の初めての一言 `FirstHint`
8. リング（実況＋3D）はまだ。最後に作る
- 課金は「広告を消す」370円だけ（選手の枠の課金はやめた）。女子は入れない。難しさの選択は作らない

## 手元で動かす

```bash
export PATH="$PATH:/c/Users/Public/flutter/bin" PUB_CACHE='C:\Users\Public\pubcache' TEMP='C:\Users\Public\bt' TMP='C:\Users\Public\bt'
subst W: 'C:\Users\なみ\dev\wt-boxing-boss'   # 作業ツリーに合わせる
cd /w/projects/boxing-boss && dart analyze lib test && flutter test test/game
flutter build web --release   # 画面の確認は build/web を http.server で開く（launch.json の boxing-boss）
```

テストの合否は CI（`.github/workflows/boxing-boss-ci.yml`）。
