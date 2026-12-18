"""A fictional paper limnograph trace. Numbers are scene dressing, not live data."""
from pathlib import Path
import math
from PIL import Image,ImageDraw,ImageFont
import numpy as np
W,H=960,465
rng=np.random.default_rng(1907)
arr=np.zeros((H,W,3))+np.array([230,220,186])+rng.normal(0,1.4,(H,W,1))
im=Image.fromarray(np.uint8(np.clip(arr,0,255))); d=ImageDraw.Draw(im)
base=Path('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc')
def txt(x,y,s,sz,col=(40,58,50)):
    d.text((x,y),s,font=ImageFont.truetype(str(base),sz,index=3),fill=col)
txt(29,15,'自記潮汐曲線',38);txt(619,25,'W.G.  /  REGISTER 07',22);d.line((29,81,927,81),fill=(41,66,60),width=4)
txt(28,91,'基準  +0.00 m       WEST BREAKWATER',18);txt(649,91,'12  /  XII      •      24 H',18)
for i in range(73):
    x=85+i*11.28; d.line((x,142,x,373),fill=(163,150,123) if i%3==0 else (202,190,161))
for j in range(24):
    y=142+j*10;d.line((85,y,897,y),fill=(164,152,127) if j%5==0 else (208,196,171))
for i in range(9): txt(70+i*101.5,378,'%02d'%(i*3),17)
for v,y in [('+2',139),('+1',192),('0',246),('−1',298),('−2',350)]:txt(32,y,v,18)
for k,c in [(0,(153,67,40)),(1,(58,87,86))]:
    pts=[]
    for x in range(86,897):
        t=(x-85)/812
        y=259-68*math.sin(t*math.tau*1.85+.3+k*.14)-18*math.sin(t*math.tau*3.7+1.4)-4*math.sin(t*math.tau*10+k)+k*7
        pts.append((x,y))
    d.line(pts,fill=c,width=4 if k==0 else 2)
txt(29,421,'零點校驗   04:00',17);txt(645,421,'PEN  A    /    PEN  B',16)
im.save(Path(__file__).with_name("paper.png"),optimize=True)
