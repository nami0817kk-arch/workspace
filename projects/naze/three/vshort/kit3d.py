"""身近な物の「なぜ」のショートで使い回す部品(2026-12-27。電線の鳥・カップ麺の場面から移した)。場面のファイルの頭で kit() と書くと使える。

場面: @sh("s3b") を付けた関数 1 つ = 行 s3 の 2 つ目の場面。引数は (u 進み 0〜1, s 秒, d 長さ, at 言葉の時刻)。毎コマ、部品は全部隠してから呼ぶので、
      使う物だけ show(物, True) する。自分で作った物は reg(物) に入れておく(子は親だけ入れればよい)。毎コマ先にすることは def before(k, s): に書く。
名前: SCENE out RW RH FR SAMP CUES SHOTS cam key sun sc は base.py が使う。場面で同じ名前を付けると画面が壊れる
背景: studio(色)  床と奥の壁がつながった部屋。色は TEAL GOLD BLUE CREAM RED GRAY
質感: flat pbr(base.py) alpha(名, 色, 濃さ) soft(名, 色, 濃さ)=ふちが消える湯気・煙。できている物: steel copper alu white blackm wood water glassm yel red blu spark
光る: glowm(名, 色)で作り lit(質感, 明るさ, 色)で変える
形:   plate(角の丸い板)  box cyl ball mesh grid(base.py)  prisms(棒をまとめて 1 つに)  lathe(断面を回す。a1=PI で半分に切った形)  tube(折れ線の管)  copy(形を共有して並べる)
動く: bar(質感, p, q, 太さ)  arrow(p, q)  arrow2(p, q)=長さの棒  flow(粒の組, 道の関数, 数, s, 速さ, 大きさ)  steam  bubbles  arc=放電  tank=水そう  watch(p, 向き, 秒)=1 周 1 秒の時計
      粒の組は pool(数, 質感)。1 個ずつ動かすなら put(粒, 位置, 大きさ)
人:   Man(服の色, 帽子の色) を場面のファイルの頭で作り、put(足もとの位置, 向き, 腕と足の曲げ)・run(走る)・slide(棒につかまる)
2 回目に使いたくなった部品は、題材のファイルからここへ移す。
"""
PI = math.pi
RNG = np.random.default_rng(7)
TEAL, GOLD, BLUE, CREAM, RED, GRAY = (.012, .085, .095), (.56, .20, .008), (.006, .045, .12), (.30, .13, .05), (.28, .035, .012), (.35, .36, .38)
ALL, S, NAMES, _c, _kids, _used = [], {}, [], {}, {}, {}
for _q in SHOTS:
    _c[_q["line"]] = _c.get(_q["line"], 0) + 1
    NAMES.append(_q["line"] + chr(96 + _c[_q["line"]]))


def reg(o):
    ALL.append(o)
    return o


def show(o, on):                                                 # 子の一覧を覚えておく(毎回さがすと重い)
    if o.name not in _kids:
        _kids[o.name] = [o] + list(o.children_recursive)
    for q in _kids[o.name]:
        q.hide_render = not on


def sh(n):
    assert n in NAMES, f"場面 {n} は台本に無い"

    def deco(f):
        S[n] = f
        return f
    return deco


def before(k, s):
    pass


def pose(k, u, s, d, at):
    _used.clear()
    for o in ALL:
        show(o, False)
    glow.data.energy, glow.data.color, sun.data.energy, SKY.default_value = 0, (1, .42, .12), 3.6, .75
    before(k, s)
    S[NAMES[k]](u, s, d, at)


# ---- 質感 ----
SKY = sc.world.node_tree.nodes["Background"].inputs[1]


def bsdf(m):
    return m.node_tree.nodes["Principled BSDF"].inputs


def lit(m, e, col=None):
    """光り方を変える。"""
    b = bsdf(m)
    b["Emission Strength"].default_value = e
    if col:
        b["Emission Color"].default_value = b["Base Color"].default_value = (*col, 1)


