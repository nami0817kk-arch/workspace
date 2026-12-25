# ボクシング会長：世界王者を育てろ — ストア掲載文（2026-12-04）

公開名義は「つるはし社」。本名・nami・0817 は入れない（`docs/public-identity.md`）。

## 注意（先に読む）

- **App Store Connect は一部の記号を「無効な文字」として弾く**。★ ■ … ―― • — を使わない（掲載文では★を「最高の素質」と言い換える）。
  見出しは【】、箇条書きは「・」。markdown の `*` を貼らない。
- **団体・選手・ジムの名前は架空**（世界の4団体 UBC・GBA・IPBF・WBL も架空）。実在の団体（WBC など）・選手・ジムの名前を、掲載文・画像・キーワードに入れない（審査 5.2）。
- 同じ名義のサッカー・野球・バスケのアプリと名前と説明が似ないようにする（審査 4.3）。「育成シミュレーション」「選手物語」「一代記」「クラブ経営」は見出しに使わない。
- 課金は「広告を消す」370円（買い切り）と「スカウトチケット」300円・800円・2,400円（消耗型）。チケットは必ず最高の素質の子が1人来て必ず入門するが、階級・型・性格などは抽選。**確率を買う前に見せる**（Apple 3.1.1。lib/ui/odds_ui.dart）。「運ではない」とは書かない。
- 画面は日本語と英語（端末の言語で決まり、設定で切り替えられる）。

## 名前・サブタイトル・キーワード

| 項目 | 日本語 | 英語（U.S.） |
|---|---|---|
| 名前（30字まで） | ボクシング会長：世界王者を育てろ | Boxing Boss: Build a Champion |
| サブタイトル（30字まで） | ジム経営と選手育成のボクシングゲーム | Run a gym. Raise a world champ |
| キーワード（100字まで） | ボクサー,シミュレーション,格闘技,格闘家,スカウト,セコンド,トレーナー,マネージャー,チャンピオン,プロボクシング,スポーツ,物語,人生,試合,王座,ベルト,オフライン,一人用,タイトルマッチ | gym,manager,simulation,scout,trainer,fighter,corner,title,belt,offline,sports |

- 日本語の名前の下の一行とキーワードは 1.1.1 で差し替え（2026-12-25 ユーザー決定）。キーワードは98字。それまでは100バイトと数えて35字で止めていた（同じ名義のほかのアプリは100字で書いている）。入力欄で弾かれたら後ろの語から削る。英語は変えない（77バイト）。
- 名前と下の一行の語（ボクシング・会長・世界王者・ジム・経営・選手・育成・ゲーム／boxing・boss・champion・gym）はキーワードに重ねない。
- 差し替え前の順位（2026-12-25・日本・検索 API）：世界王者1・ボクシングジム2・ボクシング経営4・ボクシング7・格闘技10・ボクシング育成39・ボクシングゲーム87・ジム経営98・ボクサー／ボクシング選手／ボクシング物語／ボクシング人生は圏外。公開後に同じ語で測り直す
- ホーム画面の表示名は「ボクシング会長」（`ios/Runner/Info.plist`）。

## カテゴリ・年齢

ゲーム ＞ スポーツ（主）、ゲーム ＞ シミュレーション（副）。
年齢区分の質問票：リアルな暴力は「まれ／軽度」（試合は文字の実況と様子の図。「まぶたから出血」など傷は文字で伝えるが、血や傷の絵は無い）。**疑似ギャンブルは「なし」**（賭ける手は無い）。**ルートボックスは「はい」**（2026-12-05 ユーザー決定）。広告は「はい」。出てきた区分をそのまま使う。

## プロモーションテキスト（170字まで・審査なしで差し替えられる）

あなたは東京の下町の小さなジムの会長兼セコンド。高校の大会や他の格闘技から若者を見つけて口説き、練習の献立を組み、試合を選び、リングの合間に声をかける。日本王者、東洋太平洋、そして世界のベルトへ。

Promotional text (EN):
Run a tiny gym in old Tokyo and work the corner yourself. Find raw kids, plan their training, pick their fights. Japanese title, Asia-Pacific, then the world.

## 説明文（日本語）

あなたは、東京の下町にある無名のボクシングジムの会長。
選手を見つけ、育て、試合を組み、リングではセコンドにつく。目指すのは、このジムから世界王者を出すこと。

