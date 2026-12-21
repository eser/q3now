// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import { WebIO } from "@gltf-transform/core";
import { mat4, mat3, vec3 } from "gl-matrix";
import { bake, inverse, mul, pose } from "./animation.mjs";
import { encodeIQM } from "./iqm.mjs";

const basis = mat4.fromXRotation(mat4.create(), Math.PI/2);
const pathOK = s => typeof s === "string" && /^[a-z0-9_-]+(\/[a-z0-9_-]+)*$/.test(s) && s.length <= 48;

export async function openGLB(bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length < 20 || bytes.length > 64*1024*1024)
    throw Error("Invalid GLB length");
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  if (view.getUint32(0,true) !== 0x46546c67 || view.getUint32(4,true) !== 2 ||
      view.getUint32(8,true) !== bytes.length || view.getUint32(12,true) > 4*1024*1024)
    throw Error("Expected a self-contained GLB 2.0");
  const io = new WebIO();
  const input = await io.binaryToJSON(bytes);
  const j = input.json;
  if (j.asset?.version !== "2.0" || j.extensionsUsed?.length || j.buffers?.length !== 1 ||
      j.buffers[0].uri || j.images?.some(i => i.uri) || j.scenes?.length !== 1 ||
      j.nodes?.length > 1024 || j.accessors?.some(a => a.sparse || !Number.isSafeInteger(a.count) || a.count < 1) ||
      j.accessors?.reduce((n,a) => n+a.count,0) > 4000000)
    throw Error("Unsupported GLB resources, scenes, extensions or accessor budget");
  const visited = new Set();
  function visit(i, depth) {
    if (visited.has(i) || !j.nodes?.[i] || depth > 128) throw Error("Invalid GLB hierarchy");
    visited.add(i);
    for (const child of j.nodes[i].children ?? []) visit(child, depth+1);
  }
  for (const i of j.scenes[0].nodes ?? []) visit(i, 0);
  if (visited.size !== j.nodes?.length) throw Error("Disconnected GLB hierarchy");
  return io.readJSON(input);
}

export const saveGLB = document => new WebIO().writeBinary(document);

function packWeights(weights) {
  if (weights.some(w => !Number.isFinite(w) || w < 0 || w > 1)) throw Error("Invalid bone weight");
  const sum = weights.reduce((a,b) => a+b,0);
  if (sum < 1e-6) throw Error("Zero bone weights");
  const bytes = weights.map(w => Math.round(w * 255/sum));
  bytes[0] += 255 - bytes.reduce((a,b) => a+b,0);
  return bytes;
}

function materialPath(material, index, id, files, materials) {
  if (!material) return "*white";
  const path = index ? id + "_" + index : id;
  if (materials.has(path)) return materials.get(path).base;
  const color = material.getBaseColorTexture(), normal = material.getNormalTexture();
  const orm = material.getMetallicRoughnessTexture(), ao = material.getOcclusionTexture();
  if (!color || !!normal !== !!orm || (ao && ao !== orm) || material.getAlphaMode() !== "OPAQUE"
      || material.getBaseColorFactor().some(x => x !== 1) || material.getEmissiveTexture()
      || material.getEmissiveFactor().some(x => x !== 0) || material.getDoubleSided()
      || (orm && (material.getMetallicFactor() !== 1 || material.getRoughnessFactor() !== 1 ||
          material.getNormalScale() !== 1 || material.getOcclusionStrength() !== 1)))
    throw Error("Expected opaque baked base color and optional normal + packed ORM");
  function put(texture, info, suffix) {
    if (!texture) return null;
    const bytes = texture.getImage();
    if (!bytes || texture.getMimeType() !== "image/png" || info.getTexCoord() !== 0)
      throw Error("Expected embedded PNG on UV0");
    const name = path + suffix + ".png";
    if (name.length >= 64) throw Error("Material path too long");
    files.set(name, bytes.slice());
    return name;
  }
  const record = {name:material.getName(), base:put(color, material.getBaseColorTextureInfo(), "_basecolor"),
    normal:put(normal, material.getNormalTextureInfo(), "_normal"),
    orm:put(orm, material.getMetallicRoughnessTextureInfo(), "_orm")};
  materials.set(path, record);
  return record.base;
}

