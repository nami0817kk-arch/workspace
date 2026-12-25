"""電線の鳥のショート(縦いっぱいの立体の絵)。6,600 ボルトの電線に止まった鳥は、なぜ平気なのか。
数字・話と出典(2026-12-25〜26 に原文を開いて確かめた):
  電柱の線 6,600V・家 100/200V … 経済産業省 エネルギー教育の教材 https://energy-kyoiku.meti.go.jp/assets/79/et_energy_p20-21.pdf「変電所〜では6,600V、〜家庭までは100/200Vの低圧配電線で送られる」
  銅のまわりを黒い絶縁体で包む・厚さ 2.5mm(60mm2)・導体抵抗 0.313Ω/km … タツタ電線「6600V OC」カタログ
    https://www.tatsuta.co.jp/assets/pdf/products/electrical-cable/electric/power/6600voc_2008_TS-KA2390-13K.pdf
  日本の配電線は被覆つきが一般的 … 電気学会論文誌 B 145(3) 318(電力中央研究所) https://www.jstage.jst.go.jp/article/ieejpes/145/3/145_318/_article/-char/ja
  鉄塔の線は皮がなく空気が絶縁・がいしは磁器やガラス・3 本で 1 回線 … カリフォルニア州公益事業委員会の資料「Transmission line conductors are not insulated; insulation is provided by the air」
    https://ia.cpuc.ca.gov/Environment/info/aspen/cltp/archive/Files_8_26_14/_3TransmissionComponentsFactSheet.pdf
  両足が同じ電位なら流れない・電位のちがう 2 本目にふれると流れる・地面とつながっても流れる … MIT 工学部 https://engineering.mit.edu/ask-an-engineer/how-do-birds-sit-on-high-voltage-power-lines-without-getting-electrocuted
  電流は線を通り続け、鳥へはほとんど回らない … イリノイ大学 Physics Van https://van.physics.illinois.edu/ask/listing/1341
  大きい鳥の事故のしくみ・線を離す・おおう … 米国魚類野生生物局 https://fws.gov/story/avoidance-and-minimization-measures-power-lines
  オジロワシの翼開長 200〜245cm・鉄塔や電柱に止まらせない「バードチェッカー」・止まり木 … 釧路市「環境治療先進都市 釧路」(令和7年4月)
    https://ja.kushiro-lakeakan.com/kushiroakanwp/wp-content/themes/visitkushiro/lp/at/pdf/environmental_treatment_ja.pdf
  がいし=電線と支える物のあいだに電気が流れないようにする磁器製の部品 … JR東海の説明を伝える記事 https://trafficnews.jp/post/133475
  切れた電線・たれた電線に近づかない、さわらない … 九州電力送配電のお願い(伊佐市 2024-08-29) https://www.city.isa.kagoshima.jp/blog/info-emergency/58454/ 、労働安全衛生総合研究所 https://www.jniosh.johas.go.jp/publication/doc/denki_saigai.pdf
自分の計算: 6,600÷100=66 倍。両足の差 = 電流 300A(仮定)×0.313Ω/km×足の幅 3cm = 約 2.8mV。乾電池 1.5V の約 530 分の 1。
  交流の分(リアクタンス 0.35Ω/km と見て)を足しても約 4.2mV=約 350 分の 1。だから「数百分の1」。
6,600V は線と線のあいだの電圧。交流なので高い低いは 1 秒に 50〜60 回入れかわる。水の高さの絵は、ある一瞬の見立て(概要欄に書く)。"""
LINES = [
    dict(id="b1", y=1480, open="fact", cap="鳥が|止まった、|この電線。|/6600ボルトの|電気が、|通っています。", say="鳥が止まった、この電線。6600ボルトの電気が、とおっています。", se=[("6600ボルトの", "impact")]),
    dict(id="b2", cap="家の|コンセントは、|100ボルト。|/その、|66倍です。", se=[("その", "whoosh")]),
    dict(id="b3", cap="なのに、|鳥は、|平気な顔。|/なぜ|でしょう。", se=[("なぜ", "pop")]),
    dict(id="b4", y=1480, cap="まず、|電線の|中身です。|/真ん中に、|電気が通る、|銅の線。", se=[(0.1, "swish"), ("真ん中に", "tick")]),
    dict(id="b5", y=1480, cap="まわりを、|厚さ|2ミリ半の、|/黒い皮が|包んで|います。", se=[("黒い皮が", "swish")]),
    dict(id="b6", y=1480, cap="皮は、|電気を|もらさない|守りです。|/でも、|鳥が|平気な|理由は、|ほかに|あります。", se=[("でも", "thud")]),
    dict(id="b7", cap="というのも、|大きな|鉄塔の|線には、|/その皮が、|ないのです。", se=[(0.1, "whoosh"), ("その皮が", "pop")]),
    dict(id="b7c", y=1480, cap="それでも、|鳥は、|止まります。", se=[("止まります", "pop")]),
    dict(id="b8", cap="ひみつは、|電気の|流れ方に|あります。", se=[(0.1, "swish")]),
    dict(id="b9", y=1480, cap="電気は、|水に|似ています。|/高い|所から、|低い|所へ、|流れる。", se=[("高い", "swish")]),
    dict(id="b10", cap="ボルトは、|その|高さを|表す|数字です。", se=[("高さを", "tick")]),
    dict(id="b11", y=1480, cap="では、|同じ|高さの|水を、|/管で|つなぐと。", say="では、同じ高さの水を、くだでつなぐと。", se=[("管で", "pop")]),
    dict(id="b12", y=1480, cap="どちらにも、|流れません。|/差が、|ないからです。", se=[("差が", "tick")]),
    dict(id="b13", y=1480, cap="鳥の|両足も、|これと|同じ。", se=[(0.1, "pop")]),
    dict(id="b14", y=1480, cap="右足も、|左足も、|1本の|線の上。|/だから、|高さの|差は、|ほとんど|ありません。", se=[("だから", "tick")]),
    dict(id="b15", y=1480, cap="計算すると、|両足の|差は、|/乾電池の、|数百分の1。", se=[("乾電池の", "impact")]),
    dict(id="b16", y=1480, cap="電気は、|鳥には|ほとんど|入らず、|/通りやすい|線の中を、|まっすぐ|進みます。", se=[("通りやすい", "swish")]),
    dict(id="b17", cap="鳥は、|高い|所に、|体ごと|のっている|だけ|なのです。", se=[("高い", "whoosh")]),
    dict(id="b17c", cap="高い|山の上でも、|落ちなければ、|平気なのと、|同じです。", se=[(0.1, "swish")]),
    dict(id="b18", cap="ところが、|となりの|線にも、|同時に|ふれると、|/話は、|変わります。", se=[(0.1, "thud")]),
    dict(id="b19", cap="2本の|線は、|高さが|ちがいます。|/その差、|6600ボルト。", se=[("その差", "impact")]),
    dict(id="b20", y=1480, cap="あいだが|つながると、|/電気は、|低い|ほうへ、|いっきに|流れます。", se=[("電気は", "snap")]),
    dict(id="b21", y=1480, cap="線と、|鉄塔を、|つないでも、|同じです。", se=[("つないでも", "snap")]),
    dict(id="b21c", cap="鉄塔は、|地面と|つながって|いて、|/高さが、|0だからです。", se=[("高さが", "thud")]),
    dict(id="b22", cap="小さな|鳥なら、|となりまで|とどきません。", se=[("となりまで", "tick")]),
    dict(id="b23", cap="でも、|つばさが|2メートルを|こえる、|ワシは、|/とどいて|しまうことが|あります。", se=[(0.1, "whoosh"), ("とどいて", "thud")]),
    dict(id="b24", cap="そこで|北海道では、|/ワシが|止まれない|しかけを、|鉄塔などに|つけました。", se=[("ワシが", "tick")]),
    dict(id="b25", y=1480, cap="かわりに、|安心して|休める、|止まり木も|あります。", say="かわりに、安心して休める、とまりぎも、あります。", se=[("止まり木も", "pop")]),
    dict(id="b26", cap="鉄塔が|大きいのも、|/線と線を、|遠く|はなすため。", say="鉄塔が大きいのも、線と線を、遠くに離すため。", se=[("線と線を", "swish")]),
    dict(id="b26c", cap="あいだの|空気が、|皮の|かわりに|なります。", se=[(0.1, "swish")]),
    dict(id="b27", y=1480, cap="線を|つるす、|白い|焼き物は、|/電気を|通しません。|/これで、|鉄塔と|切りはなします。", se=[(0.1, "tick"), ("これで", "swish")]),
    dict(id="b28", y=1480, answer=True, cap="つまり、|あぶないのは、|高さ|ではなく、|差です。|/ちがう|高さの|2つに、|同時に|ふれること|なのです。", se=[("差です", "impact"), ("ちがう", "swish")]),
    dict(id="b29", cap="わたしたちは、|いつも、|地面に|立っています。|/線に|ふれれば、|大きな差が、|できて|しまう。", se=[("大きな差が", "impact")]),
    dict(id="b30", cap="だから、|切れて|たれた|電線には、|/近づかない。|/さわらない。", se=[("切れて", "snap"), ("近づかない", "thud"), ("さわらない", "thud")]),
    dict(id="b30c", cap="見つけたら、|電力会社に、|知らせて|ください。", se=[("電力会社に", "pop")]),
    dict(id="b31", y=1480, cap="鳥が|平気なのは、|/1本の|線だけに、|止まって|いるから|なのです。", se=[("1本の", "whoosh")]),
]
