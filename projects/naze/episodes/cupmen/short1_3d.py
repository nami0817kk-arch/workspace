"""カップ麺のショートの場面。CUP=たてに切ったカップ / MIC=麺 1 本の中 / FRY=油の槽 / FAC=工場。商品の柄は出さない(無地)。"""
rng = np.random.default_rng(7)
PI = math.pi
MICX, FRYX, FACX = 150.0, -150.0, -300.0


# ---- 材質 ----
def blend(name, col, alpha, rough=.1, emit=0.0, soft=False):
    """半透明。soft は、ふちが消える湯気。"""
    m = flat(name, col, rough, 0, emit)
    m.surface_render_method = "BLENDED"
    m.use_transparent_shadow = True
    nt_, b = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    b.inputs["Alpha"].default_value = alpha
    if soft:
        lw, p1, pw, p2 = [nt_.nodes.new(q) for q in ("ShaderNodeLayerWeight", "ShaderNodeMath", "ShaderNodeMath", "ShaderNodeMath")]
        lw.inputs[0].default_value = .5
        p1.operation, pw.operation, p2.operation = "SUBTRACT", "POWER", "MULTIPLY"
        p1.inputs[0].default_value, pw.inputs[1].default_value, p2.inputs[1].default_value = 1, 3.6, alpha
        nt_.links.new(lw.outputs["Facing"], p1.inputs[1])
        nt_.links.new(p1.outputs[0], pw.inputs[0])
        nt_.links.new(pw.outputs[0], p2.inputs[0])
        oi, p3 = nt_.nodes.new("ShaderNodeObjectInfo"), nt_.nodes.new("ShaderNodeMath")   # 物ごとのうすさ(o.color の 4 つめ)
        p3.operation = "MULTIPLY"
        nt_.links.new(p2.outputs[0], p3.inputs[0])
        nt_.links.new(oi.outputs["Alpha"], p3.inputs[1])
        nt_.links.new(p3.outputs[0], b.inputs["Alpha"])
    return m


def bsdf(m):
    return m.node_tree.nodes["Principled BSDF"].inputs


def noodle_mat(name, dry, wet):
    """高さ WL より下がぬれる。CORE は、かたまりの中に水がのこる色、HOT は下からの熱。"""
    m = flat(name, dry, .42)
    nt_, b = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    N, K = nt_.nodes.new, nt_.links.new
    co, sep = N("ShaderNodeTexCoord"), N("ShaderNodeSeparateXYZ")
    K(co.outputs["Object"], sep.inputs[0])

    def mth(op, a, b_=None, c=None, clamp=False):
        q = N("ShaderNodeMath")
        q.operation, q.use_clamp = op, clamp
        for i, v in enumerate((a, b_, c)):
            if isinstance(v, (int, float)):
                q.inputs[i].default_value = v
            elif v is not None:
                K(v, q.inputs[i])
        return q.outputs[0]

    def val(v):
        q = N("ShaderNodeValue")
        q.outputs[0].default_value = v
        return q.outputs[0]

    def mix(f, a, c):
        q = N("ShaderNodeMix")
        q.data_type = "RGBA"
        K(f, q.inputs[0])
        for i, v in ((6, a), (7, c)):
            if isinstance(v, tuple):
                q.inputs[i].default_value = (*v, 1)
            else:
                K(v, q.inputs[i])
        return q.outputs[2]
    wl, core, hot = val(-9), val(0), val(0)
    ns, n2 = N("ShaderNodeTexNoise"), N("ShaderNodeTexNoise")
    ns.inputs["Scale"].default_value, ns.inputs["Detail"].default_value, n2.inputs["Scale"].default_value = 1.7, 4, 16
    K(co.outputs["Object"], ns.inputs["Vector"])
    K(co.outputs["Object"], n2.inputs["Vector"])
    wetf = mth("MULTIPLY_ADD", mth("SUBTRACT", mth("ADD", wl, mth("MULTIPLY", ns.outputs[0], .5)), sep.outputs[2]), 2.2, .5, True)
    tone = mix(mth("MULTIPLY_ADD", ns.outputs[0], 2.2, -.6, True), tuple(c * .72 for c in dry), tuple(min(1, c * 1.12) for c in dry))
    c = mix(wetf, tone, wet)
    z_ = mth("MULTIPLY", mth("SUBTRACT", sep.outputs[2], 4.2), .95)
    r2 = mth("ADD", mth("MULTIPLY", sep.outputs[0], sep.outputs[0]), mth("MULTIPLY", z_, z_))
    c = mix(mth("MULTIPLY", mth("MULTIPLY_ADD", r2, -.42, 1.75, True), core), c, (.10, .34, .72))
    c = mix(mth("MULTIPLY", mth("MULTIPLY_ADD", sep.outputs[2], -.22, 1.25, True), hot), c, (1.0, .30, .06))
    K(c, b.inputs["Base Color"])
    K(mth("MULTIPLY_ADD", wetf, -.26, .46), b.inputs["Roughness"])
    bp = N("ShaderNodeBump")
    K(n2.outputs[0], bp.inputs["Height"])
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = .25, .05
    K(bp.outputs[0], b.inputs["Normal"])
    return m, wl, core, hot


DRY, WET = (.84, .40, .055), (.95, .60, .13)
nm, WL, CORE, HOT = noodle_mat("noodle", DRY, WET)
steel_ = flat("steel_", (.62, .63, .65), .25, 1.0)
wire = flat("wire", (.40, .41, .43), .35, 1.0)
white = flat("paper", (.88, .84, .76), .55)
edge = flat("cutedge", (.97, .95, .90), .7)
steamM = blend("steamM", (.25, .25, .25), .24, 1, 0, True)
bsdf(steamM)["Emission Color"].default_value, bsdf(steamM)["Emission Strength"].default_value = (1, 1, 1, 1), .75
waterM = blend("waterM", (.25, .62, .92), .27, .05)
soupM = blend("soupM", (.90, .42, .06), .24, .06)
oilM = flat("oilM", (.72, .27, .006), .35, 0, .22)
bubM = blend("bubM", (1, .95, .80), .40, .04, .25)
dropM = flat("dropM", (.05, .36, .86), .05, 0, .25)
windM = blend("windm", (1, .30, .05), .75, .4, 1.2)

# ---- 背景(床と奥の壁がつながる) ----
bgm = flat("bg", (.05, .16, .17), .8)
_v = []
prof = [(-60, 0), (-20, 0), (4, 0), (8, 0)] + [(8 + 8 * math.sin(a), 8 - 8 * math.cos(a)) for a in np.linspace(.1, PI / 2, 14)] + [(16, 40), (16, 130)]
for y_, z_ in prof:
    _v += [(-70, y_, z_), (70, y_, z_)]
CYC = mesh("cyc", _v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(prof) - 1)], bgm)
TEAL, GOLD, BLUE, CREAM, RED = (.012, .085, .095), (.56, .20, .008), (.006, .045, .12), (.30, .13, .05), (.28, .035, .012)


def stage(x, col, z=0.0, emit=0.0):
    CYC.location = (x, 0, z)
    bsdf(bgm)["Base Color"].default_value = (*col, 1)
    bsdf(bgm)["Emission Color"].default_value, bsdf(bgm)["Emission Strength"].default_value = (*col, 1), emit


# 木の盆
wood = flat("wood", (.40, .20, .08), .45)
_n = wood.node_tree
_w, _t, _m = _n.nodes.new("ShaderNodeTexWave"), _n.nodes.new("ShaderNodeTexCoord"), _n.nodes.new("ShaderNodeValToRGB")
_w.inputs["Scale"].default_value, _w.inputs["Distortion"].default_value, _w.inputs["Detail"].default_value = .55, 5, 4
_n.links.new(_t.outputs["Object"], _w.inputs[0])
_m.color_ramp.elements[0].color, _m.color_ramp.elements[1].color = (.24, .10, .035, 1), (.46, .24, .10, 1)
_n.links.new(_w.outputs[0], _m.inputs[0])
_n.links.new(_m.outputs[0], _n.nodes["Principled BSDF"].inputs["Base Color"])
TRAY = cyl((0, 0, 0), 6.2, .3, wood, 128)

# ---- カップ ----
R0, R1, HC = 2.25, 3.15, 7.8


def rc(z):
    return R0 + (R1 - R0) * z / HC


def shell(name, a0, a1, mat):
    """カップの壁。a0〜a1 の角度だけ。底つき。切り口は明るい色。"""
    n = 72
    pr_ = [(.001, .22), (rc(.3) - .26, .22), (rc(HC) - .16, HC), (rc(HC) + .05, HC + .06), (rc(HC) + .10, HC - .06), (rc(HC) + .02, HC - .18), (rc(0), .0), (.001, 0)]
    v = [(r_ * math.cos(a), r_ * math.sin(a), z_) for a in np.linspace(a0, a1, n) for r_, z_ in pr_]
    p_ = len(pr_)
    f = [(i * p_ + j, i * p_ + j + 1, (i + 1) * p_ + j + 1, (i + 1) * p_ + j) for i in range(n - 1) for j in range(p_ - 1)]
    f += [tuple(range(p_)), tuple(reversed(range((n - 1) * p_, n * p_)))]
    o = mesh(name, v, f, mat)
    o.data.materials.append(edge)
    for q in list(o.data.polygons)[-2:]:
        q.material_index = 1
    o.data.set_sharp_from_angle(angle=.6)
    return o


CUP, CUPF = shell("cupb", 0, PI, white), shell("cupf", PI, 2 * PI, white)
LIDP = cyl((0, 0, 0), rc(HC) + .12, .06, white, 96)
_tab = box((0, -rc(HC) - .35, 0), (.9, .7, .05), white, .02)
_tab.parent = LIDP


