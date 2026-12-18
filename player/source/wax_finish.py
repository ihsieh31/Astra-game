"""Generate a seamless wax saturation field for the courier's treated cotton. No runtime synthesis."""
from pathlib import Path
import numpy as np
from PIL import Image
n=256
y,x=np.mgrid[:n,:n]/n
t=2*np.pi
rng=np.random.default_rng(1771)
def band(lo,hi,count):
    out=np.zeros((n,n))
    for _ in range(count):
        k=int(rng.integers(lo,hi)); l=int(rng.integers(-hi,hi+1))
        out+=rng.uniform(.25,1)*np.sin(t*(x*k+y*l)+rng.uniform(-np.pi,np.pi))
    return out/np.max(np.abs(out))
pools=band(1,4,16)
drag=band(4,15,27)
threads=np.cos(t*(37*x+61*y)+.24*np.sin(t*3*x))
# Rubbed/folded fibres scatter light more than heavily rubbed-in wax.
value=np.clip(174-28*pools-15*drag+7*threads,120,221)
p=Path(__file__).resolve().parents[1]/"textiles/wax-saturation.png"
Image.fromarray(np.uint8(np.rint(value))).save(p,optimize=True)
