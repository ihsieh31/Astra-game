#!/usr/bin/env python3
"""Author the duty courier in metres, +Y up, -Z forward (Godot/glTF).
No scanned points, third-party models, inference, or runtimes in-game. Face
landmarks, tissue lobes, pinnae, eyelids and pigmentation are an original design.
Regenerate with Python, NumPy and SciPy. The resulting single mesh has vertex
colour, smooth custom normals and a separate ocular material; no texture I/O.
"""
import json, math, struct
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from math import sin, cos, pi, exp, sqrt
out=Path(__file__).resolve().parents[1]/'sculpt'/'courier_head.glb'
out.parent.mkdir(parents=True,exist_ok=True)
TAU=2*pi
def g(x,y,a,b,s,t): return exp(-((x-a)/s)**2-((y-b)/t)**2)
def sat(x): return min(1,max(0,x))
def ss(a,b,x):
    t=sat((x-a)/(b-a));return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t)+b*t
def ink(rgb): return np.array(rgb,dtype=float)/255
skin=ink([181,132,103]); hair=ink([49,41,35]); lip=ink([156,94,82]); brow=ink([79,62,49])
profile=PchipInterpolator([.064,.072,.082,.096,.114,.133,.152,.173,.191,.21,.235,.253,.27,.28,.285],
# width, anterior reach, occipital reach; chin-forward jaw then undercut behind.
[[.002,.052,-.048],[.037,.071,-.034],[.059,.081,.006],[.071,.084,.039],[.08,.084,.061],[.085,.084,.074],[.089,.082,.085],[.087,.080,.092],[.086,.086,.095],[.089,.087,.094],[.086,.081,.091],[.076,.070,.080],[.057,.05,.063],[.031,.026,.037],[.001,.001,.001]],axis=0)
def field(x,y):
    a=abs(x)
    # brow ridge, eye socket depression, infraorbital plane, cheek pad and jaw
    h=.0068*g(a,y,.032,.182,.026,.009)-.009*g(a,y,.033,.166,.021,.009)
    h+=.0057*g(a,y,.047,.150,.027,.014)+.0047*g(a,y,.065,.151,.018,.017)
    h-=.0044*g(a,y,.057,.124,.020,.019)
    # Nasal root and dorsal line blend continuously through the cheek mesh.
    h+=.009*g(x,y,0,.163,.011,.029)+.0105*g(x,y,0,.147,.0145,.023)
    h+=.0125*g(x,y,0,.136,.015,.010)+.0075*g(a,y,.0145,.133,.0083,.0065)
    h-=.0049*g(a,y,.0098,.1287,.0028,.0026)
    # Muzzle, philtrum, vermilion rolls with a curved crease, and chin pad.
    h+=.005*g(x,y,0,.113,.030,.016)+.0026*g(a,y,.0049,.121,.0028,.007)
    edge= .1082 + .0009*(min(a,.025)/.025)**2 -.0008*g(a,y,.010,.108,.005,.01)
    h+=.0037*g(x,y,0,edge+.0027,.020,.0022)+.0042*g(x,y,0,edge-.0028,.019,.0023)
    h-=.0022*g(x,y,0,edge,.024,.0012)+.0038*g(x,y,0,.097,.019,.0027)
    h+=.0075*g(x,y,0,.087,.025,.008)
    return h
def coords(theta,y):
    w,front,back=profile(y);a=sin(theta);c=cos(theta)
    x=float(w)*a
    z= -(float(front)*c**.80 if c>=0 else -float(back)*(-c)**.91)
    if c>0: z-=field(x,y)*ss(.02,.64,c)
    return [x,y,z-.009]
def front_at(x,y):
    w=profile(y)[0]
    return coords(math.asin(max(-.9999,min(.9999,x/w))),y)[2]
def skintone(x,y,t):
    a=abs(x); c=cos(t);f=ss(.1,.65,c)
    col=skin.copy()
    cheek=g(a,y,.047,.143,.026,.017)*f
    col+=np.array([.026,-.017,-.019])*cheek
    col+=np.array([.022,-.022,-.022])*(g(a,y,.006,.135,.015,.009)*f)
    col*=1-.115*g(a,y,.033,.163,.019,.008)*f
    col*=1-.12*g(a,y,.0108,.129,.005,.0026)*f
    # Warm vermilion tapers into the corners; the central lower roll is
    # slightly lighter than the contact seam, not a line drawn onto a head.
    roll=.1086+.0007*(min(a,.024)/.024)**2
    col=mix(col,lip,.86*g(x,y,0,roll,.020,.0050)*f)
    col+=np.array([.015,.006,.006])*g(x,y,0,.1048,.012,.0017)*f
    col-=np.array([.015,.013,.011])*g(a,y,.036,.155,.016,.0025)*f
    # A few shallow sun marks on this individual courier, not a stamped texture.
    for dx,dy in ((.053,.145),(.058,.147),(-.043,.143),(-.047,.147)):
        col-=np.array([.047,.036,.028])*g(x,y,dx,dy,.0018,.0017)*f
    # Cool jaw shadow, temple/nape falloff and subtle regional complexion.
    col=mix(col,ink([107,96,87]),.12*(1-ss(.091,.125,y))*(.35+.65*c*c))
    grain=.008*sin(1700*x+19*sin(710*y))*sin(1230*y-70*x)+.0035*cos(731*x+320*y)
    col+=grain
    return np.clip(col,0,1)
