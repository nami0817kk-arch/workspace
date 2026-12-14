"""オランダの陸のうち、海面(NAP)より低い割合と地点の高さを、政府の標高 AHN(CC0)で測る。
標高は 200m 格子で取る:
  curl "https://service.pdok.nl/rws/ahn/wcs/v1_0?SERVICE=WCS&VERSION=2.0.1&REQUEST=GetCoverage&COVERAGEID=dtm_05m&SUBSET=x(10000,280000)&SUBSET=y(305000,620000)&SCALESIZE=x(1350),y(1575)&FORMAT=image/tiff" -o ahn.tif
使い方: python episodes/oranda/sim/measure.py ahn.tif 地図.png
worldmap の Terrain Tiles では 41.5% と出て公式の 26% と合わない。地図の青は必ず AHN から作る。"""
import sys,numpy as np,cv2
from PIL import Image
e=cv2.imdecode(np.fromfile(sys.argv[1],np.uint8),cv2.IMREAD_UNCHANGED).astype(float)
ok=(np.abs(e)<1000); A=0.04; n=ok.sum()*A
print(e.shape,'land km2',round(n))
for t in (1,0,-1,-2,-4,-5,-6):
    a=(ok&(e<t)).sum()*A; print(t,round(a),'km2',round(a/n*100,1),'% of measured land', round(a/41543*100,1),'% of total')
def rd(la,lo):
    p=.36*(la*1.0-52.1551744)*1; p=0.36*(la-52.1551744); l=0.36*(lo-5.38720621)
    x=155000+190094.945*l-11832.228*p*l-114.221*p*p*l-32.391*l**3-.705*p-2.340*p**3*l
    y=463000+309056.544*p+3638.893*l*l+73.077*p*p-157.984*p*l*l+59.788*p**3
    return x,y
for nm,la,lo in [('Schiphol',52.31,4.76),('Haarlemmermeer south',52.26,4.66),('Zuidplas',51.985,4.63),('Beemster',52.55,4.92),('Lelystad field',52.45,5.45),('Krimpenerwaard peat',51.97,4.78),('Zegveld peat',52.135,4.84),('Groningen',53.22,6.56),('Noordoostpolder',52.72,5.75),('Schokland',52.638,5.775),('Utrecht',52.09,5.12),('Amsterdam Dam',52.373,4.893),('Alblasserwaard',51.87,4.85)]:
    x,y=rd(la,lo); c=int((x-10000)/200); r=int((620000-y)/200)
    w=e[r-3:r+4,c-3:c+4]; w=w[np.abs(w)<1000]; print(nm,'median',round(float(np.median(w)),2) if len(w) else None)
im=np.zeros(e.shape+(3,),np.uint8)+np.array([40,60,90],np.uint8)
im[ok]=(120,150,90); im[ok&(e<0)]=(60,130,220); im[ok&(e<-3)]=(20,60,170)
Image.fromarray(im).resize((675,788)).save(sys.argv[2])
