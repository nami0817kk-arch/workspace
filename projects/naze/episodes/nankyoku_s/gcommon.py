"""南極のショート 2 本で共通の舞台(three/vshort/base.py の中で exec される。bpy・box・cyl・flat・show・look・sun・glow・cam・key・ease・lerp が使える)。
地球儀(NASA Blue Marble の写真)・球面の最短の道の糸・飛行機・平らな地図・空港の輪。大きさは目安の想像図。"""
import math

from mathutils import Matrix, Vector

_D = SCENE.replace("\\", "/").rsplit("/", 1)[0]
_w = bpy.data.worlds["w"]
_bg = _w.node_tree.nodes["Background"]
for _l in list(_w.node_tree.links):
    if _l.to_node == _bg:
        _w.node_tree.links.remove(_l)
_bg.inputs[0].default_value, _bg.inputs[1].default_value = (.004, .008, .02, 1), 1.0
sun.data.energy = 5.0
sun.rotation_euler = (math.radians(58), 0, math.radians(-30))
R = 5.0
CITY = {"パース": (-31.94, 115.97), "ブエノスアイレス": (-34.82, -58.54), "シドニー": (-33.95, 151.18), "ウシュアイア": (-54.84, -68.31),
        "ホバート": (-42.84, 147.51), "クライストチャーチ": (-43.49, 172.53), "ケープタウン": (-33.97, 18.60), "フォークランド": (-51.82, -58.45)}


def P(lat, lon, h=1.0):
    la, lo = math.radians(lat), math.radians(lon)
    return Vector((math.cos(la) * math.cos(lo), math.cos(la) * math.sin(lo), math.sin(la))) * R * h


def gc(a, b, n=160, h=1.012):
    A_, B_ = P(*a).normalized(), P(*b).normalized()
    w = math.acos(max(-1, min(1, A_.dot(B_))))
    return [((A_ * math.sin((1 - t) * w) + B_ * math.sin(t * w)) / math.sin(w)) * R * h for t in [i / (n - 1) for i in range(n)]]


def dest(la, lo, brg, dkm):
    d = dkm / 6371.0
    la1, lo1, b = math.radians(la), math.radians(lo), math.radians(brg)
    la2 = math.asin(math.sin(la1) * math.cos(d) + math.cos(la1) * math.sin(d) * math.cos(b))
    lo2 = lo1 + math.atan2(math.sin(b) * math.sin(d) * math.cos(la1), math.cos(d) - math.sin(la1) * math.sin(la2))
    return math.degrees(la2), math.degrees(lo2)


def _earth(sphere):
    m = bpy.data.materials.new("earth" + str(sphere))
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = .85
    im = nt.nodes.new("ShaderNodeTexImage")
    im.image = bpy.data.images.load(_D + "/earth.jpg", check_existing=True)
    im.extension = "EXTEND"
    if sphere:
        co, sp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(co.outputs["Object"], sp.inputs[0])

        def mth(op, a, bv=None, val=None):
            n = nt.nodes.new("ShaderNodeMath")
            n.operation = op
            for i, x in enumerate((a, bv)):
                if x is None:
                    continue
                if isinstance(x, (int, float)):
                    n.inputs[i].default_value = x
                else:
                    nt.links.new(x, n.inputs[i])
            return n.outputs[0]
        lon = mth("ARCTAN2", sp.outputs[1], sp.outputs[0])
        u = mth("ADD", mth("DIVIDE", lon, 2 * math.pi), .5)
        v = mth("ADD", mth("DIVIDE", mth("ARCSINE", mth("DIVIDE", sp.outputs[2], R)), math.pi), .5)
        cb = nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(u, cb.inputs[0])
        nt.links.new(v, cb.inputs[1])
        nt.links.new(cb.outputs[0], im.inputs[0])
    nt.links.new(im.outputs[0], b.inputs["Base Color"])
    nt.links.new(im.outputs[0], b.inputs["Emission Color"])        # 影の側も見えるように
    b.inputs["Emission Strength"].default_value = .55
    return m


bpy.ops.mesh.primitive_uv_sphere_add(radius=R, segments=128, ring_count=64, location=(0, 0, 0))
GLOBE = bpy.context.object
bpy.ops.object.shade_smooth()
GLOBE.data.materials.append(_earth(True))

# 平らな地図(横が経度・縦が緯度)。縦長の画面に合わせ、経度が上下に走るよう 90 度回す
FM = empty("flatmap", None, (200, 0, 0))
FM.rotation_euler = (0, 0, math.radians(90))
bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 0))
FPLANE = bpy.context.object
FPLANE.scale = (40, 20, 1)
FPLANE.data.materials.append(_earth(False))
FPLANE.parent = FM
FS = 40.0 / 360.0                                                # 1度あたりの長さ


def FP(lat, lon, z=.05):
    return Vector((lon * FS, lat * FS, z))