# Each patch normal is derived from actual derivatives (not sphere normals).
# Faces orient with the supplied outward reference; smooth seam duplicates share
# the exact same normals because derivative samples span the periodic boundary.
groups=[([],[],[],[]),([],[],[],[])]
def grid(u_count,v_count,fn,ref,mat=0,wrap=False):
    vs,ns,cs,inds=groups[mat]; start=len(vs)
    uc=u_count if wrap else u_count+1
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
            vs.append(pos);ns.append(n);cs.append(np.clip(col,0,1))
    for j in range(v_count):
        for i in range(u_count):
            a=start+j*uc+i;b=start+j*uc+(i+1)%uc;c=a+uc;d=b+uc
            for tri in [(a,b,c),(b,d,c)]:
                i0,i1,i2=tri
                cross=np.cross(vs[i1]-vs[i0],vs[i2]-vs[i0])
                if np.dot(cross,cross)<1e-23: continue  # converged eyelid / brow endpoints
                if np.dot(ns[i0]+ns[i1]+ns[i2],cross)<0:tri=(i0,i2,i1)
                inds.extend(tri)
def skin_patch(u,v):
    t=u*TAU-pi;y=.064+.221*v
    p=coords(t,y);return p,skintone(p[0],y,t)
def radial(p,u,v): return [sin(u*TAU-pi), (v-.48)*.38,-cos(u*TAU-pi)]
grid(104,106,skin_patch,radial,wrap=True)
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
    y=mix(line,.281,v)
    p=coords(t,y);p[0]+=.0017*sin(t);p[2]-=.0022*cos(t)
    strand=.10*sin(87*t+.58*sin(33*t)+y*96)+.05*sin(147*t+y*51)
    col=hair*(1.0+strand)+np.array([.030,.024,.016])*ss(.0,.15,v)
    return p,col
grid(96,23,scalp,radial,wrap=True)
def surf(x,y,off,col):
    return [x,y,front_at(x,y)-off],col
