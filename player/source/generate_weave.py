"""Regenerate original, seamless waxed-cloth swatches. Python 3 + NumPy + Pillow."""
import numpy as np
from PIL import Image
from pathlib import Path
rng=np.random.default_rng(402)
size=256
v,u=np.mgrid[0:size,0:size]
tau=np.pi*2
# Periodic coefficients keep all tile boundaries continuous.
weft=np.sin(tau*(v/8 + .035*np.sin(tau*u/64)))
warp=np.sin(tau*(u/6.4+.025*np.sin(tau*v/128)))
twill=np.sin(tau*((u+v)/16))
g=np.zeros((size,size))
for _ in range(24):
 k,l=rng.integers(-7,8,2);g+=rng.uniform(.2,1)*np.sin(tau*(k*u+l*v)/size+rng.uniform(0,tau))
g/=np.max(np.abs(g))
height=.27*weft+.16*warp+.11*twill+.15*g+.05*rng.normal(size=(size,size))
dx=(np.roll(height,-1,1)-np.roll(height,1,1))*.5
dy=(np.roll(height,-1,0)-np.roll(height,1,0))*.5
norm=np.stack([-dx,-dy,np.ones_like(dx)],axis=2)
norm/=np.linalg.norm(norm,axis=2,keepdims=True)
dst=Path(__file__).resolve().parent.parent/'textiles'
Image.fromarray(((norm*.5+.5)*255).astype('uint8')).save(dst/'wax-weave-normal.png',optimize=True)
# Dynamic range restrained; cotton should not resemble coarse burlap at whole-body distance.
a=np.clip(228+9*g+4*twill+3*weft,0,255).astype('uint8')
Image.fromarray(a).save(dst/'wax-weave-value.png',optimize=True)
