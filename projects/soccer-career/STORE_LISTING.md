# ストア掲載情報（App Store）

**出す先は iOS だけ。** Android の雛形は残してあるが出す予定は無く、Web 版は
2026-09-26 に対象外と決まった（法務ページの置き場としてだけ残す）。
収益化の設計は [`docs/MONETIZATION.md`](docs/MONETIZATION.md) が正。

ここに書いた文字列のうち、**URL と商品IDとバンドルIDは
`test/distribution_test.dart` がアプリ側と突き合わせている**。片方だけ直すと
落ちる。

## 基本情報

| 項目 | 内容 |
|---|---|
| App 名（30字以内・ストア） | 選手キャリア－サッカー人生の育成シミュレーション |
| ホーム画面の名前 | 選手キャリア（`CFBundleDisplayName`。ストアの名前とは別でよい） |
| サブタイトル（30字以内） | ライバルと競い、代表へ。移籍も引退後も選ぶ物語 |
| バンドルID | `com.namiki.soccercareer` |
| カテゴリ | ゲーム（主: シミュレーション / 副: スポーツ） |
| App 名（英語・30字以内） | Player Career: Football Sim |
| サブタイトル（英語・30字以内） | A soccer RPG about one player |
| 対応言語 | 日本語と英語（`CFBundleLocalizations` = `[ja, en]`。`ja.lproj` と `en.lproj` の両方を置く） |
| 対応端末 | iPhone と iPad（`TARGETED_DEVICE_FAMILY` = "1,2"） |
| 対象年齢 | 4+ 想定。暴力表現・性的表現・ギャンブルなし。移籍金も年俸も架空のゲーム内通貨 |
| 価格 | 無料（シーズンの切れ目の全画面広告 + 買い切り1件 ¥400 + 消耗型2件 ¥300／¥800） |
| プライバシーポリシー | https://soccer-career-49p.pages.dev/legal/privacy.html |
| 利用規約 | https://soccer-career-49p.pages.dev/legal/terms.html |
| サポートURL | https://soccer-career-49p.pages.dev/legal/support.html |

> **`soccer-career.pages.dev` は他人のサイト**（同じ着想の別アプリが先に
> 取っている）。Cloudflare が後ろに `-49p` を足したのはそのためで、
> こちらの正しい住所は上の3つ。短いほうに直してはいけない。

## 掲載は日英（2026-11-22。2026-10-01 の「日本語だけ」を外した）

**外す条件は最初から書いてあった**——「英語の掲載が要るようになるのは、
アプリを英語に対応させたとき」。2026-11-21 に段階1〜3が終わり、
**訳さないと決めたもの以外は中身が全部英語**になったので、ここで外す。

外すときに**3つを揃える**（どれか1つだけ直すと食い違う）:

| 揃えるもの | 中身 |
|---|---|
| `ios/Runner/Info.plist` | `CFBundleLocalizations` に `en` を足す |
| `ios/Runner/en.lproj/InfoPlist.strings` | 置く。**これが無いと App Store は言語として認めない**（`ja.lproj` を置いた経緯と同じ） |
| この表の「対応言語」 | `[ja, en]` |

- **⚠ 配信は約140か国に出ていて、ストアの「言語」欄には前から英語も
  出ていた**（`knownRegions` に `en` があり、既定の言語が英語のため）。
  実際 `itunes.apple.com/lookup` は 1.1.1 の時点で `['EN','JA']` を返していた。
  **英語で探した人には「英語対応」に見えていて、中身だけが日本語だった。**
  これが英語化を始めた理由そのもので、ここで嘘でなくなる。
- **掲載画像も英語で撮る**（`--dart-define=LANG=en` →
  `marketing/screenshots/en/` と `marketing/screenshots_ipad/en/`）。
  日本語の絵を英語のページに貼ると、同じ嘘の見た目版になる。
