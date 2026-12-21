# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Bastion. X forward, Z up, dimensions in Wired units."""
import numpy as np
from math import sin, cos, pi, radians
from pathlib import Path
import json, struct, zlib
out = Path("build/bastion")
out.mkdir(parents=True, exist_ok=True)
A = lambda x: np.asarray(x, dtype=float)
def unit(x):
    return x / np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1e-10)

def png(rgb):
    u = lambda n: struct.pack(">I",n)
    def chunk(t,b):
        return u(len(b))+t+b+u(zlib.crc32(t+b))
    h,w,c=rgb.shape
    return (b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",u(w)+u(h)+bytes([8,2 if c==3 else 6,0,0,0]))
            +chunk(b"IDAT",zlib.compress(b''.join(b'\0'+r.tobytes() for r in rgb)))+chunk(b"IEND",b""))

# Shared swatches. Each has independent albedo, roughness and metalness.
gold,iron,edge,rubber,red,hide,skin,shade,white,black,brass,cloth,lip,light,stubble,ember=range(16)
palette=[
(239,164,31,119,36),(93,74,66,109,190),(161,150,131,98,211),(32,31,35,188,9),
(155,58,38,169,10),(74,46,36,168,11),(197,132,99,154,0),(138,76,54,174,0),
(229,210,176,128,0),(17,14,15,155,0),(182,119,61,117,186),(55,53,49,202,1),
(105,46,37,175,0),(224,163,120,165,0),(116,89,75,186,0),(248,74,28,99,35)]
rng=np.random.default_rng(796)
def maps():
    n=512
    base=np.zeros((4*n,4*n,3),np.uint8)
    orm=np.zeros_like(base)
    normal=np.zeros_like(base)
    neutral=np.zeros((4*n,4*n,4),np.uint8)
    y,x=np.mgrid[:n,:n]
    def noise(scale):
        k=n//scale
        g=rng.normal(size=(k+1,k+1))
        i,j=y//scale,x//scale
        v,u=y/scale-i,x/scale-j
        u=u*u*(3-2*u);v=v*v*(3-2*v)
        return (1-v)*((1-u)*g[i,j]+u*g[i,j+1])+v*((1-u)*g[i+1,j]+u*g[i+1,j+1])
    for k,(r,g,b,rough,metal) in enumerate(palette):
        a=np.s_[k//4*n:(k//4+1)*n,k%4*n:(k%4+1)*n]
        grain=noise(1)
        m=noise(64)*.5+noise(16)*.32+noise(4)*.21+grain*.12
        scratched=k in (gold,iron,edge,brass,red,hide)
        wear=np.zeros_like(m)
        if scratched:
            for i in range(94):
                cx,cy=rng.integers(0,n,2)
                sl=np.s_[max(0,cy-44):cy+44,max(0,cx-44):cx+44]
                dx,dy=x[sl]-cx,y[sl]-cy
                t=rng.uniform(0,pi)
                wear[sl]+=np.clip(1-abs(dx*sin(t)+dy*cos(t)+.24*grain[sl])/rng.uniform(.5,1.8),0,1)*np.maximum(0,1-(dx*dx+dy*dy)/rng.uniform(50,2100))
            wear=np.clip(wear+np.clip((-m-1.27)*3,0,1),0,1)
        textured=k in (red,hide,rubber,cloth)
        dh=grain*(.075 if scratched else .035)+.09*m-.5*wear
        if textured: dh+=.12*np.sin(x*1.7+y*.7)*np.cos(y*1.48)
        dv,du=np.gradient(dh)
        normal[a]=np.clip(np.stack((-du,dv,np.ones_like(du)),2)*126+128,0,255)
        rgb=A([r,g,b])*(1+m[:,:,None]*(.095 if scratched else .045))
        rgb=rgb*(1-wear[:,:,None])+wear[:,:,None]*A([146,133,113])
        base[a]=np.clip(rgb,0,255)
        orm[a]=np.clip(np.stack((250+np.minimum(0,m)*6,rough+m*16+wear*23,metal+wear*(186-metal)),2),0,255)
        neutral[a][:,:,:3]=base[a]
        if k==gold:
            neutral[a][:,:,:3]=np.clip(220+m[:,:,None]*19-wear[:,:,None]*76,0,255)
            neutral[a][:,:,3]=np.round(255*(1-wear))
    (out/'neutral.png').write_bytes(png(neutral))
    return [png(v) for v in (base,normal,orm)]

bones={}
def bone(name,parent,pos):
    bones[name]=(parent,A(pos))
    return name
pel=bone('pelvis',None,(0,0,1))
waist=bone('tag_torso',pel,(0,0,5))
body=bone('spine',waist,(0,0,10))
neck=bone('tag_head',body,(0,0,21))
head=bone('skull',neck,(0,0,24))
geo={k:[] for k in ['l_legs','u_torso','h_head']}
def sp(x,e):
    return np.sign(x)*np.abs(x)**e

# Variable elliptical lofts with bevel profiles. Duplicate the UV seam, share its normals.
def loft(j,m,rows,n=24,p=.84,axis=None,warp=None):
    t=np.linspace(-pi,pi,n+1)
    c,s=sp(np.cos(t),p),sp(np.sin(t),p)
    rings=[]
    for z,w,d,*rest in rows:
        x,y=(rest+[0,0])[:2]
        rings.append(np.stack([x+w*c,y+d*s,z+0*c],1))
    v=A(rings)
    if warp: warp(v)
    if axis is not None:
        start,end=map(A,axis)
        f=unit(end-start)
        u=unit(np.cross([0,1,0] if abs(f[1])<.95 else [0,0,1],f))
        v=v@A([u,np.cross(f,u),f])+start
    h=len(rows)
    u=np.linspace(.035,.965,n+1)
    vcoord=np.linspace(.965,.035,h)
    uv=np.stack(np.meshgrid(u,vcoord),2)
    uv=(uv+[m%4,m//4])/4
    i=(np.arange(h-1)[:,None]*(n+1)+np.arange(n)).reshape(-1,1)
    tri=np.concatenate((i+[0,1,n+1],i+[1,n+2,n+1]))
    v=v.reshape(-1,3)
    # Close end caps separately for a precise hard lip.
    norms=np.zeros_like(v)
    for k in range(3):
        a,b,d=v[tri[:,k]],v[tri[:,(k+1)%3]],v[tri[:,(k+2)%3]]
        np.add.at(norms,tri[:,k],unit(np.cross(b-a,d-a)))
    for i in (0,(h-1)*(n+1)):
        pass
    norms[::n+1]+=norms[n::n+1]
    norms[n::n+1]=norms[::n+1]
    uv=uv.reshape(-1,2)
    for i,sign in [(0,-1),((h-1)*(n+1),1)]:
        r=v[i:i+n]
        off=len(v)
        v=np.vstack([v,r,r.mean(0)])
        tri=np.vstack([tri,np.stack((np.arange(n),np.roll(np.arange(n),-1),np.full(n,n)),1)[:,::sign]+off])
        normal=unit(np.cross(r[n//4]-r[0],r[n//2]-r[0]))*sign
        norms=np.vstack([norms,np.tile(normal,(n+1,1))])
        uv=np.vstack([uv,((np.stack([c[:n],s[:n]],1)*.44+.5)+[m%4,m//4])/4,([m%4+.5,m//4+.5] if False else A([m%4+.5,m//4+.5])/4)])
    geo[part].append((j,v,unit(norms),uv,tri))

def block(j,m,pos,size,e=.34,n=16,b=.17,warp=None):
    x,y,z=pos; w,d,h=size
    loft(j,m,[(z+h*t,w*f,d*f,x,y) for t,f in [(-1,1-b),(-.96,1-b*.3),(-1+b,1),(1-b,1),(.96,1-b*.3),(1,1-b)]],n,e,warp=warp)

def oval(j,m,pos,size,n=18,k=10,e=1,warp=None):
    x,y,z=pos;w,d,h=size
    loft(j,m,[(z+h*sp(sin(t),e),w*sp(cos(t),e),d*sp(cos(t),e),x,y) for t in np.linspace(-1.52,1.52,k+1)],n,e,warp=warp)

def tube(j,m,a,b,r,n=12,p=.86,profile=None):
    length=np.linalg.norm(A(b)-a)
    if not profile: profile=[(0,.86),(.08,1),(.92,1),(1,.86)]
    loft(j,m,[(length*t,r*w,r*(d[0] if d else w)) for t,w,*d in profile],n,p,(a,b))

def stud(j,x,y,z,r=.19,m=edge):
    tube(j,m,(x-.13,y,z),(x+.1,y,z),r,8)
def slant(d):
    def warp(v): v[:,:,2]+=d*v[:,:,1]
    return warp


part='l_legs'
loft(pel,red,[(-3,3.3,4),(-1,4.3,6),(2,4.35,6.25),(4,3.9,5.8)],32)
for z,m,d in [(3,hide,1.35),(2,iron,.22),(4,iron,.22)]:
    block(pel,m,(0,0,z),(4.65,6.65,d),.73,32)
block(pel,edge,(4.69,0,3),(.4,2.02,1.12))
block(pel,rubber,(5,0,3),(.25,1.65,.85))
for i in [-1,1]:
    tube(pel,brass,(5.25,i*1.2,3.55),(5.25,0,2.57),.16,8)
for side in [-1,1]:
    y=side*4.45
    hip=bone('thigh'+str(side),pel,(0,y,1))
    calf=bone('shin'+str(side),hip,(.48,y*1.18,-10.5))
    boot=bone('boot'+str(side),calf,(-.48,y*1.32,-20.8))
    for a in (3,4.7):
        block(pel,hide,(3.85,side*a,3),(.88,.78,1.48))
        block(pel,iron,(4.6,side*a,3.46),(.28,.73,.69))
        stud(pel,4.88,side*a,3.15,.2,brass)
    loft(hip,red,[(z,w,d,x,y*f) for z,w,d,x,f in [
        (-11,2.27,2.19,.4,1.18),(-9.7,2.9,2.6,.48,1.16),(-9.3,2.66,2.5,.35,1.15),
        (-8.8,2.96,2.75,.47,1.14),(-6,3.27,3.05,.15,1.11),(-3,3.64,3.37,0,1),
        (-1,3.42,3.41,0,.96),(1,3.1,3.12,0,.91),(2.1,2.54,2.54,0,.92)]],28)
    for z in [-7.5,-2.2]:
        block(hip,hide,(0,y*1.1,z),(3.54,3.43,.47),.94,24,warp=slant(side*.065))
        block(hip,edge,(3.12,y*1.1+side*1.26,z+.1),(.35,.69,.52))
    block(hip,rubber,(.14,y+side*2.92,-3.98),(2.66,.95,4.15),.47)
    for k in range(4):
        z=-6.74+1.89*k
        block(hip,gold,(.25,y+side*(3.57+.1*k),z),(2.6,.78,1.18),.4,20)
        block(hip,iron,(.28,y+side*(4.23+.1*k),z-.89),(2.25,.16,.13))
        for x in [-1.57,2.03]:
            tube(hip,edge,(x,y+side*4.03,z+.47),(x,y+side*(4.4+.1*k),z+.47),.165,8)
    # Ridged knee shells and side pivots
    yy=y*1.18
    oval(calf,rubber,(.46,yy,-10.55),(2.9,2.7,2.78),20,10)
    block(calf,iron,(2.38,yy,-10.55),(1.66,2.78,2.55),.63,22)
    block(calf,red,(3.39,yy,-10.55),(1.07,2.42,2.17),.56,22)
    for z in [-11.46,-10.65,-9.84]:
        block(calf,hide,(4.42,yy,z),(.18,1.82,.17),.56,12)
    tube(calf,edge,(.7,yy,-10.56),(.7,yy+side*2.94,-10.56),1.08,16)
    tube(calf,iron,(.7,yy+side*2.91,-10.56),(.7,yy+side*3.16,-10.56),.75,8)
    yy=y*1.29
    loft(calf,hide,[(-21,2.4,2.23,-.38,yy),(-19,2.35,2.29,-.35,yy),(-16,2.75,2.57,-.5,yy),
                    (-14,2.91,2.8,-.27,yy),(-12,2.6,2.57,0,yy),(-10.7,2.21,2.38,.22,yy)],24)
    for z in [-18.8,-14]:
        block(calf,rubber,(-.38,yy,z),(3.06,2.91,.63),.86,24)
        block(calf,edge,(.76,yy+side*2.6,z),(.89,.48,.59))
        block(calf,hide,(.73,yy+side*3,z),(.52,.13,.33))
    loft(calf,iron,[(z,w,d,x,yy) for z,w,d,x in [(-20,.73,1.67,1.87),(-19.6,1,2,1.75),
        (-15,1.02,2.39,1.95),(-13,1.16,2.64,2.03),(-12.54,1,2.61,2.07)]],20,.48)
    for a in [-1,1]:
        tube(calf,edge,(2.54,yy+a*1.39,-19.7),(2.95,yy+a*2,-13.54),.18,8)
    block(calf,red,(2.47,yy,-13.62),(.89,2.71,.74),.47)
    stud(calf,3.36,yy,-13.62,.47)
    block(calf,hide,(2.97,yy,-17),(.19,.56,2.18))
    yy=y*1.32
    block(boot,rubber,(1.14,yy,-23.27),(4.94,2.76,.7),.47,28)
    for x in [-2.64,-1.49,-.34,.81,1.96,3.11,4.26,5.21]:
        block(boot,black,(x,yy,-23.76),(.41,2.63,.24),.36,10)
    loft(boot,hide,[(-23,4.82,2.67,1.17,yy),(-22.4,4.86,2.66,1.21,yy),(-21.61,4.68,2.55,1.16,yy),
                    (-21.04,3.49,2.53,.32,yy),(-19.53,2.47,2.34,-.51,yy)],24,.54)
    block(boot,iron,(4.3,yy,-22.15),(1.89,2.68,.99),.55,24)
    for a in [-1,1]:
        stud(boot,6.1,yy+a*1.47,-22.23,.2)
    block(boot,red,(1.19,yy,-20.88),(1.53,2.61,.53),.55,18)

part='u_torso'
loft(body,rubber,[(4,3.9,5.72),(7,4.28,6.18),(13,4.95,8.08),(17,4.71,8.43),(20,3.8,6.73),(21,3.18,4)],32)
for k in range(3):
    z=5.55+k*1.94
    block(body,gold,(2.47+.32*k,0,z),(2.18,5.24+.6*k,1.28),.62,32)
    block(body,iron,(-3.3,0,z),(1.14,5.64+.61*k,1.12),.6,24)
    for a in [-1,1]:
        block(body,hide,(.24,a*(5.55+.61*k),z),(2.55,.77,.72),.44,14)
# Cuirass with stepped breast plates, split center seam and clavicle locks
loft(body,gold,[(9.33,4.57,6.1,.34),(10,5.08,6.9,.46),(13.1,5.59,8,.45),
                (16.1,5.95,8.68,.5),(18.28,5.5,8.53,.36),(19.9,4.59,7.26,.13),(20.32,3.65,5.85,.06)],40,.72)
block(body,iron,(-5.12,0,14.79),(1.34,5.2,5.27),.41,24)
block(body,gold,(-6.17,0,15.11),(.8,4.6,4.7),.48,24)
block(body,rubber,(-6.9,0,15.4),(.32,2.97,3.48))
for z in range(13,19):
    block(body,edge,(-7.19,0,z),(.17,2.66,.21),.4,12)
for a in [-1,1]:
    tube(body,iron,(-6,a*4,10),(-5.8,a*4,19),.73)
    tube(body,edge,(5.37,a*.2,10.8),(6.49,a*.2,16.6),.14,8)
    tube(body,edge,(6.49,a*.2,16.6),(5.01,a*.2,19.5),.14,8)
    tube(body,hide,(4.52,a*5.44,17.54),(1.22,a*5.44,21.32),1.13,12,.36)
    block(body,edge,(4.88,5.44*a,18.6),(.55,1.19,.89))
    block(body,rubber,(5.38,5.44*a,18.6),(.19,.82,.54))
    stud(body,5.61,5.44*a,18.6,.33,brass)
    tube(body,brass,(6.05,a*1.33,13.14),(6.43,a*4.75,14.56),.16,10)
    for z in (11.3,16.7):
        stud(body,5.68 if z<12 else 6.31,a*2.66,z,.19)
for z,x in [(12,5.97),(15.37,6.58),(18.14,5.98)]:
    block(body,iron,(x,0,z),(.35,1.31,.39),.48)
    for a in [-1,1]: stud(body,x+.32,a*.87,z,.19)
for z,w,d,m in [(20,4.59,5.32,iron),(20.58,4.54,5.21,gold),(21.16,3.88,4.25,rubber),(21.82,3.57,3.89,cloth),(22.46,3.34,3.55,rubber)]:
    block(body,m,(0,0,z),(w,d,.61),.88,32)


for a in (-1,1):
    y=a*10.35
    shoulder=A([0,y,17])
    elbow=A([1.38,a*13.55,6.52])
    wrist=A([9.36,a*9.92,1.98])
    arm=bone('arm'+str(a),body,shoulder)
    fore=bone('elbow'+str(a),arm,elbow)
    hand=bone('hand'+str(a),fore,wrist)
    if a==-1: bone('tag_weapon',hand,(10,-9.45,1.6))
    oval(arm,rubber,(0,y,17.57),(4,4.18,4.65),24)
    tube(arm,skin,shoulder,elbow,3,24,1,[(0,.78),(.18,1.15),(.38,1.04),(.57,1.07),(.7,1),(.86,.79),(1,.72)])
    oval(arm,skin,(2.23,11.96*a,11.96),(2.3,2.49,3.79),22,12)
    oval(arm,skin,(-.98,12.55*a,11.68),(2.32,2.39,3.98),20,10)
    oval(arm,skin,(.47,11.63*a,14.38),(3.56,3.64,3.13),22)
    oval(fore,skin,elbow,(2.32,2.37,2.45),18)
    tube(fore,skin,elbow,wrist,2.46,26,1,[(0,.85),(.12,1.02),(.29,1.1),(.46,1.07),(.71,.83),(1,.64)])
    def armpos(t): return elbow+(wrist-elbow)*t
    for t in [.65,.725,.8,.875,.95]:
        tube(fore,edge if t<.67 else cloth,armpos(t),armpos(t+.092),2.35-.9*(t-.65),16)
    tube(fore,hide,armpos(.78),armpos(.89),2.39,20)
    block(fore,iron,armpos(.81)+[1,1.71*a,.54],(1.18,.45,.92))
    # Layered bells with a rolled rim and inset bronze band
    def tilt(v):
        v[:,:,2]-=(v[:,:,1]-y)*a*.27
    for z,w,d,h,m in [(15.53,4.37,4.67,1.37,rubber),(16.44,4.89,5.02,1.31,iron),(17.48,5.17,5.23,.54,edge)]:
        block(arm,m,(0,y,z),(w,d,h),.71,32,warp=tilt)
    loft(arm,iron,[(z,w,d,0,y) for z,w,d in [(17.44,5.12,5.33),(17.78,5.35,5.56),(18.46,5.29,5.43),
        (19.63,5.03,5.07),(20.8,4.48,4.58),(21.89,3.67,3.73),(22.57,2.73,2.98),(23.13,1.08,1.24)]],36,.76,warp=tilt)
    block(arm,brass,(0,y,18.64),(5.31,5.47,.125),.76,36,warp=tilt)
    for u in (-1,0,1):
        stud(arm,5.32-abs(u)*.39,y+u*2.48,18.18-u*a*.67,.23)
    tube(arm,rubber,(0,y+a*4.73,18.63),(0,y+a*5.24,18.63),1.78,24)
    tube(arm,edge,(0,y+a*5.1,18.63),(0,y+a*5.4,18.63),1.34,8)
    tube(arm,iron,(0,y+a*5.3,18.63),(0,y+a*5.48,18.63),.93,8)
    # Palm, overlapping fingers, thumb and knuckle guards
    block(hand,hide,(10.35,a*9.27,.97),(1.83,1.73,2.03),.68,20)
    for k in range(4):
        z=2.32-k*.91
        x=11.71-.15*k
        tube(hand,hide,(x,a*10.32,z),(x+.4,a*8.44,z-.08),.53,12)
        tube(hand,hide,(x+.4,a*8.44,z-.08),(x-.41,a*7.78,z-.35),.49,12)
        oval(hand,iron,(x+.27,a*10.26,z),(.56,.48,.44),10,6)
    tube(hand,hide,(9.94,8.22*a,2.38),(11.16,7.55*a,1.46),.78)
    block(hand,iron,(10.11,a*10.89,1.21),(1.16,.44,1.39),.55)
    for k in range(3):
        block(hand,edge,(10.22,a*11.27,.54+k*.6),(.74,.11,.08),.55,8)

part='h_head'
# Face sculpt. Recess the orbits and push out the cheekbones, muzzle and chin.
def face(v):
    x,y,z=np.moveaxis(v,-1,0)
    def falloff(w,h,d,r):
        return np.exp(-((abs(y)-w)/d)**2-((z-h)/r)**2)
    x+=np.clip(x/3,0,1)*(-.42*falloff(1.38,27.03,.88,.55)+.29*falloff(1.69,26.19,.76,.49)
        +.27*falloff(.45,24.81,1.24,.53)+.34*falloff(.37,23.12,1.42,.46)+.26*falloff(1.53,27.75,1.19,.53))
profile=A([(22.19,1.16,1.26,2.53),(22.57,2.18,1.89,1.86),(23.31,2.91,2.58,1.03),
    (24.27,3.22,2.86,.86),(25.39,3.51,3.08,.55),(26.27,3.74,3.36,.48),
    (27.04,3.78,3.29,.4),(28.45,3.87,3.43,.36),(30.57,3.17,3.22,.02),(31.36,2.21,2.31,0)])
loft(head,skin,[(z,*(np.interp(z,profile[:,0],r) for r in profile[:,1:].T)) for z in np.linspace(22.19,31.36,44)],64,.74,warp=face)
# Angular broken nose with lateral nostrils
loft(head,skin,[(25.19,.35,.24,4.31),(25.35,.59,.72,4.41),(25.65,.61,.68,4.53),
    (25.92,.52,.51,4.44),(26.86,.46,.37,4.12),(27.75,.44,.47,4.02)],22,.74)
for a in (-1,1):
    oval(head,shade,(4.75,a*.45,25.36),(.18,.22,.135),12,7)
    def brow(v):
        v[:,:,2]+=.23*(abs(v[:,:,1])-1.32)
        v[:,:,0]-=.33*(abs(v[:,:,1])-1.32)
    oval(head,shade,(3.94,a*1.37,27.01),(.32,.98,.49),22,10,.85,brow)
    oval(head,white,(4.09,a*1.37,27),(.23,.69,.226),22,9,.84,brow)
    oval(head,iron,(4.32,a*1.32,27.02),(.065,.226,.224),18,9,1,brow)
    oval(head,black,(4.38,a*1.32,27.03),(.037,.118,.16),14,7,1,brow)
    oval(head,white,(4.41,a*1.26,27.11),(.032,.049,.049),8,5,1,brow)
    oval(head,skin,(4.02,a*1.41,27.65),(.52,1.34,.45),24,10,.82,brow)
    oval(head,hide,(4.42,a*1.43,27.39),(.16,1.14,.145),22,8,.8,brow)
    oval(head,skin,(4.02,a*1.54,26.57),(.29,.91,.24),18,8,1,brow)
    tube(head,shade,(4.38,.78*a,25.29),(4.02,1.47*a,24.18),.086,8)
    tube(head,stubble,(3.92,1.52*a,24.05),(3.76,1.43*a,23.56),.14,9)
def frown(v):
    v[:,:,2]-=.12*v[:,:,1]**2
    v[:,:,0]-=.138*v[:,:,1]**2
oval(head,lip,(4.22,0,24.56),(.19,1.41,.27),26,10,.62,frown)
oval(head,black,(4.36,0,24.57),(.087,1.29,.129),20,7,.67,frown)
oval(head,shade,(4.18,0,24.21),(.23,1.07,.18),18,8,1,frown)
oval(head,stubble,(3.93,0,23.22),(.43,1.33,.64),24,10,.63,frown)
# Helmet: rear cowl, ear covers, flared cheek guards, brow and center ridge
block(head,rubber,(-1.59,0,26.98),(3.05,4.16,4.49),.72,28)
loft(head,iron,[(28,4.86,4.58),(28.54,5.01,4.67),(29.8,4.96,4.54),(31.23,4.21,4.12),
                 (32.13,3.51,3.44),(32.77,2.54,2.54),(33.16,1.37,1.39)],36,.82)
block(head,edge,(0,0,32.87),(2.89,.67,.45),.62,20)
block(head,rubber,(3.95,0,28.31),(1.26,3.94,.52),.44,26)
def peak(v):
    v[:,:,0]-=.072*v[:,:,1]**2
    v[:,:,2]+=.045*v[:,:,1]**2
block(head,gold,(4.56,0,28.99),(1.06,4.36,1.03),.33,32,warp=peak)
for a in (-1,1):
    tube(head,iron,(-.38,a*3.33,26.79),(-.38,a*4.86,26.79),2.34,24)
    tube(head,edge,(-.38,a*4.79,26.79),(-.38,a*5,26.79),1.64,12)
    tube(head,iron,(-.38,a*4.93,26.79),(-.38,a*5.15,26.79),1.21,12)
    for k in (-1,0,1):
        block(head,rubber,(-.42,5.14*a,26.79+k*.47),(.73,.12,.124),.43,10)
    block(head,rubber,(1.59,a*3.18,26.16),(1.76,1.02,3.58),.38)
    loft(head,gold,[(z,w,d,x,y*a) for z,w,d,x,y in [
        (22.7,.71,.41,2.82,2.36),(23.02,1.12,.59,2.58,2.42),(25.07,1.7,.78,1.91,3.33),
        (26.44,1.64,.85,1.76,3.62),(28.38,2.02,.91,1.87,3.73),(29.57,1.93,.78,1.98,3.61)]],20,.44)
    stud(head,3.76,a*3.61,28.31,.27,iron)
    for k in (0,1):
        tube(head,iron,(2.02,a*(3.55+.26*k),24.03+k*.53),(3.49,a*(3.21+.26*k),23.88+k*.53),.117,8)
    tube(head,iron,(5.62,a*.09,28.47),(5.4,a*1.41,29.47),.145,10)
    stud(head,5.12,a*2.46,29.29,.16,edge)

for name,items in geo.items():
    print(name,sum(len(q[1]) for q in items),sum(len(q[4]) for q in items))