def glowm(name, col, e=0.0, rough=.4):
    """あとから lit で明るさと色を変える質感。"""
    m = flat(name, col, rough)
    lit(m, e, col)
    return m


def alpha(name, col, a, emit=0.0, rough=.15):
    m = flat(name, col, rough, 0, emit)
    bsdf(m)["Alpha"].default_value = a
    m.surface_render_method, m.use_transparent_shadow = "BLENDED", True
    return m


def soft(name, col, a, emit=.75):
    """ふちが消える。物ごとの濃さは o.color の 4 つ目で変えられる。"""
    m = alpha(name, col, a, emit, 1)
    t = m.node_tree
    lw, p1, pw, p2, oi, p3 = [t.nodes.new(q) for q in ("ShaderNodeLayerWeight", "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeObjectInfo", "ShaderNodeMath")]
    lw.inputs[0].default_value = .5
    p1.operation, pw.operation, p2.operation, p3.operation = "SUBTRACT", "POWER", "MULTIPLY", "MULTIPLY"
    p1.inputs[0].default_value, pw.inputs[1].default_value, p2.inputs[1].default_value = 1, 3.6, a
    for x, y in ((lw.outputs["Facing"], p1.inputs[1]), (p1.outputs[0], pw.inputs[0]), (pw.outputs[0], p2.inputs[0]), (p2.outputs[0], p3.inputs[0]),
                 (oi.outputs["Alpha"], p3.inputs[1]), (p3.outputs[0], bsdf(m)["Alpha"])):
        t.links.new(x, y)
    return m


steel, copper, alu = flat("steel", (.45, .48, .51), .4, .9), flat("copper", (.85, .36, .16), .28, 1.0), flat("alu", (.74, .77, .80), .30, 1.0)
white, blackm, wood = flat("white", (.90, .90, .87), .2), flat("black", (.012, .012, .014), .42), flat("wood", (.30, .17, .08), .75)
water, glassm = flat("water", (.02, .22, .52), .08), alpha("glass", (.80, .92, 1), .13)
yel, red, blu, spark = flat("yel", (1, .60, .02), .4, 0, .9), flat("redl", (1, .10, .03), .4, 0, .9), flat("blul", (.03, .35, 1), .4, 0, .9), flat("spark", (1, .62, .10), .4, 0, 7)


# ---- 形 ----
def prisms(name, segs, mat, smooth=False):
    """(始まり, 終わり, 太さ) の棒をまとめて 1 つの mesh に。"""
    v, f = [], []
    for p, q, r in segs:
        p, q = Vector(p), Vector(q)
        a = (q - p).normalized()
        s_ = a.cross(Vector((0, 0, 1)) if abs(a.z) < .9 else Vector((1, 0, 0))).normalized() * r
        t_ = a.cross(s_).normalized() * r
        n = len(v)
        v += [p + s_ + t_, p - s_ + t_, p - s_ - t_, p + s_ - t_, q + s_ + t_, q - s_ + t_, q - s_ - t_, q + s_ - t_]
        f += [(n, n + 1, n + 5, n + 4), (n + 1, n + 2, n + 6, n + 5), (n + 2, n + 3, n + 7, n + 6), (n + 3, n, n + 4, n + 7), (n + 3, n + 2, n + 1, n), (n + 4, n + 5, n + 6, n + 7)]
    return mesh(name, v, f, mat, smooth)


def lathe(name, prof, mat, n=48, a0=0.0, a1=2 * PI):
    """断面 prof=[(半径, 高さ), …] を z 軸のまわりに a0〜a1 だけ回した形。奥半分だけ(a0=0, a1=PI)なら、手前から切り口が見える。"""
    v = [(r * math.cos(a0 + (a1 - a0) * k / n), r * math.sin(a0 + (a1 - a0) * k / n), z) for r, z in prof for k in range(n + 1)]
    f = [(j * (n + 1) + k, j * (n + 1) + k + 1, (j + 1) * (n + 1) + k + 1, (j + 1) * (n + 1) + k) for j in range(len(prof) - 1) for k in range(n)]
    o = mesh(name, v, f, mat)
    o.data.set_sharp_from_angle(angle=.6)
    return o