- **課金アイテムの英語は前から入れてある**（B-2 の「App Store の
  ローカリゼーション」）。あれは掲載ページではなく OS の購入シートと
  審査員が見るもので、掲載の言語とは別の話。

## 英語の掲載（貼る文面）

> **`test/distribution_test.dart` が長さと記号を見張っている。**
> 日本語の文面と同じ検査を英語にも掛けてある
> （**英語は空白も1字として数える**ので、日本語より厳しい）。
> 見出しは日本語が【】、**英語は [ ]**（`ios-app-release` スキルの実地の記録）。

### プロモーションテキスト（英語）

```
The final. Fifth kick. Miss and it is over. One player, one life, every choice yours. And after you retire, you can go back and live the one you did not take.
```

### 説明（英語）

```
You make one footballer and live his life, from an unknown second-tier club to the day he retires. Only the moves you pick during a match become your rating, and that rating is what brings the transfer calls. There is nothing to idle through.

[It starts near the bottom of the second tier]
Your first club is one of the weaker sides in some country's second division. You are eighteen, up from the academy, and you cannot even get on the bench. Whether you climb is decided only by what you choose inside the ninety minutes, week after week.

[Six beginnings, and one rival for twenty years]
Star of a small town, released by an academy, alone in a new country. The strength is the same, but the first year and the first goal are not. Someone your age sets off on the same day. He may get there first, you may face him as an enemy, and you may end up on the same side.

[The heart of it is choosing in the match]
You play every game of a season, but they do not all carry the same weight. A big one gives you six situations, an ordinary one gives you two. Each situation offers three moves, and each move shows the odds of it coming off as a percentage. Play safe and build your rating, or take the move that pays if it lands. There are more than 90 situations, and the moves on offer change when you are chasing a game or holding on to one.

[Cup finals and the world tournament]
A cup final is played on its own terms: the walk out, the words at half-time, extra time, penalties. When it is your turn, you pick left, middle or right. Every four years, 48 nations meet. If you are called up you play it one game at a time. If you are not, there is a summer when the phone does not ring.

[You decide which way he grows]
Name a trick you are going for and that is the one you get. There are 22 of them, and once one is learned you can hold it back as a trump card in a match. The training for the week, the rest, the condition. Push on in a week below 40 and the odds of an injury climb.

[Eleven countries and a pyramid of leagues]
Leagues stand at different heights, and every country has its own foreigner quota and work permit rules. The higher the division, the higher the standard asked of you. The line for a call-up, the domestic cup, the continental cup. Where you rank in the world is always visible.

[A transfer is whether anyone calls]
When a season ends, offers come according to what you did. Take the wages, the minutes or the standing, or extend where you are. You pick your own agent, and you can have him put your name about.

[75 traits, and more than 50 things that happen off the pitch]
Character and habits arrive as traits, and they change how you grow and what comes your way. A transfer rumour, a change of manager, family, coming back from an injury.

[Become the legend of a club]
Stay, and a banner goes up. Then a song, then a mural in the town. On the last day it may be a retired number, or a statue.

[What is left after you retire]
A film of about forty seconds tells the whole career, and you can send it to anyone. You can also go back to one of the days that decided it and live the other choice. The first life is not lost, and the two are laid side by side at the end. Your player takes his place among the names who came before.

[About saving]
The record lives on this device only. There is no account and no sign-in. Show the transfer code and you can carry on from another device.

[About ads and purchases]
A full-screen ad appears only at the break between seasons. Nothing interrupts a match or a menu, and there are no banners. Buy Remove ads to stop them. A Genius Ticket lets you choose the potential and traits of one new player before you start; the game plays the same to the end without it. Nothing on sale makes a player you have already started stronger.

Club names, league names and competition names are all fictional. Only the country names are real.
```

### キーワード（英語）

**App 名とサブタイトルに入れた語は書かない**（日本語側と同じ理屈）。
`Player Career: Football Sim` と `A soccer RPG about one player` で
player / career / football / sim / soccer / RPG を取ってある。

