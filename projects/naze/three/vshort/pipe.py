"""縦ショートの写実の見本 2: 話に合わせて物が動く(管が下りる → ちぎれる → アルミをつなぐ → 刃がすり減る → 引き上げて立てかける)。
blender -b -P pipe.py -- 出力フォルダ 幅 高さ コマ(1,60,… か 1-240) サンプル数 cues.json
cues.json は sample.py が声から作る {"shots": [[始まり秒, 終わり秒], …]}。地面と建物は hole.py の前半をそのまま使う。"""
import json
import sys
from pathlib import Path

A_ = sys.argv[sys.argv.index("--") + 1:]
SRC = Path(A_[0]).parents[1] / "three" / "vshort" / "hole.py"
src = SRC.read_text(encoding="utf-8")
exec(compile(src[:src.index("# ---- 管と刃 ----")], str(SRC), "exec"))     # 質感・断面・地上(R, DEEP, box, cyl, pbr, flat … もここから)
SHOTS = json.loads(Path(A_[5]).read_text(encoding="utf-8"))["shots"]
cy, PL, NP = .62, 4.6, 11                                        # 管の y・1 本の長さ・本数
iron = pbr("rusty_metal_02", .55, (.62, .56, .52), .35, .75)
yellow = flat("bitpaint", (.78, .43, .04), .36, .35)
toothm = flat("tooth", (.80, .81, .82), .2, 1.0)


def ease(u):
    u = min(max(u, 0), 1)
    return u * u * (3 - 2 * u)


def lerp(a, b, u):
    return tuple(p + (q - p) * u for p, q in zip(a, b))


def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    sc.collection.objects.link(o)
    o.parent, o.location = parent, loc
    return o


def piece(name, mat, joint, r=.40):
    """管 1 本。原点は上の端、下へ PL。"""
    e = empty(name)
    for z_, h, r1, r2, mt in ((-PL / 2, PL, r, None, mat), (-.45, .8, r * 1.34, None, joint), (-.95, .22, r, r * 1.34, joint), (-PL + .22, .44, r * 1.26, None, joint), (-PL + .54, .2, r * 1.26, r, joint)):
        cyl((0, 0, z_), r1, h, mt, 44, r2, e)
    return e


def show(o, on):
    for q in [o] + list(o.children_recursive):
        q.hide_render = not on


jst = flat("joint", (.33, .33, .34), .4, 1.0)
IR = [piece(f"i{k}", iron, jst) for k in range(NP)]
AL = [piece(f"a{k}", alu, steel) for k in range(NP)]
RACK = [piece(f"r{k}", alu, steel, .27) for k in range(12)]


def torn(flip):
    """ちぎれた端。ぎざぎざの筒。"""
    v, f = [], []
    n = 64
    rng = random.Random(8 if flip else 3)
    jag = [rng.uniform(.0, .55) + .25 * math.sin(k * .6 + flip) for k in range(n)]
    for ring in range(7):
        u = ring / 6
        for k in range(n):
            a = 2 * math.pi * k / n
            r = .40 * (1 - .22 * ease(u)) * (1 + .03 * math.sin(k * 5))
            v.append((r * math.cos(a), r * math.sin(a), (u * 1.15 + jag[k] * u ** 3) * (1 if flip else -1)))
    for ring in range(6):
        for k in range(n):
            q = [ring * n + k, ring * n + (k + 1) % n, (ring + 1) * n + (k + 1) % n, (ring + 1) * n + k]
            f.append(q if flip else q[::-1])
    o = mesh("torn", v, f, iron)
    m_ = o.modifiers.new("s", "SOLIDIFY")
    m_.thickness = .09
    e = empty("tornE")
    o.parent = e
    cyl((0, 0, -2.0 if flip else 2.0), .40, 4.0, iron, 44, None, e)
    cyl((0, 0, -4.0 if flip else 4.0), .54, 1.0, jst, 44, None, e)
    if flip:                                                     # 下は、つながった長い管
        cyl((0, 0, -16), .40, 24, iron, 44, None, e)
    else:
        cyl((0, 0, 14), .40, 20, iron, 44, None, e)
    return e


TOP, LOW = torn(0), torn(1)
neck = empty("neck")
cyl((0, 0, 0), .40, 2.6, iron, 44, None, neck)
fire = flat("spark", (1, .30, .03), .5, 0, 7)
SPK = []
for k in range(70):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.015)
    o = bpy.context.object
    o.data.materials.append(fire)
    o.scale = (.7, .7, 5)
    SPK.append((o, random.uniform(0, 6.28), random.uniform(1.2, 6.5), random.uniform(-2.5, 5), random.uniform(.18, .5)))

