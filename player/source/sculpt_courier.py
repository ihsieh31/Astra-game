#!/usr/bin/env python3
"""Author the duty courier in metres, +Y up, -Z forward (Godot/glTF).
No scanned points, third-party models, inference, or runtimes in-game. Face
landmarks, tissue lobes, pinnae, eyelids and pigmentation are an original design.
Regenerate with Python, NumPy and SciPy. The resulting single mesh has vertex
colour, smooth custom normals and an embedded finish response lookup.
"""
import json, math, struct, zlib
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from math import sin, cos, pi, exp, sqrt
out=Path(__file__).resolve().parents[1]/'sculpt'/'courier_head.glb'
out.parent.mkdir(parents=True,exist_ok=True)
from functools import lru_cache
TAU=2*pi
def g(x,y,a,b,s,t): return exp(-((x-a)/s)**2-((y-b)/t)**2)
def sat(x): return min(1,max(0,x))
def ss(a,b,x):
    t=sat((x-a)/(b-a));return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t)+b*t
def ink(rgb): return np.array(rgb,dtype=float)/255
skin=ink([176,132,105]); hair=ink([47,40,37]); lip=ink([150,95,86]); brow=ink([76,57,49])
legacy_profile=PchipInterpolator([.064,.072,.082,.096,.114,.133,.152,.173,.191,.21,.235,.253,.27,.28,.285],
# width, anterior reach, occipital reach; chin-forward jaw then undercut behind.
[[.002,.052,-.048],[.037,.071,-.034],[.059,.081,.006],[.071,.084,.039],[.08,.084,.061],[.085,.084,.074],[.089,.082,.085],[.087,.080,.092],[.086,.086,.095],[.089,.087,.094],[.086,.081,.091],[.076,.070,.080],[.057,.05,.063],[.031,.026,.037],[.001,.001,.001]],axis=0)
profile=PchipInterpolator([.064,.072,.082,.096,.114,.133,.152,.173,.191,.21,.235,.253,.27,.28,.285],
[[.012,.057,-.046],[.044,.072,-.030],[.062,.080,.012],[.075,.083,.043],[.0805,.082,.065],
 [.083,.081,.076],[.089,.080,.086],[.086,.079,.092],[.086,.086,.095],[.089,.087,.094],
 [.086,.081,.091],[.076,.070,.080],[.057,.05,.063],[.031,.026,.037],[.001,.001,.001]],axis=0)
def slant(x,y,cx,cy,w,h,a):
    dx=x-cx;dy=y-cy
    return exp(-((dx*cos(a)+dy*sin(a))/w)**2-((dy*cos(a)-dx*sin(a))/h)**2)
def mouth_seam(x):
    a=abs(x)
    return .1075+.00180*(min(a,.026)/.026)**2-.00062*exp(-((a-.009)/.0048)**2)