```
transfer,manager,club,league,youth,academy,contract,striker,goalkeeper,tactics,offline,simulation
```

## 新機能（2.1.0 のリリースノート・案）

日本語:

```
「天才チケット」を追加しました。これから始める選手の才能と、特性を3つまで、自分で決められます。
選手を作る画面と引退の画面から入れます。始まりの強さと最初のクラブは、ふつうの選手と同じです。
チケットを使わない始め方は、これまでと変わりません。
```

英語:

```
New: Genius Tickets. Choose the potential and up to three traits of a new player before you start.
You will find them on the player creation and retirement screens. The player starts at the same level, at the same size of club, as any other.
Starting without a ticket works exactly as before.
```

## 新機能（2.0.0 のリリースノート）

日本語:

```
選手の人生が、始まりから引退のあとまでつながりました。

・始まりの物語を6つから選べます。同じ日に歩き出した同期と、20年競い合います。
・世界大会を1試合ずつ戦えます。2030年から4年に1度、48か国。
・カップの決勝が特別になりました。ハーフタイム、延長、PK戦まで自分で選びます。
・クラブに居続けると、横断幕、応援歌、壁画、そして銅像。街の伝説になれます。
・引退すると、一生が約40秒の記録映像になります。動画で送れます。
・引退後に「あの時の選択」へ戻り、選ばなかったほうの人生を生き直せます。
・ほかのクラブも昇格、降格し、強さが変わるようになりました。

今のキャリアはそのまま続きから遊べます。やり直せるのは、更新したあとの選択からです。
```

英語:

```
A career now runs from how it began to what comes after.

- Choose one of six beginnings, and grow up against a rival who sets off on the same day.
- Play the world tournament one game at a time. Every four years from 2030, 48 nations.
- Cup finals are special now: half-time, extra time and penalties are yours to call.
- Stay at a club and become its legend: a banner, a song, a mural, maybe a statue.
- When you retire, your career becomes a film of about forty seconds. Send it as a video.
- After you retire, go back to a choice that decided it and live the other life.
- Other clubs now go up and down too, and grow stronger or weaker.

Your current career carries on as it is. You can go back to choices made after this update.
```

## 新機能（1.4.0 のリリースノート）

日本語:

```
・ウイングが代表に呼ばれやすくなりました。ほかのポジションと同じくらい招集されます。
・自動で「区切りまで」進めているあいだに構想外になったら、「残って課題をこなす」を選んで戻りにいきます。自分で選んだ道はそのまま変わりません。
```

英語:

```
- Wingers now get called up to the national team about as often as players in other positions.
- If you fall out of the manager's plans while playing "To the next break", the game now picks "Stay and do the work" for you. A path you chose yourself is never changed.
```

## 新機能（1.2.0 のリリースノート）

日本語:

```
英語に対応しました。画面の枠だけでなく、試合の局面74・特性75・出来事48・
遊び方ガイド・世界の国とクラブまで、中身をすべて英語で読めます。
拠点の右上の ⋮ から、いつでも切り替えられます。
```

英語:

```
The game is now in English. Not just the frame of the screens: the 74 match situations, the 75 traits, the 48 things that happen off the pitch, the how-to-play guide and the countries and clubs of the world all read in English. Switch at any time from the menu at the top right.
```

## プロモーションテキスト（170字以内・審査なしで差し替えられる）

```
決勝。5番目。外せば、終わる。
1人のサッカー選手の人生を、始まりから引退まで選んでいくゲームです。引退したあとも、あの日に戻って、選ばなかったほうの人生を生き直せます。
```

## 説明（4000字以内）

