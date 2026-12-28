# バスケGM：バスケットボール球団の経営ゲーム — ストア掲載文(2026-11-23 書き直し、名前と検索の言葉は 1.1.1 で変更)

公開名義は「つるはし社」。本名・nami・0817 は入れない(`docs/public-identity.md`)。
文面はユーザーが見てから App Store Connect に入れる。

## 注意(先に読む)

- **App Store Connect は一部の記号を「無効な文字」として弾く**(護送ボートの提出で確認済み)。★ ■ … ―― • — を使わない。
  見出しは【】、箇条書きは「・」にする。markdown の `*` を貼らない。
- **リーグ名・チーム名・選手名は架空。** NBA に寄せているのは都市・地区・色・試合の仕組みまで。
  NBA・実在のチームの愛称・選手の名前を、掲載文・画像・キーワードに入れない(商標、審査 5.2)。「NBA」もキーワードに入れない。
- 「Basketball GM」は既存のゲームの名前なので使わない。英語の名前は「Basuke GM」(2026-11-23 ユーザー決定。公開ページも同じ)。
- 野球育成・サカマネ(同じ名義)と名前・説明・画像の作りが似ないようにする(審査 4.3)。「育成」「選手物語」「一代記」「クラブ経営」は使わない。
- **1.1.0(2026-12-19)で画面を英語に対応した。** 端末の言語が日本語なら日本語、それ以外は英語。英語のページ(English (U.S.))と英語の掲載画像を足す。
- 課金は「広告を消す」(370円・買い切り)と、1.2.0 からの新人選手チケット(消耗型、1枚300円・3枚800円。2026-12-27 ユーザー決定)。

## 名前・サブタイトル・キーワード

| 項目 | 日本語 | 英語 |
|---|---|---|
| 名前(30字まで) | バスケGM：バスケットボール球団の経営ゲーム | Basuke GM: Basketball Manager |
| サブタイトル(30字まで) | トレードとドラフトで優勝チームを作るシミュレーション | Trade and draft to win it all |
| キーワード(100字まで) | ゼネラルマネージャー,監督,オフライン,スポーツ,プレーオフ,采配,スカウト,戦術,リーグ,選手,移籍,契約,オーナー,コーチ,試合,運営,年俸,再建,アリーナ,ファイナル,籠球 | general,simulator,franchise,hoops,dynasty,offline,salary cap,playoffs,front office,coach,league |

- 上限は100**字**(100バイトではない。ボクシング会長が98字で通っている)。日本語は89字、英語は95字。
- 1.1.1(2026-12-26 ユーザー決定)で変えた。前は「バスケGM：球団を勝たせろ」/「Basuke GM」。公開後に検索順位を測り直す。

- ホーム画面の表示名は「バスケGM」(`ios/Runner/Info.plist`)。
- 名前とサブタイトルの語は検索に効くので、キーワードには重ねない(`test/store_listing_test.dart` が見張る)。

## カテゴリ・年齢

ゲーム ＞ スポーツ(主)、ゲーム ＞ シミュレーション(副)。年齢区分は 4+(暴力・賭け事・成人向けの表現なし。広告は全年齢向けに限る設定)。

## プロモーションテキスト(170字まで・審査なしで差し替えられる)

あなたは球団のGM。試合は選手にまかせて、勝てるチームを作るのが仕事。相手の考えを読んだトレード、指名するまで本当の力が分からないドラフト、年俸の上限とのにらみ合い。オーナーの信頼を失えば解任。何回優勝できるか。

## 説明文

あなたは、バスケットボールの球団のGM(ゼネラルマネージャー)。
試合は選手とコーチにまかせる。あなたの仕事は、選手を集めて、勝てるチームを作ること。

【東西30チームのリーグ】
東西の地区に分かれた30チームで、レギュラーシーズンは82試合。地区の上位はプレーオフへ、その下はプレーインで残りの枠を争う。どの回戦も4勝で勝ち抜け、ファイナルを制すれば優勝。シーズンの途中にはカップ戦とオールスターもある。

【トレードは、相手の考えを読む】
優勝を狙うチームは今すぐ勝てる選手を、立て直し中のチームは若手とドラフトの指名権を欲しがる。相手のGMの性格と欲しい型を見て、何を出して何を受け取るかを組み立てる。申し込む前に「相手に聞く」で反応が見える。相手から申し込みが届くこともある。

【ドラフトは、指名するまで分からない】
候補の力は幅でしか見えない。スカウトを送り、ワークアウトに呼ぶと幅が狭まる。プレーオフに出なかったチームは、くじで上位の指名を引ける。