def field(x,y,legacy=False):
    a=abs(x)
    # Supraorbital plane and temporal hollow; the inferior rim sweeps up
    # toward the temple. The oval cheek fat pad turns into a firmer arch,
    # then gives way to buccinator hollow and mandibular angle below.
    side=1 if x>0 else -1
    asym=.0014*side*ss(.011,.042,a)
    h=.0048*slant(a,y,.033,.182+asym,.025,.009,.09)-.0044*g(a,y,.034,.165+asym,.025,.013)
    h-=.0031*slant(a,y,.070,.177,.016,.016,.17)
    h+=.0069*slant(a,y,.055,.150+asym,.029,.013,.22)
    h+=.0030*slant(a,y,.041,.143+asym,.021,.015,-.34)
    h-=.00265*slant(a,y,.061,.122+asym,.028,.018,.40)
    h+=.00375*slant(a,y,.061,.103+asym,.023,.013,.30)
    h+=.00043*slant(x,y,-.049,.143,.0043,.00165,-.48)  # old, shallow sun mark
    # The nasal bridge flows into broad sidewalls, turns at each wing, and
    # tucks under the bounded nostril, instead of floating a dark stencil.
    h+=.0084*g(x,y,0,.164,.010,.028)+.0098*g(x,y,0,.148,.0138,.024)
    h+=.0129*g(x,y,0,.136,.0144,.0107)+.0088*g(a,y,.0144,.1325,.0082,.0062)
    h-=.0043*g(a,y,.0109,.1286,.0036,.00265)
    h-=.0019*g(a,y,.0214,.1321,.0052,.0073)
    # Orbicularis oris, twin philtral ridges and blended vermilion rolls. Move
    # the actual skin instead of layering a flat, pigmented strip across it.
    edge=mouth_seam(x)
    h+=.0042*g(x,y,0,.113,.033,.017)+.0022*g(a,y,.0049,.1205,.0027,.0068)
    h-=.0015*g(x,y,0,.120,.0025,.0055)
    h+=.0024*g(a,y,.009,edge+.0026,.010,.00215)
    h+=.0030*g(x,y,0,edge-.0025,.022,.0025)
    h-=.00195*g(x,y,0,edge,.0225,.00090)+.0010*g(a,y,.025,edge+.0003,.0036,.0025)
    h-=.0010*g(x,y,0,.0981,.019,.0029)
    h+=.0067*g(x,y,0,.087,.030,.0092)+.0012*g(a,y,.012,.087,.010,.008)
    h-=.00068*g(x,y,0,.086,.005,.006)
    if legacy:
        h=.0068*g(a,y,.032,.182,.026,.009)-.009*g(a,y,.033,.166,.021,.009)
        h+=.0057*g(a,y,.047,.150,.027,.014)+.0047*g(a,y,.065,.151,.018,.017)
        h-=.0044*g(a,y,.057,.124,.020,.019)
        h+=.009*g(x,y,0,.163,.011,.029)+.0105*g(x,y,0,.147,.0145,.023)
        h+=.0125*g(x,y,0,.136,.015,.010)+.0075*g(a,y,.0145,.133,.0083,.0065)
        h-=.0049*g(a,y,.0098,.1287,.0028,.0026)
        h+=.005*g(x,y,0,.113,.030,.016)+.0026*g(a,y,.0049,.121,.0028,.007)
        edge=.1082+.0009*(min(a,.025)/.025)**2-.0008*g(a,y,.010,.108,.005,.01)
        h+=.0037*g(x,y,0,edge+.0027,.020,.0022)+.0042*g(x,y,0,edge-.0028,.019,.0023)
        h-=.0022*g(x,y,0,edge,.024,.0012)+.0038*g(x,y,0,.097,.019,.0027)
        h+=.0075*g(x,y,0,.087,.025,.008)
    return h
def coords(theta,y,legacy=False):
    w,front,back=(legacy_profile if legacy else profile)(y)
    a=sin(theta);c=cos(theta)
    x=float(w)*a
    facing=max(0,c)
    # Squarer anterior mandible and oblique cheek plane. Lateral and
    # occipital curvature are left on the original silhouette through hat.
    pwr=.8 if legacy else (.80-.18*g(0,y,0,.101,1.,.037)+.08*g(0,y,0,.157,1.,.025))
    z= -(float(front)*c**pwr if c>=0 else -float(back)*(-c)**.91)
    if c>0:z-=field(x,y,legacy)*ss(.02,.64,c)
    if not legacy:
        z-=.0012*a*g(0,y,0,.124,1.,.055)*facing*facing
    return [x,y,z-.009]
def front_at(x,y):
    w=profile(y)[0]
    return coords(math.asin(max(-.9999,min(.9999,x/w))),y)[2]
