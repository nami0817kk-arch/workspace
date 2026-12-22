# 峠の向こうへ（projects/touge）

自転車ロードレースの人生ゲーム。iOS のみ・縦画面。今は **高校1年4〜8月の試作**（TestFlight で遊んで続きを決める段階）。

| 場所 | 中身 |
|---|---|
| `assets/game/core.js` | 決まりと数字（練習・出来事・レースの勝率）。画面を持たない |
| `assets/game/ui.js` `index.html` | 画面と進行 |
| `assets/game/scene.js` | 勝負どころの3D（Three.js r128 を同梱）。`play({type:'attack' \| 'lead' \| 'follow'})` |
| `lib/main.dart` | 上を全画面の WebView で開くだけ |
| `tool/core_test.mjs` | `node --test tool/core_test.mjs`。`BAL=1` を付けると遊び方ごとの勝率が出る |
| `prototype/` | 最初の3D試作（見た目を決めたもの。アプリには入らない） |

- 弱虫ペダルのキャラ・学校名・名場面・技名は使わない
- `file://` で開くので、外部の CDN・フォントを読み込まない
- 数字を変えたら `BAL=1` で勝率を見る（支える遊び方が予選を通りやすく、自分だけ勝ちに行く遊び方は厳しい、が狙い）
- 試作に入れていないもの: 9月以降・広告・課金・音・保存

## TestFlight に上げる

`pubspec.yaml` の `+N` を1つ上げて master に入れ、
`gh workflow run touge-ios-release.yml --ref master -f upload_to_testflight=true`。
バンドルIDは `com.namiki.touge`、プロファイルは Secrets の `TOUGE_IOS_PROVISIONING_PROFILE_BASE64`。ほかの鍵は全アプリ共用。
