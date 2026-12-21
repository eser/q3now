// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import { test } from "node:test";
import assert from "node:assert/strict";
import { Document } from "@gltf-transform/core";
import { compileGLB, openGLB, saveGLB } from "./compiler.mjs";

const options = {id:"props/flag", units:2};
function fixture(animated = true) {
  const doc = new Document(), buffer = doc.createBuffer(), scene = doc.createScene();
  const attr = (type, values, ArrayType = Float32Array) =>
    doc.createAccessor().setBuffer(buffer).setType(type).setArray(new ArrayType(values));
  const p = doc.createPrimitive()
    .setAttribute("POSITION", attr("VEC3", [0,0,0, 1,0,0, 0,1,0]))
    .setAttribute("NORMAL", attr("VEC3", [0,0,1, 0,0,1, 0,0,1]))
    .setAttribute("TANGENT", attr("VEC4", [1,0,0,1, 1,0,0,1, 1,0,0,1]))
    .setAttribute("TEXCOORD_0", attr("VEC2", [0,0, 1,0, 0,1]));
  const node = doc.createNode("panel").setMesh(doc.createMesh().addPrimitive(p));
  scene.addChild(node);
  if (!animated) return doc;
  const root = doc.createNode("root"), tip = doc.createNode("tip");
  scene.addChild(root.addChild(tip));
  node.setSkin(doc.createSkin().addJoint(tip).addJoint(root));
  p.setAttribute("JOINTS_0",attr("VEC4", Array(12).fill(0),Uint8Array))
    .setAttribute("WEIGHTS_0",attr("VEC4",[1,0,0,0, 1,0,0,0, 1,0,0,0]));
  const sampler = doc.createAnimationSampler().setInput(attr("SCALAR",[0,1]))
    .setOutput(attr("VEC3",[0,0,0, 0,1,0]));
  doc.createAnimation("wave").setExtras({wiredLoop:true,wiredFps:2}).addSampler(sampler)
    .addChannel(doc.createAnimationChannel().setTargetNode(tip).setTargetPath("translation").setSampler(sampler));
  return doc;
}

test("editable GLB round trip, coordinate basis, winding and deterministic output", async () => {
  const doc = await openGLB(await saveGLB(fixture(false)));
  doc.getRoot().listNodes()[0].setTranslation([0,1,0]).setName("edited");
  const source = await saveGLB(doc);
  const result = await compileGLB(source,options);
  assert.deepEqual(result,await compileGLB(source,options));
  assert.equal(result.manifest.meshes[0].name,"edited");
  const bytes = result.files.get(result.manifest.model), h = new Uint32Array(bytes.buffer,16,27);
  assert.equal(h[1],bytes.length);
  assert.deepEqual([...new Uint32Array(bytes.buffer,h[11],3)],[0,2,1]);
  const offset = new Uint32Array(bytes.buffer,h[9],5)[4];
  assert.equal(new Float32Array(bytes.buffer,offset,3)[2],2);
});

test("parent order, weight remapping, loop, sampling and animated bounds", async () => {
  const {manifest,files} = await compileGLB(await saveGLB(fixture()),options);
  assert.deepEqual(manifest.clips,[{name:"wave",first:0,count:3,fps:2,loop:true}]);
  const bytes = files.get(manifest.model), h = new Uint32Array(bytes.buffer,16,27);
  assert.equal(h[13],2);
  assert.equal(h[19],3);
  const va = new Uint32Array(bytes.buffer,h[9],30);
  assert.equal(bytes[va[24]],1);
  assert.equal(bytes[va[29]],255);
  const bounds = new Float32Array(bytes.buffer,h[22],24);
  for (let i=0;i<3;i++) assert.ok(Math.abs(bounds[i*8+5]-(2.05+i)) < 1e-4);
});

test("reject bad IDs, unsupported data, invalid joint references and frame overflow", async () => {
  const doc = fixture();
  const source = await saveGLB(doc);
  await assert.rejects(compileGLB(source,{id:"../escape"}), /asset ID/);
  await assert.rejects(compileGLB(source.slice(0,-1),options), /GLB/);
  await assert.rejects(compileGLB(source,{...options,meshOrder:["missing"]}), /mesh/);
  doc.getRoot().listAnimations()[0].listSamplers()[0].getInput().setArray(new Float32Array([0,1000]));
  await assert.rejects(compileGLB(await saveGLB(doc),options), /budget/);
  const p = doc.getRoot().listMeshes()[0].listPrimitives()[0];
  p.getAttribute("JOINTS_0").getArray()[0] = 4;
  await assert.rejects(compileGLB(await saveGLB(doc),options), /joint index/);
  p.setAttribute("TANGENT",null);
  await assert.rejects(compileGLB(await saveGLB(doc),options), /tangents/);
});
