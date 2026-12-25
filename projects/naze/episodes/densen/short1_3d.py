"""電線の鳥のショートの場面。町の電柱(線は x 向き)・鉄塔(線は y 向き)・模型の台(水の高さ、電線の中身)の 3 か所を出し入れする。"""
PI = math.pi
KEYS = []
for _i, _x in enumerate(SHOTS):
    KEYS.append((_x["line"], sum(q["line"] == _x["line"] for q in SHOTS[:_i])))
_kids = {}


def show(o, on):                                                 # 子の一覧を覚えておく(毎回さがすと重い)
    if o.name not in _kids:
        _kids[o.name] = [o] + list(o.children_recursive)
    for q in _kids[o.name]:
        q.hide_render = not on


# ---- 質感 ----
conc = pbr("concrete_wall_008", .35, (.92, .92, .90), .4)
copper, alu, steel = flat("cu", (.85, .36, .16), .28, 1.0), flat("alu", (.74, .77, .80), .30, 1.0), flat("steel", (.45, .48, .51), .4, .9)
galv, blackm = flat("galv", (.56, .60, .63), .5, .7), flat("blk", (.012, .012, .014), .42)
white = flat("porc", (.90, .90, .87), .12)
water = flat("water", (.02, .22, .52), .08)
yel, red, blu = flat("yel", (1, .60, .02), .4, 0, .9), flat("redl", (1, .10, .03), .4, 0, .9), flat("blul", (.03, .35, 1), .4, 0, .9)
spark, arcm = flat("spark", (1, .62, .10), .4, 0, 7), flat("arc", (.30, .55, 1), .4, 0, 9)
wood = flat("wood", (.30, .17, .08), .75)


def alpha(name, col, a, emit=0.0):
    m = flat(name, col, .15, 0, emit)
    m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = a
    m.surface_render_method = "BLENDED"
    return m


glassm, airm = alpha("glass", (.80, .92, 1), .13), alpha("air", (.25, .65, 1), .16, .6)
ONE = []                                                         # 1 つずつ出し入れする物(毎コマ隠してから始める)


def reg(o):
    ONE.append(o)
    return o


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


def lathe(prof, n=40):
    v = [(r * math.cos(2 * PI * k / n), r * math.sin(2 * PI * k / n), z) for r, z in prof for k in range(n)]
    f = [(j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k) for j in range(len(prof) - 1) for k in range(n)]
    return v, f


def tube(name, pts, r, mat, res=3):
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


def ball(r, mat, sub=3, parent=None, loc=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=(0, 0, 0))
    o = bpy.context.object
    bpy.ops.object.shade_smooth()
    o.data.materials.append(mat)
    o.parent, o.location, o.scale = parent, loc, scale
    return o


def span(o, p, q, r):
    """長さ 1・太さ 1 の筒を、p から q へわたす。"""
    p, q = Vector(p), Vector(q)
    o.location, o.scale = (p + q) / 2, (r, r, max(.001, (q - p).length))
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = (q - p).to_track_quat("Z", "Y")
    show(o, True)


# ---- 地面と遠くの山 ----
def land(i, j):
    x, y = -170 + 340 * i / 169, -45 + 345 * (j / 169) ** 1.3
    h = max(0, y - 125) / 60
    return (x, y, .10 * fb(x, y, 3, .12) + h * (6 + 15 * fb(x, y, 9, .010, 5)) * min(1, h))


_v, _f = grid(170, 170, land)
LAND = mesh("land", _v, _f, pbr("aerial_grass_rock", .10, (.55, .80, .42), .6))

_hz = bpy.data.materials.new("haze2")                            # 手前にも、base と同じうすいかすみ
_hz.use_nodes = True
_n = _hz.node_tree
_n.nodes.remove(_n.nodes["Principled BSDF"])
_vs = _n.nodes.new("ShaderNodeVolumePrincipled")
_vs.inputs["Density"].default_value, _vs.inputs["Color"].default_value = .0022, (.75, .85, 1, 1)
_n.links.new(_vs.outputs[0], _n.nodes["Material Output"].inputs["Volume"])
box((0, -20, 25), (400, 59.9, 70), _hz, 0)
SKY = sc.world.node_tree.nodes["Background"].inputs[1]

# ---- 町 ----
TOWN = empty("town")
road = flat("road", (.10, .10, .11), .85)
for o in (box((0, 4.6, .06), (340, 5.2, .1), road, 0), box((0, 1.3, .10), (340, 1.4, .2), conc, .03)):
    o.parent = TOWN
prisms("dash", [((x, 4.6, .13), (x + 3, 4.6, .13), .07) for x in range(-90, 90, 7)], white).parent = TOWN
WX, WY, WZ = (-39, -13, 13, 39), (-1.05, 0, 1.05), 11.2           # 電柱の x・線の y・線の高さ


def wz(x, z=WZ, sag=.55):
    t = ((x + 13) / 26) % 1
    return z - sag * 4 * t * (1 - t)


bell = [(.03, .30), (.07, .29), (.10, .22), (.17, .20), (.19, .14), (.10, .13), (.12, .04), (.16, 0), (.09, -.04), (.05, -.05)]
_pin = mesh("pin", *lathe(bell, 24), white)
_pin.hide_render = True
for x in WX:
    cyl((x, .24, 6.2), .19, 12.4, conc, 24, .14).parent = TOWN
    prisms("arms", [((x, -1.45, 10.86), (x, 1.45, 10.86), .06), ((x, -1.0, 10.8), (x, .15, 10.1), .03), ((x, 1.0, 10.8), (x, .3, 10.1), .03), ((x, -.9, 8.5), (x, .9, 8.5), .05), ((x, .24, 12.0), (x, .24, 12.7), .03)], galv).parent = TOWN
    for y in WY:
        copy(_pin, (x, y, 10.93), TOWN)
    if x in (-13, 39):                                           # 変圧器(6,600V を 100V・200V に下げる)
        for o in (cyl((x + .5, -.35, 9.4), .34, 1.0, galv, 32), cyl((x + .5, -.35, 9.93), .37, .08, galv, 32)):
            o.parent = TOWN
        for d in (-.14, .14):
            copy(_pin, (x + .5 + d, -.35, 10.0), TOWN).scale = (.6, .6, .8)
_xs = np.linspace(-39, 39, 157)
WIRES = [tube("w", [(x, y, wz(x)) for x in _xs], .034, blackm) for y in WY]
for o in WIRES:
    o.parent = TOWN
for y, z in ((-.7, 8.62), (.7, 8.62), (0, 8.62), (.24, 12.7)):
    tube("lw", [(x, y, wz(x, z, .6)) for x in _xs], .022, blackm, 2).parent = TOWN
_hc = [flat("h" + str(k), c, .8) for k, c in enumerate(((.78, .72, .62), (.62, .50, .40), (.80, .80, .78), (.45, .55, .60), (.70, .58, .46)))]
_rc = [flat("r" + str(k), c, .6) for k, c in enumerate(((.10, .13, .20), (.32, .10, .07), (.12, .12, .13), (.20, .14, .10)))]
winm = flat("win", (.12, .20, .28), .06, .5)
rg = random.Random(3)
for k in range(26):
    row = k // 13
    x, y, w_, d_, h_ = -62 + 10.2 * (k % 13) + rg.uniform(-1, 1), 13 + 13 * row, rg.uniform(6, 7.6), 7, rg.uniform(4.6, 5.6)
    box((x, y, h_ / 2), (w_, d_, h_), _hc[(k * 3 + row) % 5], .04).parent = TOWN
    r_ = 1.9
    X, Y = w_ / 2 + .4, d_ / 2 + .5
    mesh("roof", [(x - X, y - Y, h_ - .1), (x + X, y - Y, h_ - .1), (x + X, y + Y, h_ - .1), (x - X, y + Y, h_ - .1), (x - X, y, h_ + r_), (x + X, y, h_ + r_)],
         [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5), (3, 2, 1, 0)], _rc[(k * 7 + row) % 4], False).parent = TOWN
    for wx in (-w_ * .28, w_ * .28):
        for z in (1.5, 3.7):
            box((x + wx, y - d_ / 2 - .02, z), (1.3, .08, 1.0), winm, .02).parent = TOWN
leaf = pbr("aerial_grass_rock", .5, (.35, .62, .22), 1.0)
for k in range(22):
    x, y = -60 + 5.9 * k + rg.uniform(-1.5, 1.5), 9.0 if k % 2 else 20
    cyl((x, y, 1), .13, 2, wood, 10).parent = TOWN
    for q in range(3):
        o = ball(rg.uniform(.8, 1.2), leaf, 3, TOWN, (x + rg.uniform(-.5, .5), y + rg.uniform(-.4, .4), 2.4 + .6 * q))
        for p in o.data.vertices:
            p.co *= 1 + .35 * noise.noise(p.co * 2.5 + Vector((k * 3, q, 0)))