def skintone(x,y,t):
    a=abs(x); c=cos(t);f=ss(.1,.65,c)
    col=skin.copy()
    cheek=slant(a,y,.044,.145,.025,.015,-.20)*f
    temple=slant(a,y,.068,.160,.014,.025,.19)*f
    pale=slant(a,y,.048,.151,.023,.007,.24)*f
    col=mix(col,ink([143,115,105]),.24*temple)
    col+=np.array([.008,.015,.019])*pale
    # Amber bridge, blood close to the surface at alae and canthi, and
    # quieter cool follicles around the shaved jaw and upper lip.
    col+=np.array([.015,.015,.007])*g(x,y,0,.161,.013,.029)*f
    beard=(.64*g(a,y,.027,.098,.031,.023)+.47*g(a,y,.054,.101,.018,.022)+.27*g(x,y,0,.117,.031,.0064))*f
    col=mix(col,ink([126,115,107]),.31*beard)
    col+=np.array([.017,-.010,-.009])*g(x,y,-.041,.147,.021,.017)*f
    col-=np.array([.027,.022,.019])*slant(x,y,-.049,.143,.0043,.0015,-.48)*f
    col+=np.array([.022,-.018,-.015])*cheek
    col+=np.array([.022,-.022,-.022])*(g(a,y,.006,.135,.015,.009)*f)
    col*=1-.070*g(a,y,.033,.163,.022,.012)*f
    col+=np.array([.016,-.011,-.009])*slant(a,y,.035,.159,.021,.0045,.10)*f
    col=mix(col,ink([91,61,50]),.53*g(a,y,.0109,.1286,.0038,.0027)*f)
    col=mix(col,ink([138,88,74]),.19*g(a,y,.0186,.1323,.006,.0044)*f)
    # Warm vermilion tapers into the corners; the central lower roll is
    # slightly lighter than the contact seam, not a line drawn onto a head.
    roll=mouth_seam(x)
    col=mix(col,lip,.60*g(x,y,0,roll+.0006,.022,.00365)*f)
    col=mix(col,ink([103,67,56]),.42*g(x,y,0,roll,.024,.00105)*f)
    col+=np.array([.024,.009,.007])*g(x,y,0,roll-.0029,.014,.00195)*f
    col-=np.array([.015,.013,.011])*g(a,y,.036,.155,.016,.0025)*f
    # Sparse oblique hair shafts, rooted in the brow skin (not an overlay).
    u=sat((a-.015)/.045)
    if .015<a<.060:
        yc=.1790+.0049*sin(pi*.89*u)-.00305*u+(.00075 if x>0 else -.00015)*sin(pi*u)
        w=.0027*sin(pi*u)**.53*(1.26-.58*u)
        q=(y-yc)/max(w,.00006)
        hairphase=121*u+8.8*q+2.2*sin(23*u)
        root=(1-ss(.29,1.3,abs(q)))*ss(0,.14,u)*(1-ss(.77,1,u))
        col=mix(col,brow,root*(.69+.24*(.5+.5*cos(hairphase))))
    # A few shallow sun marks on this individual courier, not a stamped texture.
    for dx,dy in ((.053,.145),(.058,.147),(-.043,.143),(-.047,.147)):
        col-=np.array([.047,.036,.028])*g(x,y,dx,dy,.0018,.0017)*f
    # Cool jaw shadow, temple/nape falloff and subtle regional complexion.
    col=mix(col,ink([107,96,87]),.12*(1-ss(.091,.125,y))*(.35+.65*c*c))
    grain=.004*sin(1700*x+19*sin(710*y))*sin(1230*y-70*x)+.0045*cos(731*x+320*y)
    col+=grain
    return np.clip(col,0,1)
# Each patch normal is derived from actual derivatives (not sphere normals).
# Faces orient with the supplied outward reference; smooth seam duplicates share
# the exact same normals because derivative samples span the periodic boundary.
groups=[([],[],[],[],[]),([],[],[],[],[])]

def surface_data(p,mat):
    x,y,z=p
    a=abs(x)
    f=(1-ss(.062,.081,a))*(1-ss(-.060,-.027,z))*ss(.069,.087,y)*(1-ss(.185,.2,y))
    r=.704-f*(.16*g(x,y,0,.149,.023,.055)+.10*g(x,y,0,.1075,.025,.0065))
    r+=.038*g(a,y,.048,.140,.024,.018)*f
    r-=.035*g(a,y,.036,.164,.018,.006)*f
    return [r,f] if mat==0 else [.18+.09*ss(.0,.012,a),0.]