# ---- 麺のたば ----
def tube(P, r, ns=7, flat_=.72):
    """P=(本, 点, 3) → 頂点。"""
    T_ = np.gradient(P, axis=1)
    T_ /= np.linalg.norm(T_, axis=2, keepdims=True) + 1e-9
    up = np.zeros_like(T_)
    up[..., 2] = 1
    up[np.abs(T_[..., 2]) > .92] = (0, 1, 0)
    S = np.cross(T_, up)
    S /= np.linalg.norm(S, axis=2, keepdims=True) + 1e-9
    U = np.cross(S, T_)
    a = np.arange(ns) * 2 * PI / ns
    return (P[:, :, None] + r * (np.cos(a)[:, None] * S[:, :, None] + flat_ * np.sin(a)[:, None] * U[:, :, None])).reshape(-1, 3)


def tfaces(n, m_, ns=7):
    f = []
    for i in range(n):
        for j in range(m_ - 1):
            b0, b1 = (i * m_ + j) * ns, (i * m_ + j + 1) * ns
            f += [(b0 + k, b0 + (k + 1) % ns, b1 + (k + 1) % ns, b1 + k) for k in range(ns)]
        f += [tuple(range(i * m_ * ns + ns - 1, i * m_ * ns - 1, -1)), tuple(range((i * m_ + m_ - 1) * ns, (i * m_ + m_) * ns))]
    return f


def lump_paths(n=185, m_=74, step=.105):
    """半分に切った円の中をさまよう線。返り値: 円の中の位置(0〜1)・高さの割合・向き・波。"""
    u = (np.arange(n) + rng.random(n)) / n
    rng.shuffle(u)
    r_, a = np.sqrt(rng.random(n)) * .95, rng.random(n) * PI
    y = r_ * np.sin(a)
    y = np.where(np.arange(n) % 5 < 3, y * .22, y)                # 切り口の近くを多めに
    p = np.stack([r_ * np.cos(a), y], 1)
    h, cv = rng.random(n) * 2 * PI, rng.normal(0, .35, n)
    XY, D = np.zeros((n, m_, 2)), np.zeros((n, m_))
    for j in range(m_):
        XY[:, j], D[:, j] = p, h
        cv = cv * .9 + rng.normal(0, .16, n)
        h = h + cv * .32
        q = p + step * .37 * np.stack([np.cos(h), np.sin(h)], 1)
        bad = (np.hypot(q[:, 0], q[:, 1]) > .93) | (q[:, 1] < .03)
        df = (np.arctan2(.36 - p[:, 1], -p[:, 0] * .6) - h + PI) % (2 * PI) - PI
        h = np.where(bad, h + df * .55, h)
        p = p + step * .37 * np.stack([np.cos(h), np.sin(h)], 1)
    XY /= np.maximum(1, np.hypot(XY[..., 0], XY[..., 1]) / .95)[..., None]
    XY[..., 1] = np.maximum(XY[..., 1], .02)
    s_ = np.arange(m_) * step
    ph = rng.random(n)[:, None] * 6.28
    return XY, np.clip(u[:, None] + .035 * np.sin(s_ * .9 + ph * 2), 0, 1), D, np.sin(s_ * 7.2 + ph), ph


def lump_shape(zf, amp, r, jit):
    XY, U, D, W, ph = LP
    z = zf(U)
    R_ = rc(np.clip(z, 0, HC)) - .20 - r
    x = XY[..., 0] * R_ - amp * W * np.sin(D) * .6
    y = np.maximum(XY[..., 1] * R_ + amp * W * np.cos(D) * .6, r * .7)
    z = z + amp * W * .75 + jit * np.sin(ph * 3 + XY[..., 0] * 4)
    q = np.maximum(1, np.hypot(x, y) / R_)
    return tube(np.stack([x / q, y / q, z], 2), r)


Z0, Z1 = 1.75, 6.75
LP = lump_paths()
SH = dict(dry=(lambda U: Z0 + (Z1 - Z0) * (1 - (1 - U) ** 1.75), .15, .118, 0),                                 # 上が密、下がまばら
          wet=(lambda U: .55 + (Z1 - .35) * (.35 * U + .65 * (1 - (1 - U) ** 1.4)), .10, .150, .12),
          loose=(lambda U: Z0 - .1 + (Z1 - Z0 - .6) * U ** 1.15, .17, .118, .1),
          full=(lambda U: Z0 - .1 + (Z1 - Z0 + .1) * U, .10, .150, 0),
          loosen=(lambda U: .75 + (Z1 - 1.0) * (.55 * U + .45 * (1 - (1 - U) ** 1.6)), .15, .128, .25))
LUMP = mesh("lump", lump_shape(*SH["dry"]), tfaces(*LP[1].shape), nm)
LUMP.shape_key_add(name="dry")
KEYS = {}
for k in ("wet", "loose", "full", "loosen"):
    KEYS[k] = LUMP.shape_key_add(name=k)
    KEYS[k].data.foreach_set("co", lump_shape(*SH[k]).ravel())
_bm = bpy.data.meshes.new_from_object(LUMP)
BAGS = [bpy.data.objects.new("bag", _bm) for _ in range(3)]      # 袋めん: うすいかたまり
for o in BAGS:
    sc.collection.objects.link(o)


def lump(wl=-9.0, core=0.0, hot=0.0, x=0.0, z=0.0, y=0.0, sc_=1.0, **kv):
    show(LUMP, True)
    for q in KEYS:
        KEYS[q].value = kv.get(q, 0)
    WL.default_value, CORE.default_value, HOT.default_value = wl, core, hot
    LUMP.location, LUMP.scale, LUMP.rotation_euler = (x, y, z), (sc_,) * 3, (0, 0, 0)


# ---- お湯(半分のカップの中) ----
NA_ = 40
_ang = np.linspace(0, PI, NA_)


def prism(name, mat):
    f = [(i, i + 1, NA_ + i + 1, NA_ + i) for i in range(NA_ - 1)] + [(NA_ - 1, 0, NA_, 2 * NA_ - 1), tuple(range(NA_, 2 * NA_)), tuple(range(NA_ - 1, -1, -1))]
    return mesh(name, [(0, 0, 0)] * (2 * NA_), f, mat, False)


HOTW, SOUP = prism("hotw", waterM), prism("soup", soupM)


def fill(o, z, s=0.0, lo=.24):
    show(o, z > lo + .02)
    v = np.zeros((2 * NA_, 3))
    for j, zz in enumerate((lo, z)):
        r_ = rc(zz) - .22
        v[j * NA_:(j + 1) * NA_] = np.stack([r_ * np.cos(_ang), r_ * np.sin(_ang) - .02, zz + j * .035 * np.sin(_ang * 9 + s * 8)], 1)
    o.data.vertices.foreach_set("co", v.ravel())
    o.data.update()
    o.location, o.scale = (0, 0, 0), (1, 1, 1)


_sv = [(math.cos(a) * (.24 + .05 * math.sin(j * .7 + a * 2)), math.sin(a) * (.24 + .05 * math.sin(j * .9 + a)), j * .25) for j in range(60) for a in np.arange(16) * PI / 8]
STREAM = mesh("stream", _sv, [(j * 16 + i, j * 16 + (i + 1) % 16, (j + 1) * 16 + (i + 1) % 16, (j + 1) * 16 + i) for j in range(59) for i in range(16)], waterM)


def stream(s, z, on=True):
    show(STREAM, on)
    STREAM.location, STREAM.rotation_euler = (.4 + .04 * math.sin(s * 21), .9, z), (0, 0, s * 9)


# ---- つぶ: 湯気・泡・水 ----
def balls(n, mat, sub=3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1)
    src = bpy.context.object
    bpy.ops.object.shade_smooth()
    src.data.materials.append(mat)
    L_ = [src]
    for _ in range(n - 1):
        o = bpy.data.objects.new("b", src.data)
        sc.collection.objects.link(o)
        L_.append(o)
    return L_


PUFF, BUB, DROP = balls(46, steamM), balls(150, bubM, 3), balls(90, dropM)
for o in PUFF + BUB:
    o.visible_shadow = False
Q = rng.random((200, 6))


def put(o, p, r):
    big = max(r) if isinstance(r, tuple) else r
    o.hide_render = bool(big <= .001)
    o.location = p
    o.scale = r if isinstance(r, tuple) else (r, r, r)


def steam(s, x, z, w=2.2, h=5.0, n=30, size=1.0, y=.8, rate=.45):
    for i, o in enumerate(PUFF[:n]):
        a = Q[i]
        v = (a[0] + s * rate * (.7 + .6 * a[1])) % 1
        put(o, (x + (a[2] - .5) * 2 * w + .5 * math.sin(v * 5 + a[3] * 9), y + (a[4] - .5) * w, z + h * v), size * (.8 + 1.7 * v))
        o.color = (1, 1, 1, min(1, v * 5, (1 - v) * 1.6))


def bubbles(s, x0, x1, z0, z1, n=110, size=.14, rate=.8, y0=-.4, y1=1.8):
    for i, o in enumerate(BUB[:n]):
        a = Q[i]
        v = (a[0] + s * rate * (.6 + .8 * a[1])) % 1
        put(o, (x0 + (x1 - x0) * a[2] + .12 * math.sin(v * 14 + a[3] * 9), y0 + (y1 - y0) * a[4], z0 + (z1 - z0) * v), size * (.35 + a[5]) * min(1, v * 7, (1 - v) * 12))


# ---- 具と、はし ----
egg, negi, carrot = flat("egg", (.98, .66, .06), .6), flat("negi", (.16, .50, .07), .5), flat("carrot", (.92, .28, .03), .5)
TOP_ = []
for i in range(34):
    a, r_ = Q[i, 0] * PI, 2.6 * math.sqrt(Q[i, 1])
    p = (r_ * math.cos(a), max(.12, r_ * math.sin(a)), 0)
    o = box((0, 0, 0), (.36, .32, .28), egg, .08) if i % 3 == 0 else cyl(p, .17, .13, negi, 20) if i % 3 == 1 else cyl(p, .16, .16, carrot, 6)
    TOP_.append((o, p, Q[i, 2]))


