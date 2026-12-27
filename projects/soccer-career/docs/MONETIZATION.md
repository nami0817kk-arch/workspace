# 収益化（iOS）

**2026-09-25 に仕組みを入れた。** 出す先は iOS だけ（Android の雛形は残してあるが、
出す予定は無い）。Web 版には広告も課金も無い。

`soccer-manager` が同じ形で動いているので、そちらを先例にしている
（`projects/soccer-manager/docs/RELEASE_GUIDE.md`）。

## 何を売るか

| 商品 | 商品ID | 種別 | 中身 |
|---|---|---|---|
| 広告を消す | `soccer_career_no_ads` | 非消費型（買い切り）¥400 | シーズンの切れ目の全画面広告が出なくなる |
| 天才チケット 1枚 | `soccer_career_genius_ticket_1` | 消費型 ¥300 | 才能と特性を決めた選手を1人始められる（2.1.0） |
| 天才チケット 3枚 | `soccer_career_genius_ticket_3` | 消費型 ¥800 | 同じものを3枚 |

**始めた選手を強くするものは売らない。** 伸びしろも金も出場機会も `balance_sim` で
測って釣り合わせてきたもので、売った瞬間にその調整が意味を失う。
`test/monetize_test.dart` の「始めた選手を強くするものは1つも無い」が、商品を
足したときに落ちる。天才チケットの決まりは `CLAUDE.md` の「収益化」。

リワード広告も置いていない。**見返りに渡せるものが「金」か「伸びしろ」しか無い**
——どちらも売らないと決めたものなので、広告で配るのも同じこと。

## 広告をいつ出すか

`lib/monetize/monetization.dart` の `shouldShowSeasonAd` が1か所で決める。

- **シーズンの画面を閉じたあと**だけ（`HubScreen._endSeason`）。試合中にも
  メニューにも割り込まない。バナーは出さない。
- **1シーズン目の終わりから出る**（`adsFromSeason` = 1）。出る場所が季末しか
  無いので、無料にした季はそのまま機会から消える（実測 **18.6回/キャリア**）。
- 前の広告から **3分**（`adInterval`）あいていること。シーズンは自動で
  飛ばせるので、置かないと連発する。**手で進める人には当たらない。**
- **引退した季も数える。** キャリアで最後の1回になる。
- 買った人には出さない。

## 星（評価）

`lib/feedback/review_prompt.dart`。**広告や課金とは別の話だが、入手率に
一番効くのがここ**——星が0のままだと、見つけてもらっても入手されない。

3季を終えてから、良い季（目標達成・優勝・昇格）にだけ、キャリアで1度だけ頼む。
**広告を出した回は見送る**（`showSeasonAd` が出せたかを返すので、それを見る）。
コンソール側の作業は無い。

## 手元で済んでいること

- `lib/monetize/`（広告・課金・出す条件）。Web とテストでは**何もしない実装**に
  切り替わる（`createAdService` / `createPurchaseService`）。
- `lib/ui/screens/support_screen.dart`（広告の画面。**購入の復元**を含む）。
  メニューの「広告について」から開く。
- `ios/Runner/Info.plist` に `GADApplicationIdentifier`・`SKAdNetworkItems`（50件）・
  `ITSAppUsesNonExemptEncryption`・`CFBundleLocalizations`。
- `legal/privacy.html` / `terms.html` / `support.html`。Pages のデプロイで
  `/legal/` に出る。
- `web/app-ads.txt`（AdMob の発行者ID。`soccer-manager` と同じ発行者）。
- `test/monetize_test.dart`（13本）と `ui_test` の2本。

## 残っていること（コンソール側の作業）

**既定のままでは収益は発生しない。** 広告IDは Google のテスト用にしてあり、
差し替え忘れても規約違反にならないようにわざとそうしている。

### 1. AdMob

1. https://apps.admob.com で **iOS アプリを1つ登録**する（発行者アカウントは
   `soccer-manager` と同じものが使える）。
2. **インタースティシャル**の広告ユニットを1つ作る。リワードは要らない。
3. 控えるもの:
   - **アプリID**（`ca-app-pub-xxx~yyy`、`~` 区切り）
   - **広告ユニットID**（`ca-app-pub-xxx/zzz`、`/` 区切り）
4. アプリIDを `ios/Runner/Info.plist` の `GADApplicationIdentifier` に書く。
5. ユニットIDはビルド時に渡す:

```bash
flutter build ipa --release \
  --dart-define=ADMOB_INTERSTITIAL_IOS=ca-app-pub-xxxx/zzzz
```

> 渡し忘れると、アプリ内の「広告について」画面に
> **「広告はテスト用のままです」** と赤字で出る（`usingTestAdUnit`）。

### 2. App Store Connect

**画面に何を入力するかは [`../STORE_LISTING.md`](../STORE_LISTING.md) が正**
（App 名・サブタイトル・説明・キーワード・レビュー用メモ・スクリーンショット・
App プライバシーの申告・申請チェックリスト）。ここは仕組みの側だけを書く。

1. 新しい App を作る。**Bundle ID は `com.namiki.soccercareer`**
   （`ios/Runner.xcodeproj` に既に入っている）。
2. **App内課金**を登録する。IDは上の表のとおりで、1文字でも違うと
   アプリ側から見つからない。
   - `soccer_career_no_ads` — 非消耗型（¥400）。登録済み
   - `soccer_career_genius_ticket_1` — 消耗型（¥300）。2.1.0 と一緒に審査へ出す
   - `soccer_career_genius_ticket_3` — 消耗型（¥800）。同上

   > **「応援する」（消耗型）は 2026-10-01 に外した**（ユーザーの判断）。
   > 消耗型は復元できないので取りこぼすと払った額がそのまま消え、しかも
   > ゲームには何も起きないので割に合わない、という理由だった。
   > 天才チケットは、保存できてから完了を返す形で取りこぼしを防いでいる。
   価格はストア側で決める（アプリには持たせていない）。
   どちらもアプリ本体とは**別に審査**がある。
3. URL を入れる:
   - プライバシーポリシー `https://soccer-career-49p.pages.dev/legal/privacy.html`
   - サポート `https://soccer-career-49p.pages.dev/legal/support.html`
4. プライバシー（App のプライバシー）の申告:
   - 提供者が集めるものは**無し**。
   - 第三者（AdMob）が**識別子**と**利用状況データ**を広告のために取得する。
   - **トラッキングは求めない**（ATT の導線を入れていないので、
     非パーソナライズ広告になる）。

### 3. リリースの仕組み

soccer-career には iOS のリリース用ワークフローがまだ無い。
`soccer-manager` の `.github/workflows/soccer-ios-release.yml` が動いているので、
**App ID とプロビジョニングプロファイルを作ったあとで**それを写すのが早い。
証明書は同じ Apple Developer アカウントのものが使えるが、
**プロファイルは Bundle ID ごとに別**なので作り直しが要る。

### 4. 実機での確認

手元では確認できない（広告も課金もストアとネットワークが要る）。
実機で次を見ること。

- 1シーズン目のシーズン終了後に全画面広告が出る。
- 続けてシーズンを飛ばしても、3分以内には二度出ない。
- 「広告を消す」を買うと、以降のシーズン終了で出ない。
- アプリを消して入れ直し、「購入を復元」で広告が消えたままになる。
