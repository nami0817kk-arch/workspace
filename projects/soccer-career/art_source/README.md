# 場面の絵の元データ（2026-12-04）

Gemini（無料版・ブラウザ）で作った白黒2色の版画風の絵。**アプリには直接入れない**——
`tool/art/` の道具で、黒い線だけを残した透過の絵（アルファの型）に直してから
`assets/art/` に置き、アプリの中でクラブの色に染める。

決めたこと（ユーザーと会話で）:

- 画風は「白黒2色の版画風・人は影絵で顔なし」（灰色の漫画風と見比べて選んだ）
- 使う場所は 出来事の場面・節目・拠点の背景。似顔は Gemini では作らない
- 文字・数字・ロゴ・エンブレム・実在の顔は入れない。1枚ずつ目で見て確かめた
  （記者会見の1枚目は後ろの板に実在のブランドに似た印が出たので描き直した）

## 頼み方（共通の前置き）

> A two-tone graphic illustration: solid pure black shapes on a pure white background,
> like a stencil or woodcut print, mostly white with bold black silhouettes, clean outlines,
> no grey, no gradients, no colour. People are simplified black silhouettes without facial
> features. Wide 16:9. No text, no letters, no numbers, no logos, no crests, no brand marks.

続けて頼むときは「Same two-tone style (...)」と短くしてよい。

**断られやすい言い方**: 子ども（children）→「youth team players」、
体に触れる治療 →「balance exercise with a resistance band」、
スパイクを吊るす（hangs）→「placed neatly on the centre spot」。
断られた会話はその後止まりやすいので、新しい会話で頼み直す。

## 場面と出来事

| 絵 | 出来事 |
|---|---|
| office | manager-talk manager-role manager-clash promise-weight promise-doubt |
| training | mentor-drill partner-drill drill-breakthrough drill-strain drill-freekick push-body push-notice tired-choice competitor-clash |
| video | drill-video video-night |
| locker | mentor-secret mentor-limit mentor-retire competitor-advice captain partner-trust veteran |
| press | media fame rival-news |
| supporters | chant ultras |
| night | night-out partner-dinner friend rival-meet |
| home | family sleep dm mental |
| clinic | kids-clinic charity |
| agent | agent-plan agent-offer-talk sponsor boots |
| rehab | competitor-injury injuryFear |
| hometown | hometown old-coach abroad milestone |

## 節目（`m_` で始まる）

champion（リーグ優勝）・promotion（昇格）・transfer（移籍の合意）・
callup（代表初招集）・retire（引退）・debut（デビュー）。
拠点の背景は新しく作らず、スタジアムの絵から切り出す。
