"""エアバッグの場面。車は -x へ進む。人は人形(ダミー)。車・部品の形は特定の車種ではない想像図。"""
kit()
SP = RNG.random((400, 6))
bodyc, bodyc2, glassd, tire = flat("bodyc", (.75, .09, .04), .25), flat("bodyc2", (.05, .28, .60), .25), flat("glassd", (.03, .05, .08), .08), flat("tire", (.02, .02, .022), .8)
wallc, dark, seatm = flat("wallc", (.55, .55, .53), .85), flat("darkm", (.05, .055, .06), .6), flat("seatm", (.20, .16, .13), .85)
bagm, bagin = flat("bagm", (.92, .92, .90), .75), alpha("bagin", (.95, .95, .93), .35, .15)
dumm, dumb = flat("dumm", (.86, .62, .10), .55), flat("dumb", (.70, .45, .05), .6)
boardm, chipm, canm = flat("boardm", (.02, .20, .09), .6), flat("chipm", (.03, .03, .035), .4), flat("canm", (.62, .64, .66), .25, .9)
pill, gasm = flat("pill", (.80, .55, .25), .7), soft("gasm", (.75, .75, .72), .40, .55)
ledr, ledg = glowm("ledr", (1, .05, .02), 0), glowm("ledg", (.05, 1, .30), 0)
roadm, linem = flat("roadm", (.12, .12, .13), .9), flat("linem", (.85, .85, .80), .7)
houw, hour = flat("houw", (.80, .74, .62), .8), flat("hour", (.35, .10, .06), .8)
furm, fur2 = flat("furm", (.72, .45, .25), .95), flat("fur2", (.92, .80, .66), .95)
belt = flat("belt", (.03, .03, .035), .7)


# ---- 車(外から)。原点は前輪と後輪のまん中の地面 ----
class Car:
    """crush=つぶれた量(0〜1)。前(-x)だけが縮む。"""

    def __init__(self, m):
        e = self.e = reg(empty("car"))
        pr = [(-2.25, .45), (-2.30, .85), (-2.05, 1.02), (-1.05, 1.18), (-.35, 1.78), (1.05, 1.82), (1.75, 1.20), (2.20, 1.12), (2.28, .55), (2.10, .36), (-2.10, .36)]
        n = len(pr)
        self.v0 = [(x, y * (1 if z < 1.25 else .84), z) for y in (-.88, .88) for x, z in pr]
        self.b = mesh("cb", self.v0, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], m, False)
        self.b.parent = e
        w = [(-.86, 1.22), (-.28, 1.70), (.40, 1.72), (.40, 1.22)], [(.50, 1.22), (.50, 1.72), (1.0, 1.73), (1.48, 1.22)]
        for q in (-1, 1):
            for p in w:
                o = mesh("win", [(x, q * (.90 if z < 1.4 else .775), z) for x, z in p], [(0, 1, 2, 3)], glassd, False)
                o.parent = e
        o = mesh("ws", [(-1.06, -.74, 1.20), (-1.06, .74, 1.20), (-.40, .70, 1.77), (-.40, -.70, 1.77)], [(0, 1, 2, 3)], glassd, False)
        o.parent = e
        self.wh = []
        for x in (-1.38, 1.42):
            for y in (-.80, .80):
                c = cyl((x, y, .36), .36, .24, tire, 36, None, e)
                c.rotation_euler = (PI / 2, 0, 0)
                h = cyl((x, y * 1.16, .36), .19, .03, canm, 24, None, e)
                h.rotation_euler = (PI / 2, 0, 0)
                self.wh += [c, h]
        self.hl = [ball(.13, flat("hl", (1, .92, .7), .3, 0, 3), 3, e, (-2.22, q * .60, .82), (.5, 1, 1)) for q in (-1, 1)]

    def put(self, p, yaw=0.0, k=1.0, crush=0.0, pitch=0.0):
        show(self.e, True)
        self.e.location, self.e.rotation_euler, self.e.scale = p, (0, pitch, yaw), (k, k, k)
        v = []
        for i, (x, y, z) in enumerate(self.v0):
            f = min(1, max(0, (-x - .75) / 1.5)) * crush
            v += [x + 1.0 * f, y * (1 + .10 * f * math.sin(i * 2.3)), z + (.24 * f * math.sin(i * 1.7 + 1))]
        self.b.data.vertices.foreach_set("co", v)
        self.b.data.update()
        for i, c in enumerate(self.wh[:4]):
            c.location.x = (-1.38 if i < 2 else 1.42) + (.34 * crush if i < 2 else 0)
        for i, c in enumerate(self.hl):
            c.location.x = -2.22 + 1.0 * crush
            show(c, crush < .5)