def toppings(z, s=0.0):
    for o, p, q in TOP_:
        o.hide_render = False
        o.location = (p[0], p[1], z + .10 + .05 * math.sin(s * 3 + q * 9))
        o.rotation_euler = (q * 1.2, q * 2, q * 6)


HASHI = empty("hashi")
lac = flat("lacquer", (.33, .03, .02), .18)
for y_ in (.35, .95):
    cyl((3.0, y_, 0), .13, 10.5, lac, 24, .085, HASHI).rotation_euler = (0, PI / 2 - .10, PI)
_nl, _ml = 30, 80
_tl = np.linspace(-1, 1, _ml)


def lift_v(s, h, r=1.0):
    """はしに引っかかった麺。上は z=0、下は -h。"""
    P = np.zeros((_nl, _ml, 3))
    for i in range(_nl):
        a = Q[i + 60]
        x0, len_ = -1.3 + 2.6 * (i + .5) / _nl + .1 * (a[0] - .5), h * (.93 + .1 * a[1])
        yy = np.clip(_tl * 6, -1, 1)
        z = np.where(np.abs(_tl) < .1, .16 * np.cos(_tl * 5 * PI), 0) - (np.abs(_tl) - .06).clip(0) * len_ * 1.06
        k_ = np.clip(-z / 2, 0, 1)
        P[i] = np.stack([x0 * (1 - .15 * k_) + .10 * k_ * np.sin(z * 2.3 + a[2] * 6 + s * 1.5) + .18 * k_ * np.sin(s * 2.1 + z * .25), .65 + yy * (.42 + .25 * a[3]) + .07 * k_ * np.sin(z * 2.9 + a[4] * 6), z + .22], 1)
    return tube(P, .14 * r, 8)


wetm = flat("wetnoodle", (.95, .57, .11), .16)
LIFT = mesh("lift", lift_v(0, 5), tfaces(_nl, _ml, 8), wetm)


def lift(s, z, h, thin=1.0):
    show(LIFT, True)
    show(HASHI, True)
    LIFT.data.vertices.foreach_set("co", lift_v(s, h, thin).ravel())
    LIFT.data.update()
    LIFT.location = HASHI.location = (0, 0, z)


# ---- 時計(1 周 60 分) ----
DIAL = empty("dial")
dm, tk, rd = flat("dialw", (.92, .90, .84), .4), flat("tickm", (.03, .03, .035), .4), flat("sector", (.90, .10, .03), .4, 0, .3)


def fcyl(p, r, h, mat, n=96):
    cyl(p, r, h, mat, n, None, DIAL).rotation_euler = (PI / 2, 0, 0)


def bar(par, loc, size, mat, rot=(0, 0, 0), bev=0):
    o = box((0, 0, 0), size, mat, bev)
    o.parent, o.location, o.rotation_euler = par, loc, rot
    return o


fcyl((0, .16, 0), 2.0, .3, steel_)
fcyl((0, 0, 0), 1.84, .1, dm)
fcyl((0, -.14, 0), .13, .1, tk, 24)
for k in range(12):
    a = k * PI / 6
    bar(DIAL, (1.58 * math.sin(a), -.07, 1.58 * math.cos(a)), (.10 if k % 3 else .15, .05, .20 if k % 3 else .34), tk, (0, a, 0))
SEC = mesh("sec", [(0, 0, 0)] * 62, [(0, i, i + 1) for i in range(1, 61)], rd, False)
SEC.parent = DIAL
HAND = empty("hand", DIAL)
bar(HAND, (0, 0, .66), (.09, .06, 1.44), tk)


def dial(mn, p, r=1.0):
    show(DIAL, True)
    DIAL.location, DIAL.scale = p, (r,) * 3
    a = np.linspace(0, mn * PI / 30, 61)
    v = np.zeros((62, 3))
    v[:, 1] = -.075
    v[1:, 0], v[1:, 2] = 1.36 * np.sin(a), 1.36 * np.cos(a)
    SEC.data.vertices.foreach_set("co", v.ravel())
    SEC.data.update()
    HAND.location, HAND.rotation_euler = (0, -.11, 0), (0, mn * PI / 30, 0)


# ---- 麺 1 本の中(たてに切った面) ----
MIC = empty("mic", None, (MICX, 0, 0))
HW, HH, NX, NZ = 2.5, 6.6, 132, 330
xs, zs = np.linspace(-HW, HW, NX), np.linspace(-HH, HH, NZ)
GX, GZ = np.meshgrid(xs, zs)
holes = []
for _ in range(9000):
    r_ = rng.uniform(.15, .46)
    p = (rng.uniform(-HW + .35, HW - .35), rng.uniform(-HH + .3, HH - .3))
    if all(math.hypot(p[0] - q[0], p[1] - q[1]) > (r_ + q[2]) * 1.12 for q in holes):
        holes.append((p[0], p[1], r_))
    if len(holes) >= 105:
        break
CH = []
for x, z, r_ in holes:                                            # 近いほうの外へ、曲がりながら抜ける道
    sd = 1 if x > 0 else -1
    CH.append(np.array([(x + (sd * (HW + .1) - x) * k / 5, z + (0 if k == 0 else rng.uniform(-.28, .28)) + .10 * k) for k in range(6)]))
D_, R_h, ID = np.full(GX.shape, 9.0), np.ones(GX.shape), np.zeros(GX.shape, int)
for i, ((x, z, r_), pts) in enumerate(zip(holes, CH)):
    cand = [(np.hypot(GX - x, (GZ - z) * (.85 + .3 * Q[i, 0])) / r_, r_)]
    rc_ = .055 + .05 * Q[i, 1]
    if i % 2 == 0 or abs(x) > 1.2:
        for a_, b_ in zip(pts, pts[1:]):
            ab = b_ - a_
            t_ = np.clip(((GX - a_[0]) * ab[0] + (GZ - a_[1]) * ab[1]) / (ab @ ab), 0, 1)
            cand.append((np.hypot(GX - a_[0] - t_ * ab[0], GZ - a_[1] - t_ * ab[1]) / rc_, rc_))
    for d, r2 in cand:
        k_ = d < D_
        D_[k_], R_h[k_], ID[k_] = d[k_], r2, i
DEL = Q[:, 2][ID]
SURF, TONE = np.zeros(GX.shape), np.zeros(GX.shape)
for i in range(26):                                              # 向きも細かさもばらばらの波を重ねた、でこぼこ
    a, f_ = Q[i, 0] * 6.28, 2 + 15 * Q[i, 1]
    w_ = np.sin((GX * math.cos(a) + GZ * math.sin(a)) * f_ + 6.28 * Q[i, 2])
    SURF += .030 / math.sqrt(f_) * w_
    TONE += .30 / math.sqrt(26) * w_
RND = (np.abs(GX) / HW) ** 16
crumb = flat("crumb", (.9, .7, .4), .5)
_n = crumb.node_tree
_a, _ns, _tc, _bp = [_n.nodes.new(q) for q in ("ShaderNodeAttribute", "ShaderNodeTexNoise", "ShaderNodeTexCoord", "ShaderNodeBump")]
_a.attribute_name = "col"
_ns.inputs["Scale"].default_value, _ns.inputs["Detail"].default_value = 9, 5
_bp.inputs["Strength"].default_value, _bp.inputs["Distance"].default_value = .45, .06
_n.links.new(_tc.outputs["Object"], _ns.inputs["Vector"])
_n.links.new(_ns.outputs[0], _bp.inputs["Height"])
_n.links.new(_bp.outputs[0], _n.nodes["Principled BSDF"].inputs["Normal"])
_n.links.new(_a.outputs["Color"], _n.nodes["Principled BSDF"].inputs["Base Color"])
BODY = mesh("body", *grid(NX, NZ, lambda i, j: (float(xs[i]), 0, float(zs[j]))), crumb)
BODY.parent = MIC
BODY.data.attributes.new("col", "FLOAT_COLOR", "POINT")
_bv, _bc = np.zeros((NZ, NX, 3)), np.ones((NZ, NX, 4))
skinm = noodle_mat("skin", (.84, .41, .07), WET)[0]
SKIN = mesh("skin", *grid(40, 60, lambda i, j: (HW * math.cos(PI * i / 39), .98 + 1.9 * math.sin(PI * i / 39), -HH + 2 * HH * j / 59)), skinm)
SKIN.parent = MIC
wx, wz = np.meshgrid(np.linspace(-HW + .03, HW - .03, 90), np.linspace(-HH, HH, 150))
WF = mesh("wf", *grid(90, 150, lambda i, j: (float(wx[0, i]), 5, float(wz[j, 0]))), flat("inwater", (.015, .20, .62), .04, 0, .12))
WF.parent = MIC
_wv = np.stack([wx, np.full(wx.shape, 5.0), wz], 2)
RAW, FRIED, WETC = np.array((.90, .66, .32)), np.array((.84, .41, .07)), np.array((.95, .60, .14))


