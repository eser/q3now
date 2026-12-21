# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Export the editable Visor rig, packed maps and paint coverage from Blender."""
import json
from pathlib import Path
import struct
import sys
import zlib

import bpy
from mathutils import Quaternion
import numpy as np

PARTS = ("l_legs", "u_torso", "h_head")


def png(pixels):
    """Write straight RGB(A) without premultiplying RGB by paint coverage."""
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    h, w, n = pixels.shape
    header = struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[n], 0, 0, 0)
    rows = np.rint(np.clip(pixels[::-1], 0, 1) * 255).astype("u1")
    data = b"".join(b"\0" + row.tobytes() for row in rows)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(data)) + chunk(b"IEND", b"")


def maps(out):
    def pixels(key):
        image = bpy.data.images["visor_" + key]
        if not image.packed_file or image.is_dirty:
            raise ValueError("Pack and save " + image.name + " before exporting")
        w, h = image.size
        data = np.empty((h, w, 4), dtype="f")
        image.pixels.foreach_get(data.ravel())
        return data[:, :, :3]

    def srgb(x):
        return np.where(x <= .0031308, 12.92*x, 1.055*np.maximum(x, 0)**(1/2.4)-.055)

    # Blender exposes packed byte buffers in their storage colour space.
    # Do the paint math in linear light and preserve untouched sRGB bytes.
    encoded = pixels("basecolor")
    base = np.where(encoded <= .04045, encoded/12.92, ((encoded+.055)/1.055)**2.4)
    mask = pixels("paint")[:, :, :1]
    gray = base @ np.array([.2126, .7152, .0722], dtype="f")
    neutral = base*(1-mask) + np.minimum(1, gray[:, :, None]*2.8)*mask
    (out / "visor_neutral.png").write_bytes(png(np.concatenate((srgb(neutral), mask), axis=2)))
    orm = np.ones_like(base)
    orm[:, :, 1] = pixels("roughness")[:, :, 0]
    orm[:, :, 2] = pixels("metallic")[:, :, 0]
    return png(encoded), png(pixels("normal")), png(orm)


def geometry(obj, joint_ids):
    mesh = obj.data
    if not obj.matrix_world.is_identity or mesh.shape_keys or any(m.type != "ARMATURE" for m in obj.modifiers):
        raise ValueError("Apply transforms and non-armature modifiers on " + obj.name)
    mesh.calc_loop_triangles()
    mesh.calc_tangents()
    streams = {key: [] for key in ("POSITION", "NORMAL", "TEXCOORD_0", "TANGENT", "JOINTS_0", "WEIGHTS_0")}
    indices, seen = [], {}
    for triangle in mesh.loop_triangles:
        for i in triangle.loops:
            loop = mesh.loops[i]
            v = mesh.vertices[loop.vertex_index]
            u, t = mesh.uv_layers.active.data[i].uv
            key = (v.index, u, t, tuple(loop.normal), tuple(loop.tangent), loop.bitangent_sign)
            if key not in seen:
                seen[key] = len(seen)
                weights = [(g.weight, joint_ids[obj.vertex_groups[g.group].name])
                           for g in v.groups if g.weight and obj.vertex_groups[g.group].name in joint_ids]
                if not 1 <= len(weights) <= 4:
                    raise ValueError(f"{obj.name} vertex {v.index} needs 1–4 joint influences")
                weights += [(0, 0)]*(4-len(weights))
                streams["POSITION"].append(tuple(v.co))
                streams["NORMAL"].append(tuple(loop.normal))
                streams["TEXCOORD_0"].append((u, 1-t))
                streams["TANGENT"].append((*loop.tangent, -loop.bitangent_sign))
                streams["JOINTS_0"].append([j for _, j in weights])
                streams["WEIGHTS_0"].append([w for w, _ in weights])
            indices.append([seen[key]])
    return streams, indices