# ---- 刃 ----
BIT = empty("bit")
ro = empty("rot", BIT)
cyl((0, 0, 2.45), .62, 1.4, yellow, 48, None, ro)
cyl((0, 0, 1.5), .62, .6, yellow, 48, .90, ro)
cyl((0, 0, 3.3), .44, .5, steel, 48, None, ro)
AX, TEETH = [], []
for k in range(3):
    e = empty("arm", ro)
    e.rotation_euler = (0, 0, k * 2 * math.pi / 3)
    leg = box((0, 0, 0), (.34, .62, 1.75), yellow, .12)
    leg.parent, leg.location, leg.rotation_euler = e, (.86, 0, .86), (0, .06, 0)
    w_ = empty("wheel", e, (.50, 0, .40))
    w_.rotation_euler = (0, math.radians(-62), 0)
    ax = empty("axle", w_)
    AX.append(ax)
    cyl((0, 0, 0), .50, .62, steel, 40, .16, ax)
    cyl((0, 0, -.33), .30, .08, jst, 32, None, ax)
    for row, (rr, zz, n) in enumerate(((.50, -.20, 15), (.38, .03, 12), (.25, .25, 8))):
        for q in range(n):
            an = 2 * math.pi * q / n + row * .2
            th = cyl((rr * math.cos(an), rr * math.sin(an), zz), .078, .30, toothm, 10, .030, ax)
            th.rotation_euler = (0, math.radians(72), an)
            TEETH.append(th)
rockm = pbr("dark_rock", .9, (1.7, 1.45, 1.3), .6)
CHIP = []
for k in range(130):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=random.uniform(.03, .11))
    o = bpy.context.object
    for p in o.data.vertices:
        p.co *= random.uniform(.6, 1.25)
    o.data.materials.append(rockm)
    CHIP.append((o, random.uniform(math.pi, 2 * math.pi), random.uniform(.55, 1.0), random.uniform(.9, 2.0), random.random()))

# ---- 光・かすみ(hole.py と同じ)とカメラ ----
g0, g1 = src.index("# ---- 光 ----"), src.index("# ---- カメラ ----")
exec(compile(src[g0:g1], str(SRC), "exec"))
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.sensor_fit, cam.data.sensor_height, cam.data.lens = "VERTICAL", 36, 34
key = bpy.data.objects.new("key", bpy.data.lights.new("key", "AREA"))
sc.collection.objects.link(key)
key.data.size, key.data.color, key.parent, key.location = 5, (1, .95, .88), cam, (-5, 5, 0)
key.rotation_euler = (math.radians(-22), math.radians(-22), 0)
sc.view_settings.view_transform = "AgX"
MZ = -17.0                                                       # ちぎれる深さ


