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


import subprocess
# Surface coordinates on the artist's turnaround. All rig positions are in game units.
def game(u,v,d):
    return np.stack([d,u-410,618-v],-1)/18
def bone(name,parent,u,v,d=0):
    bones[name]=(parent,game(u,v,d))
    return name
bones={}
pel=bone("pelvis",None,410,517)
waist=bone("tag_torso",pel,410,428)
body=bone("spine",waist,410,323)
neck=bone("tag_head",body,410,150,7)
head=bone("skull",neck,410,99,13)
geo={n:[] for n in ("l_legs","u_torso","h_head")}
def power(a,p): return np.sign(a)*abs(a)**p
def bell(a,c,w): return np.exp(-((a-c)/w)**2)
def shell(j,rows,n=24,steps=2,p=.9,shape=None,uv=None,blend=None,anchor=None):
    # Heights, lateral centers, half widths, sagittal radii and depth offsets.
    rows=A([list(r)+[0]*(5-len(r)) for r in rows])
    span=np.linspace(0,len(rows)-1,(len(rows)-1)*steps+1)
    yy,xx,ww,rr,dd=[np.interp(span,np.arange(len(rows)),r)[:,None] for r in rows.T]
    angle=np.arange(2*n)[None,:]*pi/n-pi/2
    s=power(np.sin(angle),p); c=power(np.cos(angle),p)
    x=xx+ww*s; y=yy+0*s; depth=dd+rr*c
    if shape: shape(x,y,depth,s,c)
    # Turn the final chin rings back under the jaw toward the neck
    # socket. This underside moves with the head during segmented aim.
    if j==head:
        q=np.clip((yy-155)/6,0,1)
        depth-=q*q*(25-9*c)
        x+=q*q*10*s
        y+=q*q*(10-5*c)
    # Flat ends close under adjacent shells.
    v=game(x,y,depth)
    normal=unit(np.cross(np.gradient(v,axis=0),np.roll(v,-1,1)-np.roll(v,1,1)))
    if anchor and anchor.startswith("pad"):
        # Round the top seam into the cap, leaving the underside hard.
        normal[0]=unit(normal[0]+[0,0,1.6])
    for back in (0,1):
        cols=(np.arange(n+1)+back*n)%(2*n)
        verts=v[:,cols].reshape(-1,3)
        normals=normal[:,cols].reshape(-1,3)
        k=(np.arange(len(span)-1)[:,None]*(n+1)+np.arange(n)).reshape(-1,1)
        faces=np.vstack((k+[0,n+1,1],k+[1,n+1,n+2]))
        # Use the projected painted surface for each hemisphere, easing the tangent
        # of the projection as the surface rolls around the sides.
        u=xx+(x[:,cols]-xx)*.9
        if j.startswith(("thigh","shin")): u=xx+(x[:,cols]-xx)*.78
        t=y[:,cols].copy()
        if uv: u,t=uv(u,t,s[:,cols],c[:,cols],back)
        if j.startswith("arm") and yy[0,0]<220:
            sign=np.sign(xx[0,0]-410)
            u=410+sign*(152+26*s[:,cols]+(t-204)*.19)
            t=np.maximum(t,175)
        if j.startswith("hand") and uv:
            u=410+np.sign(xx[0,0]-410)*(232+s[:,cols]*8); t=np.clip(t,521,577)
        if j.startswith("ankle"):
            u=410+np.sign(xx[0,0]-410)*np.clip(abs(u-410),107+np.clip((t-980)/4,0,14),149)
        if j.startswith("thigh") and uv:
            u=410+np.sign(xx[0,0]-410)*(134+6*s[:,cols]+np.clip((t-550)*.14,0,14))
            t=np.minimum(t,646)
        if j=="spine" and yy[0,0]==105: u=410+s[:,cols]*30+0*t; t=np.clip(t,162,204)

        if back: u=1446-u
        tex=np.stack(np.broadcast_arrays(u/1448,t/1086),-1).reshape(-1,2)
        w=np.zeros((len(verts),len(bones)+24))
        w[:,list(bones).index(anchor or j)]=1
        if blend:
            other,at,r=blend
            b=np.clip(.5+(618-verts[:,2]*18-at)/(2*r),0,1)
            w[:,list(bones).index(j)]=1-b
            w[:,list(bones).index(other)]=b
        geo[part].append([verts,normals,tex,faces,w])
    for i,sgn in [(0,1),(-1,-1)]:
        q=v[i]; mid=q.mean(0)
        faces=np.stack([np.arange(2*n),np.roll(np.arange(2*n),-1),np.full(2*n,2*n)],1)[:,::sgn]
        normals=np.tile([0,0,sgn],(2*n+1,1))
        if i==0 and j==body and yy[0,0]==137:
            # The collar slopes toward the chest. Match its cut plane.
            normals=np.tile(unit(A([.58,0,1])),(2*n+1,1))
        if i==0 and anchor and anchor.startswith("pad"):
            normals=normals.astype(float)
            normals[:-1]=normal[0]
        tex=np.tile(geo[part][-2 if i==0 else -3][2][i*(n+1)+n//2],(2*n+1,1))
        w=np.tile(geo[part][-2 if i==0 else -3][4][i],(2*n+1,1))
        geo[part].append([np.vstack([q,mid]),normals,tex,faces,w])

def patch(u0,v0,u1,v1):
    return lambda u,t,s,c,b:(u0+(s+1)*(u1-u0)*.5, v0+(t-t.min())*(v1-v0)/max(1,np.ptp(t)))
def plate(j,u,v,d,w,h,r,p=.42,angle=0,uv=None,n=10):
    def tilt(x,y,z,s,c):
        y+=angle*(x-u)
    shell(j,[(v+h*t,u,w*f,r*f,d) for t,f in [(-1,.82),(-.87,1),(.87,1),(1,.82)]],n,1,p,tilt,uv)

part="h_head"
def face(x,y,d,s,c):
    x-=4
    a=np.abs(x-406)
    front=np.maximum(c,0)
    # Brow ridge, eye sockets, zygoma, nose bridge, nares, lips, chin.
    # Broad transitions under direct light. The portrait already carries
    # the eyelid and lip creases, so only sculpt the underlying volumes.
    d+=front*(2.4*bell(a,20,19)*bell(y,83,9)-1.8*bell(a,21,12)*bell(y,94,8)
        +2.8*bell(a,27,14)*bell(y,105,11)+8*bell(a,0,9)*bell(y,101,17)
        +7*bell(a,0,10)*bell(y,111,8)+3*bell(a,8,5)*bell(y,112,4)
        -1.5*bell(a,15,6)*bell(y,120,8)+2.5*bell(a,0,18)*bell(y,124,7)
        +1.5*bell(a,0,15)*bell(y,131,4.5)+7*bell(a,0,22)*bell(y,146,12))
    y+=np.maximum(0,y-128)*.04*(1-c)
def faceuv(u,t,s,c,b):
    if b: return 406+s*19,36+t*.1
    return 3072+np.arcsin(np.clip(s,-1,1))*360,t*8
shell(head,[(57,410,42,44,18),(81,410,52,53,18),(92,410,51,54,17),(106,410,51,55,17),
 (115,410,49,55,17),(122,410,47,55,18),(128,410,46,55,18),(136,410,45,54,17),
 (146,410,42,49,21),(155,410,33,40,28),(161,410,19,18,44)],64,6,.9,face,faceuv)

# Meridian sections from the visor lip around to the occipital seam.
# Each row specifies the aperture, temple break, maximum breadth and nape.
keys=A([
# y  opening  depth    bevel x/depth   width  rear depth  nape y
[20,0, 1,  1, 0, 1,-1,20],
[21,0,24, 14,14,20,-25,21],
[25,0,42, 26,26,34,-44,25],
[31,0,57, 35,36,44,-57,31],
[40,0,69, 42,42,51,-68,40],
[52,0,79, 49,47,57,-76,52],
[58,0,81, 52,48,59,-78,58],
[60,0,86, 54,49,60,-79,60],
[70,0,89, 55,51,62,-80,70],
[79,0,91, 56,52,63,-80,79],
[84,0,89, 56,53,64,-80,84],
[85,14,88,56,53,64,-80,85],
[79,34,75,56,53,64,-80,86],
[82,38,69,56,52,64,-80,88],
[91,41,60,57,47,65,-79,94],
[106,42,57,56,45,64,-76,105],
[113,41,59,56,48,63,-74,112],
[120,36,64,54,53,62,-73,118],
[131,26,72,47,64,60,-70,125],
[135,25,73,45,64,59,-70,127],
[151,24,68,40,59,55,-69,131],
[156,24,66,38,56,53,-68,133],
[158,25,63,37,54,51,-65,134]])
def casing(v,t):
    y,x,d,h,e,w,r,z=[np.interp(v,np.arange(len(keys)),a) for a in keys.T]
    a=np.minimum(t/.32,1)
    b=np.clip((t-.32)/.34,0,1)
    c=np.maximum((t-.66)/.34,0)
    X=x+(h-x)*a+(w-h)*np.sin(b*pi/2)-w*(1-np.cos(c*pi/2))
    D=d+(e-d)*a**1.75-e*b+r*np.sin(c*pi/2)
    Y=y+(z-y)*np.clip((t-.16)/.65,0,1)
    Y-=4*bell(v,10,2.2)*bell(X,34,14)
    # Ease the arch into the temples without folding the side wall.
    cross=np.interp(v,[0,9,10,11,12,13,14,22],[20,76,78,80,82,85,91,158])
    a=np.clip((v-8)/1,0,1)*np.clip((15-v)/1,0,1)*np.clip(t/.28,0,1)
    Y+=a*(cross-y)
    # Slight return on the rim and recessed channels along the jaw.
    X+=1.3*bell(t,.04,.025)*np.clip(v-12,0,1)
    return X,Y,D
def rear_crown(points):
    # Work in turnaround coordinates. Keep the brow, apex and widest
    # section fixed, filling the two rear corners above the temples.
    x,y,z=points.T*18
    u=(y+4)/65
    v=np.maximum(0,(z-527)/71)
    w=np.clip((43-x)/43,0,1)
    a=.48*w*w*(3-2*w)
    return np.stack([x,y+65*a*u*(1-u*u)*v*v,z+71*a*u*u*v*(1-v*v)],1)/18

def casing_mesh(sign):
    V,T=np.meshgrid(np.linspace(0,22,45),np.linspace(0,1,65),indexing='ij')
    x,y,d=casing(V,T)
    outer=game(406+sign*x,y,d)
    inside=game(406+sign*x*.83,9+.96*y,d*np.where(d>0,.54,.86))
    m,n=T.shape
    ix=np.arange(m*n).reshape(m,n)
    i=ix[:-1,:-1].reshape(-1,1)
    f=np.vstack((i+[0,n,1],i+[1,n,n+1]))
    rim=np.r_[ix[10:,0],ix[-1,1:]]
    j,k=rim[:-1],rim[1:]
    l=m*n
    f=np.vstack([f,f[:,::-1]+l])[:,::sign]
    # Split liner edge UVs so the thickness has its own dark leather strip.
    ids=np.arange(len(j))*2+l*2
    f=np.vstack([f,np.vstack([ids+[i] for i in [2,0,1]]).T[:,::sign],np.vstack([ids+[i] for i in [2,1,3]]).T[:,::sign]])
    v=np.concatenate((outer,inside)).reshape(-1,3)
    v=np.vstack([v,v[np.stack([rim,rim+l],1).ravel()]])
    # Deform the liner and split rim together with the outer shell.
    # Keep casing() unchanged so the atlas still samples the same pixels.
    v=rear_crown(v)
    normals=np.zeros_like(v)
    for a in range(3):
        p,q,r=v[f[:,a]],v[f[:,(a+1)%3]],v[f[:,(a+2)%3]]
        np.add.at(normals,f[:,a],unit(np.cross(q-p,r-p)))
    weights=np.zeros((len(v),32));weights[:,list(bones).index(head)]=1
    uv=np.stack([32+T*2176,1560+V*62],-1).reshape(-1,2)
    geo[part].append([v,unit(normals),np.vstack([uv,uv,np.stack([2240+np.arange(len(rim)*2)%2*100,1560+np.arange(len(rim)*2)//2*12],1)])/[1448,1086],f,weights])
for sign in (-1,1): casing_mesh(sign)

def bake_head(base):
    portrait=source("portrait.png",1254,1254)
    side=base[:,1448:2472]
    def sample(img,u,v):
        return img[np.clip(v.astype(int),0,img.shape[0]-1),np.clip(u.astype(int),0,img.shape[1]-1)]
    def blend(a,b,f):
        f=np.clip(f,0,1)[...,None]
        return a*(1-f)+b*f
    y,s=np.ogrid[:1370, -580:580]
    y=y/8
    angle=abs(s)/360
    width=np.interp(y,[81,105,114,132,155,161],[51,51,49,45,33,19])
    x=np.sign(s)*np.sin(angle)*width
    v=np.interp(y,[75,93,112,127,146,161],[485,589,756,890,1074,1180])
    u=627+8.65*x
    a=sample(portrait,u,v)
    sy=np.interp(y,[79,93,112,127,145,161],[612,705,864,990,1120,1220])
    sx=142+(angle-.49)*290
    b=sample(side,np.minimum(sx,np.interp(y,[80,100,113,132,161],[315,370,350,198,210])),sy)
    base[:1370,2492:3652]=blend(a,b,(angle-.52)/.36)
    for off in range(1536,2950,64):
        v,t=np.ogrid[off:off+64,:2240]
        v=np.clip((v-1560)/62,0,22)
        t=np.clip((t-32)/2176,0,1)
        X,Y,D=casing(v,t)
        u=627+X*8.05
        py=np.interp(Y,[20,58,84,113,133,158],[5,357,551,794,997,1198])
        py=np.where(v>=12,np.minimum(py,480+(v-12)*72),py)
        front=sample(portrait,u,py)
        sy=(Y-21)*8.06+142
        sx=(91-D)*6.02
        # Keep the profile sample inside the leather shell.
        sx=np.minimum(sx,np.interp(sy,[142,210,300,460,640,810,1080],[570,700,815,936,994,952,910]))
        sx=np.maximum(sx,np.interp(sy,[142,210,300,470,620,699,887,1090,1250],[562,305,178,70,16,443,413,235,318]))
        # The edge follows the opening on the side sheet. Parameterise
        # by distance along the cheek instead of clamping an entire band.
        edge=np.interp(sy,[555,610,640,708,875,914,1088,1245,1285],[282,384,412,448,414,399,245,316,342])
        far=np.interp(sy,[555,710,920,1070,1280],[957,984,913,902,825])
        amount=np.clip((v-11)/2,0,1)
        sx=sx*(1-amount)+amount*(edge+(far-edge)*np.minimum(1,(t/.68)**1.39))
        sy=np.minimum(sy,1290-np.minimum(1,t/.66)*226)
        flank=sample(side,sx,sy)
        back=sample(base,1039+X*.68,27+(Y-20)*.88)
        grain=sample(side,743+np.mod(t*850,147),712+Y*1.48).astype(float)
        back=np.clip(back*.84+grain*.36-10,0,255)
        panel=blend(front,flank,(t-.21+.225*np.clip((v-11)/2,0,1))/.115)
        panel=blend(panel,back,(t-.64)/.085)
        base[off:off+64,:2240]=panel
    base[1536:2950,2240:2350]=np.tile(side[690:892,760:870],(7,1,1))*.48

part="u_torso"
shell(body,[(105,408,42,43),(140,408,47,51),(161,408,49,51),(187,409,62,65),(223,410,95,68)],26,3)
# Retain the atlas reference separately so this fit does not repack
# the other shells or move the paint mask on the existing textures.
neck_chart=geo[part][:4]
geo[part].clear()
shell(body,[(110,409,11,14,12),(115,409,22,25,12),(123,409,29,36,13),
    (132,409,34,40,9),(142,409,36,40,9),(152,409,36,40,9),
    (161,409,36,40,9),(170,409,37,41,9),(179,409,38,42,8),
    (189,409,42,45,6),(199,410,47,50,5),(211,410,57,55,4),
    (223,410,71,60,3)],26,1)
def collar(x,y,d,s,c):
    y+=np.maximum(c,0)*61
    d-=12
shell(body,[(137,410,74,79),(145,410,88,85),(153,410,86,82),(174,410,74,76),
            (194,410,81,69)],30,2,.86,collar,lambda u,t,s,c,b:((1037 if not b else 409)+s*55,np.clip(146+(t-137)*.29,146,167)))
def torso(x,y,d,s,c):
    a=abs(x-410)
    d+=c*(9*bell(a,52,42)*bell(y,264,42)-4*bell(a,0,8)*bell(y,270,45))
    y+=(a/130)**1.5*bell(y,345,43)*34
shell(body,[(171,410,85,48),(186,410,121,62),(205,410,153,76),(235,410,148,89),(270,410,137,97),
 (278,410,135,99),(284,410,134,91),(318,410,132,89),(338,410,124,86),(344,410,120,86),(349,410,116,77),
 (379,410,113,72),(412,410,110,72),(445,410,108,74)],40,3,.79,torso)
# Articulated abdominal plates
for k in range(3):
    z=348+23*k
    shell(body,[(z,410,107,77),(z+4,410,111,81),(z+20,410,107,81),(z+23,410,104,75)],26,1,.69,
          lambda x,y,d,s,c:y.__isub__(14*s*s))
plate(body,477,259,97,11,49,6)
plate(body,464,252,107,31,11,8)
for a in [-1,1]:
    shell(body,[(z,410+a*u,15,d,dx) for z,u,d,dx in [
        (171,91,26,39),(192,83,21,56),(226,74,17,77),(262,71,13,90),(296,69,12,85),
        (322,74,10,77),(361,86,10,59),(405,106,10,38)]],10,2,.38,
        uv=None if a<0 else patch(470,175,489,208))
    # Raised crossed leather yokes on back
    shell(body,[(z,410+a*u,16,9,dep) for z,u,dep in [(178,94,-51),(212,64,-78),(266,0,-100),
        (316,-57,-88),(372,-101,-53)]],9,3,.49,uv=lambda u,t,s,c,b:(u,t) if b else (1446-u,t))
plate(body,336,284,97,18,8,6,angle=-.16)
part="l_legs"
shell(pel,[(408,410,103,65),(431,410,121,76),(472,410,126,79),(507,410,138,81),
           (545,410,141,73),(569,410,121,59),(580,410,42,34)],32,3,.77)
shell(pel,[(422,410,126,81),(427,410,131,86),(463,410,132,87),(469,410,129,82)],32,2,.77)
plate(pel,423,446,88,27,22,7)
for x,y,w,h,d in [(285,460,20,37,41),(329,462,26,44,75),(497,468,28,51,77),(540,499,17,43,49)]:
    plate(pel,x,y,d,w,h,23,.53,.13)
    plate(pel,x,y-h*.51,d+21,w,h*.5,7,.5,.13)
    plate(pel,x,455,-d,w,36,15,.52,0,lambda u,t,s,c,b:(1446-u,t) if not b else (u,t))


for a in (-1,1):
    def X(w): return 410+a*w
    part='l_legs'
    thigh=bone('thigh'+str(a),pel,X(75),526)
    shin=bone('shin'+str(a),thigh,X(111),735,7)
    boot=bone('ankle'+str(a),shin,X(126),951)
    def pants(x,y,d,s,c):
        phase=y*.204+x*.044+2*c+np.sin(x/17+y*.12)
        strength=2+3*bell(y,695,32)+3*bell(y,813,31)
        r=strength*(np.sin(phase)+.35*np.cos(1.8*phase+3*s))
        x+=s*r;d+=c*r
        y+=5*np.sin(x*.063+y*.096)*bell(y,701,155)
    shell(thigh,[(z,X(x),w,r,d) for z,x,w,r,d in [
        (469,71,51,58,1),(510,72,69,73,0),(553,74,76,76,1),(592,80,74,76,3),
        (630,86,74,74,1),(659,92,69,70,4),(682,97,61,64,9),(709,102,68,67,10),
        (722,105,66,61,7),(740,110,49,53,7),(766,114,44,49,0),(782,116,53,56,-2),
        (810,118,63,68,-9),(831,118,57,59,-11),(851,119,42,48,-6)]],23,3,.87,pants,blend=(shin,735,48))
    for k in range(3):
        yy=547+49*k
        def shelltilt(x,y,d,s,c): y+=a*.44*(x-X(144))+6*s
        shell(thigh,[(yy+z,X(u),w,r,4) for z,u,w,r in [(-9,136,10,42),(-6,138,12,53),
            (25,146,13,56),(46,149,15,59),(49,149,13,58)]],14,2,.51,shelltilt,
            lambda u,t,s,c,b:(X(np.clip((t-540)*.09+134+a*s*7,126,151)),np.clip(t,550,675)))
    # Wrap and forged knee
    plate(shin,X(112),742,3,65,18,59,.73,angle=-.11*a,n=20)
    shell(shin,[(z,X(x),w,r,d) for z,x,w,r,d in [(689,108,24,15,61),(695,109,35,21,61),
        (710,109,44,28,63),(736,111,49,34,63),(762,113,45,30,60),(785,113,29,19,55),
        (791,114,21,11,54)]],21,2,.6,uv=lambda u,t,s,c,b:(u,t) if not b else (1446-u,t))
    shell(shin,[(z,X(x),w,r,d) for z,x,w,r,d in [(829,120,41,49,-9),(860,121,44,53,-7),
        (883,122,42,51,-6),(896,123,38,47,-5),(914,124,39,49,-5),(933,125,35,45,-1),
        (944,126,39,43,0),(962,127,38,44,0),(983,127,36,41,2)]],20,2,.82)
    plate(shin,X(123),877,0,46,12,56,.76,angle=-.083*a,n=16)
    def foot(x,y,d,s,c): x+=a*(d-30)*.116
    shell(boot,[(z,X(x),w,r,d) for z,x,w,r,d in [(930,125,30,37,0),(948,126,34,43,4),(966,126,37,57,12),
        (988,128,41,79,27),(999,129,44,96,38),(1012,130,44,105,46),(1027,130,46,106,46),
        (1032,130,48,107,46),(1046,130,48,109,46),(1050,130,45,106,46)]],22,2,.62,foot,
        lambda u,t,s,c,b:(X(127+(u-410-a*127)*a*.68+14*np.clip((t-973)/48,0,1)),np.minimum(t,1043)))
    part='u_torso'
    arm=bone('arm'+str(a),body,X(146),248)
    fore=bone('fore'+str(a),arm,X(201),364,-13)
    hand=bone('hand'+str(a),fore,X(235),493,23)
    if a<0: bone('tag_weapon',hand,X(236),523,38)
    def muscle(x,y,d,s,c):
        d+=c*(10*bell(y,320,29)*bell(s,.13*a,.69)+7*bell(y,396,31)*bell(s,-.1,.89))
        x+=a*(3*bell(y,349,14)-4*bell(y,306,27))
    shell(arm,[(z,X(x),w,r,d) for z,x,w,r,d in [(224,145,39,46,2),(251,155,58,59,0),
        (287,169,52,53,-1),(307,174,47,49,-5),(333,181,46,43,-8),(354,194,40,39,-11),
        (365,201,37,37,-13),(380,207,40,38,-10),(403,216,44,42,-6),(426,222,41,36,2),
        (452,227,34,30,12),(485,232,26,27,20),(503,235,25,24,23)]],24,3,.99,muscle,blend=(fore,364,36))
    for k in range(4):
        z=440+k*13
        plate(fore,X(224+k*3),z,6+5*k,40-k*2,10,40-k*2,.82,-.34*a+.13*sin(k*4),n=16)
    plate(hand,X(234),498,24,33,14,34,.75,-.14*a,n=16)
    shell(hand,[(z,X(u),w,r,d) for z,u,w,r,d in [(490,233,25,26,26),(509,234,29,32,30),
        (540,234,32,33,33),(559,236,26,34,38),(574,239,21,29,42)]],16,3,.73)
    for f in range(4):
        def fingeruv(u,t,s,c,b):
            return X(np.interp(t,[550,578,597,613],[240,240,230,212])+s*8),np.minimum(t,612)
        shell(hand,[(z,X(u+f*3),w,r,f*15+14+d) for z,u,w,r,d in [(550,234,12,9,0),(571,235,13,10,1),
            (589,225,12,10,1),(601,213,11,9,1),(610-2*f,204,8,8,2),(615-2*f,200,4,4,3)]],9,2,.86,uv=fingeruv)
    shell(hand,[(z,X(u),w,w,58) for z,u,w in [(516,217,12),(536,206,14),(552,198,11),(567,193,9),
            (572,191,5)]],12,2,uv=lambda u,t,s,c,b:(X(206+s*6),t))
    pad=bone('pad'+str(a),body,X(146),248)
    # Forged, offset shoulder scales. A flared edge follows two scallops.
    def bellshape(x,y,d,s,c):
        y+=a*(x-X(167))*.51+6*np.cos(s*4.7)+3*np.cos(s*10)
        d+=c*4*np.cos(s*5)
    for k in (1,0):
        shell(arm,[(z+42*k,X(u+8*k),w,r,0) for z,u,w,r in [(186,146,14,27),(192,149,32,54),
            (208,155,52,73),(230,160,66,85),(245,163,73,91),(260,166,79,96),
            (264,166,80,98),(269,166,78,93),(270,166,70,83)]],27,2,.77,bellshape,
            lambda u,t,s,c,b:(u,np.clip(t,173+40*k,266+45*k)),anchor=pad)
    def lip(x,y,d,s,c):
        y+=a*(x-X(190))*.44
        d+=c*8
    shell(arm,[(204,X(188),15,45),(218,X(190),23,69),(253,X(193),38,87),(264,X(194),41,86),
        (269,X(194),39,83)],16,2,.54,lip,lambda u,t,s,c,b:(u,np.clip(t,205,254)),anchor=pad)
for name,items in geo.items():
    print(name,sum(len(q[0]) for q in items),sum(len(q[3]) for q in items))


# Material bake
def source(name,w,h):
    b=subprocess.check_output(['ffmpeg','-v','error','-i',str(out/name),'-pix_fmt','rgb24','-f','rawvideo','-'])
    return np.frombuffer(b,np.uint8).reshape(h,w,3)

def bake():
    base=np.zeros((3072,3712,3),np.uint8)
    base[:1086,:1448]=source('kevlar.png',1448,1086)
    base[:1536,1448:2472]=source('profile.png',1024,1536)
    bake_head(base)
    y,x=np.ogrid[:3072,:3712]
    r,g,b=base.astype(np.float32).transpose(2,0,1)
    # Limit paint to the helmet, cuirass and tassets. Preserve exposed metal.
    q=np.where(x<720,x,1446-x)
    zones=((x>1447)|((y<161)&(abs(q-406)<71))|((y>171)&(y<385)&(abs(q-410)<130))|
           ((y>533)&(y<690)&(abs(q-410)>109)&(abs(q-410)<171)))
    sat=(g-b)/np.maximum(r-b,1)
    mask=zones*np.clip((sat-.39)*8,0,1)*np.clip((g-b-9)*.06,0,1)
    mask*=~(((x>1447)&(x<1860)&(y>675)&(y<1536))|(x>=2492))
    mask[y[:,0]>=1536]=np.clip((sat[1536:]-.43)*9,0,1)*np.clip((g[1536:]-b[1536:]-15)*.07,0,1)
    mask*=~((x<720)&(abs(q-406)<25)&(y>86)&(y<162))
    metal=(((y>163)&(y<419)&((abs(q-410)<127)|(y<292)))|((y>690)&(y<791)&(x<720))|(y<77)|(x>1447))
    metal &= (x<2492)&(y<1536)
    luminance=.3*r+.55*g+.15*b
    dv,du=np.gradient(luminance)
    normal=np.clip(np.stack((-du*.75+128,dv*.75+128,255-np.minimum(45,(du**2+dv**2)*.002)),2),0,255).astype(np.uint8)
    orm=np.stack((238+luminance*.06,179-metal*57+mask*15,6+metal*130-mask*100),2).clip(0,255).astype(np.uint8)
    neutral=np.zeros((*mask.shape,4),np.uint8)
    neutral[:,:,:3]=np.clip(base*(1-mask[:,:,None])+np.maximum(r,luminance)[:,:,None]*mask[:,:,None],0,255)
    neutral[:,:,3]=np.rint(mask*255)
    for name,tex in zip(['base','normal','orm','neutral'],[base,normal,orm,neutral]):
        (out/(name+'.png')).write_bytes(png(tex))
if __name__=='__main__':
    bake()


def quat(axis,deg):
    a=radians(deg)/2
    return [*(A(axis)*sin(a)),cos(a)]
def compose(q,r):
    u,v=A(q[:3]),A(r[:3])
    return [*(q[3]*v+r[3]*u+np.cross(u,v)),q[3]*r[3]-np.dot(u,v)]

def clip(name,N):
    loop=name.startswith(('LEGS_WALK','LEGS_IDLE','LEGS_BACK','LEGS_RUN','LEGS_SWIM','LEGS_TURN','TORSO_STAND'))
    speed=1.7 if 'IDLE' in name or 'STAND' in name else .68 if loop else .48
    rate=N/speed if loop else (N-1)/speed if N>1 else 10
    tracks={}
    for f in range(N):
        t=f/(N if loop else max(N-1,1))
        wave=sin(2*pi*t)
        def rot(j,axis,a):
            tracks.setdefault((j,'rotation'),[]).append(quat(axis,a))
        def shift(z,x=0):
            tracks.setdefault((pel,'translation'),[]).append([x,0,bones[pel][1][2]+z])
        if name.startswith('BOTH'):
            d=1 if 'DEAD' in name else t*t*(3-2*t)
            sign=1 if name[-1]=='2' else -1
            shift(-18*d,sign*4*d)
            rot(pel,[0,1,0],sign*d*90)
            rot(body,[1,0,0],(int(name[-1])-2)*22*d)
            for a in [-1,1]: rot('arm'+str(a),[1,0,0],a*d*32)
        elif name.startswith('TORSO'):
            action=sin(pi*t)
            if 'DROP' in name: action=t
            if 'RAISE' in name: action=1-t
            rot(body,[0,1,0],wave*1.8 if loop else -6*action)
            rot(neck,[0,0,1],wave*3)
            for a in [-1,1]:
                lift=0
                if 'GESTURE' in name and a==1: lift=-105*action
                elif 'ATTACK' in name: lift=-(22 if name.endswith('2') else 9)*action
                elif 'DROP' in name or 'RAISE' in name: lift=35*action
                # Bring both wrists toward the centre. The held prop's socket
                # is local to the right wrist and should follow torso pitch.
                upper=compose(quat([1,0,0],26 if a<0 else -64),
                              quat([0,1,0],-19 if a<0 else -47))
                yaw=quat([0,0,1],55 if a<0 else -62)
                wrist=compose(yaw,quat([0,1,0],-89 if a<0 else -72))
                elbow=compose([-upper[0],-upper[1],-upper[2],upper[3]],wrist)
                tracks.setdefault(('arm'+str(a),'rotation'),[]).append(
                    compose(quat([0,1,0],lift+wave),upper))
                tracks.setdefault(('fore'+str(a),'rotation'),[]).append(elbow)
                if a<0:
                    tracks.setdefault(('tag_weapon','rotation'),[]).append(
                        [-wrist[0],-wrist[1],-wrist[2],wrist[3]])
        else:
            crouch='CR' in name
            jump='JUMP' in name
            land='LAND' in name
            walk=any(k in name for k in ('WALK','RUN','SWIM','BACK','TURN'))
            swing=cos(2*pi*t)*(-1 if 'BACK' in name else 1)
            shift((-5.4 if crouch else 0)+(.28*wave if not walk else .85*abs(wave))-(1-t)*3.1*land)
            rot(waist,[0,1,0],(10 if crouch else 0)+(8 if walk else 1.6*wave))
            for a in [-1,1]:
                thigh=-a*swing*(32 if 'RUN' in name else 20) if walk else 0
                bend=0 if not walk else max(0,a*wave)*(51 if 'RUN' in name else 31)
                if crouch: thigh-=39; bend+=78
                if jump: thigh-=t*(24+15*a); bend+=t*42
                if land: thigh-=(1-t)*29; bend+=(1-t)*58
                rot('thigh'+str(a),[0,1,0],thigh)
                rot('shin'+str(a),[0,1,0],bend)
                rot('ankle'+str(a),[0,1,0],-thigh-.8*bend)
    return tracks,rate,loop

def glb():
    data=bytearray()
    doc=dict(asset=dict(version="2.0",generator="Wired Bastion"),scene=0,scenes=[dict(nodes=[0])],
             meshes=[],nodes=[dict(name="Rig",rotation=quat([1,0,0],-90),children=[1])],
             bufferViews=[],accessors=[],animations=[],images=[],textures=[])
    def add(key,x):
        doc[key].append(x)
        return len(doc[key])-1
    def view(blob):
        i=add("bufferViews",dict(buffer=0,byteOffset=len(data),byteLength=len(blob)))
        data.extend(blob);data.extend(bytes(-len(data)%4))
        return i
    def acc(arr,typ=None,dt='f',bounds=False):
        a=np.asarray(arr,dtype=dt)
        assert np.isfinite(a).all()
        k=typ or ('VEC'+str(a.shape[1]) if a.ndim>1 else 'SCALAR')
        desc=dict(type=k,bufferView=view(a.tobytes()),componentType={'f':5126,'H':5123,'B':5121}[dt],count=len(a))
        if bounds:
            desc.update(min=a.reshape(len(a),-1).min(0).tolist(),max=a.reshape(len(a),-1).max(0).tolist())
        return add('accessors',desc)
    for name in ['base','normal','orm']:
        add('textures',dict(source=add('images',dict(name=name,mimeType='image/png',bufferView=view((out/(name+'.png')).read_bytes())))))
    doc['materials']=[dict(name='Bastion',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),
        metallicRoughnessTexture=dict(index=2)),normalTexture=dict(index=1),occlusionTexture=dict(index=2))]
    ids={j:i+1 for i,j in enumerate(bones)}
    ib=[]
    for j,(parent,pos) in bones.items():
        m=np.identity(4);m[:3,3]=-pos
        # The common GLB armature root rotates both mesh data and bind poses.
        ib.append(m.T.reshape(-1))
        if parent: doc["nodes"][ids[parent]].setdefault("children",[]).append(ids[j])
        add("nodes",dict(name=j,translation=(pos-(bones[parent][1] if parent else 0)).tolist()))
    doc["skins"]=[dict(name="Bastion",joints=list(ids.values()),inverseBindMatrices=acc(ib,"MAT4"),skeleton=1)]
    for name,chunks in geo.items():
        v,n,uv=[np.concatenate([c[i] for c in chunks]) for i in range(3)]
        uv*=A([1448/3712,1086/3072])
        w=np.concatenate([c[4][:,:len(bones)] for c in chunks])
        j=np.argsort(-w,axis=1)[:,:4]
        weights=np.take_along_axis(w,j,axis=1)
        start=0;fs=[]
        for points,_,_,faces,_ in chunks:
            fs.append(faces+start);start+=len(points)
        f=np.concatenate(fs)
        normalsize=np.linalg.norm(n,axis=1)
        n[normalsize<.01]=[0,0,1]
        tang=np.zeros_like(n)
        a,b,c=f.T
        d1,d2=uv[b]-uv[a],uv[c]-uv[a]
        vec=(v[b]-v[a])*d2[:,1,None]-(v[c]-v[a])*d1[:,1,None]
        vec*=np.sign(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])[:,None]
        for k in (a,b,c):np.add.at(tang,k,unit(vec))
        tang-=n*(tang*n).sum(1)[:,None]
        sel=np.linalg.norm(tang,axis=1)<.001
        tang[sel]=np.cross(n[sel],np.eye(3)[np.argmin(abs(n[sel]),axis=1)])
        attrs=dict(POSITION=acc(v,bounds=True),NORMAL=acc(n),TANGENT=acc(np.c_[unit(tang),-np.ones(len(n))]),
                   TEXCOORD_0=acc(uv),JOINTS_0=acc(j,dt='B'),WEIGHTS_0=acc(weights))
        mi=add('meshes',dict(name=name,primitives=[dict(attributes=attrs,material=0,indices=acc(f.ravel(),dt='H'))]))
        doc['scenes'][0]['nodes'].append(add("nodes",dict(name=name,mesh=mi,skin=0,rotation=quat([1,0,0],-90))))
    clips={f'BOTH_{k}{i}':n for i in range(1,4) for k,n in [('DEATH',4),('DEAD',1)]}
    clips.update({'TORSO_'+k:n for k,n in zip("GESTURE ATTACK ATTACK2 DROP RAISE STAND STAND2".split(),[3,3,3,2,2,3,3])})
    clips.update({'LEGS_'+k:n for k,n in zip("WALKCR WALK RUN BACK SWIM JUMP LAND JUMPB LANDB IDLE IDLECR TURN".split(),[4,4,6,4,2,2,2,2,2,3,2,1])})
    for name,N in clips.items():
        tracks,fps,loop=clip(name,N)
        samp=[];channels=[]
        times=acc(np.arange(N)/fps,bounds=True)
        for (j,path),values in tracks.items():
            channels.append(dict(sampler=len(samp),target=dict(node=ids[j],path=path)))
            samp.append(dict(input=times,output=acc(values),interpolation='LINEAR'))
        add('animations',dict(name=name,samplers=samp,channels=channels,extras=dict(wiredFps=fps,wiredLoop=loop)))
    doc["buffers"]=[dict(byteLength=len(data))]
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    (out/'Bastion.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(data),len(js),b'JSON')+js+
                                 struct.pack('<I4s',len(data),b'BIN\0')+data)
    (out/'recipe.json').write_text(json.dumps(dict(units=1,meshOrder=list(geo),materialId='characters/bastion/models/bastion'),indent=2))
if __name__=='__main__': glb()
