"""Gemini で描いた 2x2 の絵から、場所（b_名前）・緑の背景の人（p_名前）・12歳の主人公の服（kit_p_kid_場所）を作る。

python illust.py 元の絵のフォルダ 出力フォルダ   … 人は、髪の上の余白を切って頭の高さをそろえる
"""
import sys,os,numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as nd
SRC,OUT=sys.argv[1:3];os.makedirs(OUT,exist_ok=True)
PLACES=dict(town=(5,0),club=(5,1),school=(5,2),academy=(5,3),kitchen=(6,0),locker=(6,1),clinic=(6,2),bakery=(6,3),airport=(9,0),atelier=(9,1),field_clay=(9,3),
  room=(15,0),flat=(15,1),sea=(15,2),hill=(15,3),south=(16,0),winter=(16,1),studio=(16,2),shelf=(16,3),old=(17,0),hers=(17,1),garage=(17,2),hall=(17,3))
PEOPLE=dict(gust=(3,0),mother=(3,1),noa_kid=(3,2),aki_kid=(3,3),trainer=(4,0),aki=(4,1),claire=(4,2),frida=(4,3),dante=(7,1),kosaka=(10,0),viktor=(10,1),chihiro=(10,2),sasha=(10,3),kid=(8,0),
  foe_power=(12,0),foe_grinder=(12,1),foe_net=(12,2),foe_allRound=(12,3),trainer2=(13,0),elder=(13,1),foe_cap=(13,2),foe_grin=(13,3),
  me=(14,0),me1=(14,1),me2=(14,2),me3=(14,3),ten=(18,0),ten1=(18,1),ten2=(18,2),ten3=(18,3),camera=(20,0),son=(20,1),son1=(20,2),son2=(20,3))    # 普段着（me）とテニスウェア（ten）の主人公。右を向く
def cell(n,i):
    m=Image.open(f'{SRC}/gem{n}.jpg').convert('RGB');w,h=m.width//2,m.height//2;x,y=i%2*w,i//2*h
    m=m.crop((x+7,y+7,x+w-7,y+h-7))
    return m.resize((m.width*2,m.height*2),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.6,70,2))
def cut(m,lo=10):                              # lo … 緑の服を抜かない境目
    a=np.asarray(m).astype(float);r,g,b=a[...,0],a[...,1],a[...,2];o=np.maximum(r,b)
    al=np.clip(1-(g-o-lo)/(76-lo),0,1);n,_=nd.label(al>.5);big=np.bincount(n.ravel())[1:].argmax()+1
    al*=nd.binary_dilation(n==big,iterations=3)          # 離れた緑のむらを捨てる
    return np.dstack([r,np.minimum(g,o),b,al*255]).astype('uint8')
def save(a,name):(a if isinstance(a,Image.Image) else Image.fromarray(a)).save(f'{OUT}/{name}.webp',quality=84,method=6,alpha_quality=88)
def kit(a,name):
    r,g,b,al=[a[...,i].astype(float) for i in range(4)];hi=np.maximum(np.maximum(r,g),b);lo=np.minimum(np.minimum(r,g),b);h,w=al.shape
    white=(al>200)&(hi>105)&((hi-lo)/np.maximum(hi,1)<.13);white[:int(h*.30)]=0
    n,k=nd.label(nd.binary_opening(white,iterations=1));shirt=np.zeros((h,w),bool);shorts=shirt.copy()
    for i in range(1,k+1):
        z=n==i
        if z.sum()<250:continue
        (shorts if nd.center_of_mass(z)[0]>h*.74 else shirt)[z]=1
    red=(al>120)&(r>90)&(r>g*1.9)&(r>b*1.9)
    for part,z in dict(shirt=shirt,shorts=shorts,frame=red).items():
        z=nd.binary_closing(z,iterations=3);s=nd.gaussian_filter(nd.binary_dilation(z,iterations=1).astype(float),1.0)
        c=a[...,:3].copy()
        if part=='frame':v=np.clip(hi/hi[z].mean()*215,0,255);c=np.dstack([v]*3)
        save(np.dstack([c,s*al]).astype('uint8'),f'kit_{name}_{part}')
one=lambda n:Image.open(f'{SRC}/one_{n}.jpg').convert('RGB')
for n in ['tour_hard','tour_clay','tour_grass','indoor','city_hard','city_clay','map']:save(one(n),'b_'+n)
def mix(top,low,at,name):                      # 構図が同じ2枚を、壁の高さでつなぐ
    a,b=[np.asarray(one(n)).astype(float) for n in (top,low)];h=len(a);t=np.clip((np.arange(h)/h-at)/.012,0,1)[:,None,None]
    save(Image.fromarray((a*(1-t)+b*t).astype('uint8')),name)
mix('city_hard','tour_grass',.505,'b_city_grass')
save(one('kid_wall'),'kid_wall')
for n,p in PLACES.items():save(cell(*p),'b_'+n)
for n,p in PEOPLE.items():
    a=cut(cell(*p),44 if n=='me2' else 10);top=np.where((a[...,3]>128).sum(1)>4)[0][0];a=a[max(0,top-12):]
    save(a,'p_'+n);print(n,a.shape)
    if n=='kid':kit(a,'p_kid')
# 棚に並ぶ品（i_名前）。背景は赤紫。品のまわりだけに切りつめる
for i,n in enumerate(['ball','cup','plate','gift']):
    a=np.asarray(cell(19,i)).astype(float);r,g,b=a[...,0],a[...,1],a[...,2];o=np.minimum(r,b)
    al=np.clip(1-(o-g-40)/90,0,1);k,_=nd.label(al>.5);al*=nd.binary_dilation(k==np.bincount(k.ravel())[1:].argmax()+1,iterations=3)
    ys,xs=np.where(al>.5);m=Image.fromarray(np.dstack([np.minimum(r,g+60),g,np.minimum(b,g+60),al*255]).astype('uint8')).crop((xs.min()-4,ys.min()-4,xs.max()+5,ys.max()+5))
    m.thumbnail((260,260),Image.LANCZOS);save(m,'i_'+n)
# 予定の画面の土地（cal_*・横長）とオフの札（off_*）。場所の絵から切り出す。値は（元, 縦の中心）
def band(m,w,h,cy):
    r=min(m.width/w,m.height/h);cw,ch=int(w*r),int(h*r);y=int(min(max(m.height*cy-ch/2,0),m.height-ch));x=(m.width-cw)//2
    return m.crop((x,y,x+cw,y+ch)).resize((w,h),Image.LANCZOS)
src=lambda v:cell(21,v) if isinstance(v,int) else Image.open(os.path.join(os.path.dirname(__file__),f'../../assets/art/b_{v}.webp'))
for n,(v,cy) in dict(home=('town',.4),indoor=('indoor',.45),city_hard=('city_hard',.45),city_clay=('city_clay',.45),city_grass=('city_grass',.45),tour_hard=('tour_hard',.45),tour_clay=('tour_clay',.45),tour_grass=('tour_grass',.45),
        field_clay=('field_clay',.45),field_hard=('academy',.45),field_grass=(3,.45),altitude=(0,.4),heat=(1,.42),wind=(2,.45)).items():
    save(band(src(v).convert('RGB'),1000,600,cy),'cal_'+n)
for n,(v,cy) in dict(rest=('room',.5),trip=('south',.45),back=('town',.42),clay=('city_clay',.5),grass=('city_grass',.5),camp=('winter',.5),hobby=('atelier',.5)).items():
    save(band(src(v).convert('RGB'),260,300,cy),'off_'+n)