CA, CB, CC = Car(bodyc), Car(bodyc2), Car(flat("bodyc3", (.75, .72, .66), .3))
WALL = reg(box((0, 0, 1.5), (1.0, 5.0, 3.0), wallc, .03))
ROAD = reg(box((0, 0, -.11), (120, 9, .2), roadm, 0))
DASH = reg(prisms("dashl", [((x, 0, 0), (x + 1.4, 0, 0), .05) for x in np.arange(-58, 58, 3)], linem))
DEB = pool(50, bodyc, 1)

# ---- 車の中(横から見た断面)。人の腰が x=.55、ハンドルが x=-.75 ----
CAB = reg(empty("cab"))
box((.1, 0, -.05), (3.6, 1.9, .10), dark, 0).parent = CAB
o = box((.72, 0, .42), (1.05, 1.0, .30), seatm, .10)
o.parent = CAB
o = box((1.28, 0, 1.15), (.30, 1.0, 1.6), seatm, .12)
o.parent, o.rotation_euler = CAB, (0, .16, 0)
box((1.50, 0, 2.12), (.24, .5, .42), seatm, .10).parent = CAB
mesh("db", [(x, y, z) for y in (-.95, .95) for x, z in ((-1.9, .1), (-1.9, 1.35), (-1.25, 1.42), (-1.05, 1.15), (-1.25, .1))], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, 5 + i, 5 + (i + 1) % 5, (i + 1) % 5) for i in range(5)], dark, False).parent = CAB
prisms("pil", [((-1.75, .9, 1.35), (-.35, .9, 2.75), .06), ((-.35, .9, 2.75), (1.9, .9, 2.75), .06), ((1.9, .9, 2.75), (2.1, .9, 0), .06)], bodyc2).parent = CAB
STEER = empty("steer", CAB, (-.72, 0, 1.22))
STEER.rotation_euler = (0, PI / 2 - .42, 0)                     # 面が、運転する人(+x)の方を向く
tube("st", [(.40 * math.cos(a), .40 * math.sin(a), 0) for a in np.linspace(0, 2 * PI, 48)], .045, belt).parent = STEER
prisms("sp", [((0, 0, -.02), (.38 * math.cos(a), .38 * math.sin(a), 0), .035) for a in (0, 2.3, 4.0)] + [((0, 0, 0), (0, 0, -.55), .05)], belt).parent = STEER
HUB = cyl((0, 0, .02), .17, .10, dark, 36, None, STEER)
DUM = Man(dumm, dumb, False)
BAG = reg(ball(1, bagm, 5))
BAGV = np.array([tuple(v.co) for v in BAG.data.vertices])
VENT = pool(60, gasm, 3, False)


def cabin(lean=0.0, bag=0.0, flat_=0.0, head=0.0, p=(0, 0, 0), dummy=True, belt_=True, sh=0.0):
    """lean=体が前へ出た量(0〜1)、bag=ふくらみ(0〜1)、flat_=しぼみ(0〜1)。"""
    show(CAB, True)
    CAB.location = (p[0] + sh, p[1], p[2])
    if dummy:
        k = 1.25
        DUM.put((p[0] + .62 - .42 * lean + sh, p[1], p[2] - .34), -PI / 2, k, ((.95 + .5 * lean, .5), (.95 + .5 * lean, .5)), ((1.45, 1.25), (1.45, 1.25)), .10, (-.10 + .62 * lean, 0), (.25 * lean + head, 0))
        if belt_:
            bar(belt, (p[0] + .98 - .25 * lean + sh, p[1] - .34, p[2] + 1.72), (p[0] + .36 - .30 * lean + sh, p[1] - .34, p[2] + .78), .035)
    if bag > .02:
        show(BAG, True)
        r = .62 * bag
        BAG.scale = (r * .62 * (1 - .45 * flat_), r * 1.02, r * (1 - .10 * flat_))
        BAG.location = (p[0] - .60 + .36 * bag * (1 - .4 * flat_) + sh, p[1], p[2] + 1.28 + .04 * bag)
        BAG.rotation_euler = (0, -.42, 0)


# ---- 部品の大写し ----
PCB = reg(empty("pcb"))
box((0, 0, 0), (2.6, .10, 1.9), boardm, .02).parent = PCB
box((0, -.12, .05), (.95, .14, .80), chipm, .02).parent = PCB
for q in (-1, 1):
    for i in range(7):
        box((q * .55, -.09, -.25 + .10 * i), (.18, .04, .04), canm, 0).parent = PCB
