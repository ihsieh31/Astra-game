"""Generate the original mono heel/sole field-foley bank, offline and reproducible.

Dry body + delayed forefoot + material response. No samples, third party audio,
voice, music or external packages. Execute: python3 foley/source/forge.py
"""
import math, random, struct, wave
from pathlib import Path

SR = 24000
TAU = math.tau
OUT = Path(__file__).resolve().parents[1] / "clips"
#             heel Hz, gravel friction, wood/paver mode pair, decay, wetness
SCENES = {"asphalt": (87, .80, (187, 358), .018, .87),
          "paving": (114, .43, (332, 692), .027, .43),
          "timber": (94, .22, (138, 269), .054, .22),
          "concrete": (104, .62, (242, 417), .033, .13)}

def render(kind, variant, land):
    scene_no = list(SCENES).index(kind)
    r = random.Random(38422 + scene_no*910 + variant*61 + land*33)
    heel, grit, modes, decay, wet = SCENES[kind]
    heel *= r.uniform(.93, 1.08)
    heel *= .82 if land else 1
    heel_decay = r.uniform(.022, .034) * (1.45 if land else 1)
    pitch_glide = r.uniform(45, 68)
    toe = r.uniform(.036,.064) * (.65 if land else 1)
    dur = .34 if land else .27
    modes = [f*r.uniform(.95,1.05) for f in modes]
    # Grain events below are micro droplets or debris, with different resonances
    # and arrival times, never an identical white-noise wash on every surface.
    droplets = []
    for _ in range(round(wet*(23 if land else 14))):
        droplets.append((r.uniform(.012,.115),r.uniform(820,2900),r.uniform(.003,.014), r.uniform(.012,.039)*wet))
    low=mid=high=0.
    samples=[]
    for i in range(int(dur*SR)):
        t=i/SR
        n=r.uniform(-1,1)
        low += .035*(n-low)
        mid += .19*(n-mid)
        high += .55*(n-high)
        attack=1-math.exp(-t*1100)
        body=.55*attack*math.exp(-t/heel_decay)*math.sin(TAU*(heel*t + pitch_glide*.012*(1-math.exp(-t/.012))))
        grit_band = mid-low
        body += (1.8*grit_band+.47*low)*attack*math.exp(-t/.035) * (.65+.35*grit)
        dt=t-toe
        if dt>=0:
            toe_env=(1-math.exp(-dt/.003))*math.exp(-dt/(.03 if land else .021))
            body+=toe_env*(.16*math.sin(TAU*heel*.78*dt)+.67*grit_band)
        # Surface coloration, first 100 ms. Timber has a hollow double knock.
        strength=(.205 if kind=="timber" else .056)
        body+=strength*attack*sum((1 if j==0 else .55)*math.sin(TAU*f*t)*math.exp(-t/(decay*(1-.25*j))) for j,f in enumerate(modes))
        if kind=="timber" and dt>=0:
            body+=.122*(1-math.exp(-dt*900))*math.exp(-dt/.038)*math.sin(TAU*modes[0]*1.16*dt)
        body+=(high-mid)*(.81*wet +.17)*attack*math.exp(-t/(.028+.016*wet))
        for start,freq,fall,vol in droplets:
            age=t-start
            if 0<=age<5*fall:
                body+=vol*(1-math.exp(-age*1800))*math.exp(-age/fall)*math.sin(TAU*freq*age*(1+1.2*age))
        body*=min(1,(dur-t)/.025)
        samples.append(math.tanh(1.36*body))
    peak=max(map(abs,samples))
    gain=(.89 if land else .74)/peak*r.uniform(.93,1)
    raw=struct.pack("<"+"h"*len(samples),*(int(x*gain*32767) for x in samples))
    path=OUT/("%s_%s_%d.wav"%(kind,"land" if land else "step",variant))
    with wave.open(str(path),"wb") as out:
        out.setparams((1,2,SR,0,"NONE","not compressed"));out.writeframes(raw)

if __name__=="__main__":
    OUT.mkdir(exist_ok=True)
    for surface in SCENES:
        for variant in range(3): render(surface,variant,False)
        for variant in range(2): render(surface,variant,True)
    print("20 original 24 kHz mono foot-contact variations")
