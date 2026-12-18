"""Original Night Tide instrument recordings. Run with Python and NumPy from any cwd."""
from pathlib import Path
import wave
import numpy as np
OUT=Path(__file__).parent
RATE=24000
rng=np.random.default_rng(1948)
def mk(seconds):
 return np.zeros(round(RATE*seconds))
def add(out,at,voice,gain=1.):
 n=round(at*RATE); k=min(len(out)-n,len(voice))
 if k>0:out[n:n+k]+=gain*voice[:k]
def reson(f,life,length,inharm=(1,2.68,4.39),metal=(.8,.21,.13)):
 t=np.arange(round(RATE*length))/RATE
 y=np.zeros_like(t)
 for i,(multiple,amp) in enumerate(zip(inharm,metal)):
  y+=amp*np.sin(2*np.pi*f*multiple*t)*np.exp(-t*(1+i*.45)/life)
 return y*(1-np.exp(-t*335)) * np.minimum(1,(length-t)*18)
def rub(length,life):
 t=np.arange(round(RATE*length))/RATE
 a=rng.normal(0,1,t.shape)
 a=np.convolve(a,np.array([.25,.5,.25]),mode='same')
 return a*np.exp(-t/life)*np.minimum(1,t*1100)
def write(name,out):
 for delay,amp in ((.041,.10),(.077,.055),(.139,.027)):
  shift=round(RATE*delay);out[shift:]+=out[:-shift].copy()*amp
 out*=np.minimum(1,np.arange(len(out))[::-1]/(RATE*.04))
 peak=max(abs(out));out=out/peak*.79 if peak else out
 with wave.open(str(OUT/(name+'.wav')),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes(np.array(out*32767,dtype='<i2').tobytes())
p=mk(.76)
add(p,.025,rub(.13,.019),.70);add(p,.11,reson(208,.1,.45,(1,2.05,4.5),(.6,.23,.08)),.71);add(p,.137,rub(.15,.015),.42);add(p,.31,reson(642,.085,.40),.12)
write('stamp',p)
p=mk(2.1)
for at,f,dec,g in [(.02,247,.26,.62),(.22,741,.22,.11),(.71,185,.43,.86),(1.01,369,.21,.18)]:
 add(p,at,reson(f,dec,.93,(1,1.502,3.08),(.64,.29,.08)),g)
write('tide',p)
p=mk(2.4)
for at,f,g in [(.01,554,.73),(.16,830,.38),(.37,622,.5),(.69,466,.40)]:
 add(p,at,reson(f,.36,1.62),g)
write('wind',p)
p=mk(5.6)
for at,f,g in [(.03,247,.49),(.72,185,.59),(1.23,554,.46),(1.37,830,.25),(1.56,622,.39)]:
 add(p,at,reson(f,.40,1.78),g)
# Human-operated foghorn reply: two unequal, breathing pitches with soft onset.
for at,secs,f,g in [(2.26,1.04,92.50,.49),(3.54,1.62,123.47,.51)]:
 t=np.arange(round(RATE*secs))/RATE;phase=2*np.pi*f*(t+.00032*np.sin(2*np.pi*3.2*t))
 env=(1-np.exp(-t/.16))*np.minimum(1,(secs-t)/(.22+.05*secs))**1.5
 horn=.53*np.sin(phase)+.26*np.sin(2*phase+.1)+.14*np.sin(3*phase)+.078*np.sin(5*phase+.38)
 add(p,at,env*horn,g)
write('reply',p)