for i in range(9):
    box((-1.1 + .27 * i, -.09, -.78), (.12, .08, .22), pill if i % 3 else canm, .01).parent = PCB
LR = ball(.12, ledr, 4, PCB, (-.95, -.12, .70))
LG = ball(.12, ledg, 4, PCB, (.95, -.12, .70))
SENS = reg(empty("sens"))
box((0, 0, 0), (1.5, 1.0, .8), chipm, .08).parent = SENS
for x in (-.95, .95):
    box((x, 0, -.30), (.5, .7, .14), canm, .03).parent = SENS
    cyl((x, 0, -.20), .13, .14, ringg := flat("ringg", (.30, .31, .33), .3, .9), 6, None, SENS)
RIPP = [reg(tube("rp", [(math.cos(a), 0, math.sin(a)) for a in np.linspace(0, 2 * PI, 48)], .025, yel, 2)) for _ in range(4)]
CANO = reg(empty("cano"))                                        # 丸い缶(ガスを出す部品)
lathe("cn", [(0, -.42), (.95, -.42), (1.05, -.32), (1.05, .30), (.95, .42), (0, .42)], canm, 72).parent = CANO
lathe("cf", [(1.05, -.06), (1.32, -.06), (1.32, .06), (1.05, .06)], canm, 72).parent = CANO
for i in range(20):
    a = 2 * PI * i / 20
    ball(.055, chipm, 2, CANO, (1.05 * math.cos(a), 1.05 * math.sin(a), .22), (1, 1, 1))
CANH = reg(empty("canh"))                                        # たてに切った缶
lathe("ch", [(0, -.42), (.95, -.42), (1.05, -.32), (1.05, .30), (.95, .42), (0, .42), (0, .36), (.92, .36), (.99, .28), (.99, -.30), (.92, -.36), (0, -.36)], canm, 60, 0, PI).parent = CANH
cyl((0, 0, -.12), .13, .50, chipm, 24, None, CANH)
PILL = [cyl((0, 0, 0), .075, .05, pill, 14) for _ in range(90)]
for i, o in enumerate(PILL):
    reg(o)
    a, r = math.pi * SP[i, 0], .24 + .66 * math.sqrt(SP[i, 1])
    o.location, o.rotation_euler = (r * math.cos(a), max(.02, r * math.sin(a)), -.30 + .50 * SP[i, 2]), (SP[i, 3] * 3, SP[i, 4] * 3, 0)
firem = glowm("firem", (1, .30, .03), 5)
FLM = pool(60, firem, 2, False)
IMA = reg(empty("ima"))                                          # 今川焼
lathe("im", [(0, -.36), (.95, -.36), (1.0, -.30)], flat("ima1", (.30, .11, .03), .8), 64).parent = IMA
lathe("im2", [(1.0, -.30), (1.02, 0), (1.0, .30)], flat("ima2", (.82, .56, .24), .8), 64).parent = IMA
lathe("im3", [(1.0, .30), (.95, .36), (0, .36)], flat("ima3", (.34, .13, .04), .8), 64).parent = IMA
TRAIN = reg(empty("train"))
box((3.5, 0, .85), (9, 1.3, 1.25), flat("trw", (.88, .90, .92), .25), .25).parent = TRAIN
ball(1, flat("trw2", (.88, .90, .92), .25), 5, TRAIN, (-1.0, 0, .85), (2.2, .64, .62))
box((3.5, -.66, .55), (9, .02, .14), bodyc2, 0).parent = TRAIN
for i in range(10):
    box((-.6 + .9 * i, -.66, 1.08), (.5, .02, .28), glassd, 0).parent = TRAIN
