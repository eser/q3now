# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Original q3now campaign sigils. Run only in a background Blender session."""
from pathlib import Path
from random import Random

import bmesh
import bpy
from mathutils import Vector, noise

# Hand-cut outlines in the YZ plane. The origin is at the foot of the mark.
# Each inner loop cuts all the way through the casting.
MARKS = {
    "Tide": [
        [(-1, 0), (-1.5, 11), (-6.5, 15), (-7, 21), (-4, 18.5),
         (-4, 16.5), (-1.4, 14.5), (-1.5, 22), (0, 24), (1.5, 22),
         (1.4, 14.5), (4, 16.5), (4, 18.5), (7, 21), (6.5, 15),
         (1.5, 11), (1.2, 2.5)],
    ],
    "Corona": [
        [(-1.4, 0), (-1.4, 6), (-7.5, 13.5), (0, 24), (7.5, 13.5),
         (1.4, 6), (1.4, 2.5)],
        [(0, 9), (4.2, 13.7), (0, 19.6), (-4.2, 13.7)],
    ],
    "Rift": [
        [(-5, 0), (2, 11), (-6.5, 9), (-1, 22), (5.4, 24),
         (-2, 12.8), (6.6, 15), (0, 1.7)],
    ],
}


def iron(name, seed):
    # Broad faces, broken edges and dark returns share one pitted surface.
    rng = Random(seed)
    image = bpy.data.images.new(name, 128, 128, alpha=False)
    pixels = []
    for y in range(128):
        for x in range(128):
            p = Vector((x / 12, y / 10, seed))
            patina = noise.fractal(p, 1, 2, 4, noise_basis="PERLIN_ORIGINAL")
            grain = rng.uniform(-.08, .08)
            value = (.49 if x < 80 else .65 if x < 104 else .2)
            value *= max(.25, 1 + .63 * patina + grain)
            if rng.random() < .035:
                value *= .38
            pixels.extend((value, value*.84, value*.63, 1))
    image.pixels[:] = pixels
    image.pack()
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    tree = mat.node_tree
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.location = (-440, 250)
    tree.links.new(tex.outputs[0], tree.nodes.get("Principled BSDF").inputs["Base Color"])
    return mat


def casting(name, outlines):
    bm = bmesh.new()
    ends = []
    for x in (-1.65, 1.65):
        loops = [[bm.verts.new((x, y, z)) for y, z in line] for line in outlines]
        edges = [bm.edges.new((a, b)) for ring in loops
                 for a, b in zip(ring, ring[1:] + ring[:1])]
        bmesh.ops.triangle_fill(bm, edges=edges, use_beauty=True)
        ends.append(loops)
    for left, right in zip(*ends):
        for k in range(len(left)):
            bm.faces.new((left[k-1], left[k], right[k], right[k-1]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.normal_update()
    edges = [e for e in bm.edges if e.calc_face_angle() > .3]
    bmesh.ops.bevel(bm, geom=edges, offset=.37, segments=1, affect="EDGES",
                    clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.normal_update()
    if not all(e.is_manifold for e in bm.edges):
        raise ValueError(f"Open edge in {name}")
    uv = bm.loops.layers.uv.new("Forged")
    for face in bm.faces:
        nx = abs(face.normal.x)
        start, width = (4, 72) if nx > .99 else (84, 16) if nx > .1 else (108, 16)
        for loop in face.loops:
            x, y, z = loop.vert.co
            u = (y+8)/16 if nx > .99 else (x+2)/4
            loop[uv].uv = ((start+width*u)/128, (z+1+.08*y)/26)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def forge(directory):
    if not bpy.app.background or bpy.data.filepath or bpy.data.is_dirty:
        raise RuntimeError("Use a fresh background Blender process")
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=True)
    scene = bpy.context.scene
    scene.name = "q3now • Iron sigils"
    for i, (name, outlines) in enumerate(MARKS.items(), 2):
        mesh = casting(name, outlines)
        mesh.materials.append(iron(name, i))
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
        obj.location.y = (3-i)*22
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(directory)/"runestones.blend"), compress=True)


def export(directory):
    if not bpy.app.background:
        raise RuntimeError("Export in a separate background process")
    for i, name in enumerate(MARKS, 2):
        obj = bpy.data.objects[name]
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        location = obj.location.copy()
        try:
            obj.location = (0, 0, 0)
            bpy.context.view_layer.update()
            bpy.ops.export_scene.gltf(filepath=str(Path(directory)/f"rune{i}.glb"),
                                      use_selection=True, export_tangents=True,
                                      export_animations=False, export_image_format="AUTO")
        finally:
            obj.location = location