def micro(g=0.0, fry=0.0, wet=None, wide=1.0, wetc=0.0, stag=.55, rot=0.0):
    """麺の切り口。g=穴の育ち 0〜1、wet=お湯がどこまで入ったか 0〜1、wide=太さ。"""
    show(MIC, True)
    MIC.location, MIC.scale, MIC.rotation_euler = (MICX, 0, 0), (wide, 1, 1 + .25 * (wide - 1)), (0, rot, 0)
    gg = np.clip(g * (1 + stag) - DEL * stag, 0, 1)
    gg = gg * gg * (3 - 2 * gg) + 1e-4
    dep = R_h * gg * np.sqrt(np.clip(1 - (D_ / gg) ** 2, 0, 1)) * 1.25
    _bv[..., 0], _bv[..., 1], _bv[..., 2] = GX, dep + SURF + RND, GZ
    BODY.data.vertices.foreach_set("co", _bv.ravel())
    dk = np.clip(dep / .42, 0, 1)[..., None]
    c_ = (RAW * (1 - fry) + FRIED * fry) * (1 - wetc) + WETC * wetc
    c_ = c_ * (.92 + .16 * TONE)[..., None]
    _bc[..., :3] = c_ * (1 - dk) + np.array((.33, .095, .012)) * dk
    BODY.data.attributes["col"].data.foreach_set("color", _bc.ravel())
    BODY.data.update()
    show(WF, bool(wet))
    if wet:
        xf = HW * (1 - wet * 1.08) + .22 * np.sin(wz * 2.1) + .14 * np.sin(wz * 5.3 + 1)
        _wv[..., 1] = .15 + np.clip((xf - np.abs(wx)) * 5, 0, 1) * 1.2 + .015 * np.sin(wx * 9 + wz * 7 + wet * 20)
        WF.data.vertices.foreach_set("co", _wv.ravel())
        WF.data.update()


def along(i, v):
    p = CH[i]
    k = min(len(p) - 1.001, max(0, v * (len(p) - 1)))
    j = int(k)
    return p[j] + (p[j + 1] - p[j]) * (k - j)


def drops_in(r, fade, s):
    """麺の中の水のつぶ。"""
    for i, (x, z, r_) in enumerate(holes[:len(DROP)]):
        put(DROP[i], (MICX + x + .02 * math.sin(s * 9 + i), -.02, z + .02 * math.cos(s * 8 + i)), r_ * .62 * r * fade)


def jets(s, rate=1.1, n=105, sx=1.0, out_=2.6, big=1.0):
    """湯気が、道を通って外へ飛び出し、上がっていく。"""
    for i in range(min(n, len(holes))):
        v = (Q[i, 4] + s * rate * (.8 + .4 * Q[i, 5])) % 1
        sd = 1 if holes[i][0] > 0 else -1
        if v < .4:
            p = along(i, v / .4)
            put(BUB[i], (MICX + p[0] * sx, -.10, p[1]), .10 + .06 * math.sin(v * 20) ** 2)
        else:
            w_ = (v - .4) / .6
            put(BUB[i], (MICX + sd * (HW * sx + out_ * w_ ** .7), -.2 + .7 * Q[i, 0], CH[i][-1][1] + 3.0 * w_ * w_), big * (.12 + .26 * w_) * min(1, (1 - w_) * 5))


def inflow(s, rate=.8, sx=1.0, n=90):
    for i in range(min(n, len(holes))):
        v = (Q[i, 4] + s * rate) % 1
        q = 1 - v / .25
        p = along(i, 1 - (v - .25) / .75) if v > .25 else CH[i][-1] + np.array([(1 if holes[i][0] > 0 else -1) * q * 1.6, -.5 * q])
        put(DROP[i], (MICX + p[0] * sx, -.05, p[1]), .11 * min(1, v * 8, (1 - v) * 6))


# でんぷんのつぶ
starch, STR = flat("starch", (.96, .93, .84), .35), []
for j in range(17):
    for i in range(7):
        STR.append(((i - 3 + (j % 2) * .5 - .25) * .76 + .16 * (rng.random() - .5), (j - 8) * .70 + .16 * (rng.random() - .5), rng.uniform(.25, .36), rng.random()))
STRO = balls(len(STR), starch, 3)


def starches(e, s=0.0):
    """e=0 生(小さくかたい) → 1 ふくらんで、すきまが埋まる。"""
    micro(0, 0, wetc=.6 * e)
    MIC.location, MIC.scale = (MICX, .16, 0), (1.12, 1, 1)
    bsdf(starch)["Base Color"].default_value = (*lerp((.96, .93, .86), (.95, .58, .14), e), 1)
    bsdf(starch)["Roughness"].default_value = .5 - .34 * e
    for (x, z, r_, q), o in zip(STR, STRO):
        g = ease(min(1, max(0, e * 1.6 - q * .6)))
        r2 = r_ * (1 + .62 * g + .03 * math.sin(s * 9 + q * 9) * g)
        put(o, (MICX + x, .12 - .1 * g, z), (r2 * (1 + .1 * q), r2 * .8, r2 * (1.1 - .1 * q)))


# ---- 油の槽と型 ----
OIL = box((0, 0, 0), (60, 7.0, 30.0), oilM, 0)           # 麺のうしろに置く(前に置くと麺がかすむ)
OILTOP = mesh("oiltop", *grid(60, 24, lambda i, j: (-15 + 30 * i / 59, -.6 + 7 * j / 23, 0)), blend("oiltopM", (.80, .33, .01), .90, .45, .30))
OILTOP.visible_shadow = OIL.visible_shadow = False
_ox, _oy = np.meshgrid(np.linspace(-15, 15, 60), np.linspace(-.6, 6.4, 24))


def oiltop(s, z):
    show(OILTOP, True)
    OILTOP.location = (FRYX, 0, z)
    h = .09 * np.sin(_ox * 3 + s * 9) * np.sin(_oy * 4 - s * 7) + .05 * np.sin(_ox * 7 - s * 13)
    OILTOP.data.vertices.foreach_set("co", np.stack([_ox, _oy, h], 2).ravel())
    OILTOP.data.update()


MOLD = empty("mold", None, (FRYX, 0, 0))
o = mesh("moldw", *grid(33, 13, lambda i, j: (rc(Z0 - .3 + j * .44) * math.cos(PI * i / 32), rc(Z0 - .3 + j * .44) * math.sin(PI * i / 32), Z0 - .3 + j * .44)), wire, False)
o.parent = MOLD
o.modifiers.new("w", "WIREFRAME").thickness = .07
for zz in (Z0 - .3, Z0 - .3 + 12 * .44):                         # 上下のふち(手前半分は無い)
    a = np.linspace(0, PI, 60)
    mesh("rim", tube(np.stack([rc(zz) * np.cos(a), rc(zz) * np.sin(a), np.full(60, zz)], 1)[None], .09, 8, 1), tfaces(1, 60, 8), steel_).parent = MOLD
for k in range(9):
    x_ = (k - 4) * .5
    ln = math.sqrt(rc(Z0 - .3) ** 2 - x_ * x_)
    bar(MOLD, (x_, ln / 2, Z0 - .3), (.06, ln, .06), wire)
MLID = empty("mlid", None, (FRYX, 0, 0))
bar(MLID, (0, 1.5, .08), (2 * rc(Z1) + .2, 3.1, .12), steel_, (0, 0, 0), .03)
for x in (-2.2, 0, 2.2):
    cyl((x, 1.2, 3.0), .10, 6, steel_, 20, None, MLID)

# ---- 工場: のばした生地 → 細く切る ----
FAC = empty("fac", None, (FACX, 0, 0))
dough = noodle_mat("dough", (.93, .68, .30), WET)[0]
NS, NU = 22, 90
_su = np.linspace(11, -9, NU)
SHEET = mesh("sheet", [(0, 0, 0)] * (NS * NU * 4), [((i * NU + j) * 4 + a_, (i * NU + j) * 4 + b_, (i * NU + j + 1) * 4 + b_, (i * NU + j + 1) * 4 + a_)
             for i in range(NS) for j in range(NU - 1) for a_, b_ in ((0, 1), (1, 2), (2, 3), (3, 0))], dough, False)
SHEET.parent = FAC
ROLL = []
for z_ in (1.02, -1.02):
    e_ = empty("roll", FAC, (0, 0, 2.5 + z_))
    cyl((0, 0, 0), .88, 9.0, steel_, 64, None, e_).rotation_euler = (0, PI / 2, 0)
    for k in range(24):
        cyl(((k - 11.5) * .37, 0, 0), .97, .16, steel_, 48, None, e_).rotation_euler = (0, PI / 2, 0)
    bar(e_, (4.6, -.5, 0), (.12, .5, .3), tk)
    ROLL.append(e_)


def sheet(s, z=2.5):
    """奥から手前(-y)へ流れる生地。ローラーを出ると、細い麺に分かれて波うつ。"""
    show(FAC, True)
    v = np.zeros((NS, NU, 4, 3))
    y = _su
    c_ = np.clip(-y / .8, 0, 1)
    w_ = .188 * (1 - c_) + .125 * c_
    for i in range(NS):
        x = (i - (NS - 1) / 2) * .37 + c_ * .07 * np.sin(y * 4.5 + i * 1.3 + s * 6)
        zz = z + c_ * .10 * np.sin(y * 4.5 + i * 2.1 + s * 6) - np.clip(-y - 1.2, 0, 9) * .42
        for k_, (a_, b_) in enumerate(((-1, -.08), (1, -.08), (1, .08), (-1, .08))):
            v[i, :, k_] = np.stack([x + a_ * w_, y, zz + b_], 1)
    SHEET.data.vertices.foreach_set("co", v.ravel())
    SHEET.data.update()
    ROLL[0].rotation_euler, ROLL[1].rotation_euler = (s * 3, 0, 0), (-s * 3, 0, 0)


BELT = empty("belt", None, (FACX, 0, 0))
_n3, _m3 = 64, 120
_s = np.linspace(-9, 9, _m3)
_P = np.stack([np.stack([_s + .16 * np.sin(_s * 9 + a[0] * 6), .1 + 4.6 * i / _n3 + .12 * np.sin(_s * 7 + a[1] * 6), .95 + .55 * a[2] + .22 * np.sin(_s * 6.5 + a[3] * 6)], 1) for i, a in enumerate(Q[:_n3])])
bedm, BWL, _c, _h = noodle_mat("bed", (.90, .56, .16), (.95, .70, .28))
BEDO = mesh("bedo", tube(_P, .115), tfaces(_n3, _m3), bedm)
BEDO.parent = BELT
for k in range(45):
    bar(BELT, ((k - 22) * .42, 2.4, .62), (.07, 5.4, .07), wire)