PUMP = reg(empty("pump"))                                        # 手の空気入れ
cyl((0, 0, .75), .16, 1.3, bodyc2, 28, None, PUMP)
box((0, 0, .05), (.9, .4, .10), dark, .02).parent = PUMP
PROD = empty("prod", PUMP, (0, 0, 1.4))
cyl((0, 0, .35), .035, .9, canm, 14, None, PROD)
box((0, 0, .82), (.75, .10, .10), dark, .03).parent = PROD
HOSE = reg(tube("hose", [(.15, 0, .2), (.6, -.1, .1), (1.1, -.1, .25), (1.45, 0, .6)], .04, dark, 3))
HOUSE = reg(empty("house"))
box((0, 0, .9), (2.4, 2.0, 1.8), houw, .02).parent = HOUSE
mesh("rf", [(-1.45, -1.2, 1.8), (1.45, -1.2, 1.8), (1.45, 1.2, 1.8), (-1.45, 1.2, 1.8), (-1.45, 0, 2.9), (1.45, 0, 2.9)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], hour, False).parent = HOUSE
box((-.5, -1.01, .6), (.5, .04, 1.15), hour, .01).parent = HOUSE
box((.55, -1.01, 1.0), (.75, .04, .6), glassd, 0).parent = HOUSE
MEN = [Man(flat(f"lab{i % 3}", ((.80, .82, .84), (.30, .45, .62), (.75, .72, .60))[i % 3], .7), flat(f"cap{i % 3}", ((.10, .20, .45), (.08, .09, .10), (.55, .12, .06))[i % 3], .6), False) for i in range(13)]
RABB = reg(empty("rabb"))
ball(1, furm, 4, RABB, (0, 0, .42), (.36, .32, .42))
ball(1, fur2, 4, RABB, (0, -.12, .38), (.24, .24, .30))
ball(1, furm, 4, RABB, (0, 0, 1.0), (.33, .30, .30))
for q in (-1, 1):
    ball(1, furm, 4, RABB, (q * .22, 0, 1.24), (.12, .08, .13))
    ball(.035, blackm, 3, RABB, (q * .11, -.28, 1.05))
    ball(1, furm, 4, RABB, (q * .34, -.08, .55), (.10, .10, .20))
    ball(1, furm, 4, RABB, (q * .20, -.22, .10), (.14, .18, .12))
ball(1, fur2, 4, RABB, (0, -.27, .93), (.13, .08, .10))
CROSS = reg(empty("cross"))
for q in (-1, 1):
    o = box((0, 0, 0), (2.4, .14, .30), red, .04)
    o.rotation_euler, o.parent = (0, q * PI / 4, 0), CROSS
CURB = reg(box((0, 0, .10), (1.2, 3.0, .24), wallc, .03))
NINE = [reg(ball(.16, glowm("nine", (.10, .85, .45), 1.2) if i == 0 else bpy.data.materials["nine"], 3)) for i in range(120)]
FOLD = reg(tube("fold", [(0, 0, 0)] * 80, .06, bagm, 3))


def before(k, s):
    lit(ledr, 0, (.20, .02, .01))
    lit(ledg, 0, (.01, .16, .05))
    lit(firem, 5, (1, .30, .03))
    WALL.location = (0, 0, 1.5)
    ROAD.location = DASH.location = (0, 0, 0)


def cap(p, q, pw=420, lens=34):
    look(p, q, lens, pw)


def cross(p, t, k=1.0):
    show(CROSS, t > .02)
    CROSS.location, CROSS.scale = (p[0], p[1] - 2 * (1 - t), p[2]), (k * (1 + .8 * (1 - t)),) * 3


def crash(s, c, car=None, x0=-2.6, v=9.0, z=0.0):
    """壁(x0 の左)へぶつかる。c=ぶつかる時刻。"""
    car = car or CA
    show(WALL, True)
    WALL.location = (x0 - .5, 0, 1.5 + z)
    t = s - c
    cr = ease(t / .16) if t > 0 else 0
    x = x0 + 2.28 - 1.0 * cr + (max(0, -t) * v) + (.10 * ease((t - .16) / .5) if t > .16 else 0)
    car.put((x, 0, z + .0), 0, 1, cr, .05 * math.exp(-max(0, t) * 5) * math.sin(max(0, t) * 25) if t > 0 else 0)
    if 0 < t < 1.6:
        for i in range(40):
            q = SP[i]
            put(DEB[i], (x0 + .1 + 3.6 * q[0] * t, -.9 - 2.6 * q[1] * t, z + .7 + (1.0 + 3.6 * q[2]) * t - 4.9 * t * t), (.05 + .06 * q[3]) if .7 + (1.0 + 3.6 * q[2]) * t - 4.9 * t * t > 0 else 0)
    return cr


# ================ 場面 ================
@sh("a1a")
def _(u, s, d, at):                                              # 壁へ、どん
    studio(TEAL, back=8)
    show(ROAD, True)
    c = at["ぶつかってから"]
    crash(s, c)
    j = .10 * math.exp(-max(0, s - c) * 6) * math.sin((s - c) * 70) if s > c else 0
    cap((1.4 - .8 * u, -14.5, 3.6 + j), (-.4, 0, 1.1 + j), 640)


@sh("a1b")
def _(u, s, d, at):                                              # 中で、エアバッグがひらく
    studio(TEAL, back=6)
    e = ease((s - .12) / .16)
    cabin(.75 * ease(s / .45), e, 0, .2 * ease((s - .3) / .3))
    cap((.9 - .5 * u, -8.2 + .6 * u, 2.0), (-.05, 0, 1.35), 430)


