# リリース手順書（Google Play / App Store）

Mac を持っていない前提で、両ストアに提出できる状態まで持っていくための手順書。
署名済みの成果物は GitHub Actions（macOS ランナーを含む）で生成するので、
手元に必要なのは Web ブラウザと、OpenSSL が動く環境（この Linux 環境で可）だけ。

**このリポジトリは公開リポジトリなので、macOS ランナーを含め Actions は無料枠で使える。**

---

## 0. 全体像

| 工程 | やる人 | 所要 |
|---|---|---|
| 1. Android の署名鍵（keystore）を作る | あなた | 5分 |
| 2. Google Play デベロッパー登録（$25・買い切り） | あなた | 30分〜数日（本人確認） |
| 3. Apple Developer Program 登録（$99/年） | あなた | 1〜2日（審査） |
| 4. Apple の証明書・プロファイルを作る（Mac 不要） | あなた | 30分 |
| 5. GitHub Secrets に登録 | あなた | 10分 |
| 6. ワークフローを実行して AAB / IPA を生成 | CI | 15分 |
| 7. ストアに提出 | あなた | 1〜2時間 |

**鍵とアカウントの作成は、代わりにやってはいけない類のものです。**
署名鍵はアプリの同一性そのもので、失うとそのアプリを二度と更新できません。
Apple / Google のアカウントもあなた個人（または法人）に紐づく資産です。
このガイドはその作り方を示すもので、作業自体はあなたの手で行ってください。

---

## 0-2. 毎回のリリース手順（鍵の登録が済んでいれば、ここだけ見れば出せる）

以下は iOS の手順。Android は出さない方針（2026-09-26 決定）。

### ① 版を上げる

`pubspec.yaml` の `version:` を上げる。**ビルド番号は二度使えない**ので必ず +1。
公開済みのバージョン文字列は再提出できないため、そちらも上げる。

    version: 1.1.1+6
            ^^^^^ ^
            |     └ ビルド番号。提出のたびに +1
            └ 利用者に見えるバージョン

### ② タグを押す（ビルドまで）

    git -C <workspace> fetch origin
    git -C <workspace> tag soccer-manager-v1.1.1 origin/master
    git -C <workspace> push origin soccer-manager-v1.1.1

### ③ タグなら、そのまま TestFlight まで上がる

**2026-09-30 に直した。** それまでは、アップロードするかどうかが
`upload_to_testflight` の入力だけで決まり（既定オフ）、タグからは入力を
渡せないので `Upload to TestFlight` が skipped になっていた。
**タグを押した後に「もう一度、今度はチェックを入れて手動実行」が必要**で、
2026-09-26・09-27・09-30 の3回ともここで止まった。

いまはタグ（`soccer-manager-v*`）で走ったときは常に上げる。②で終わり。

**手動実行で上げたいときだけ**（タグを作らずに試す場合など）、
Actions → Build Soccer Manager (iOS Release) → Run workflow で

- ビルド番号の欄は**空のまま**（`pubspec.yaml` の値が使われる）
- **`upload_to_testflight` にチェック**

### ④ 処理を待つ

TestFlight のビルド一覧で「終了」になるまで10〜30分。

### ⑤ App Store Connect の欄を埋める

**「バージョンのリリース」で「自動的にリリースする」を選ぶ**（⑨を参照）。
提出ごとの項目なので毎回見る。


**掲載の文面・画像は、バージョンを提出しないと反映されない。** 用意だけして
放置すると、公開中のページは古いままになる（実際にそうなった）。

配信 → iOS App の「＋」→ 新しいバージョン番号。そのうえで、
**言語ごとに**（日本語／英語）name・subtitle・keywords・説明文・新機能・
掲載画像を入れる。文面は `STORE_LISTING.md` に、画像は `marketing/` にある。

日本語ぶんを差し替えるときは、**古い画像を先に全部削除**してから入れる。

### ⑥ ビルドを選ぶ

ビルド欄には過去の番号も並ぶ。**いちばん新しい番号を選ぶ**。番号だけの
表示なので取り違えやすい。

### ⑦ 提出

「審査用に追加」→「審査へ提出」。

