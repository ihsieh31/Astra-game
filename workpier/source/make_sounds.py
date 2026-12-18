"""Original, periodic mono rail powertrain bed and stamped-receipt mechanism.
No recordings, plugin instruments, third-party samples or runtime synthesis.
"""
from pathlib import Path
import wave
import numpy as np
out=Path(__file__).resolve().parents[1]/'sound'
rate=22050
rng=np.random.default_rng(2085)
def time(seconds): return np.arange(round(seconds*rate))/rate
def air(t,l,h):
 f=np.fft.rfftfreq(len(t),1/rate)
 spectrum=rng.normal(size=f.size)+1j*rng.normal(size=f.size)
 mask=np.exp(-np.square((f-l)/(h-l)))
 spectrum*=mask*np.minimum(1,f/(l*.75))**2
 n=np.fft.irfft(spectrum,n=len(t))
 return n/max(1e-9,np.sqrt(np.mean(n*n)))
def write(name,x):
 x*=.81/max(np.absolute(x).max(),1.e-6)
 with wave.open(str(out/(name+'.wav')),'wb') as w:
  w.setparams((1,2,rate,0,'NONE','not compressed'))
  w.writeframes(np.round(x*32767).astype('<i2').tobytes())
t=time(2)
phase=2*np.pi*(70*t+.021*np.sin(2*np.pi*1.5*t))
tread=(.6+.4*np.cos(2*np.pi*(3.5*t+.09*np.sin(2*np.pi*t))))**4
x=(np.sin(phase)+.42*np.sin(2*phase+.5)+.18*np.sin(5*phase))* (.13+.035*tread)
x+=air(t,240,500)*.10 + (.035+.09*tread)*air(t,980,1330)
write('gearbed',x)
t=time(.57); stamp=np.zeros_like(t)
for onset,pitch,decay,amp in [(0,349,.045,.8),(.081,229,.036,.57),(.162,737,.088,.14)]:
 q=t-onset; win=(q>=0)*np.minimum(np.maximum(q/.0025,0),1)*np.exp(-np.maximum(q,0)/decay)
 stamp+=win*amp*(np.sin(2*np.pi*pitch*q)+.24*np.sin(2*np.pi*pitch*1.57*q)+.17*air(t,1340,2800))
write('waybill',stamp)
