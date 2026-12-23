// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Run with Node 22+ from the repository root. No source images or external packages.
// Pass --check to compare the committed pixels without rewriting the textures.
import { readFileSync, writeFileSync } from "node:fs";
import { crc32, deflateSync, inflateSync } from "node:zlib";
import assert from "node:assert/strict";

const output = new URL("../content/textures/liquids/", import.meta.url);
const size = 1024;
const check = process.argv.includes("--check");
const mix = (a, b, t) => a + (b - a) * t;
const clamp = x => Math.max(0, Math.min(1, x));
const smooth = t => t * t * (3 - 2 * t);
const ramp = (a, b, x) => smooth(clamp((x - a) / (b - a)));
const wrap = (i, n) => (i % n + n) % n;

// Repeat the lattice, including the point offsets in the neighboring cells.
// Every octave has an integer frequency in UV space.
function random(i, j, n, seed) {
  let h = Math.imul(wrap(i, n), 0x68e31da4) ^ Math.imul(wrap(j, n), 0xb5297a4d) ^ seed;
  h = Math.imul(h ^ (h >>> 16), 0x7feb352d);
  h = Math.imul(h ^ (h >>> 15), 0x846ca68b);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

function noise(u, v, n, seed) {
  const x = u * n, y = v * n;
  const i = Math.floor(x), j = Math.floor(y);
  const sx = smooth(x - i), sy = smooth(y - j);
  return mix(
    mix(random(i, j, n, seed), random(i + 1, j, n, seed), sx),
    mix(random(i, j + 1, n, seed), random(i + 1, j + 1, n, seed), sx), sy
  ) - 0.5;
}

function fbm(u, v, n, seed, octaves) {
  let sum = 0, weight = 1;
  for (let k = 0; k < octaves; k++) {
    sum += weight * noise(u, v, n, seed + 7919 * k);
    weight *= 0.53;
    n *= 2;
  }
  return sum;
}

function cells(u, v, n, seed) {
  const x = u * n, y = v * n;
  let first = Infinity, second = Infinity, id = 0, dx = 0, dy = 0;
  for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; j++) {
    for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; i++) {
      const a = x - i - 0.15 - 0.7 * random(i, j, n, seed);
      const b = y - j - 0.15 - 0.7 * random(i, j, n, seed + 937);
      const d = a * a + b * b;
      if (d < first) {
        second = first;
        first = d;
        id = random(i, j, n, seed + 179);
        dx = a;
        dy = b;
      } else if (d < second) second = d;
    }
  }
  const radius = Math.sqrt(first);
  return { radius, gap: Math.sqrt(second) - radius, id, dx, dy };
}

function lava(u, v) {
  // Fold a broad temperature field into thin, incandescent currents.
  const a = u + 0.19 * fbm(u, v, 3, 19, 5);
  const b = v + 0.19 * fbm(u, v, 3, 82, 5);
  const x = a + 0.075 * fbm(a, b, 6, 50, 4);
  const y = b + 0.075 * fbm(a, b, 6, 21, 4);
  const vein = Math.abs(fbm(x, y, 7, 208, 5));
  const heat = clamp(0.57 + 0.49 * fbm(a, b, 4, 9, 5) +
    0.29 * Math.exp(-vein * 11) - 0.37 * vein + 0.09 * fbm(x, y, 45, 16, 4));
  return [102 + 153 * ramp(0, 0.55, heat), 7 + 232 * heat ** 2,
    3 + 136 * heat ** 5];
}