【年俸の上限と、オフの駆け引き】
年俸の合計には上限があり、ぜいたく税の線を超えるとオーナーが渋い顔をする。契約が切れる主力を残すか、放すか。自由契約の大物には、他のチームと競って申し込む。

【オーナーと記者と、選手の気持ち】
シーズンの初めにオーナーと目標を話し合う。記者の質問や選手との約束は、守れば言葉に重みが出て、破れば信頼を失う。信頼がなくなれば解任。出番が減った選手の気持ちにも気を配る。

【チームの中も、経営も】
先発と控えの順、出場時間、チームの方針を決める。コーチを雇い、練習施設・医療・アリーナに投資する。入場料と売店で収支を合わせる。けがで主力が抜けることもある。

【任せてもらうチームを選ぶ】
30チームから選べる。優勝候補を引き継ぐか、どん底から立て直すか。難しさは3段階。

・東西30チーム、82試合、プレーインとプレーオフ、カップ戦、オールスター
・トレード(相手に聞く・指名権・保護付きの指名権)、ドラフト(くじ・スカウト・ワークアウト)、契約の延長、自由契約、ぜいたく税
・OVR と伸びしろ、細かい能力、選手の型と特性、選手ごとの顔
・受信箱(オーナー・選手・代理人・記者・スタッフから)、約束、MVP争い、各賞、リーグの歴史
・コーチ、施設、入場料と収支、GMの格と技能
・リーグ、チーム、選手の名前はすべて架空です
・オフラインで遊べます(広告と購入の確認には通信が必要)
・広告つき。「広告を消す」(買い切り)で、全画面広告が出なくなり、スカウトの追加とオーナーの説得も動画なしで使えます
・「新人選手チケット」(任意・使うとなくなります)で、自分で作った新人選手を1人、次のドラフトに出せます。作った選手は必ず自分のチームに入ります

## 英語の掲載文(1.1.0、2026-12-19。English (U.S.) のローカライズに入れる)

名前・サブタイトル・キーワードは上の表の英語の列。

### Promotional Text (EN)

You're the GM. The players play; you build the winner. Outsmart rival GMs, draft prospects you can only half see, juggle the cap. Lose the owner's trust and you're fired.

### Description (EN)

You are the general manager of a basketball team.
The players and coaches handle the games. Your job is to put the roster together and build a team that wins.

[A 30-team league, East and West]
Thirty teams split into two conferences play an 82-game regular season. The top seeds go straight to the playoffs, the next four fight it out in the Play-In. Every round is best-of-seven, and the team that wins the Finals takes the title. There's also an in-season Cup and an All-Star break.

[Trades: read the other GM]
Contenders want players who help now. Rebuilding teams want young talent and draft picks. Each rival GM has a personality and a wish list, so think about what to give and what to ask for. Use "Ask what they want" to see their reaction before you offer. Sometimes the offers come to you.

