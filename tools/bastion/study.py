# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Local restoration of the original sculpt. Run with Blender Python."""
import sculpt as m
import numpy as np
from pathlib import Path
D=m.out=Path('build/bastion/study')
S=4096
ref=m.source('source.png',1448,1086)
face=m.source('face.png',1254,1254)
profile=m.source('profile.png',1024,1536)
base=np.zeros((S,S,3),np.uint8)
paint=np.zeros((S,S),np.uint8)
metal=np.zeros_like(paint)
def sample(im,x,y):
    x=np.clip(x,0,im.shape[1]-1)
    y=np.clip(y,0,im.shape[0]-1)
    a=x.astype(int); b=y.astype(int)
    s=(x-a)[...,None]; t=(y-b)[...,None]
    return ((1-s)*im[b,a]+s*im[b,a+1])*(1-t)+((1-s)*im[b+1,a]+s*im[b+1,a+1])*t
def mix(a,b,f):
    f=np.clip(f,0,1)[...,None]
    return a*(1-f)+b*f
def tile(x,y,img,tint=False,steel=False):
    a,b=img.shape[:2]
    q=np.s_[y-5:y+a+5,x-5:x+b+5]
    v=np.pad(img.clip(0,255).astype('uint8'),((5,5),(5,5),(0,0)),mode='edge')
    base[q]=v
    r,g,b=v.astype(float).transpose(2,0,1)
    if tint:paint[q]=255*np.clip(((g-b)-.42*(r-b))*.12,0,1)*np.clip((g-b-10)/20,0,1)
    if steel:metal[q]=150*np.clip((52-(r-b))*.04,0,1)
def assign(chunk,u,v):
    chunk[2][:]=np.stack(np.broadcast_arrays(u,v),-1).reshape(-1,2)*[3712/1448/S,3072/1086/S]
head=m.geo['h_head']
# Preserve the single portrait, including its complete eye region.
tile(10,10,face)
v=head[0][0]*18
y=618-v[:,2]; x=v[:,1]+4
limit=np.interp(y,[75,94,113,132,155],[252,325,308,200,182])
u=627+np.clip(x*8.6,-limit,limit)*.977+x*.18
t=np.interp(y,[50,75,93,112,127,146,161,170],[320,480,589,756,890,1074,1180,1210])
assign(head[0],10.5+u,10.5+t)
for j,c in enumerate(head[1:4]):
    vx,vy,vz=c[0].T
    assign(c,654+vy*18,1054+(vx if j else vz-28)*16)
# The portrait is only sampled on the front of the skull.
# Lift the corners of the cuirass into the collar, leave space for the throat.
for c in m.geo['u_torso'][8:12]:
    points=c[0]
    xp=points[:,1]*18
    yp=618-points[:,2]*18
    points[:,2]-=np.exp(-(xp/72)**2)*np.clip((222-yp)/51,0,1)*32/18
# Correct the arch-to-cheek transition and give the jaw its own profile.
v,t=np.mgrid[0:1101,0:1351]
v=v/50;t=t/1350
X,Y,d=m.casing(v,t)
py=np.interp(Y,[20,58,84,113,133,158],[7,355,551,794,997,1198])
edge=np.interp(v,[0,10,11,12,13,14,16,18,19,22],[0,0,100,292,320,359,345,224,218,223])
u=627+np.maximum(edge+11,8.13*X)
u=np.minimum(u,1085)
front=sample(face,u,py)
sy=np.minimum((Y-21)*8.06+142,1290-np.minimum(1,t/.66)*226)
left=np.interp(sy,[142,210,300,470,555,610,640,708,875,914,1088,1245,1285],[562,305,178,70,282,384,412,448,414,399,245,316,342])
far=np.interp(sy,[142,210,300,460,640,810,1080],[570,700,815,936,994,952,910])
sx=np.clip((91-d)*6.02,left,far)
f=np.clip((v-10)/3,0,1)
sx=sx*(1-f)+f*(left+(far-left)*np.minimum(1,(t/.68)**1.36))
flank=sample(profile,sx,sy)
back=sample(ref,1039+X*.56,28+(Y-20)*.72)
leather=sample(profile,825+53*np.sin(17*t+v*.12),750+Y*1.34)
# Do not superimpose two brow chevrons. Continue the worn leather at the temple.
shell=sample(profile,812+81*np.sin(t*12+v*.025),781+Y*1.27)
upper=mix(front,shell,(t-.335)/.026)
flank=mix(flank,shell,np.clip((t-.31)*12,0,1)*np.clip((15-v)/3,0,1))
lower=mix(front,flank,(t-.021)/.087)
panel=mix(upper,lower,(v-11.7)/1.45)
panel=mix(panel,back*.82+leather*.33-8,(t-.64)/.09)
panel=mix(panel,leather,(6-v)/3*np.clip((t-.15)*4,0,1))
# Recessed inner trim prevents the cheek edge from repeating a single column.
panel=mix(panel,shell*.64,np.clip((v-12)/1.2,0,1)*np.clip((.057-t)/.013,0,1))
tile(10,1280,panel,True)
tile(10,2400,profile[690:1010,752:885]*.48)
for c in head[4:]:
    uv=c[2]*[1448,1086]
    a,b=uv.T
    outer=np.arange(len(a))<45*65
    assign(c,np.where(outer,10.5+(a-32)*1350/2176,13+a*.052),np.where(outer,1280.5+(b-1560)*50/62,2401+(b-1560)*.22))
