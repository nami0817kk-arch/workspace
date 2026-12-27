"""試合と題名の曲を、譜面から合成して作る。python tool/golf/music.py [曲名…]
曲は書き下ろし。録音や既存の曲は使っていない。試合の曲は assets/golf/bgm_*.js、題名の曲は assets/audio/home.mp3
"""
import base64, pathlib, re, subprocess, sys
import imageio_ffmpeg
import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

R = 44100
ROOT = pathlib.Path(__file__).resolve().parents[2]
rng = np.random.default_rng(7)
NOTE = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def midi(n):
    m = re.fullmatch(r'([A-G])([#b]?)(\d)', n)
    return NOTE[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]] + 12 * (int(m[3]) + 1)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def filt(x, kind, f, n=2):
    return sosfilt(butter(n, f, kind, fs=R, output='sos'), x)


# ---- 楽器。m は音の高さ、d は秒、v は強さ ----
def pluck(m, d, v, bright=.5, hold=1.):
    """弦をはじく音（ギター・ウクレレ・低音）"""
    f, n = hz(m), int((d + .5) * R)
    p = R / f - .5
    N, fr = int(p), p - int(p)
    x = np.zeros(n)
    b = rng.uniform(-1, 1, N)
    b = lfilter([bright], [1, bright - 1], b)
    b -= np.roll(b, max(1, N // 6)) * .8  # はじく位置
    x[:N] = b[:n]
    g = .5 ** (1 / f / (1.1 * hold * (220 / f) ** .5))
    a = np.zeros(N + 3)
    a[0] = 1
    a[N:N + 3] -= g * np.convolve([.5, .5], [1 - fr, fr])
    y = lfilter([1.], a, x)
    y *= np.minimum(1, np.maximum(0, (n - np.arange(n)) / (.45 * R)))
    return y / (np.abs(y).max() + 1e-9) * v


def bars(m, d, v):
    """木琴。短く、丸い"""
    t, f = np.arange(int(1.1 * R)) / R, hz(m)
    return v * np.minimum(1, t / .002) * (np.sin(2 * np.pi * f * t) * np.exp(-t * 5) + .28 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 16) + .08 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 40))


def piano(m, d, v):
    n, f = int((d + 1.2) * R), hz(m)
    t, y = np.arange(n) / R, 0
    for k in range(1, 12):
        fk = f * k * (1 + .0004 * k * k) ** .5
        if fk > 12000:
            break
        a = np.exp(-(k - 1) * (.62 - .25 * v)) * (1 if k % 7 else .3)
        y = y + a * (np.sin(2 * np.pi * fk * t + k) + .5 * np.sin(2 * np.pi * fk * 1.0009 * t)) * (.7 * np.exp(-t * (1.5 + .5 * k) * (f / 262) ** .5) + .3 * np.exp(-t * .7 * (f / 262) ** .5))
    y *= np.minimum(1, t / .003) * np.where(t > d, np.exp(-(t - d) * 6), 1)
    return y * v * .55


def flute(m, d, v):
    n = int((d + .12) * R)
    t, f = np.arange(n) / R, hz(m)
    vib = 1 + .0045 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - .25) / .3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / R
    e = np.minimum(1, t / .05) * np.clip((d + .1 - t) / .1, 0, 1) * (.86 + .14 * np.exp(-t * 6))
    br = filt(rng.normal(size=n), 'band', [f * .9, min(f * 2.6, 15000)], 1) * .05
    return v * e * (np.sin(ph) + .3 * np.sin(2 * ph + .4) + .1 * np.sin(3 * ph) + .03 * np.sin(4 * ph) + br) * .6


def strings(m, d, v):
    n = int((d + .7) * R)
    t, y = np.arange(n) / R, 0
    for c in (-.06, .0, .07):
        f = hz(m + c)
        ph = 2 * np.pi * f * t + rng.uniform(0, 6)
        y = y + sum(np.sin(k * ph) / k ** 1.5 for k in range(1, 9) if k * f < 6000)
    e = np.clip(t / .35, 0, 1) ** 1.3 * np.clip((d + .7 - t) / .7, 0, 1) ** 1.3
    return v * e * y * .22


