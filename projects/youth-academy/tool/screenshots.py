"""App Store の掲載画像（iPhone 中型 1206×2622）と、課金の審査用画像を作る。

手元の Edge を画面なしで開き、点検用のおまかせで3年進めた世界で場面を作って撮り、見出しを付ける。
撮る道具と見出しの付け方は、ひかりの指名の tool（screenshots.py・store_images.py）を借りる。
使い方: node web/tool/build.js && python tool/screenshots.py  → build/screenshots（素の画面）・build/store（掲載用）・build/iap（審査用）
"""
import asyncio
import base64
import functools
import http.server
import json
import sys
import threading
import time
import urllib.request
from pathlib import Path

import websockets
from PIL import Image

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE.parent / 'hikari7' / 'tool'))
import screenshots as ss  # noqa: E402
import store_images as si  # noqa: E402

WEB = HERE / 'app' / 'assets' / 'web'
PORT, DEBUG = 8961, 9361
W, H, DPR = 402, 874, 3

# アプリの中にいるふり（橋の受け口だけ置く）。価格は課金の審査用の1枚にだけ出す
BOOT = "window.YouthApp={postMessage:function(){}};"
START = """(function(){const Y=YA,A=Y._ui.app;
const w=Y.newWorld(4217,Y.makeStart({name:'高瀬',career:'grind',club:2}));
for(let i=0;i<3;i++)Y.simulate(w,{until:'year',stopOnImportant:false});
for(let i=0;i<8;i++)Y.simulate(w,{until:'week',stopOnImportant:false});
w.events=[];w.forced=[];w.kzNow=[];w.fxQ=[];w.tut={on:false};w.introSeen=true;w.coachSeen=new Proxy({},{get:()=>1});
A.w=w;window.__w=w;window.__close=function(){document.querySelectorAll('.sheet,.fxov,.toast').forEach(e=>e.remove());w.kzNow=[];w.events=[];};
window.__kid=Object.values(w.players).filter(p=>p.pos!=='GK'&&!p.awake&&!p.kd).sort((a,b)=>Y.rating(b)-Y.rating(a))[0];
A.tab='home';A.view='pre';Y._ui.render();return true;})()"""
HEAD = "const Y=YA,A=Y._ui.app,w=window.__w,k=window.__kid;__close();"
EYE = ("k.kd={t:'eye',c:null,w0:w.year*40+w.week-8,len:12,fit:'yes'};k.star=true;w.kzW=null;A.tab='home';A.holdPrompts=false;"
       "w.kzNow=[Y.kizukiMake(w,k,'match')||Y.kizukiMake(w,k,'prac')];")
# (名前, 場面を作る JS, 待つ秒, 見出し, 添え書き)
SCENES = [
    ('eye', EYE + "Y._ui.render();", 1.5, '見えた瞬間、化ける。', '課題に苦しむ選手に、気づきの場面が来る'),
    ('awake', "k.awake=null;k.kd=null;Y.awaken(w,k);w.events=[];w.forced=[];A.tab='home';Y._ui.render();Y.awakeShow(w,k,function(){});", 4, '覚醒の形は、80種類', '目覚めた選手だけの特性が身につく'),
    ('kadai', "Y.kadaiActive(w).slice(0,2).forEach(p=>{p.kd=null;p.star=false;});w.phase='plan';var f=Object.values(w.players).find(p=>!p.kd&&!p.awake&&p.id!==k.id&&p.pos!=='GK');A.tab='home';Y._ui.render();Y.kadaiPicker(w,f,Y._ui.render);", 1.5, '武器と弱点を見抜いて課題を出す', '10種類の課題。合うかどうかは、あなたの目しだい'),
    ('pre', "w.phase='match';A.tab='match';A.view='pre';Y._ui.render();[...document.querySelectorAll('#main button')].find(e=>/おまかせ編成/.test(e.textContent)).click();var t=document.querySelector('.toast');if(t)t.remove();", 4.5, '先発と戦い方を、あなたが決める', '布陣と、戦い方の型を選んで試合へ'),
    ('paper', "A.tab='home';Y._ui.render();Y.paperModal(w,w.papers[w.papers.length-1]);", 2, '試合の翌朝、一面を飾る', '公式戦のたびに、実際の記録から紙面ができる'),
    ('players', "A.tab='players';A.pOpen=false;A.pSel=null;Y._ui.render();", 1.5, '一人ひとりの成長を、3年間見守る', '高1から高3まで。毎年11人が入り、巣立っていく'),
    ('career', "A.tab='home';Y._ui.render();var a=(w.alumni||[]).filter(x=>(x.seasons||x.hist||[]).length||x.club).sort((x,y)=>(y.ovr||0)-(x.ovr||0))[0];Y.careerPage(w,a);", 1.5, '送り出した後も、物語は続く', '教え子のプロでの成績、移籍、代表入りを追える'),
]
BAD = ['undefined', 'NaN', '¥', '点検用', 'ストアに接続中', 'おまかせ進行', '[object', 'はじめに', '今週の試合はありません']