def grid(u_count,v_count,fn,ref,mat=0,wrap=False,skip=None,finish=None):
    vs,ns,cs,uvs,inds=groups[mat]; start=len(vs)
    uc=u_count if wrap else u_count+1
    fn=lru_cache(None)(fn)
    for j in range(v_count+1):
        v=j/v_count
        for i in range(uc):
            u=i/u_count; p,col=fn(u,v);pos=np.asarray(p)
            e=.000025
            ua=u-e if wrap else max(0,u-e); ub=u+e if wrap else min(1,u+e)
            d1=np.subtract(fn(ub,v)[0],fn(ua,v)[0]);d2=np.subtract(fn(u,min(1,v+e))[0],fn(u,max(0,v-e))[0])
            n=np.cross(d1,d2); refn=np.array(ref(p,u,v))
            if np.dot(n,refn)<0:n=-n
            if np.linalg.norm(n)<1.e-13:n=refn
            n=n/np.linalg.norm(n)
            vs.append(pos);ns.append(n);cs.append(np.clip(col,0,1));uvs.append(finish(pos,u,v) if finish else surface_data(pos,mat))
    for j in range(v_count):
        for i in range(u_count):
            if skip and skip(i,j): continue
            a=start+j*uc+i;b=start+j*uc+(i+1)%uc;c=a+uc;d=b+uc
            for tri in [(a,b,c),(b,d,c)]:
                i0,i1,i2=tri
                cross=np.cross(vs[i1]-vs[i0],vs[i2]-vs[i0])
                if np.dot(cross,cross)<1e-23: continue  # converged eyelid / brow endpoints
                if np.dot(ns[i0]+ns[i1]+ns[i2],cross)<0:tri=(i0,i2,i1)
                inds.extend(tri)
NU,NV=104,106
# These grid-cell-aligned sockets are replaced by a single annulus each.
# Mirrored boundary indices keep the original distal silhouette.
SOCKETS={1:(54,65,38,58),-1:(39,50,38,58)}
facial_rows=PchipInterpolator([0,6,14,22,27,32,35,38,50,58,69,90,106],
    [.064,.081,.096,.1075,.1143,.1255,.1315,.14323,.1659,.18492,.201,.252,.285])
def skin_patch(u,v):
    t=u*TAU-pi;y=float(facial_rows(v*NV))
    x=profile(y)[0]*sin(t)
    y+=(mouth_seam(x)-.1075)*exp(-((y-.1075)/.007)**2)*ss(.89,.98,cos(t))
    p=coords(t,y);return p,skintone(p[0],y,t)
def radial(p,u,v): return [sin(u*TAU-pi), (v-.48)*.38,-cos(u*TAU-pi)]
def socket_cell(i,j):
    return any(lo<=i<hi and bot<=j<top for lo,hi,bot,top in SOCKETS.values())
grid(NU,NV,skin_patch,radial,wrap=True,skip=socket_cell)
def neck(u,v):
    t=u*TAU-pi
    y=.005+.112*v
    w=.056-.007*sin(pi*v)+.004*ss(.78,1,v)
    depth=.052+.011*(1-v)
    p=[w*sin(t),y,.012-depth*cos(t)]
    col=skin*(.86+.08*v+.04*max(cos(t),0));return p,col
grid(40,18,neck,radial,wrap=True)
def scalp(u,v):
    t=u*TAU-pi; c=cos(t)
    line=mix(.108,.201,ss(-.75,.7,c))-.030*exp(-((c-.13)/.13)**2)
    line+=.0015*sin(17*t)+.00075*sin(37*t)
    # Temple tips are visible around the brim from the front, the central
    # forehead is still clear and the shape of the cap stays unchanged.
    line-=.0061*exp(-((abs(t)-.59)/.22)**2)*(1+.17*sin(7*t))
    y=mix(line,.281,v)
    p=coords(t,y,legacy=True);p[0]+=.0017*sin(t);p[2]-=.0022*cos(t)
    flow=t+.043*sin(24*(y-line)+1.7*cos(2*t))+.027*cos(5*t+31*y)
    groupshape=.54+.46*cos(19*flow+.70*sin(13*t))
    crest=groupshape**2.2
    # Shallow combed locks have a physical ridge; as they meet the crown
    # and original cap overlap they flatten so the hat keeps its silhouette.
    rise=.00052*crest*(.36+.64*ss(.0,.08,v))*(1-ss(.188,.212,y))
    p[0]+=rise*sin(t);p[2]-=rise*cos(t)
    strand=.11*cos(67*flow)+.036*cos(131*flow+y*41.)+.024*sin(167*t+y*61.)
    col=hair*(.94+.25*crest+strand)+np.array([.027,.021,.013])*ss(.0,.15,v)
    return p,col
def hair_finish(p,u,v):
    return [.535+.06*cos(19*u*TAU+29*v),-1.]
