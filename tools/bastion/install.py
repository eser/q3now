# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Build the local desktop character from the packed PBR maps and current pose tracks.
Run with Blender's bundled Python from the repo root after reflectance.py.
"""
from pathlib import Path
import json
import subprocess
import tempfile
import shutil
import numpy as np
import study

root=Path('build/bastion/reflectance')
# Isolate experimental assets from the normal launcher profile.
dest=Path('build/bastion/home/base/characters/bastion')
motion=Path('build/bastion/motion')
bank=motion/'bank.json'
if not bank.exists():
    raise FileNotFoundError('Extract the private humanoid bank first (WIRED-ASSETS.md)')
def runtime_shells():
    # Keep the portrait and every profile row. Sample matching columns on
    # both half shells and their end caps after UV layout to avoid cracks.
    for part in ('u_torso','l_legs'):
        chunks=study.m.geo[part]
        for i in range(0,len(chunks),4):
            front,back,top,bottom=chunks[i:i+4]
            n=(len(top[0])-1)//2
            m=max(4,round(n*.58))
            cols=np.rint(np.linspace(0,n,m+1)).astype(int)
            for side in (front,back):
                rows=len(side[0])//(n+1)
                keep=(np.arange(rows)[:,None]*(n+1)+cols).ravel()
                for k in (0,1,2,4):
                    side[k]=side[k][keep]
                v=(np.arange(rows-1)[:,None]*(m+1)+np.arange(m)).reshape(-1,1)
                side[3]=np.vstack((v+[0,m+1,1],v+[1,m+1,m+2]))
            keep=np.r_[cols[:-1],n+cols[:-1],2*n]
            rim=np.arange(2*m)
            for cap,direction in ((top,1),(bottom,-1)):
                for k in (0,1,2,4):
                    cap[k]=cap[k][keep]
                cap[3]=np.stack((rim,np.roll(rim,-1),np.full(2*m,2*m)),1)[:,::direction]

with tempfile.TemporaryDirectory(dir=root) as tmp:
    work=Path(tmp)
    study.m.out=work
    for name in ('base','normal','orm'):
        (work/(name+'.png')).symlink_to((root/(name+'.png')).resolve())
    for mode in ('full','compact'):
        if mode=='compact':
            runtime_shells()
        study.m.glb()
        subprocess.run(['node','tools/wired-assets/humanoid.mjs','full',work/'Bastion.glb',
                        work/(mode+'.glb'),bank,Path(__file__).with_name('humanoid.json')],check=True)
    stage=work/'stage'
    subprocess.run(['node','tools/wired-assets/cli.mjs',work/'compact.glb',stage,
        'characters/bastion/models/bastion_natural',work/'recipe.json'],check=True)
    package=stage/'characters/bastion'
    models=package/'models'
    manifest=json.loads((models/'bastion_natural.json').read_text())
    clips={c['name']:c for c in manifest['clips']}
    for source in json.loads(bank.read_text())['clips']:
        name=source['name']
        if clips[name]['count'] != len(source['frames']):
            raise ValueError(f'{name} lost intermediate poses during export')
    idle=clips['LEGS_IDLE']
    if not idle['loop'] or abs(idle['count']/idle['fps']-3) > .01:
        raise ValueError('Expected a three-second idle loop')
    for name,suffix in [('base','basecolor'),('neutral','neutral'),('normal','normal'),('orm','orm')]:
        # Average paint coverage independently of RGB. It is not transparency.
        channels=4 if name=='neutral' else 3
        data=np.frombuffer(
            subprocess.check_output(['ffmpeg','-v','error','-i',root/(name+'.png'),
                       '-pix_fmt','rgba' if channels==4 else 'rgb24','-f','rawvideo','-']),np.uint8)
        # Both skins and their PBR maps share the scene's texture budget.
        step=4 if name in ('base','neutral') else 8
        size=4096//step
        reduced=data.reshape(size,step,size,step,channels).mean((1,3),dtype=np.float32)
        (models/('bastion_'+suffix+'.png')).write_bytes(study.m.png(np.rint(reduced).astype(np.uint8)))
    subprocess.run(['ffmpeg','-v','error','-i',root/'rig-angle.png','-vf','scale=192:192',
        '-frames:v','1',models/'icon_default.png'],check=True)
    shutil.copyfile(Path(__file__).with_name('main.lua'),package/'main.lua')
    for mode in ('full','compact'):
        shutil.copyfile(work/(mode+'.glb'),motion/(mode+'.glb'))
    shutil.copytree(package,dest,dirs_exist_ok=True)