広告識別子(IDFA)を聞かれたら **「はい」→「App内で広告を配信する」だけに
チェック**。ATT を出していないので、トラッキング関連の項目は該当しない。

### ⑧ 却下されたら

**返信だけでは止まったまま。** ガイドライン違反の却下は「審査内容を更新」を
押すまで再審査に入らない。これで1日止めたことがある
（詳細はユーザーメモリ `app-review-resubmit`）。

### ⑨ 公開（自動にしてある）

バージョンのページの **「バージョンのリリース」** で **「自動的にリリースする」**
を選んでおく（2026-10-01 にユーザーが決定）。**承認され次第そのまま公開される**
ので、ボタンを押す必要は無い。

提出ごとに選ぶ項目なので、**新しいバージョンを作ったら毎回確認する**。既定は
「手動でリリース」に戻っていることがある。

手動のままにした場合は「配信準備完了」で止まり、押すまで公開されない。

### ⑩ 公開後に確かめる

出しただけで満足せず、**外から見える実際の値**を見る。

    curl "https://itunes.apple.com/lookup?id=6809834913&country=jp"

`version` が新しいものになっているか、`languageCodesISO2A` が
`['JA','EN']` になっているかを見る。ストアページで掲載画像の1枚目と
サブタイトルも目で確かめる。

**「直したはず」で終わらせない。** `CFBundleLocalizations` を入れただけで
言語欄が直ったと思い込み、成果物を開かずに1日無駄にした（2026-09-27）。
ビルドの中身は `unzip` して `Payload/Runner.app/` を見れば分かる。

## 1. Android の署名鍵（keystore）を作る

`keytool` は JDK に付属しています（`java -version` が通れば入っています）。

```bash
keytool -genkey -v \
  -keystore upload-keystore.jks \
  -storetype JKS \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

対話で以下を聞かれます。

- **キーストアのパスワード** … 任意。控えておく（= `ANDROID_KEYSTORE_PASSWORD`）
- **姓名／組織／都市／国コード** … 実在の情報でなくても通る。国コードは `JP`
- **鍵のパスワード** … 空 Enter でキーストアと同じにできる（= `ANDROID_KEY_PASSWORD`）

`-alias upload` の `upload` が `ANDROID_KEY_ALIAS` になります。

> ⚠️ **`upload-keystore.jks` は絶対に失わないでください。**
> この鍵をなくすと、同じアプリとしてのアップデートを配信できなくなります。
> Git には入りません（`.gitignore` 済み）。パスワードマネージャや
> オフラインのバックアップなど、リポジトリの外に安全に保管してください。
>
> なお Google Play の「アプリ署名」を有効にすると、配信用の鍵は Google 側が
> 管理し、あなたが持つのはアップロード用の鍵だけになります。この場合、
> アップロード鍵を紛失しても Google に再登録を申請できます。
> 新規アプリでは既定で有効なので、そのまま進めて構いません。

CI に渡すため Base64 の 1 行に変換します。

```bash
base64 -w 0 upload-keystore.jks > keystore.base64.txt
```

### ローカルでリリースビルドを試したい場合

`android/key.properties` を作ります（このファイルは `.gitignore` 済み）。

```properties
storeFile=/絶対パス/upload-keystore.jks
storePassword=<キーストアのパスワード>
keyAlias=upload
keyPassword=<鍵のパスワード>
```

`storeFile` は**絶対パス**で書いてください。
`key.properties` は `android/` から読まれますが、`file()` の解決は
`android/app/` 基準になるため、相対パスだと取り違えます。

このファイルがない環境ではデバッグ鍵にフォールバックするので、
鍵を持たない開発機でも `flutter run --release` はそのまま動きます。

---

## 2. Google Play デベロッパー登録

1. https://play.google.com/console にアクセスし、Google アカウントで登録
2. 登録料 **$25（買い切り・1回だけ）** を支払う
3. 本人確認（住所確認・身分証）を済ませる — 数日かかることがある
4. 個人開発者の場合、**新規アカウントは 20 人以上のテスターによる
   14 日間のクローズドテストを経ないと製品版に公開できません。**
   審査より先にここで時間がかかるので、早めに着手してください。

---

## 3. Apple Developer Program 登録

1. https://developer.apple.com/programs/ から登録
2. 年額 **$99（毎年更新）**
3. 審査に 1〜2 日かかる
4. 支払いは iPhone / iPad の Developer アプリからでも、Web からでも可

**これは避けられません。** Apple の署名証明書は Apple Developer Program の
会員にしか発行されず、証明書なしに App Store へは提出できません。
（Mac は不要ですが、Program 登録は必須です。）

---

## 4. Apple の証明書・プロファイルを Mac なしで作る

通常は Mac の Keychain Access で CSR（証明書署名要求）を作りますが、
同じものは OpenSSL で作れます。

> **Windows の PowerShell で作業する場合。**
> `openssl` は PATH に入っていないので、そのまま打つと
> 「用語 'openssl' は認識されません」で止まります(実際に詰まった)。
> Git for Windows に同梱されているので、フルパスで呼びます。
> スペースを含むパスなので、先頭の `&` が必要です。
>
> ```powershell
> & "C:\Program Files\Git\usr\bin\openssl.exe" genrsa -out ios_distribution.key 2048
> ```
>
> 以下のコマンドも同じ要領で、`openssl` を
> `& "C:\Program Files\Git\usr\bin\openssl.exe"` に読み替えてください。
> Git Bash を使う場合は、書いてあるとおりそのまま動きます。
> 
> **ただし `-legacy` を使う 4-3 の pkcs12 だけは `mingw64\bin` の方を使うこと。**
> `usr\bin\openssl.exe` は legacy プロバイダの置き場所を POSIX パス
> (`/usr/lib/openssl/ossl-modules`)で探すため、PowerShell から呼ぶと
> `unable to load provider legacy` で止まります(実際に詰まった)。
> `mingw64\bin\openssl.exe` なら Windows 側の
> `C:\Program Files\Git\mingw64\lib\ossl-modules` を見るので通ります。
> 
> ```powershell
> & "C:\Program Files\Git\mingw64\bin\openssl.exe" list -providers -provider legacy
> ```
> 
> `status: active` が出れば、その openssl で 4-3 を実行できます。

### 4-1. 秘密鍵と CSR を作る

```bash
# 秘密鍵（これも絶対に失わないこと）
openssl genrsa -out ios_distribution.key 2048

