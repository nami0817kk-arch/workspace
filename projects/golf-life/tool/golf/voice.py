"""人の声を作る。先に VOICEVOX を起動しておく。python tool/golf/voice.py [--read]（--read は読みだけを並べる）
相手の言葉は lib/text.dart の foeTalks から拾うので、言葉を直したらここを回し直す。読みは --read で必ず目で確かめる。
声は「VOICEVOX:話者名」の表記で商用に使えるものだけ（lib/text.dart の voiceCredit と、App Store の説明に書く）
"""
import base64, io, json, pathlib, re, subprocess, sys, urllib.parse, urllib.request, wave
import imageio_ffmpeg
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
ENGINE, R = 'http://127.0.0.1:50021', 24000
# 人: (話者, 喜びの話者, 高さ, 速さ)
CAST = {
    'boy': (100, 100, .03, 1.1), 'girl': (8, 8, 0, 1.1),  # 黒沢冴白、春日部つむぎ
    'chichi': (11, 39, -.02, 1.0), 'shota': (32, 32, .04, 1.12),  # 玄野武宏、白上虎太郎
    'himuro': (21, 21, 0, 1.04), 'himuro_f': (14, 14, 0, 1.02),  # 剣崎雌雄、冥鳴ひまり
    'kurose': (11, 39, .02, 1.08), 'kurose_f': (16, 16, 0, 1.22),  # 玄野武宏、九州そら
    'amano': (12, 32, .02, 1.12), 'amano_f': (10, 10, 0, 1.12),  # 白上虎太郎、雨晴はう
}
# 上がったときの声。game.js の rank と同じ並び（勝負を決めた、バーディー以上、パー、ボギー、それより悪い）
SHOUT = {
    'boy': ['やったー！', 'よっしゃあ！', 'よし！', 'くっ……', 'うそだろ……'], 'girl': ['やったー！', 'やったー！', 'よし！', 'うーん……', 'そんなー……'],
    'chichi': ['入ったぞ！', 'よーし！', 'うん、よし', 'うーん……', 'まいったな……'], 'shota': ['やったー！', 'よっしゃあ！', 'よし！', 'ああー……', 'うわあ……'],
    'himuro': ['よし！', 'よし', 'ふう', '……くっ', 'まだだ'], 'kurose': ['おおーし！', 'よーし！', 'うん', 'うーん……', 'くそっ'],
    'amano': ['やったー！', 'いえーい！', 'いいね！', 'あちゃあ', 'うわあ……'],
    'himuro_f': ['やった……！', 'よし', 'ふう', '……くっ', '……まだ'], 'kurose_f': ['やった！', 'よーし！', 'うん', 'ううん……', 'もう！'],
    'amano_f': ['やったー！', 'いえーい！', 'いいね！', 'あちゃあ', 'うわあ……'],
}
ULTS = {'天越え': 'あまごえ！', '一本道': 'いっぽんみち！', '水切り': 'みずきり！'}
# 読みの直し。画面の文は変えず、声だけに効く
READ = {'敵同士': '敵どうし', '……': '、', '1度': 'いちど', '1回': 'いっかい', '3回': 'さんかい', '1球': 'いっきゅう'}
CROWD = {'nice': 'ナイスショット！', 'niceon': 'ナイスオン！', 'nicein': 'ナイスイン！', 'ooh': 'おおー！'}
CALL = {'h1': '1番ホール', 'h2': '2番ホール', 'h3': '3番ホール', 'h16': '16番ホール', 'h17': '17番ホール', 'h18': '18番ホール', 'hx': '延長戦', 'p3': 'パー、スリー', 'p4': 'パー、フォー', 'p5': 'パー、ファイブ'}


def ask(path, data=None):
    q = urllib.request.Request(ENGINE + path, data=data, headers={'Content-Type': 'application/json'}, method='POST')
    return urllib.request.urlopen(q, timeout=120).read()


def say(text, who, joy=False, tone=1.2):
    sid, glad, pitch, speed = who
    sid, t = glad if joy else sid, text
    for a, b in READ.items():
        t = t.replace(a, b)
    q = json.loads(ask(f'/audio_query?speaker={sid}&text={urllib.parse.quote(t.strip("、"))}'))
    if '--read' in sys.argv:
        print(f'  {text}\t{q["kana"]}')
        return None
    q.update(speedScale=speed, pitchScale=pitch, intonationScale=tone, prePhonemeLength=.03, postPhonemeLength=.08, outputSamplingRate=R, outputStereo=False)
    with wave.open(io.BytesIO(ask(f'/synthesis?speaker={sid}', json.dumps(q).encode()))) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32) / 32768
    loud = np.sqrt(np.mean(x[np.abs(x) > .02] ** 2))  # 声の大きさをそろえる
    return np.tanh(x * .2 / loud)


