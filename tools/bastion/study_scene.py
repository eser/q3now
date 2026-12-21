# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import bpy,mathutils
from pathlib import Path
import sys
pbr='--reflectance' in sys.argv
study=Path('build/bastion/study').resolve()
D=study.with_name('reflectance') if pbr else study
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.ops.import_scene.gltf(filepath=str(D/'Bastion.glb'),bone_heuristic='BLENDER')
sc=bpy.context.scene
rig=next(ob for ob in sc.objects if ob.type=='ARMATURE')
rig.hide_set(True)
for track in rig.animation_data.nla_tracks: track.mute=True
rig.animation_data.action=None
for p in rig.pose.bones: p.matrix_basis.identity()
bpy.ops.object.select_all(action='DESELECT')
for name in ['neutral','face','source','profile']+(['roughness','metallic'] if pbr else []):
    folder=study if name in ('face','source','profile') else D
    img=bpy.data.images.load(str(folder/(name+'.png')))
    if name in ('roughness','metallic'):img.colorspace_settings.name='Non-Color'
    img.use_fake_user=True
    img.alpha_mode='CHANNEL_PACKED'
for img in bpy.data.images:
    if img.type=='IMAGE' and not img.packed_file:img.pack()
sc.render.engine='CYCLES'
sc.cycles.samples=12
sc.cycles.use_denoising=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.19,.21,.24,1)
sc.view_settings.view_transform='Khronos PBR Neutral'
def aim(ob,to):
    ob.rotation_euler=(mathutils.Vector(to)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
cam=sc.camera=bpy.context.object;cam.data.type='ORTHO'
for pos,power,size in [((48,30,63),33000,39),((40,-38,23),23000,33),((-25,-20,48),33000,24),((-58,23,4),26000,30)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    l=bpy.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;aim(l,(0,0,10))
sc.render.resolution_percentage=100
for name,pos in [('front',(120,0,29)),('angle',(90,77,30)),('side',(17,105,30)),('rear',(-110,40,32)),('profile',(0,105,8)),('bust',(90,79,19)),('back',(-105,19,8)),('full',(110,29,8))]:
    full=name in ('full','back','profile')
    cam.location=pos;cam.data.ortho_scale=62 if full else 36 if name=='bust' else 12
    aim(cam,(0,0,5 if full else 18 if name=='bust' else 29))
    sc.render.resolution_x=640
    sc.render.resolution_y=1024 if full else 640
    sc.render.filepath=str(D/('rig-'+name+'.png'))
    bpy.ops.render.render(write_still=True)
if pbr:
    cam.location=(120,0,25)
    aim(cam,(0,0,25))
    cam.data.ortho_scale=23
    sc.render.resolution_x=896
    sc.render.resolution_y=784
    for name in ['key','reverse']:
        sc.render.filepath=str(D/(name+'.png'))
        bpy.ops.render.render(write_still=True)
        for light in [o for o in sc.objects if o.type=='LIGHT']:
            light.location.y*=-1
            aim(light,(0,0,10))
    for o in sc.objects:
        if o.type in ('CAMERA','LIGHT'):o.hide_set(True)
    for img in bpy.data.images:
        print(img.name,img.colorspace_settings.name)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            s=area.spaces.active;s.shading.color_type='TEXTURE';s.shading.light='FLAT';s.overlay.show_overlays=False
            if pbr:
                s.shading.type='MATERIAL'
                s.shading.use_scene_world=False
                s.shading.use_scene_lights=False
            r=s.region_3d;r.view_distance=99;r.view_location=(0,0,5);r.view_perspective='ORTHO';r.view_rotation=mathutils.Vector((-1,-.3,-.12)).to_track_quat('-Z','Y')
            if pbr:
                r.view_distance=32
                r.view_location=(0,0,23)
print('Bastion',len(rig.data.bones),len(bpy.data.actions),[(o.name,len(o.data.polygons)) for o in sc.objects if o.type=='MESH'])
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Bastion.blend'),compress=True)