def tube(name, pts, r, mat, res=3):
    """折れ線(か、折れ線の並び)の管。動かすときは o.data.splines[i].points を書きかえる。"""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", r, res, True
    for P in pts if isinstance(pts[0][0], (tuple, list, Vector)) else [pts]:
        sp = cu.splines.new("POLY")
        sp.points.add(len(P) - 1)
        for q, p in zip(sp.points, P):
            q.co = (*p, 1)
        sp.use_smooth = True
    cu.materials.append(mat)
    o = bpy.data.objects.new(name, cu)
    sc.collection.objects.link(o)
    return o


def copy(o, loc=(0, 0, 0), parent=None):
    c = bpy.data.objects.new(o.name + "c", o.data)
    sc.collection.objects.link(c)
    c.location, c.parent = loc, parent
    return c


def pool(n, mat, sub=2, shadow=True):
    src = ball(1, mat, sub)
    L = [src] + [copy(src) for _ in range(n - 1)]
    for o in L:
        o.visible_shadow = shadow
        reg(o)
    return L


def plate(name, w, h, t, r, mat):
    """角の丸い板。"""
    c = [(x * (w / 2 - r) + r * math.cos(a), y * (h / 2 - r) + r * math.sin(a))
         for x, y, a0 in ((1, 1, 0), (-1, 1, PI / 2), (-1, -1, PI), (1, -1, 1.5 * PI)) for a in np.linspace(a0, a0 + PI / 2, 8)]
    n = len(c)
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh(name, [(*p, -t / 2) for p in c] + [(*p, t / 2) for p in c], f, mat, False)


# ---- 背景 ----
_bg = flat("bg", TEAL, .8)
_prof = [(-60, 0), (-20, 0), (4, 0), (8, 0)] + [(8 + 8 * math.sin(a), 8 - 8 * math.cos(a)) for a in np.linspace(.1, PI / 2, 14)] + [(16, 40), (16, 130)]
ROOM = reg(mesh("room", [(x, y, z) for y, z in _prof for x in (-70, 70)], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(_prof) - 1)], _bg))


def studio(col, emit=0.0, z=0.0, x=0.0, yaw=0.0, back=0.0):
    """yaw=壁の向き(横から見る場面で壁が切れるとき。PI/2 で壁は -x 側)。back=壁を遠ざける。"""
    show(ROOM, True)
    ROOM.location, ROOM.rotation_euler = (x - math.sin(yaw) * back, math.cos(yaw) * back, z), (0, 0, yaw)
    b = bsdf(_bg)
    b["Base Color"].default_value = b["Emission Color"].default_value = (*col, 1)
    b["Emission Strength"].default_value = emit


# ---- 動く物 ----
def put(o, p, r):
    r = r if isinstance(r, tuple) else (r, r, r)
    show(o, max(r) > .001)
    o.location, o.scale = p, r


def span(o, p, q, r):
    """長さ 1・太さ 1 の筒を、p から q へわたす。"""
    p, q = Vector(p), Vector(q)
    o.location, o.scale = (p + q) / 2, (r, r, max(.001, (q - p).length))
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = (q - p).to_track_quat("Z", "Y")
    show(o, True)


BARS = {}


def _next(key, make):
    """1 コマの中で何個でも使えるように、足りなければ作り足す。"""
    L, i = BARS.setdefault(key, []), _used.get(key, 0)
    _used[key] = i + 1
    if i == len(L):
        L.append(reg(make()))
    return L[i]


