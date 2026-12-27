"""人の絵から、切り抜き（cut_名前.webp）と、顔だけの表情ちがい（cut_名前_表情.webp）を作る。

python cast.py 出力フォルダ [確認用の画像]   … tennis-life の直下で実行。元の絵は assets/art
眉・目・口の場所を少しだけ動かすので、同じ人の顔のまま増える。座標は元の絵の画素。
"""
import sys,os,cv2,numpy as np
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from cutman import cut,P
OUT=sys.argv[1];os.makedirs(OUT,exist_ok=True)
sm=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))

def bust(n):
    """なめらかな背景の胸像。背景の色を推定して透かす。"""
    im=np.array(Image.open(f'assets/art/{n}.webp').convert('RGB'));im=cv2.resize(im,None,fx=2,fy=2,interpolation=cv2.INTER_LANCZOS4);H,W=im.shape[:2]
    m=np.zeros((H+2,W+2),np.uint8)
    for x,y in((2,2),(W-3,2),(2,H//2),(W-3,H//2),(20,H-3)):
        if m[y+1,x+1]==0:cv2.floodFill(im.copy(),m,(x,y),0,(3,)*3,(3,)*3,4|cv2.FLOODFILL_MASK_ONLY|(255<<8))
    Y0,X0=np.mgrid[0:H,0:W]/H;src=cv2.erode(m[1:-1,1:-1],np.ones((3,3)))>0
    F=lambda y,x:np.stack([x**i*y**j for i in range(5) for j in range(5-i)],-1)
    q=np.argwhere(src)[::37];co=np.linalg.lstsq(F(q[:,0]/H,q[:,1]/H),im[src][::37].astype(float),rcond=None)[0]
    B=np.clip(F(Y0,X0)@co,0,255);D=np.linalg.norm(im-B,axis=2);near=(D<16).astype(np.uint8);_,lb=cv2.connectedComponents(near)
    o=m[1:-1,1:-1]>0;big=cv2.dilate(o.astype(np.uint8),np.ones((21,21)))>0;cnt=np.bincount(lb.ravel())
    o|=np.isin(lb,[k for k in np.unique(lb[big&(near>0)]) if k and cnt[k]>25])
    band=cv2.dilate(o.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)))>0
    a=np.where(band,np.clip((D-12)/85,0,1),1.);a[o]=np.minimum(a[o],np.clip((D[o]-12)/85,0,1))
    im=np.where((a>.02)[...,None],(im-(1-a[...,None])*B)/np.maximum(a,.15)[...,None],im)
    return np.clip(im,0,255).astype(np.uint8),a,2

def ink(f,pts,w,Z,c=(52,40,38)):
    k=4;b=cv2.resize(f,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC);n=len(pts)
    for i,(x,y) in enumerate(pts):
        t=i/(n-1);cv2.circle(b,(int(x*Z*k),int(y*Z*k)),max(1,int(w*(.45+.55*np.sin(np.pi*min(1,t*1.15)))*Z*k/2)),c,-1,cv2.LINE_AA)
    return cv2.resize(b,(f.shape[1],f.shape[0]),interpolation=cv2.INTER_AREA)
def skin(f,ells,Z,at):                                     # 近くの頬の色で埋める
    k=np.zeros(f.shape[:2],np.uint8)
    p=np.zeros(f.shape,np.float32)
    for (x,y,w,h),(ax,ay) in zip(ells,at):
        e=np.zeros_like(k);cv2.ellipse(e,(int(x*Z),int(y*Z)),(int(w*Z),int(h*Z)),0,0,360,255,-1);k|=e
        t=int(2*Z);c=np.median(f[int(ay*Z)-t:int(ay*Z)+t,int(ax*Z)-t:int(ax*Z)+t].reshape(-1,3),0);p[cv2.dilate(e,np.ones((int(9*Z)|1,)*2))>0]=c
    g=cv2.GaussianBlur(k,(0,0),1.5*Z)[...,None]/255
    return (p*g+f*(1-g)).astype(np.uint8)
