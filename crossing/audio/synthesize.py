"""Deterministic original low-speed machinery loop and struck bronze cue."""
from math import sin, cos, exp, tau
from pathlib import Path
import wave, struct
p=Path(__file__).parent
rate=22050
def write(name,seconds,synth,loop=False):
    dest=p/(name+'.wav')
    samples=b''.join(struct.pack('<h',round(32767*max(-.95,min(.95,synth(i/rate))))) for i in range(round(rate*seconds)))
    with wave.open(str(dest),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(rate);w.writeframes(samples)
write('motor',2.,lambda t:(.073*sin(tau*58*t)+.033*sin(tau*116*t)+.021*sin(tau*174*t)+.013*sin(tau*261*t))*(.73+.23*cos(tau*3*t))+.012*sin(tau*(193*t+.2*sin(tau*5*t))))
write('bronze',1.05,lambda t:((1-exp(-t*260))*exp(-t*5.8))*(.28*sin(tau*658*t)+.093*sin(tau*1506*t)+.028*sin(tau*2421*t))*min(1,max(0,(1.05-t)*50)))
