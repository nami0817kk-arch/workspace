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
| press | media fame rival-news rival-duel rival-national |
| supporters | chant ultras |
| night | night-out partner-dinner friend rival-meet rival-injury |
| home | family sleep dm mental |
| clinic | kids-clinic charity |
| agent | agent-plan agent-offer-talk sponsor boots |
| rehab | competitor-injury injuryFear |
| hometown | hometown old-coach abroad milestone |

## 節目（`m_` で始まる）

champion（リーグ優勝）・promotion（昇格）・transfer（移籍の合意）・
callup（代表初招集）・retire（引退）・debut（デビュー）。
拠点の背景は新しく作らず、スタジアムの絵から切り出す。

## 試合の局面（`p_` で始まる・1.5.0）

試合画面の局面カードの頭に、低い帯で出す（`PlayArt`）。約95の局面を12に割る。
割り当ての表は `lib/ui/scene_art.dart` の `PlayArt._plays` が正で、
**全部の局面がどれか1つに入っていること**を `scene_art_test` が見張る。

save（GK のセーブ）・aerial（空中戦）・penalty（PK）・finish（ゴール前で決める）・
longshot（ミドル）・freekick（直接FK）・corner（CK）・pass（つなぐ）・
dribble（仕掛ける）・tackle（奪う・寄せる）・counter（速攻）・shield（体で守って時間を作る）。

頼み方は上の前置き＋「Scene: ...」。横 16:9、変換で 960x540。

## タブの見出し（`t_` で始まる・1.5.0）

選手・育成・クラブ・記録の4つのタブの一番上に置く（`TabHeaderArt`）。
頼むときに「very wide panorama 3:1 composition with the subject in the middle band」を足す
（アプリでは 4.2:1 に切るので、上下は落ちる）。変換で 1200x400。

player（更衣室で靴ひもを結ぶ）・develop（ポールとコーンの練習場）・
club（スタジアムの外観と人の列）・record（棚の額入りシャツ・カップ・メダル）。
カップは実在のトロフィーの形にしないと頼む。

## 似顔（`h_` で始まる・1.5.0）

**似顔も Gemini で作るようにした**（それまでは「その場で描く」）。ただし色は
アプリの中で付ける——**色分けの下絵**を頼み、変換で層に分ける。

> Please create an image: a colouring template. Head-and-shoulders portrait of a young
> footballer facing straight forward, centred, square 1:1, the head in the upper middle,
> shoulders reaching both bottom corners. Flat colour-coded fill regions, no shading inside
> colours, no gradients: all skin (face, ears, neck) pure red #FF0000, hair pure green #00FF00,
> football shirt pure blue #0000FF, shirt collar pure yellow #FFFF00, background pure white.
> Bold black woodcut-style outlines, plus simple black line facial features (eyebrows, eyes,
> nose, mouth). Generic face not resembling any real person. No text, no numbers, no logos,
> no crest. Hairstyle: short neat hair.

2枚目からは1枚目を添付して「同じ顔・同じ構図で髪型だけ変える」と頼む（顔と肩の位置が揃う）。
髪型は short・crop・curly・long・bun・bald の6つ（`HairStyle` と同じ名前）。

変換（`face_masks`）は色ごとに型を作り、塗りを線の下まで広げてから 256x256 に縮め、
髪型ごとに2枚の**可逆** webp にする: `_a` の R=肌・G=髪・B=シャツ、`_b` の R=襟・G=線。
**非可逆だと色差が間引かれて、チャンネル同士がにじむ。**

**1日に作れる枚数に上限がある**（無料版）。上限に当たったら別のアカウントで続ける。