def bar(m_, p, q, r):
    span(_next("bar" + m_.name, lambda: cyl((0, 0, 0), 1, 1, m_, 24)), p, q, r)


def _head(m_, p, d, r):
    o = _next("cone" + m_.name, lambda: cyl((0, 0, 0), 1, 2, m_, 24, .01))
    show(o, True)
    o.rotation_mode = "QUATERNION"
    o.location, o.rotation_quaternion, o.scale = Vector(p) - d * r * 1.7, d.to_track_quat("Z", "Y"), (r * 2.4, r * 2.4, r * 1.7)


def arrow(p, q, r=.1, m_=None):
    """p から q をさす矢。"""
    p, q, m_ = Vector(p), Vector(q), m_ or yel
    if (q - p).length > r * 4:
        a = (q - p).normalized()
        bar(m_, p, q - a * r * 3, r)
        _head(m_, q, a, r)


def arrow2(p, q, r=.07, m_=None):
    """両はしが矢じりの、長さを示す棒。"""
    p, q, m_ = Vector(p), Vector(q), m_ or yel
    if (q - p).length > r * 7:
        a = (q - p).normalized()
        bar(m_, p + a * r * 3, q - a * r * 3, r)
        _head(m_, p, -a, r)
        _head(m_, q, a, r)


def flow(L, fn, n, s, sp, r, long=1.0, u1=1.0, i0=0):
    """fn(0〜1) の道にそって粒が流れる。"""
    for i in range(n):
        o = L[i0 + i]
        t = (i / n + s * sp) % 1
        if t > u1:
            continue
        p, q = Vector(fn(t)), Vector(fn(t + .01))
        show(o, True)
        o.rotation_mode = "QUATERNION"
        o.location, o.scale, o.rotation_quaternion = p, (r, r, r * long), (q - p).to_track_quat("Z", "Y")


_R = RNG.random((400, 6))
STEAM, BUB = pool(46, soft("steam", (.25, .25, .25), .24), 3, False), pool(150, alpha("bub", (1, .97, .90), .40, .25, .04), 3, False)


def steam(s, x, z, w=2.2, h=5.0, n=30, size=1.0, y=.8, rate=.45, i0=0):
    """(x, y, z) から h まで昇る湯気。w=横の広がり。"""
    for i in range(n):
        o, a = STEAM[i0 + i], _R[i0 + i]
        v = (a[0] + s * rate * (.7 + .6 * a[1])) % 1
        put(o, (x + (a[2] - .5) * 2 * w + .5 * math.sin(v * 5 + a[3] * 9), y + (a[4] - .5) * w, z + h * v), size * (.8 + 1.7 * v))
        o.color = (1, 1, 1, min(1, v * 5, (1 - v) * 1.6))


def bubbles(s, x0, x1, z0, z1, n=110, size=.14, rate=.8, y0=-.4, y1=1.8, i0=0):
    """箱の中を下から上へ昇る泡。"""
    for i in range(n):
        o, a = BUB[i0 + i], _R[i0 + i]
        v = (a[0] + s * rate * (.6 + .8 * a[1])) % 1
        put(o, (x0 + (x1 - x0) * a[2] + .12 * math.sin(v * 14 + a[3] * 9), y0 + (y1 - y0) * a[4], z0 + (z1 - z0) * v), size * (.35 + a[5]) * min(1, v * 7, (1 - v) * 12))


ARC = [reg(tube("arc", [(0, 0, k) for k in range(26)], .02, flat("arcm", (.30, .55, 1), .4, 0, 9), 2)) for _ in range(3)]