> **App Store Connect は一部の記号を「無効な文字」として弾く**（護送ボートの
> 2026-09-28 の提出で確認）。画面には
> 「このフィールドには1つ以上の無効な文字が含まれています」としか出ないので、
> **どの字が悪いのか読めない**。通ったのは **見出しが【】・箇条書きが「・」と「-」**の形。
> `■ … ―― • — ★` は使わない。
> **markdown の `*` も書かない**——強調にならず、アスタリスクがそのまま説明に出る。
> `test/distribution_test.dart` の「App Store Connect が弾く記号を、貼る文面に
> 入れていない」が見張る（2026-10-01。入れると落ちることを確かめてある）。


```
サッカー選手を1人つくって、2部の無名クラブから引退までを生きるゲームです。
試合中に選ぶ手だけが評価点になり、その評価点が移籍の話を呼びます。
放置でも数字合わせでもありません。

【2部の下位から始まる】
最初のクラブは、どの国の2部でも下のほうにいるクラブです。あなたは18歳の
育成年代上がりで、ベンチにも座れないところから始まります。上に行けるかは、
毎週の90分の中で何を選んだかだけで決まります。

【6つの始まりと、20年の同期】
町クラブの星、ユースを落とされた少年、単身海外へ。強さは同じで、最初の
1年と最初の目標が違います。同じ日に歩き出した同期が1人います。先を越され、
敵として当たり、いつか味方になるかもしれません。

【中核は、試合中の選択】
1シーズンの全試合を戦います。ただし濃さは試合で変わります。大一番は
6つの局面が立ち、ふつうの試合は2つ。局面ごとに3つの手が出て、それぞれに
通る見込みが%で出ます。安全に回して評価点を刻むか、通れば大きい手に
賭けるか。局面は90以上。追いかける展開・守り切る展開では出る手が変わります。

【カップの決勝と、世界大会】
決勝だけは流れが違います。入場、ハーフタイムの一言、延長、そしてPK戦。
自分の番が来たら、左・中央・右を選びます。世界大会は4年に1度、48か国。
選ばれれば1試合ずつ戦い、選ばれなければ、電話の鳴らない夏が来ます。

【伸ばす方向を自分で決める】
狙う技を選ぶと、そこだけが伸びます。22の個人技は、覚えてはじめて試合の
切り札として構えられるようになります。週の練習、休み方、コンディション。
40を切った週に無理をすれば、怪我の目が上がります。

【11の国と、リーグのピラミッド】
国ごとにリーグの格が違い、外国人枠と労働許可のルールも違います。
上の国の1部に行くほど、要求される水準が上がります。代表に呼ばれる線、
カップ戦、大陸カップ。「いま自分は世界の何番目にいるか」が常に見えます。

【移籍は、話が来るかどうか】
シーズンが終わると、成績に応じて話が来ます。年俸を取るか、出場機会を取るか、
格を取るか。契約を延ばすこともできます。代理人は自分で選び、売り込ませる
こともできます。

【75の特性と、50を超える出来事】
性格や癖が特性として付き、伸び方と出来事の出方が変わります。移籍の噂、
監督の交代、家族のこと、怪我からの復帰。選んだ答えはそのまま記録に残ります。

【クラブの伝説になる】
1つのクラブに居続けると、横断幕が出て、応援歌ができ、街に壁画が描かれます。
引退の日には、永久欠番か銅像が待っているかもしれません。

【引退したあとに、もう一度選べる】
一生が約40秒の記録映像になり、そのまま送れます。そして「あの時の選択」に
戻って、選ばなかったほうの人生を生き直せます。元の人生は消えません。
最後に、2つの人生を左右に並べて比べられます。

【保存について】
記録はこの端末の中にだけ置かれます。アカウント登録もログインもありません。
引き継ぎコードを出しておけば、別の端末でも続きから遊べます。

【広告と課金について】
全画面広告はシーズンの切れ目にだけ出ます。試合中にもメニュー操作にも
割り込みません。バナー広告はありません。
「広告を消す」を買うと出なくなります。
「天才チケット」は、これから始める選手1人の才能と特性を自分で決められる
ものです。使わなくても最後まで同じように遊べます。始めた選手を強くする
ものは1つも売っていません。能力も金も出場機会も、
釣り合いを測って決めたもので、売った瞬間にその調整が意味を失うからです。

クラブ名・リーグ名・大会名はすべて架空です。国名だけ実在のものを使っています。
```

