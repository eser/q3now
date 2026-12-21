# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Fit the local Visor MD3s to IQM v2. Run with Python, numpy and scipy."""

import argparse
import struct
import zipfile
from pathlib import Path

import numpy as np
from scipy.cluster.hierarchy import linkage, fcluster
from scipy.spatial.distance import pdist
from scipy.spatial.transform import Rotation

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("pak", type=Path, help="demoq3/pak0.pk3")
parser.add_argument("output", type=Path)
parser.add_argument(
    "--material",
    default="characters/visor/models/skin_original.jpg",
    help="Virtual texture or shader path shared by the three surfaces",
)
parser.add_argument("--smooth", type=float, default=0.0,
                    help="Round rigid edges using curved midpoints (0 to 1)")
args = parser.parse_args()
if not 0 <= args.smooth <= 1:
    parser.error("--smooth must be between 0 and 1")
pak = zipfile.ZipFile(args.pak)


def read(name):
    return pak.read("models/players/visor/" + name)


def md(name):
    d = read(name + ".md3")
    f, t, s, _, _, ot, o, end = struct.unpack_from("<8i", d, 76)
    if d[:4] != b"IDP3" or s != 1 or end != len(d):
        raise ValueError(f"Unexpected MD3 layout for {name}")
    tags = {}
    for i in range(t):
        a = ot + i * 112
        tag = d[a : a + 64].split(b"\0")[0].decode()
        tags[tag] = np.ndarray((f, 12), "<f", d, a + 64, (112 * t, 4)).astype(float)
    _, _, v, n, it, _, iu, ix, _ = struct.unpack_from("<9i", d, o + 72)

    def arr(off, dtype, shape):
        return np.ndarray(shape, dtype, d, o + off)

    return (
        arr(ix, "<i2", (f, v, 4))[:, :, :3] / 64,
        arr(iu, "<f", (v, 2)),
        arr(it, "<i", (n, 3)),
        tags,
    )


L, U, H = [md(x) for x in ("lower", "upper", "head")]

# Seed vertex, parent and pivot in idle MD3 coordinates. The extra joints
# capture bending of armour and soft regions around the hips and shoulders.
lower = [
    ("pelvis", 0, None, (0, 0, 6)),
    ("belt", 1, "pelvis", (0, 0, 9)),
    ("hips", 261, "pelvis", (0, 0, 5)),
    ("thigh.L", 55, "pelvis", (0, 4, 5)),
    ("shin.L", 88, "thigh.L", (10, 6, -4)),
    ("foot.L", 120, "shin.L", (7, 7, -18)),
    ("toe.L", 342, "foot.L", (12, 8, -21)),
    ("instep.L", 326, "foot.L", (12, 8, -20)),
    ("knee.L", 87, "shin.L", (12, 6, -3)),
    ("guard.L", 100, "shin.L", (12, 6, -5)),
    ("hip.L", 54, "thigh.L", (0, 4, 7)),
    ("groin.L", 56, "thigh.L", (0, 2, 3)),
    ("thigh.R", 155, "pelvis", (0, -4, 5)),
    ("shin.R", 187, "thigh.R", (2, -8, -8)),
    ("foot.R", 218, "shin.R", (-7, -5, -18)),
    ("toe.R", 382, "foot.R", (-3, -7, -21)),
    ("instep.R", 367, "foot.R", (-3, -7, -20)),
    ("knee.R", 186, "shin.R", (4, -8, -8)),
    ("guard.R", 198, "shin.R", (3, -8, -10)),
    ("hip.R", 153, "thigh.R", (0, -4, 6)),
    ("groin.R", 154, "thigh.R", (0, -2, 3)),
]
upper = [
    ("spine", 93, "tag_torso", (0, 0, 1)),
    ("neck", 180, "spine", (2, 0, 13)),
    ("upper_arm.L", 35, "spine", (6, 5, 12)),
    ("forearm.L", 220, "upper_arm.L", (11, 4, 4)),
    ("wrist.L", 238, "forearm.L", (13, -3, 5)),
    ("hand.L", 10, "wrist.L", (14, -6, 6)),
    ("fingers.L", 0, "hand.L", (15, -9, 6)),
    ("shoulder.L", 193, "upper_arm.L", (7, 4, 10)),
    ("elbow.L", 209, "forearm.L", (11, 4, 5)),
    ("palm.L", 9, "hand.L", (15, -8, 6)),
    ("clavicle.L", 157, "spine", (5, 4, 11)),
    ("pauldron.L", 165, "upper_arm.L", (6, 5, 12)),
    ("upper_arm.R", 64, "spine", (-4, -5, 13)),
    ("forearm.R", 270, "upper_arm.R", (-9, -9, 10)),
    ("wrist.R", 291, "forearm.R", (-5, -10, 9)),
    ("hand.R", 22, "wrist.R", (-2, -10, 8)),
    ("pauldron.R", 261, "upper_arm.R", (-6, -6, 14)),
    ("collar.L", 135, "spine", (7, 2, 11)),
    ("shoulder.R", 107, "upper_arm.R", (-4, -2, 13)),
]


