# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Bastion. X forward, Z up, dimensions in Wired units."""
import numpy as np
from math import sin, cos, pi, radians
from pathlib import Path
import json, struct, zlib
out = Path("build/bastion/forge")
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
            +chunk(b"IDAT",zlib.compress(b''.join(b'\0'+r.tobytes() for r in rgb),1))+chunk(b"IEND",b""))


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
neck=bone("tag_head",body,410,167,7)
head=bone("skull",neck,410,99,13)
geo={n:[] for n in ("l_legs","u_torso","h_head")}
def power(a,p): return np.sign(a)*abs(a)**p
def bell(a,c,w): return np.exp(-((a-c)/w)**2)
# Coordinates in millimetre-like design units, y increasing downwards.
islands=[]
def patch(j,v,f,n,st,size,mat,blend=None):
    w=np.zeros((len(v),18))
    w[:,list(bones).index(j)]=1
    if blend:
        other,at,r=blend
        a=np.clip(.5+(618-v[:,2]*18-at)/(2*r),0,1)
        w[:,list(bones).index(j)]=1-a
        w[:,list(bones).index(other)]=a
    uv=np.zeros_like(st)
    geo[part].append([v,n,uv,f,w])
    islands.append((uv,st,size,mat))
def loft(j,mat,rows,N=36,p=.86,mod=None,blend=None,sub=1,caps=True):
    rows=A([list(r)+[0]*(5-len(r)) for r in rows])
    h=np.linspace(0,len(rows)-1,(len(rows)-1)*sub+1)
    y,x,w,r,d=[np.interp(h,np.arange(len(rows)),a)[:,None] for a in rows.T]
    t=np.linspace(-pi,pi,N+1)[None,:]
    s=power(np.sin(t),p); c=power(np.cos(t),p)
    X=x+w*s; D=d+r*c; Y=y+0*s
    if mod: mod(X,Y,D,s,c)
    v=game(410+X,Y,D)
    horiz=np.gradient(v,axis=1)
    horiz[:,0]=horiz[:,-1]=v[:,1]-v[:,-2]
    normals=unit(np.cross(np.gradient(v,axis=0),horiz))
    lengths=lambda a: np.linalg.norm(a,axis=-1)*18
    u=np.pad(np.cumsum(lengths(np.diff(v,axis=1)),axis=1),((0,0),(1,0)))
    width=u[:,-1].max()
    u=(u-u[:,-1:]*.5)/width+.5
    l=np.r_[0,np.cumsum(lengths(np.diff(v,axis=0)).mean(1))]
    st=np.stack([u,l[:,None]/l[-1]+0*u],2)
    if mat=='face':
        # One continuous portrait. Keep the eyes solely on the front.
        st[:,:,0]=.5+t/(2*pi)
        st[:,:,1]=Y/170
    i=(np.arange(len(h)-1)[:,None]*(N+1)+np.arange(N)).reshape(-1,1)
    f=np.vstack([i+[0,N+1,1],i+[1,N+1,N+2]])
    patch(j,v.reshape(-1,3),f,normals.reshape(-1,3),st.reshape(-1,2),(width,l[-1]),mat,blend)
    if caps:
        for a,sign in [(0,1),(-1,-1)]:
            q=v[a,:-1]
            b=np.vstack((q,q.mean(0)))
            f=np.stack([np.arange(N),np.roll(np.arange(N),-1),np.full(N,N)],1)[:,::sign]
            uv=b[:,[1,0]]*18
            size=np.ptp(uv,axis=0)
            patch(j,b,f,np.tile([0,0,sign],(N+1,1)),(uv-uv.min(0))/size,size,mat.split(':')[0] if mat!='face' else 'skin',blend)
def block(j,m,x,y,d,w,h,r,N=16,p=.32,mod=None):
    e=min(3,h*.38,w*.4,r*.4)
    loft(j,m,[(y-h,x,w-e,r-e,d),(y-h+e,x,w,r,d),(y+h-e,x,w,r,d),(y+h,x,w-e,r-e,d)],N,p,mod)
def rivet(j,x,y,d,r=3):
    block(j,'iron',x,y,d,r,r,r*.71,8,.84)
def mirror(a):
    return lambda x:a*x

