"""排水管の場面。管はすきとおって見え、水は道のりの a〜b にだけ入る(Pipe.put)。洗面器の底が (0, z=TOP)、右が壁か床。"""
kit()
SP = RNG.random((400, 6))
porc, chrome, ring_ = flat("porc", (.90, .91, .92), .12), flat("chrome", (.70, .73, .76), .14, 1), flat("ringm", (.55, .60, .64), .25, .8)
pipem, wat, wat2 = alpha("pipem", (.80, .92, 1), .17, .12, .06), flat("wat", (.02, .26, .62), .08, 0, .22), alpha("wat2", (.03, .30, .66), .80, .15, .06)
cabm, wallt, floorw = flat("cabm", (.50, .30, .15), .6), flat("wallt", (.55, .68, .70), .5), flat("floorw", (.30, .18, .10), .7)
stink = soft("stink", (.42, .62, .06), .42, .8)
oilm, hairm, lidm = flat("oilm", (.62, .42, .05), .35), flat("hairm", (.02, .012, .01), .6), glowm("lidm", (.05, .45, 1), 1.6)
gear, wooda, skinl = flat("gear", (.85, .55, .12), .3, .9), flat("wooda", (.35, .18, .08), .6), flat("skinl", (.80, .52, .34), .6)
cardm, inkm, sewm = flat("cardm", (.93, .92, .86), .6), flat("inkm", (.75, .10, .06), .5), flat("sewm", (.26, .15, .10), .9)
TOP, R0, RWAT = 4.2, .42, .345                                      # 管の上のはし・管の太さ・水の太さ
LV = 2.05                                                        # ふたの水の高さ


# ---- 管の道 ----
def seg(p, q, n=16):
    return [tuple(np.array(p) + (np.array(q) - np.array(p)) * t) for t in np.linspace(0, 1, n)]


def bow(c, r, a, b, n=26):
    return [(c[0] + r * math.cos(t), c[1] + r * math.sin(t)) for t in np.linspace(a, b, n)]


U_ = lambda z=1.0: seg((0, TOP), (0, z)) + bow((.8, z), .8, PI, 2 * PI)[1:]
PATHS = dict(
    st=seg((0, TOP), (0, -3.2), 60),
    s=U_() + seg((1.6, 1.0), (1.6, 2.0))[1:] + bow((2.4, 2.0), .8, PI, 0)[1:] + seg((3.2, 2.0), (3.2, -3.2), 40)[1:],
    p=U_() + seg((1.6, 1.0), (1.6, 1.9))[1:] + bow((2.3, 1.9), .7, PI, PI / 2)[1:] + seg((2.3, 2.6), (6.5, 2.6), 40)[1:],
    deep=U_(-1.6) + seg((1.6, -1.6), (1.6, 1.9), 30)[1:] + bow((2.3, 1.9), .7, PI, PI / 2)[1:] + seg((2.3, 2.6), (6.5, 2.6), 40)[1:],
)
PATHS["w"] = U_() + seg((1.6, 1.0), (1.6, 1.7))[1:] + bow((2.2, 1.7), .6, PI, 0)[1:] + seg((2.8, 1.7), (2.8, -.6), 20)[1:] + bow((3.6, -.6), .8, PI, 2 * PI)[1:] + seg((4.4, -.6), (4.4, .2))[1:] + bow((5.0, .2), .6, PI, PI / 2)[1:] + seg((5.0, .8), (8, .8))[1:]


