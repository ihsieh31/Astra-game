#!/usr/bin/env python3
"""Compose original monaural harbor sources. No recordings or sample packs."""
from pathlib import Path
import wave
import numpy as np
R = 24000
OUT = Path(__file__).resolve().parents[1] / "audio"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(10707)
def timeline(seconds): return np.arange(round(seconds*R))/R
def shaped(t, lo, hi):
    f=np.fft.rfftfreq(len(t), 1/R)
    s=rng.normal(size=len(f))+1j*rng.normal(size=len(f))
    s *= (f/np.hypot(lo,f))**2/(1+(f/hi)**4)
    x=np.fft.irfft(s,n=len(t)); return x/(np.std(x)+1e-10)
def add(x, sec, y):
    i=round(sec*R); n=min(len(x)-i,len(y)); x[i:i+n]+=y[:n]
def ring(t, f, decay):
    return np.sin(2*np.pi*f*t)*np.exp(-decay*t)*(1-np.exp(-1250*t))
def save(label, t, x, peak):
    x *= np.minimum(1,t/.004)*np.minimum(1,(t[-1]-t)/.015)
    x *= peak/np.max(abs(x))
    with wave.open(str(OUT/(label+".wav")),"wb") as w:
        w.setparams((1,2,R,0,"NONE","")); w.writeframes(np.rint(x*32767).astype("<i2").tobytes())
for j in range(3):
    t=timeline(2.14+j*.18)
    # A soft slap against timber, a rush into a gap, then scattered drops
    # ticking against the wet back of the piling while the wash drains.
    x=np.zeros_like(t)
    for sec, lo,hi,p,d,a in [(0,75,440,3.8,4,.68),(.17,230,1450,5,3.6,.56),(.48,540,2800,5.5,3.7,.18)]:
        u=t[t>=sec]-sec; noise=shaped(u,lo,hi)
        env=(1-np.exp(-p*u))**2*np.exp(-d*u)
        add(x,sec,noise*env*a)
    for k in range(13):
        u=timeline(.1); f=rng.uniform(360,1320)
        add(x,rng.uniform(.32,1.85),.035*ring(u,f,rng.uniform(55,137)))
    save("wash_%d"%j,t,x,.47)
for j in range(3):
    t=timeline(.47); x=np.zeros_like(t)
    # Escapement: asymmetric double tooth contact plus felt-damped after-ring.
    for i,(sec,a) in enumerate([(0,.7),(.055+j*.01,.49),(.213,.13)]):
        u=timeline(.18)
        v=sum(c*ring(u,f*(.98+j*.02),d) for c,f,d in [(1,840,64),(.55,1330,115),(.24,2410,155)])
        add(x,sec,a*(v+.8*shaped(u,550,2800)*(1-np.exp(-1300*u))*np.exp(-180*u)))
    save("escapement_%d"%j,t,x,.39)
t=timeline(1.18); x=np.zeros_like(t)
for sec in np.sort(rng.uniform(.008,.91,240)):
    u=timeline(.057); freq=rng.uniform(600,2700)*(1+.18*sec)
    add(x,sec,.18*np.sin(2*np.pi*freq*(u+.5*u*u))*np.exp(-u*rng.uniform(68,150))*(1-np.exp(-950*u)))
x+=.105*shaped(t,590,3340)
env=(1-np.exp(-t*11)) * np.clip((1.01-t)/.22,0,1)
x*=env
for sec in [1.015,1.104]: add(x,sec,.28*ring(timeline(.07),1170,86))
save("tea_ribbon",t,x,.58)
t=timeline(.40)
x=ring(t,1290,26)*.66+ring(t,2840,30)*.48+ring(t,3570,63)*.26
x+=.40*shaped(t,260,2700)*np.exp(-t*160)*(1-np.exp(-1000*t))
save("cup_foot",t,x,.43)