# CSR。email とサブジェクトは Apple ID のものに合わせておくと分かりやすい
openssl req -new -key ios_distribution.key -out ios_distribution.csr \
  -subj "/emailAddress=あなたのAppleID@example.com/CN=Soccer Manager Distribution/C=JP"
```

### 4-2. Apple に CSR を渡して証明書をもらう

1. https://developer.apple.com/account/resources/certificates/list を開く
2. **＋** → **Apple Distribution** を選ぶ
3. 先ほどの `ios_distribution.csr` をアップロード
4. 発行された `distribution.cer` をダウンロード

### 4-3. .cer と秘密鍵を .p12 にまとめる

CI に渡すのは「証明書＋秘密鍵」のペア（.p12）です。

```bash
# Apple が返す .cer は DER 形式なので PEM に変換
openssl x509 -inform DER -in distribution.cer -out distribution.pem

# 秘密鍵と結合して .p12 に。ここで設定するパスワードが
# IOS_DIST_CERT_PASSWORD になる
openssl pkcs12 -export \
  -inkey ios_distribution.key \
  -in distribution.pem \
  -out ios_distribution.p12 \
  -name "Apple Distribution" \
  -legacy

# CI へ渡すため Base64 化
base64 -w 0 ios_distribution.p12 > ios_cert.base64.txt
```

> PowerShell では `base64` コマンドが無いので、Base64 化はこう書く。
> 
> ```powershell
> [Convert]::ToBase64String([IO.File]::ReadAllBytes("ios_distribution.p12")) |
>   Set-Content -NoNewline ios_cert.base64.txt
> ```

> `-legacy` は OpenSSL 3.x で必要です。これを付けないと、macOS の
> `security import` が読めない暗号化方式（AES-256-CBC）で書き出され、
> CI の証明書インポートが失敗します。

### 4-4. App ID を登録する

1. https://developer.apple.com/account/resources/identifiers/list
2. **＋** → **App IDs** → **App**
3. Bundle ID に **`com.namiki.soccermanager`** を入力（Explicit）
   - このアプリの iOS 側バンドル ID です。Android 側の applicationId も
     同じ値にしてあります（アンダースコアを使わない名前にしたため、
     両プラットフォームで揃えられる）。
4. Capabilities は何も追加しなくて構いません
   - このアプリは広告(AdMob)で通信し、アプリ内課金(サポーター)も持って
     いますが、**どちらも App ID の Capabilities で有効化する項目では
     ありません**。In-App Purchase は全 App ID で既定で使えます。
   - プッシュ通知・Sign in with Apple・iCloud などは使っていないので、
     追加すると「使っていない権限がある」と指摘される側になります。

### 4-5. プロビジョニングプロファイルを作る

1. https://developer.apple.com/account/resources/profiles/list
2. **＋** → Distribution の **App Store Connect** を選ぶ
3. App ID に `com.namiki.soccermanager` を選択
4. 証明書に 4-2 で作った Apple Distribution 証明書を選択
5. プロファイル名を付けて生成し、`.mobileprovision` をダウンロード

```bash
base64 -w 0 SoccerManager_AppStore.mobileprovision > ios_profile.base64.txt
```

### 4-6. Team ID を控える

https://developer.apple.com/account の Membership details にある
10 文字の英数字が `IOS_TEAM_ID` です。

### 4-7.（任意）App Store Connect API キー

CI から TestFlight へ自動アップロードしたい場合のみ必要です。
手動でアップロードするなら飛ばして構いません。

1. https://appstoreconnect.apple.com/access/integrations/api
2. **App Manager** 権限でキーを生成
3. `AuthKey_XXXXXXXX.p8` をダウンロード（**再ダウンロードできません**）
4. Key ID と Issuer ID を控える

```bash
base64 -w 0 AuthKey_XXXXXXXX.p8 > appstore_key.base64.txt
```

---

## 5. GitHub Secrets の登録

リポジトリの **Settings → Secrets and variables → Actions → New repository secret**
で、以下を登録します。Base64 のものは `.txt` の中身をそのまま貼り付けてください。

### Android（必須）

| Secret 名 | 中身 |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `keystore.base64.txt` の中身 |
| `ANDROID_KEYSTORE_PASSWORD` | キーストアのパスワード |
| `ANDROID_KEY_PASSWORD` | 鍵のパスワード |
| `ANDROID_KEY_ALIAS` | `upload` |

### iOS（必須）

| Secret 名 | 中身 |
|---|---|
| `IOS_DIST_CERT_BASE64` | `ios_cert.base64.txt` の中身 |
| `IOS_DIST_CERT_PASSWORD` | .p12 のパスワード |
| `IOS_PROVISIONING_PROFILE_BASE64` | `ios_profile.base64.txt` の中身 |
| `IOS_TEAM_ID` | 10 文字の Team ID |

### AdMob（必須）

**これを登録しないとリリースビルドは失敗します。** 未登録のまま公開すると、
広告は表示されるのに Google のテスト用IDで配信され、**収益が一切発生しません。**
しかも審査は通ってしまうため、気づくのが遅れます。署名と同じ必須項目として
扱っています。

AdMob の管理画面（https://apps.admob.com/）でアプリを2つ（Android用・iOS用）
登録し、それぞれに「リワード」と「インタースティシャル」の広告ユニットを
1つずつ作って、以下を控えます。インタースティシャルはゲームの中で3か月ごとに
出る全画面広告に使います。リワード（動画広告）は 2026-11-26 にやめたので
アプリは使わないが、リリースのワークフローが Secrets の有無を確かめるので登録は残す。

| Secret 名 | 中身 | どこで取るか |
|---|---|---|
| `ADMOB_APP_ID_ANDROID` | `ca-app-pub-XXXX~YYYY` | アプリ → アプリ設定 → アプリID |
| `ADMOB_APP_ID_IOS` | `ca-app-pub-XXXX~ZZZZ` | 同上（iOS 用アプリ） |
| `ADMOB_REWARDED_ANDROID` | `ca-app-pub-XXXX/AAAA` | 広告ユニット → リワード |
| `ADMOB_REWARDED_IOS` | `ca-app-pub-XXXX/BBBB` | 同上（iOS 用） |
| `ADMOB_INTERSTITIAL_ANDROID` | `ca-app-pub-XXXX/CCCC` | 広告ユニット → インタースティシャル |
| `ADMOB_INTERSTITIAL_IOS` | `ca-app-pub-XXXX/DDDD` | 同上（iOS 用） |

アプリIDは `~`（チルダ）、広告ユニットIDは `/`（スラッシュ）で区切られています。
取り違えると動きません。

`ca-app-pub-3940256099942544` で始まる値は Google のテスト用IDです。これを
登録するとワークフローが検出して止まります。

### iOS TestFlight 自動アップロード（任意）

| Secret 名 | 中身 |
|---|---|
| `APPSTORE_API_KEY_ID` | Key ID |
| `APPSTORE_API_ISSUER_ID` | Issuer ID |
| `APPSTORE_API_KEY_BASE64` | `appstore_key.base64.txt` の中身 |

> Secrets はワークフローのログに出ません（GitHub が自動でマスクします）。
> ワークフロー側でも、ジョブの最後に `if: always()` で鍵をランナーから
> 削除しています。

登録が済んだら、**手元の `.jks` / `.p12` / `.p8` / `.base64.txt` を
リポジトリの作業ディレクトリの外へ移してください。**
`.gitignore` で保護してはいますが、置かないのが一番確実です。

---

## 6. ビルドする

### Android

GitHub の **Actions → Build Soccer Manager (Android Release) → Run workflow**

- 成果物は `soccer-manager-android` という artifact に入ります
  - `app-release.aab` … Google Play に提出するもの
  - `app-release.apk` … 手持ちの Android 実機で動作確認するもの
- 再提出時は `build_number` に前回より大きい数を入れてください。
  Play は同じ versionCode を二度受け付けません。

### iOS

GitHub の **Actions → Build Soccer Manager (iOS Release) → Run workflow**

- 成果物は `soccer-manager-ios` artifact の `.ipa`
- `upload_to_testflight` を on にすると TestFlight まで自動で上がります
  （5. の任意 Secrets が必要）
- off の場合は、artifact の IPA を
  [Transporter](https://apps.apple.com/app/transporter/id1450874784)（Mac 用）か
  App Store Connect の Web UI から手動でアップロードします。
  **Mac がない場合は `upload_to_testflight` を使うのが実質唯一の道です。**

### タグで両方まとめて走らせる

```bash
git tag soccer-manager-v1.0.0
git push origin soccer-manager-v1.0.0
```

Android / iOS 両方のワークフローが起動します。

---

## 6-2. 収益化の設定（AdMob とアプリ内課金）

**既定値のままでは収益は発生しません。** 広告IDは Google のテスト用IDにしてあり、
テスト広告しか出ないためです。差し替え忘れても規約違反にならないよう、
わざとこの既定にしています。

### AdMob

1. https://apps.admob.com でアカウントを作り、アプリを登録する
   （Android と iOS は別々のアプリとして登録する）
2. アプリごとに「リワード」広告ユニットを1つ作る
3. 控えるもの: **アプリID**（`ca-app-pub-xxx~yyy`、`~` 区切り）と
   **広告ユニットID**（`ca-app-pub-xxx/zzz`、`/` 区切り）。広告ユニットは
   リワードとインタースティシャルの2種類ぶん必要。

**Android** — アプリIDは Gradle 経由でマニフェストに入る。

```bash
flutter build appbundle --release \
  -PADMOB_APP_ID=ca-app-pub-xxxx~yyyy \
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-xxxx/zzzz \
  --dart-define=ADMOB_INTERSTITIAL_ANDROID=ca-app-pub-xxxx/wwww