def look(p, q, lens, power):
    cam.location = p
    cam.rotation_euler = (Vector(q) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens, key.data.energy = lens, power


def string(parts, off=0.0, top=.6):
    """つながった管の列。off だけ上へずらし、地面より上に出た分は塔の中なのでかくす。"""
    for k, o in enumerate(parts):
        z_ = top - PL * k + off
        o.location, o.rotation_euler = (0, cy, z_), (0, 0, 0)
        show(o, z_ - PL < 1.0)


def pose(n):
    t = (n - 1) / 30
    k = max(i for i, (a, _) in enumerate(SHOTS) if t >= a - 1e-6 or i == 0)
    a, b = SHOTS[k]
    u, s = min(1, (t - a) / (b - a)), t - a
    for o in IR + AL + RACK + [TOP, LOW, neck, BIT]:
        show(o, False)
    for o, *_ in SPK + CHIP:
        o.hide_render = True
    glow.data.energy = 0
    if k == 0:                                                   # 鉄の管が下りていく。カメラは空から管の先を追って地面の中へ
        dz = 45 * (1 - ease(u * 1.02)) ** 1.0
        string(IR, dz)
        tip = min(.6 - PL * NP + dz, 0)
        e = ease(u)
        p = lerp((22, -30, 26), (7.5, -13.5, max(tip, -19) + 3.5), e)
        look(p, lerp((0, 3, 9), (0, .4, max(tip, -19)), ease(u * 1.15)), 32, 620 * e)
    elif k == 1:                                                 # のびて、ちぎれて、下が落ちる
        cut = .56
        q = max(0, (u - cut)) * (b - a)
        shake = .05 * math.sin(s * 71) * math.exp(-q * 5) * (u > cut) + .012 * math.sin(s * 47) * min(1, u / cut) * (u <= cut)
        if u <= cut:
            st = (u / cut) ** 2.2
            for k_, o in enumerate(IR):
                o.location = (shake, cy, MZ + 1.3 + PL * (3 - k_) + (0 if k_ < 3 else 0))
                show(o, k_ != 3 and k_ < 8)
                if k_ > 3:
                    o.location.z -= .55 * st
            show(neck, True)
            neck.location, neck.scale = (shake, cy, MZ + .0 - .28 * st), (1 - .30 * st, 1 - .30 * st, 1 + .22 * st)
            for z_, o in ((MZ + 1.3, TOP),):
                pass
            show(TOP, True)
            show(LOW, True)
            TOP.location, LOW.location = (shake, cy, MZ + 1.05), (shake, cy, MZ - 1.2 - .55 * st)
            for o in IR:
                show(o, False)
        else:
            show(TOP, True)
            show(LOW, True)
            TOP.location = (shake * 3, cy, MZ + .55 + .55 * math.exp(-q * 3) * abs(math.cos(q * 13)) + .3 * ease(q * 4))
            LOW.location = (.10 * min(1, q * 2), cy - .05, MZ - 1.0 - 9.0 * q * q)
            LOW.rotation_euler = (.015 * min(1, q * 3), .02 * min(1, q * 3), .25 * q)
        for o, an, v, vz, life in SPK:
            if .02 < q < life:
                o.hide_render = False
                o.location = (v * q * math.cos(an), cy - .4 - abs(v * q * math.sin(an)) * .8, MZ - .2 + vz * q - 4.9 * q * q)
                o.rotation_euler = Vector((v * math.cos(an), -abs(v * math.sin(an)) * .8, vz - 9.8 * q)).to_track_quat("Z", "Y").to_euler()
        glow.location, glow.data.energy = (0, -.9, MZ - .2), 500 * math.exp(-q * 7) * (u > cut)
        look((-4.6 + 2.6 * u + shake * 2, -8.6 + 1.6 * ease(u / cut) - 1.0 * ease(q * 1.5), MZ + 2.2 - 1.6 * u), (0, .5, MZ - .3 - 1.1 * ease(q)), 34, 420)
    elif k == 2:                                                 # アルミの管が、横から来て、回りながらつながる
        z0 = MZ + 9.2
        for k_, o in enumerate(AL):
            st = k_ * .30 - .55
            w_ = ease((s - st) / .55)
            if w_ <= 0:
                continue
            show(o, True)
            far = 1 - w_
            o.location = ((9 if k_ % 2 else -9) * far, cy - 7 * far ** 1.4 * (far > 0), z0 - PL * k_ - .7 * (1 - ease((s - st - .4) / .3)))
            o.rotation_euler = (0, (.9 if k_ % 2 else -.9) * far, 5 * (1 - ease((s - st - .2) / .55)))
        zf = z0 - 2.0 - PL * max(0, (s - .1) / .30 - .6) * .72
        look((5.4 - 2.4 * u, -13.0, zf + 2.6), (0, .4, zf - 1.2), 32, 620)
    elif k == 3:                                                 # 刃が岩をけずり、歯がすり減る
        zb = DEEP + .10
        show(BIT, True)
        BIT.location = (0, cy, zb)
        for k_, o in enumerate(AL):
            o.location, o.rotation_euler = (0, cy, zb + 3.4 + PL * (k_ + 1)), (0, 0, s * 1.9)
            show(o, k_ < 5)
        ro.rotation_euler = (0, 0, math.pi / 2 + .12 + 1.9 * (s - (b - a)))
        for ax_ in AX:
            ax_.rotation_euler = (0, 0, -s * 10.5)
        wear = ease((u - .35) / .5)
        for th in TEETH:
            th.scale = (1 - .3 * wear, 1 - .3 * wear, 1 - .72 * wear)
        c0, c1 = (.80, .81, .82), (.36, .20, .12)
        toothm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lerp(c0, c1, wear), 1)
        toothm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .2 + .5 * wear
        for o, an, r0, per, ph in CHIP:
            v = (s / per + ph) % 1
            o.hide_render = False
            o.location = (r0 * math.cos(an) * (.7 + .5 * v), cy + r0 * .75 * math.sin(an) * (.7 + .6 * v), zb + .05 + 4.4 * v)
            o.rotation_euler = (v * 9, v * 7, an)
            o.scale = (min(1, (1 - v) * 5, v * 9),) * 3
        glow.location, glow.data.energy = (0, -.8, zb + .2), 150 + 40 * math.sin(s * 23)
        e = ease(u)
        look((-5.0 + 6.4 * e, -9.6 + 3.2 * e, zb + 3.6 - 2.3 * e), (0, .5, zb + 1.7 - 1.0 * e), 36 + 8 * e, 420)
    else:                                                        # 引き上げて、塔の横へ立てかける
        off = 40 * u ** 1.25
        string(AL, off, top=.6)
        nr = 12 * u * 1.08
        for k_, o in enumerate(RACK):
            w_ = ease((nr - k_) / 1.0)
            if w_ <= 0:
                continue
            show(o, True)
            o.scale = (1, 1, 2.2)
            o.location = lerp((0, 1.4, 17), (3.1 + .58 * k_, .8, 10.0), w_)
            o.rotation_euler = (0, -.06 - .5 * (1 - w_), 0)
        look(lerp((10.5, -19, 1.5), (15, -27, 9), ease(u)), lerp((1.2, 1, -1.5), (2.6, 1, 4.0), ease(u)), 34, 520 * (1 - .5 * u))


# ---- 書き出し ----
h0 = src.index("# ---- 書き出し ----")
tail = src[h0:].replace("sc.frame_set(n)", "pose(n)")
sys.argv = sys.argv[:sys.argv.index("--") + 1] + A_
exec(compile(tail, str(SRC), "exec"))