# ---- 鉄塔 ----
TOWER = empty("tower")


def leg(z):
    return 3.3 - 2.5 * min(1, z / 20) if z < 20 else .8 - .5 * (z - 20) / 12


ARMZ, ARML = (17.5, 22.5, 27.5), 5.6
segs = []
lv = [0, 4.2, 7.8, 10.8, 13.4, 15.6, 17.5, 19.2, 20.9, 22.5, 24.2, 25.9, 27.5, 29.6, 32]
for a, b in zip(lv, lv[1:]):
    A, B = leg(a), leg(b)
    P, Q = [(A, A, a), (-A, A, a), (-A, -A, a), (A, -A, a)], [(B, B, b), (-B, B, b), (-B, -B, b), (B, -B, b)]
    w_ = .11 if a < 14 else .08
    for k in range(4):
        n = (k + 1) % 4
        segs += [(P[k], Q[k], w_), (P[k], Q[n], w_ * .55), (P[n], Q[k], w_ * .55), (Q[k], Q[n], w_ * .55)]
for z in ARMZ:
    L_ = leg(z)
    for sd in (-1, 1):
        tip = (sd * ARML, 0, z + .1)
        for y in (-L_, L_):
            segs += [((sd * L_, y, z), tip, .07), ((sd * L_, y, z + 1.5), tip, .06)]
            for u_ in (.25, .5, .75):
                segs.append((lerp((sd * L_, y, z), tip, u_), lerp((sd * L_, y, z + 1.5), tip, max(0, u_ - .2)), .035))
        segs.append(((sd * L_ * .8 + sd * ARML * .2, -L_ * .8, z), (sd * L_ * .8 + sd * ARML * .2, L_ * .8, z), .04))
TW = prisms("tw", segs, galv)
TW.parent = TOWER
disc = [(.02, .17), (.06, .17), (.07, .11), (.12, .09), (.21, .03), (.215, .01), (.17, .015), (.155, -.01), (.12, .015), (.10, -.01), (.06, .01), (.03, 0), (.03, -.06), (.02, -.06)]
_disc = mesh("disc", *lathe(disc, 36), white)
_disc.hide_render = True
ND, DZ = 9, .185
STR = []                                                         # 手前の鉄塔の、右下の腕のがいし(組み立てて見せる)


def CZ(z):                                                       # 腕の高さ → 線の高さ
    return z - .25 - ND * DZ


for ty in (0, 52, 104):
    if ty:
        copy(TW, (0, ty, 0), TOWER)
    for z in ARMZ:
        for sd in (-1, 1):
            for k in range(ND):
                c = copy(_disc, (sd * ARML, ty, z - .22 - DZ * k), TOWER)
                if not ty and z == ARMZ[0] and sd == 1:
                    STR.append(c)
_ys = np.concatenate([np.linspace(-26, 26, 80), np.linspace(27, 130, 90)])


def sg(y):
    t = (y / 52) % 1
    return 1.7 * 4 * t * (1 - t)


for z in ARMZ:
    for sd in (-1, 1):
        tube("tw", [(sd * ARML, y, CZ(z) - sg(y)) for y in _ys], .055, alu, 3).parent = TOWER
PX, PZ = ARML, CZ(ARMZ[0])                                       # よく見せる線(右下)


def strands(r, ln, mat, turns, layers=((0, 1), (1, 6)), fz=None):
    """より線。+x へ長さ ln、外側の半径 r。fz(x) で高さを曲げる。"""
    d = r / (2 * len(layers) - 1)
    P = []
    for L_, c in layers:
        for k in range(c):
            w_ = []
            for i in range(161):
                a = 2 * PI * (k / c + turns * i / 160 * (1 if L_ % 2 else -1))
                w_.append((ln * i / 160, 2 * d * L_ * math.cos(a), 2 * d * L_ * math.sin(a) + (fz(ln * i / 160) if fz else 0)))
            P.append(w_)
    return tube("str", P, d * 1.02, mat, 4)


BARE = strands(.085, 6, alu, 9, fz=lambda x: PZ - sg(x - 3))     # 手前の線の、より合わせが見える所
BARE.rotation_euler, BARE.location, BARE.parent = (0, 0, PI / 2), (PX, -3, 0), TOWER

# 止まれないしかけ(とがった棒の列)と、止まり木
SPIKE = [cyl((0, 0, 0), .05, 1.0, yel, 10, .008) for k in range(10)]
PERCH = empty("perch")
cyl((0, 0, 6.5), .22, 13, wood, 24, .17, PERCH)
cyl((0, 0, 13.0), .11, 2.6, wood, 20, None, PERCH).rotation_euler = (0, PI / 2, 0)


# ---- 鳥 ----
def wing(ln, ch, mat, tipm, n):
    """+y へのびる羽。原点が付け根。羽根を n 枚重ねる。"""
    v, f, mi = [], [], []
    for k in range(n):
        t0 = k / n
        y0, y1 = ln * t0 * .92, ln * (t0 * .92 + .30 * (1 - .35 * t0))
        c_ = ch * (1 - .38 * t0 ** 1.6)
        ang = .62 * t0 ** 2
        b0 = len(v)
        for a, b in ((.16, 0), (.16, 1), (-.35, 1.0), (-.92, .86), (-1.0, .45), (-.92, .08)):
            X_, Y_ = a * c_, (b - .15) * (y1 - y0)
            v.append((X_ * math.cos(ang) + Y_ * math.sin(ang) * .2, y0 + Y_ * math.cos(ang) - X_ * math.sin(ang) * .9, .012 * k + .10 * ch * (1 - abs(a))))
        f.append([b0 + q for q in range(6)])
        mi.append(k >= n * .55)
    o = mesh("wing", v, f, mat, False)
    o.data.materials.append(tipm)
    for p, q in zip(o.data.polygons, mi):
        p.material_index = int(q)
    m_ = o.modifiers.new("s", "SOLIDIFY")
    m_.thickness, m_.offset = .02 * ln, 0
    tube("we", [(ch * .12, ln * u_ - .02, .06 * ch) for u_ in (0, .2, .4, .6, .8)], .055 * ch + .02 * ln, mat, 3).parent = o
    return o


def critter(back, belly, cap, beakc, legc, eagle=False):
    R_ = empty("bird")
    B = empty("bb", R_)
    q = ball(.33, back, 5, B, (0, 0, .47), (1.6, .82, .85) if eagle else (1.22, .95, .92))
    q.data.materials.append(belly)
    for p in q.data.polygons:
        p.material_index = 0 if eagle else int(p.center.z < -.03 + .30 * p.center.x + .012 * math.sin(p.center.y * 60))
    H_ = empty("bh", B, (.52, 0, .72) if eagle else (.27, 0, .80))
    hr, g_ = (.17, .62) if eagle else (.265, 1)
    h = ball(hr, cap, 5, H_)
    if not eagle:
        h.data.materials.append(belly)
        for p in h.data.polygons:
            p.material_index = int(p.center.z < .02 and p.center.x > -.08)
    for sd in (-1, 1):
        ball(.046 * g_, blackm, 3, H_, (.178 * g_, sd * .158 * g_, .045 * g_))
        ball(.017 * g_, white, 2, H_, (.210 * g_, sd * .172 * g_, .066 * g_))
        if not eagle:
            ball(.05, flat("cheek", (.90, .42, .30), .8), 2, H_, (.165, sd * .185, -.055), (.6, .5, .7))
    b = cyl((0, 0, 0), .068 if eagle else .050, .26 if eagle else .14, beakc, 20, .006, H_)
    b.location, b.rotation_euler = (hr + .05, 0, -.01), (0, PI / 2 + .12, 0)
    t = box((0, 0, 0), (.5, .40, .05) if eagle else (.52, .17, .045), white if eagle else back, .02)
    t.parent, t.location, t.rotation_euler = B, (-.72 if eagle else -.60, 0, .42), (0, -.18, 0)
    FO, SP, F_ = [], [], []
    for sd in (-1, 1):
        w1 = ball(.30, back, 4, B, (-.10, sd * .275, .50), (1.7, .30, .8) if eagle else (1.35, .26, .70))
        w1.rotation_euler = (0, -.20, sd * .05)
        w2 = ball(.24, back if eagle else blackm, 3, B, (-.30, sd * .295, .43), (1.35, .18, .36))
        w2.rotation_euler = (0, -.22, sd * .10)
        FO += [w1, w2]
        if not eagle:
            FO.append(ball(.10, belly, 2, B, (.02, sd * .345, .50), (.35, .25, 1.5)))
        s_ = wing(1.9, .62, back, cap, 8) if eagle else wing(.95, .46, back, blackm, 6)
        s_.parent = empty("sh", B, (.06, sd * .22, .58))
        s_.parent.scale = (1, sd, 1)
        SP.append(s_)
        a = empty("ft", R_, (.03, sd * .11, 0))
        cyl((0, 0, .11), .022, .24, legc, 10, None, a)
        for d in (-.10, 0, .10):
            c = cyl((0, 0, 0), .017, .15, legc, 8, None, a)
            c.location, c.rotation_euler = (.055, d * .55, .012), (0, PI / 2 + .25, d * 4)
        F_.append(a)
    return dict(root=R_, body=B, head=H_, fold=FO, spread=SP, feet=F_)