## 星（評価）について

**星が0のままだと、見つけてもらっても入手されない。** アプリの中から
`SKStoreReviewController`（`in_app_review`）で評価を頼む導線を入れてある
（`lib/feedback/review_prompt.dart`）。

- 3季を終えてから、**良い季**（監督の期待を達成・優勝・昇格）にだけ頼む。
- **全画面広告を出した回は見送る**（閉じた直後に評価を求めない）。
- 頼むのはキャリアを通して1度だけ。出す・出さないは OS が決める（年3回まで）。

申請の前に特別な設定は要らない。App Store Connect 側の作業も無い。

## キーワード（App Store キーワードフィールド、100字以内）

**App 名・サブタイトルに入れた語は、ここに書かない。** App Store は
「名前 + サブタイトル + キーワード」をまとめて索引し、語の組み合わせは
自分で作る。同じ語を二度書くと、その字数ぶんだけ当たる語が減る。
（上の名前とサブタイトルで サッカー/選手/人生/育成/キャリア/シミュレーション/
ライバル/代表/移籍/引退/物語 を取ってあるので、ここには入れていない。
「戦術」は 2.0 でサブタイトルからこちらへ移した。順位が下がったら次の版で戻す）

```
フットボール,成長,クラブ,リーグ,監督,プロ,ユース,オフライン,RPG,契約,スポーツ,ゲーム,戦術,戦略,海外,名門,ストーリー,同期,世界大会,決勝,日本,ドラマ,伝説,分岐,エース
```

## アプリアイコン

**手で描かない。生成器がある。**

```bash
python tool/make_icons.py
```

iOS・Android・Web の全サイズを一度に書き出す。図案は**緑地に白いユニフォームと
背番号 10**（2026-09-26 に、緑地に白いボールから変更）。

- **ボールは一覧で埋もれる。** 同じ棚のサッカーゲームはほぼ全部が緑と
  ボールで、44px では見分けが付かない。ユニフォームと番号なら
  「1人の選手を遊ぶゲーム」まで伝わる。
- **番号は 40px 以上でだけ入れる**（`NUMBER_MIN`）。それより小さいと
  2桁が潰れて滲みにしか見えないので、布の形だけで見せる。
- **番号の大きさは布の幅から決める。** 決め打ちにしていたら、1024 と
  maskable（端が切られるので内側に寄せる版）で**番号が布から横へはみ出して
  緑の上に乗っていた**。安全域で布が縮むぶんも自動で付いてくる。
- 書体はアプリの同梱フォント（NotoSansJP-Bold）。ストアの絵と中の書体が揃う。
- **1024 は透過も角丸も持てない**（Apple が弾く）。
  `test/distribution_test.dart` の「アプリアイコンが、App Store の求める形で
  揃っている」が寸法とアルファの有無を見張る。

## スクリーンショット

**手で撮らない。生成器がある。**

```bash
flutter test tool/screenshots/capture_test.dart
```

`tool/` に置いてあるのは、これがテストではなく生成器で、実行するとファイルを
書き換えるため。`test/` の外なので CI では回らない。

| 出力先 | 寸法 | 用途 |
|---|---|---|
| `marketing/screenshots/` | 1290x2796 | iPhone 6.7インチ |
| `marketing/screenshots_ipad/` | 2064x2752 | iPad 13インチ |

iPad ぶんが要るのは、アプリが iPad でも動く設定（`TARGETED_DEVICE_FAMILY` =
"1,2"）になっているため。iPhone だけだと「13インチのiPadディスプレイの
スクリーンショットをアップロードする必要があります」で提出できない
（`soccer-manager` で実際に止まった）。

