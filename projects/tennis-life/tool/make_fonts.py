"""Windows 同梱の Noto Sans JP（OFL）から、本文・太字・数字用（横に細くした数字）を切り出す。

画面の文を変えたら: PYTHONUTF8=1 python tool/make_fonts.py
"""
import glob,os
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.subset import Subsetter,Options
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
src='C:/Windows/Fonts/NotoSansJP-VF.ttf'
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
text=''.join(line.split('//')[0] for f in glob.glob(root+'/lib/**/*.dart',recursive=True) for line in open(f,encoding='utf8'))
text+=''.join(map(chr,range(32,127)))
def make(w,chars,family,out,squeeze=None):
    f=instantiateVariableFont(TTFont(src),{'wght':w})
    o=Options();o.layout_features=['kern','palt'] if not squeeze else [];o.name_IDs=[0,1,2,3,4,5,6,13,14];o.notdef_outline=True
    s=Subsetter(o);s.populate(text=chars);s.subset(f)
    if squeeze:
        gs=f.getGlyphSet();new={}
        for n in f.getGlyphOrder():
            p=TTGlyphPen(None);gs[n].draw(TransformPen(p,(squeeze,0,0,1,0,0)));new[n]=p.glyph()
        for n,g in new.items():
            f['glyf'][n]=g;a,_=f['hmtx'][n];g.recalcBounds(f['glyf']);f['hmtx'][n]=(round(a*squeeze),getattr(g,'xMin',0))
        for t in('GPOS','GSUB','vhea','vmtx','VORG'):
            if t in f:del f[t]
    for i in(1,16):f['name'].setName(family,i,3,1,0x409)
    f['name'].setName(family,4,3,1,0x409);f['name'].setName(family.replace(' ',''),6,3,1,0x409)
    f.save(out);print(out,os.path.getsize(out))
text+='性散条滑' # 前の版の記録に残る文の字
d=root+'/assets/fonts/';os.makedirs(d,exist_ok=True)
make(400,text,'Tennis Text Regular',d+'TennisText-Regular.ttf')
make(700,text,'Tennis Text Bold',d+'TennisText-Bold.ttf')
make(600,"0123456789$,+-.→/% ",'Tennis Number',d+'TennisNumber.ttf',.74)