part='h_head'
def anatomy(x,y,d,s,c):
    a=abs(x)
    def ridge(w,h,u,v):return bell(a,u,w)*bell(y,v,h)
    d+=np.maximum(0,c)*(7*ridge(19,5,20,84)-5*ridge(11,6,19,93)+6*ridge(11,8,28,105)
       +9*ridge(7,16,0,102)+9*ridge(9,6,0,111)+5*ridge(5,3,8,113)
       -3*ridge(4,7,14,120)+4*ridge(16,4,0,123)-2*ridge(16,1.6,0,127)
       +4*ridge(13,3,0,130)+9*ridge(21,9,0,146))
loft(head,'face',[(53,0,41,43,16),(80,0,51,54,18),(94,0,51,53,18),(108,0,50,54,18),
 (116,0,48,54,18),(125,0,46,54,19),(135,0,44,53,18),(145,0,42,50,21),
 (153,0,37,42,26),(159,0,27,28,36),(162,0,16,15,44)],96,.92,anatomy,sub=5)
def dome(x,y,d,s,c):
    y+=np.clip((y-32)/45,0,1)*(61*np.maximum(-c,0)**.85+9*s*s)
    d-=6*np.maximum(0,-c)
loft(head,'hide:helm',[(18,0,6,9),(19,0,20,29),(23,0,34,46),(30,0,45,59),(40,0,53,69),
 (53,0,58,74),(68,0,61,77),(78,0,62,78),(81,0,60,77)],72,.94,dome,sub=3)
def visor(x,y,d,s,c):
    d-=.0128*x*x
    y-=6*bell(abs(x),35,13)
    y+=4*bell(abs(x),54,7)
loft(head,'paint:brow',[(57,0,48,9,75),(59,0,52,13,75),(78,0,55,16,75),
 (84,0,53,14,75),(86,0,50,10,75)],60,.42,visor,sub=3)
# Deep return from the cheek opening around the ears to the occipital edge.
for a in [-1,1]:
    def jaw(x,y,d,s,c):
        x+=a*(-13*np.maximum(0,c)**3-35*np.maximum(0,-c)**2)
        y-=np.maximum(0,-c)*np.maximum(0,y-90)*.36
        d+=12*np.maximum(-c,0)
    loft(head,'hide',[(51,45*a,6,23,-4),(65,49*a,11,48,-7),(79,50*a,14,64,-5),
      (104,49*a,15,62,-6),(122,48*a,15,62,-7),(143,44*a,14,63,-8),(151,42*a,11,54,-10)],44,.68,jaw,sub=2)
    def guard(x,y,d,s,c):
        x+=a*(3*bell(y,68,14)+1.5*bell(y,124,8))
        d+=3*np.maximum(c,0)
        x-=a*(13*np.maximum(0,c)**2+3*np.maximum(-c,0))
        y-=np.maximum(0,-c)*np.clip((y-103)*.44,0,24)
    cheekrows=[(56,49*a,5,5,30),(60,50*a,9,19,32),(72,51*a,13,33,33),
        (81,52*a,14,34,34),(94,54*a,12,30,31),(111,54*a,11,28,33),
        (130,46*a,13,33,40),(136,44*a,14,32,42),(153,41*a,12,27,44),(157,40*a,10,24,45)]

    loft(head,'paint:vent',[(y,x,w+1,r,d+2) for y,x,w,r,d in cheekrows],40,.54,guard,sub=2)
    rivet(head,a*43,69,68,2.6)
    block(head,'iron',a*62,68,16,3,9,10,16,.74)
    block(head,'bronze',a*64,68,16,4,6,6,16,.93)

part='u_torso'
loft(body,'rubber',[(110,0,42,43),(151,0,53,58),(183,0,70,65),(209,0,83,69)],40)
def neckseal(x,y,d,s,c):
    y+=45*np.maximum(0,c)**1.6
    d-=10
loft(body,'hide:trim',[(128,0,69,74),(132,0,78,81),(142,0,82,84),(165,0,81,81),(190,0,89,77)],52,.87,neckseal)
def gorget(x,y,d,s,c):
    y+=30*np.maximum(0,c)**2*bell(y,155,49)
loft(body,'iron:trim',[(142,0,69,69),(145,0,75,75),(153,0,75,75),(156,0,73,73)],48,.91,gorget)
loft(body,'rubber:rib',[(150,0,70,66),(203,0,136,80),(254,0,155,94),(323,0,123,83),
 (390,0,101,70),(449,0,105,70)],48,.86,gorget)
def chest(x,y,d,s,c):
    y+=np.maximum(0,c)*(29*bell(y,171,44)+15*bell(y,310,26))
    d+=np.maximum(0,c)*(15*bell(abs(x),61,46)*bell(y,250,56)-3*bell(x,0,4))