@sh("a1c")
def _(u, s, d, at):                                              # 1 周 1 秒の時計の、10 分の 1 だけ
    studio(TEAL, back=6)
    watch((0, 0, 2.3), (PI / 2, 0, 0), .1 * ease((s - .15) / .5), 1.0)
    cap((.6 - .5 * u, -8.4, 2.7), (0, 0, 2.3), 420)


@sh("a2a")
def _(u, s, d, at):                                              # ゆっくりの映像。体だけが前へ
    studio(BLUE, back=6)
    cabin(1.0 * ease((s - .5) / max(.6, d - .7)), 0, 0, .25 * u, belt_=False)
    if s > at["前へ"]:
        g = ease((s - at["前へ"]) / .4)
        arrow((1.0, -.9, 3.05), (1.0 - 1.4 * g, -.9, 3.05), .09, yel)
    cap((1.0 - .5 * u, -8.6, 2.1), (.05, 0, 1.4), 440)


@sh("a3a")
def _(u, s, d, at):                                              # 走る車
    studio(GOLD, back=9)
    show(ROAD, True)
    show(DASH, True)
    DASH.location = ((s * 14) % 3, -1.7, .0)
    CB.put((0, 0, .015 * math.sin(s * 40)), 0, 1)
    cap((2.6 - 1.4 * u, -12.8, 3.0), (0, 0, 1.0), 580)


@sh("a3b")
def _(u, s, d, at):                                              # 40cm 前へ
    studio(GOLD, back=6)
    e = ease((s - .15) / .5)
    cabin(.95 * e, 0, 0, 0, belt_=False)
    arrow2((.95, -.9, 3.05), (.95 - max(.05, .82 * e), -.9, 3.05), .05, red)
    cap((.7 - .3 * u, -6.8, 2.2), (.25, 0, 1.75), 390)


@sh("a3c")
def _(u, s, d, at):                                              # 空気入れで、しゅこしゅこ
    studio(CREAM, back=6)
    show(PUMP, True)
    show(HOSE, True)
    PUMP.location = (-.9, 0, 0)
    HOSE.location = (-.9, 0, 0)
    w = .5 + .5 * math.cos(s * 9)
    PROD.location.z = .85 + .55 * w
    show(BAG, True)
    r = .16 + .07 * ease(s / d)
    BAG.scale, BAG.location, BAG.rotation_euler = (r * 1.5, r * 1.5, r * 1.1), (.85, 0, .62), (0, 0, 0)
    MEN[4].put((-1.0, .55, 0), .1, 1.35, ((.9 - .35 * (1 - w), .35 + .5 * w), (.9 - .35 * (1 - w), .35 + .5 * w)), ((.1, .15), (.1, .15)), .10, (.25 + .25 * (1 - w), 0))
    cap((1.0 - .6 * u, -8.4, 2.4), (-.1, 0, 1.25), 430)


@sh("a4a")
def _(u, s, d, at):                                              # センサー。ゆれの輪が広がる
    studio(BLUE, back=6)
    c = at["センサーが"]
    show(SENS, True)
    j = .07 * math.exp(-max(0, s - c) * 3) * math.sin((s - c) * 60) if s > c else 0
    SENS.location, SENS.rotation_euler = (j, 0, 1.8), (.25, 0, .35)
    for i, o in enumerate(RIPP):
        t = (s - c) * .9 - i * .22
        if t > 0:
            t %= .95
            show(o, True)
            o.location, o.scale = (0, .5, 1.8), (1.0 + 2.0 * t, 1, 1.0 + 2.0 * t)
    cap((1.2 - .7 * u, -8.8, 3.0), (0, 0, 1.75), 430)


@sh("a5a")
def _(u, s, d, at):                                              # 赤がちかちか、緑がともる
    studio(BLUE, back=6)
    show(PCB, True)
    PCB.location, PCB.rotation_euler = (0, 0, 1.9), (.08, 0, .25 - .3 * u)
    c = at["判断します"] + .15
    lit(ledr, 6 if s < c and int(s * 9) % 2 else 0, (1, .05, .02) if s < c and int(s * 9) % 2 else (.20, .02, .01))
    lit(ledg, 6 if s > c else 0, (.05, 1, .30) if s > c else (.01, .16, .05))
    cap((.9 - .6 * u, -7.6, 2.4), (0, 0, 1.9), 400)


@sh("a6a")
def _(u, s, d, at):                                              # ハンドルへ寄る
    studio(TEAL, back=6)
    cabin(.35, 0, 0)
    e = ease(s / d)
    cap((1.2 - .6 * e, -7.6 + 2.6 * e, 2.4 - .5 * e), (-.1 - .5 * e, 0, 1.4 - .1 * e), 410 - 90 * e)