class Pipe:
    N = 90

    def __init__(self, key, m=None):
        P = self.P = [Vector((x, 0, z)) for x, z in PATHS[key]]
        self.L = [0.0]
        for a, b in zip(P, P[1:]):
            self.L.append(self.L[-1] + (b - a).length)
        self.len = self.L[-1]
        self.o = reg(tube("pipe" + key, [tuple(p) for p in P], R0, m or pipem, 6))
        self.o.data.use_fill_caps = False
        self.rims = []
        for d in (0.02, self.len - .02):
            e = reg(tube("rim", [tuple(self.at(d) - self.dir(d) * .06), tuple(self.at(d) + self.dir(d) * .06)], R0 + .05, ring_, 6))
            self.rims.append(e)
        self.w = [reg(tube("pw", [(0, 0, 0)] * Pipe.N, RWAT, wat, 6)) for _ in range(2)]
        # 1 回目の谷で、水面が LV になる所
        self.a0 = TOP - LV
        k = next((i for i, p in enumerate(P) if p.x > 1.55 and p.z >= LV - .02), 0)      # まっすぐな管には谷が無い
        self.b0 = self.L[k]

    def at(self, d):
        d = min(max(d, 0), self.len - 1e-6)
        i = max(0, int(np.searchsorted(self.L, d)) - 1)
        t = (d - self.L[i]) / max(1e-9, self.L[i + 1] - self.L[i])
        return self.P[i].lerp(self.P[i + 1], t)

    def dir(self, d):
        return (self.at(d + .02) - self.at(d - .02)).normalized()

    def put(self, *segs, dx=0.0):
        """segs = (a, b) の水。2 つまで。"""
        show(self.o, True)
        self.o.location.x = dx
        for r in self.rims:
            show(r, True)
            r.location.x = dx
        for o, (a, b) in zip(self.w, segs):
            if b - a < .05:
                continue
            show(o, True)
            o.location.x = dx
            o.data.splines[0].points.foreach_set("co", [q for t in np.linspace(a, b, Pipe.N) for q in (*self.at(t), 1)])

    def seal(self, k=1.0, dx=0.0):
        """ふたの水。k=量(1 で満ちた形、0 で空)。"""
        m = (self.a0 + self.b0) / 2
        self.put((m + (self.a0 - m) * k, m + (self.b0 - m) * k), dx=dx)


ST, SS, PP, DD = Pipe("st"), Pipe("s"), Pipe("p"), Pipe("deep")
WW = Pipe("w")
CHR = reg(tube("chr", [(x, 0, z) for x, z in PATHS["p"]], R0, chrome, 6))
CHRR = reg(empty("chrr"))
for z in (3.9, 2.0, 1.2):
    for x in ((0,) if z > 2 else (0, 1.6)):
        cyl((x, 0, z), R0 + .10, .22, chrome, 40, None, CHRR)

# ---- 洗面器(手前半分を切った形)・蛇口・棚・壁 ----
SINK = reg(empty("sink"))
lathe("bas", [(R0, 0), (.60, .04), (1.35, .30), (1.85, .85), (2.0, 1.45), (2.35, 1.50), (2.35, 1.62), (1.85, 1.60), (1.68, .95), (1.25, .46), (.55, .20), (R0 - .06, .16), (R0 - .06, 0)], porc, 72, 0, PI).parent = SINK
SINK.location = (0, 0, TOP - .05)
BASW = reg(empty("basw"))
TAP = reg(empty("tap"))
tube("tp", [(0, 1.75, 1.6), (0, 1.75, 3.1), (0, 1.6, 3.5), (0, 1.2, 3.65), (0, .75, 3.55), (0, .55, 3.2)], .16, chrome, 5).parent = TAP
cyl((0, 1.75, 1.7), .30, .22, chrome, 32, None, TAP)
box((.0, 1.95, 3.35), (.12, .5, .10), chrome, .03).parent = TAP
TAP.location = SINK.location
WALLP = reg(box((0, 2.9, 3), (16, .3, 22), wallt, 0))
STREAM = reg(cyl((0, 0, 0), 1, 1, wat, 24))
_bp = [(.42, .16), (.55, .22), (1.25, .47), (1.66, .95), (1.84, 1.45)]
BW_ = reg(lathe("bw", [(0, 0), (1, 0), (1, 1), (0, 1)], wat2, 56, 0, PI))
_nb = len(BW_.data.vertices)