def far(xs, n=.5):
    """まわりの人が、ばらばらに言う声。少し遠くて、響く"""
    rng = np.random.default_rng(3)
    y = np.zeros(max(map(len, xs)) + int(1.0 * R))
    for x in xs:
        for _ in range(2):
            i = int(rng.uniform(0, .16) * R)
            y[i:i + len(x)] += x * rng.uniform(.5, 1)
    ir = rng.normal(size=int(n * R)) * np.exp(-np.arange(int(n * R)) / R * 11)
    ir[0] = 9
    y = np.convolve(y, ir)[:len(y)]
    f = np.fft.rfft(y)
    hzs = np.fft.rfftfreq(len(y), 1 / R)
    y = np.fft.irfft(f / (1 + (hzs / 3800) ** 4) / (1 + (180 / np.maximum(hzs, 1)) ** 4), len(y))
    return y / np.abs(y).max() * .8


def mp3(x):
    return base64.b64encode(subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-b:a', '40k', '-f', 'mp3', '-'], input=x.astype('<f4').tobytes(), capture_output=True, check=True).stdout).decode()


src = (ROOT / 'lib/text.dart').read_text(encoding='utf8')
block = src[src.index('const foeTalks = {'):]
talks = [dict(re.findall(r"'(\w+)': '([^']*)'", l)) for l in block[:block.index('\n};')].splitlines()[1:]]
FOE = ['chichi', 'himuro', 'amano', 'himuro', 'kurose', 'kurose', 'amano', 'kurose', 'himuro', 'amano', 'himuro', 'amano', 'himuro', 'himuro']  # life.dart の route と同じ並び
assert len(talks) == len(FOE) and all(len(t) == 5 for t in talks), [len(t) for t in talks]
mother = dict(re.findall(r"'(\w+)': '([^']*)'", re.search(r'const motherTalk = (.*)', src)[1]))
assert len(mother) == 5
only = [a for a in sys.argv[1:] if not a.startswith('-')]
total = 0
for who, cast in CAST.items():
    if only and who not in only:
        continue
    print(who)
    out = {str(i): say(t, cast, i < 2, 1.4) for i, t in enumerate(SHOUT[who])}
    if who not in ('chichi', 'shota'):
        out |= {k: say(t, cast, False, 1.5) for k, t in ULTS.items()}
    for foe, t in zip(FOE, talks):
        if foe == who.replace('_f', ''):
            out |= {v: say(v, cast, k in ('own', 'good')) for k, v in t.items()}
    if who in ('boy', 'girl'):  # 2代目からは、前の主人公が親として言う
        out |= {v: say(v, cast, k in ('own', 'good')) for k, v in (talks[0] if who == 'boy' else mother).items()}
    if out['0'] is not None:
        p = ROOT / f'assets/golf/voice_{who}.js'
        p.write_text(f'// 手で直さない。tool/golf/voice.py が作る\nVOICE.{who} = ' + json.dumps({k: mp3(x) for k, x in out.items()}, ensure_ascii=False) + ';\n', encoding='utf8', newline='\n')
        total += p.stat().st_size
if not only or 'crowd' in only:
    print('crowd')
    mob = [(12, 12, 0, 1.05), (11, 11, 0, 1.0), (8, 8, 0, 1.05), (21, 21, -.02, 1.02), (16, 16, 0, 1.0)]
    out = {k: [say(t, m, tone=1.3) for m in mob] for k, t in CROWD.items()}
    calls = {k: say(t, (16, 16, 0, 1.0), tone=1.0) for k, t in CALL.items()}
    if calls['h1'] is not None:
        p = ROOT / 'assets/golf/voice_crowd.js'
        p.write_text('// 手で直さない。tool/golf/voice.py が作る\nVOICE.crowd = ' + json.dumps({**{k: mp3(far(x)) for k, x in out.items()}, **{k: mp3(x) for k, x in calls.items()}}) + ';\n', encoding='utf8', newline='\n')
        total += p.stat().st_size
print(total // 1024, 'KB')