loft(body,'paint:chest',[(167,0,97,73),(176,0,118,81),(207,0,151,94),(243,0,163,102),
 (269,0,156,101),(293,0,145,95),(308,0,136,91),(313,0,132,86)],72,.81,chest,sub=4)
for i in range(3):
    def flank(x,y,d,s,c): y+=15*np.maximum(0,c)**2
    loft(body,'iron:trim',[(z+i*31,0,w-i*9,r-i*4) for z,w,r in
      [(292,124,87),(300,133,94),(327,129,95),(335,124,91)]],44,.76,flank)
for a in [-1,1]:
    def strap(x,y,d,s,c): x+=a*(y-220)*.18
    for b in [-1,1]:
        loft(body,'leather:sew',[(156,a*95,16,25,b*38),(172,a*95,16,21,b*63),
         (201,a*95,15,10,b*83),(229,a*95,15,7,b*93),(273,a*95,15,6,b*91),
         (313,a*95,15,8,b*69),(348,a*95,13,10,b*46)],20,.42,strap)
        block(body,'iron',a*94,214,b*96,18,13,6)
        block(body,'leather',a*94,214,b*101,11,8,3)
        rivet(body,a*94,214,b*104)
    for y in [239,274,300]: rivet(body,a*15,y,109-(y-239)*.13)
for y in [239,274,300]:
    block(body,'bronze',0,y,104-(y-239)*.13,21,6,4)
# Buckled back yoke and sternum flange.
for a in [-1,1]:
    def yoke(x,y,d,s,c):
        y+=a*x*.34
    block(body,'leather:sew',a*49,217,-99,54,12,6,24,.41,yoke)
    rivet(body,a*68,240,-104,4)
block(body,'iron:trim',0,222,-105,18,21,6,20,.61)
part='l_legs'
loft(pel,'cloth',[(390,0,97,61),(443,0,123,75),(491,0,135,83),(520,0,116,71),(553,0,60,47)],44)
block(pel,'leather:sew',0,437,0,136,24,87,48,.77)
block(pel,'iron:trim',0,438,89,39,24,9)
block(pel,'hide',0,438,98,31,16,4)
for a in [-1,1]:
    rivet(pel,a*24,438,102)
    for b in [-1,1]:
        block(pel,'leather:sew',a*92,458,b*73,37,40,24)
        block(pel,'hide:sew',a*92,442,b*96,37,19,6)
        rivet(pel,a*92,453,b*102,5)
    block(pel,'hide:sew',a*138,465,0,21,40,33)
for a in [-1,1]:
    X=mirror(a)
    thigh=bone('thigh'+str(a),pel,410+X(75),526)
    shin=bone('shin'+str(a),thigh,410+X(111),735,7)
    boot=bone('ankle'+str(a),shin,410+X(126),951)
    def folds(x,y,d,s,c):
        phase=y*.19+3*s+2*c
        amp=1+3*bell(y,685,55)+1.7*bell(y,545,32)
        x+=s*amp*np.sin(phase)
        d+=c*amp*np.sin(phase)
    loft(thigh,'cloth:sew',[(y,X(x),w,r,d) for y,x,w,r,d in [(472,70,58,60,0),(516,78,74,76,2),
      (570,86,76,79,9),(615,93,68,71,10),(658,104,56,62,8),(704,110,54,53,9),
      (738,112,49,50,6),(760,114,42,45,3)]],44,.93,folds,(shin,733,41),sub=6)
    for y,x,w in [(552,84,79),(654,103,65)]:
        block(thigh,'leather:sew',X(x),y,9,w,12,w+3,32,.89)
        block(thigh,'iron',X(x-19),y,w+10,12,11,4)
    for i in range(3):
        def tasset(x,y,d,s,c):
            x-=a*22*c*c
            y+=8*c
        loft(thigh,'paint:trim',[(z+43*i,X(x+3*i),w,r,8) for z,x,w,r in
            [(511,144,10,47),(521,154,12,61),(560,161,13,62),(567,163,11,59)]],32,.62,tasset)
    loft(shin,'cloth:rib',[(692,X(110),45,48,4),(745,X(113),51,53,6),(798,X(119),53,51,0),(891,X(124),41,43,0)],32,.94,folds,(thigh,732,-39),sub=6)
    block(shin,'hide:sew',X(112),733,5,56,31,60,32,.82)
    loft(shin,'oxide:trim',[(y,X(113),w,r,d) for y,w,r,d in [(679,30,10,48),(693,49,23,52),(722,55,32,53),(752,50,27,55),(768,35,14,54)]],36,.7,sub=2)
    loft(shin,'hide:sew',[(758,X(116),51,53),(789,X(119),62,64),(830,X(122),59,61),
      (911,X(126),45,49),(966,X(126),48,53)],36)
    loft(shin,'iron:trim',[(y,X(x),w,r,d) for y,x,w,r,d in [(786,118,47,16,42),(802,119,53,25,47),
      (845,123,47,24,42),(926,126,34,16,37),(945,126,24,12,40)]],32,.65)
    for i in range(3):
        block(shin,'hide',X(113),713+12*i,84,29,2,2,16,.7)
    for y,w in [(802,66),(916,51)]:
        block(shin,'oxide:sew',X(122),y,3,w,12,w+6,36,.78)
        rivet(shin,X(122),y,w+9,5)
    loft(boot,'leather:sew',[(917,X(126),41,42),(950,X(126),52,60,6),(973,X(126),55,81,21),
     (994,X(126),58,97,34),(1022,X(126),60,102,36)],40,.62)
    loft(boot,'iron:trim',[(968,X(126),29,23,87),(978,X(126),54,47,93),
     (1005,X(126),61,61,90),(1025,X(126),58,53,91)],36,.62)
    for y,d,w in [(952,62,49),(965,79,52)]:
        block(boot,'hide:sew',X(126),y,d,w,7,17,24,.69)
    block(boot,'rubber:rib',X(126),1030,40,63,13,107,36,.52)