grid(96,23,scalp,radial,wrap=True,finish=hair_finish)
# Directional hairline wisps are shallow folded wedges embedded at their
# roots, not detached streak textures. The field cap hides their upper ends.
for side in (-1,1):
    for stripe in range(23):
        t0=side*(.51+2.36*(stripe+.6)/23)
        jitter=sin(8.127*stripe+side)*.013
        def lock(u,v):
            t=t0+side*(.078*v+.022*sin(v*pi))+.020*sin(2*t0)*v+jitter
            width=(.018+.011*sin(pi*v))*(1.0-.82*v)
            t+=(u-.5)*2*width
            yv=.118-.137*v+.019*sin(18*t0)*v
            p,c=scalp((t+pi)/TAU,yv)
            raise_mm=(.00022+.00047*sin(pi*v)**.82)*(max(.0,sin(pi*u))**.84)*(1-ss(.174,.195,p[1]))
            raise_mm-=.00024*(1-ss(0,.31,v))
            p[0]+=raise_mm*sin(t);p[2]-=raise_mm*cos(t)
            col=c*(.97+.064*sin(pi*u)+.037*cos(11*stripe))
            return p,col
        grid(3,4,lock,lambda p,u,v:[p[0],0,(-.034 if p[2]<-.014 else .034)],finish=hair_finish)

def brow_finish(p,u,v):return [.60,0.]
for side in (-1,1):
    for strand in range(27):
        start=.016+(.040/27)*(strand+.52)
        h=(start-.015)/.045
        arch=.1790+.0049*sin(pi*.89*h)-.00305*h+(.00075 if side>0 else -.00015)*sin(pi*h)
        flutter=.00033*sin(strand*12.9898+side)
        def eyebrow(u,v):
            x=start+(.00125+.0022*h)*v
            y=arch+flutter+(-.00121+.0017*v)*(1-.74*h)
            y+=(u-.5)*.00046*(1-.87*v)*(1.0-.24*sin(strand*18.0))
            off=.00021*sin(pi*v)**.63-.00004
            col=brow*(.84+.25*ss(.0,.9,v)+.10*cos(strand*11.0))
            return [side*x,y,front_at(side*x,y)-off],col
        grid(2,4,eyebrow,lambda p,u,v:[0,0,-1],finish=brow_finish)

TARGET_NAMES=['left_blink_half','left_blink_closed','right_blink_half','right_blink_closed']
lid_motion=[{} for _ in TARGET_NAMES]

def ring_indices(lo,hi,bot,top):
    return ([(i,bot) for i in range(lo,hi)]+[(hi,j) for j in range(bot,top)]
        +[(i,top) for i in range(hi,lo,-1)]+[(lo,j) for j in range(top,bot,-1)])
def append_surface(mat,p,n,c,uv=None):
    vs,ns,cs,uvs,_=groups[mat];i=len(vs)
    vs.append(np.array(p));ns.append(np.array(n));cs.append(np.clip(c,0,1)); uvs.append(uv if uv is not None else surface_data(p,mat))
    return i
def stitch(mat,a,b,c):
    vs,ns,_,_,inds=groups[mat]
    n=np.cross(vs[b]-vs[a],vs[c]-vs[a])
    if np.dot(n,n)>1e-24:
        inds.extend((a,b,c) if np.dot(n,ns[a]+ns[b]+ns[c])>0 else (a,c,b))
def connect(mat,a,b):
    for i in range(len(a)):
        j=(i+1)%len(a)
        stitch(mat,a[i],a[j],b[i]);stitch(mat,a[j],b[j],b[i])