def matrix(r, t):
    m = np.tile(np.eye(4), (len(t), 1, 1))
    m[:, :3, :3] = r
    m[:, :3, 3] = t
    return m


def tag(part, name):
    a = part[3][name]
    return matrix(
        Rotation.from_matrix(a[:, 3:].reshape(-1, 3, 3).transpose(0, 2, 1)).as_matrix(),
        a[:, :3],
    )


def apply(m, x):
    return x @ m[:, :3, :3].transpose(0, 2, 1) + m[:, None, :3, 3]


def fit(x, k, bones):
    # Points on a rigid segment keep a constant pairwise distance.
    c = fcluster(
        linkage(np.std([pdist(y) for y in x], axis=0), "complete"), 0.25, "distance"
    )
    mats = []
    for name, seed, parent, pivot in bones:
        y = x[:, c == c[seed]]
        assert y.shape[1] >= 1, name
        center = y.mean(1)
        a = y - center[:, None]
        cov = a.transpose(0, 2, 1) @ a[k]
        # Thin seam regions need a rotation prior about their unconstrained axis.
        if np.linalg.matrix_rank(a[k]) < 2:
            cov += 0.001 * mats[[b[0] for b in bones].index(parent)][:, :3, :3]
        u, _, vh = np.linalg.svd(cov)
        u[:, :, 2] *= np.linalg.det(u @ vh)[:, None]
        r = u @ vh
        mats.append(matrix(r, center - r @ center[k]))
    # Project each trajectory on the closest line between two bone trajectories.
    errors = np.stack([apply(m, x[k]) - x for m in mats], axis=2)
    gram = np.einsum("fvbi,fvci->vbc", errors, errors, optimize=True)
    d = gram.diagonal(axis1=1, axis2=2)
    a = d[:, :, None]
    b = d[:, None, :]
    w = np.clip((b - gram) / np.maximum(a + b - 2 * gram, 1e-10), 0, 1)
    w = np.rint(w * 255) / 255
    loss = w * w * a + (1 - w) ** 2 * b + 2 * w * (1 - w) * gram
    # Prefer a single influence when blending only improves quantization noise.
    loss += ((w > 0) & (w < 1)) * len(x) * 0.0004
    i, j = np.unravel_index(loss.reshape(len(d), -1).argmin(1), loss.shape[1:])
    v = np.arange(len(i))
    weights = np.zeros_like(d)
    weights[v, i] = w[v, i, j]
    weights[v, j] += 1 - w[v, i, j]
    return mats, weights


clips = []
legs = []
arms = []
for line in read("animation.cfg").decode().splitlines():
    if not line.strip() or not line.strip()[0].isdigit():
        continue
    start, count, loop, fps = map(int, line.split()[:4])
    name = line.split("//")[1].split()[0]
    clips.append((name, len(legs), count, fps, int(bool(loop))))
    for f in range(start, start + count):
        legs.append(
            157
            if name.startswith("TORSO")
            else f - 63
            if name.startswith("LEGS")
            else f
        )
        arms.append(151 if name.startswith("LEGS") else f)
assert len(clips) == 25
bind = legs.index(157, clips[22][1])
torso = tag(L, "tag_torso")[legs]
head = torso @ tag(U, "tag_head")[arms]
joints = {}


def add(name, parent, m):
    joints[name] = (list(joints).index(parent) if parent else -1, m)


def segment(part, k, defs, indices, base):
    mats, w = fit(part[0], k, defs)
    first = len(joints)
    for (name, _, parent, p), m in zip(defs, mats):
        m[:, :3, 3] += m[:, :3, :3] @ p
        add(name, parent, base @ m[indices])
    return first, w


lw = segment(L, 157, lower, legs, np.eye(4))
add("tag_torso", "pelvis", torso)
uw = segment(U, 151, upper, arms, torso)
hw = len(joints), np.ones((H[0].shape[1], 1))
add("tag_head", "neck", head)
add("tag_weapon", "hand.R", torso @ tag(U, "tag_weapon")[arms])
target = np.concatenate(
    [L[0][legs], apply(torso, U[0][arms]), apply(head, H[0][0])], axis=1
)
pos = target[bind]
weights = np.zeros((len(pos), len(joints)))
meshes = []
tris = []
offset = 0
for part, name, (first, w) in zip(
    (L, U, H), ("l_legs", "u_torso", "h_head"), (lw, uw, hw)
):
    weights[offset : offset + len(w), first : first + w.shape[1]] = w
    meshes.append((name, offset, len(w), sum(map(len, tris)), len(part[2])))
    tris.append(part[2] + offset)
    offset += len(w)