# Separate arc length charts for every shell. Constrain samples to material boundaries.
charts=[]
for part in ['u_torso','l_legs']:
    chunks=m.geo[part]
    for i in range(0,len(chunks),4):
        p,q,top,bottom=chunks[i:i+4]
        N=(len(top[0])-1)//2
        chart=m.neck_chart[:2] if part=='u_torso' and i==0 else (p,q)
        P,R=[e[0].reshape(-1,N+1,3)*18 for e in chart]
        G=np.concatenate((P,R[:,1:]),axis=1)
        dist=lambda a:np.linalg.norm(a,axis=-1)
        arc=np.pad(dist(np.diff(G,axis=1)).cumsum(1),((0,0),(1,0)))
        arc/=arc[:,-1:]
        along=np.r_[0,dist(np.diff(G,axis=0)).mean(1).cumsum()]
        width=dist(np.diff(G,axis=1)).sum(1).max()
        charts.append((width,along[-1],arc,along/along[-1],part,i//4,G,(p,q,top,bottom)))
def layout(scale):
    x=1380;y=8;line=0;result=[]
    for a in sorted(charts,key=lambda e:-e[1]):
        W,H=[max(10,int(f*scale)) for f in a[:2]]
        if x+W+6>S:x=1380;y+=line;line=0
        if y+H+6>S:return
        result.append((x,y,W,H,a))
        x+=W+12;line=max(line,H+12)
    return result
def maprow(v,rows):
    a=np.asarray(rows).T
    return [np.interp(v,a[0],col) for col in a[1:]]
def material(part,i,G,U,V):
    x=G[:,:,1];y=618-G[:,:,2]
    a=np.sign(x.mean())
    z=np.interp(V,np.linspace(0,1,len(y)),y.mean(1))
    w=np.interp(V,np.linspace(0,1,len(y)),np.ptp(x,axis=1)*.5)
    center=np.interp(V,np.linspace(0,1,len(y)),x.mean(1))
    k=np.sin(2*np.pi*(U-.25))
    lateral=k*.78+(1-abs(2*U-1)*2)*.22
    r=np.cos((U-.25)*2*np.pi)
    paintable=steel=False
    u=410+center+w*lateral*.89
    back=1446-u
    bz=z
    def band(cx,cy,rx,ry):
        return cx+lateral*rx,cy+(2*V-1)*ry
    if part=='u_torso':
        if i==0:u,z=band(405,180,28,18);back,bz=band(1038,158,38,13)
        elif i==1:u,z=band(1040,158,48,12);back,bz=u,z
        elif i==2:
            u=410+lateral*np.minimum(w*.88,116)
            z=np.maximum(z,203-26*abs(lateral))
            bz=np.maximum(bz,177)
            back=1038-lateral*np.minimum(w*.86,111)
            paintable=steel=True
        elif i<=5:
            u,z=band(414,357+23*(i-3),88,10)
            back,bz=band(1039,357+23*(i-3),89,10)
            steel=True
        elif i<=7:
            u,z=band(477,257,10,45) if i==6 else band(464,253,27,10)
            back,bz=u,z;steel=True
        elif i in (8,10):
            u,z=band(328,234,12,51);u+=.23*(z-226)
            back,bz=u,z
        elif i in (9,11):
            u=1039+(-1 if i==9 else 1)*(z-266)*1.05+14*lateral
            back,bz=u,z
        elif i==12:u,z=band(340,276,14,7);back,bz=u,z
        else:
            j=(i-13)%15
            if j==0:
                z=np.clip(z,299,432)
                cx,rad=maprow(z,[(299,171,26),(331,180,34),(365,200,29),(398,214,35),(435,225,23)])
                u=410+a*cx+lateral*rad
                back=1036-a*(cx-2)-lateral*rad*.86
                bz=z
            elif j<=4:
                u,z=band(186,443+10*(j-1),27,7)
                z+=lateral*6;back,bz=u,z
            elif j<=11:
                u,z=band(178,516,20,34) if j==6 else band(176,531,16,29)
                back,bz=band(800,516,18,31)
            else:
                steel=True
                if j==12:u,z=band(220,273,36,15);z-=lateral*19
                elif j==13:u,z=band(250,219,39,24);z-=lateral*22
                else:u,z=band(250,217,31,22);z-=lateral*22
                back,bz=1446-u,z
    elif i==0:
        u=410+lateral*w*.86;back=1036-lateral*w*.85
    elif i==1:u,z=band(411,445,111,18);back,bz=band(1036,444,105,18)
    elif i==2:u,z=band(421,448,22,19);back,bz=u,z;steel=True
    elif i<15:
        u,z=band(329,461,21,40) if i%3!=1 else band(329,439,19,15)
        back,bz=band(945,456,21,32)
    else:
        j=(i-15)%9
        if j==0:
            rad=np.minimum(w*.81,55)
            cx=abs(center)+np.where(z>580,4,0)
            u=410+a*cx+lateral*rad
            back=1036-a*(cx-3)-lateral*rad
            u=np.where((z>678)&(z<790),1036-a*cx-lateral*rad*.78,u)
        elif j<=3:
            u,z=band(281-10*(j-1),562+(j-1)*44,13,18)
            u-=.22*(z-(562+(j-1)*44))
            back,bz=u,z;paintable=True
        elif j==4:u,z=band(933,743,41,14);back,bz=u,z
        elif j==5:u,z=band(302,738,36,39);back,bz=u,z;steel=True
        elif j==6:u,z=band(285,914,32,63);back,bz=band(920,918,29,60)
        elif j==7:u,z=band(290,876,36,10);back,bz=u,z
        else:
            shift=np.clip((z-958)/64,0,1)
            u=410+a*(126+13*shift)+lateral*(27+11*shift)
            back=1037-a*(125+6*shift)-lateral*(27+11*shift)
            z=np.minimum(z,1044);bz=z
    broad=mix(sample(ref,u,z),sample(ref,back,bz),.5-1.55*r)
    if part=='u_torso' and i==1:
        broad=.6*broad+.4*sample(profile,760+122*U,732+V*194)
    if part=='u_torso' and i>=13 and j>=12:
        # Speckled and chipped iron finish, conserving the large plate landmarks.
        abrasion=sample(profile,772+68*np.sin(15*U+V*.63),744+V*190)
        broad=broad*.88+abrasion*.44-9
        # Arc-length samples across the curved shoulder apex.
        h=(U*4)%1
        q=227+44*h
        plate=sample(ref,q,210+39*V-20*h)
        broad=mix(broad,plate,(.42-abs(r))*3.3)
    if part=='u_torso' and i>=13 and j==0:
        broad=mix(broad,sample(ref,206+24*np.sin(U*19),395+26*np.sin(V*9)),np.clip((.36-abs(r))*1.8,0,1))
    if part=='l_legs' and i>=15 and j in [6,8]:
        leather=sample(ref,282+16*np.sin(14*U)+8*V,921+43*V)
        broad=mix(broad,leather,(.44-abs(r))*2)
    return broad,paintable,steel

for scale in np.arange(2,1,-.025):
    tiles=layout(scale)
    if tiles:break
print('scale',scale)
rng=np.random.default_rng(7)
for x,y,W,H,(_,_,arc,along,part,i,G,chunks) in tiles:
    V,U=np.mgrid[0:H,0:W]
    U=U/(W-1);V=V/(H-1)
    color,tint,steel=material(part,i,G,U,V)
    # Wear grain follows UV space even where the profile has no source view.
    grain=rng.normal(size=(H,W,1))
    color*=1+grain*.071
    if steel:
        scratches=(np.sin(27*U+14*V+np.sin(57*V)*.22+grain[:,:,0]*.08)>.996)&(grain[:,:,0]>.28)
        color[scratches]=color[scratches]*.71+[54,46,36]
    tile(x,y,color,tint,steel)
    if part=="u_torso" and i==2:
        paint[y:y+H,x:x+W][V>.72]=0
    n=arc.shape[1]//2
    for chunk,s in zip(chunks[:2],(arc[:,:n+1],arc[:,n:])):
        assign(chunk,x+.5+s*(W-1),y+.5+along[:,None]*(H-1))
    for chunk,cy in zip(chunks[2:],(.18,.82)):
        cap=m.neck_chart[2 if cy<.5 else 3] if part=='u_torso' and i==0 else chunk
        q=cap[0][:,:2]
        p=(q-q.min(0))/np.ptp(q,axis=0)-.5
        assign(chunk,x+.5+(.25+.36*p[:,1])*(W-1),y+.5+(cy+.32*p[:,0])*(H-1))
for g in m.geo.values():
    for chunk in g:
        uv=chunk[2]*[1448/3712,1086/3072]
        assert np.isfinite(uv).all() and uv.min()>0 and uv.max()<1
if __name__=='__main__':
    # Conservative microrelief, no colour in the mask on skin.
    for file in ['base','neutral','normal','orm']:
        if file=='base':im=base
        elif file=='neutral':
            im=np.dstack([base,paint])
            for c in range(3):im[:,:,c]=base[:,:,c]+(base.max(2)-base[:,:,c])*(paint/255)
        elif file=='normal':
            dy,dx=np.gradient(base.mean(2,dtype=np.float32))
            im=np.stack([128-dx*.62,128+dy*.62,255-np.minimum(30,.002*(dx*dx+dy*dy))],2).clip(0,255).astype('uint8')
        else:im=np.stack([np.full_like(metal,250),178-metal//3,metal],2)
        (D/(file+'.png')).write_bytes(m.png(im))
    m.glb()