def shaker(v, n=.05):
    x = filt(rng.normal(size=int(.12 * R)), 'high', 6000)
    return x * np.exp(-np.arange(len(x)) / R / n) * v * .5 * np.minimum(1, np.arange(len(x)) / (.006 * R))


def drum(v):
    t = np.arange(int(.3 * R)) / R
    return v * np.sin(2 * np.pi * (52 * t + 3.2 * (1 - np.exp(-t * 26)))) * np.exp(-t * 13)


# ---- 譜面 ----
CH = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 10), 'm7': (0, 3, 10)}


def chord(c):
    m = re.fullmatch(r'([A-G][#b]?)(m7|m|7|)(?:/([A-G][#b]?))?', c)
    r = midi(m[1] + '0') % 12
    return r, [(r + i) % 12 for i in CH[m[2]]], midi((m[3] or m[1]) + '0') % 12


def near(pc, low):
    """low 以上でいちばん低い、その名前の音"""
    return low + (pc - low) % 12


class Song:
    def __init__(self, bpm, beats, chords, melody):
        self.s, self.n, self.chords = 60 / bpm, beats, chords.split()
        self.mel, t = [], 0
        for i, b in enumerate(l for l in melody.strip().splitlines()):
            tot = 0
            for w in b.split(','):
                k, l = w.split()
                l = float(l)
                if k != 'r':
                    self.mel.append((t + tot, midi(k), l))
                tot += l
            assert tot == beats, (i + 1, b, tot)
            t += beats
        assert t == beats * len(self.chords), (t / beats, len(self.chords))
        # 強い拍の旋律は、和音の中か、すぐ解決する隣の音に限る
        for at, m, l in self.mel:
            if at % beats == 0 and l >= 2 and m % 12 not in chord(self.chords[int(at // beats)])[1]:
                print('  和音の外:', int(at // beats) + 1, '小節', m, self.chords[int(at // beats)])
        self.len, self.out = t, None

    def start(self, passes, tail=3.5):
        self.total = int(self.len * passes * self.s * R)
        self.dry, self.wet = np.zeros(self.total + int(tail * R)), np.zeros(self.total + int(tail * R))

    def put(self, y, beat, send=.25, human=.006):
        i = max(0, int((beat * self.s + rng.uniform(-1, 1) * human) * R))
        y = y[:len(self.dry) - i]
        self.dry[i:i + len(y)] += y
        self.wet[i:i + len(y)] += y * send

    def mix(self, loop=True, room=1.9):
        n = int(room * R)
        ir = rng.normal(size=n) * np.exp(-np.arange(n) / R * 6.9 / room)
        ir = filt(filt(ir, 'low', 4200, 1), 'high', 220, 1)
        ir[:int(.012 * R)] = 0
        ir /= np.sqrt((ir ** 2).sum())
        x = self.dry + fftconvolve(self.wet, ir)[:len(self.dry)]
        x = filt(x, 'high', 45)
        if loop:  # あふれた余韻を頭へ戻すと、つなぎ目が消える
            y = x[:self.total].copy()
            y[:len(x) - self.total] += x[self.total:]
            x = y
        return np.tanh(x / np.abs(x).max() * 1.25) / np.tanh(1.25) * .8


def strum(S, at, pcs, low, v, d, up=False, bright=.45, gap=.012, n=4):
    ns, m = [], low
    for k in range(n):
        m = min(near(p, m) for p in pcs)
        ns.append(m)
        m += 1
    for k, m in enumerate(ns[::-1] if up else ns):
        S.put(pluck(m, d, v * (.8 if up else 1), bright), at + k * gap / S.s, .18)


def lead(S, inst, off, v, up=0, send=.35):
    for at, m, l in S.mel:
        strong = 1.08 if at % S.n == 0 else .96
        S.put(inst(m + up, l * S.s * .96, v * strong), off + at, send)


def day():  # 町・桜の川。ギターと笛、軽い歩み
    S = Song(108, 4, 'D A/C# Bm G D Em G A Bm F#m G D Em A D D', """F#5 1,A5 1,F#5 .5,E5 .5,D5 1
E5 1.5,C#5 .5,A4 2
D5 1,F#5 1,B5 1,A5 1
B5 .5,A5 .5,G5 1,D5 2
F#5 1,A5 1,D6 1,A5 1
G5 1.5,F#5 .5,E5 2
B4 1,D5 1,G5 1,F#5 1
E5 3,r 1
B5 1.5,A5 .5,F#5 2
A5 1.5,F#5 .5,C#5 2
B4 .5,D5 .5,G5 1,B5 1,A5 1
F#5 3,r 1
G5 1,F#5 .5,E5 .5,B4 1,E5 1
A4 1,C#5 1,E5 1,G5 1
F#5 1.5,E5 .5,D5 2
r 4""")
    S.start(2)
    for p in range(2):
        o = p * S.len
        for b, c in enumerate(S.chords):
            _, pcs, bass = chord(c)
            at = o + b * 4
            S.put(pluck(near(bass, 38), 1.6, .5, .22, 1.4), at, .06)
            S.put(pluck(near(pcs[2], 40), 1., .36, .22, 1.2), at + 2, .06)
            for q, v, u in ((0, .15, 0), (1, .2, 0), (1.5, .13, 1), (2.5, .15, 1), (3, .2, 0), (3.5, .13, 1)):
                strum(S, at + q, pcs, 52, v, .5, u)
            for q in range(8):
                S.put(shaker(.09 if q % 2 else .05), at + q / 2, .05)
            if p or b > 7:
                S.put(drum(.34), at, .03)
                S.put(drum(.2), at + 2.5, .03)
            if p:
                for m in {near(x, 57) for x in pcs}:
                    S.put(strings(m, 4 * S.s, .07), at, .4)
        lead(S, flute if p == 0 else bars, o, .3 if p == 0 else .34)
        if p:
            lead(S, flute, o, .12)
    return S.mix()


def sea():  # 海・南の島。ウクレレと木琴
    S = Song(98, 4, 'F Dm Bb C F Am Bb C Dm Am Bb F Gm C F C', """C5 .5,F5 .5,A5 1,G5 .5,F5 .5,C5 1
D5 1,F5 1.5,r .5,D5 1
Bb4 .5,D5 .5,F5 1,D5 .5,F5 .5,G5 1
G5 1,E5 1,C5 1,r 1
C5 .5,F5 .5,A5 1,C6 1,A5 1
E5 1,A5 1,G5 .5,E5 .5,C5 1
D5 .5,F5 .5,Bb5 1,A5 .5,G5 .5,F5 1
G5 2,r 2
A5 1.5,F5 .5,D5 1,F5 1
E5 1.5,C5 .5,A4 2
D5 1,F5 .5,G5 .5,F5 1,D5 1
C5 3,r 1
Bb4 .5,D5 .5,G5 1,F5 .5,D5 .5,Bb4 1
C5 1,E5 1,G5 1,Bb5 1
A5 1.5,G5 .5,F5 2
r 4""")
    S.start(2)
    for p in range(2):
        o = p * S.len
        for b, c in enumerate(S.chords):
            _, pcs, bass = chord(c)
            at = o + b * 4
            for q, k, v in ((0, bass, .46), (1.5, pcs[2], .3), (2, bass, .36), (3.5, pcs[2], .26)):
                S.put(pluck(near(k, 38), .8, v, .2, 1.1), at + q, .05)
            for q, v, u in ((.5, .17, 0), (1, .1, 1), (1.5, .17, 0), (2.5, .17, 0), (3, .1, 1), (3.5, .17, 0)):
                strum(S, at + q, pcs, 60, v, .22, u, .65, .009)
            for q in range(8):
                S.put(shaker(.08 if q % 2 else .045), at + q / 2, .05)
            S.put(drum(.26), at, .03)
            S.put(drum(.2), at + 2, .03)
        lead(S, bars, o, .4)
        if p:
            lead(S, flute, o, .17)
            for i, (at, m, l) in enumerate(S.mel):
                if l >= 1.5:
                    S.put(bars(m - 5 if (m - 5) % 12 in chord(S.chords[int(at // 4)])[1] else m - 12, 1, .16), o + at + .5, .4)
    return S.mix(room=1.5)


def hill():  # 高原・風の丘。8分の6、笛と竪琴ふうの分散
    S = Song(276, 6, 'G D Em C G Bm C D Em Bm C G Am D G G', """G5 2,A5 1,B5 3
A5 2,F#5 1,D5 3
E5 2,F#5 1,G5 2,B5 1
C6 2,B5 1,G5 3
D6 2,B5 1,G5 2,A5 1
B5 2,A5 1,F#5 3
E5 1,G5 1,C6 1,B5 2,A5 1
A5 5,r 1
B5 2,G5 1,E5 3
F#5 2,D5 1,B4 3
C5 1,E5 1,G5 1,A5 2,G5 1
B5 3,D5 3
C6 2,B5 1,A5 2,E5 1
F#5 2,A5 1,D5 3
G5 5,r 1
r 6""")
    S.start(3)
    for p in range(3):
        o = p * S.len
        for b, c in enumerate(S.chords):
            _, pcs, bass = chord(c)
            at = o + b * 6
            S.put(pluck(near(bass, 40), 1.2, .42, .2, 1.4), at, .08)
            S.put(pluck(near(pcs[2], 43), .7, .24, .2, 1.2), at + 3, .08)
            a = near(pcs[0], 55)
            for q, m in enumerate((a, near(pcs[1], a), near(pcs[2], a), a + 12, near(pcs[2], a), near(pcs[1], a))):
                S.put(pluck(m, .5, .2 if q % 3 == 0 else .14, .6), at + q, .3)
            if p:
                for q, v in ((0, .3), (2, .1), (3, .22), (5, .1)):
                    S.put(drum(v), at + q, .1)
                for q in range(6):
                    S.put(shaker(.07 if q % 3 == 0 else .035), at + q, .05)
            if p == 1 or b > 7:
                for m in {near(x, 55) for x in pcs}:
                    S.put(strings(m, 6 * S.s, .08), at, .4)
        if p == 1:
            lead(S, lambda m, d, v: pluck(m, d + .4, v, .7), o, .34)
            lead(S, flute, o, .1)
        else:
            lead(S, flute, o, .3)
    return S.mix(room=2.2)


def calm():  # 紅葉の山・湖・雪の山。ピアノと弦
    S = Song(76, 4, 'Am F C G Am F Dm E F G Em Am Dm G C E', """E5 2,C5 1,B4 1
A4 3,C5 1
G5 2,E5 1,D5 1
D5 3,r 1
C5 1,E5 1,A5 2
F5 1,E5 1,C5 2
D5 1.5,E5 .5,F5 1,A4 1
B4 3,r 1
A5 2,G5 1,F5 1
G5 1.5,F5 .5,D5 2
E5 2,B4 1,D5 1
C5 3,r 1
F5 1,E5 1,D5 1,A4 1
B4 1,D5 1,G5 2
E5 3,r 1
r 2,G#4 1,B4 1""")
    S.start(2)
    for p in range(2):
        o = p * S.len
        for b, c in enumerate(S.chords):
            _, pcs, bass = chord(c)
            at, a = o + b * 4, near(bass, 45)
            S.put(piano(near(bass, 36), 3.6 * S.s, .3), at, .25)
            for q, m in enumerate((a, near(pcs[2], a), near(pcs[0], a + 7), near(pcs[1], a + 7)) * 2):
                S.put(piano(m, .9 * S.s, .15 if q % 4 else .19), at + q / 2, .3)
            if p or b > 7:
                for m in {near(x, 57) for x in pcs}:
                    S.put(strings(m, 4 * S.s, .11), at, .5)
        lead(S, piano, o, .42, send=.4)
        if p:
            lead(S, flute, o, .15, send=.5)
    return S.mix(room=2.8)


def home():  # 題名と、ふだんの1年。ピアノから始まり、あとで笛が重なる
    S = Song(82, 4, 'G D Em C G Bm Am D C D Bm Em Am D G G', """B4 1,D5 1,G5 2
F#5 1.5,E5 .5,D5 2
E5 1,G5 1,B5 1,A5 1
G5 1,E5 1,C5 2
B4 1,D5 1,G5 1,A5 1
B5 1.5,A5 .5,F#5 2
E5 1,C5 1,A4 1,C5 1
D5 3,r 1
E5 1,G5 1,C6 2
A5 1,F#5 1,D5 2
F#5 1,D5 1,B4 1,D5 1
E5 3,r 1
C5 1,E5 1,A5 1,G5 1
F#5 1,E5 1,D5 1,C5 1
B4 1,D5 1,G4 2
r 4""")
    S.start(2)
    for p in range(2):
        o = p * S.len
        for b, c in enumerate(S.chords):
            _, pcs, bass = chord(c)
            at, a = o + b * 4, near(bass, 43)
            last = p and b == 15
            S.put(piano(near(bass, 36), 3.5 * S.s, .3), at, .25)
            for q, m in enumerate((a, near(pcs[2], a), near(pcs[0], a + 7), near(pcs[1], a + 7)) * (1 if last else 2)):
                S.put(piano(m, .9 * S.s, .15), at + q / 2, .3)
            if p or b > 7:
                for m in {near(x, 57) for x in pcs}:
                    S.put(strings(m, 4 * S.s, .09), at, .5)
            if p:
                for q in (1, 3):
                    strum(S, at + q, pcs, 55, .09, .6)
        lead(S, piano, o, .42, send=.35)
        if p:
            lead(S, flute, o, .17, send=.45)
    return S.mix(loop=False, room=2.4)


def win():
    S = Song(116, 4, 'D G A D', 'A4 .5,D5 .5,F#5 1,A5 2\nB5 1,A5 .5,G5 .5,B5 2\nC#6 1,B5 .5,A5 .5,E5 1,A5 1\nD6 4')
    S.start(1)
    for b, c in enumerate(S.chords):
        _, pcs, bass = chord(c)
        S.put(pluck(near(bass, 38), 2, .5, .25, 1.5), b * 4, .1)
        S.put(drum(.4), b * 4, .1)
        for q in ((0,) if b == 3 else (0, 1, 2, 3)):
            strum(S, b * 4 + q, pcs, 52, .22, 1.5 if b == 3 else .4)
        for m in {near(x, 57) for x in pcs}:
            S.put(strings(m, 4 * S.s, .14), b * 4, .5)
    lead(S, flute, 0, .34)
    lead(S, bars, 0, .3)
    return S.mix(loop=False)


def lose():
    S = Song(76, 4, 'Bm G D', 'F#5 1.5,D5 .5,B4 2\nB4 1,D5 1,G5 1,F#5 1\nD5 4')
    S.start(1)
    for b, c in enumerate(S.chords):
        _, pcs, bass = chord(c)
        S.put(piano(near(bass, 38), 3.6 * S.s, .32), b * 4, .3)
        for m in {near(x, 55) for x in pcs}:
            S.put(strings(m, 4 * S.s, .12), b * 4, .5)
    lead(S, piano, 0, .42, send=.4)
    return S.mix(loop=False, room=2.6)


def mp3(x, rate='64k'):
    return subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-b:a', rate, '-f', 'mp3', '-'], input=x.astype('<f4').tobytes(), capture_output=True, check=True).stdout


def js(name, **parts):
    p = ROOT / f'assets/golf/bgm_{name}.js'
    p.write_text('// 手で直さない。tool/golf/music.py が作る\nObject.assign(BGM, {' + ', '.join(f"{k}: '{v if isinstance(v, str) else v}'" for k, v in parts.items()) + '});\n', encoding='utf8', newline='\n')
    print(p.name, p.stat().st_size // 1024, 'KB')


b64 = lambda x: base64.b64encode(mp3(x)).decode()
if __name__ == '__main__':
    want = sys.argv[1:] or ['day', 'sea', 'hill', 'calm', 'end', 'home']
    for n in want:
        if n == 'end':
            js('end', win=b64(win()), lose=b64(lose()))
        elif n == 'home':
            (ROOT / 'assets/audio').mkdir(exist_ok=True)
            (ROOT / 'assets/audio/home.mp3').write_bytes(mp3(home(), '80k'))
        else:
            x = globals()[n]()
            pad = int(.12 * R)  # 前後に少し重ねておき、試合の側は中だけを回す。mp3 の頭の空きに左右されない
            js(n, **{n: b64(np.concatenate([x[-pad:], x, x[:pad]])), n + 'Len': f'{len(x) / R:.6f}'})