| ファイル | 画面 | 上の一行 |
|---|---|---|
| `01-final.png` | 決勝のPK戦（左・中央・右） | 決勝。5番目。外せば、終わる。 |
| `02-life.png` | 一生が1枚（場面の絵を4つ） | 落とされた少年が、街の伝説になるまで。 |
| `03-two-lives.png` | 2つの人生 | あの夏、移籍していたら。 |
| `04-rival.png` | 同期の20年 | 同じ日に始まった、もう1人。 |
| `05-world-cup.png` | 世界大会 | 4年に1度の夏を、1試合ずつ。 |
| `06-origin.png` | 始まりの物語 | どこから始めるかも、選べる。 |
| `07-match.png` | 試合中の3択 | 1試合ずつ、自分で選ぶ。 |
| `08-player.png` | 能力 | 伸びたところが、数字で残る。 |

1〜3枚目の順番は 2026-12-25 にユーザーが決めた（一覧では1枚目しか見られない）。

撮り直しが必要になるのは、画面の見た目や文言を変えたとき。

### 撮るときに踏んだ穴（同じ穴を二度掘らないために）

- **1季目を撮ると、総括が「20クラブ中19位・0ゴール・監督の期待には届かな
  かった」になる。** 嘘ではないが、ストアの1枚として出すものではない。
  いまは種を固定して4季目を撮っている（`captureSeed` / `captureSeason`。
  選び方は `tool/screenshots/probe_test.dart` で8通り回して決めた）。
- **テストの既定では影が「ぼかさない真っ黒」で描かれる**
  （`debugDisableShadows`）。右下のボタンが黒い輪で囲まれたように写る。
  焦点の輪だと思って焦点のほうをいじっていたが、原因は影だった。
- **アイコンフォントを読まないと、アイコンが全部豆腐（□）になる。**
  生成器は読み込み、見つからなければ止まる。
- 帯の高さと文字は端末の幅に比例させる。固定値だと iPhone で2行に折り返して
  帯からはみ出し、iPad では豆粒になった。

### iPad は対象に残す（2026-09-26 決定）

`soccer-manager` に合わせた。あちらも `TARGETED_DEVICE_FAMILY` = "1,2" で、
iPad の絵を9枚用意している。

合わせたのは対象端末だけではない。**広い画面での中身の広げ方も揃えた**。
`soccer-manager` は同じ役の `ResponsiveBody` を **720** にしていて iPad の絵の
幅が埋まっているが、こちらは `ReadableWidth` が **520** で、中身が真ん中の
細い1列に収まり左右が大きく空いていた。720 に揃えたところ、出身国の札・
練習の札・能力の棒が横に並んで幅が埋まった。

**スマホでは1ピクセルも変わらない**（画面幅 390〜430 はどちらの値より狭いので
常に画面いっぱいになる）。iPhone の8枚は前と同じバイト列のままで、
変わったのは iPad の8枚だけ。

だから**スマホだけ見ていると、520 に戻しても誰も気付かない**。
`test/ui_test.dart` の「iPad の幅では、中身が細い1列に縮こまらない」が
1032幅で中身の幅を測って見張っている。

## レビュー用メモ（App Store Connect の「レビュー用メモ」欄）

```
・クラブ名・リーグ名・大会名はすべて架空の名称です。国名のみ実在の地名を
　使っていますが、実在のクラブ・団体・選手は登場しません。
・ゲーム内の「年俸」「移籍金」「貯蓄」はすべて架空のゲーム内通貨で、
　実際の金銭のやり取りはありません。賭博の要素はありません。
・アカウント登録・ログインはありません。進行状況は端末内にのみ保存されます。
・App内課金は3件です。「広告を消す」(非消耗型・400円)、
　「天才チケット 1枚」(消耗型・300円)、「天才チケット 3枚」(消耗型・800円)。
・天才チケットは、新しい選手を1人始めるときに1枚使い、その選手の才能と
　特性を利用者が自分で選びます。中身が抽選で決まることはありません。
・天才チケットの確認方法: 選手を作る画面の「天才チケットで才能と特性を決める」
　から選手名と代理人を選び、「この選手で始める」を押すと購入画面が出ます。
・購入の復元はメニューの「広告について」から行えます(「広告を消す」のみ)。
```