for side in (-1,1):
    ring=ring_indices(*SOCKETS[side])
    outer=[j*NU+i for i,j in ring]
    ox=.0345*side;oy=.1655+(.0004 if side>0 else -.00025)
    cz=front_at(ox,oy)+.0096
    def eye_z(x,y):
        xx=(x-ox)/.0193; yy=(y-oy)/.0153
        cap=sqrt(max(.03,1-xx*xx-yy*yy))
        cornea=.00096*exp(-((x-ox+side*.0007)/.0064)**4-((y-oy-.00048)/.0060)**4)
        return cz+.30*side*(x-ox)-.0129*cap-cornea
    def eye_n(x,y):
        e=.000025
        n=np.asarray([eye_z(x+e,y)-eye_z(x-e,y),eye_z(x,y+e)-eye_z(x,y-e),-2*e])
        return n/np.linalg.norm(n)
    def eye_color(x,y):
        u=(x-ox+side*.0009)/.00545; v=(y-oy-.0006)/.0056
        rr=sqrt(u*u+v*v); aa=math.atan2(v,u)
        c=mix(ink([218,210,193]),ink([186,139,122]),.56*ss(.53,.99,abs((x-ox)/.014)))
        c*=1-.18*ss(.0,.0039,y-oy)
        fibers=.048*sin(41*aa+5*rr)+.038*cos(67*aa-2*rr)+.023*sin(17*aa+rr*24)
        iris=mix(ink([63,47,36]),ink([120,89,64]),(1-ss(.49,1.,rr))*.83)
        iris*=.98+2.2*fibers*ss(.37,.64,rr)
        iris=mix(iris,ink([50,43,37]),ss(.86,.997,rr)*.76)
        iris=mix(iris,ink([32,26,22]),1-ss(.38,.52,rr))
        return mix(c,iris,1-ss(.986,1.048,rr))
    base=groups[0][0]
    rim=[]
    for i in outer:
        x,y,z=base[i]
        a=math.atan2((y-oy)/.020,(x-ox)/.017)
        ac,bs=cos(a),sin(a)
        rx=ox+.01475*ac
        # Lid corners taper into canthi, upper lid drapes farther over the iris.
        ry=oy+side*.00090*ac+(.00399 if bs>0 else .00283)*bs*(.64+.36*abs(bs)**.81)
        rim.append((rx,ry,a))
    def orbit(u,i,blink=0):
        dst=base[outer[i]];rx,ry,a=rim[i]; ssn=sin(a)
        lift=0.
        if blink:
            ac=cos(a); span=max(0.,1-ac*ac)
            seam=oy+side*.00090*ac-.00137*span
            # The upper tarsus does most of the work. The lower edge lags
            # at midstroke; it is not the same lid curve run backwards.
            step=(.51 if ssn>=0 else .39) if blink==1 else 1.
            lap=(.000115 if ssn>=0 else -.000115)*span if blink==2 else 0.
            ry=mix(ry,seam-lap,step)
            lift=(.000230 if blink==1 else (.00030 if ssn>=0 else .00017))*span

        x=mix(rx,dst[0],u); y=mix(ry,dst[1],u)
        body=front_at(x,y)
        # Sculpt orbicularis roll and its crease in real depth. The strip
        # eases exactly into the neck/head grid, including both lateral seams.
        collar=(.00110 if ssn>0 else .00072)*abs(ssn)**.68
        fold=collar*exp(-((u-.12)/.107)**2)-.00055*abs(ssn)*exp(-((u-.33)/.090)**2)
        distance=math.hypot(x-rx,y-ry)
        ease=(1-ss(.0,.0076,distance))*(1-ss(.72,1.,u))
        offset=eye_z(rx,ry)-front_at(rx,ry)-.000015-lift
        z=body+offset*ease-(fold-collar*exp(-(.12/.107)**2)*(1-ss(.0,.58,u)))*(1-ss(.62,1.,u))
        if blink:
            ax=(x-ox)/.01475
            if abs(ax)<1.:
                wing=sqrt(1-ax*ax)
                center=oy+.00090*side*ax
                lower=center-.00283*wing*(.64+.36*wing**.81)
                upper=center+.00399*wing*(.64+.36*wing**.81)
                inside=ss(lower-.0014,lower-.00014,y)*(1-ss(upper+.00014,upper+.0014,y))
                # A real continuous lid shell rides the unchanging corneal
                # dome, including the out-of-plane chord at intermediate weights.
                keep=eye_z(x,y)-.00018-lift*.82
                z=mix(z,min(keep,z),inside)
        c=skintone(x,y,math.asin(x/profile(y)[0]))
        c=mix(c,ink([104,76,65]),(.30 if ssn>0 else .22)*(endcap(u))*ss(.01,.64,abs(ssn)))
        c=mix(c,ink([179,113,97]),.33*(1-ss(.0,.18,u))*ss(.69,1.,-side*cos(a)))
        return np.array([x,y,z]),c
    def endcap(u):return .66*exp(-(u/.040)**2)+.34*exp(-((u-.31)/.062)**2)
    def lid_sample(u,i,b):
        p,c=orbit(u,i,b)
        d1=orbit(u,(i+1)%len(rim),b)[0]-orbit(u,(i-1)%len(rim),b)[0]
        d2=orbit(min(1,u+.0001),i,b)[0]-orbit(max(0,u-.0001),i,b)[0]
        n=np.cross(d1,d2);n*=1 if n[2]<0 else -1;n/=np.linalg.norm(n)
        if u>.80:
            n=mix(n,groups[0][1][outer[i]],ss(.80,1.,u));n/=np.linalg.norm(n)
        if u<.04:
            n=mix(eye_n(p[0],p[1]),n,.34+.66*ss(.00,.04,u));n/=np.linalg.norm(n)
        return p,n,c
    layers=[0.,.035,.078,.128,.182,.25,.327,.404,.49,.595,.71,.84,.946]
    last=None
    for u in layers:
        ids=[]
        for i in range(len(rim)):
            p,n,c=lid_sample(u,i,0)
            j=append_surface(0,p,n,c)
            ids.append(j)
            for b in (1,2):
                bp,bn,_=lid_sample(u,i,b)
                target_id=(0 if side==-1 else 2)+b-1
                lid_motion[target_id][j]=(bp-p,bn-n)
        if last is not None:connect(0,last,ids)
        last=ids
    connect(0,last,outer)
    # Static, fully curved ocular patch bounded by the open socket. It never
    # moves with a blink, so its iris and limbus remain fixed as skin covers it.
    eye_mid=append_surface(1,[ox,oy,eye_z(ox,oy)],eye_n(ox,oy),eye_color(ox,oy),[.20,0.])
    last=None
    for r in np.linspace(1/18,1.,18):
        ids=[]
        for x,y,_ in rim:
            x=mix(ox,x,r);y=mix(oy,y,r)
            ids.append(append_surface(1,[x,y,eye_z(x,y)],eye_n(x,y),eye_color(x,y),[.158+.158*ss(.0048,.011,abs(x-ox)),0.]))
        if last is not None: connect(1,last,ids)
        else:
            for i in range(len(ids)):stitch(1,eye_mid,ids[i],ids[(i+1)%len(ids)])
        last=ids
    # Elliptical pinna polar rings: humped helix around a recessed concha,
    # inner antihelix branch, lobe turning softly back into scalp.
    def ear(u,v):
        t=TAU*u; r=.05+.95*v
        hy=sin(t);hz=cos(t)
        y=.154+.0245*r*hy
        z=.000+.0128*r*hz+.005*r*hy
        base=.086-.002*(1-hy*r)
        protrude=.011*(1-r*r)+.0052*exp(-((r-.78)/.12)**2)
        branch=.44+.11*hy-.047*hz
        protrude+=.0033*exp(-((r-branch)/.108)**2)*ss(-.62,.40,hz)
        protrude+=.0018*exp(-((r-.50)/.122)**2-((hz+.84)/.28)**2)
        protrude-=.0042*exp(-((r-.27)/.26)**2)
        x=side*(base+protrude)
        col=skin+np.array([.024,-.026,-.025])*(1-r)
        col*=.88+.12*r+.038*exp(-((r-.78)/.12)**2)
        return [x,y,z],col
    # Stop on a submillimetre ring rather than quantizing 44 near-identical
    # normals/positions at the polar singularity. A true central fan fills it.
    pts,nrm,pig,uvs,ind=groups[0]
    ring=len(pts)
    grid(44,14,ear,lambda p,u,v:[side,0,0],wrap=True)
    pole=len(pts)
    pts.append(np.mean(pts[ring:ring+44],axis=0));nrm.append(np.array([side,0,0]))
    pig.append(np.mean(pig[ring:ring+44],axis=0));uvs.append([.69,0.])
    for i in range(44):
        a=ring+i;b=ring+(i+1)%44
        if np.dot(np.cross(pts[a]-pts[pole],pts[b]-pts[pole]),nrm[pole])<0:a,b=b,a
        ind.extend([pole,a,b])