SPA = critter(flat("bk", (.33, .17, .08), .85), flat("bl", (.88, .83, .74), .9), flat("cp", (.42, .18, .07), .85), flat("bkk", (.10, .09, .08), .4), flat("lg", (.72, .36, .20), .6))
EAG = critter(flat("ebk", (.17, .10, .055), .85), flat("ebl", (.24, .15, .08), .9), flat("ecp", (.42, .31, .18), .85), flat("ebkk", (.95, .62, .05), .35), flat("elg", (.92, .62, .08), .5), True)


def bird(b, loc, yaw, sc_=.55, fly=0.0, s=0.0, head=(0, 0), hop=0.0, lean=0.0, step=(0, 0), flapv=17.0):
    """fly=0 止まる 1 飛ぶ。head=(左右, かしげ)。step=(右足, 左足)の上げ。"""
    show(b["root"], True)
    b["root"].location, b["root"].rotation_euler, b["root"].scale = Vector(loc) + Vector((0, 0, hop)), (0, 0, yaw), (sc_,) * 3
    up = fly > .35
    b["body"].location, b["body"].rotation_euler = (0, 0, .010 * math.sin(s * 9)), (lean, .05 if up else -.10, 0)
    b["head"].rotation_euler = (head[1], 0, head[0])
    for o in b["fold"]:
        show(o, not up)
    for o in b["spread"]:
        show(o, up)
        o.rotation_euler = ((.55 * math.sin(s * flapv) if flapv > 4 else .10 + .05 * math.sin(s * 3)) + .12, -.55, 0)
    for o, q in zip(b["feet"], step):
        o.location.z, o.rotation_euler = .10 * q + (.12 if up else 0), (0, .9 if up else 0, 0)


# ---- 模型の台(町や鉄塔からはなれた所) ----
SY = -420.0
STU = empty("studio")


def stage_(i, j):
    x, t = -60 + 120 * i / 11, j / 59
    if t < .45:
        return (x, SY - 30 + 40 * t / .45, 0)
    if t < .7:
        a = (t - .45) / .25 * PI / 2
        return (x, SY + 10 + 8 * math.sin(a), 8 - 8 * math.cos(a))
    return (x, SY + 18, 8 + 85 * (t - .7) / .3)


_v, _f = grid(12, 60, stage_)
mesh("bg", _v, _f, flat("bgm", (.62, .54, .42), .9)).parent = STU
BARS = {m_.name: [reg(cyl((0, 0, 0), 1, 1, m_, 24)) for _ in range(6)] for m_ in (yel, red, blu, water, steel, airm)}
CONE = [reg(cyl((0, 0, 0), 1, 2, yel, 24, .01)) for _ in range(8)]
_used = {}


def bar(m_, p, q, r):
    k = _used.get(m_.name, 0)
    _used[m_.name] = k + 1
    span(BARS[m_.name][k], p, q, r)


def arrow2(p, q, r=.07):
    """両はしが矢じりの、長さを示す棒。"""
    p, q = Vector(p), Vector(q)
    if (q - p).length < r * 7:
        return
    a = (q - p).normalized()
    bar(yel, p + a * r * 3, q - a * r * 3, r)
    for e, d in ((p, -a), (q, a)):
        k = _used.get("cone", 0)
        _used["cone"] = k + 1
        o = CONE[k]
        show(o, True)
        o.rotation_mode = "QUATERNION"
        o.location, o.rotation_quaternion, o.scale = e - d * r * 1.7, d.to_track_quat("Z", "Y"), (r * 2.4, r * 2.4, r * 1.7)


TANK = []
for _ in range(2):
    e = empty("tank")
    prisms("fr", [((x, y, 0), (x, y, 3.0), .045) for x in (-1.2, 1.2) for y in (-1, 1)] + [((-1.2, y, z), (1.2, y, z), .045) for y in (-1, 1) for z in (0, 3)] + [((x, -1, z), (x, 1, z), .045) for x in (-1.2, 1.2) for z in (0, 3)], steel).parent = e
    box((0, 0, 0), (2.5, 2.1, .12), steel, .02).parent = e
    box((0, 0, 1.5), (2.36, 1.96, 2.96), glassm, 0).parent = e
    wv, wf = grid(26, 9, lambda i, j: (-1.15 + 2.3 * i / 25, -.95 + 1.9 * j / 8, 0))
    wv = list(wv) + [(-1.15 + 2.3 * i / 25, -.95, 0) for i in range(26)] + [(1.15, -.95 + 1.9 * j / 8, 0) for j in range(9)] + [(-1.15, -.95 + 1.9 * j / 8, 0) for j in range(9)]
    wf = list(wf) + [(234 + i, 235 + i, i + 1, i) for i in range(25)] + [(260 + j, 261 + j, (j + 1) * 26 + 25, j * 26 + 25) for j in range(8)] + [(270 + j, 269 + j, j * 26, (j + 1) * 26) for j in range(8)]
    wo = mesh("wt", wv, wf, water)
    wo.modifiers.new("e", "EDGE_SPLIT").split_angle = .8
    wo.parent = e
    TANK.append((reg(e), wo, np.array(wv, float), reg(box((0, 0, 0), (1, 1, 1), conc, 0))))


def tank(i, x, z, lev, s, slosh=.02):
    """高さ z の台にのせた水そう。lev=水の深さ。"""
    e, wo, v, col = TANK[i]
    show(e, True)
    e.location = (x, SY, z)
    w_ = v.copy()
    w_[:, 2] = lev + slosh * np.sin(v[:, 0] * 3 + s * 7) + slosh * .5 * np.sin(v[:, 1] * 4 - s * 9)
    w_[234:, 2] = .07
    wo.data.vertices.foreach_set("co", w_.ravel())
    wo.data.update()
    show(col, z > .15)
    col.location, col.scale = (x, SY, (z - .06) / 2), (2.0, 1.7, max(.01, z - .06))


DROP = [reg(ball(1, water, 2)) for _ in range(90)]
LITE = [reg(ball(1, spark, 2)) for _ in range(40)]


def flow(pool, fn, n, s, sp, r, long=1.0, u1=1.0, i0=0):
    """fn(0〜1) の道にそって粒が流れる。"""
    for i in range(n):
        o = pool[i0 + i]
        t = (i / n + s * sp) % 1
        if t > u1:
            continue
        p, q = Vector(fn(t)), Vector(fn(t + .01))
        show(o, True)
        o.rotation_mode = "QUATERNION"
        o.location, o.scale, o.rotation_quaternion = p, (r, r, r * long), (q - p).to_track_quat("Z", "Y")


ARC = [reg(tube("arc", [(0, 0, k) for k in range(26)], .02, arcm, 2)) for _ in range(3)]


def arc(p, q, s, amp=.25, r=.02, on=1.0):
    """2 点をつなぐ光。形が次々に変わる。"""
    p, q = Vector(p), Vector(q)
    SKY.default_value = .28                                      # 空を暗くして、光を目立たせる
    for i, o in enumerate(ARC):
        rr = random.Random(int(s * 8) * 7 + i)
        if rr.random() > on:
            continue
        o.data.bevel_depth = r * (1.3 if i == 0 else .6)
        off = Vector((0, 0, 0))
        for k, pt in enumerate(o.data.splines[0].points):
            t = k / 25
            off = off * .72 + Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(-1, 1))) * amp * (.20 if i == 0 else .32)
            pt.co = (*(p.lerp(q, t) + off * math.sin(PI * t) ** .5), 1)
        show(o, True)
    glow.location, glow.data.color = (p + q) / 2 + Vector((0, -.3, .1)), (.55, .75, 1)


def quiet():
    _used.clear()
    for o in ONE + [TOWN, TOWER, STU, SPA["root"], EAG["root"], PERCH] + SPIKE:
        show(o, False)
    glow.data.energy, sun.data.energy, SKY.default_value = 0, 3.6, .75
    for k, o in enumerate(STR):
        o.location, o.rotation_euler = (ARML, 0, ARMZ[0] - .22 - DZ * k), (0, 0, 0)