async def go():
    edge, prof = ss.open_edge('youth-shots-', DEBUG)
    try:
        for _ in range(80):
            try:
                tabs = json.load(urllib.request.urlopen(f'http://127.0.0.1:{DEBUG}/json'))
                break
            except OSError:
                time.sleep(.2)
        url = next(t['webSocketDebuggerUrl'] for t in tabs if t.get('type') == 'page')
        async with websockets.connect(url, max_size=2 ** 28, ping_interval=None) as ws:
            tab = ss.Tab(ws)
            await tab.call('Page.enable')
            await tab.call('Page.addScriptToEvaluateOnNewDocument', source=BOOT)
            await tab.call('Emulation.setDeviceMetricsOverride', width=W, height=H, deviceScaleFactor=DPR, mobile=True)
            await tab.call('Page.navigate', url=f'http://127.0.0.1:{PORT}/index.html')
            for _ in range(100):
                if await tab.js("typeof YA==='object'&&!!YA._ui&&document.readyState==='complete'"):
                    break
                await asyncio.sleep(.1)
            await tab.js(START)

            async def shot(name, js, wait, out, allow_price=False):
                await tab.js('(function(){' + HEAD + js + '})();true')
                await asyncio.sleep(wait)
                text = await tab.js("document.body.innerText")
                bad = [b for b in BAD if b in text and not (allow_price and b == '¥')]
                assert not bad, (name, bad)
                r = await tab.call('Page.captureScreenshot', format='png')
                out.mkdir(parents=True, exist_ok=True)
                p = out / f'{name}.png'
                p.write_bytes(base64.b64decode(r['data']))
                im = Image.open(p).convert('RGB')
                assert im.size == (W * DPR, H * DPR), im.size
                lo, hi = im.convert('L').getextrema()
                assert hi - lo > 40, f'{name}: 白紙'
                im.save(p)
                return im

            store = HERE / 'build' / 'store'
            store.mkdir(parents=True, exist_ok=True)
            for i, (name, js, wait, head, sub) in enumerate(SCENES, 1):
                im = await shot(name, js, wait, HERE / 'build' / 'screenshots')
                si.compose(im, head, sub).save(store / f'{i:02d}_{name}.png')
                print('ok', name)
            prices = "Y.shopPrices={youth_remove_ads:'¥610',youth_keen_eye:'¥800',youth_save_slot:'¥250',youth_ticket_1:'¥250',youth_ticket_3:'¥610'};"
            await shot('shop', prices + "A.tab='more';A.mt='shop';Y._ui.render();var b=[...document.querySelectorAll('#main .tabs button')].find(e=>e.textContent==='ショップ');b.click();", 1.5, HERE / 'build' / 'iap', True)
            # 3枚まとめは下にあるので、審査用にもう1枚
            await shot('shop_ticket3', "[...document.querySelectorAll('#main *')].find(e=>!e.children.length&&/3枚/.test(e.textContent)).scrollIntoView({block:'center'});", 1, HERE / 'build' / 'iap', True)
            print('ok shop')
    finally:
        ss.close_edge(edge, prof)


if __name__ == '__main__':
    si.BG_TOP, si.BG_BOT, si.GOLD = (20, 58, 120), (6, 14, 34), (255, 214, 90)
    h = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(WEB))
    srv = http.server.ThreadingHTTPServer(('127.0.0.1', PORT), h)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    try:
        asyncio.run(go())
    finally:
        srv.shutdown()
