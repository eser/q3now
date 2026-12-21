// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// IQM v2. All offsets are absolute, aligned byte positions.
export function encodeIQM({ meshes, streams, indices, bones, clips, frames, bounds }) {
  const strings = [0];
  function name(value) {
    const bytes = new TextEncoder().encode(value);
    if (!bytes.length || bytes.length >= 64 || bytes.includes(0)) throw Error("Invalid IQM name: " + value);
    const offset = strings.length;
    strings.push(...bytes, 0);
    return offset;
  }
  const sections = [];
  let size = 124;
  function section(bytes) {
    const start = size;
    sections.push([start, bytes]);
    size += Math.ceil(bytes.byteLength / 4) * 4;
    return start;
  }
  function records(rows, layout) {
    if (!rows.length) return 0;
    const data = new Uint8Array(rows.length * layout.length * 4);
    const view = new DataView(data.buffer);
    let at = 0;
    for (const row of rows) {
      if (row.length !== layout.length) throw Error("IQM record size mismatch");
      row.forEach((n, i) => {
        if (!Number.isFinite(Math.fround(n))) throw Error("Non-finite IQM value");
        if (layout[i] === "f") view.setFloat32(at, n, true);
        else view.setUint32(at, n, true);
        at += 4;
      });
    }
    return section(data);
  }
  const meshOffset = records(meshes.map(m => [name(m.name), name(m.material),
    m.firstVertex, m.vertexCount, m.firstTriangle, m.triangleCount]), "iiiiii");
  const jointOffset = records(bones.map(b => [name(b.name), b.parent, ...b.bind]), "iiffffffffff");
  const animOffset = records(clips.map(c => [name(c.name), c.first, c.count, c.fps, +c.loop]), "iiifi");
  const channels = [];
  const poses = frames.length ? bones.map(({parent}, i) => {
    let mask = 0;
    const low = [], scale = [];
    for (let k = 0; k < 10; k++) {
      const values = frames.map(frame => Math.fround(frame[i][k]));
      const min = Math.min(...values), step = Math.fround((Math.max(...values) - min) / 65535);
      low.push(min);
      scale.push(step);
      // The Vulkan reader requires a nonempty channel stream even for constant poses.
      if (step || (i === 0 && k === 0)) {
        mask |= 1 << k;
        channels.push(values.map(x => step ? Math.min(65535, Math.round((x - min) / step)) : 0));
      }
    }
    return [parent, mask, ...low, ...scale];
  }) : [];
  const poseOffset = records(poses, "ii" + "f".repeat(20));
  const keys = new Uint8Array(2 * channels.length * frames.length);
  const keyView = new DataView(keys.buffer);
  channels.forEach((channel, c) => channel.forEach((v, f) =>
    keyView.setUint16((f * channels.length + c) * 2, v, true)));
  const arrays = streams.map((values, type) => {
    const bytes = type >= 4;
    const data = bytes ? Uint8Array.from(values) : new Uint8Array(Float32Array.from(values).buffer);
    return [type, 0, bytes ? 1 : 7, [3, 2, 3, 4, 4, 4][type], section(data)];
  });
  if (new Uint8Array(new Uint32Array([1]).buffer)[0] !== 1) throw Error("Little-endian host required");
  const fields = [strings.length, section(Uint8Array.from(strings)), meshes.length, meshOffset,
    arrays.length, streams[0].length / 3, records(arrays, "iiiii"),
    indices.length / 3, section(new Uint8Array(Uint32Array.from(indices).buffer)), 0,
    bones.length, jointOffset, poses.length, poseOffset, clips.length, animOffset,
    frames.length, channels.length, section(keys), records(bounds, "ffffffff"), 0, 0, 0, 0];
  const bytes = new Uint8Array(size);
  bytes.set(new TextEncoder().encode("INTERQUAKEMODEL"));
  new Uint32Array(bytes.buffer, 16, 27).set([2, size, 0, ...fields]);
  for (const [offset, data] of sections) bytes.set(data, offset);
  return bytes;
}