# ---- 電線の中身(半径 1.5=皮の外。銅の直径 10mm に皮 2.5mm の比) ----
CAB = reg(empty("cab"))
strands(1.0, 13, copper, 1.1, ((0, 1), (1, 6), (2, 12))).parent = CAB
_p = [(1.02, 0), (1.5, 0), (1.5, 10), (1.02, 10), (1.02, 0)]
JKE = empty("jke", CAB)
JK = mesh("jk", *lathe(_p, 72), blackm)
_v, _f = lathe(_p, 72)
HALF = mesh("half", _v, [q for q in _f if q[0] % 72 < 36], blackm)      # 半分だけ外した皮
for o, pr in ((JK, JKE), (HALF, CAB)):
    o.modifiers.new("e", "EDGE_SPLIT").split_angle = .6
    o.parent, o.rotation_euler = pr, (0, PI / 2, 0)

# ---- コンセント ----
OUTL = empty("outl")
box((0, 0, 0), (1.5, .16, 2.3), white, .06).parent = OUTL
box((0, -.09, 0), (.98, .06, 1.75), flat("in", (.80, .80, .77), .3), .03).parent = OUTL
for z in (-.42, .42):
    for x in (-.17, .17):
        box((x, -.125, z), (.065, .03, .34 if x < 0 else .28), blackm, 0).parent = OUTL


def joined(e):
    """子をまとめた 1 つの mesh(たくさん並べる用)。"""
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    V, F, M, mats = [], [], [], []
    for q in e.children_recursive:
        eo = q.evaluated_get(dg)
        me, n0 = eo.to_mesh(), len(V)
        V += [tuple(eo.matrix_world @ p.co) for p in me.vertices]
        if q.data.materials[0] not in mats:
            mats.append(q.data.materials[0])
        F += [[n0 + i for i in f_.vertices] for f_ in me.polygons]
        M += [mats.index(q.data.materials[0])] * len(me.polygons)
        eo.to_mesh_clear()
    o = mesh("join", V, F, mats[0], False)
    for q in mats[1:]:
        o.data.materials.append(q)
    o.data.polygons.foreach_set("material_index", M)
    return o


STACK = [reg(joined(OUTL))]
STACK += [reg(copy(STACK[0])) for _ in range(65)]
reg(OUTL)
PLUG = reg(empty("plug"))
box((0, -.55, 0), (.62, .8, .5), blackm, .12).parent = PLUG
for x in (-.17, .17):
    box((x, -.05, 0), (.05, .4, .24), steel, 0).parent = PLUG
tube("cord", [(0, -.9, 0), (0, -1.5, -.1), (.1, -2.0, -.8), (.3, -2.2, -2), (.5, -2.2, -4)], .09, blackm).parent = PLUG

# ---- 乾電池(うすい輪切りの重なり) ----
NS = 60
bdy, bcu = flat("bdy", (.03, .035, .05), .3, .3), flat("bcu", (.80, .42, .16), .25, .9)
BT = [reg(cyl((0, 0, 0), 1, 1, bcu if k >= NS * .74 else bdy, 48)) for k in range(NS)]
BNUB = reg(cyl((0, 0, 0), .36, .3, steel, 32))


# ---- 高い山 ----
def peak(i, j):
    a, q = 2 * PI * i / 149, (j / 79) ** 1.1
    x, y = q * math.cos(a), q * math.sin(a)
    n = noise.fractal(Vector((x * 3, y * 3, 5)), .9, 2.1, 6)
    r = 1 - abs(noise.noise(Vector((x / max(q, .01) * 2.2, y / max(q, .01) * 2.2, q * 1.4 + 3))))
    return (x * 24, 45 + y * 24, max(-1, 38 * (1 - q) ** 1.35 * (1 + .12 * n * min(1, q * 9)) - 7 * r * q * (1 - q)))


_v, _f = grid(150, 80, peak)
PEAK, PTOP = reg(mesh("peak", _v, _f, pbr("cliff_side", .22, (.62, .60, .58), 1.0))), max(p[2] for p in _v)

# ---- 切れた線・三角の目印・作業の車 ----
CUT = [reg(tube("cut", [(0, 0, k) for k in range(40)], .034, blackm)) for _ in range(2)]
orange = flat("org", (.95, .22, .02), .5)
CN = []
for k in range(7):
    e = empty("cone")
    for z, h, r1, r2, m_ in ((.03, .06, .30, None, orange), (.42, .75, .21, .05, orange), (.45, .16, .151, .118, white)):
        cyl((0, 0, z), r1, h, m_, 28, r2, e)
    CN.append(reg(e))
TRUCK = reg(empty("truck"))
tb = flat("tb", (.95, .62, .05), .3)
for c, s_, m_ in (((-2.6, 0, 1.45), (1.7, 2.0, 1.9), tb), ((-2.9, 0, 1.85), (1.4, 2.04, .7), winm), ((.7, 0, .95), (4.8, 2.0, .5), steel), ((1.3, 0, 1.45), (3.2, 1.9, .6), tb), ((.4, 0, 2.0), (.8, .8, .9), steel)):
    box(c, s_, m_, .08).parent = TRUCK
for x in (-2.5, .6, 2.2):
    for y in (-.95, .95):
        cyl((x, y, .48), .48, .3, blackm, 28, None, TRUCK).rotation_euler = (PI / 2, 0, 0)
BOOM = empty("boom", TRUCK, (.4, 0, 2.4))
box((2.2, 0, 0), (4.6, .32, .36), white, .04).parent = BOOM
box((4.6, 0, .1), (1.1, 1.0, 1.0), tb, .05).parent = BOOM
RING = []
for k in range(4):
    bpy.ops.mesh.primitive_torus_add(major_segments=90, minor_segments=8, major_radius=1, minor_radius=.018)
    bpy.context.object.data.materials.append(blu)
    RING.append(reg(bpy.context.object))


def ring(i, loc, rot, sc_):
    show(RING[i], True)
    RING[i].location, RING[i].rotation_euler, RING[i].scale = loc, rot, sc_


def hang(i, p, q0, s):
    """支えから、切れてたれた線。q0=はしの位置。"""
    for k, pt in enumerate(CUT[i].data.splines[0].points):
        t = k / 39
        a = Vector(p).lerp(Vector(q0), t)
        a.z = p[2] + (q0[2] - p[2]) * t ** 2.4
        a.y += .12 * math.sin(s * 5 + t * 4) * t
        pt.co = (*a, 1)
    show(CUT[i], True)


def ylook(p, q, lens, pw):
    look((p[0], p[1] + SY, p[2]), (q[0], q[1] + SY, q[2]), lens, pw)


def town(pulse=0.0, s=0.0):
    show(TOWN, True)
    if pulse:
        flow(LITE, lambda t: (-13 + 26 * t, 0, wz(-13 + 26 * min(t, .9999))), 16, s, .5, .055 * pulse, 5)


def towers(s=0.0, pulse=False, sp=.30):
    show(TOWER, True)
    if pulse:
        flow(LITE, lambda t: (PX, -26 + 104 * t, PZ - sg(-26 + 104 * t)), 26, s, sp, .10, 5)