def warp(f,Z,move,eye):
    H,W=f.shape[:2];Y,X=np.mgrid[0:H,0:W].astype(np.float32);sx,sy=X.copy(),Y.copy()
    for cx,cy,k,w,h,R in eye:
        cx,cy,w,h,R=[v*Z for v in(cx,cy,w,h,R)];d=sy-cy;s=np.abs(d)
        g=np.where(s<h*k,s/k,h+(s-h*k)*(R-h)/(R-h*k));g=np.where(s<R,g,s);u=1-sm((np.abs(X-cx)-w)/(.5*w));sy=cy+np.sign(d)*(u*g+(1-u)*s)
    for cx,cy,rx,ry,dx,dy in move:
        g=np.exp(-(((X-cx*Z)/(rx*Z))**2+((Y-cy*Z)/(ry*Z))**2));sx-=g*dx*Z;sy-=g*dy*Z
    return cv2.remap(f,sx.astype(np.float32),sy.astype(np.float32),cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REPLICATE)

# eye: 左右の目（中心x,y・横の半分）、brow: 眉の内がわ・外がわ（左右）、lip: 口の両はし、u: 動きの大きさ
WHO={
'mira':dict(eye=[(187,211,17),(271,208,20)],brow=[(203,188),(246,186),(165,187),(295,184)],lip=[(204,292),(265,290)],u=1,base='warm'),
'rival':dict(eye=[(177,229,19),(268,222,24)],brow=[(192,214),(231,212),(157,203),(285,195)],lip=[(209,301),(260,296)],u=1,base='focus'),
'w_rival':dict(eye=[(178,231,20),(270,223,24)],brow=[(190,209),(236,207),(155,200),(282,192)],lip=[(212,302),(254,300)],u=1,base='focus'),
'yuna':dict(eye=[(168,227,19),(263,219,23)],brow=[(178,204),(224,202),(145,195),(275,188)],lip=[(194,297),(257,291)],u=1,base='joy',grin=((227,302,45,21),(196,303),(256,299))),
'home':dict(eye=[(349,544,14),(405,542,15)],brow=[(362,533),(386,532),(340,527),(414,523)],lip=[(364,591),(398,589)],u=.55,base='focus'),
'w_home':dict(eye=[(341,414,14),(410,411,15)],brow=[(357,400),(388,399),(330,398),(423,392)],lip=[(366,461),(393,458)],u=.55,base='smile'),
}
def moods(n,c,im,Z):
    u=c['u'];(l,r),(bl,br,ol,or_),(ml,mr)=c['eye'],c['brow'],c['lip'];R=15*u+2;h=12*u
    B=lambda y,x=0:[(*bl,14*u,9*u,x*u,y*u),(*br,14*u,9*u,-x*u,y*u)];Ou=lambda y:[(*ol,13*u,9*u,0,y*u),(*or_,13*u,9*u,0,y*u)]
    M=lambda y,x=0:[(*ml,10*u,8*u,x*u,y*u),(*mr,10*u,8*u,-x*u,y*u)];E=lambda k:[(x,y,k,w,h*.85,max(R,h+3)) for x,y,w in(l,r)]
    f=im
    if g:=c.get('grin'):                                     # 開いた口を閉じる
        (x,y,w,hh),a,b=g;f=skin(im,[(x,y,w,hh)],Z,[(x-14,y-20)]);t=np.linspace(0,1,120)
        f=ink(f,[(a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k+3.5*np.sin(np.pi*k)) for k in t],2.0,Z)
        k=np.linspace(0,1,40);f=ink(f,[(x-8+16*q,y+15+1.5*np.sin(np.pi*q)) for q in k],1.4,Z,(196,140,118))
        c=dict(c,base='warm');ml,mr=a,b
    low=c['base']=='focus'                                   # もとから眉の寄った顔
    o={'warm':warp(f,Z,B(-4)+M(-1.5) if low else [],[]),'focus':f if low else warp(f,Z,B(6,2)+M(3.5,1),E(.88)),
       'worry':warp(f,Z,B(-7 if low else -4,1)+Ou(3)+M(3.5,1),E(.92)),'surprise':warp(f,Z,B(-7 if low else -5)+Ou(-4)+M(1.5,3),E(1.15)),
       'joy':im if 'grin' in c else warp(f,Z,B(-5 if low else -2)+M(-4),E(.82))}
    ey=[(x,y,w+(6 if u==1 else 3),h+(3 if u==1 else 4)) for x,y,w in(l,r)];b=skin(f,ey,Z,[(x,y+(27 if u==1 else 17)) for x,y,w in(l,r)])
    for i,(x,y,w) in enumerate((l,r)):
        t=np.linspace(0,1,120);b=ink(b,[(x+(2*k-1)*w,y+2*u+5*u*(1-(2*k-1)**2)-(2*u*(1-k) if i==0 else 2*u*k)) for k in t],2.0*max(u,.7),Z)
    return o,b,ey
