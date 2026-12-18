"""Tileable 0.72m cured marine concrete, packed linear material data.

RG: two height slopes; B: variation in the colour of exposed stone/cement;
A: shallow blowhole porosity. Periodic stamps represent 3–24mm graded
aggregate, some cut by the finishing plane. Requires only NumPy/Pillow.
"""
from pathlib import Path
import numpy as np
from PIL import Image

n = 256
rng = np.random.default_rng(73041)
height = rng.normal(0.0, 0.025, (n,n))
stone = rng.normal(0.47, 0.045, (n,n))
cavity = np.zeros((n,n))
for i in range(6000):
    hole = i >= 5400
    x, y = rng.uniform(0, n, 2)
    rx = rng.uniform(.70, 3.4) if hole else rng.uniform(.68,4.2)
    ry = rx * rng.uniform(.53,1.16)
    angle = rng.uniform(0., 2*np.pi)
    span = int(np.ceil(max(rx, ry)))+1
    u, v = np.meshgrid(np.arange(-span, span+1),np.arange(-span, span+1))
    ix, iy = (int(x)+u)%n, (int(y)+v)%n
    u = u-x%1; v = v-y%1
    X=(u*np.cos(angle)+v*np.sin(angle))/rx
    Y=(v*np.cos(angle)-u*np.sin(angle))/ry
    d=(np.abs(X)**2.25+np.abs(Y)**2.25)**(1./2.25)
    rim=np.clip((1.-d)*3.,0,1)
    if hole:
        depth=rng.uniform(.19,.76)
        height[iy,ix] -= depth*rim
        cavity[iy,ix] = np.maximum(cavity[iy,ix],rim*depth)
    else:
        shade=rng.choice([.28,.37,.52,.64,.78])
        stone[iy,ix]+=rim*(shade-stone[iy,ix])
        height[iy,ix]+=rng.uniform(.07,.26)*rim
sx=(np.roll(height,-1,1)-np.roll(height,1,1))*.5
sy=(np.roll(height,-1,0)-np.roll(height,1,0))*.5
out=np.stack([.5+1.35*sx,.5+1.35*sy,stone,.12+.86*cavity],axis=-1)
Image.fromarray(np.uint8(255*np.clip(out,0,1)+.5)).save(Path(__file__).with_name("aggregate.png"),optimize=True)
