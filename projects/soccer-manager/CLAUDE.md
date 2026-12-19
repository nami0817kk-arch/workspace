# soccer-manager

サッカークラブ経営・育成シミュレーション。Flutter + Flame のスマホアプリ。

Web版: https://soccer-manager.pages.dev/
（Cloudflare Pages。workspace リポジトリに CLOUDFLARE_API_TOKEN と
CLOUDFLARE_ACCOUNT_ID を登録するまでデプロイは動かない。kabu-daily と
同じ値でよい。GitHub Pages は非公開 + Free だとサイトを作成できず、
統合前は毎回失敗していた）

## よく使うコマンド

```bash
flutter pub get
flutter test              # テスト
flutter run               # 実機/エミュレータ
flutter build web --base-href /
```

## 手を入れるときに気をつけること

- Web版はリポジトリ直下の `.github/workflows/soccer-pages.yml` が push 時に
  Cloudflare Pages へ自動デプロイする。base-href は "/" 固定。変えると資産の
  参照先がずれて真っ白な画面になる。
- 検証(analyze + test)は `.github/workflows/soccer-ci.yml` が別に回す。
  デプロイと分けてあるので、赤いワークフローを見たときにコードと公開設定の
  どちらが壊れたか切り分けられる。
- ローカルで `flutter analyze` を回すときは、パスに非ASCII文字が入っていると
  解析サーバーがクラッシュする。`subst X: <このディレクトリ>` してから
  X: 側で実行する。`flutter test` はこの問題を踏まない。
- アプリ内の法務リンク(プライバシーポリシー・利用規約)は
  `https://soccer-manager.pages.dev/legal/*.html` を指している(2026-09-01 に
  旧モノレポの GitHub Pages から移設済み)。URL は distribution_test.dart が
  アプリ内・STORE_LISTING.md の双方と一致するか検査しているので、片方だけ
  変えると落ちる。
- **サポート窓口は `legal/support.html`(2026-09-13 に新設)。**
  `https://soccer-manager.pages.dev/legal/support.html` を STORE_LISTING.md の
  窓口にしている。以前は claude-code-dev の Issues を指していたが、それは
  「workspace が private で 404 になる」ことが理由だった。workspace は
  2026-09-08 に public になり、その前提は失効している。
  いまは GitHub ではなく自前のページにしてある。利用者に GitHub アカウントを
  要求しないため、および窓口に個人名・個人のアドレスを出さないため
  (連絡先は `sakamane.support@gmail.com`)。
  `legal/*.html` は soccer-pages.yml が Cloudflare Pages へ配置する。
- ポジションは GK/DR/DC/DL/WBR/WBL/DM/MR/MC/ML/AMR/AMC/AML/ST の14種類。
  自動編成は 主ポジション → 副ポジション → 同じ大分類 の順に割り当てる。
  この優先順を変えるとスタメンが総入れ替えになる。
- フォーメーションは具体的な11ポジションで定義されている。
  追加するときは既存の4種（4-4-2 / 4-3-3 / 4-2-3-1 / 3-5-2）の定義に揃える。
- 試合シミュレーション・信頼度・契約まわりは相互に影響する。
  片方だけ調整するとゲームバランスが崩れるので、変更したらテストで挙動を固定する。
- ストア公開の文面は `STORE_LISTING.md` にある。
- ストア提出は `soccer-manager-v*` タグで `soccer-android-release.yml` /
  `soccer-ios-release.yml` が動く。
  署名鍵・API キーは GitHub Secrets に未登録なので、初回は登録が要る。

## 1.3.0（2026-12-20）

1.2.0（ビルド33）から、遊び方は変えずに次の2つだけ。

- **ビルドを Xcode 27 の像（`runs-on: xcode-27`）にした。** 2027年4月から iOS 27 SDK が
  必須（ITMS-90725）。Flutter は CI と同じ 3.47.2 に固定。macos-latest に Xcode 27 が来たら戻してよい。
- **英語版の言葉を本場のサッカー経営ゲームの言い方にそろえた**（約120か所）。年俸は
  `wages`（`salary` は使わない）、人件費の上限は `wage budget`、放映権料は `TV money`、
  入場料は `gate receipts`、スタッフ解任の違約金は `compensation`、育成補償は
  `development fee`、注目リストは `Shortlist`（移籍の「候補」タブは `Targets`）、
  見出しは Sentence case、インサイドハーフは `Mezzala`・カットインは `Inside Forward`。
  ニュースの分類（`context:`）の英単語は `news_item.dart` と `news_filter_test.dart` が
  文字列で照合しているので、変えるなら両方を一緒に直す。
- 検査を2つ足した: 英語側に日本語・全角・★■ が入っていないか（`tool/i18n/check_en.py`、
  `localization_coverage_test.dart`）と、ボタンから開く画面（入札・契約・スタッフ交渉・
  選手詳細・受信箱など）を英語の小さい横画面と iPad、文字1.3倍で描くテスト
  （`english_pushed_screens_test.dart`）。
- 掲載画像（英語）は撮り直し、掲載文は 1.2.0 のオーナー型のままで合っていた。
