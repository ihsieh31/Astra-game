from pathlib import Path
from PIL import Image,ImageDraw
import math
w,h=768,448
im=Image.new("RGB",(w,h),(220,202,164));d=ImageDraw.Draw(im)
for x in range(0,w,16): d.line((x,0,x,h),fill=(159,129,105) if x%96==0 else (198,177,148),width=2 if x%96==0 else 1)
for y in range(0,h,14): d.line((0,y,w,y),fill=(168,139,113) if y%70==0 else (200,178,151))
for k,col in [(0,(120,52,45)),(1,(60,82,73))]:
    pts=[]
    for x in range(w):
        a=2*math.pi*x/w
        y=220-72*math.sin(a*2+.21+k*.12)-23*math.sin(a*3+1.2)-12*math.cos(a*5)+k*11
        pts.append((x,y))
    d.line(pts,fill=col,width=4 if k==0 else 2)
im.save(Path(__file__).with_name("drum.png"),optimize=True)
