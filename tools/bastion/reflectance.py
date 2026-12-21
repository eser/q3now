# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Local material bake from the study's atlas coordinates, with unchanged mesh and paint coverage."""
import numpy as np
import study as src
from sculpt import png, glb
from pathlib import Path

D=src.m.out=Path('build/bastion/reflectance')
D.mkdir(exist_ok=True,parents=True)
base=src.base.copy()
orm=np.full_like(base,[255,180,0])
normal=np.full_like(base,[128,128,255])
rng=np.random.default_rng(101)
# Reference reflectance targets (sRGB), roughness and microrelief strength.
materials={
    'face':((163,106,81),.62,.028),
    'skin':((163,106,81),.62,.046),
    'helmet':((67,51,44),.65,.060),
    'lining':((40,29,23),.79,.035),
    'wrap':((152,120,89),.84,.065),
    'cloth':((122,59,44),.82,.073),
    'leather':((81,55,43),.71,.068),
    'steel':((97,79,67),.57,.046),
    'plate':((95,74,56),.59,.049),
}
def surface(part,i):
    if part=='u_torso':
        if i<13:
            return ['skin','leather','plate','steel','steel','steel','steel','steel',
                    'leather','leather','leather','leather','steel'][i]
        n=(i-13)%15
        return 'skin' if n==0 else 'wrap' if n<5 else 'leather' if n<12 else 'steel'
    if i<15:return 'cloth' if i==0 else 'steel' if i==2 else 'leather'
    return ['cloth','plate','plate','plate','leather','steel','leather','leather','leather'][(i-15)%9]

def average(a,r):
    for k in (0,1):
        p=[(0,0),(0,0)]
        p[k]=(r+1,r)
        sums=np.cumsum(np.pad(a,p,'reflect'),axis=k,dtype=np.float64)
        diff=sums[2*r+1:]-sums[:-2*r-1] if k==0 else sums[:,2*r+1:]-sums[:,:-2*r-1]
        a=(diff/(2*r+1)).astype('f')
    return a

def bake(x,y,w,h,kind):
    area=np.s_[y:y+h,x:x+w]
    rgb=src.base[area].astype('f')/255
    target,rough,amount=materials[kind]
    swatch=np.asarray(target,'f')/255
    mask=src.paint[area].astype('f')/255
    skin=kind in ('skin','face')
    # Estimate broad illumination within each chart. Prevent the boundary of
    # a yellow panel from entering the estimate for the leather next to it.
    Y=rgb@np.array([.25,.65,.1],'f')
    value=np.log(.006+Y**2.2)
    rad=int(np.clip(min(w,h)*.17,7,74))
    def estimate(z,r):
        if not mask.any():return average(z,r)
        a=average(mask,r)
        p=average(mask*z,r)
        return mask*p/np.maximum(a,.001)+(1-mask)*(average(z,r)-p)/np.maximum(1-a,.001)
    broad=.52*estimate(value,rad)+.48*estimate(value,max(rad//3,2))
    target_rgb=swatch+(np.array([191,129,36],'f')/255-swatch)*mask[:,:,None]
    # Compress hot spots and keep pigment differences at scales larger than pores.
    ratio=np.log((.035+rgb)/(.035+Y[:,:,None]))
    tint=target_rgb/(target_rgb@np.array([.25,.65,.1],'f'))[:,:,None]
    high=value-broad
    large=broad-np.median(broad)
    if np.any(mask>.85):
        # Match worn paint to one swatch independent of how much dark lining
        # shares each UV island.
        large-=mask*(np.median(broad[mask>.85])-np.median(broad))
    gain=.42 if kind=='face' else .28 if skin else .46
    if kind=='face':
        # Preserve brows, pupils, nostrils, beard and lip pigmentation.
        v,u=np.ogrid[:h,:w]
        eyes=np.exp(-((np.abs(u-627)-161)/103)**4-((v-586)/32)**4)
        lips=np.exp(-((u-627)/163)**4-((v-889)/34)**4)
        gain=gain+.56*eyes+.23*lips+.19*np.clip((v-930)/170,0,1)
    detail=value-average(value,3)
    residual=np.minimum(high,0)*.98+np.maximum(high,0)*.72+.17*detail
    if kind=='face':
        # Preserve the mouth line and short stubble while removing broad illumination.
        residual+=.19*detail+.32*lips*high
    if kind=='helmet':
        residual+=.25*detail
    delta=np.clip((gain*large+residual)/2.2,-1.25,.56)
    albedo=target_rgb*np.exp(delta[:,:,None]+(.35 if skin else .48)*(ratio-np.log(tint)))
    if kind=='skin':
        albedo=albedo*.92
        for channel in range(3):
            v=albedo[:,:,channel]
            v[:]=.66*v+.34*average(v,1)
        # No specular glare on exposed skin in the colour layer.
        albedo=np.minimum(albedo,[.86,.64,.54])
    if kind=='face':
        albedo=albedo*(1-.77*eyes[:,:,None])+rgb*(.77*eyes[:,:,None])
    # Exposed metal only. Hide, cloth and flesh always stay dielectric.
    bare=np.zeros_like(Y)
    if kind in ('plate','steel','helmet'):
        saturation=(rgb.max(2)-rgb.min(2))/(Y+.04)
        bare=np.clip((.55-saturation)*3,0,1)*np.clip((Y-.14)*6,0,1)*(1-mask)
        if kind=='helmet':bare*=np.clip((Y-.43)*8,0,1)
        if kind=='steel':bare=np.maximum(bare,.38*np.clip(Y*4,0,1))
        albedo+=bare[:,:,None]*.085
    micro=rng.standard_normal((h,w),dtype='f')
    # A procedural height field, independent of painted highlights or shadows.
    height=amount*(micro+.9*average(micro,1))
    if kind in ('cloth','wrap'):
        v,u=np.ogrid[:h,:w]
        height+=.035*np.cos(1.9*u)*np.sin(1.9*v)
    if mask.any():height+=.14*average(mask,1)
    dv,du=np.gradient(height)
    n=np.stack((-du,dv,np.ones_like(du)),2)
    n/=np.linalg.norm(n,axis=2,keepdims=True)
    roughness=rough+(.54-rough)*mask-.13*bare+.023*micro+.036*average(micro,2)
    packed=np.stack([np.ones_like(Y),np.clip(roughness,.32,.91),bare],2)
    for atlas,data in [(base,albedo),(normal,.5+.5*n),(orm,packed)]:
        atlas[y-5:y+h+5,x-5:x+w+5]=np.pad(np.rint(255*data.clip(0,1)).astype('B'),
                ((5,5),(5,5),(0,0)),mode='edge')
bake(10,10,1254,1254,'face')
bake(10,1280,1351,1101,'helmet')
bake(10,2400,133,320,'lining')
for x,y,w,h,(_,_,arc,along,part,i,_,_) in src.tiles:
    bake(x,y,w,h,surface(part,i))
neutral=np.dstack((base,src.paint))
peak=base.max(2)
for i in range(3):
    neutral[:,:,i]=np.rint(base[:,:,i]+(peak-base[:,:,i])*(src.paint/255))
for name,image in [('base',base),('normal',normal),('orm',orm),('neutral',neutral),
                   ('roughness',orm[:,:,1]),('metallic',orm[:,:,2])]:
    if image.ndim==2:image=np.repeat(image[:,:,None],3,2)
    (D/(name+'.png')).write_bytes(png(image))
glb()
