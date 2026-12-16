"""国土地理院ベクトルタイルの県境の線を取り出す。最小の MVT 読み取り。"""
import math
import urllib.request
from concurrent.futures import ThreadPoolExecutor
def vi(b,i):
    r=s=0
    while True:
        c=b[i]; i+=1; r|=(c&127)<<s; s+=7
        if c<128: return r,i
def flds(b):
    i=0
    while i<len(b):
        k,i=vi(b,i); w=k&7
        if w==0: v,i=vi(b,i)
        elif w==2: n,i=vi(b,i); v=b[i:i+n]; i+=n
        elif w==5: v=b[i:i+4]; i+=4
        else: v=b[i:i+8]; i+=8
        yield k>>3,w,v
def pk(b):
    i=0; o=[]
    while i<len(b): v,i=vi(b,i); o.append(v)
    return o
zz=lambda n:(n>>1)^-(n&1)
def val(b):
    for f,w,v in flds(b): return v.decode() if f==1 else (zz(v) if f==6 else v)
def layers(b):
    for f,_,l in flds(b):
        if f!=3: continue
        name="";keys=[];vals=[];fe=[];ext=4096
        for g,_,v in flds(l):
            if g==1:name=v.decode()
            elif g==2:fe.append(v)
            elif g==3:keys.append(v.decode())
            elif g==4:vals.append(val(v))
            elif g==5:ext=v
        out=[]
        for x in fe:
            t=[];geo=[]
            for g,_,v in flds(x):
                if g==2:t=pk(v)
                elif g==4:geo=pk(v)
            p={keys[t[i]]:vals[t[i+1]] for i in range(0,len(t),2)}
            ls=[];i=0;X=Y=0
            while i<len(geo):
                c=geo[i]&7;n=geo[i]>>3;i+=1
                if c==7: continue
                for _ in range(n):
                    X+=zz(geo[i]);Y+=zz(geo[i+1]);i+=2
                    if c==1: ls.append([])
                    ls[-1].append((X/ext,Y/ext))
            out.append((p,ls))
        yield name,out


def boundary(Z, box, cache):
    N = 2 ** Z
    cache.mkdir(exist_ok=True)
    tx = lambda lo, la: ((lo + 180) / 360 * N, (1 - math.log(math.tan(math.radians(la)) + 1 / math.cos(math.radians(la))) / math.pi) / 2 * N)
    ll = lambda x, y: (x / N * 360 - 180, math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y / N)))))
    x0, y1 = map(int, tx(box[0], box[1]))
    x1, y0 = map(int, tx(box[2], box[3]))

    def tile(a):
        p = cache / f"{Z}_{a[0]}_{a[1]}.pbf"
        if not p.exists():
            p.write_bytes(urllib.request.urlopen(urllib.request.Request(f"https://cyberjapandata.gsi.go.jp/xyz/experimental_bvmap/{Z}/{a[0]}/{a[1]}.pbf", headers={"User-Agent": "Mozilla/5.0"}), timeout=30).read())
        return a, p.read_bytes()
    o = []
    with ThreadPoolExecutor(6) as ex:
        for (x, y), b in ex.map(tile, [(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]):
            for n, fs in layers(b):
                if n == "boundary":
                    o += [[ll(x + u, y + v) for u, v in l] for p, ls in fs if p.get("ftCode") == 1211 for l in ls]
    return o