def arc(p, q, s, amp=.25, r=.02):
    """2 点をつなぐ放電。形が次々に変わる。空も暗くする。"""
    p, q = Vector(p), Vector(q)
    SKY.default_value = .28
    for i, o in enumerate(ARC):
        rr = random.Random(int(s * 8) * 7 + i)
        o.data.bevel_depth = r * (1.3 if i == 0 else .6)
        off = Vector((0, 0, 0))
        for k, pt in enumerate(o.data.splines[0].points):
            t = k / 25
            off = off * .72 + Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(-1, 1))) * amp * (.20 if i == 0 else .32)
            pt.co = (*(p.lerp(q, t) + off * math.sin(PI * t) ** .5), 1)
        show(o, True)
    glow.location, glow.data.color = (p + q) / 2 + Vector((0, -.3, .1)), (.55, .75, 1)


TANKS = []
for _i in range(2):
    _e = empty("tank")
    prisms("fr", [((x, y, 0), (x, y, 3.0), .045) for x in (-1.2, 1.2) for y in (-1, 1)] + [((-1.2, y, z), (1.2, y, z), .045) for y in (-1, 1) for z in (0, 3)]
           + [((x, -1, z), (x, 1, z), .045) for x in (-1.2, 1.2) for z in (0, 3)], steel).parent = _e
    box((0, 0, 0), (2.5, 2.1, .12), steel, .02).parent = _e
    box((0, 0, 1.5), (2.36, 1.96, 2.96), glassm, 0).parent = _e
    _w = box((0, 0, .5), (2.3, 1.9, 1), water, 0)
    _w.parent = _e
    TANKS.append((reg(_e), _w))


def tank(i, p, lev, k=1.0):
    """水そう i(0 か 1)を p に置く。lev=水の深さ(0〜2.9)、k=大きさ。"""
    e, w_ = TANKS[i]
    show(e, True)
    e.location, e.scale = p, (k, k, k)
    w_.location, w_.scale = (0, 0, .06 + lev / 2), (1, 1, max(.001, lev))


# 1 周 = 1 秒の時計
WATCH = reg(empty("watch"))
HAND = empty("hand", WATCH)
cyl((0, 0, 0), 1.6, .2, steel, 64, None, WATCH)
cyl((0, 0, .1), 1.45, .06, white, 64, None, WATCH)
prisms("wt", [((1.2 * math.sin(a), 1.2 * math.cos(a), .15), (1.38 * math.sin(a), 1.38 * math.cos(a), .15), .03) for a in np.linspace(0, 2 * PI, 11)[:-1]], blackm).parent = WATCH
prisms("wh", [((0, -.2, .2), (0, 1.15, .2), .045)], red).parent = HAND
_SECT = {}
for _nm, _m in (("ok", glowm("sok", (1, .55, .04), .8)), ("ng", glowm("sng", (1, .06, .03), .8))):
    _SECT[_nm] = [mesh("sect", [(0, 0, .16)] + [(1.15 * math.sin(a), 1.15 * math.cos(a), .16) for a in (0, .0315, .063)], [(0, 2, 1), (0, 3, 2)], _m, False) for _ in range(60)]
    for i, o in enumerate(_SECT[_nm]):
        o.parent, o.rotation_euler = WATCH, (0, 0, -2 * PI * .01 * i)


def watch(p, rot, t, k=1.0, ng=False):
    """1 周 = 1 秒の時計。t 秒(0.6 まで)まで針が進み、通ったあとが色でうまる。"""
    show(WATCH, True)
    WATCH.location, WATCH.rotation_euler, WATCH.scale = p, rot, (k, k, k)
    HAND.rotation_euler = (0, 0, -2 * PI * t)
    for nm in _SECT:
        for i, o in enumerate(_SECT[nm]):
            show(o, (nm == "ng") == ng and (i + 1) * .01 <= t + 1e-6)


# ---- 人(原点は足もと。背の高さ 1.7) ----
coat, pants = flat("coat", (.05, .08, .16), .75), flat("pants", (.03, .035, .05), .8)
skin, helm = flat("skin", (.80, .50, .32), .6), flat("helm", (.75, .05, .03), .3)


