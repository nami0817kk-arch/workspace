"""縦ショートの見本(コラの穴)。投稿しない。数字と出典は episodes/kola と同じ。 python -m naze.vshort three/vshort/mihon.py"""
LINES = [
    dict(id="m1", open="fact", cap="深さ12キロの|穴に、|鉄の管を|下ろすと、", say="深さ12キロの、穴に、鉄のくだを、下ろすと、", se=[(.1, "whoosh")]),
    dict(id="m2", cap="自分の|重さで、|ちぎれます。", se=[("ちぎれます", "snap")]),
    dict(id="m3", cap="そこで、|軽い|アルミを|つなぎました。", se=[(.3, "pop"), (.9, "pop"), (1.5, "pop")]),
    dict(id="m4", y=560, cap="でも、|先の刃は、|10メートルで|すり減ります。", say="でも、先のハは、10メートルで、すり減ります。", se=[(0.0, "swish")]),
    dict(id="m5", answer=True, cap="だから、|12キロぶん、|ぜんぶ|引き上げます。", se=[(0.0, "whoosh")]),
]