def canopen(z=1.8, k=1.25):
    show(CANH, True)
    CANH.location, CANH.scale, CANH.rotation_euler = (0, 0, z), (k, k, k), (0, 0, 0)
    for o in PILL:
        show(o, True)


@sh("a6b")
def _(u, s, d, at):                                              # 切った缶の中の薬に、火花
    studio(TEAL, back=6)
    canopen(0, 1)
    CANH.location, CANH.scale = (0, 0, 0), (1, 1, 1)
    c = at["火が"]
    if s > c:
        t = s - c
        n = int(60 * min(1, t / .5))
        for i in range(n):
            q = SP[i]
            a, r = PI * q[0], .15 + (.25 + .7 * min(1, t / .5)) * q[1]
            w = (q[3] + s * 3) % 1
            put(FLM[i], (min(.9, r) * math.cos(a), min(.9, r) * math.sin(a) * .8 - .02, -.25 + .5 * w), .10 * (1 - .6 * w))
        glow.location, glow.data.color, glow.data.energy = (0, -.8, .2), (1, .45, .12), 60 * min(1, t / .3)
    cap((.7 - .4 * u, -4.6, 1.6), (0, 0, .02), 260)


@sh("a7a")
def _(u, s, d, at):                                              # 今川焼と、缶をならべる
    studio(CREAM, back=6)
    e = ease(s / .5)
    show(IMA, True)
    show(CANO, True)
    IMA.location, IMA.rotation_euler = (-1.18 - 3 * (1 - e), 0, 1.5), (.55, 0, s * .4)
    CANO.location, CANO.rotation_euler, CANO.scale = (1.18 + 3 * (1 - e), 0, 1.5), (.55, 0, -s * .4), (.8, .8, .8)
    cap((.6 - .4 * u, -9.2, 3.0), (0, 0, 1.45), 440)


@sh("a8a")
def _(u, s, d, at):                                              # 薬がへって、ガスがふきだす
    studio(RED, back=6)
    c = at["いっきに"]
    canopen(0, 1)
    CANH.location, CANH.scale = (0, 0, 0), (1, 1, 1)
    e = ease((s - c) / .6)
    for i, o in enumerate(PILL):
        show(o, i > 90 * e)
    for i in range(60):
        q = SP[i]
        t = (q[0] + s * 1.6) % 1
        if s > c and t < (s - c) * 1.6:
            a = 2 * PI * q[1]
            r = 1.0 + 2.6 * t
            put(VENT[i], (r * math.cos(a), r * math.sin(a) * .5 - .1, .25 + 1.6 * t * q[2]), .20 + .55 * t)
    if s < c + .3:
        for i in range(50):
            q = SP[i]
            a, w = PI * q[0], (q[3] + s * 3) % 1
            put(FLM[i], (.9 * q[1] * math.cos(a), .7 * q[1] * math.sin(a), -.25 + .5 * w), .10 * (1 - .6 * w))
    glow.location, glow.data.color, glow.data.energy = (0, -.8, .2), (1, .45, .12), 60 * (1 - e)
    cap((.8 - .5 * u, -7.0, 2.2), (0, 0, .25), 340)


@sh("a8b")
def _(u, s, d, at):                                              # 袋が、ぼんとふくらむ(正面ななめから)
    studio(RED, back=6)
    c = .10
    e = ease((s - c) / .18)
    b = e + (.06 * math.exp(-(s - c - .18) * 7) * math.sin((s - c) * 40) if s > c + .18 else 0)
    cabin(.45, b, 0)
    cap((1.6 - .6 * u, -6.8, 2.3), (-.15, 0, 1.35), 400)


@sh("a9a")
def _(u, s, d, at):                                              # ふくらむ向きの矢
    studio(GOLD, back=6)
    b = ease(((s * 1.1) % 1.1) / .35)
    cabin(0, b, 0, dummy=False)
    g = b
    if g > .1:
        arrow((-.35, -1.0, 3.05), (-.35 + 1.5 * g, -1.0, 3.05), .10, red)
    cap((.9 - .5 * u, -7.4, 2.2), (.05, 0, 1.45), 400)


@sh("a9b")
def _(u, s, d, at):                                              # 新幹線が横切る
    studio(GOLD, back=9)
    show(TRAIN, True)
    TRAIN.location = (5.2 - 7.5 * ease(s / (d * 1.1)), 0, 0)
    cap((1.0 - .6 * u, -12.8, 3.0), (0, 0, 1.1), 560)