## 配信する国（2026-10-01 決定）

**サカマネ・護送ボートと同じ**。日本を含めた全地域から、下の33か国を外す。
課金アイテムの「配信状況」と、アプリの「価格および配信状況」で**同じものを選ぶ**
（課金アイテムだけ広いと、買えない国に商品が並ぶ）。

| 外すもの | 理由 |
|---|---|
| EU 27か国 | デジタルサービス法。「トレーダー」で申告すると住所などの連絡先の公開が要る |
| 英国・スイス・ノルウェー・アイスランド・リヒテンシュタイン | AdMob の同意画面（UMP）が要る国。2026-09-30 にユーザーが護送ボートで外すと決めた |
| 中国本土 | ゲームの配信に許可番号が要る |

EU 27: アイルランド・イタリア・エストニア・オーストリア・オランダ・キプロス・
ギリシャ・クロアチア・スウェーデン・スペイン・スロバキア・スロベニア・チェコ・
デンマーク・ドイツ・ハンガリー・フィンランド・フランス・ブルガリア・ベルギー・
ポーランド・ポルトガル・マルタ・ラトビア・リトアニア・ルクセンブルク・ルーマニア

- **トレーダーでない区分なら EU にも出せる**（その場合、EU の利用者には
  消費者保護の権利が適用されない旨が表示される）。外すかは毎回確かめる決まりで、
  このアプリでは**他の2本に揃えた**。
- **公開後に外から確かめられる**。護送ボートで実際にそうした:

```bash
curl -s "https://itunes.apple.com/lookup?id=6817971889&country=de" | head -c 200
```

`resultCount` が 0 なら、その国には出ていない（日本は `country=jp` で 1 になる）。

## App プライバシー（データ収集の申告）

**「データを収集しない」を選んではいけない。** AdMob を組み込んでいるため、
広告識別子（IDFA）・おおよその位置（IPアドレス由来）・端末情報が Google に
取得される。

- 「識別子 > デバイスID」を **「サードパーティ広告」** の目的で申告する。
- 提供者自身（つるはし社）は何も収集していない。アカウントもログインも無い。
- **ATT（App Tracking Transparency）の許可は求めない**（2026-09-26 決定）。
  求めないので、`NSUserTrackingUsageDescription` も入れていない。
  パーソナライズ広告は使えないが、同意ダイアログも出ない。
- 詳細は AdMob の公式ガイダンスに従う。

## 出す前の点検

```bash
python tool/preflight.py
```

30項目を機械で当てる（アイコンの枚数とアルファ・絵の寸法・課金の審査用スクリーンショット・商品ID・
バンドルID・法務ページのURL・Info.plist・雛形の残り・公開文面の名義）。
**CI のテストの後で毎回回る**ので、普段は意識しなくてよい。
提出の直前に手元で1回走らせて、`要対応 0 件` を確かめる。

ビルドしたものに管理画面が入っていないかは別の道具:

```bash
flutter build web --release && python tool/check_release.py
```

## 公開した（2026-10-07）

**1.0 が App Store で販売中。** https://apps.apple.com/jp/app/id6817971889
10-02 提出 → 10-07 承認 → 自動リリースでそのまま公開。
下のチェックリストは全部通った。**次に出すのは更新**なので、
段取りは `docs/RELEASE.md` を見る。

配信国は外から確かめてある（日本・米国・韓国・豪州は出ていて、EU・英国・中国本土は出ていない）:

```bash
curl -s "https://itunes.apple.com/lookup?id=6817971889&country=de" | head -c 60
```

## 申請チェックリスト