# Emit reproducible standard glTF 2.0; vertex RGB is linear light per spec.
blob=bytearray(); views=[];acc=[]
def accessor(a,ctype,kind,limit=False):
    while len(blob)%4:blob.extend(b'\0')
    off=len(blob); blob.extend(a.tobytes())
    v=len(views);views.append(dict(buffer=0,byteOffset=off,byteLength=a.nbytes))
    d=dict(bufferView=v,componentType=ctype,count=len(a),type=kind)
    if limit:d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
    acc.append(d);return len(acc)-1
def blob_view(a):
    while len(blob)%4:blob.extend(b'\0')
    off=len(blob);blob.extend(a.tobytes())
    v=len(views);views.append(dict(buffer=0,byteOffset=off,byteLength=a.nbytes))
    return v
def morph_accessor(n,delta,k,position):
    d=dict(componentType=5126,count=n,type='VEC3')
    if delta:
        indices=np.asarray(list(delta),'<u2')
        values=np.asarray([delta[i][k] for i in delta],'<f4')
        d['sparse']=dict(count=len(indices),
            indices=dict(bufferView=blob_view(indices),componentType=5123),
            values=dict(bufferView=blob_view(values)))
        if position:
            d.update(min=np.minimum(0,values.min(axis=0)).tolist(),max=np.maximum(0,values.max(axis=0)).tolist())
    elif position:
        d.update(min=[0.,0.,0.],max=[0.,0.,0.])
    acc.append(d)
    return len(acc)-1