【若者を見つけて、口説く】
高校の大会、アマの全国大会、他の格闘技から転向したい子、くすぶっている他のジムの選手、海外の合宿。見に行った先で光る子を見つけたら、通って望みを知り、刺さる言葉で口説く。素質の高さはめくって初めて分かる。見立てが外れて化ける子もいる。

【練習の献立を組む】
月曜から土曜まで、ミット・スパーリング・走り込みなどを組み合わせる。疲れをためすぎると怪我をする。技を覚えさせ、戦い方の型を寄せ、合宿に連れて行く。早熟か晩成かは、育ててみないと分からない。

【試合を選び、ベルトへ】
届いた話を受けるか、ランキングの上に挑むか。プロモーターと報酬や日取りを交渉し、減量の進め方を決めて計量へ。日本王座、東洋太平洋、そして架空の世界4団体のベルトへ。防衛戦、統一戦、新人王戦、A級トーナメント、大晦日の興行、海外遠征もある。

【リングでは、あなたがセコンド】
試合は1ラウンドずつ進む。作戦と狙いを決め、合間に傷の手当てをし、励ますか叱るか落ち着かせるかを選ぶ。相手の弱みを見抜けば流れが変わる。結果だけを見ることもでき、山場が来たらリングに向かうか聞かれる。

【ジムを回す】
練習生の月謝、スポンサー、試合の報酬でやりくりする。トレーナーを雇い、設備を入れ、雑居ビルから駅前、そして自社ビルへ。宿敵のジムとの因縁、年末の表彰、会長の代替わりまで。

・日本の17階級、日本・東洋太平洋・世界のランキングと王座
・能力20、戦い方の型、性格、体の傷み、技50
・選手ごとの顔、実況つきの試合、ジムの年表
・団体・選手・ジムの名前はすべて架空です
・日本語と英語に対応
・オフラインで遊べます（広告と購入には通信が必要）
・広告つき。「広告を消す」（買い切り）で全画面広告が出なくなります。ゲームが有利になるものではありません
・「スカウトチケット」（1枚・3枚・10枚）は、名伯楽の紹介で最高の素質の子が必ず1人入門します。階級・型・性格などは抽選で、確率は購入前にアプリの中で見られます。消耗型のため、アプリを削除すると残りの枚数は戻りません

## Description (English)

You are the boss of an unknown boxing gym in old downtown Tokyo.
Find fighters, train them, make their matches and work their corner. Your goal: a world champion from your own gym.

[Find them and win them over]
High school tournaments, national amateur championships, kids crossing over from other combat sports, stalled pros at other gyms, training camps abroad. When a kid catches your eye, keep visiting, learn what he wants and say the words that land. You only see his real talent once the card flips, and some kids you misjudged will bloom.

[Plan the training]
Fill Monday to Saturday with mitts, sparring, roadwork and more. Push too hard and he gets hurt. Teach techniques, shape his style, take him to camp. Early or late bloomer, you only find out by raising him.

[Pick the fights, chase the belts]
Take the offers that come in, or challenge the fighters ranked above. Negotiate purse and date with promoters, plan the weight cut and make weight. Japanese title, Asia-Pacific, then the belts of four fictional world bodies. Defenses, unification bouts, rookie tournaments, the New Year's Eve show and fights abroad.

[In the ring, you are the corner]
Fights play out round by round. Choose the game plan, treat cuts between rounds, and decide whether to encourage, scold or calm him. Spot the opponent's weakness and the fight turns. You can sim to the result, and you will be asked to step in when the drama comes.

[Run the gym]
Balance membership fees, sponsors and purses. Hire coaches, add equipment, move from a cramped walk-up to a station-front gym and then your own building. Rival gyms, year-end awards, and one day, handing the gym to a successor.

- 17 weight classes; Japanese, Asia-Pacific and world rankings and titles
- 20 ratings, fighting styles, personalities, body wear, 50 techniques
- A face for every fighter, fights with commentary, your gym's history
- All governing bodies, fighters and gyms are fictional
- Japanese and English
- Plays offline (ads and purchases need a connection)
- Ad-supported. "Remove Ads" (one-time) stops full-screen ads. It gives no gameplay advantage
- "Scout Tickets" (1, 3 or 10) each bring one top-talent kid through a master trainer's referral, and he always signs. His weight class, style and personality are random, with the odds shown before purchase. They are consumable, so any tickets left are lost if you delete the app

