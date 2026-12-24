# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Run forge(directory) in Blender to write a standalone, editable scene."""
from math import cos, sin, pi, hypot
from pathlib import Path
import bpy


def forge(directory):
    if not bpy.app.background or bpy.data.filepath or bpy.data.is_dirty:
        raise RuntimeError("Use a fresh background Blender process")
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=True)
    scene = bpy.context.scene
    scene.name = "q3now • Runestones"
    for i, (name, ink, light) in enumerate([
        ("Tide", "008898", "50fff2"),
        ("Corona", "d14b12", "ffdf60"),
        ("Rift", "7232bd", "f29aff"),
    ], 2):
        mesh = bpy.data.meshes.new(name)
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        obj.location.x = (i - 3) * 34
        mat = bpy.data.materials.new(name)
        image = bpy.data.images.new(name, 128, 128, alpha=False)
        palette = ["161a26", "323649", "535a69", "825438",
                   "cb904c", "ffdb90", ink, light]
        pixels = []
        for y in range(128):
            for x in range(128):
                noise = sin(x*17.2 + y*51.7)*4375.1 % 1
                gain = .91 + .09*noise + .04*sin(y*.16+x*.34)
                pixels.extend([min(1, gain*c/255) for c in bytes.fromhex(palette[x//16])]+[1])
        image.pixels[:] = pixels
        image.pack()
        mat.use_nodes = True
        mat.use_backface_culling = True
        tree = mat.node_tree
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.location = (-440, 250)
        tree.links.new(tex.outputs[0], tree.nodes.get("Principled BSDF").inputs["Base Color"])
        mesh.materials.append(mat)
        sculpt(mesh, i)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(directory)/"runestones.blend"), compress=True)
    return {o.name: len(o.data.polygons) for o in scene.objects}


def export(directory):
    for i, name in enumerate(("Tide", "Corona", "Rift"), 2):
        obj = bpy.data.objects[name]
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        # Keep each IQM surface below the 1000 vertex tessellation limit.
        # The shaft is one connected component. Split the raised bars by side.
        import bmesh
        parts = []
        try:
            obj.select_set(False)
            for side in range(5):
                part = bpy.data.objects.new(f"{name}_{side}", obj.data.copy())
                parts.append(part)
                bpy.context.scene.collection.objects.link(part)
                bm = bmesh.new()
                bm.from_mesh(part.data)
                bm.verts.ensure_lookup_table()
                shaft = {bm.verts[0]}
                stack = list(shaft)
                while stack:
                    v = stack.pop()
                    for edge in v.link_edges:
                        other = edge.other_vert(v)
                        if other not in shaft:
                            stack.append(other)
                            shaft.add(other)

                def group(v):
                    if v in shaft:
                        return 0
                    x, y, _ = v.co
                    if abs(x) > abs(y):
                        return 1 if x > 0 else 3
                    return 2 if y > 0 else 4

                bmesh.ops.delete(bm, geom=[v for v in bm.verts if group(v) != side], context="VERTS")
                bm.to_mesh(part.data)
                bm.free()
                part.modifiers.new("Export triangles", "TRIANGULATE")
                part.select_set(True)
            bpy.context.view_layer.update()
            bpy.ops.export_scene.gltf(filepath=str(Path(directory)/f"rune{i}.glb"),
                                      use_selection=True, export_apply=True, export_tangents=True,
                                      export_animations=False, export_image_format="AUTO")
        finally:
            bpy.data.batch_remove(ids=parts + [part.data for part in parts])


def sculpt(mesh, number):
    vertices, faces, shades = [], [], []

    def face(points, shade):
        faces.append(points)
        shades.append(shade)

    def stone(profile):
        # Square shaft with broad cut corners and stepped metal collars.
        last = None
        for z, r, shade in profile:
            ring = []
            for a in range(4):
                for x in (-.69*r, .69*r):
                    ring.append(len(vertices))
                    vertices.append((x*cos(a*pi/2)+r*sin(a*pi/2),
                                     x*sin(a*pi/2)-r*cos(a*pi/2), z))
            if last is None:
                face(ring[::-1], shade)
            else:
                for k in range(8):
                    j = (k+1)%8
                    face([last[k], last[j], ring[j], ring[k]], shade if k%2==0 else max(0, shade-1))
            last = ring
        face(last, shade)

    tips = {2: [(15,8,2),(17,6,4),(19,2,6)],
            3: [(15,10,5),(16,7,4),(17,7,2)],
            4: [(15,7,2),(16,6,4),(21,1,7)]}
    stone([(-18,4,3),(-15,9,2),(-14,10,5),(-13,10,4),(-12,8,3),
           (-11,9,6),(11,9,1),(12,8,2),(13,10,6),(14,10,4)] +
          tips[number])

    def bar(x, z, u, v, width, shade=7, depth=10.1):
        dx, dz = u-x, v-z
        length = hypot(dx,dz)
        ex, ez = dx/length, dz/length
        for a in range(4):
            start = len(vertices)
            for d, bevel in [(8.65,0),(depth-.22,0),(depth,.19)]:
                for t, w in [(bevel,-1),(length-bevel,-1),(length-bevel,1),(bevel,1)]:
                    h = w*(width/2-bevel)
                    p = x+t*ex-h*ez
                    vertices.append((p*cos(a*pi/2)+d*sin(a*pi/2),
                                     p*sin(a*pi/2)-d*cos(a*pi/2), z+t*ez+h*ex))
            face(list(range(start+3,start-1,-1)), 0)
            for b in (0,4):
                for k in range(4):
                    j = (k+1)%4
                    s = start+b
                    face([s+k,s+j,s+4+j,s+4+k], shade-1 if not b else shade)
            face(list(range(start+8,start+12)),shade)

    for sign in [-1,1]:
        bar(sign*5.7,-10,sign*5.7,10,.85,4,9.45)
        bar(-3,sign*9.7,3,sign*9.7,.9,5,9.6)
        bar(0,sign*8.1,0,sign*9.3,1.25,7,9.8)
    if number == 2:
        bar(0,-6.8,0,6.9,1.8)
        for s in [-1,1]:
            bar(0,0,s*4.1,4.2,1.6,7,10)
            bar(s*4,3.7,s*4,6.7,1.5)
            bar(0,-6.2,s*3,-3.1,1.5,7,10)
    elif number == 3:
        for s in [-1,1]:
            bar(0,5,s*4.1,0,1.65)
            bar(0,-5,s*4.1,0,1.65,7,10)
            bar(0,s*4.5,0,s*7,1.6,7,9.8)
        bar(0,-1.5,0,1.5,2.1,5,10.4)
    else:
        for s in [-1,1]:
            bar(s*4,0,s*4,s*5.7,1.6)
            bar(s*4,s*5.3,-s*2.9,s*.9,1.65,7,10)
            bar(-s*1.4,s*4,-s*1.4,s*7,1.6)
    mesh.from_pydata(vertices, [], faces)
    uv = mesh.uv_layers.new(name="Palette")
    for poly, shade in zip(mesh.polygons, shades):
        for j, index in enumerate(poly.loop_indices):
            angle = j*2*pi/poly.loop_total
            uv.data[index].uv = ((shade+.5+.28*cos(angle))/8,.5+.41*sin(angle))
    mesh.update()