part='u_torso'
for a in [-1,1]:
    X=lambda x:410+a*x
    arm=bone('arm'+str(a),body,X(146),248)
    fore=bone('fore'+str(a),arm,X(201),364,-13)
    hand=bone('hand'+str(a),fore,X(235),493,23)
    if a<0: bone('tag_weapon',hand,X(236),523,38)
    def muscle(x,y,d,s,c):
        b=bell(y,307,39)
        d+=b*(13*bell(s,0,0.55)*np.maximum(0,c)-9*bell(s,.19*a,.58)*np.maximum(0,-c))
        d-=6*np.maximum(0,c)*bell(y-5*s,350,4)
        d+=5*np.maximum(0,c)*bell(y,319,16)*bell(s,0,.5)
        x+=a*(5*bell(y,272,33)+6*bell(y,397,30))*s*a
        d+=c*bell(y,382,35)*6*np.cos(3*s+a*(y-376)*.03)
    loft(arm,'skin',[(y,x*a,w,r,d) for y,x,w,r,d in [(215,156,43,46,1),(247,167,59,58,1),
      (280,179,55,53,2),(309,186,51,51,3),(333,194,43,45,-4),(358,202,36,36,-11),
      (371,207,35,40,-11),(393,214,40,46,-4),(421,222,38,42,6),(458,231,30,33,19),
      (494,236,26,28,28)]],52,.98,muscle,(fore,362,40),sub=5)
    def slope(x,y,d,s,c):
        y+=a*(x-171*a)*.38-8*c*c*np.clip((y-169)/40,0,1)
    for i in [1,0]:
        loft(arm,'iron:pauldron' if not i else 'hide:trim',
             [(y+i*32,(x+i*9)*a,w-i*6,r-i*8,0) for y,x,w,r in
              [(162,156,5,6),(168,159,36,45),(180,162,57,67),(202,168,73,84),
               (232,173,82,91),(246,175,84,93),(251,175,81,90)]],60,.78,slope,sub=4)
    for i in range(4):
        def wrap(x,y,d,s,c):y+=s*4*(-1)**i
        block(fore,'linen:sew',a*(224+3*i),432+i*12,9+i*4,40-i*2,9,45-i*3,28,.89,wrap)
    block(hand,'leather:sew',a*236,492,28,36,22,40,28,.86)
    block(hand,'bronze',a*236,492,67,13,12,5)
    for i in range(4):
        block(hand,'iron',a*264,542,14+i*16,6,10,7,12,.78)
    loft(hand,'hide:sew',[(503,235*a,29,32,30),(526,237*a,33,41,38),
           (549,235*a,31,41,42),(563,232*a,25,35,45)],28,.78,sub=2)
    for i in range(4):
        def curl(x,y,d,s,c):
            ang=np.clip((y-551)/48,0,1)*2.15
            rad=18+s*a*8.2
            x[:]=a*(222+rad*np.cos(ang))
            y[:]=552-i*1.4+rad*np.sin(ang)
        loft(hand,'leather:rib',[(551,240*a,8,8,18+i*17),(599,212*a,8,8,18+i*17)],16,.85,curl,sub=12)
    loft(hand,'leather',[(522,222*a,14,15,62),(542,210*a,14,16,73),(561,205*a,12,14,66),(568,204*a,9,10,59)],20,sub=2)