function lavacrust(u, v) {
  // Thin translucent edges cool to opaque broken basalt. RGB stays unassociated
  // with alpha so the moving lava layer shows through the cracks.
  const x = u + 0.078 * fbm(u, v, 4, 36, 7);
  const y = v + 0.078 * fbm(u, v, 4, 140, 7);
  const plate = cells(x, y, 6, 164);
  const grain = fbm(u, v, 58, 782, 4);
  const fracture = cells(x, y, 23, 413);
  const edge = plate.gap + 0.085 * grain + 0.09 * fbm(x, y, 9, 123, 5);
  const width = 0.035 + 0.12 * plate.id;
  const split = (1 - ramp(0.005, 0.052, fracture.gap)) * ramp(-0.1, 0.36, grain);
  const opacity = ramp(width - 0.04, width + 0.043, edge) * (1 - 0.64 * split);
  const glow = Math.exp(-Math.max(0, edge - width) * 17) + 0.46 * split;
  const stone = Math.max(5, 29 + grain * 38 + fracture.id * 10 + fbm(x, y, 12, 33, 5) * 20);
  return [stone + 172 * glow, 0.68 * stone + 36 * glow, 0.62 * stone + 4 * glow, opacity * 255];
}

function slime7e4(u, v) {
  // Filaments collect along the boundaries of slow eddies. Small circular
  // bubbles use a directional highlight and a dark meniscus.
  const x = u + 0.15 * fbm(u, v, 4, 45, 5);
  const y = v + 0.15 * fbm(u, v, 4, 112, 5);
  const flow = fbm(x, y, 6, 729, 5);
  const foam = Math.exp(-18 * Math.abs(flow - 0.12));
  const density = clamp(0.4 + 0.5 * flow + 0.33 * fbm(u, v, 3, 218, 5));
  let shine = 0, rim = 0;
  for (const n of [15, 42]) {
    const c = cells(u, v, n, 824 + n);
    const r = 0.032 + 0.19 * c.id ** 3;
    const mask = ramp(0.25, 0.62, c.id) * ramp(0.05, 0.42, density);
    const band = Math.exp(-Math.abs(c.radius - r) * 58) * mask;
    rim += band;
    shine += band * clamp(0.32 - 0.59 * (c.dx + c.dy) / r);
  }
  const light = clamp(density + 0.23 * foam + 0.09 * fbm(x, y, 74, 8, 3) - rim * 0.21);
  return [5 + 156 * light ** 2 + 136 * shine, 14 + 211 * light + 124 * shine,
    9 + 29 * light + 62 * shine];
}

function uint32(n) {
  const b = Buffer.alloc(4);
  b.writeUInt32BE(n);
  return b;
}

function chunk(name, data) {
  const payload = Buffer.concat([Buffer.from(name), data]);
  return Buffer.concat([uint32(data.length), payload, uint32(crc32(payload))]);
}

function bake(fn) {
  const channels = fn(0, 0).length;
  const stride = size * channels + 1;
  const raw = Buffer.alloc(size * stride);
  const pixel = (u, v) => fn(u, v).map(t => Math.round(clamp(t / 255) * 255));
  for (let j = 0; j < size; j++) {
    const v = (j + 0.5) / size;
    assert.deepEqual(pixel(0, v), pixel(1, v));
    assert.deepEqual(pixel(v, 0), pixel(v, 1));
    const row = j * stride;
    raw[row] = 1; // PNG Sub filter
    for (let i = 0; i < size; i++) {
      const color = pixel((i + 0.5) / size, v);
      for (let c = 0; c < channels; c++) {
        const at = row + 1 + i * channels + c;
        raw[at] = color[c];
      }
    }
    for (let i = row + stride - 1; i > row + channels; i--) raw[i] -= raw[i - channels];
  }
  const header = Buffer.concat([uint32(size), uint32(size), Buffer.from([8, channels === 4 ? 6 : 2, 0, 0, 0])]);
  const file = new URL(fn.name + ".png", output);
  const start = Buffer.concat([Buffer.from("89504e470d0a1a0a", "hex"), chunk("IHDR", header)]);
  if (check) {
    const png = readFileSync(file);
    assert.ok(png.subarray(0, start.length).equals(start));
    const end = start.length + 8 + png.readUInt32BE(start.length);
    assert.ok(inflateSync(png.subarray(start.length + 8, end)).equals(raw), fn.name);
  } else {
    writeFileSync(file, Buffer.concat([start, chunk("IDAT", deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]));
  }
  console.log(fn.name, size, channels, check ? "verified" : "written");
}

for (const fn of [lava, lavacrust, slime7e4]) bake(fn);
