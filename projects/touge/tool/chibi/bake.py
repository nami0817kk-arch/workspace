"""ちび絵（chibi.js × cast.js）を assets/game/ の画像に焼く。直したら回す。手元の Edge を使う（playwright・Pillow が要る）
  python tool/chibi/bake.py            全部（1/4 ずつ回すなら 0/4 1/4 2/4 3/4 を付けて並べる）
  python tool/chibi/bake.py ace n12    その人だけ
cut_X(_smile/_sad/_fire).webp=上半身  X.jpg=丸い顔  ride_ up_ low_ out_X.webp=走る絵10こま（左向き）  w_foe*・w_crowd*=道の絵
"""
import io, math, sys
from pathlib import Path
from PIL import Image, ImageChops
from playwright.sync_api import sync_playwright
HERE = Path(__file__).parent; OUT = HERE.parents[1] / 'assets/game'; args = sys.argv[1:]
src = ''.join((HERE / f).read_text(encoding='utf-8') for f in ('chibi.js', 'cast.js')).replace("import { make } from './chibi.js';", '').replace('export ', '')
POSE = {'ride': ('ride', ''), 'up': ('dash', 'fire'), 'low': ('low', 'fire'), 'out': ('out', 'sad')}

with sync_playwright() as pw:
    b = pw.chromium.launch(channel='msedge', headless=True); g = b.new_page(viewport={'width': 3600, 'height': 640}); g.on('pageerror', lambda e: sys.exit(f'絵の部品が壊れている: {e}'))
    g.set_content('<style>body{margin:0;background:none;display:flex}svg{flex:none;display:block}</style><body>'); g.add_script_tag(content=src + ';window.A={chibi,TEAM,FOLK,ACES,PACK,make}')
    def shot(js, w, h, n):  # js=SVG の列。n 枚を横に並べて撮る
        g.evaluate('([js,w,h])=>{document.body.innerHTML=eval(js).join("");for(const e of document.querySelectorAll("svg")){e.setAttribute("width",w);e.setAttribute("height",h)}}', [js, w, h])
        return Image.open(io.BytesIO(g.screenshot(omit_background=True, clip={'x': 0, 'y': 0, 'width': w * n, 'height': h}))).convert('RGBA')
    ride = lambda who, wear, pose, mood, w: shot(f"[...Array(10)].map((_,i)=>A.chibi({who},'{mood}',{{...{wear},ph:{1.2}-i*{math.tau / 10}}},'{pose}'))", w, w, 10)
    save = lambda im, n, q=82: im.save(OUT / n, quality=q, method=6)
    def bust(kind, k, moods, name=None):
        name = name or k; im = shot(f"{moods}.map(m=>A.chibi(A.{kind}.{k},m).replace(/viewBox=\"[^\"]+\"/,'viewBox=\"-25 -8 350 350\"'))", 640, 640, len(moods))
        for i, m in enumerate(moods): save(im.crop((i * 640, 0, i * 640 + 640, 640)), f'cut_{name}{"_" + m if m else ""}.webp')
        f = im.crop((104, 2, 564, 462)); c = Image.new('RGBA', f.size, '#cfe9e2'); c.alpha_composite(f); c.convert('RGB').resize((160, 160), Image.LANCZOS).save(OUT / f'{name}.jpg', quality=88)
    def member(k):
        bust('TEAM', k, ['', 'smile', 'sad', 'fire'])
        for n, (pose, mood) in POSE.items(): save(ride(f'A.TEAM.{k}', f'{{cap:A.TEAM.{k}.helm}}', pose, mood, 360), f'{n}_{k}.webp', 65)
    def foe(i):  # 白い服と黒い服の差＝色を塗る所
        for n, pose, mood in (('u', 'dash', 'fire'), ('l', 'low', '')):
            a, k = [ride(f'A.PACK[{i}]', f"{{main:'{c}',sub:'#ffffff',cap:'{c}',accent:'#8d929d'}}", pose, mood, 200) for c in ('#ffffff', '#000000')]; save(a, f'w_foe{i}{n}.webp', 76)
            d = ImageChops.difference(a.convert('RGB'), k.convert('RGB')).convert('L').point(lambda v: min(255, max(0, v - 12) * 3)); m = Image.new('RGBA', a.size, '#fff'); m.putalpha(ImageChops.multiply(d, a.getchannel('A'))); save(m, f'w_foe{i}{n}_m.webp', 60)
    def crowd(j):
        js = """(()=>{let s=%d;const r=()=>(s=(s*1664525+1013904223)>>>0)/4294967296,U=[],C=['#e8743b','#39a9e0','#f2c230','#ffffff','#5fa04f','#e87bb0','#8a68b8','#d8332f'];return [...Array(8)].map((_,i)=>{const p=A.make(r,U);U.push(p);p.extra=p.extra.filter(x=>x!='shades');return A.chibi(p,i%%3?'smile':'',{kind:'track',main:C[(i*3+%d)%%8],sub:'#fff',pants:['#4a5068','#6b5a4a','#3a4452'][i%%3]},['both','fist','both','thumb'][i%%4])})})()""" % (5 + j * 13, j)
        im = shot(js, 226, 300, 8); o = Image.new('RGBA', (74 * 8 + 80, 300))
        for i in [0, 2, 4, 6, 1, 3, 5, 7]: o.alpha_composite(im.crop((i * 226, 0, i * 226 + 226, 300)).resize((int(226 * .94), 282) if i % 2 == 0 else (226, 300), Image.LANCZOS), (max(0, min(i * 74 - 40, o.width - 226)), 0 if i % 2 == 0 else 0))
        save(o, f'w_crowd{j}.webp')
    team, folk, aces = [list(g.evaluate(f'Object.keys(A.{k})')) for k in ('TEAM', 'FOLK', 'ACES')]
    jobs = [(k, lambda k=k: member(k)) for k in team] + [(k, lambda k=k: bust('FOLK', k, [''])) for k in folk] + [(k, lambda k=k: bust('ACES', k, ['', 'smile', 'sad', 'fire'])) for k in aces] + [(f'foe{i}', lambda i=i: foe(i)) for i in range(6)] + [(f'crowd{j}', lambda j=j: crowd(j)) for j in (0, 1)]
    if args and '/' in args[0]: i, n = map(int, args[0].split('/')); jobs = jobs[i::n]
    elif args: assert not (x := set(args) - {k for k, _ in jobs}), x; jobs = [j for j in jobs if j[0] in args]
    for _, f in jobs: f()
    print(len(jobs), '人'); b.close()