for k,g in geo.items():print(k,sum(len(c[0]) for c in g),sum(len(c[3]) for c in g))
print(len(islands),sum(w*h for _,_,(w,h),_ in islands))

palette={
 'paint':([220,148,32],145,6),'iron':([91,81,76],114,177),'bronze':([167,108,64],108,182),
 'oxide':([146,62,36],154,28),'cloth':([133,59,42],201,0),'hide':([56,39,33],166,0),
 'leather':([89,54,35],172,0),'skin':([175,112,82],176,0),'rubber':([35,31,30],200,0),
 'linen':([162,135,104],204,0),'face':([160,100,70],175,0)}
S=4096
def pack(scale):
    rect=[]
    for i,(_,_,(w,h),m) in enumerate(islands):
        W,H=(2150,1130) if m=='face' else (max(6,round(w*scale)),max(6,round(h*scale)))
        rect.append((H,W,i))
    x=y=line=0
    result=[]
    for H,W,i in sorted(rect,reverse=True):
        if x+W+12>S:x=0;y+=line;line=0
        if y+H+12>S:return
        result.append((x+6,y+6,W,H,i))
        x+=W+12;line=max(line,H+12)
    return result
def bake():
    for density in np.arange(1.65,1,-.025):
        tiles=pack(density)
        if tiles:break
    print('density',density)
    portrait=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(out/'portrait.png'),'-pix_fmt','rgb24','-f','rawvideo','-']),np.uint8).reshape(1254,1254,3)
    base=np.zeros((S,S,3),np.uint8)
    normal=np.full_like(base,[128,128,255])
    orm=np.full_like(base,[255,170,0])
    neutral=np.zeros((S,S,4),np.uint8)
    rng=np.random.default_rng(386)
    for x,y,W,H,i in tiles:
        uv,st,(w,h),name=islands[i]
        uv[:]=(st*[W-1,H-1]+[x+.5,y+.5])/S
        m,_,detail=name.partition(':')
        rgb,rough,metal=palette[m]
        v,u=np.mgrid[:H,:W]
        U=u/(W-1);V=v/(H-1)
        X=U*w;Y=V*h
        def noise(period):
            a,b=Y/period,X/period
            aa,bb=a.astype(int),b.astype(int)
            z=rng.normal(size=(aa.max()+2,bb.max()+2))
            a-=aa;b-=bb
            return (1-a)*((1-b)*z[aa,bb]+b*z[aa,bb+1])+a*((1-b)*z[aa+1,bb]+b*z[aa+1,bb+1])
        fine=rng.normal(size=(H,W))
        low=noise(23); mid=noise(5); grain=noise(1.75)
        edge=np.minimum(Y,h-Y)
        stripe=lambda d,size:np.exp(-(d/size)**2)
        mark=0*X
        relief=grain*.36+fine*.22
        paint=np.full_like(U,float(m=='paint'))
        shade=1+.085*low+.067*mid+.054*grain+.045*fine
        color=shade[:,:,None]*A(rgb)
        if m=='face':
            # Monotonic azimuth unwrap with a single eye pair. Fade to temple skin.
            theta=(U-.5)*2*pi
            t=170*V
            width=np.interp(t,[80,106,114,132,155,161],[51,51,49,45,33,19])
            fx=width*power(np.sin(theta),.92)
            fy=np.interp(t,[75,93,112,127,146,161],[493,589,756,890,1074,1180])
            limit=np.interp(t,[75,89,112,132,155],[260,325,305,201,190])
            coord=np.clip(8.7*fx,-limit,limit)
            pix=portrait[fy.astype(int),(627+coord).astype(int)]
            mix=(np.clip((limit-abs(coord))/48,0,1)*(abs(theta)<pi/2))[:,:,None]
            color=pix*mix+color*(1-mix)
            relief*=.3
        elif m=='skin':
            color=(.96+.043*low+.034*mid+.034*fine)[:,:,None]*A(rgb)
            color*= (1-.24*stripe(Y-65,40)-.18*stripe(Y-h+40,24))[:,:,None]
            relief*=.4
        elif m in ('cloth','linen'):
            weave=np.sin(3*X)*np.cos(3*Y)
            mark+=.044*weave+.05*np.sin(Y*.32+low*2)
            relief+=weave*.5
        if detail=='sew':
            dist=edge if h<w*.31 else np.abs(np.mod(X+w*.125,w*.25)-w*.125)
            mark+=-.45*stripe(dist-3,1.15)+.32*stripe(dist-5,1.2)*(np.sin((X if h<w*.31 else Y)*1.4)>0)
            relief-=2*stripe(dist-3,1)
        if detail=='rib':
            mark+=.12*np.sin(Y*.65)
            relief+=1.4*np.sin(Y*.65)
        if detail in ('helm','pauldron','trim','brow','chest','vent'):
            dist=h-Y if detail=='pauldron' else edge
            if detail=='helm':dist=abs(Y-h*.58-6*np.cos(2*pi*U))
            if detail=='chest':dist=np.minimum(abs(X-w*.5)+3,edge)
            if detail=='brow':
                cut=abs(abs(X-w*.5)-(.37*h+V*h*.72))
                mark-=.56*stripe(cut,1.4)*stripe(V-.5,.26)
                relief-=2.8*stripe(cut,1.5)*stripe(V-.5,.26)
            if detail=='vent':
                for z in [-1,1]:
                    for b in [-1,1]:
                        q=X-w*(.5+z*.18)+b*5
                        slot=np.exp(-((q+z*(Y-h*.8)*.55)/2.8)**6-((Y-h*.8)/9)**8)
                        mark-=slot*.95;relief-=slot*6;paint*=1-slot
            line=stripe(dist-5,1.4)
            relief-=line*4
            mark-=line*.61
            trim=dist<3.3
            color[trim]=shade[trim,None]*[148,105,69]
            paint[trim]=0
            if detail in ('pauldron','chest','trim') and w>160:
                radius=np.hypot(np.mod(X+20,40)-20,h-Y-12)
                stud=radius<3
                color[stud]=shade[stud,None]*[187,147,92]
                paint[stud]=0
                mark-=.56*stripe(radius-3.5,1)
                relief+=5*stripe(radius,2.6)
        if detail=='vent':
            bevel=abs(X-w*.5)-w*.28-2*np.sin(Y*.07)
            border=bevel>0
            color[border]=shade[border,None]*[81,57,43]
            paint[border]=0
            mark-=.56*stripe(abs(X-w*.5)-w*.28-2*np.sin(Y*.07),1.4)
        if m in ('paint','iron','oxide','bronze','hide','leather'):
            scratch=(abs(mid+.28*grain)<.061)&(low>.64)
            wear=(grain*.55+.49*mid+.32*fine+1.65*np.exp(-edge/4)>1.64)|scratch
            color[wear]=shade[wear,None]*([146,133,117] if m in ('paint','iron','oxide','bronze') else [96,67,47])
            paint[wear]=0
            relief-=wear*1.4
            metal=np.where(wear& (m in ('paint','oxide')),176,metal)
        color=np.clip(color*(1+mark[:,:,None]),0,255)
        dy,dx=np.gradient(relief)
        n=unit(np.stack([-dx,dy,np.full_like(dx,5)],2))*127+128
        values=np.stack([np.full_like(U,251),rough+mid*9+grain*6,metal+U*0],2)
        gray=np.max(color,axis=2,keepdims=True)
        albedo=color*(1-paint[:,:,None])+gray*paint[:,:,None]
        for target,src in [(base,color),(orm,values),(normal,n),(neutral,np.dstack((albedo,paint*255)))]:
            target[y-6:y+H+6,x-6:x+W+6]=np.pad(src.clip(0,255).astype(np.uint8),((6,6),(6,6),(0,0)),mode='edge')
    assert all(np.isfinite(uv).all() and uv.min()>0 and uv.max()<1 for uv,_,_,_ in islands)
    for title,arr in [('base',base),('normal',normal),('orm',orm),('neutral',neutral)]:
        (out/(title+'.png')).write_bytes(png(arr))
if __name__=='__main__':bake()


def quat(axis,deg):
    a=radians(deg)/2
    return [*(A(axis)*sin(a)),cos(a)]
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
                rot('arm'+str(a),[0,1,0],-44+lift+wave)
                rot('fore'+str(a),unit(A([0,1,a*.43])),-36)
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