def tube(name, pts, rad, col, emit=2.5, parent=None, cyc=False):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution = "3D", rad, 2
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for q, v in zip(sp.points, pts):
        q.co = (v.x, v.y, v.z, 1)
    sp.use_cyclic_u = cyc
    o = bpy.data.objects.new(name, cu)
    sc.collection.objects.link(o)
    o.data.materials.append(flat(name, col, .4, 0, emit))
    o.parent = parent
    return o


def dot(name, p, rad, col, parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=rad, segments=24, ring_count=12, location=p)
    o = bpy.context.object
    o.data.materials.append(flat(name, col, .3, 0, 1.5))
    o.parent = parent
    return o


YEL_, ORG_, RED_, CYAN_ = (1, .62, .0), (1, .2, .02), (1, .05, .02), (.1, .55, 1)
_PA, _BU = CITY["パース"], CITY["ブエノスアイレス"]
ROUTE = tube("route", gc(_PA, _BU), .06, YEL_, .9)
FLAT_LINE = tube("fline", [FP(*_PA), FP(*_BU)], .14, ORG_, .9, FM)
_g = gc(_PA, _BU, 240, 1.0)
FLAT_ARC = tube("farc", [FP(math.degrees(math.asin(v.z / R)), math.degrees(math.atan2(v.y, v.x))) for v in _g], .14, YEL_, .9, FM)
DOT = {n: dot("d_" + n, P(*CITY[n], 1.012), .13, (1, 1, 1)) for n in ("パース", "ブエノスアイレス")}
FDOT = {n: dot("fd_" + n, FP(*CITY[n]), .3, (1, 1, 1), FM) for n in ("パース", "ブエノスアイレス")}
POLE = dot("pole", P(-90, 0, 1.01), .16, RED_)
ARIA = dot("aria", P(-90, 0, 1.01), .001, RED_)

# 飛行機(白い胴・翼・尾翼。前が +x)
PL = empty("plane")
_wh = flat("plane", (.95, .95, .98), .4, .1, .15)
_b = cyl((0, 0, 0), .075, .9, _wh, 16, parent=PL)
_b.rotation_euler = (0, math.pi / 2, 0)
for _x, _s in ((.0, (.22, 1.0, .02)), (-.38, (.12, .36, .02))):
    _o = box((_x, 0, 0), _s, _wh, 0)
    _o.parent = PL
_t = box((-.4, 0, .1), (.14, .02, .22), _wh, 0)
_t.parent = PL
for _o in (PL,) + tuple(PL.children):
    _o.hide_render = True


def place(o, p, tg):
    up = p.normalized()
    fw = (tg - up * tg.dot(up)).normalized()
    sd = up.cross(fw)
    o.matrix_world = Matrix(((fw.x, sd.x, up.x, p.x), (fw.y, sd.y, up.y, p.y), (fw.z, sd.z, up.z, p.z), (0, 0, 0, 1)))


RINGS = []


def rings(centers, km, col=CYAN_):
    """空港の輪を km で作り直す(0 なら消す)。"""
    for o in RINGS:
        bpy.data.objects.remove(o, do_unlink=True)
    RINGS.clear()
    if km < 30:
        return
    for n in centers:
        la, lo = CITY[n]
        pts = [P(*dest(la, lo, b, km), 1.01) for b in range(0, 361, 6)]
        RINGS.append(tube("ring" + n, pts, .05, col, 1.4, cyc=True))
        RINGS.append(dot("rd" + n, P(la, lo, 1.012), .12, (1, 1, 1)))


def hide_all():
    for o in [GLOBE, ROUTE, POLE, ARIA, FM, FLAT_LINE, FLAT_ARC, PL] + list(DOT.values()) + list(FDOT.values()) + RINGS:
        show(o, False)
    ROUTE.data.bevel_factor_end = 1
    FLAT_ARC.data.bevel_factor_end = 1
    FLAT_LINE.data.bevel_factor_end = 1


def globe_cam(u, a, b):
    """a, b = (緯度, 経度, 距離, レンズ)。地球儀の中心を見ながら、緯度・経度の上空へ回りこむ。"""
    e = ease(u)
    la, lo, d, ln = (a[i] + (b[i] - a[i]) * e for i in range(4))
    p = P(la, lo, 1.0).normalized() * d
    look(p, (0, 0, 0), ln, 700)
    key.data.energy = 900


def flat_cam(u, a, b):
    """a, b = (地図の上での縦(経度)・横(緯度)の真ん中, 高さ, レンズ)。真上から見る。"""
    e = ease(u)
    lo, la, h, ln = (a[i] + (b[i] - a[i]) * e for i in range(4))
    c = Vector((200, 0, 0)) + Vector((-la * FS, lo * FS, 0))        # 90 度回したので、緯度が -x・経度が +y
    look((c.x, c.y, h), (c.x, c.y, 0), ln, 600)
    key.data.energy = 600