for y_ in (-.2, 2.4, 5.0):
    bar(BELT, (0, y_, .5), (19, .10, .12), wire)
for x in (-5, 5):
    bar(BELT, (x, 0, -2.6), (.3, .3, 6), steel_, (0, 0, 0), .03)
WIND = [mesh("wind", tube(np.array([[(-1.5 + 3 * i / 23, .0, .16 * math.sin(i / 23 * 6)) for i in range(24)]]), .075, 8, 1), tfaces(1, 24, 8), windM) for _ in range(12)]
NOZ = empty("noz", None, (FACX, 0, 0))
for k in range(3):                                               # 熱い風の吹き出し口
    cyl((-2.3 + 2.3 * k, 2.4, 7.4), .95, 1.1, steel_, 48, .45, NOZ)
    cyl((-2.3 + 2.3 * k, 2.4, 9.1), .45, 2.4, steel_, 48, None, NOZ)

# ---- なべ(たてに切った形) ----
POT = empty("pot", None, (FACX, 0, 0))
_pr = [(.001, 0), (3.3, 0), (3.5, .25), (3.5, 4.6), (3.65, 4.7), (3.35, 4.7), (3.3, .4), (.001, .2)]
_pv = [(r_ * math.cos(a), r_ * math.sin(a), z_) for a in np.linspace(0, PI, 73) for r_, z_ in _pr]
_pf = [((i + 1) * 8 + j, (i + 1) * 8 + j + 1, i * 8 + j + 1, i * 8 + j) for i in range(72) for j in range(7)] + [tuple(range(8)), tuple(range(72 * 8, 73 * 8))]
mesh("potm", _pv, _pf, steel_, False).parent = POT
for x in (-1, 1):
    bar(POT, (x * 4.0, .6, 3.9), (.9, .5, .22), tk, (0, 0, 0), .08)
flame = flat("flame", (.03, .16, 1), .5, 0, 1.6)
FIRE = [cyl((0, 0, 0), .17, 1.0, flame, 14, .01) for _ in range(15)]


def fire(s, x):
    for i, o in enumerate(FIRE):
        put(o, (x - 2.6 + 5.2 * i / 14, .6, .05 + .12 * math.sin(s * 25 + i * 2)), (1, 1, .8 + .5 * abs(math.sin(s * 17 + i * 1.7))))


GROUPS = [TRAY, CUP, CUPF, LIDP, LUMP, HOTW, SOUP, STREAM, HASHI, LIFT, DIAL, MIC, OIL, OILTOP, MOLD, MLID, FAC, BELT, NOZ, POT] + BAGS + PUFF + BUB + DROP + STRO + WIND + FIRE + [t[0] for t in TOP_]
SUN0 = tuple(sun.rotation_euler)


def cam_(p, q, x=0.0, lens=32, power=420):
    look((p[0] + x, p[1], p[2]), (q[0] + x, q[1], q[2]), lens, power)


def cupset(front=False):
    show(CUP, True)
    show(TRAY, True)
    TRAY.location = (0, 0, -.16)
    CUP.location = (0, 0, 0)
    show(CUPF, front)
    CUPF.location, CUPF.rotation_euler = (0, 0, 0), (0, 0, 0)
    stage(0, TEAL, -.32)


def lid(p, tilt=0.0):
    show(LIDP, True)
    LIDP.location, LIDP.rotation_euler, LIDP.scale = p, (tilt, 0, 0), (1, 1, 1)


def frying(s, z=8.2, n=110, size=.15, mz=0.0):
    stage(FRYX, TEAL, -22)
    show(OIL, True)
    OIL.location = (FRYX, 6.4, z - 15.05)
    oiltop(s, z)
    show(MOLD, True)
    show(MLID, True)
    MOLD.location, MLID.location = (FRYX, 0, mz), (FRYX, 0, Z1 + .05 + mz)
    bubbles(s, FRYX - 3.4, FRYX + 3.4, 1.2, z, n, size, 1.0, -.5, 2.6)


def micset(col, emit=.25):
    stage(MICX, col, -30, emit)


def wind(s):
    for i, o in enumerate(WIND):
        v = (Q[i, 0] + s * .9) % 1
        o.hide_render = False
        o.location = (FACX - 2.3 + 2.3 * (i % 3) + .5 * (Q[i, 1] - .5), .2 + 3.5 * Q[i, 2], 6.4 - 4.6 * v)
        o.rotation_euler, o.scale = (0, PI / 2, s + i), (.55 * min(1, (1 - v) * 5, v * 6) + .01,) * 3


NAME = [f"{x['line']}_{sum(1 for y in SHOTS[:i] if y['line'] == x['line'])}" for i, x in enumerate(SHOTS)]


