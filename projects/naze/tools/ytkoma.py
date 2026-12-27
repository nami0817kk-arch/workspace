"""伸びている動画の小さなコマを 48 枚並べる(2026-12-28)。画面の替え方と章の配分を見るためだけに使い、絵は使わない。出力は git の外。

  python tools/ytkoma.py 出力フォルダ 動画ID [動画ID …]
"""
import re,json,subprocess,sys,io
from PIL import Image
out=sys.argv[1]; UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131 Safari/537.36"
def get(u): return subprocess.run(["curl","-sL","-m","40","-A",UA,"-H","Accept-Language: ja",u],capture_output=True).stdout
for v in sys.argv[2:]:
    t=get("https://www.youtube.com/watch?v="+v).decode("utf-8","replace")
    m=re.search(r'"playerStoryboardSpecRenderer":\{"spec":"((?:\\.|[^"\\])*)"',t)
    if not m: print(v,"なし"); continue
    p=json.loads('"'+m[1]+'"').split("|"); base=p[0]; L=len(p)-2; a=p[-1].split("#")
    w,h,n,c,r=map(int,a[:5]); print(v,"コマ",n,"1コマ",a[5],"ms",w,h,c,r)
    ims=[]
    for k in range((n+c*r-1)//(c*r)):
        u=base.replace("$L",str(L)).replace("$N",a[6].replace("$M",str(k)))+"&sigh="+a[7]
        try: im=Image.open(io.BytesIO(get(u))).convert("RGB")
        except Exception as e: print("NG",k); continue
        for y in range(im.height//h):
            for x in range(im.width//w): ims.append(im.crop((x*w,y*h,x*w+w,y*h+h)))
    ims=ims[:n]; ims=ims[::max(1,len(ims)//48)][:48]
    S=Image.new("RGB",(8*w,((len(ims)+7)//8)*h))
    for i,im in enumerate(ims): S.paste(im,(i%8*w,i//8*h))
    S.save(f"{out}/{v}.jpg",quality=88)