## 審査メモ（App Review Information、英文で入れる）

```
This is a single-player boxing gym management game. No account, login or server. Progress is saved only on the device. Japanese and English (follows the device language; switch in Settings).
All governing bodies, fighters, gyms and promoters are fictional. No real organizations or people are used.
Fights are shown as text commentary with simple status graphics. Cuts are mentioned in text (as in a real boxing broadcast), but there are no images of blood or injuries.
Ads: Google AdMob full-screen interstitials only (content limited to all ages, no tracking permission requested). One may appear when tapping "Next week" on the Home tab, at most once every 13 in-game weeks, never in the first in-game year and never right after one of your fights. No rewarded videos, no banners.
In-app purchases:
1. "Remove Ads" (non-consumable, boxing_boss_remove_ads): Gym tab > gear icon (top right) > "Remove ads". It only removes the full-screen ads. "Restore purchases" is in the same sheet.
2. "Scout Tickets" (consumable, boxing_boss_scout_ticket_1 / _3 / _10): Scout tab > "A Master Trainer's Referral" box > "Buy tickets". One ticket = one "master trainer's referral": exactly one kid with top talent (5 stars) always joins. The talent (5 stars) is fixed; weight class, style, personality, growth type, stance and age are random. All odds are shown before purchase: tap "See the odds" in the same box or in the purchase sheet. Tickets cannot be earned in game or by ads.
No gambling, betting or cash prizes.
Before release, AdMob may not deliver production ads, so you may not see an ad during review. Purchases can be tested in the Sandbox.
```

## アプリのプライバシー

バスケGM と同じ答え方（2026-11-06 ユーザー決定。Google の公式の開示に合わせた6項目）：おおよその位置情報・デバイスID・広告データ・その他の使用状況データ・クラッシュデータ・パフォーマンスデータ。
目的はサードパーティ広告とアナリティクス（クラッシュはアナリティクスだけ）、ユーザーに関連付けない、トラッキングに使わない。
プライバシーポリシー URL：https://boxing-boss.pages.dev/privacy.html （英語も同じページ）

## URL・著作権

- サポート URL：https://boxing-boss.pages.dev/support.html
- マーケティング URL：https://boxing-boss.pages.dev/ （AdMob が app-ads.txt を読みに来る）
- 著作権：2026 Tsuruhashi-sha（© は自動で付くので入れない）

## 配信する国

アプリ本体（無料）と課金アイテム4つを147か国（EU 27か国と中国本土を除く）。課金アイテムは設定済み。

## スクリーンショット（縦・iPhone 中型 1206x2622、日英各組）

`tool/screenshots/capture_test.dart` で作る。最初の3枚が検索結果に出る。
順番（1.1.1〜。2026-12-25 ユーザー決定）：ホーム → 星5のスカウト → 試合の合間 → 選手一覧 → ランキング → 能力 → 練習。
撮るときの決まり（`docs/app-pitfalls.md` #4・Apple 2.3.2・2.3.7）：読み込み中の画面を撮らない。値段を写さない。実在の名称を入れない。
課金の審査用（広告を消すが写った設定のシート）も同じ生成器で作る。

## 1.1.0 の新機能（このバージョンの最新情報）

日本語:

```
・統一王者に指名試合が重なったとき、団体に「延期を頼む」ことができるようになりました。通るかは王者の格とプロモーターとの付き合いしだいで、断られることもあります。
・引退した選手が「マネージャー」「カットマン」としてジムに残れるようになりました。選手時代の歩みで、腕と得意が変わります。
・スカウトの図鑑に、入門した時の星の数と今の星の数が並ぶようになりました。化けた子には印が付きます。
```

（★ は ASC で「無効な文字」と弾かれるので「星の数」にした。英語も star rating と書いた）

English:

```
- Unified champions with clashing mandatories can now ask a sanctioning body to postpone. Whether it works depends on the champion's standing and your promoter ties, and they may say no.
- Retiring fighters can now stay on as your manager or cutman. Their skill and knack reflect the career they had.
- The scouting log now shows each signed fighter's star rating at signing next to his rating today, and marks the ones who bloomed.
```

## 1.1.1 の新機能（このバージョンの最新情報）

日本語:

```
・App Store の対応言語に日本語が表示されるようにしました。
・細かな調整をしました。
```

English:

```
- The App Store now lists Japanese as a supported language.
- Minor adjustments.
```