# ---- 場面 ----
def pose(k, u, s, d, at):
    quiet()
    e = ease(u)
    K = KEYS[k][0][1:] + "." + str(KEYS[k][1])
    W0 = wz(0) + .03                                             # 線の上の高さ(まん中)

    def power(a, b):
        return a + (b - a) * e

    if K == "1.0":                                               # 飛んできて、線に止まる
        town()
        a = ease(s / .55)
        bird(SPA, lerp((.55, .6, W0 + .75), (0, 0, W0), a), -PI / 2 - .5 * (1 - a), .55, 1 - a, s, (.3 * math.sin(s * 5), 0))
        look(lerp((-1.0, -2.6, W0 + .15), (-.6, -2.0, W0 + .35), e), (0, 0, W0 + .30), 38, 26)
    elif K == "1.1":                                             # 線の中を電気が走る。引いて電柱まで見せる
        town(1, s)
        bird(SPA, (0, 0, W0), -PI / 2, .6, 0, s, (.5 * math.sin(s * 3), .1))
        look(lerp((-2.4, -3.8, W0 + .5), (-8.5, -10.5, W0 - 3.4), e), lerp((.1, 0, W0 + .2), (-1.7, 0, W0 - 1.0), e), 34, power(60, 330))
    elif K == "2.0":                                             # コンセントに差しこむ
        show(STU, True)
        show(OUTL, True)
        OUTL.location = (0, SY, 3.0)
        show(PLUG, True)
        PLUG.location = (0, SY - .30 - 1.7 * (1 - ease((s - .15) / .6)), 3.42)
        ylook(lerp((-3.2, -5.0, 4.4), (-1.8, -4.6, 3.8), e), (0, -.3, 3.0), 36, 110)
    elif K == "2.1":                                             # 66 個、積み上がる
        show(STU, True)
        m_ = 66 * ease(u / .9)
        for i, o in enumerate(STACK):
            t = m_ - i
            show(o, t > 0)
            o.location, o.scale = (0, SY, 1.0 + 1.0 * i + 2 * max(0, 1 - t)), (.42,) * 3
        ylook((-2.6 + 2.0 * u, -4.2 - 4.6 * e, max(2.2, m_ - 1.5)), (0, 0, max(1.6, m_ - .6 - 1.5 * e)), 32, power(90, 260))
    elif K == "3.0":                                             # 首をかしげる、平気な顔
        town()
        bird(SPA, (0, 0, W0), -PI / 2 + .15, .6, 0, s, (.35 * math.sin(s * 4), .38 * ease((s - .5) / .3)))
        look((.75 - .55 * u, -1.75 + .2 * e, W0 + .42), (0, 0, W0 + .40), 44, 14)
    elif K == "3.1":                                             # 線の上をちょんちょんと歩く
        town()
        x = -.5 + .9 * u
        bird(SPA, (x, 0, wz(x) + .03), -.35, .6, 0, s, (-1.0, 0), .10 * math.sin(PI * ((s * 4.5) % 1)))
        look((-1.0 + .5 * u, -2.3, W0 + .75), (x * .7, 0, W0 + .26), 36, 26)
    elif K in ("4.0", "4.1", "5.0", "5.1", "6.0", "6.1"):
        show(STU, True)
        show(CAB, True)
        show(HALF, K == "6.0")
        show(JK, K in ("4.0", "5.0", "5.1", "6.1"))
        JKE.rotation_euler = (0, 0, 0)
        CAB.location, CAB.rotation_euler = (-1.0, SY - 2, 5.0), (.25 * s, math.radians(-25), math.radians(55))

        def on(x, a, r=1.06):                                    # 電線の表面の点
            return tuple(CAB.matrix_basis @ Vector((x, r * math.cos(a), r * math.sin(a))))
        if K == "4.0":                                           # 皮がするりとぬけて、中が見える
            JKE.location = (-.15 + 5.5 * ease((s - .35) / 1.2), 0, 0)
            ylook(lerp((-6.4, -10.5, 6.2), (-4.6, -11.5, 7.0), e), (.2, 0, 6.0), 32, 420)
        elif K == "4.1":                                         # 銅の線。電気が走る
            flow(LITE, lambda t: on(9 * t, 1.2 * t + 1.7), 14, s, .45, .09, 4)
            ylook(lerp((-5.4, -8.6, 5.0), (-3.4, -9.2, 6.6), e), lerp((-.4, 0, 5.6), (.3, 0, 6.0), e), 34, 330)
        elif K == "5.0":                                         # 厚さを矢で見せる
            CAB.rotation_euler[0] = 0
            JKE.location = (.9, 0, 0)
            g = ease((s - .2) / .4)
            arrow2(on(.86, 2.2, 1.0), on(.86, 2.2, 1.0 + .52 * g), .040)
            ylook(lerp((-5.6, -8.4, 5.8), (-4.2, -7.2, 6.4), e), (-.5, -1.0, 5.5), 36, 260)
        elif K == "5.1":                                         # 黒い皮がすべってきて、包む
            JKE.location = (.25 + 8.0 * (1 - ease((s - .05) / 1.1)), 0, 0)
            ylook(lerp((-4.0, -11.6, 7.6), (-5.6, -10.2, 6.2), e), (.3, 0, 6.0), 32, 400)
        elif K == "6.0":                                         # 半分に切った皮の内がわを、電気が走る。外へは出ない
            CAB.location, CAB.rotation_euler = (-5.5, SY, 4.6), (.35, math.radians(-14), math.radians(12))
            flow(LITE, lambda t: on(11 * t, PI + .5 - .8 * t, 1.04), 18, s, .4, .11, 4)
            ylook(lerp((-2.4, -8.6, 6.8), (1.0, -8.0, 6.6), e), lerp((-1.6, 0, 5.5), (.4, 0, 5.9), e), 34, 340)
        else:                                                    # 皮が外れて、飛んでいく
            g = ease((s - .1) / 1.6)
            JKE.location, JKE.rotation_euler = (.1 + 11 * g ** 1.5, 0, 3.0 * g * g), (0, -.3 * g, 0)
            show(JK, g < .97)
            ylook(lerp((-5.8, -10.4, 6.0), (-3.8, -11.2, 7.4), e), (.3, 0, 6.0), 32, 400)
    elif K == "7.0":                                             # 鉄塔を、下から上へ
        towers(s, True)
        look(lerp((9.5, -21, 1.8), (13, -25, 15), e), lerp((1.5, 0, 9), (1.4, 0, 18.5), e), 31, 300)
    elif K == "7.1":                                             # 銀色の、むきだしの線
        towers(s)
        flow(LITE, lambda t: (PX, -3 + 6 * t, PZ - sg(-3 + 6 * t) + .09), 6, s, .6, .035, 5)
        look((PX - 1.0 + .5 * u, -2.6 + .7 * u, PZ + .28), (PX, .1 + .3 * u, PZ - .10), 34, 18)
    elif K == "7c.0":                                            # むきだしの線に、鳥が止まる
        towers(s)
        a = ease(s / .75)
        z = PZ - sg(-1.5) + .085
        bird(SPA, lerp((PX - 1.4, -3.4, z + 1.5), (PX, -1.5, z), a), 2.6 + .7 * a, .55, 1 - a, s, (.4, .15))
        look((PX - 2.6 + .4 * u, -3.5, z + .10), (PX - .1, -1.4, z + .32), 34, 34)
    elif K == "8.0":                                             # 電気と一緒に、線にそって飛ぶ
        towers(s, True, .16)
        y = -14 + 34 * e
        look((PX + 2.4 - 1.0 * u, y - 5, PZ - sg(y) + 2.3), (PX, y + 6, PZ - sg(y + 6) + .1), 32, 90)
    elif K == "9.0":                                             # 水そうに水がたまる
        show(STU, True)
        tank(0, 0, 2.0, .3 + 1.9 * ease(u * 1.1), s, .07)
        flow(DROP, lambda t: (-.35 + .06 * math.sin(t * 9), SY - .1, 9 - 6.2 * t), 34, s, 1.7, .13, 2.2)
        ylook(lerp((-3.4, -9.5, 6.2), (-1.8, -8.6, 5.4), e), (0, 0, 3.9), 34, 300)
    elif K == "9.1":                                             # 高い水そうから、低い水そうへ
        show(STU, True)
        q = ease((s - .5) / 1.8)
        tank(0, -1.75, 6.5, 2.5 - 1.5 * q, s, .04)
        tank(1, 1.75, .6, .4 + 1.5 * q, s, .07)
        bar(steel, (-.55, SY - .3, 6.95), (.35, SY - .3, 6.95), .17)
        flow(DROP, lambda t: (.35 + 1.45 * t ** .55, SY - .3, 6.93 - 5.0 * t * t - .3 * t), 60, s, .9, .16, 1.7, min(1, max(0, (s - .25) / .5)))
        ylook(lerp((-3.0, -14.5, 7.0), (2.0, -14.0, 5.0), e), lerp((0, 0, 6.0), (.1, 0, 4.6), e), 32, 560)
    elif K == "10.0":                                            # 台がのびて、水が高く上がる。目もりが横にならぶ
        show(STU, True)
        h = .6 + 9.0 * ease((s - .3) / 1.7)
        tank(0, .6, h, 1.8, s, .03)
        for i in range(5):
            bar(steel, (-1.5, SY - .2, 2.4 * i + .6), (-.95, SY - .2, 2.4 * i + .6), .05)
        bar(red, (-1.5, SY - .25, 0), (-1.5, SY - .25, h + 1.8), .10)
        ylook(lerp((-3.5, -13, 3.0), (-2.6, -17.5, 7.6), e), lerp((-.2, 0, 3.0), (-.2, 0, 7.2), e), 31, 560)
    elif K == "11.0":                                            # 同じ高さに、2 つならべる
        show(STU, True)
        tank(0, -1.75, 3 + 4 * (1 - ease(s / .6)), 1.9, s, .05)
        tank(1, 1.75, 3 + 5 * (1 - ease((s - .45) / .7)), 1.9, s, .05)
        ylook(lerp((-4.5, -14, 7.5), (-1.5, -13, 6.6), e), (0, 0, 4.4), 32, 520)
    elif K in ("11.1", "12.0", "12.1"):
        show(STU, True)
        ks = .10 * math.exp(-s * 2) if K == "12.0" else .015
        tank(0, -1.75, 3, 1.9, s, ks)
        tank(1, 1.75, 3, 1.9, s + 1, ks)
        y = SY - .5 - 3 * (1 - (ease(s / .45) if K == "11.1" else 1))
        bar(steel, (-.62, y, 3.75), (.62, y, 3.75), .24)
        if K == "11.1":                                          # 管がはまる
            ylook(lerp((-.8, -9.5, 5.6), (1.0, -8.0, 4.8), e), (0, -.3, 4.0), 34, 300)
        elif K == "12.0":                                        # 浮いた玉は、ゆれるだけで進まない
            for i, x in enumerate((-2.5, -1.75, -1.0, 1.0, 1.75, 2.5)):
                show(LITE[i], True)
                LITE[i].location, LITE[i].scale = (x + .25 * math.exp(-s * 2.2) * math.cos(s * 8), SY - .4, 4.98 + ks * math.sin(s * 7 + x * 3)), (.16,) * 3
            ylook(lerp((1.6, -10.5, 6.4), (-.6, -9.8, 6.0), e), (0, 0, 4.3), 33, 340)
        else:                                                    # 水の高さがそろっている線
            w_ = 3.3 * ease(s / .7) + .01
            bar(yel, (-w_, SY - 1.12, 4.9), (w_, SY - 1.12, 4.9), .045)
            ylook(lerp((-2.4, -11.5, 5.2), (1.4, -12.6, 5.5), e), (0, 0, 4.4), 33, 420)
    elif K == "13.0":                                            # 2 つの水そうに、片足ずつ
        show(STU, True)
        tank(0, -1.32, 3, 2.2, s, .015)
        tank(1, 1.32, 3, 2.2, s + 1, .015)
        a = ease(s / .6)
        bird(SPA, (0, SY - .95 - 2 * (1 - a), 6.05 + 1.7 * (1 - a)), -PI / 2, 2.1, 1 - a, s, (.35 * math.sin(s * 4), .15))
        ylook(lerp((-2.2, -12.0, 7.4), (1.0, -10.8, 6.8), e), (0, 0, 6.0), 33, 420)
    elif K == "14.0":                                            # 足のアップ。右、左と足ぶみ
        town(.55, s)
        r_, l_ = max(0, math.sin((s - .05) * 6)) * (s < .57), max(0, math.sin((s - .62) * 6)) * (.62 < s < 1.15)
        bird(SPA, (0, 0, W0), -PI / 2, .6, 0, s, (.2, 0), 0, 0, (r_, l_))
        look((-.42 + .5 * u, -1.15, W0 + .10), (0, 0, W0 + .11), 40, 8)
    elif K == "14.1":                                            # 両足の下に、同じ長さの光
        town()
        bird(SPA, (0, 0, W0), -PI / 2, .6, 0, s, (.35 * math.sin(s * 3), -.2))
        g = ease((s - .3) / 1.0)
        for x in (-.24, .24):
            bar(red, (x, -.12, W0 - 1.15), (x, -.12, W0 - 1.14 + 1.10 * g), .035)
        if s > 1.4:
            q = .45 * ease((s - 1.4) / .4) + .01
            bar(yel, (-q, -.14, W0 - .02), (q, -.14, W0 - .02), .014)
        look((-.8 + .9 * u, -2.7 + .3 * e, W0 - .15), (0, 0, W0 - .10), 38, 26)
    elif K == "15.0":                                            # 両足のあいだを、矢ではかる
        town(.45, s)
        bird(SPA, (0, 0, W0), -PI / 2, .6, 0, s, (.1, .3 * math.sin(s * 3)))
        arrow2((-.066, -.11, W0 - .16), (-.066 + .132 * ease(s / .5), -.11, W0 - .16), .009)
        for x in (-.066, .066):
            bar(yel, (x, -.11, W0 - .02), (x, -.11, W0 - .20), .005)
        look((.35 - .3 * u, -1.05 + .15 * u, W0 - .06), (0, 0, W0 - .06), 40, 7)
    elif K == "15.1":                                            # 乾電池が、うすく切れて、1 枚だけ飛び出す
        show(STU, True)
        dz = .09 + .055 * ease((s - .45) / .7)
        f_ = ease((s - .85) / .6)
        for i, o in enumerate(BT):
            show(o, True)
            o.location, o.scale = (-1.7 * f_ * (i == 38), SY - 2.2 * f_ * (i == 38), 1.5 + i * dz), (1.35, 1.35, .088)
        show(BNUB, True)
        BNUB.location = (0, SY, 1.5 + NS * dz + .12)
        ylook(lerp((-3.0, -12.5, 6.0), (-2.6, -13.5, 7.6), e), lerp((0, 0, 4.3), (-.2, 0, 5.4), e), 32, 430)
    elif K == "16.0":                                            # 電気の粒が、鳥の足もとを通りすぎる
        town()
        flow(LITE, lambda t: (-3 + 6 * t, -.02, wz(-3 + 6 * t) + .005), 13, s, .62, .042, 4)
        bird(SPA, (0, 0, W0), -PI / 2 - .5, .6, 0, s, (.6 * math.sin(s * 5), .1))
        look((-1.7 + .7 * u, -1.9, W0 + .75), (0, 0, W0 + .20), 38, 22)
    elif K == "16.1":                                            # 太い水路と、細いわき道。流れは太いほうを行く
        show(STU, True)
        for y in (-.75, .75):
            bar(steel, (-7, SY + y, 4.35), (7, SY + y, 4.35), .10)
        bar(water, (-7, SY, 4), (7, SY, 4), .70)
        for p, q in (((-.62, 4.3), (-.62, 6.6)), ((.62, 4.3), (.62, 6.6)), ((-.66, 6.6), (.66, 6.6))):
            bar(steel, (p[0], SY - .35, p[1]), (q[0], SY - .35, q[1]), .075)
        flow(LITE, lambda t: (-7 + 14 * t, SY - .25 + .12 * math.sin(t * 25), 4.68), 32, s, .42, .10, 3)
        ylook(lerp((-5.0, -9.0, 8.8), (-1.0, -10.6, 7.8), e), (.0, 0, 4.7), 32, 380)
    elif K == "17.0":                                            # 高い所まで、ずっと上がっていくと、鳥がいる
        show(STU, True)
        tank(0, 0, 26, 2.7, s, .02)
        for i in range(5):
            bar(steel, (-1.06, SY - .92, 2 + 5 * i), (1.06, SY - .92, 2 + 5 * i), .05)
        bird(SPA, (0, SY - .95, 29.05), -PI / 2 + .3, 1.9, 0, s, (.5 * math.sin(s * 3), .15), .12 * abs(math.sin(s * 6)) * (s > 1.8))
        z = 2.5 + 25.8 * ease(s / 1.7)
        ylook((-4 + 2.6 * u, -13.5, z + 1.8), (0, 0, z + .5), 32, 480)
    elif K == "17c.0":                                           # 高い山のてっぺんに、鳥
        show(PEAK, True)
        bird(SPA, (0, 45, PTOP - .05), -PI / 2 + .4, 1.5, 0, s, (.7 * math.sin(s * 2), 0), .15 * abs(math.sin(s * 5)) * (s > 2.0))
        look(lerp((-3.0, 38, PTOP + 1.0), (6.0, 14, PTOP + 3.0), e), lerp((0, 45, PTOP + .5), (0, 45, PTOP - 6.5), e), 33, power(120, 300))
    elif K == "18.0":                                            # となりの線を見る。線が 2 本、奥へのびる
        town(.8, s)
        flow(LITE, lambda t: (-13 + 26 * t, WY[0], wz(-13 + 26 * min(t, .9999))), 16, s + .3, .5, .045, 5, 1, 20)
        bird(SPA, (0, 0, W0), -PI / 2 - .1, .6, 0, s, (0, .30 * math.sin(s * 3)))
        look(lerp((-4.2, -1.8, W0 + 1.5), (-3.0, -.9, W0 + 1.15), e), (.3, -.5, W0 + .05), 33, 40)
    elif K == "18.1":                                            # 鳥は飛び立つ。空いた 2 本だけが残る
        town()
        a = ease(s / 1.1)
        bird(SPA, (1.0 * a, 1.2 * a, W0 + 2.0 * a), -PI / 2 + 2.4 * a, .6, 1, s + .1)
        arrow2((0, WY[0] + .05, W0), (0, WY[0] + .05 + .95 * ease((s - .3) / .7), W0), .03)
        look(lerp((-3.0, -1.0, W0 + 1.1), (-3.5, -1.4, W0 + .7), e), (.3, -.45, W0 + .22), 33, 36)
    elif K == "19.0":                                            # 2 本の線の上に、ちがう高さの光の柱
        town()
        g1, g2 = ease((s - .2) / .9), ease((s - .45) / .7)
        for i in range(5):
            x = -1.2 + 1.3 * i
            bar(red, (x, 0, wz(x) + .04), (x, 0, wz(x) + .05 + 2.3 * g1), .055)
            bar(blu, (x, WY[0], wz(x) + .04), (x, WY[0], wz(x) + .05 + .55 * g2), .055)
        look(lerp((-4.6, -2.6, W0 + 1.0), (-3.6, -3.4, W0 + 1.5), e), (.3, -.45, W0 + .75), 32, 60)
    elif K == "19.1":                                            # 模型で、差の大きさを見せる
        show(STU, True)
        tank(0, -1.75, 8.0, 2.3, s, .03)
        tank(1, 1.75, .6, 1.2, s, .03)
        bar(red, (-3.3, SY - 1.1, 10.3), (3.3, SY - 1.1, 10.3), .05)
        bar(blu, (-3.3, SY - 1.1, 1.8), (3.3, SY - 1.1, 1.8), .05)
        arrow2((1.75, SY - 1.1, 10.2 - 8.3 * ease((s - .35) / .9)), (1.75, SY - 1.1, 10.2), .13)
        ylook(lerp((-3.6, -17, 4.0), (1.5, -16.5, 6.8), e), (0, 0, 5.7), 31, 640)
    elif K == "20.0":                                            # 線と線のあいだに、すじが走りはじめる
        town()
        arc((.2, 0, W0 - .02), (.2, WY[0], W0 - .02), s, .30, .006 + .006 * u, .5 + .5 * u)
        glow.data.energy, sun.data.energy = 60 * u, 1.2
        look((-2.4 + .4 * u, -1.6, W0 + .85), (.2, -.5, W0), 34, 26)
    elif K == "20.1" and s < 1.25:                               # いっきに流れる水
        show(STU, True)
        q = ease(s / 1.25)
        tank(0, -1.75, 7.0, 2.6 - 1.7 * q, s, .08)
        tank(1, 1.75, .6, .4 + 1.9 * q, s, .16)
        bar(steel, (-.6, SY - .3, 7.45), (.4, SY - .3, 7.45), .36)
        flow(DROP, lambda t: (.4 + 1.35 * t ** .55, SY - .3, 7.4 - 5.3 * t * t - .3 * t), 90, s, 1.5, .34, 1.4, min(1, s / .22))
        ylook((-1.6 + 2.4 * u, -13.0, 5.4), (.2, 0, 5.0), 32, 520)
    elif K == "20.1":                                            # 線と線のあいだの、強い光
        t = s - 1.25
        town()
        sh = .05 * math.sin(s * 70) * math.exp(-t * 3)
        arc((.2, 0, W0), (.2, WY[0], W0), s, .42, .016)
        glow.data.energy, sun.data.energy = 420 * (.75 + .25 * math.sin(s * 60)), .8
        for i, o in enumerate(LITE[:34]):
            rr = random.Random(i)
            q = (t * 1.4 + rr.random()) % .9
            show(o, True)
            o.scale, o.location = (.018, .018, .06), (.2 + rr.uniform(-1.6, 1.6) * q, -.5 + rr.uniform(-1.3, 1.3) * q, W0 + rr.uniform(0, 1.8) * q - 3.2 * q * q)
        look((-2.9 + .7 * t + sh, -2.6, W0 + .55 + sh), (.2, -.5, W0 - .05), 34, 20)
    elif K == "21.0":                                            # 線から鉄塔の腕へ
        towers(s, True)
        t = s - at["つないでも"]
        if t > 0:
            arc((PX, -.45, PZ - .02), (PX - .1, -.25, ARMZ[0] + .02), s, .55, .022)
            glow.data.energy, sun.data.energy = 500 * (.8 + .2 * math.sin(s * 55)), 1.0
        else:
            arrow2((PX - .55, -.4, PZ), (PX - .55, -.4, PZ + (ARMZ[0] - PZ) * ease(s / .7)), .06)
        look(lerp((PX - 3.4, -6.4, PZ + .2), (PX - 2.4, -5.8, PZ + 1.2), e), (PX - .3, 0, PZ + .95), 32, 90)
    elif K == "21c.0":                                           # 光が、鉄塔をつたって地面へ
        towers(s)

        def down(t):
            return lerp((PX, -.3, ARMZ[0]), (1.1, -1.0, ARMZ[0]), t * 5) if t < .2 else lerp((1.1, -1.1, ARMZ[0]), (3.3, -3.35, 0), (t - .2) / .8)
        flow(LITE, down, 36, s, .55, .17, 3, min(1, s / 1.2))
        z = 17 - 13 * e
        look((9.5, -17, z + 3.0), (1.6, -1, z), 32, 280)
    elif K == "21c.1":                                           # 地面に光の輪が広がる
        towers(s)
        for i in range(4):
            t = (s * .8 + i / 4) % 1
            ring(i, (3.3, -3.3, .25), (0, 0, 0), (.3 + 6 * t, .3 + 6 * t, 2.2))
        look(lerp((8.5, -14.5, 4.4), (7.0, -12.5, 5.2), e), (2.6, -3, 1.4), 32, 200)
    elif K == "22.0":                                            # 小さな羽を広げても、となりの線までは遠い
        town()
        up = s > .55
        bird(SPA, (0, 0, W0), 0, .55, float(up), s, (-.8 * (not up), 0))
        for o in SPA["feet"]:
            o.location.z, o.rotation_euler = 0, (0, 0, 0)
        for o in SPA["spread"]:
            o.rotation_euler = (.05 + .10 * math.sin(s * 9), 0, 0)
        arrow2((.0, WY[0] + .04, W0 - .16), (.0, WY[0] + .04 + .38 * ease((s - .95) / .5), W0 - .16), .022)
        look(lerp((-2.9, -1.0, W0 + .65), (-2.5, -.35, W0 + 1.15), e), (.2, -.25, W0 + .10), 33, 30)
    elif K == "23.0":                                            # ワシが、大きな羽でこちらへ飛んでくる
        towers(s)
        x, y, z = -1.0 + 1.5 * u, -34 + 13 * (1 - e), 15.5 - 1.5 * u
        bird(EAG, (x, y, z), -PI / 2, 1.5, 1, s, flapv=3 if s > .5 else 9)
        w_ = 3.05 * ease((s - .9) / .6)
        arrow2((x - w_, y - .4, z - .55), (x + w_, y - .4, z - .55), .075)
        look((x + 1.2 - 1.6 * u, y - 14.5 + 2.0 * e, z - .8), (x, y, z + .5), 32, 330)
    elif K == "23.1":                                            # 2 メートルをこえる棒は、2 本の線にとどいてしまう(鳥は出さない)
        town()
        a = ease(s / .65)
        z = W0 + .10 + 1.8 * (1 - a)
        arrow2((.2, -1.55, z), (.2, .5, z), .045)
        if a > .98:
            for i, y in enumerate((WY[0], 0)):
                ring(i, (.2, y, W0), (0, PI / 2, 0), (.08 + .32 * (((s - .65) * 1.6) % 1),) * 3)
        look(lerp((-3.5, -2.3, W0 + 1.7), (-3.0, -2.2, W0 + 1.3), e), (.2, -.62, W0 + .10), 31, 44)
    elif K == "24.0":                                            # 鉄塔の腕へ寄る
        towers(s, True)
        look(lerp((13, -22, 13), (9.0, -11, 18.6), e), (3.4, 0, 18.0), 32, 280)
    elif K == "24.1":                                            # とがった棒がならび、ワシは止まらずに行く
        towers(s)
        for i, o in enumerate(SPIKE):
            g = ease((s - .15 - .07 * i) / .3)
            show(o, g > .02)
            o.location, o.scale = (1.6 + .42 * i, 0, ARMZ[0] + .1 + .14 * (9 - i) + .45 * g), (1.3, 1.3, max(.01, .9 * g))
        q = max(0, (s - .5) / (d - .5))
        if q > 0:
            bird(EAG, (8.0 - 9.5 * q, -2.0 - 2.5 * q * q, 22.3 - 2.9 * math.sin(PI * q * .9) + 1.5 * q), PI + .5 * q, .95, 1, s, flapv=8, lean=.5 * q)
        look(lerp((7.6, -8.6, 19.6), (5.0, -10.4, 19.4), e), (3.5, 0, 18.7), 32, 170)
    elif K == "25.0":                                            # 木の止まり木に、ワシがおりる
        towers(s)
        show(PERCH, True)
        PERCH.location = (-10, -16, 0)
        a = ease(s / 1.5)
        bird(EAG, lerp((-3.5, -21, 17.5), (-10, -16, 13.10), a), -PI / 2 - .9 * (1 - a) + .35, .95, 1 - (a > .98), s, (.5 * math.sin(s * 2), 0), flapv=8)
        look(lerp((-14.5, -26, 12.4), (-12.4, -22.8, 13.6), e), lerp((-9.0, -16, 14.0), (-10, -16, 13.4), e), 33, 130)
    elif K == "26.0":                                            # 引いて、鉄塔のまるごと
        towers(s, True)
        look(lerp((11, -26, 6), (17, -36, 11), e), (0, 0, 15.5), 31, 300)
    elif K == "26.1":                                            # 線と線のあいだの、広いすき間
        towers(s)
        for i, z in enumerate(ARMZ):
            arrow2((-ARML + .15, -.1, CZ(z)), (-ARML + .15 + (2 * ARML - .3) * ease((s - .18 * i) / .6), -.1, CZ(z)), .10)
        look(lerp((2.5, -28, 19), (-1.5, -30, 21), e), (0, 0, 20.3), 31, 260)
    elif K == "26c.0":                                           # 線のまわりの空気が、守りになる
        towers(s, True)
        for z in ARMZ[:2]:
            for sd in (1, -1):
                bar(airm, (sd * ARML, -20, CZ(z) - sg(-20)), (sd * ARML, -.6, CZ(z)), .15 + 1.15 * ease((s - .3) / 1.1))
        look(lerp((9.6, -17, 20.5), (11.8, -18.5, 21.5), e), (3.0, -4, 18.4), 32, 230)
    elif K in ("27.0", "27.1", "27.2"):
        towers(s, K == "27.1")
        zc = ARMZ[0] - 1.0
        if K == "27.0":                                          # 白い焼き物が、1 枚ずつつながる
            for i, o in enumerate(STR):
                g = ease((s - .06 - .10 * i) / .38)
                show(o, g > .01)
                o.location = (ARML - 2.6 * (1 - g) * (1 if i % 2 else -1), -1.2 * (1 - g), ARMZ[0] - .22 - DZ * i)
                o.rotation_euler = (0, 1.2 * (1 - g), 4 * (1 - g))
            look(lerp((PX - 2.6, -4.2, zc + .7), (PX - 1.4, -4.0, zc + .1), e), (PX, 0, zc + .05), 36, 46)
        elif K == "27.1":                                        # 光は、線を行くだけで、上へは来ない
            look((PX - 1.9 + 1.0 * u, -3.0, PZ + .75), (PX, .1, PZ + .55), 34, 34)
        else:                                                    # 線は赤く、鉄塔は青く。切りはなされている
            g = ease((s - .5) / .6) + .01
            bar(red, (PX, -1.6 * g, PZ), (PX, 1.6 * g, PZ), .10)
            bar(blu, (PX, -.05, ARMZ[0] + .1), (PX - 4.4 * g, -.05, ARMZ[0] + .1), .10)
            arrow2((PX - .75, -.1, PZ + .1), (PX - .75, -.1, PZ + .1 + (ARMZ[0] - PZ - .1) * ease((s - 1.0) / .5)), .06)
            look(lerp((PX - 2.6, -5.0, zc + 1.6), (PX - 4.2, -6.8, zc + .5), e), (PX - .5, 0, zc + .1), 33, 90)
    elif K == "28.0":                                            # 2 つ一緒に高く上がっても、水は動かない。片方が下がると、差ができる
        show(STU, True)
        t2 = at["差です"]
        h = 1.0 + 7.0 * ease(s / (t2 * .85))
        dn = 5.6 * ease((s - t2) / .28)
        tank(0, -1.75, h, 1.9, s, .015)
        tank(1, 1.75, h - dn, 1.9, s, .02)
        bar(red, (-3.3, SY - 1.12, h + 1.9), (3.3, SY - 1.12, h + 1.9), .05)
        arrow2((1.75, SY - 1.12, h + 1.9 - dn), (1.75, SY - 1.12, h + 1.9), .12)
        ylook(lerp((-3.0, -15, 6.0), (.5, -16.5, 7.4), e), (0, 0, 2.2 + h * .72), 31, 600)
    elif K == "28.1":                                            # 高さのちがう 2 本の線。あいだだけが光る
        town()
        g = ease(s / .8)
        for i in range(3):
            x = .2 + 1.4 * i
            bar(red, (x, 0, wz(x) + .04), (x, 0, wz(x) + .05 + 1.5 * g), .05)
            bar(blu, (x, WY[0], wz(x) + .04), (x, WY[0], wz(x) + .05 + .3 * g), .05)
        if s > at["同時に"]:
            arc((-.6, 0, wz(-.6)), (-.6, WY[0], wz(-.6)), s, .34, .014)
            glow.data.energy, sun.data.energy = 300 * (.8 + .2 * math.sin(s * 50)), 1.0
        else:
            for i, y in enumerate((WY[0], 0)):
                ring(i, (-.6, y, wz(-.6)), (0, PI / 2, 0), (.08 + .3 * ((s * 1.3) % 1),) * 3)
        look(lerp((-3.4, -3.0, W0 + .45), (-4.0, -2.2, W0 + 1.3), e), (.1, -.45, W0 + .35), 32, 44)
    elif K == "29.0":                                            # 道ばたの地面から、線を見上げる
        town()
        for i in range(4):
            t = (s * .6 + i / 4) % 1
            ring(i, (0, -1.5, .3), (0, 0, 0), (.2 + 3.2 * t, .2 + 3.2 * t, 1.6))
        look(lerp((-3.5, -8.5, 1.3), (-4.6, -9.6, 2.4), e), lerp((0, 0, 1.4), (0, 0, 5.2), ease((u - .3) / .7)), 30, 160)
    elif K == "29.1":                                            # 地面から線まで、差の矢がのびる
        town(1, s)
        arrow2((0, -.1, .3), (0, -.1, .3 + (W0 - .5) * ease((s - .5) / 1.1)), .16)
        bar(blu, (-3.5, -.1, .27), (3.5, -.1, .27), .07)
        look(lerp((-5.5, -13.5, 4.4), (-7.0, -16.5, 6.6), e), (0, 0, 6.3), 31, 330)
    elif K in ("30.0", "30.1", "30.2", "30c.0"):
        town()
        show(WIRES[0], False)
        first = K == "30.0"
        drop = min(1, s) ** 2 if first else 1
        sw = 0 if first else .5 * math.sin(s * 3.0) * math.exp(-s * .5)
        tip = (1.2 - 5.0 * drop + sw, WY[0], .75 + (W0 - .75) * (1 - drop))
        hang(0, (-13, WY[0], WZ), tip, s)
        hang(1, (13, WY[0], WZ), (4.0 + 5.2 * drop + sw * .6, WY[0], .9 + (W0 - .9) * (1 - drop)), s + 2)
        if first:                                                # 線が切れて、たれ下がる
            if s < .5:
                arc((1.2, WY[0], W0), (3.6, WY[0], W0), s, .3, .02, 1 - s)
                glow.data.energy, SKY.default_value = 300 * (1 - s * 2), .75
            look(lerp((-7.5, -12.5, 9.0), (-8.5, -13.0, 4.0), ease(u * 1.2)), lerp((0, 0, W0 - 1.2), (-2.0, 0, 3.4), ease(u * 1.2)), 31, 260)
        else:
            if (s * 3) % 1 < .55:                                # 先が、ときどき光る
                arc(tip, (tip[0] + .15, tip[1] - .1, .22), s, .22, .010, .9)
                SKY.default_value = .75
                glow.data.energy = 60
            for i, o in enumerate(CN):
                g = min(1, max(0, (s - .03 * i) / .32)) if K == "30.1" else 1
                a = PI + .25 + (PI - .5) * i / 6
                show(o, g > 0)
                o.location, o.scale = (tip[0] - sw + 3.0 * math.cos(a), WY[0] + 2.2 * math.sin(a), .10 + 2.5 * (1 - g * g)), (1.25,) * 3
            if K == "30.1":
                look((-6.2, -9.6 - 1.4 * u, 2.6), (-3.8, -1.6, 1.3), 32, 150)
            elif K == "30.2":                                    # 囲みから、うしろへ下がっていく
                look(lerp((-1.6, -9.0, 1.9), (-2.4, -17.5, 4.4), e), (-3.4, -1, 2.6), 32, power(200, 360))
            else:                                                # 作業の車が来て、台が上がる
                show(TRUCK, True)
                TRUCK.location = (9.5 - 6.0 * ease(s / 1.3), 4.6, .1)
                BOOM.rotation_euler = (0, -.15 - .85 * ease((s - 1.2) / 1.1), 0)
                look(lerp((-4.5, -14.0, 3.4), (-3.0, -15.5, 4.6), e), lerp((-1.0, 0, 2.6), (1.2, 1, 3.6), e), 31, 300)
    elif K == "31.0":                                            # もう一度、鳥の顔
        town()
        bird(SPA, (0, 0, W0), -PI / 2 - .3, .6, 0, s, (.5 * math.sin(s * 4), .25))
        look((-.9 + .3 * u, -1.7, W0 + .30), (0, 0, W0 + .36), 42, 14)
    else:                                                        # 1 本の線の上。引いて、町と空
        town(.8, s)
        x = .9 * ease((s - .5) / 1.0)
        mv = .5 < s < 1.5
        bird(SPA, (x, 0, wz(x) + .03), -PI / 2 + (.9 if mv else .15), .6, 0, s, (.5 * math.sin(s * 2.5), .15), .08 * math.sin(PI * ((s * 3.5) % 1)) * mv)
        look(lerp((-1.4, -2.7, W0 + .2), (-3.3, -6.0, W0 - .7), e), lerp((.3, 0, W0 + .3), (.4, 0, W0 + .3), e), 34, power(36, 210))