def export(out):
    out.mkdir(parents=True, exist_ok=False)
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type == "ARMATURE"]
    bones = list(rig.data.bones)
    ids = {b.name: i for i, b in enumerate(bones)}
    # Anatomical edit axes differ from the game sockets. Preserve that
    # constant change of basis for bind pose and every animation sample.
    axes = [Quaternion(b.get("wired_axes", (1, 0, 0, 0))).to_matrix().to_4x4() for b in bones]
    rest = [b.matrix_local @ axes[i] for i, b in enumerate(bones)]
    nodes = [dict(name="Root", rotation=[-2**-.5, 0, 0, 2**-.5], children=[])]
    doc = dict(asset={"version": "2.0"}, scenes=[{"nodes": [0]}], scene=0, nodes=nodes,
               meshes=[], animations=[], images=[], textures=[], bufferViews=[], accessors=[])
    blob = bytearray()

    def view(data):
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data)))
        blob.extend(data)
        blob.extend(bytes(-len(blob) % 4))
        return len(doc["bufferViews"])-1

    def accessor(rows, dtype="<f4", limits=False):
        a = np.asarray(rows, dtype=dtype)
        rec = dict(bufferView=view(a.tobytes()), count=len(a),
                   componentType={"<f4": 5126, "<u4": 5125, "u1": 5121}[dtype],
                   type={1:"SCALAR", 2:"VEC2", 3:"VEC3", 4:"VEC4", 16:"MAT4"}[a.shape[1]])
        if limits:
            rec.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        doc["accessors"].append(rec)
        return len(doc["accessors"])-1

    for i, data in enumerate(maps(out)):
        doc["images"].append(dict(bufferView=view(data), mimeType="image/png"))
        doc["textures"].append(dict(source=i))
    doc["materials"] = [dict(name="Visor", normalTexture=dict(index=1), occlusionTexture=dict(index=2),
                             pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),
                                                       metallicRoughnessTexture=dict(index=2)))]

    def local(world, i):
        parent = bones[i].parent
        m = world[ids[parent.name]].inverted() @ world[i] if parent else world[i]
        t, q, scale = m.decompose()
        if any(abs(x-1) > .0001 for x in scale):
            raise ValueError("Apply joint scale on " + bones[i].name)
        return list(t), [q.x, q.y, q.z, q.w]

    for i, b in enumerate(bones):
        t, q = local(rest, i)
        nodes.append(dict(name=b.name, translation=t, rotation=q))
    for i, b in enumerate(bones):
        parent = ids[b.parent.name]+1 if b.parent else 0
        nodes[parent].setdefault("children", []).append(i+1)
    inverse = [np.asarray(m.inverted()).T.flatten() for m in rest]
    doc["skins"] = [dict(joints=list(range(1, len(bones)+1)), inverseBindMatrices=accessor(inverse))]
    for i, name in enumerate(PARTS):
        streams, indices = geometry(scene.objects[name], ids)
        attrs = {k: accessor(rows, "u1" if k == "JOINTS_0" else "<f4", k == "POSITION")
                 for k, rows in streams.items()}
        doc["meshes"].append(dict(primitives=[dict(attributes=attrs, indices=accessor(indices, "<u4"), material=0)]))
        nodes[0]["children"].append(len(nodes))
        nodes.append(dict(name=name, mesh=i, skin=0))

    for marker in sorted(scene.timeline_markers, key=lambda m: m.frame):
        start, end, fps, loop = rig[marker.name]
        if start != marker.frame or start > end or fps <= 0:
            raise ValueError("Invalid clip metadata: " + marker.name)
        clip = dict(name=marker.name, samplers=[], channels=[], extras=dict(wiredFps=fps, wiredLoop=bool(loop)))
        times = accessor([[(f-start)/fps] for f in range(start, end+1)], limits=True)
        frames = []
        for frame in range(start, end+1):
            scene.frame_set(frame)
            world = [rig.pose.bones[b.name].matrix @ axes[i] for i, b in enumerate(bones)]
            frames.append([local(world, i) for i in range(len(bones))])
        for j in range(len(bones)):
            for k, path in enumerate(("translation", "rotation")):
                clip["channels"].append(dict(sampler=len(clip["samplers"]), target=dict(node=j+1, path=path)))
                clip["samplers"].append(dict(input=times, output=accessor([f[j][k] for f in frames])))
        doc["animations"].append(clip)
    if len(doc["animations"]) != 25:
        raise ValueError("Visor needs 25 animation markers")
    doc["buffers"] = [dict(byteLength=len(blob))]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28+len(text)+len(blob), len(text), b"JSON")
    (out / "source.glb").write_bytes(header + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    recipe = dict(materialId="characters/visor/models/visor", meshOrder=PARTS)
    (out / "recipe.json").write_text(json.dumps(recipe))


if __name__ == "__main__":
    export(Path(sys.argv[sys.argv.index("--")+1]))