[The draft: you won't know until you pick]
You only see a prospect's rating as a range. Send scouts and bring players in for workouts to narrow it down. Teams that missed the playoffs get a shot in the draft lottery.

[The salary cap and the offseason]
Payroll has a cap, and going over the luxury tax line makes the owner frown. Re-sign your expiring stars or let them walk. Bid against other teams for the big free agents.

[The owner, the press, and the locker room]
Set goals with the owner before each season. Keep your promises to reporters and players and your word carries weight; break them and you lose trust. Run out of trust and you're fired. Keep an eye on the morale of players losing minutes.

[Inside the team, and the business]
Set the rotation, the minutes, and the team's philosophy. Hire coaches and invest in the practice facility, medical staff, and arena. Balance the books with ticket and concession prices. Injuries can take out a star at any time.

[Pick the team you take over]
Choose from all 30 teams. Take over a contender, or rebuild from the bottom. Three difficulty levels.

- 30 teams, 82 games, Play-In and playoffs, an in-season Cup, the All-Star Game
- Trades (ask what they want, draft picks, protected picks), the draft (lottery, scouting, workouts), extensions, free agency, luxury tax
- OVR and potential, detailed ratings, archetypes and badges, a face for every player
- An inbox (owner, players, agents, reporters, staff), promises, the MVP race, awards, league history
- Coaches, facilities, ticket prices and finances, GM level and skills
- All leagues, teams, and players are fictional
- Plays offline (ads and purchases need a connection)
- Contains ads. "Remove Ads" (one-time purchase) turns off full-screen ads and lets you use extra scouting and the owner appeal without watching a video
- Optional Rookie Tickets (consumable): enter one rookie you create in the next draft. He always joins your team

### What's New in 1.1.0

日本語:
英語に対応しました。端末の言語が英語(日本語以外)なら、画面がすべて英語になります。

English:
Now in English. If your device language is not Japanese, the whole game is shown in English.

### What's New in 1.2.0

日本語:

新人選手を自分で作れるようになりました。名前、顔、身長、ポジション、型、伸びしろ、特性、伸び方を決めて、次のドラフトに出すと、必ず自分のチームに入ります。
作ってみるのは無料です。ドラフトに出すときに「新人選手チケット」を1枚使います。

English:

Create your own rookie. Choose his name, face, height, position, archetype, potential, traits and growth, then enter him in the next draft. He always joins your team.
Creating a player is free. Entering him in the draft uses one Rookie Ticket.

## スクリーンショット(横画面。iPhone 2622x1206・iPad 13インチ 2752x2064 の2組、各8枚。最初の3枚が検索結果に出る)

`tool/screenshots/review_landscape_test.dart` を `STORE=1` で回す(iPad は `DEVICE=ipad` も付ける)。出力は `build/store_landscape/<端末>/`。
この中から8枚を選んで `marketing/screenshots/landscape/`(英語は `landscape_en/`)に置く(縦画面の `capture_test.dart` は使わない)。
**App Store に上げるのは、大きな一言を付けた `marketing/screenshots/store/{ja,en}/{iphone,ipad}/`**(1.1.1 から)。
`python tool/make_store_screenshots.py` で作る。順番と一言もこのスクリプトが正(1枚目は采配のコート)。

**撮るときの決まり**(`docs/app-pitfalls.md` #4・Apple 2.3.2・2.3.7):
- 読み込み中の画面を撮らない(生成器が検査する)。タイトル画面は撮らない。値段(¥370)を写さない。実在の名称を入れない。

## 審査メモ(App Review Information、英文で入れる)

```
This is a single-player basketball general manager simulation. No account, login or server. Progress is saved only on the device.
Games are simulated automatically; the player manages the roster through trades, the draft, contracts and free agency under a salary cap.
All leagues, teams and players are fictional. Real city names are used only as locations; no real team names, logos or players are used.
Ads are served by Google AdMob (limited to content suitable for all ages, no tracking permission requested).
There are three in-app purchases.
1) "Remove Ads" (non-consumable, basketball_career_remove_ads). It is in Settings: on the title screen, tap "Settings" ("設定" in Japanese, gear icon); during a game, tap "Title" ("タイトル") at the bottom of the left menu first. "Restore purchases" is in the same box.
2) Rookie Ticket x1 and x3 (consumable, basketball_career_rookie_ticket_1 and _3), new in 1.2.0. Start a career (pick any team), open "Team" in the left menu, tap "New rookie", type a name, then tap "Enter him in the draft (1 ticket)". With no tickets left, the ticket shop opens. One ticket enters the exact player the user designed in the next draft, and he always joins the user's team. Nothing is random.
Full-screen ads appear when continuing after every 30 games (never in the first season) and when a new season starts.
Rewarded videos are optional: extra scouting during each draft, and persuading the owner once per career after being fired.
No gambling, cash prizes or random paid items.
Before release, production ads may not be delivered yet; if a video shows "not ready", the app is working as designed. The purchase can be tested in the Sandbox.
```

## アプリのプライバシー

Google の公式の開示に合わせた6項目で答える(2026-11-06 ユーザー決定): おおよその位置情報・デバイスID・広告データ・その他の使用状況データ・クラッシュデータ・パフォーマンスデータ。
目的はサードパーティ広告とアナリティクス(クラッシュはアナリティクスだけ)、ユーザーに関連付けない、トラッキングに使わない。

## 配信する国

アプリ本体(無料)と課金アイテムの両方を147か国(EU 27か国と中国本土を除く)に設定済み(2026-11-23、ユーザー「他のアプリと同じ」)。アプリと課金アイテムは同じ国にそろえる。

## App Store Connect に入れたもの(2026-11-23)

- アプリ情報: サブタイトル・カテゴリ(ゲーム＞スポーツ・シミュレーション)。
- 1.0 のページ: プロモーションテキスト・説明文・キーワード・サポート URL・マーケティング URL・著作権・審査メモ(サインイン不要)。
- まだ: コンテンツ配信権(ユーザーが答える)・審査の連絡先・掲載画像(横画面で作り直す)・ビルド。年齢区分とアプリのプライバシーはこの日は確かめていない。
