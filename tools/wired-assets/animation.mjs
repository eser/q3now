// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import { mat4, quat, vec3 } from "gl-matrix";

export const mul = (a, b) => mat4.multiply(mat4.create(), a, b);
export function inverse(m) {
  const result = mat4.invert(mat4.create(), m);
  if (!result) throw Error("Singular transform");
  return result;
}

export function pose(matrix, units, previous) {
  const t = vec3.create(), q = quat.create(), s = vec3.create();
  mat4.decompose(q, t, s, matrix);
  quat.normalize(q, q);
  const reconstructed = mat4.fromRotationTranslationScale(mat4.create(), q, t, s);
  if (matrix.some((v, i) => !Number.isFinite(v) || Math.abs(v - reconstructed[i]) > 0.0001)
      || s.some(v => v < 1e-6)) throw Error("Unsupported joint shear, reflection or scale");
  if (previous && quat.dot(q, previous.slice(3, 7)) < 0) quat.scale(q, q, -1);
  return [...vec3.scale(t, t, units), ...q, ...s];
}

function track(channel, animated) {
  const node = channel.getTargetNode(), path = channel.getTargetPath();
  const sampler = channel.getSampler(), mode = sampler.getInterpolation();
  if (!animated.has(node) || !["LINEAR", "STEP"].includes(mode)
      || !["translation", "rotation", "scale"].includes(path))
    throw Error("Expected LINEAR or STEP transforms on the skeleton");
  const times = sampler.getInput().getArray(), values = sampler.getOutput();
  if (!times.length || values.getCount() !== times.length || values.getType() !==
      (path === "rotation" ? "VEC4" : "VEC3") ||
      times.some((t, i) => !Number.isFinite(t) || t < 0 || (i && t <= times[i-1])))
    throw Error("Invalid animation keys");
  let index = 0;
  return {
    end: times.at(-1),
    sample(t) {
      while (index + 1 < times.length && times[index+1] <= t) index++;
      const value = values.getElement(index, []);
      if (mode === "LINEAR" && index + 1 < times.length && t > times[index]) {
        const u = (t - times[index]) / (times[index+1] - times[index]);
        const next = values.getElement(index+1, []);
        if (path === "rotation") quat.slerp(value, value, next, u);
        else vec3.lerp(value, value, next, u);
      }
      if (path === "rotation") node.setRotation(value);
      if (path === "translation") node.setTranslation(value);
      if (path === "scale") node.setScale(value);
    }
  };
}

// Bounds use the same byte weights and bind transforms as the IQM draw.
function frameBounds([positions, , , , joints, weights], palette) {
  const lo = [Infinity, Infinity, Infinity], hi = lo.map(x => -x);
  let xy = 0, radius = 0;
  const p = vec3.create(), tmp = vec3.create();
  for (let i = 0; i < positions.length / 3; i++) {
    vec3.zero(p);
    for (let k = i*4; k < i*4+4 && weights[k]; k++) {
      vec3.set(tmp, positions[i*3], positions[i*3+1], positions[i*3+2]);
      vec3.transformMat4(tmp, tmp, palette[joints[k]]);
      vec3.scaleAndAdd(p, p, tmp, weights[k]/255);
    }
    vec3.min(lo, lo, p);
    vec3.max(hi, hi, p);
    xy = Math.max(xy, p[0]**2 + p[1]**2);
    radius = Math.max(radius, vec3.squaredLength(p));
  }
  return [...lo.map(x => x-0.05), ...hi.map(x => x+0.05), Math.sqrt(xy)+0.05, Math.sqrt(radius)+0.05];
}

// Bound CPU work for sampled frame bounds, which stream one pose at a time.
const maxVertexFrames = 16_000_000;

export function bake(root, model, nodes, basis, units, fps) {
  const animated = new Map();
  for (const n of nodes)
    for (let p = n; p && !animated.has(p); p = p.getParentNode())
      animated.set(p, p.getMatrix());
  const {frames, clips, bones, bounds, streams} = model;
  if (root.listAnimations().length > 64) throw Error("Too many IQM clips");
  for (const animation of root.listAnimations()) {
    if (animation.listChannels().length > 384) throw Error("Too many animation tracks");
    const tracks = animation.listChannels().map(c => track(c, animated));
    const rate = animation.getExtras().wiredFps ?? fps;
    const duration = tracks.reduce((end, t) => Math.max(end, t.end), 0);
    const count = Math.round(duration * rate) + 1;
    if (!tracks.length || !Number.isFinite(rate) || rate <= 0 || rate > 240 ||
        count + frames.length > 1024 || (count + frames.length)*(streams[0].length / 3) > maxVertexFrames)
      throw Error("Invalid clip or animation exceeds Wired frame budget");
    const name = animation.getName() || 'clip_' + clips.length;
    if (clips.some(c => c.name === name)) throw Error("Duplicate clip " + name);
    clips.push({name, first: frames.length, count, fps: rate, loop: animation.getExtras().wiredLoop === true});
    for (let f = 0; f < count; f++) {
      const time = count === 1 ? 0 : Math.fround(duration * f / (count-1));
      for (const t of tracks) t.sample(time);
      const world = nodes.map(n => mul(basis, n.getWorldMatrix()));
      frames.push(bones.map(({parent}, i) => pose(parent < 0 ? world[i] :
        mul(inverse(world[parent]), world[i]), units, frames.at(-1)?.[i])));
      const palette = bones.map((b, i) => {
        const m = mul(world[i], b.inverse);
        for (let j = 12; j < 15; j++) m[j] *= units;
        return m;
      });
      bounds.push(frameBounds(streams, palette));
    }
    for (const [node, matrix] of animated) node.setMatrix(matrix);
  }
}