tri = np.concatenate(tris)
uv = np.concatenate([p[1] for p in (L, U, H)])


def rounded_meshes(strength):
    # Refine each surface separately. Split only edges carried by one bone,
    # so the new point follows the same rigid motion in every clip. Weld by
    # position for curvature but keep separate UVs on either side of a seam.
    points, tex, skin, trajectories, faces, parts = [], [], [], [], [], []
    rotations = [m[:, :3, :3] @ m[bind, :3, :3].T for _, m in joints.values()]
    for name, start, count, first, size in meshes:
        base = len(points)
        first_face = len(faces)
        sl = slice(start, start + count)
        points.extend(pos[sl])
        tex.extend(uv[sl])
        skin.extend(weights[sl])
        trajectories.extend(target[:, sl].transpose(1, 0, 2))
        triangles = tri[first:first + size]
        _, weld = np.unique(pos[sl], axis=0, return_inverse=True)
        # A split must agree on both sides of a UV seam. Exclude welded
        # locations that carry more than one distinct set of influences.
        rigid = np.full(count, -1)
        for v, joint in enumerate(weights[sl].argmax(axis=1)):
            if weights[start + v, joint] == 1:
                rigid[v] = joint
        lower, upper = np.full(count, len(joints)), np.full(count, -1)
        np.minimum.at(lower, weld, rigid)
        np.maximum.at(upper, weld, rigid)
        rigid[lower[weld] != upper[weld]] = -1
        normals = np.zeros((count, 3))
        neighbors = {}
        for a, b, c in triangles:
            n = np.cross(pos[c] - pos[a], pos[b] - pos[a])
            np.add.at(normals, weld[[a-start, b-start, c-start]], n)
            n /= max(np.linalg.norm(n), 1e-12)
            for i, j in ((a, b), (b, c), (c, a)):
                key = tuple(sorted((weld[i-start], weld[j-start])))
                neighbors.setdefault(key, []).append(n)
        normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
        splits = {}
        for a, b, c in triangles:
            local = [(base+a-start, base+b-start, base+c-start)]
            for i, j in ((a, b), (b, c), (c, a)):
                bone = rigid[i-start]
                if bone < 0 or bone != rigid[j-start]:
                    continue
                u, v = weld[i-start], weld[j-start]
                adjacent = neighbors[tuple(sorted((u, v)))]
                if len(adjacent) != 2 or adjacent[0] @ adjacent[1] < 0:
                    continue  # preserve boundaries, non-manifold edges and hard corners
                key = tuple(sorted((i, j)))
                if key not in splits:
                    # Cubic Hermite midpoint with tangents projected onto
                    # the endpoint tangent planes. Limit bulges on long edges.
                    e = pos[j] - pos[i]
                    delta = strength * ((e @ normals[v])*normals[v]
                                        - (e @ normals[u])*normals[u]) / 8
                    length = np.linalg.norm(delta)
                    if length < 0.025:
                        continue
                    delta *= min(1, 0.25 / length)
                    splits[key] = len(points)
                    points.append((pos[i] + pos[j])/2 + delta)
                    tex.append((uv[i] + uv[j])/2)
                    skin.append(weights[i])
                    trajectories.append((target[:, i] + target[:, j])/2 + rotations[bone] @ delta)
                mid = splits[key]
                x, y = base+i-start, base+j-start
                for k, face in enumerate(local):
                    if x in face and y in face:
                        z = face[(face.index(y)+1) % 3]
                        local[k:k+1] = [(x, mid, z), (mid, y, z)]
                        break
            source = np.cross(pos[b] - pos[a], pos[c] - pos[a])
            for x, y, z in local:
                refined = np.cross(points[y] - points[x], points[z] - points[x])
                if refined @ source <= 0:
                    raise ValueError(f"Invalid winding in {name} at {a}, {b}, {c}")
            faces.extend(local)
        parts.append((name, base, len(points)-base, first_face, len(faces)-first_face))
    return (np.asarray(points), np.asarray(tex), np.asarray(skin),
            np.stack(trajectories, axis=1), np.asarray(faces), parts)


if args.smooth:
    pos, uv, weights, target, tri, meshes = rounded_meshes(args.smooth)

print(
    f"{len(tri)} triangles, {len(pos)} vertices, {len(legs)} frames, {len(joints)} joints"
)


# MD3 and IQM use clockwise triangles. Accumulate outward normals across
# duplicated UV seams and build tangent space for the original UV layout.
a, b, c = tri.T
e = pos[b] - pos[a]
f = pos[c] - pos[a]
du = uv[b] - uv[a]
dv = uv[c] - uv[a]
det = du[:, 0] * dv[:, 1] - dv[:, 0] * du[:, 1]