@sh("a10a")
def _(u, s, d, at):                                              # パンパンの袋に、近づく
    studio(BLUE, back=6)
    e = ease(s / d)
    cabin(.10 + .55 * e, 1.06, 0)
    cap((1.0 - .5 * u, -7.6, 2.0), (.05, 0, 1.4), 410)


@sh("a10b")
def _(u, s, d, at):                                              # ぽーんと、はね返る
    studio(BLUE, back=6)
    t = s / .55
    lean = .65 - 1.15 * ease(t) + .25 * ease((s - .6) / .4)
    cabin(lean, 1.06 - .05 * math.sin(s * 20) * math.exp(-s * 4), 0, -.5 * ease(t))
    if s > .1:
        g = ease((s - .1) / .4)
        arrow((-.1, -1.0, 3.05), (-.1 + 1.4 * g, -1.0, 3.05), .10, red)
    cap((1.0 - .5 * u, -7.6, 2.0), (.15, 0, 1.4), 410)


def vent(s, k=1.0):
    """袋のうらの穴からぬけるガス。"""
    for i in range(44):
        q = SP[i]
        t = (q[0] + s * 1.5) % 1
        put(VENT[i], (-.75 - 1.3 * t, (-.40 if i % 2 else .40) * (1 + t) - .15, 1.45 + .25 * q[1] + 1.0 * t), (.07 + .26 * t) * k)


@sh("a11a")
def _(u, s, d, at):
    studio(TEAL, back=6)
    cabin(.30 + .2 * u, 1.0, 0)
    cap((1.4 - .5 * u, -7.4, 2.4), (-.05, 0, 1.4), 410)


@sh("a11b")
def _(u, s, d, at):                                              # うしろからガスがぬける
    studio(TEAL, back=6)
    e = ease(s / d)
    cabin(.50 + .15 * e, 1.0, e)
    vent(s, min(1, s * 4))
    cap((-1.9 + .6 * u, -7.0, 2.6), (-.35, 0, 1.45), 400)


@sh("a12a")
def _(u, s, d, at):                                              # しずむように受け止める
    studio(TEAL, back=6)
    e = ease(s / (d * .85))
    cabin(.45 + .40 * e, 1.0, e, .25 * e)
    vent(s, 1 - e * .6)
    cap((.9 - .5 * u, -7.0, 1.9), (-.05, 0, 1.4), 390)


@sh("a13a")
def _(u, s, d, at):                                              # ふつうに運転中
    studio(CREAM, back=6)
    cabin(0, 0, 0, sh=.01 * math.sin(s * 30))
    cap((1.0 - .4 * u, -8.8, 2.2), (.1, 0, 1.35), 440)


@sh("a13b")
def _(u, s, d, at):                                              # 段差を通っただけでひらく → ばつ
    studio(CREAM, back=6)
    c = at["ないのに"]
    e = ease((s - c) / .2)
    cabin(-.15 * e, e, 0, -.35 * e)
    cross((-.1, -1.6, 1.5), ease((s - at["いけないこと"] + .1) / .2), .95)
    cap((1.0 - .4 * u, -8.8, 2.2), (.1, 0, 1.35), 440)


@sh("a14a")
def _(u, s, d, at):                                              # 研究する人たちと、車
    studio(GOLD, back=8)
    CC.put((.2, 1.2, 0), .35, 1.0)
    for i, x in enumerate((-1.75, -.65, .65, 1.75)):
        MEN[i].put((x, -1.0 - .15 * (i % 2), 0), PI * (.86 + .09 * i), 1.0, ((.3 + .9 * (i % 2), 1.0), (.5, 1.2)), head=(0, .2 * math.sin(s * 2 + i)))
    cap((1.4 - .8 * u, -10.6, 3.4), (0, 0, 1.0), 520)


@sh("a15a")
def _(u, s, d, at):                                              # 家 → 車に
    studio(TEAL, back=8)
    show(HOUSE, True)
    HOUSE.location, HOUSE.scale = (-1.25, .3, 0), (.95,) * 3
    e = ease((s - .5) / .4)
    if e > .02:
        CC.put((1.35, -.6, 0), .5, .62 * e)
    cap((.9 - .6 * u, -10.6, 3.4), (0, 0, 1.15), 500)


@sh("a15b")
def _(u, s, d, at):                                              # 次から次へ、壁へ
    studio(TEAL, back=8)
    show(ROAD, True)
    p = d / 3 + .02
    k = min(2, int(s / p))
    crash(s - k * p, p * .42, (CC, CB, CA)[k], v=14)
    cap((1.6 - .6 * u, -14.0, 3.6), (-.4, 0, 1.1), 620)


