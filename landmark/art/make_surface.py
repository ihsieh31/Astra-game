"""Deterministic, tileable millimetre aggregate, board grain and metre-scale wash."""
from pathlib import Path
import numpy as np
from PIL import Image
N=512
rng=np.random.default_rng(1907)
def band(w,h):
    field=rng.random((h,w))
    def curve(v): return v*v*(3-2*v)
    x=np.arange(N)*w/N;y=np.arange(N)*h/N
    xi=x.astype(int);yi=y.astype(int)
    a=curve(x-xi)[None,:];b=curve(y-yi)[:,None]
    corners=[field[(yi[:,None]+dy)%h,(xi[None,:]+dx)%w] for dy,dx in [(0,0),(0,1),(1,0),(1,1)]]
    return (1-a)*(1-b)*corners[0]+a*(1-b)*corners[1]+(1-a)*b*corners[2]+a*b*corners[3]
fine=.48*band(512,512)+.27*band(150,150)+.25*band(62,62)
grain=.49*band(9,163)+.29*band(19,78)+.22*band(130,280)
wash=.42*band(7,4)+.34*band(25,9)+.18*band(50,19)+.06*band(96,82)
Image.fromarray((np.stack([fine,grain,wash],axis=-1)*255+.5).astype('uint8')).save(Path(__file__).with_name("surface.png"),optimize=True)