def box(c,Z,H,W):
    u=c['u'];p=[(x-w-14*u,y-34*u) for x,y,w in c['eye']]+[(x+w+14*u,y) for x,y,w in c['eye']]+[(x,y+(30 if 'grin' in c else 18)*u) for x,y in c['lip']]
    x0,y0,x1,y1=[int(v*Z) for v in(min(a for a,_ in p),min(b for _,b in p),max(a for a,_ in p),max(b for _,b in p))];return max(0,x0),max(0,y0),min(W,x1),min(H,y1)
table=[];sheet=[]
for n,c in WHO.items():
    if n in P:im,a=cut(n,P[n]);Z=1
    else:im,a,Z=bust(n)
    H,W=im.shape[:2];x0,y0,x1,y1=box(c,Z,H,W);save=lambda f,al,name,q=88:Image.fromarray(np.dstack([f,(np.clip(al,0,1)*255).astype(np.uint8)])).save(f'{OUT}/cut_{name}.webp',quality=q,method=6)
    im[a<=0]=0;save(im,a,n);o,b,ey=moods(n,c,im,Z)
    e=np.minimum.reduce([np.minimum(np.arange(x1-x0),np.arange(x1-x0)[::-1])[None,:]*np.ones((y1-y0,1)),np.minimum(np.arange(y1-y0),np.arange(y1-y0)[::-1])[:,None]*np.ones((1,x1-x0))]);fe=np.clip(e/(8*Z),0,1)
    al=np.where(a[y0:y1,x0:x1]>.98,fe,0)
    for k,f in o.items():save(f[y0:y1,x0:x1],al,f'{n}_{k}',92)
    g=np.zeros((H,W),np.float32)
    for x,y,w,h in ey:cv2.ellipse(g,(int(x*Z),int(y*Z)),(int((w+2)*Z),int((h+3)*Z)),0,0,360,1,-1)
    g=cv2.GaussianBlur(g,(0,0),1.5*Z);save(b[y0:y1,x0:x1],g[y0:y1,x0:x1]*(al>0),f'{n}_shut',92)
    table.append(f"  '{n}': Rect.fromLTRB({x0/W:.4f}, {y0/H:.4f}, {x1/W:.4f}, {y1/H:.4f}),")
    row=[]
    for k in ('warm','focus','worry','surprise','joy','shut'):
        m=Image.fromarray(np.dstack([im,(a*255).astype(np.uint8)]));m.alpha_composite(Image.open(f'{OUT}/cut_{n}_{k}.webp').convert('RGBA'),(x0,y0))
        s=max(x1-x0,y1-y0)//2+20*Z;cx,cy=(x0+x1)//2,(y0+y1)//2;m=m.crop((cx-s,cy-s,cx+s,cy+s)).resize((260,260));q=Image.new('RGB',(260,260),(90,130,170));q.paste(m,(0,0),m);row.append(np.array(q))
    sheet.append(np.hstack(row))
for n in('slump','w_slump'):                                 # 表情を変えない立ち絵
    im,a=cut(n,P[n]);im[a<=0]=0;save(im,a,n)
# 人のいない町のコート。人の列を左右の景色でつなぎ、ピントを外す（3D が動かない端末の背景）
b=np.array(Image.open('assets/art/home.webp').convert('RGB')).astype(np.float32);t=((np.arange(b.shape[1])-128)/468).clip(0,1)[None,:,None]
b=np.where((t>0)&(t<1),b[:,108:128].mean(1,keepdims=True)*(1-t)+b[:,596:616].mean(1,keepdims=True)*t,b)
Image.fromarray(cv2.GaussianBlur(b,(0,0),6).clip(0,255).astype(np.uint8)).resize((378,672)).save(OUT+'/court.webp',quality=80)
print('\n'.join(table))
if len(sys.argv)>2:Image.fromarray(np.vstack(sheet)).save(sys.argv[2])