// Pure file-in/files-out API for worker and CLI. No implicit URL resolution.
export async function compileGLB(bytes, {id, materialId = id, units = 1, fps = 30, meshOrder} = {}) {
  if (!pathOK(id) || !pathOK(materialId) || !Number.isFinite(units) || units <= 0) throw Error("Invalid asset ID or unit scale");
  const root = (await openGLB(bytes)).getRoot();
  const files = new Map(), materials = new Map();
  const instances = root.listNodes().filter(n => n.getMesh());
  const skin = instances[0]?.getSkin();
  if (!instances.length || instances.some(n => n.getSkin() !== skin))
    throw Error("Expected static meshes or a single shared skin");
  const joints = skin?.listJoints() ?? [];
  if (skin && (!joints.length || joints.length > 128 || new Set(joints).size !== joints.length))
    throw Error("Invalid joint count");
  const nodes = [], bones = [];
  function append(node) {
    let p = node.getParentNode();
    while (p && !joints.includes(p)) p = p.getParentNode();
    if (p && !nodes.includes(p)) append(p);
    const parent = nodes.indexOf(p), world = mul(basis, node.getWorldMatrix());
    const bind = pose(parent < 0 ? world : mul(bones[parent].inverse, world), units);
    const name = node.getName() || "joint_" + nodes.length;
    if (bones.some(b => b.name === name)) throw Error("Duplicate joint " + name);
    nodes.push(node);
    bones.push({name, parent, bind, inverse:inverse(world)});
  }
  for (const j of joints) if (!nodes.includes(j)) append(j);
  const remap = joints.map(j => nodes.indexOf(j));
  const ibm = skin?.getInverseBindMatrices();
  let bindSpace;
  for (const [i,j] of joints.entries()) {
    const m = mul(j.getWorldMatrix(), ibm ? ibm.getElement(i, []) : mat4.create());
    bindSpace ??= m;
    if (m.some((v,k) => !Number.isFinite(v) || Math.abs(v-bindSpace[k]) > 0.0005))
      throw Error("Rest pose and inverse bind matrices disagree");
  }
  const streams = Array.from({length:skin ? 6 : 4}, () => []);
  const model = {meshes:[], streams, indices:[], bones, frames:[], clips:[], bounds:[]};
  if (meshOrder) {
    if (new Set(meshOrder).size !== meshOrder.length || meshOrder.length !== instances.length || meshOrder.some(name => !instances.some(n => n.getName() === name)))
      throw Error("Missing required mesh");
    instances.sort((a,b) => meshOrder.indexOf(a.getName())-meshOrder.indexOf(b.getName()));
  }
  for (const node of instances) {
    const transform = mul(basis, bindSpace ?? node.getWorldMatrix());
    const linear = mat3.fromMat4(mat3.create(), transform);
    const normalMatrix = mat3.normalFromMat4(mat3.create(), transform);
    if (!normalMatrix || mat4.determinant(transform) <= 0) throw Error("Apply mirrored or singular mesh transforms");
    for (const [pi, p] of node.getMesh().listPrimitives().entries()) {
      const count = p.getAttribute("POSITION")?.getCount(), idx = p.getIndices();
      const firstVertex = streams[0].length/3, firstTriangle = model.indices.length/3;
      const indexCount = idx?.getCount() ?? count;
      if (!count || p.getMode() !== 4 || p.listTargets().length || indexCount%3 || !indexCount ||
          count >= 65536 || firstVertex+count > 131072 || indexCount >= 393216 ||
          model.indices.length+indexCount > 393216 || model.meshes.length >= 64)
        throw Error("Expected bounded triangle meshes without morph targets");
      const attrs = ["POSITION","TEXCOORD_0","NORMAL","TANGENT","JOINTS_0","WEIGHTS_0"]
        .slice(0,streams.length).map(s => p.getAttribute(s));
      if (attrs.some((a,k) => a?.getCount() !== count || a.getElementSize() !== [3,2,3,4,4,4][k])
          || p.getAttribute("WEIGHTS_1") || p.getAttribute("COLOR_0"))
        throw Error("Export positions, UV0, normals, tangents and at most four influences per vertex");
      const mat = p.getMaterial();
      const material = materialPath(mat, root.listMaterials().indexOf(mat), materialId, files, materials);
      const name = (node.getName() || "mesh_" + model.meshes.length) + (pi ? "_" + pi : "");
      model.meshes.push({name, material, firstVertex, vertexCount:count, firstTriangle, triangleCount:indexCount/3});
      for (let i=0; i<count; i++) {
        const [v,uv,n,t,j,w] = attrs.map(a => a.getElement(i, []));
        vec3.transformMat4(v,v,transform);
        vec3.scale(v,v,units);
        vec3.transformMat3(n,n,normalMatrix);
        vec3.normalize(n,n);
        vec3.transformMat3(t,t,linear);
        vec3.normalize(t,t);
        if (![...v,...uv,...n,...t].every(x => Number.isFinite(Math.fround(x))) ||
            !vec3.length(n) || !vec3.length(t) || Math.abs(t[3]) !== 1) throw Error("Invalid vertex");
        streams[0].push(...v); streams[1].push(...uv); streams[2].push(...n); streams[3].push(...t);
        if (skin) {
          if (j.some(x => !Number.isInteger(x) || x < 0 || x >= joints.length)) throw Error("Invalid joint index");
          const order = [0,1,2,3].sort((a,b) => w[b]-w[a]);
          streams[4].push(...order.map(k => remap[j[k]]));
          streams[5].push(...packWeights(order.map(k => w[k])));
        }
      }
      for (let i=0; i<indexCount; i+=3) {
        const face = [0,2,1].map(k => idx ? idx.getScalar(i+k) : i+k);
        if (face.some(v => !Number.isInteger(v) || v < 0 || v >= count)) throw Error("Invalid triangle index");
        model.indices.push(...face.map(v => firstVertex+v));
      }
    }
  }
  if (!model.meshes.length) throw Error("No primitives");
  bake(root,model,nodes,basis,units,fps);
  const manifest = {version:1, id, model:id+".iqm", units, meshes:model.meshes, materials:[...materials.values()],
    joints:bones.length, frames:model.frames.length, clips:model.clips};
  files.set(manifest.model,encodeIQM(model));
  files.set(id+".json",new TextEncoder().encode(JSON.stringify(manifest,null,2)+"\n"));
  return {manifest,files};
}