prims=[]
for mi,(p,n,c,uv,ind) in enumerate(groups):
    p=np.asarray(p,'<f4');n=np.asarray(n,'<f4');c=np.asarray(c)
    # Keep crown under the existing cap; hair should not poke through the top.
    tuck=np.clip((p[:,1]-.199)/.024,0,1)
    tuck=tuck*tuck*(3-2*tuck)
    p[:,0]*=1-.083*tuck
    p[:,2]=(p[:,2]+.010)*(1-.126*tuck)-.010
    t=np.clip((p[:,1]-.214)/.068,0,1); p[:,1]-=.012*t*t*(3-2*t)
    c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4).astype('<f4')
    ind=np.asarray(ind,'<u2')
    prims.append(dict(attributes=dict(POSITION=accessor(p,5126,'VEC3',True),NORMAL=accessor(n,5126,'VEC3'),COLOR_0=accessor(c,5126,'VEC3'),TEXCOORD_0=accessor(np.asarray(uv,'<f4'),5126,'VEC2')),indices=accessor(ind,5123,'SCALAR'),material=mi,
        targets=[dict(POSITION=morph_accessor(len(p),d if mi==0 else {},0,True),
                      NORMAL=morph_accessor(len(p),d if mi==0 else {},1,False)) for d in lid_motion]))
# Embedded, linear 128×1 finish lookup (roughness=G). Godot Forward+ reads
# it from glTF. Compatibility uses the same per-vertex response coordinates.
def png_chunk(name, data):
    return struct.pack('>I',len(data))+name+data+struct.pack('>I',zlib.crc32(name+data))
lookup=b'\x89PNG\r\n\x1a\n'+png_chunk(b'IHDR',struct.pack('>IIBBBBB',128,1,8,2,0,0,0))
lookup+=png_chunk(b'IDAT',zlib.compress(b'\0'+bytes(v for i in range(128) for v in (255,round(255*i/127),0)),9))+png_chunk(b'IEND',b'')
while len(blob)%4:blob.extend(b'\0')
finish_view=len(views)
views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(lookup)));blob.extend(lookup)
while len(blob)%4:blob.extend(b'\0')
doc=dict(asset=dict(version='2.0',generator='Wugang original orbital sculpt'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Duty07_Face')],meshes=[dict(primitives=prims,weights=[0.0]*len(TARGET_NAMES),extras=dict(targetNames=TARGET_NAMES))],materials=[dict(name=name,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=1,metallicRoughnessTexture=dict(index=0))) for name in ['weathered skin and hair','cornea']],images=[dict(bufferView=finish_view,mimeType='image/png')],samplers=[dict(magFilter=9729,minFilter=9729,wrapS=33071,wrapT=33071)],textures=[dict(source=0,sampler=0)],buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=acc)
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(blob))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
print('WUGANG_SCULPT',out.stat().st_size,sum(len(g[4])//3 for g in groups),'triangles')