def pose(k, u, s, d, at):
    for o in GROUPS:
        show(o, False)
    glow.data.energy, glow.data.color = 0, (1, .42, .12)
    sun.rotation_euler, sun.data.energy = SUN0, 2.9
    n, e = NAME[k], ease(u)

    def P(word, ln=.6, off=0.0):
        return ease((s - at[word] - off) / ln)

    if n == "c1_0":                                              # かわいた麺 → お湯が入る
        cupset()
        t0, t1 = at["お湯を"], at["たった"]
        z = .2 + 7.0 * ease((s - t0) / 1.2)
        lump(wl=z if s > t0 else -9, loosen=.6 * P("たった", .8))
        fill(HOTW, z, s)
        stream(s, max(.4, z - .3), t0 - .15 < s < t1 + .4)
        steam(s, 0, 7.0, 2.2, 5, int(30 * P("お湯を", .8)), .9)
        q = ease(u * 1.2)
        cam_(lerp((4.6, -8.2, 8.6), (1.2, -12.6, 5.6), q), lerp((.2, .5, 5.2), (0, .4, 3.4), q))
    elif n == "c1_1":                                            # やわらかくなった麺が持ち上がる
        cupset(True)
        h = 1.0 + 4.6 * e
        lump(wl=9, wet=1)
        fill(SOUP, 6.7, s)
        toppings(6.8, s)
        lift(s, 6.9 + h, h + .9)
        steam(s, 0, 7.4, 2.4, 6, 26, 1.0, 1.6)
        cam_((3.0 - 2.0 * u, -12.8 + 1.0 * e, 11.2), (0, .4, 7.2 + .8 * e))
    elif n == "c2_0":                                            # なべは去り、カップだけが来る
        stage(FACX, CREAM, -.8)
        w_ = P("いないのに", .7, -.2)
        show(POT, True)
        POT.location = (FACX - 9 * w_, 0, .6)
        fire(s, FACX - 9 * w_)
        show(CUP, True)
        show(CUPF, True)
        x = FACX + 9 * (1 - w_)
        CUP.location = CUPF.location = (x, 0, -.7)
        CUPF.rotation_euler = (0, 0, 0)
        lid((x, 0, HC - .6))
        steam(s, x, HC - .4, .8, 3, 12, .5, -2.6)
        cam_((2.2 - 2.0 * u, -14.5 + 1.2 * e, 8.4), (0, .5, 2.8), FACX)
    elif n == "c3_0":                                            # 手前の半分が、すべって外れる
        cupset(True)
        lump()
        w_ = P("たてに", .9, -.1)
        CUPF.location, CUPF.rotation_euler = (-7.5 * w_ * w_, -2.2 * w_, 0), (0, 0, -.5 * w_)
        show(CUPF, w_ < .99)
        cam_(lerp((4.4, -12.5, 8.8), (1.0, -12.8, 5.0), e), (0, .3, 3.2))
    elif n == "c4_0":                                            # 下のすきまをのぞく → まんなかで浮く
        cupset()
        b_ = P("まんなかで", .7)
        lump(z=.10 * math.sin(s * 5) * b_)
        cam_(lerp((-3.6, -7.0, 1.6), (.8, -12.8, 4.6), b_), lerp((0, .8, 1.0), (0, .3, 3.0), b_))
    elif n == "c5_0":                                            # かたまりが上がる
        cupset()
        lump(z=1.2 * e)
        cam_((.8 + 1.2 * u, -12.8 + 3.0 * e, 5.0 + 1.0 * e), (0, .3, 3.2 + 1.8 * e))
    elif n == "c5_1":                                            # 麺へ飛びこみ → 1 本の切り口
        t0 = at["麺を"] + .35
        if s < t0:
            w_ = ease(s / t0) ** 1.3
            cupset()
            lump(z=1.2)
            cam_(lerp((2.0, -9.8, 6.0), (.2, -1.3, 6.3), w_), lerp((0, .3, 5.0), (.1, .3, 6.0), w_), 0, 32, 420 * (1 - .8 * w_))
        else:
            w_ = ease((s - t0) / (d - t0))
            micset(TEAL)
            micro(1, 1, rot=.35 * (1 - w_), stag=0)
            cam_((-2.5 + 3.5 * w_, -7.5 - 3.5 * w_, 1.5), (0, .3, 0), MICX)
    elif n in ("c6_0", "c6_1"):                                  # 生地がローラーで細く切れる
        stage(FACX, CREAM, -1.6)
        if n == "c6_0":
            sheet(s)
            cam_((5.0 - 2.0 * u, -6.0 - 1.0 * u, 9.6 - .5 * u), (0, 3.5 - 2.5 * u, 2.4), FACX, 32, 380)
        else:
            sheet(s + 2)
            cam_((-3.4 + 2.2 * u, -8.8 + 1.4 * e, 5.4 - 1.0 * u), (0, -1.6, 1.9), FACX)
    elif n == "c7_0":                                            # つぶが、ぎっしり詰まっていく
        micset(CREAM)
        starches(0, s)
        for (_, _, _, q0), o in zip(STR, STRO):
            q = ease((s - .1 - q0 * .9) / .45)
            o.location.y -= 5 * (1 - q)
            o.scale = tuple(c * q + 1e-3 for c in o.scale)
        cam_((-3.0 + 2.6 * u, -10.5 + 2.0 * e, 1.6), (0, .2, 0), MICX, 32, 480)
    elif n == "c8_0":                                            # 水のつぶが来ても、はね返す(かたい)
        micset(CREAM)
        starches(0, s)
        for i in range(40):
            v = (Q[i, 0] + s * .7) % 1
            hit = v < .6
            w_ = v / .6 if hit else (v - .6) / .4
            put(DROP[i], (MICX - 2.6 + 5.2 * Q[i, 1] + (0 if hit else 1.2 * w_ * (Q[i, 3] - .5)), -6 + 5.5 * w_ if hit else -.5 - 3.5 * w_, -5 + 10 * Q[i, 2] - (0 if hit else 2 * w_ * w_)), .13 * min(1, (1 - v) * 8))
        cam_((3.4 - 1.6 * u, -9.0 + .8 * e, -1.2 + 1.8 * u), (0, .2, .2), MICX, 32, 460)
    elif n == "c9_0":                                            # 水と熱で、ふくらむ
        micset(RED)
        starches(P("つぶが", 1.5, -.2), s)
        for i in range(80):
            q = s - Q[i, 0] * .9
            if 0 < q < 1:
                put(DROP[i], (MICX + STR[i][0] * (1 + 1.6 * (1 - q)), -4 * (1 - q) - .1, STR[i][1] * (1 + .4 * (1 - q))), .15 * min(1, (1 - q) * 4))
        glow.location, glow.data.energy = (MICX, -4, -5), 700 * ease(s / .8)
        steam(s, MICX, -5, 3, 10, 14, .7, -1.2)
        cam_((-2.6 + 3.2 * u, -9.4 + 1.6 * e, 1.0 - 1.4 * u), (0, .2, 0), MICX, 32, 440)
    elif n == "c10_0":                                           # なべでゆでる
        stage(FACX, CREAM, -.8)
        show(POT, True)
        POT.location = (FACX, 0, .6)
        fire(s, FACX)
        lump(wl=9, wet=1, x=FACX + .15 * math.sin(s * 4), z=1.1 + .15 * math.sin(s * 7), sc_=.62, y=.3)
        LUMP.scale, LUMP.rotation_euler = (.95, .9, .5), (0, .08 * math.sin(s * 5), 0)
        fill(HOTW, 4.0, s, .3)
        HOTW.location, HOTW.scale = (FACX, 0, .7), (1.27, 1.27, .98)
        bubbles(s, FACX - 3, FACX + 3, 1.0, 4.6, 90, .13, 1.3, -.1, 1.8)
        steam(s, FACX, 5.2, 2.6, 5.5, 34, 1.0, 1.5)
        cam_((3.6 - 2.6 * u, -11.5 + 1.0 * e, 7.4 - .8 * u), (0, .5, 2.6), FACX)
    elif n in ("c11_0", "c11_1", "c12_0", "c13_0", "c13_1", "c14_0", "c14_1"):
        stage(FACX, CREAM if n[:3] == "c14" else TEAL, -5.2)
        show(BELT, True)
        show(NOZ, n[:3] == "c14")
        BWL.default_value = 9 if n in ("c12_0", "c13_0") else -9
        BEDO.location, BEDO.scale = ((s * 1.1) % 3 - 1.5 if n[:3] == "c11" else 0, 0, 0), (1, 1, 1)
        if n == "c11_0":
            steam(s, FACX, .8, 3.6, 4, 16, .8, 2)
            cam_((6.5 - 3.0 * u, -8.5 + .6 * e, 7.0 - .8 * u), (0, 1.6, .9), FACX)
        elif n == "c11_1":                                       # 下から蒸気。時計が 5 分
            steam(s, FACX, -1.5, 3.2, 7.5, 46, 1.25, 1.6, .75)
            dial(5 * P("1分から", 1.0, -.1), (FACX, -.6, 5.3), .95 * ease(s / .4) + .01)
            cam_((-3.0 + 3.0 * u, -11.0 + .8 * e, 5.0), (0, .8, 2.6), FACX, 32, 460)
        elif n == "c12_0":                                       # ぬれて光る麺
            steam(s, FACX, 1.2, 2.4, 3.6, 14, .6, 2)
            cam_((-2.4 + 3.6 * u, -4.2 + .3 * e, 4.4 - .7 * u), (.3, 1.6, .9), FACX, 32, 200)
        elif n == "c13_0":                                       # 水がしたたる
            for i in range(60):
                v = (Q[i, 0] + s * .8) % 1
                put(DROP[i], (FACX - 4 + 8 * Q[i, 1], .2 + 4 * Q[i, 2], .55 - 4.5 * v * v), .11 * min(1, v * 9))
            cam_((4.0 - 2.4 * u, -8.2, .4 + .4 * u), (0, 1.4, .1), FACX, 32, 380)
        elif n == "c13_1":                                       # 水のつぶが、麺から上へ抜ける
            for i in range(90):
                q = (s - at["水を"] + .35 - Q[i, 0] * .5) / 1.1
                if q > 0:
                    put(DROP[i], (FACX - 4 + 8 * Q[i, 1], -.1 + 4 * Q[i, 2], 1.2 + 7 * q * q), .15 * max(0, min(1, q * 6, (1 - q) * 4)))
            BWL.default_value = 3 - 4 * P("水を", 1.0)
            cam_((-3.6 + 2.4 * u, -8.6, 4.8 + .8 * u), (0, 1.4, 1.6 + .5 * u), FACX, 32, 400)
        else:
            wind(s)
            glow.location, glow.data.energy = (FACX, -1.0, 4.6), 260
            if n == "c14_0":
                BWL.default_value = 2.4 - 3 * u
                cam_((4.6 - 2.4 * u, -10.5 + .8 * e, 4.8), (0, 1.4, 3.0), FACX)
            else:
                dial(30 * ease((s - .5) / (d - 1.0)), (FACX, -1.6, 3.9), 1.15)
                BEDO.scale = (1, 1, 1 - .12 * u)
                cam_((-2.2 + 2.6 * u, -11.5 + 1.0 * e, 4.8), (0, .8, 2.9), FACX)
    elif n == "c15_0":                                           # 穴の少ない麺。水が表面で止まる
        micset(BLUE, .4)
        micro(0, .35)
        for i in range(90):
            q = (s * .75 + Q[i, 0]) % 1
            x = HW + .12 + 2.6 * (1 - min(1, q * 1.5))
            put(DROP[i], (MICX + (x if i % 2 else -x), -.1 + .8 * Q[i, 3], -6 + 12 * Q[i, 1] - 1.6 * max(0, q - .67)), .17 * min(1, q * 8, (1 - q) * 6))
        cam_((-3.2 + 3.6 * u, -10.4 + 1.0 * e, 1.4 - 1.4 * u), (0, .3, 0), MICX)
    elif n == "c15_1":                                           # 時計が 5 分まで。ゆっくりしか、ぬれない
        stage(FACX, CREAM, -.8)
        show(POT, True)
        POT.location = (FACX, 0, .6)
        fire(s, FACX)
        g = ease((s - .3) / (d - .9))
        lump(wl=1.0 + 7 * g, full=1 - .5 * g, x=FACX, z=.6 + .10 * math.sin(s * 7), y=.3)
        LUMP.scale = (.95, .9, .5)
        fill(HOTW, 4.0, s, .3)
        HOTW.location, HOTW.scale = (FACX, 0, .7), (1.27, 1.27, .98)
        bubbles(s, FACX - 3, FACX + 3, 1.0, 4.6, 70, .13, 1.3, -.1, 1.8)
        steam(s, FACX, 5.2, 2.6, 5.5, 20, .9, 2.5)
        dial(5 * g, (FACX, -.6, 7.4), 1.0)
        cam_((-3.4 + 2.6 * u, -13.0 + .8 * e, 6.4), (0, .5, 3.8), FACX)
    elif n == "c16_0":                                           # 油の表面がゆれる
        frying(s, n=60, size=.09)
        show(MOLD, False)
        show(MLID, False)
        cam_((3.5 - 3.0 * u, -9.5 + 1.0 * e, 12.4 - 1.2 * e), (0, 1.5, 6.8), FRYX, 32, 380)
    elif n == "c16_1":                                           # 型に入った麺が、油へ沈む
        w_ = ease((s - at["蒸した"] + .1) / (at["しずめます"] - at["蒸した"] + .5))
        z = 7.4 * (1 - w_)
        frying(s, n=int(110 * max(0, w_ - .45) / .55), size=.20, mz=z)
        lump(x=FRYX, z=z, loose=1, wl=9)
        cam_((3.4 - 2.6 * u, -15.5 + 2.4 * e, 11.5 - 4.5 * e), (0, .4, 9.4 - 5.0 * ease((s - at["蒸した"]) / (d - at["蒸した"]))), FRYX)
    elif n == "c17_0":                                           # 麺の中の水が、ふるえて、湯気のつぶに変わる
        micset(GOLD, .5)
        t0 = at["いっきに"]
        w_ = ease((s - t0) / .7)
        micro(.55 * w_, .3 * w_)
        drops_in(min(1, s * 3) * (1 + .25 * abs(math.sin(s * 14)) * (s > t0 - .5)), 1 - w_, s * 3)
        for i, (x, z, r_) in enumerate(holes):
            g = ease((s - t0 - Q[i, 2] * .35) / .5)
            put(BUB[i], (MICX + x, -.12, z), r_ * g * (1 + .06 * math.sin(s * 20 + i)))
        cam_((2.6 - 2.4 * u, -9.2 + 2.6 * e, 1.0 - .8 * u), (0, .3, 0), MICX)
    elif n == "c18_0":                                           # 水 1 つぶが、湯気になって大きくふくらむ
        micset(GOLD, .5)
        w_ = P("1,600倍に", 1.1, -.25)
        put(DROP[0], (MICX, -.3, .6), .24 * (1 + .1 * math.sin(s * 9)))
        put(BUB[0], (MICX, .4 + 2.0 * w_, .6), (.24 + 2.56 * w_ + .03 * math.sin(s * 15)) * (w_ > .02))
        for i in range(1, 60):
            a, b_, r_ = Q[i, 0] * 6.28, Q[i, 1] * PI, .3 + 2.4 * w_ * Q[i, 2] ** .4
            put(BUB[i], (MICX + r_ * math.cos(a) * math.sin(b_), .4 + 2 * w_ + r_ * math.sin(a) * math.sin(b_), .6 + r_ * math.cos(b_)), .13 * w_)
        cam_(lerp((-.5, -4.6, 1.2), (.9, -11.0, 1.0), P("1,600倍に", 1.2, -.4)), (0, .3, .1), MICX, 32, 300)
    elif n == "c19_0":                                           # 中でふくらんで、麺が内からおされる
        micset(GOLD, .5)
        q = 1 + .04 * math.sin(s * 26) * u + .10 * u
        micro(.55 + .25 * u, .4, wide=q)
        for i, (x, z, r_) in enumerate(holes):
            put(BUB[i], (MICX + x * q, -.12, z), r_ * (.95 + .25 * u + .10 * math.sin(s * 22 + i)))
        cam_((-1.6 + 2.0 * u, -6.8 + 1.2 * e, -.6 + .6 * u), (0, .3, 0), MICX, 32, 300)
    elif n == "c19_1":                                           # つきやぶって飛び出す
        micset(GOLD, .5)
        micro(.8 + .2 * u, .4 + .4 * u, wide=1.10 - .06 * u)
        jets(s + .6, 1.7, big=2.6, sx=1.08, out_=3.6)
        for i, o in enumerate(PUFF):                             # 両わきへ吹き出す湯気
            v = (Q[i, 0] + s * 1.3) % 1
            put(o, (MICX + (1 if i % 2 else -1) * (HW + .2 + 3.2 * v ** .6), .5, -5.5 + 11 * Q[i, 1] + 1.5 * v), .35 + 1.0 * v)
            o.color = (1, 1, 1, min(1, v * 6, (1 - v) * 1.8))
        sh = .05 * math.sin(s * 60) * math.exp(-s * 2)
        cam_((3.4 - 3.8 * u + sh, -8.6 - 2.2 * e, .8 - 1.2 * u + sh), (.4 * (1 - u), .3, .3), MICX)
    elif n == "c20_0":                                           # 引いて、油の槽の泡
        frying(s + 3, n=150, size=.22)
        lump(x=FRYX, loose=.35)
        cam_(lerp((-1.6, -7.5, 6.4), (2.4, -14.0, 7.6), e), lerp((0, .4, 5.8), (0, .4, 4.2), e), FRYX)
    elif n == "c21_0":                                           # 泡が減っていく。時計 2 分
        frying(s + 5, n=int(140 * (1 - .85 * u)), size=.2)
        lump(x=FRYX, loose=.3 * (1 - u))
        dial(2 * ease(s), (FRYX, -.8, 10.0), .9)
        cam_((-3.4 + 2.2 * u, -14.4 + .8 * e, 7.2), (0, .3, 4.8), FRYX)
    elif n == "c21_1":                                           # 湯気が消え、穴がのこる
        micset(GOLD, .4 * (1 - .6 * u))
        micro(1, .8 + .2 * u)
        jets(s + 2, 1.3, n=int(105 * max(0, 1 - s / 1.3)))
        cam_(lerp((-2.4, -10.4, 1.4), (.6, -6.4, .4), e), (0, .3, .1), MICX)
    elif n == "c22_0":                                           # 穴だらけの麺が、おされて、もどる
        micset(TEAL, .3)
        micro(1, 1, wide=1 - .16 * max(0, math.sin((s - .2) * 6.2)) ** 2, rot=-.5 + .75 * e)
        cam_((3.2 - 2.0 * u, -11.0 + 1.2 * e, 1.2), (0, .3, 0), MICX)
    elif n == "c23_0":                                           # カップへ注ぐ
        cupset()
        z = .3 + 5.8 * ease(u * 1.05)
        lump(wl=z)
        fill(HOTW, z, s)
        stream(s, max(.4, z - .3))
        steam(s, 0, 6.8, 2.2, 5, int(26 * u), .9)
        cam_((-4.6 + 3.0 * u, -10.8 - 1.0 * e, 9.8 - 3.0 * e), (0, .5, 5.0 - 1.8 * e))
    elif n == "c24_0":                                           # 穴を通って、奥まで水が入る
        micset(BLUE, .5)
        micro(1, 1, wet=ease((s - .2) / (d - .3)), stag=0)
        inflow(s, 1.0)
        cam_(lerp((-4.6, -7.4, 1.6), (1.2, -8.4, -.4), e), lerp((-1.4, .3, .4), (.2, .3, 0), e), MICX)
    elif n == "c25_0":                                           # 水を吸って太くなる
        micset(BLUE, .5)
        micro(1 - .30 * u, 1, wet=1, wide=1 + .14 * u, wetc=.5 * u, stag=0)
        inflow(s, .7, 1 + .14 * u, 60)
        cam_((1.8 - 2.6 * u, -7.8 - 1.4 * e, -.6 + 1.2 * u), (0, .3, 0), MICX)
    elif n == "c25_1":                                           # ふっくら
        micset(CREAM, .5)
        w_ = ease(s / 1.1)
        micro(.70 * (1 - w_) + .12, 1, wet=1 - .8 * w_ if w_ < .4 else None, wide=1.14 + .18 * w_, wetc=.5 + .5 * w_, stag=0)
        steam(s, MICX, -4, 3, 10, 20, .9, -1.4)
        cam_((-1.0 + 2.2 * u, -10.8 - .8 * e, .8), (0, .3, 0), MICX)
    elif n == "c26_0":                                           # かたまりが、カップから上がる
        cupset()
        lump(z=5.2 * P("もう", 1.4, -.1))
        cam_(lerp((3.0, -12.4, 5.6), (-2.2, -15.0, 8.6), e), lerp((0, .3, 3.2), (0, .3, 4.6), e))
    elif n == "c27_0":                                           # 袋めん(うすい)を積むと、カップのかたまりの厚みに近づく
        stage(0, TEAL, -.32)
        show(TRAY, True)
        TRAY.location = (0, 0, -.16)
        lump(x=1.6, z=-.87, sc_=.52)
        for i, o in enumerate(BAGS):
            w_ = 1 if i == 0 else P("2倍から", .5, .45 * (i - 1))
            show(o, w_ > 0)
            o.location, o.scale = (-1.6, 0, -.30 + .97 * i + 5 * (1 - w_)), (.52, .52, .195)
        cam_((-2.0 + 3.4 * u, -10.8 + .8 * e, 4.0), (0, .3, .5))
    elif n == "c28_0":                                           # ぎっしり詰めて揚げる
        frying(s + 2, n=130, size=.17)
        lump(x=FRYX, z=2.0 * (1 - ease(s / .5)), full=1)
        cam_((3.6 - 1.6 * u, -13.2, 8.0), (0, .3, 4.0), FRYX)
    elif n == "c28_1":                                           # 中に水がのこる
        w_ = P("中に", .5)
        frying(s + 3, n=70, size=.17)
        lump(x=FRYX, full=1, core=w_)
        for i in range(26):
            a, r_ = Q[i, 0] * 6.28, 1.2 * math.sqrt(Q[i, 1])
            put(DROP[i], (FRYX + r_ * math.cos(a) + .04 * math.sin(s * 8 + i), -.15, 4.2 + r_ * math.sin(a)), .15 * w_)
        cam_(lerp((2.0, -13.0, 7.0), (-.6, -9.2, 4.6), e), lerp((0, .3, 4.0), (0, .3, 3.6), e), FRYX)
    elif n == "c29_0":                                           # お湯に入れても、まん中がもどらない。6 分
        cupset()
        g = ease((s - .3) / (d - .9))
        lump(wl=9, full=1 - .3 * g, wet=.3 * g, core=1 - .45 * g)
        fill(SOUP, 7.0, s)
        dial(6 * g, (0, -.9, 9.6), .9)
        steam(s, 0, 7.2, 2.2, 4.5, 20, .8)
        cam_((-3.4 + 2.6 * u, -14.4 + .8 * e, 7.0), (0, .3, 4.6))
    elif n == "c30_0":                                           # 型に、すきまをのこして麺を入れ、ふたをする
        stage(FRYX, TEAL, -1.5)
        show(MOLD, True)
        show(MLID, True)
        MOLD.location = (FRYX, 0, 0)
        lump(x=FRYX, z=6 * (1 - ease((s - .1) / (at["すきまを"] + .1))), loose=1, wl=9)
        MLID.location = (FRYX, 0, Z1 + .1 + 6 * (1 - P("のこして")))
        cam_((3.8 - 2.6 * u, -12.8 + .6 * e, 7.6 - 1.2 * u), (0, .4, 4.0), FRYX)
    elif n == "c31_0":                                           # 浮いて、ふたにおしつけられる
        frying(s, n=130, size=.17)
        w_ = ease((s - at["ういて"] + .2) / (at["おしつけられます"] - at["ういて"] + .3))
        lump(x=FRYX, loose=1 - w_, z=-.12 * math.sin(s * 9) * (1 - w_))
        cam_((-3.6 + 2.8 * u, -12.6 + 1.2 * e, 4.2 + 1.8 * u), (0, .4, 4.0 + .3 * e), FRYX)
    elif n == "c32_0":                                           # 型が外れる。上へ寄り、下へ寄る
        stage(FRYX, TEAL, -1.5)
        lump(x=FRYX, z=.4 * math.sin(min(1, s) * PI))
        show(MOLD, s < .5)
        MOLD.location = (FRYX, 0, -9 * ease(s / .5))
        b_ = P("下は", .5, -.15)
        cam_(lerp((2.0, -7.6, 7.2), (-1.8, -6.8, 2.8), b_), lerp((.2, .3, 5.4), (0, .3, 2.6), b_), FRYX, 32, 340)
    elif n == "c33_0":                                           # かたまりが、カップの中へはまる
        cupset()
        lump(z=6.5 * (1 - ease(s / (at["はめます"] + .1))))
        cam_(lerp((3.6, -13.6, 10.0), (.4, -12.4, 4.4), e), lerp((0, .3, 5.4), (0, .3, 3.0), e))
    elif n == "c34_0":                                           # 麺のあいだをぬけて、底にたまる
        cupset()
        z = .28 + 1.5 * P("底の", 1.4, -.5)
        lump(wl=min(z, 1.7) if s > at["底の"] else -9)
        fill(HOTW, z, s)
        stream(s, 6.7)
        for i in range(90):                                      # すきまを落ちるつぶ
            v = (Q[i, 0] + s) % 1
            put(DROP[i], (4.4 * (Q[i, 1] - .5) * (.55 + .45 * v) + .15 * math.sin(v * 17 + i), -.06 + .2 * Q[i, 2], 6.9 - (6.9 - z) * v ** 1.3), .115 * min(1, v * 8, (1 - v) * 12))
        b_ = P("底の", .9, -.4)
        cam_(lerp((2.6, -10.4, 7.8), (-1.6, -7.6, 2.2), b_), lerp((0, .4, 5.0), (0, .4, 1.1), b_))
    elif n == "c35_0":                                           # 下から包んで、ほぐれる
        cupset()
        z = 1.8 + 4.9 * ease(u * 1.1)
        lump(wl=z, loosen=P("ほぐします", .9, -.35))
        fill(HOTW, z, s)
        steam(s, 0, 7.0, 2.2, 4.5, 20, .8)
        bubbles(s, -2.2, 2.2, .4, z, 60, .09, .9, -.12, .3)
        cam_((-2.6 + 3.4 * u, -10.4 - 1.6 * e, 3.0 + 1.8 * u), (0, .4, 2.0 + 1.0 * e))
    elif n == "c36_0":                                           # 上の密な所に寄る
        cupset()
        lump(wl=9, loosen=.35)
        fill(SOUP, 6.9, s)
        lid((0, 0, 7.15 + 3.6 * (1 - P("ふたの", .45, -.3))))      # 本物のふたと同じ役目
        LIDP.scale = (.9, .9, 1)
        steam(s, 0, 7.2, 2.0, 3.6, 8, .5)
        cam_((3.0 - 2.4 * u, -7.8 - .8 * e, 8.6 - .8 * u), (0, .4, 5.0), 0, 32, 340)
    elif n == "c36_1":                                           # 下の熱が上がって、上の麺で止まる
        cupset()
        lump(wl=9, loosen=.4, hot=ease(s / .6) * (.85 + .15 * math.sin(s * 7)))
        fill(SOUP, 6.9, s)
        glow.location, glow.data.energy = (0, -2.2, 1.2), 350 * ease(s / .5)
        for i, o in enumerate(WIND):
            v = (Q[i, 0] + s * .7) % 1
            o.hide_render = False
            o.location = (-2.0 + 4.0 * i / 11, -.35, .8 + 4.0 * math.sin(v * PI / 2))
            o.rotation_euler, o.scale = (0, PI / 2, 0), (.42 * min(1, v * 5, (1 - v) * 3) + .01,) * 3
        cam_((-2.2 + 2.6 * u, -10.6 + .4 * e, 3.8), (0, .4, 2.6))
    elif n == "c37_0":                                           # そろってもどる
        cupset()
        w_ = ease((s - .2) / 1.7)
        lump(wl=9, loosen=.4 * (1 - w_), wet=w_, hot=.5 * (1 - w_))
        fill(SOUP, 6.95, s)
        toppings(6.98, s)
        steam(s, 0, 7.4, 2.2, 5, 26, .9)
        cam_((3.4 - 2.8 * u, -12.4 + .4 * e, 6.6 - .8 * u), (0, .3, 3.2))
    elif n == "c38_0":                                           # ふたをしたカップと、時計 3 分
        cupset(True)
        lid((0, 0, HC + .1 + .05 * abs(math.sin(s * 9))))
        dial(3 * P("なぜ", 1.2, -.1), (0, -3.5, 4.4), 1.15)
        steam(s, 0, HC, 2.6, 3.5, 12, .5, -1.5)
        cam_((-3.2 + 2.6 * u, -14.2 + .8 * e, 6.8), (0, 0, 3.4))
    elif n in ("c39_0", "c39_1"):                                # 太い麺が細くなる → ふやけて、のびる
        cupset(True)
        fill(SOUP, 6.7, s)
        lump(wl=9, wet=1)
        steam(s, 0, 7.4, 2.4, 5, 16, .8, 1.6)
        if n == "c39_0":
            lift(s, 12.6, 6.2, 1 - .55 * P("細くすれば", .6, -.2))
            cam_((2.6 - 1.8 * u, -10.8 + 1.2 * e, 11.2), (0, .4, 9.2))
        else:
            w_ = P("のびやすく", 1.4, -.8)
            lift(s * .6, 12.9 - .5 * w_, 6.1 + 1.6 * w_, .45 + .95 * w_)
            cam_((-2.8 + 2.0 * u, -11.8 + .6 * e, 11.4 - .8 * u), (0, .4, 9.2 - .4 * u))
    elif n == "c40_0":                                           # ちょうどよい麺が、勢いよく上がる
        cupset(True)
        fill(SOUP, 6.7, s)
        lump(wl=9, wet=1)
        toppings(6.8, s)
        h = 1.2 + 5.2 * ease((s - .3) / 1.8)
        lift(s, 6.9 + h, h + .9)
        steam(s, 0, 7.4, 2.6, 7, 40, 1.1, 1.6)
        glow.location, glow.data.energy, glow.data.color = (-4, 3, 11), 900, (1, .75, .45)
        cam_(lerp((4.4, -10.6, 9.6), (-1.4, -13.6, 12.0), e), lerp((0, .4, 7.4), (0, .4, 8.4), e))
    elif n == "c41_0":                                           # 先に火を通す: 蒸気の中の、つぶ
        micset(CREAM, .4)
        starches(ease(u * 1.2), s)
        steam(s, MICX, -6, 3.5, 12, 34, 1.1, -1.4, .8)
        cam_((3.0 - 3.6 * u, -10.2 + 1.2 * e, 1.0), (0, .2, 0), MICX, 32, 440)
    elif n == "c41_1":                                           # 油で穴だらけ
        micset(GOLD, .5)
        micro(.15 + .85 * ease(u * 1.2), u, stag=.9)
        jets(s + 1, 1.8, big=1.3)
        cam_((-3.0 + 3.4 * u, -9.6 + .8 * e, -.8 + 1.0 * u), (0, .3, 0), MICX)
    elif n == "c41_2":                                           # 通り道に水 → カップ全体がもどる
        t0 = at["あるから"] - .1
        if s < t0:
            w_ = s / t0
            micset(BLUE, .5)
            micro(1, 1, wet=ease(w_ * 1.05), wide=1 + .10 * w_, stag=0)
            inflow(s, 1.1, 1 + .10 * w_)
            cam_((2.4 - 2.8 * w_, -7.2 - .8 * w_, .8), (0, .3, .2), MICX)
        else:
            w_ = ease((s - t0) / 1.2)
            cupset()
            lump(wl=9, loosen=1 - w_, wet=w_)
            fill(SOUP, 6.95, s)
            toppings(6.98, s)
            steam(s, 0, 7.4, 2.2, 5, 30, 1.0)
            cam_(lerp((-1.2, -9.0, 4.4), (1.6, -13.2, 6.6), (s - t0) / (d - t0)), (0, .3, 3.2))
    elif n == "c42_0":                                           # ふたを閉じる
        cupset(True)
        w_ = P("ふたを", .7)
        lid((0, 0, HC + .1 + 3.4 * (1 - w_)), -.5 * (1 - w_))
        fill(SOUP, 6.9, s)
        lump(wl=9, loosen=.3)
        steam(s, 0, 7.4, 2.6, 5, int(34 * (1 - .7 * w_)), .9, 1.0 - 2.0 * w_)
        cam_(lerp((-4.0, -11.5, 12.6), (1.8, -14.4, 7.6), e), lerp((0, 0, 6.8), (0, 0, 3.8), e))
    elif n == "c42_1":                                           # また切り口。中でほぐれていく
        cupset(True)
        lid((0, 0, HC + .1))
        w_ = ease(s / .7)
        CUPF.location, CUPF.rotation_euler = (7.5 * w_, -2.2 * w_, 0), (0, 0, .5 * w_)
        show(CUPF, w_ < .99)
        lump(wl=9, loosen=.3 + .7 * u)
        fill(SOUP, 6.9, s)
        bubbles(s, -2.2, 2.2, .4, 6.8, 50, .07, .5, -.12, .3)
        cam_(lerp((1.8, -14.4, 7.0), (.3, -9.6, 5.0), e), lerp((0, 0, 3.6), (0, .3, 4.0), e))
    elif n == "c42_2":                                           # 小さな穴に、お湯が流れこむ
        micset(BLUE, .5)
        micro(1, 1, wet=ease(.15 + .9 * u), wide=1 + .08 * u, stag=0)
        inflow(s, .9, 1 + .08 * u)
        cam_(lerp((3.6, -8.4, -1.4), (-.8, -5.2, .8), e), lerp((.8, .3, -.4), (-.2, .3, .3), e), MICX, 32, 400)
    else:
        raise SystemExit(f"場面が無い {n}")