コンソール側の作業手順は [`docs/MONETIZATION.md`](docs/MONETIZATION.md) の
「残っていること」が正。ここは「ストアの画面で何を埋めるか」。

- [ ] 上のプライバシーポリシーURL・利用規約URL・サポートURLをブラウザで開いて
      表示を確認した（`-49p` の付いたほうであること）
- [ ] App Store Connect でアプリレコードを作成した
      （バンドルID `com.namiki.soccercareer`）
- [ ] App 名「選手キャリア」が取れることを確認した（先に取られていたら変える）
- [ ] アプリ内課金の商品を1件登録した（IDを1文字も違えないこと）
      - `soccer_career_no_ads`（**非消耗型**・¥400）
- [ ] 2.1.0: 天才チケットの2件を登録し、版と一緒に審査へ出した
      - `soccer_career_genius_ticket_1`（**消耗型**・¥300。表示名 天才チケット 1枚 /
        1 Genius Ticket、説明 才能と特性を決めた選手を1人始められます /
        Choose the potential and traits of 1 player）
      - `soccer_career_genius_ticket_3`（**消耗型**・¥800。表示名 天才チケット 3枚 /
        3 Genius Tickets、説明 才能と特性を決めた選手を3人始められます /
        Choose the potential and traits of 3 players）
      - 審査用スクリーンショットは2件とも `marketing/iap_review/genius_ticket.png`
- [ ] 配信国を上の「配信する国」のとおりにした
      （**課金アイテムの「配信状況」とアプリの側で同じもの**）
- [ ] その課金アイテムの**審査用スクリーンショット**を上げた
      （`marketing/iap_review/remove_ads.png`。**必須**。
      `flutter test tool/screenshots/iap_review_test.dart` で作る）
- [ ] AdMob のアプリIDを `ios/Runner/Info.plist` の
      `GADApplicationIdentifier` に書いた（既定は Google のテスト用ID）
- [ ] 広告ユニットIDを `--dart-define=ADMOB_INTERSTITIAL_IOS=...` で渡して
      ビルドした（渡し忘れると「広告はテスト用のままです」と赤字が出る）
- [ ] スクリーンショットを生成した（iPhone 8枚 + iPad 8枚）
- [ ] 「購入の復元」導線が動くことを確認した（**審査要件**）
      ※ 復元で戻るのは非消耗型の「広告を消す」だけ
- [ ] App プライバシーで「識別子 > デバイスID」を
      「サードパーティ広告」の目的で申告した
- [ ] 年齢制限レーティングのアンケートに回答した
- [ ] サポートURLを登録した（必須）
- [ ] キーワード（100字以内）を上から転記した
- [ ] レビュー用メモを上から転記した
- [ ] 輸出コンプライアンスの申告が求められないことを確認した
      （`Info.plist` の `ITSAppUsesNonExemptEncryption=false` で自動回答される）
- [ ] **実機でリリースビルドを1度起動し、新規開始〜1試合〜シーズン終了まで
      通した**（まだ一度も実機で動かしていない）

## 注意

- **販売元には本名が出る。** 個人の Apple Developer アカウントで出すと、
  App Store の「販売元（Seller）」に**登録した個人名がそのまま表示される**
  ——公開名義の「つるはし社」ではない。`soccer-manager` を出したときに
  そうなっている（2026-09-24）。
  屋号で出すには組織アカウント（D-U-N-S 番号の取得が要る）へ切り替えるしかなく、
  **アプリ側でできることは何も無い**。出す前に知っておくこと。
- バンドルID `com.namiki.soccercareer` は**公開後は変更できない**。
  `soccer-manager`（`com.namiki.soccermanager`）と発行者を揃えてある。
- Dart のパッケージ名は `soccer_career` のままでよい（ストアからは見えない）。
- 公開名義は**つるはし社**。個人名・個人のアドレスは掲載文にも法務ページにも
  出さない。連絡先は `sakamane.support@gmail.com`。