def accum(v):
    out = np.zeros_like(pos)
    for idx in tri.T:
        np.add.at(out, idx, v)
    return out


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-12)


normal = accum(np.cross(f, e))
_, inv = np.unique(pos, axis=0, return_inverse=True)
smooth = np.zeros_like(pos)
np.add.at(smooth, inv, normal)
normal = unit(smooth[inv])
t = accum((e * dv[:, 1, None] - f * du[:, 1, None]) * np.sign(det[:, None]))
bit = accum((f * du[:, 0, None] - e * dv[:, 0, None]) * np.sign(det[:, None]))
t = unit(t - normal * (normal * t).sum(1, keepdims=True))
sign = np.where((np.cross(normal, t) * bit).sum(1) < 0, -1, 1)
tangent = np.column_stack([t, sign])
ids = np.argsort(-weights, axis=1)[:, :4]
wt = np.rint(np.take_along_axis(weights, ids, axis=1) * 255).astype("u1")
assert np.all(wt.sum(1) == 255)
ids[wt == 0] = 0
strings = bytearray(1)


def string(s):
    n = len(strings)
    strings.extend(s.encode() + b"\0")
    return n


def pack(fmt, *a):
    return struct.pack("<" + fmt, *a)


material = string(args.material)
meshdata = b"".join(pack("6I", string(n), material, *v) for n, *v in meshes)
animdata = b"".join(pack("3IfI", string(n), *v) for n, *v in clips)
jointdata = bytearray()
posedata = bytearray()
channels = []
world = [m for _, m in joints.values()]
decoded = []
for name, (parent, m) in joints.items():
    local = np.linalg.inv(world[parent]) @ m if parent >= 0 else m
    q = Rotation.from_matrix(local[:, :3, :3]).as_quat()
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0:
            q[i] *= -1
    values = np.column_stack((local[:, :3, 3], q, np.ones((len(q), 3))))
    jointdata.extend(pack("Ii10f", string(name), parent, *values[bind]))
    low = values.min(0).astype("<f")
    step = (np.ptp(values, axis=0) / 65535).astype("<f")
    mask = step > 1e-11
    step[~mask] = 0
    posedata.extend(
        pack("iI20f", parent, sum(1 << i for i in np.flatnonzero(mask)), *low, *step)
    )
    encoded = (
        np.rint((values[:, mask] - low[mask]) / step[mask]).clip(0, 65535).astype("<u2")
    )
    channels.append(encoded)
    restored = np.tile(low, (len(q), 1))
    restored[:, mask] += encoded * step[mask]
    mat = matrix(Rotation.from_quat(restored[:, 3:7]).as_matrix(), restored[:, :3])
    decoded.append(decoded[parent] @ mat if parent >= 0 else mat)
frames = np.concatenate(channels, axis=1)
actual = np.zeros_like(target)
for j, m in enumerate(decoded):
    sel = weights[:, j] > 0
    actual[:, sel] += (
        apply(m @ np.linalg.inv(world[j][bind]), pos[sel]) * weights[sel, j, None]
    )
error = np.linalg.norm(target - actual, axis=2)
print(
    "RMS, p95, max",
    np.sqrt(np.mean(error**2)),
    np.percentile(error, 95),
    error.max(),
    np.unravel_index(error.argmax(), error.shape),
)
bounds = np.column_stack(
    (
        actual.min(1) - 0.05,
        actual.max(1) + 0.05,
        np.linalg.norm(actual[:, :, :2], axis=2).max(1) + 0.05,
        np.linalg.norm(actual, axis=2).max(1) + 0.05,
    )
)
data = bytearray(124)


def put(blob):
    off = len(data)
    data.extend(blob)
    data.extend(bytes(-len(data) % 4))
    return off


arrays = bytearray()
for i, arr in enumerate((pos, uv, normal, tangent, ids, wt)):
    off = put(arr.astype("<f" if i < 4 else "u1").tobytes())
    arrays.extend(pack("5I", i, 0, 7 if i < 4 else 1, arr.shape[1], off))
fields = [
    len(strings),
    put(strings),
    len(meshes),
    put(meshdata),
    6,
    len(pos),
    put(arrays),
    len(tri),
    put(tri.astype("<u4").tobytes()),
    0,
    len(joints),
    put(jointdata),
    len(joints),
    put(posedata),
    len(clips),
    put(animdata),
    len(legs),
    frames.shape[1],
    put(frames.tobytes()),
    put(bounds.astype("<f").tobytes()),
    0,
    0,
    0,
    0,
]
data[:124] = pack("16s27I", b"INTERQUAKEMODEL", 2, len(data), 0, *fields)
if error.max() > 0.55 or not np.isfinite(error).all():
    raise ValueError("Visor animation fit exceeded tolerance")
args.output.write_bytes(data)
