# 立体のコースを写した png（1200×673）を、水彩風の webp にする。python tool/paint.py 元の置き場 名前…
import sys,numpy as np
from PIL import Image,ImageFilter
def kuwahara(a,r):
    f=a.astype(np.float32); L=f.mean(2); P=lambda x:np.pad(x,[(r+1,r),(r+1,r)]+[(0,0)]*(x.ndim-2),mode='edge').cumsum(0,dtype=np.float64).cumsum(1,dtype=np.float64)
    h,w=L.shape; n=(r+1)**2; S=[P(f),P(L),P(L*L)]; best=np.full((h,w),1e18); out=np.zeros_like(f)
    for dy in (0,r):
        for dx in (0,r):
            box=lambda c:(c[dy+r+1:dy+r+1+h,dx+r+1:dx+r+1+w]-c[dy:dy+h,dx+r+1:dx+r+1+w]-c[dy+r+1:dy+r+1+h,dx:dx+w]+c[dy:dy+h,dx:dx+w])/n
            m=box(S[1]); v=box(S[2])-m*m; k=v<best; best[k]=v[k]; out[k]=box(S[0])[k]
    return out
rng=np.random.default_rng(3); src,names=sys.argv[1],sys.argv[2:]
for n in names:
    a=np.array(Image.open(f'{src}/{n}.png').convert('RGB')); o=kuwahara(kuwahara(a,4),3); g=np.array(Image.fromarray(a).convert('L').filter(ImageFilter.GaussianBlur(1.2)),np.float32); e=np.hypot(*np.gradient(g))
    o=o*(1-np.clip(e/90,0,.35))[...,None]; H,W=g.shape
    big=np.array(Image.fromarray((rng.random((H//60+2,W//60+2))*255).astype('uint8')).resize((W,H),3),np.float32)/255-.5; fine=np.array(Image.fromarray((rng.random((H,W))*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1)),np.float32)/255-.5
    o=255-(255-o)*(.84+big*.16+fine*.3)[...,None]; o=o*np.array([1.0,.99,.96]); im=Image.fromarray(np.clip(o,0,255).astype('uint8')); im.save(f'assets/art/{n}.webp',quality=82)