def basin(h):
    """洗面器の水。h=0〜1。手前は切り口。"""
    if h < .02:
        return
    show(BW_, True)
    z1 = .18 + 1.15 * h
    rs = [(0, .17)] + [(r - .01, z) for r, z in _bp if z < z1] + [(float(np.interp(z1, [z for _, z in _bp], [r for r, _ in _bp])) - .01, z1), (0, z1)]
    while len(rs) < 4:
        rs.insert(1, rs[1])
    if len(rs) > 4:                                              # 4 点の形にまとめる(底・中ほど・水ぎわ)
        rs = [rs[0], rs[len(rs) // 2], rs[-2], rs[-1]]
    v = []
    for r, z in rs:
        for k in range(57):
            a = PI * k / 56
            v += [r * math.cos(a), r * math.sin(a), z + TOP - .05]
    BW_.data.vertices.foreach_set("co", v)
    BW_.data.update()


def sink(h=0.0, tap=False, wall=True, run_=0.0):
    show(SINK, True)
    show(TAP, True)
    show(WALLP, wall)
    basin(h)
    if tap:
        show(STREAM, True)
        z0, z1 = TOP + 3.1, TOP + (.2 if h < .02 else .18 + 1.15 * h)
        STREAM.location, STREAM.scale = (0, .52, (z0 + z1) / 2), (.13, .13, z0 - z1)


SMELL = pool(60, stink, 3, False)


def smell(s, pipe, a, b, n=40, i0=0, rate=.45, k=1.0, out=0.0):
    """管の中を、道のりの a から b(上流)へ昇るにおい。out>0 なら管の口から外へも広がる。"""
    for i in range(n):
        q = SP[i + i0]
        t = (q[0] + s * rate * (.7 + .6 * q[1])) % 1
        d = a + (b - a) * min(1, t * (1 + out))
        p = pipe.at(d)
        ex = max(0, t * (1 + out) - 1)
        put(SMELL[i + i0], (p.x + pipe.o.location.x + (q[2] - .5) * (.4 + 5 * ex), p.y - .1 + (q[3] - .5) * (.3 + 2 * ex), p.z + (q[4] - .5) * .2 + 3.2 * ex), k * (.20 + .16 * q[5] + .5 * ex) * min(1, t * 6))


# ---- 小物 ----
MAN = Man(flat("coatb", (.12, .07, .20), .7), flat("hatb", (.07, .04, .025), .8), False)
CLOCK = reg(empty("clock"))
box((0, 0, 1.35), (1.1, .55, 2.7), wooda, .05).parent = CLOCK
box((0, 0, 3.15), (1.35, .62, 1.15), wooda, .05).parent = CLOCK
cyl((0, -.32, 3.15), .46, .06, white, 56, None, CLOCK).rotation_euler = (PI / 2, 0, 0)
HANDS = empty("hands", CLOCK, (0, -.37, 3.15))
box((0, 0, .17), (.05, .02, .36), blackm, 0).parent = HANDS
HANDS2 = empty("hands2", CLOCK, (0, -.39, 3.15))
box((0, 0, .12), (.06, .02, .26), blackm, 0).parent = HANDS2
box((0, -.29, 1.35), (.6, .03, 1.7), blackm, .02).parent = CLOCK
PEND = empty("pend", CLOCK, (0, -.33, 2.1))
prisms("pr", [((0, 0, 0), (0, 0, -1.0), .02)], brass_ := flat("brassy", (.90, .60, .14), .2, 1)).parent = PEND
cyl((0, 0, -1.05), .17, .05, brass_, 40, None, PEND).rotation_euler = (PI / 2, 0, 0)


def cog(r, n, m):
    e = reg(empty("cog"))
    cyl((0, 0, 0), r, .16, m, 56, None, e).rotation_euler = (PI / 2, 0, 0)
    for i in range(n):
        a = 2 * PI * i / n
        o = box((r * 1.08 * math.cos(a), 0, r * 1.08 * math.sin(a)), (r * .20, .16, 2.4 * r / n), m, .01)
        o.rotation_euler, o.parent = (0, -a, 0), e
    return e


COG = [cog(.62, 16, gear), cog(.38, 10, chrome), cog(.30, 8, gear)]
CARD = reg(empty("card"))
box((0, 0, 0), (1.0, .03, 1.48), cardm, .01).parent = CARD
box((-.32, -.02, .54), (.22, .01, .26), inkm, 0).parent = CARD
for i in range(5):
    box((.02 + .06 * i, -.02, .62), (.045, .01, .09), inkm, 0).parent = CARD
for i in range(4):
    box((.12, -.02, .2 - .22 * i), (.55, .01, .02), ringm_ := flat("ln", (.6, .6, .58), .8), 0).parent = CARD
BOWL = reg(empty("bowl"))                                        # 昔の便器
lathe("bo", [(.30, 0), (.42, .1), (.95, .75), (1.12, 1.35), (1.25, 1.38), (1.25, 1.5), (1.02, 1.5), (.85, .85), (.30, .2)], porc, 64, 0, PI).parent = BOWL
box((0, 1.6, 1.0), (3.6, .9, 1.1), wooda, .05).parent = BOWL
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.4, .14, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
HAIR = [reg(tube("hair", [(0, 0, 0)] * 30, .018, hairm, 2)) for _ in range(5)]
DROP = pool(24, wat, 2)
OIL = pool(46, oilm, 2)
AIR = pool(22, alpha("airb", (1, .95, .75), .55, .35), 3, False)
CUP = reg(empty("cup"))
lathe("cu", [(0, 0), (.36, 0), (.46, 1.1), (.42, 1.1), (.33, .06), (0, .06)], alpha("cupg", (.85, .95, 1), .32, .2, .05), 48).parent = CUP
CUPW = lathe("cw", [(0, .07), (.33, .07), (.41, .92), (0, .92)], wat, 48)
CUPW.parent = CUP
POUR = reg(tube("pour", [(0, 0, 0)] * 20, .09, wat, 3))
SUIT = reg(empty("suit"))
box((0, 0, .75), (1.1, .5, 1.5), red, .12).parent = SUIT
for x in (-.3, .3):
    box((x, -.26, .75), (.06, .03, 1.3), blackm, 0).parent = SUIT
prisms("sh", [((-.22, 0, 1.5), (-.22, 0, 2.0), .03), ((.22, 0, 1.5), (.22, 0, 2.0), .03), ((-.24, 0, 2.0), (.24, 0, 2.0), .05)], blackm).parent = SUIT
DAYS = [reg(plate("day", .62, .62, .05, .08, white)) for _ in range(12)]
for o in DAYS:
    o.rotation_euler = (PI / 2, 0, 0)
SEW = reg(empty("sew"))                                          # 下水の管(大きい管の断面)
_c = [(1.5 * math.cos(a), 1.5 * math.sin(a)) for a in np.linspace(0, 2 * PI, 49)]
tube("se", [(-6, .9, -4.3), (6, .9, -4.3)], 1.15, sewm, 8).parent = SEW


def before(k, s):
    for p in (ST, SS, PP, DD, WW):
        p.o.location.x = 0


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


# ================ 場面 ================
@sh("d1a")
def _(u, s, d, at):                                              # 洗面器から、下の管へもぐる
    sink(.35, True)
    show(CHR, True)
    show(CHRR, True)
    e = ease(s / 1.2)
    cap((1.8, -10.5 + 1.0 * e, 7.4 - 3.0 * e), (.6, 0, 5.4 - 2.9 * e), 520)


@sh("d1b")
def _(u, s, d, at):                                              # 曲がった所へ寄る
    sink(.35, True)
    show(CHR, True)
    show(CHRR, True)
    e = ease(s / d)
    cap((1.8 - .5 * e, -9.0 + 2.4 * e, 3.6 - 1.0 * e), (.75, 0, 2.2 - .6 * e), 470 - 90 * e)


@sh("d2a")
def _(u, s, d, at):                                              # まっすぐな管。すっと流れる
    studio(CREAM, back=6, z=-3.3)
    sink(.8 * (1 - ease(s / d)), False, False)
    ST.put((0, min(ST.len, ST.len * ease(s / .7) + .1)))
    cap((1.4 - .8 * u, -13.2, 4.0), (0, 0, 1.7), 580)


@sh("d2b")
def _(u, s, d, at):                                              # 曲がった管とならべる
    studio(CREAM, back=6, z=-3.3)
    ST.put((0, 0), dx=-1.9)
    SS.seal(1, dx=.2)
    cap((.9 - .6 * u, -13.6, 2.6), (.4, 0, .8), 580)


@sh("d3a")
def _(u, s, d, at):
    studio(TEAL, back=6, z=-5.6)
    sink(0, False, False)
    ST.put((0, 0))
    show(SEW, True)
    cap((1.2 - .4 * u, -15.0, 2.6), (0, 0, .8), 640)


@sh("d3b")
def _(u, s, d, at):                                              # においが上がって、洗面器からあふれる
    studio(TEAL, back=6, z=-5.6)
    sink(0, False, False)
    ST.put((0, 0))
    show(SEW, True)
    smell(s + 1.2, ST, ST.len, 0, 56, 0, .42, 1, .6)
    e = ease(s / d)
    cap((.8, -15.0, 2.6 + 1.8 * e), (0, 0, .8 + 2.4 * e), 640)


@sh("d4a")
def _(u, s, d, at):                                              # まっすぐな管が、くにゃりと曲がる
    studio(BLUE, back=6, z=-3.3)
    e = ease((s - .5) / .7)
    if e < .02:
        ST.put((0, 0))
    else:
        show(MORPH, True)
        A, B = MA, MB
        MORPH.data.splines[0].points.foreach_set("co", [q for a, b in zip(A, B) for q in (*(a.lerp(b, e)), 1)])
    cap((1.2 - .4 * u, -13.0, 2.6), (.7 * e, 0, .9), 560)


MA = [ST.at(ST.len * t) for t in np.linspace(0, 1, 140)]
MB = [SS.at(SS.len * t) for t in np.linspace(0, 1, 140)]
MORPH = reg(tube("morph", [tuple(p) for p in MA], R0, pipem, 6))
MORPH.data.use_fill_caps = False


@sh("d4b")
def _(u, s, d, at):                                              # 水がたまる
    studio(BLUE, back=6, z=-3.3)
    SS.seal(ease(s / (d * .8)))
    cap((1.8 - .5 * u, -9.6, 2.6), (1.2, 0, 1.3), 460)


@sh("d5a")
def _(u, s, d, at):                                              # 水が、ふた。光る
    studio(GOLD, back=6, z=-3.3)
    SS.seal()
    g = ease((s - at["ふた"] + .1) / .3)
    if g > .02:
        for x in (0, 1.6):
            arrow2((x - .75 * g, -.6, LV + .02), (x + .75 * g, -.6, LV + .02), .05, red)
    cap((1.6 - .5 * u, -8.4, 2.8), (1.0, 0, 1.45), 430)


@sh("d5b")
def _(u, s, d, at):                                              # においが、水で止まる
    studio(GOLD, back=6, z=-3.3)
    SS.seal()
    smell(s + 1.5, SS, SS.len, SS.b0 + .15, 50, 0, .35)
    cap((2.6 - .5 * u, -10.8, 2.4), (1.6, 0, .9), 500)


@sh("d6a")
def _(u, s, d, at):                                              # 深さの矢
    studio(TEAL, back=6, z=-3.3)
    PP.seal()
    g = ease((s - .15) / .5)
    zb = 1.0 - .8 + R0 + .05
    arrow2((-.85, -.4, LV), (-.85, -.4, LV - max(.05, (LV - .62) * g)), .06, yel)
    cap((1.4 - .5 * u, -8.8, 2.4), (.7, 0, 1.3), 430)


@sh("d6b")
def _(u, s, d, at):                                              # はがきをならべる
    studio(TEAL, back=6, z=-3.3)
    PP.seal()
    arrow2((-.85, -.4, LV), (-.85, -.4, .62), .06, yel)
    show(CARD, True)
    e = ease(s / .5)
    CARD.location, CARD.rotation_euler, CARD.scale = (-1.75 - 3 * (1 - e), -.4, 1.335), (0, PI / 2, 0), (1.43, 1.43, 1.43)
    cap((.3 - .5 * u, -9.6, 2.4), (-.1, 0, 1.3), 450)


@sh("d7a")
def _(u, s, d, at):                                              # 時計の歯車
    studio(GOLD, back=6)
    for o, (x, z), r in zip(COG, ((-.55, 2.0), (.52, 2.32), (.02, 2.93)), (1, -1.6, 2.1)):
        show(o, True)
        o.location, o.rotation_euler, o.scale = (x, 0, z), (0, s * 1.6 * r, 0), (1, 1, 1)
    cap((.9 - .6 * u, -7.2, 2.6), (0, 0, 2.25), 380)


@sh("d7b")
def _(u, s, d, at):                                              # 時計職人と、大きな時計
    studio(GOLD, back=6)
    show(CLOCK, True)
    CLOCK.location = (.95, .5, 0)
    HANDS.rotation_euler, HANDS2.rotation_euler = (0, s * .5, 0), (0, 2 + s * .06, 0)
    PEND.rotation_euler = (0, .28 * math.sin(s * 5), 0)
    MAN.put((-.95, 0, 0), .5, 1.45, ((.5, .9), (1.6 + .2 * math.sin(s * 4), .7)), head=(-.12, .15))
    cap((.9 - .7 * u, -9.4, 2.6), (.1, 0, 1.8), 460)


@sh("d8a")
def _(u, s, d, at):                                              # 便器の下に、S の管
    studio(CREAM, back=6, z=-3.3)
    show(BOWL, True)
    BOWL.location = (0, 0, TOP - .1)
    e = ease((s - at["Sの形に"] + .2) / .6)
    if e < .98:
        show(MORPH, True)
        MORPH.data.splines[0].points.foreach_set("co", [q for a, b in zip(MA, MB) for q in (*(a.lerp(b, e)), 1)])
    else:
        SS.seal(ease((s - at["Sの形に"] - .4) / .5))
    cap((1.8 - .6 * u, -14.0, 3.6), (1.0, 0, 1.7), 610)


@sh("d8b")
def _(u, s, d, at):
    studio(CREAM, back=6, z=-3.3)
    SS.seal()
    cap((1.8, -9.4 + .8 * u, 2.4), (1.4, 0, 1.4), 450)


@sh("d8c")
def _(u, s, d, at):                                              # 歯車に、ばつ
    studio(RED, back=6)
    for o, (x, z), r in zip(COG, ((-.55, 2.0), (.52, 2.32), (.02, 2.93)), (1, -1.6, 2.1)):
        show(o, True)
        o.location = (x, 0, z)
    t = ease((s - at["1つも"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (0, -.5 - 2 * (1 - t), 2.35), (1 + .8 * (1 - t),) * 3
    cap((.8 - .6 * u, -7.8, 2.6), (0, 0, 2.3), 400)


@sh("d9a")
def _(u, s, d, at):                                              # いまの洗面台の管にも、同じ
    sink(.2, True)
    PP.put((0, PP.len))
    cap((2.2 - .8 * u, -11.0, 4.2), (.9, 0, 3.2), 540)


@sh("d10a")
def _(u, s, d, at):                                              # S の形。弱点のてっぺん
    studio(BLUE, back=6, z=-3.3)
    SS.seal()
    if s > at["弱点が"]:
        g = ease((s - at["弱点が"]) / .3)
        arrow((2.4, -.6, 4.6), (2.4, -.6, 4.6 - 1.3 * g), .11, red)
    cap((2.4 - .6 * u, -11.0, 3.0), (1.5, 0, 1.5), 500)


@sh("d10b")
def _(u, s, d, at):                                              # 満水の洗面器。栓をぬく
    studio(BLUE, back=6, z=-3.3)
    c = at["一気に"]
    e = ease((s - c) / max(.4, d - c))
    sink(1 - .45 * e, False, False)
    SS.put((0 if s > c else SS.a0, SS.b0 + (SS.len - SS.b0) * ease((s - c) / .5)))
    cap((2.0 - .4 * u, -14.0, 4.6), (1.0, 0, 2.5), 610)


@sh("d11a")
def _(u, s, d, at):                                              # 管いっぱいの水が、ひとつながりで落ちる
    studio(RED, back=6, z=-3.3)
    e = ease(s / d)
    sink(.55 * (1 - ease(e * 1.6)), False, False)
    SS.put((SS.a0 * max(0, e * 1.6 - .6) / 1.0, SS.len))
    for i in range(3):
        t = (s * 1.4 + i / 3) % 1
        p, q = SS.at(SS.b0 + (SS.len - SS.b0) * t * .8), SS.at(SS.b0 + (SS.len - SS.b0) * t * .8 + .5)
        arrow((p.x, -.75, p.z), (q.x, -.75, q.z), .10, yel)
    cap((2.2 - .4 * u, -13.6, 3.8), (1.4, 0, 1.6), 600)


@sh("d11b")
def _(u, s, d, at):                                              # ふたの水まで抜けて、空になる
    studio(RED, back=6, z=-3.3)
    e = ease(s / (d * .55))
    SS.put((SS.a0 + (SS.len - SS.a0) * e, SS.len))
    if e > .9:
        smell(s, SS, SS.len, 0, 50, 0, .6, ease((s - d * .5) / .6), .2)
    cap((2.0 - .4 * u, -11.6, 2.6), (1.4, 0, 1.2), 530)


@sh("d12a")
def _(u, s, d, at):
    sink(.3, True)
    PP.put((0, PP.len))
    show(CHR, False)
    cap((2.4 - .6 * u, -12.4, 5.4), (.6, 0, 4.0), 580)


@sh("d12b")
def _(u, s, d, at):                                              # 横へぬける
    studio(TEAL, back=6, z=-3.3)
    PP.seal()
    g = ease((s - at["ぬける"] + .2) / .5)
    if g > .05:
        arrow((2.4, -.8, 3.4), (2.4 + 1.8 * g, -.8, 3.4), .11, yel)
    cap((2.6 - .6 * u, -10.8, 2.8), (1.7, 0, 1.8), 500)


@sh("d13a")
def _(u, s, d, at):
    studio(CREAM, back=6, z=-3.3)
    PP.seal()
    cap((1.8, -9.8 + .8 * u, 2.6), (1.2, 0, 1.5), 460)


def hair(k=1.0):
    """水から出て、右の管のふちをこえて垂れる髪の毛。"""
    for i, o in enumerate(HAIR):
        show(o, k > .03)
        a, b = PP.b0 - .9, PP.b0 + 1.9
        o.data.splines[0].points.foreach_set("co", [q for t in np.linspace(0, 1, 30) for p in [PP.at(a + (b - a) * t * k)] for q in (p.x + .05 * math.sin(t * 9 + i * 2) + (i - 2) * .05, -.30 + .05 * i, p.z - .20 * t + .04 * math.cos(t * 7 + i), 1)])


@sh("d13b")
def _(u, s, d, at):                                              # 髪の毛がひっかかる
    studio(CREAM, back=6, z=-3.3)
    PP.seal()
    hair(ease(s / (d * .7)))
    cap((2.2 - .3 * u, -7.4, 2.9), (1.6, 0, 2.0), 400)


@sh("d13c")
def _(u, s, d, at):                                              # つたって、しずくが逃げる
    studio(CREAM, back=6, z=-3.3)
    PP.seal(1 - .45 * ease(s / d))
    hair()
    for i in range(12):
        t = (i / 12 + s * .5) % 1
        p = PP.at(PP.b0 - .3 + 2.6 * t)
        put(DROP[i], (p.x + .06 * math.sin(i), -.34, p.z - .22 * t), .055)
    cap((2.2 - .3 * u, -7.8, 2.8), (1.7, 0, 1.8), 410)


@sh("d14a")
def _(u, s, d, at):                                              # 日めくりが増える
    studio(GOLD, back=6, z=-3.3)
    PP.seal()
    for i, o in enumerate(DAYS):
        t = ease((s - .08 * i) / .2)
        show(o, t > .02)
        o.location, o.scale = (-.85 + .74 * (i % 4) + .3, -.2, 5.4 - .74 * (i // 4)), (t, t, 1)
    cap((1.4 - .5 * u, -12.0, 3.6), (.6, 0, 2.7), 530)


@sh("d14b")
def _(u, s, d, at):                                              # 水がへって、においが通る
    studio(GOLD, back=6, z=-3.3)
    c = at["ふたが"]
    PP.seal(1 - ease(s / (c + .2)))
    steam(s, 0, 1.9, .5, 2.2, 14, .28, 0)
    if s > c:
        smell(s, PP, PP.len, 0, 50, 0, .6, ease((s - c) / .5), .1)
    cap((1.6 - .5 * u, -10.4, 2.8), (1.0, 0, 1.7), 480)


@sh("d15a")
def _(u, s, d, at):                                              # 深い管がのびる
    studio(BLUE, back=6, z=-3.6)
    e = ease((s - at["深く"] + .2) / .6)
    if e < .98:
        show(MORPH2, True)
        MORPH2.data.splines[0].points.foreach_set("co", [q for a, b in zip(MC, MD) for q in (*(a.lerp(b, e)), 1)])
    else:
        DD.seal(ease((s - at["深く"] - .4) / .4))
    cap((1.8 - .4 * u, -13.0, 2.2), (1.2, 0, .6), 560)


MC = [PP.at(PP.len * t) for t in np.linspace(0, 1, 140)]
MD = [DD.at(DD.len * t) for t in np.linspace(0, 1, 140)]
MORPH2 = reg(tube("morph2", [tuple(p) for p in MC], R0, pipem, 6))
MORPH2.data.use_fill_caps = False


@sh("d15b")
def _(u, s, d, at):                                              # 底に油
    studio(BLUE, back=6, z=-3.6)
    show(DD.o, True)
    DD.put((DD.a0, DD.b0))
    for o in DD.w:                                               # 中の油が見えるように、水はうしろ半分へ
        o.location.y = .12
    c = at["底に"]
    for i in range(46):
        q = SP[i]
        a = PI + PI * (.10 + .80 * q[0])
        rr = .8 + (R0 - .09) * (.35 + .6 * q[1])
        t = ease((s - q[2] * c * 1.2) / .7)
        put(OIL[i], (.8 + rr * math.cos(a), -.34 + .10 * q[3], -1.6 + rr * math.sin(a) + 1.6 * (1 - t)), (.10 + .06 * q[4]) * min(1, t * 3))
    e = ease(s / d)
    cap((1.4, -10.0 + 2.6 * e, .4 - 1.0 * e), (.8, 0, .2 - 1.7 * e), 480 - 80 * e)


@sh("d16a")
def _(u, s, d, at):                                              # 2 つつないだ管
    studio(TEAL, back=6, z=-3.6)
    WW.put((WW.a0, WW.b0), (W2A, W2B))
    t = ease((s - at["だめ"] + .1) / .2)
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (2.4, -1.2 - 2 * (1 - t), .9), (1.15 + .8 * (1 - t),) * 3
    cap((2.8 - .4 * u, -13.6, 2.2), (2.2, 0, .9), 590)


_lv2 = .35
W2A = next(WW.L[i] for i, p in enumerate(WW.P) if 2.7 < p.x < 2.9 and p.z <= _lv2)
W2B = next(WW.L[i] for i, p in enumerate(WW.P) if p.x > 4.3 and p.z >= _lv2)


@sh("d16b")
def _(u, s, d, at):                                              # あいだに、空気
    studio(TEAL, back=6, z=-3.6)
    j = .10 * math.sin(s * 9)
    WW.put((WW.a0 - .6 - j, WW.b0 + .12 + j), (W2A - .1 - j, W2B + .1 + j))
    for i in range(22):
        q = SP[i]
        p = WW.at(WW.b0 + .35 + (W2A - WW.b0 - .7) * q[0] + .12 * math.sin(s * 8 + i))
        put(AIR[i], (p.x + (q[1] - .5) * .35, -.1, p.z + (q[2] - .5) * .3), .10 + .07 * q[3])
    cap((3.0 - .4 * u, -10.0, 2.0), (2.3, 0, 1.0), 490)


@sh("d17a")
def _(u, s, d, at):
    sink(.2, True)
    show(CHR, True)
    show(CHRR, True)
    cap((2.0 - .5 * u, -9.6, 3.4), (.8, 0, 2.4), 490)


@sh("d17b")
def _(u, s, d, at):                                              # ふた。においが止まる
    studio(GOLD, back=6, z=-3.3)
    PP.seal()
    smell(s + 1.5, PP, PP.len, PP.b0 + .2, 44, 0, .35)
    cap((2.4 - .5 * u, -9.4, 2.6), (1.5, 0, 1.5), 460)


@sh("d18a")
def _(u, s, d, at):                                              # 旅行かばんと洗面台
    sink(0, False)
    show(CHR, True)
    show(CHRR, True)
    show(SUIT, True)
    SUIT.location, SUIT.scale = (-2.0 - 1.6 * (1 - ease(s / .6)), -1.2, -.4), (1.35,) * 3
    if s > at["におったら"] - .1:
        for i in range(30):
            q = SP[i]
            t = (q[0] + s * .5) % 1
            put(SMELL[i], ((q[1] - .5) * 2.4 * t, -.2, TOP + .3 + 2.6 * t), (.16 + .4 * t) * (1 - t * .5))
    show(FLR, True)
    cap((1.2 - .5 * u, -14.0, 4.2), (-.1, 0, 3.0), 620)


FLR = reg(box((0, 0, -.55), (20, 6, .3), floorw, 0))


@sh("d18b")
def _(u, s, d, at):                                              # コップの水を流すと、ふたができる
    studio(BLUE, back=6, z=-3.3)
    sink(0, False, False)
    c = at["水を"]
    t = max(0, s - c + .3)
    show(CUP, True)
    r = 1.75 * ease(t / .5)
    CUP.location, CUP.rotation_euler, CUP.scale = (-1.15, -.2, TOP + 2.7), (0, r, 0), (1.25,) * 3
    k = 1 - ease((t - .4) / 1.1)
    CUPW.scale = (1, 1, max(.02, k))
    if .4 < t < 1.6:
        show(POUR, True)
        x0, z0 = -1.15 + 1.36 * math.sin(r) + .1, TOP + 2.7 + 1.3 * math.cos(r)
        POUR.data.splines[0].points.foreach_set("co", [q for v in np.linspace(0, 1, 20) for q in (x0 + (0 - x0) * v, -.2 + .2 * v, z0 - (z0 - TOP) * v * v, 1)])
    e = ease((t - .7) / 1.1)
    PP.seal(e)
    cap((1.8 - .4 * u, -14.4, 5.0), (.7, 0, 3.4), 620)