class Man:
    def __init__(self, c=None, h=None, stripe=True):
        c, h = c or coat, h or helm
        e = self.e = reg(empty("man"))
        self.b = empty("mb", e, (0, 0, .78))                     # 腰
        ball(1, c, 4, self.b, (0, 0, .30), (.25, .19, .36))
        cyl((0, 0, .02), .23, .30, c, 28, .24, self.b)
        if stripe:
            cyl((0, 0, .12), .252, .05, yel, 28, None, self.b)
        self.h = empty("mh", self.b, (0, 0, .80))
        ball(.215, skin, 4, self.h)
        lathe("hm", [(0, .24), (.12, .22), (.20, .13), (.225, .03), (.32, -.01), (.32, -.03), (.21, -.02)], h, 32).parent = self.h
        self.h.children[-1].location = (0, .015, .05)
        for q in (-1, 1):
            ball(.026, blackm, 3, self.h, (q * .075, -.200, -.01))
        self.L = []
        for q in (-1, 1):                                        # 腕 2 本・足 2 本。付け根と、ひじ・ひざ
            a = empty("arm", self.b, (q * .25, 0, .50))
            tube("a1", [(0, 0, 0), (0, 0, -.30)], .072, c, 3).parent = a
            f = empty("fore", a, (0, 0, -.30))
            tube("a2", [(0, 0, 0), (0, 0, -.24)], .062, c, 3).parent = f
            ball(.075, skin, 3, f, (0, 0, -.29))
            self.L.append((a, f))
        for q in (-1, 1):
            a = empty("leg", self.b, (q * .12, 0, -.02))
            tube("l1", [(0, 0, 0), (0, 0, -.36)], .095, pants, 3).parent = a
            f = empty("shin", a, (0, 0, -.36))
            tube("l2", [(0, 0, 0), (0, 0, -.30)], .085, pants, 3).parent = f
            box((0, -.05, -.36), (.16, .30, .11), blackm, .03).parent = f
            self.L.append((a, f))

    def put(self, p, yaw=0.0, k=1.0, arms=((0, .1), (0, .1)), legs=((0, 0), (0, 0)), spread=.12, tilt=(0, 0), head=(0, 0)):
        """arms・legs = (付け根の前後, ひじ・ひざの曲げ)を右左で。前(-y 向き)が正。"""
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, 0, yaw), (k, k, k)
        self.b.rotation_euler = (tilt[0], tilt[1], 0)
        self.h.rotation_euler = (head[0], 0, head[1])
        for i, ((a, f), (u_, v)) in enumerate(zip(self.L, tuple(arms) + tuple(legs))):
            q = -1 if i % 2 == 0 else 1
            a.rotation_euler = (-u_, -q * (spread if i < 2 else .03), 0)
            f.rotation_euler = (-v if i < 2 else v, 0, 0)

    def run(self, p, yaw, s, f=2.6, k=1.0):
        w = math.sin(s * f * 2 * PI)
        self.put((p[0], p[1], p[2] + .05 * abs(w)), yaw, k, ((.9 * w, 1.2), (-.9 * w, 1.2)), ((-.8 * w, .5 + .6 * max(0, w)), (.8 * w, .5 + .6 * max(0, -w))), .1, (.12, 0))

    def slide(self, p, yaw=0.0, k=1.0):
        """棒(0,0)につかまる。体は棒の手前(-y を向かず、棒 = 体の前)。"""
        c, s_ = math.cos(yaw), math.sin(yaw)
        self.put((p[0] - .30 * s_, p[1] + .30 * c, p[2]), yaw, k, ((2.48, 0), (2.30, 0)), ((.95, 1.15), (.75, .95)), 0)
        for (a, _), q in zip(self.L, (-1, 1, -1, 1)):           # 手足を、体の前の棒へ寄せる
            a.rotation_euler.z = -q * (.69 if a in (self.L[0][0], self.L[1][0]) else .25)