@sh("a16a")
def _(u, s, d, at):                                              # ほかの会社の車が、去っていく
    studio(CREAM, back=9)
    for i, (o, y) in enumerate(((CA, 2.6), (CB, .2), (CC, -2.2))):
        t = max(0, s - .25 - .35 * i)
        o.put((-1.2 + .5 * i + 5.5 * t * t, y, 0), PI, .85)
    cap((1.2 - .4 * u, -15.0, 6.6), (0, 0, .4), 680)


def crew(s, n):
    for i, m in enumerate(MEN):
        x, y = (i % 5 - 2) * .92 + (.46 if i // 5 % 2 else 0) - (.0 if i < 10 else -.46), .9 * (i // 5)
        yield m, x, y, i


@sh("a16b")
def _(u, s, d, at):                                              # 十数人
    studio(BLUE, back=8)
    for m, x, y, i in crew(s, 13):
        m.put((x, y, 0), 0, 1.0, ((.15, .3), (.15, .3)), head=(0, .2 * math.sin(s * 3 + i)))
    cap((.9 - .6 * u, -10.4, 3.6), (0, .8, .95), 500)


@sh("a16c")
def _(u, s, d, at):                                              # 1 人、また 1 人といなくなり、4 人
    studio(BLUE, back=8)
    keep = (1, 2, 3, 7)
    for m, x, y, i in crew(s, 13):
        if i in keep:
            m.put((x, y, 0), 0, 1.0, ((.15, .3), (.15, .3)), head=(.1, 0))
        else:
            t = max(0, s - .08 * ((i * 5) % 13) * .7)
            q = 1 if x > 0 else -1
            if t < .9:
                m.run((x + q * 5.5 * t, y, 0), q * PI / 2, s + i * .1, 2.6) if t > 0 else m.put((x, y, 0))
    cap((.9 - .6 * u, -10.4, 3.6), (0, .8, .95), 500)


@sh("a17a")
def _(u, s, d, at):                                              # 時計の針がぐるぐる。12 回
    studio(GOLD, back=6)
    watch((0, 0, 2.3), (PI / 2, 0, 0), (s * 1.4) % .6, 1.0)
    cap((.6 - .5 * u, -8.8, 2.7), (0, 0, 2.3), 430)


@sh("a17b")
def _(u, s, d, at):                                              # 緑の玉がずらり。まちがいは 1 つも出ない
    studio((.01, .03, .05), back=8, z=-2)
    n = 120 * ease(s / (d * .7))
    for i, o in enumerate(NINE):
        t = ease((n - i) / 6)
        put(o, ((i % 10 - 4.5) * .46, 0, 5.2 - .46 * (i // 10)), max(.001, t))
    cap((.8 - .6 * u, -10.8, 3.0), (0, 0, 2.55), 460)


@sh("a18a")
def _(u, s, d, at):                                              # ひらく瞬間を、ゆっくり
    studio(TEAL, back=6)
    e = ease((s - .2) / (d * .8))
    cabin(.55 * e, e, 0)
    cap((1.2 - .5 * u, -7.0, 2.1), (-.05, 0, 1.4), 400)


@sh("a18b")
def _(u, s, d, at):                                              # 4 人と車
    studio(GOLD, back=8)
    CA.put((0, 1.5, 0), .28, 1.05)
    for i, x in enumerate((-1.7, -.6, .6, 1.7)):
        w = ease((s - .3 - .1 * i) / .3)
        MEN[i].put((x, -.9, .10 * abs(math.sin(s * 6 + i)) * w), 0, 1.05, ((2.6 * w, .3), (.2 + 2.4 * w * (i % 2), .3)), spread=.18)
    cap((1.0 - .6 * u, -10.2, 2.8), (0, 0, 1.15), 500)


@sh("a19a")
def _(u, s, d, at):                                              # 運転席の前。ひらく所
    studio(BLUE, back=6)
    cabin(0, 0, 0)
    cap((1.6 - .5 * u, -8.0, 2.8), (0, 0, 1.4), 420)


@sh("a19b")
def _(u, s, d, at):                                              # 前の台のくまに、ばつ
    studio(BLUE, back=6)
    cabin(0, 0, 0)
    show(RABB, True)
    e = ease(s / .3)
    RABB.location, RABB.rotation_euler, RABB.scale = (-1.52, -.35, 1.36 + 1.0 * (1 - e)), (0, 0, .9), (.62,) * 3
    cross((-1.45, -1.3, 1.78), ease((s - at["置かないで"] + .1) / .2), .55)
    cap((.2 - .4 * u, -6.6, 2.6), (-.75, 0, 1.6), 370)