```

**iOS** — アプリIDは `ios/Runner/Info.plist` の `GADApplicationIdentifier` を
自分のIDに書き換える。広告ユニットIDはビルド時に渡す。

```bash
flutter build ipa --release \
  --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-xxxx/zzzz \
  --dart-define=ADMOB_INTERSTITIAL_IOS=ca-app-pub-xxxx/wwww \
  --export-options-plist=ios/ExportOptions.plist
```

> iOS では AdMob が SKAdNetwork の識別子一覧を `Info.plist` に載せることを
> 求めています。広告の計測精度に関わる項目で、未設定でも広告は表示されますが、
> 収益に影響します。最新の一覧は AdMob の公式ドキュメントから取得して
> `SKAdNetworkItems` として追記してください。

### アプリ内課金（サポーター）

商品IDは実装側で `soccer_manager_supporter` に固定してあります。
ストア側でこのIDの商品を作ってください。

- **Google Play Console** → 収益化 → アプリ内アイテム →
  商品ID `soccer_manager_supporter`、タイプは「1回限りの購入」
- **App Store Connect** → App内課金 → 非消耗型 →
  製品ID `soccer_manager_supporter`

どちらも審査があり、アプリ本体とは別に承認が必要です。
価格は各ストアの管理画面で設定します（アプリ側には持たせていません）。

1.4.0 から、**消耗型**の「新人選手チケット」を2つ売ります（App Store のみ）。

| 製品 ID | 中身 | 値段 |
|---|---|---|
| `soccer_manager_rookie_ticket_1` | 1枚 | 300円 |
| `soccer_manager_rookie_ticket_3` | 3枚 | 800円 |

審査用の画像は `marketing/iap_review/rookie_ticket.png`（撮り方は
`tool/screenshots/rookie_review_test.dart`）。

### 動作確認

**この環境では広告も課金も実機確認ができていません。** どちらも
ストアとネットワークが要るためです。実機で次を確認してください。

- 動画広告はない（2026-11-26 にやめた）。経営の画面に「営業を強化」のカードが出ない
- 新しく始めて、ゲームの中で3か月進めると、節を進め終えたところで全画面の
  テスト広告が出る。始めてすぐには出ない。閉じると、そのまま先へ進める
- 設定画面の見出しが「広告と課金」になっている
- 設定画面の「広告を消す（￥370）」の**価格の字を目で見る**。
  `¥` / `￥` の位置が □（豆腐）になっていないこと。同梱フォント
  （NotoSansJP・ShipporiMincho）には半角の `¥`（U+00A5）が無く、App Store は
  日本の価格をこの字で返す。アプリは全角の `￥`（U+FFE5）に置き換えて出す
  （`MonetizationController.displayPrice`）。**機械の検査では実行時にストアから
  来る文字列を見られない**ので、ここは実機で見るしかない（`docs/app-pitfalls.md` の6）
- 「広告を消す」を購入すると、3か月たっても全画面広告が出ない
- 「購入を復元」が動く（iOS の審査要件）
- ユースの画面 →「自分で若手を作る」→ 名前を入れて「この子を迎える」→ チケットを買うと、
  残りが増える。もう一度「この子を迎える」で1枚減り、次のシーズンの始まりでユースに入る

---

## 7. バージョンの上げ方

`pubspec.yaml` の 1 行だけを変えます。

```yaml
version: 1.0.0+1
#        ^^^^^ ^
#        |     └─ ビルド番号（versionCode / CFBundleVersion）。提出のたびに +1
#        └─ ユーザーに見えるバージョン（versionName / CFBundleShortVersionString）
```

Android の `versionCode` も iOS の `CFBundleVersion` も、
どちらもここから自動で流し込まれます。個別に触る必要はありません。

---

## 8. よくある詰まりどころ

| 症状 | 原因と対処 |
|---|---|
| Android ビルドが「Secrets が未設定です」で落ちる | 5. の AdMob 系 6 つの Secret 名を確認。名前の綴りが 1 文字でも違うと空になる |
| 「AAB がデバッグ鍵で署名されています」で落ちる | `ANDROID_KEYSTORE_BASE64` の中身が壊れている。`base64 -w 0`（改行なし）で作り直す |
| iOS の `security import` が失敗する | .p12 を `-legacy` なしで作った可能性。4-3 をやり直す |
| iOS ビルドが provisioning profile で落ちる | プロファイルの App ID と `com.namiki.soccermanager` が一致しているか確認 |
| Play に上げたら versionCode が既に使われていると言われる | `build_number` に前回より大きい数を指定して再実行 |
| App Store Connect で輸出コンプライアンスを聞かれる | `Info.plist` に `ITSAppUsesNonExemptEncryption=false` を入れてあるので通常は出ません。出た場合は「いいえ」を選択 |