for side in (-1,1):
    # Eye fields sit on the actual orbital plane. White and iris occupy one
    # convex aperture, clipped by the lid contour (not balls pasted to a face).
    def eye_profile(u):
        x=.034+(u-.5)*.030
        h=max(.00001,sin(pi*u))**.83
        cy=.1645+.0024*(u-.5)+.0004*sin(pi*u)
        return x,cy,h
    def eye(u,v):
        x,cy,h=eye_profile(u);y=cy+(.0040*v-.0028*(1-v))*h
        zoff=.0011+.0032*h*(1-(2*v-1)**2)
        dist=sqrt(((x-.033)/.0047)**2+((y-.1651)/.0053)**2)
        col=mix(ink([210,191,167]),ink([85,70,48]),1-ss(.85,1.03,dist))
        col=mix(col,ink([42,37,30]),1-ss(.35,.49,dist))
        col*=.91+.09*sin(pi*v)
        return surf(side*x,y,zoff,col)
    grid(38,14,eye,lambda p,u,v:[0,0,-1],1)
    for upper in [True,False]:
        def lid(u,v):
            x,cy,h=eye_profile(u)
            edge=cy+(.004 if upper else -.0028)*h
            y=edge+(1 if upper else -1)*v*(.0008+.0028*h)
            off=.00114+.0022*h*sin(pi*v)-.0013*v
            col=mix(skin,ink([84,57,49]),(1-v)**3*(.82 if upper else .44)*h)
            return surf(side*x,y,off,col)
        grid(32,5,lid,lambda p,u,v:[0,0,-1])
    def brow_patch(u,v):
        x=.014+u*.044
        cy=.1773+.0046*sin(u*pi*.95)-.0012*u+.0004*side*sin(pi*u)
        height=.00270*(sin(pi*u)**.55)*(1.19-.42*u)
        y=cy+(2*v-1)*height
        # Pigment thins on both edges and the lateral tail. Small
        # oblique striations break up a hard, stencilled outline.
        density=(.24+.76*(sin(pi*v)**.55))*(.78+.22*sin(pi*u)**.6)
        density*=.92+.08*sin(72*u-6*v)
        col=mix(skintone(side*x,y,math.asin(x/profile(y)[0])),brow,density)
        return surf(side*x,y,.0005+.0014*sin(pi*v)*sin(pi*u),col)
    grid(38,5,brow_patch,lambda p,u,v:[0,0,-1])
    def naris(u,v):
        # very small pigmented lower rim; nasal tip is part of the same skin.
        x=.0083+.0085*u; y=.1290+.0013*(u-.5)+(v-.5)*.0020*sin(pi*u)
        return surf(side*x,y,.00055,mix(ink([131,91,73]),ink([94,65,53]),sin(pi*u)*sin(pi*v)))
    grid(16,4,naris,lambda p,u,v:[0,0,-1])
    # Elliptical pinna polar rings: humped helix around a recessed concha,
    # inner antihelix branch, lobe turning softly back into scalp.
    def ear(u,v):
        t=TAU*u; r=.05+.95*v
        hy=sin(t);hz=cos(t)
        y=.154+.0245*r*hy
        z=.000+.0128*r*hz+.005*r*hy
        base=.086-.002*(1-hy*r)
        protrude=.011*(1-r*r)+.0052*exp(-((r-.78)/.12)**2)
        protrude+=.0037*exp(-((r-.44)/.14)**2)*ss(-.6,.45,hz)
        protrude-=.0042*exp(-((r-.27)/.26)**2)
        x=side*(base+protrude)
        col=skin+np.array([.024,-.026,-.025])*(1-r)
        col*=.85+.15*r+.05*exp(-((r-.78)/.12)**2)
        return [x,y,z],col
    # Stop on a submillimetre ring rather than quantizing 44 near-identical
    # normals/positions at the polar singularity. A true central fan fills it.
    pts,nrm,pig,ind=groups[0]
    ring=len(pts)
    grid(44,14,ear,lambda p,u,v:[side,0,0],wrap=True)
    pole=len(pts)
    pts.append(np.mean(pts[ring:ring+44],axis=0));nrm.append(np.array([side,0,0]))
    pig.append(np.mean(pig[ring:ring+44],axis=0))
    for i in range(44):
        a=ring+i;b=ring+(i+1)%44
        if np.dot(np.cross(pts[a]-pts[pole],pts[b]-pts[pole]),nrm[pole])<0:a,b=b,a
        ind.extend([pole,a,b])
def mouth(u,v):
    x=.049*(u-.5)
    yy=.1083+.0011*(abs(x)/.0245)**2-.00065*exp(-((abs(x)-.010)/.005)**2)
    y=yy+(v-.5)*.0016*(sin(pi*u)**.75)
    # Seat the seam above the piecewise-linear skin triangles. A subpixel
    # offset disappears intermittently inside the smooth philtrum curve.
    return surf(x,y,.00075+.00075*sin(pi*u),mix(ink([147,96,82]),ink([105,72,63]),sin(pi*u)**.55))
grid(44,3,mouth,lambda p,u,v:[0,0,-1])
# Emit reproducible standard glTF 2.0; vertex RGB is linear light per spec.
blob=bytearray(); views=[];acc=[]
def accessor(a,ctype,kind,limit=False):
    while len(blob)%4:blob.extend(b'\0')
    off=len(blob); blob.extend(a.tobytes())
    v=len(views);views.append(dict(buffer=0,byteOffset=off,byteLength=a.nbytes))
    d=dict(bufferView=v,componentType=ctype,count=len(a),type=kind)
    if limit:d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
    acc.append(d);return len(acc)-1
prims=[]
for mi,(p,n,c,ind) in enumerate(groups):
    p=np.asarray(p,'<f4');n=np.asarray(n,'<f4');c=np.asarray(c)
    # Keep crown under the existing cap; hair should not poke through the top.
    t=np.clip((p[:,1]-.214)/.068,0,1); p[:,1]-=.012*t*t*(3-2*t)
    c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4).astype('<f4')
    ind=np.asarray(ind,'<u2')
    prims.append(dict(attributes=dict(POSITION=accessor(p,5126,'VEC3',True),NORMAL=accessor(n,5126,'VEC3'),COLOR_0=accessor(c,5126,'VEC3')),indices=accessor(ind,5123,'SCALAR'),material=mi))
while len(blob)%4:blob.extend(b'\0')
doc=dict(asset=dict(version='2.0',generator='Wugang original landmark sculpt'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='Duty07_Face')],meshes=[dict(primitives=prims)],materials=[dict(name=name,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=rough)) for name,rough in [('weathered skin and hair',.69),('cornea',.32)]],buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=acc)
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(blob))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
print('WUGANG_SCULPT',out.stat().st_size,sum(len(g[3])//3 for g in groups),'triangles')
