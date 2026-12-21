// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Offline q3now authoring. All transforms are relative to the common Z-up rig.
import { NodeIO } from "@gltf-transform/core";
import { quat, vec3 } from "gl-matrix";
import { readFile, writeFile } from "node:fs/promises";
import { inverse, mul, pose } from "./animation.mjs";

const io = new NodeIO();
const sub = (a,b) => vec3.subtract([],a,b);
const product = (a,b) => quat.multiply([],a,b);
const inv = q => quat.invert([],q);
const unit = v => {
  if (vec3.length(v) < 1e-5) throw Error("Coincident joint pivots");
  return vec3.normalize([],v);
};
const align = (a,b) => quat.rotationTo([],unit(a),unit(b));
const transform = (node,root) => pose(mul(inverse(root.getWorldMatrix()),node.getWorldMatrix()),1);
const rotation = t => t.slice(3,7);
const sides = ["L","R"];
const roles = ["pelvis","spine","tag_torso","tag_head","tag_weapon",
  ...sides.flatMap(s => ["thigh","shin","foot","upper_arm","forearm","wrist"].map(n => n+"."+s))];

function rig(doc, aliases = {}) {
  const joints = doc.getRoot().listSkins()[0].listJoints();
  const nodes = Object.fromEntries(roles.map(role => {
    const node = joints.find(n => n.getName() === (aliases[role] ?? role));
    if (!node) throw Error("Missing joint " + role);
    return [role,node];
  }));
  for (const side of sides) {
    const role = "pad."+side;
    if (!aliases[role]) continue;
    const pad = joints.find(n => n.getName() === aliases[role]);
    if (!pad || pad.getParentNode() !== nodes["upper_arm."+side].getParentNode())
      throw Error("Expected a sibling shoulder pad for "+side);
    nodes[role] = pad;
  }
  const root = nodes.pelvis.getParentNode();
  function snapshot() {
    return Object.fromEntries(roles.map(r => [r,transform(nodes[r],root).slice(0,7)]));
  }
  return {nodes,root,snapshot,bind:snapshot()};
}

function extract(doc) {
  const {bind,snapshot} = rig(doc);
  const clips = doc.getRoot().listAnimations().map(anim => {
    const {wiredFps:fps,wiredLoop:loop} = anim.getExtras();
    const tracks = anim.listChannels().map(c => {
      const node = c.getTargetNode(), s = c.getSampler(), path = c.getTargetPath();
      const times = s.getInput().getArray();
      if (!(fps > 0) || !times.length || times.some((t,i) => Math.abs(t*fps-i)>0.001)
          || !["rotation","translation"].includes(path) || times.length !== s.getOutput().getCount())
        throw Error("Expected uniformly baked rig tracks");
      return {node,path,values:s.getOutput(),rest:node.getMatrix()};
    });
    const frames = Array.from({length:tracks[0].values.getCount()},(_,i) => {
      for (const {node,path,values} of tracks) {
        if (values.getCount() !== tracks[0].values.getCount()) throw Error("Unequal track lengths");
        const value = values.getElement(i,[]);
        if (path === "rotation") node.setRotation(value);
        else node.setTranslation(value);
      }
      return snapshot();
    });
    for (const t of tracks) t.node.setMatrix(t.rest);
    return {name:anim.getName(),fps,loop,frames};
  });
  return {version:1,bind,clips};
}

// Preserve recipient bone lengths. The source elbow picks the bend plane.
function elbowTarget(shoulder, pole, goal, upper, lower) {
  const reach = sub(goal,shoulder);
  const axis = unit(reach);
  const d = Math.min(upper+lower-0.001,Math.max(Math.abs(upper-lower)+0.001,vec3.length(reach)));
  const along = (upper*upper-lower*lower+d*d)/(2*d);
  const bend = sub(pole,shoulder);
  vec3.scaleAndAdd(bend,bend,axis,-vec3.dot(bend,axis));
  if (vec3.length(bend)<1e-5) return null;
  const center = vec3.scaleAndAdd([],shoulder,axis,along);
  const radius = Math.sqrt(Math.max(0,upper*upper-along*along));
  return [vec3.scaleAndAdd([],center,unit(bend),radius),vec3.scaleAndAdd([],shoulder,axis,d)];
}

function retarget(target, bind, frame, name) {
  const {nodes,root,bind:rest} = target;
  const world = node => transform(node,root);
  const delta = r => product(rotation(frame[r]),inv(rotation(bind[r])));
  function orient(r,q) {
    const parent = nodes[r].getParentNode();
    nodes[r].setRotation(product(inv(rotation(world(parent))),q));
  }
  const pelvis = nodes.pelvis;
  pelvis.setTranslation(vec3.add([],rest.pelvis,sub(frame.pelvis,bind.pelvis)));
  orient("pelvis",delta("pelvis"));
  orient("tag_torso",delta("tag_torso"));
  const shoulders = sub(bind["upper_arm.L"],bind["upper_arm.R"]);
  const yaw = quat.setAxisAngle([], [0,0,1], Math.atan2(-shoulders[0],shoulders[1]));
  const neckAxis = sub(rest.tag_head,rest.tag_torso);
  const turn = product(delta("spine"),yaw);
  const lean = align(vec3.transformQuat([],neckAxis,turn),sub(frame.tag_head,frame.tag_torso));
  orient("spine",product(lean,turn));
  orient("tag_head",delta("tag_head"));
  for (const side of sides) {
    const key = n => n+"."+side;
    const targets = {...frame};
    const shoulder = key("upper_arm"), elbow = key("forearm"), wrist = key("wrist");
    if (!name.startsWith("BOTH_")) {
      const origin = world(nodes[shoulder]);
      const offset = sub(world(nodes.tag_torso),frame.tag_torso);
      const arm = elbowTarget(origin,vec3.add([],frame[elbow],offset),vec3.add([],frame[wrist],offset),
        vec3.distance(rest[shoulder],rest[elbow]),vec3.distance(rest[elbow],rest[wrist]));
      if (arm) {
        targets[shoulder] = origin;
        [targets[elbow],targets[wrist]] = arm;
      }
    }
    for (const [a,b] of [["thigh","shin"],["shin","foot"],["upper_arm","forearm"],["forearm","wrist"]]) {
      const r = key(a), end = key(b);
      const axis = sub(rest[end],rest[r]);
      const base = product(delta(r),align(axis,sub(bind[end],bind[r])));
      const correction = align(vec3.transformQuat([],axis,base),sub(targets[end],targets[r]));
      orient(r,product(correction,base));
    }
    const pad = nodes[key("pad")];
    if (pad) {
      // Follow arm elevation without twisting or compressing the plates.
      const axis = nodes[elbow].getTranslation();
      const raised = vec3.transformQuat([],axis,nodes[shoulder].getRotation());
      const swing = align(axis,raised);
      pad.setRotation(quat.slerp([],quat.create(),swing,0.90));
    }
    orient(key("foot"),delta(key("foot")));
  }
  // Match vertical foot travel without stretching the recipient's leg bones.
  if (!name.startsWith("BOTH_")) {
    const floor = p => Math.min(p["foot.L"][2],p["foot.R"][2]);
    const t = [...pelvis.getTranslation()];
    t[2] += floor(rest)+floor(frame)-floor(bind)-floor(target.snapshot());
    pelvis.setTranslation(t);
  }
  orient("tag_weapon",rotation(frame.tag_weapon));
  const socket = nodes.tag_weapon;
  const grip = sub(frame.tag_weapon,frame["wrist.R"]);
  socket.setTranslation(vec3.transformQuat([],grip,inv(rotation(world(socket.getParentNode())))));
}

// Keep the 6+6 attack and 5+4 transition windows contiguous for the view model.
const limits = {BOTH_DEATH1:3,BOTH_DEATH2:3,BOTH_DEATH3:3,TORSO_GESTURE:3,
  LEGS_WALKCR:3,LEGS_WALK:4,LEGS_RUN:6,LEGS_BACK:4,LEGS_SWIM:2,
  LEGS_IDLECR:1,LEGS_TURN:2};

function checkViewFrames(clips) {
  // cg_weapons.c maps absolute torso frames into fixed first-person windows.
  const windows = [["TORSO_ATTACK",6],["TORSO_ATTACK2",6],["TORSO_DROP",5],
    ["TORSO_RAISE",4],["TORSO_STAND",1]];
  const start = clips.findIndex(c => c.name === windows[0][0]);
  for (const [i,[name,count]] of windows.entries()) {
    const clip = clips[start+i];
    if (clip?.name !== name || clip.frames.length !== count)
      throw Error("Incompatible first-person frame range at "+name);
  }
}

// Both segmented playback and the full-body preview inherit this socket.
// Keep the planted stance and lift the chest over a three-second cycle.
function breathe(waist, phase) {
  const lift = (1 - Math.cos(2 * Math.PI * phase)) / 2;
  const t = [...waist.getTranslation()];
  t[2] += 0.22 * lift;
  waist.setTranslation(t);
  waist.setRotation(product(quat.setAxisAngle([], [0,1,0], -0.018 * lift),waist.getRotation()));
}

// The source attack starts in a different stance. Transfer its relative
// motion onto the ready pose, keeping the gaze steady through recoil.
function recoilPose(ready, start, frame, weight) {
  const result = {...ready};
  for (const key of ["spine","tag_head","tag_weapon","upper_arm.L","upper_arm.R",
                     "forearm.L","forearm.R","wrist.L","wrist.R"]) {
    const delta = product(rotation(frame[key]),inv(rotation(start[key])));
    const position = vec3.scaleAndAdd([],ready[key],sub(frame[key],start[key]),weight);
    const turn = quat.slerp([],quat.create(),delta,key === "tag_head" ? weight * .2 : weight);
    result[key] = [...position,...product(turn,rotation(ready[key]))];
  }
  return result;
}

function apply(doc,bank,aliases,compact) {
  if (bank.version !== 1) throw Error("Unsupported motion bank");
  checkViewFrames(bank.clips);
  const target = rig(doc,aliases);
  const ready = aliases.recoilFromStand && bank.clips.find(c => c.name === "TORSO_STAND").frames[0];
  const buffer = doc.getRoot().listBuffers()[0];
  for (const a of doc.getRoot().listAnimations()) {
    const data = new Set(a.listSamplers().flatMap(s => [s.getInput(),s.getOutput()]));
    for (const c of a.listChannels()) c.dispose();
    for (const s of a.listSamplers()) s.dispose();
    a.dispose();
    for (const d of data) if (d.listParents().length === 1) d.dispose();
  }
  const accessor = (type,data) => doc.createAccessor().setBuffer(buffer)
    .setType(type).setArray(Float32Array.from(data));
  for (const {name,frames,fps,loop} of bank.clips) {
    const n = compact ? Math.min(limits[name] ?? frames.length,frames.length) : frames.length;
    const idle = name === "LEGS_IDLE";
    const rate = idle ? n/3 : fps*n/frames.length;
    const anim = doc.createAnimation(name).setExtras({wiredFps:rate,wiredLoop:loop});
    const input = accessor("SCALAR",Array.from({length:n},(_,i)=>i/rate));
    const tracks = Object.values(target.nodes).flatMap(node =>
      ["translation","rotation"].map(path => ({node,path,data:[]})));
    const rest = tracks.map(t => t.node.getMatrix());
    const waist = target.nodes.tag_torso;
    const waistRest = [...waist.getTranslation()];
    for (let i=0;i<n;i++) {
      const index = loop ? Math.round(i*frames.length/n) : Math.round(i*(frames.length-1)/Math.max(1,n-1));
      // Retargeting sets the waist rotation but uses its existing local
      // translation for the arm solve. Never carry a breath into the next key.
      if (idle) waist.setTranslation(waistRest);
      let frame = frames[idle ? 0 : index];
      if (ready && name === "TORSO_ATTACK")
        frame = recoilPose(ready, frames[0], frame, i === n-1 ? 0 : .62);
      retarget(target,bank.bind,frame,name);
      if (idle) breathe(waist, i/n);
      for (const {node,path,data} of tracks) {
        if (path === "translation") data.push(...node.getTranslation());
        else {
          const q = node.getRotation();
          data.push(...(data.length && quat.dot(q,data.slice(-4))<0 ? quat.scale([],q,-1) : q));
        }
      }
    }
    if (idle) {
      const z = tracks.find(t => t.node === waist && t.path === "translation").data;
      for (let i=0;i<n;i++) {
        const height = z[3*i+2] - waistRest[2];
        if (Math.abs(height - (z[3*((n-i)%n)+2] - waistRest[2])) > 1e-5 ||
            height < -1e-5 || height > 0.22001)
          throw Error("Idle waist drift at key " + i);
      }
    }
    tracks.forEach(({node,path,data},i) => {
      node.setMatrix(rest[i]);
      const output = accessor(path === "rotation" ? "VEC4":"VEC3",data);
      const sampler = doc.createAnimationSampler().setInput(input).setOutput(output);
      anim.addSampler(sampler).addChannel(doc.createAnimationChannel()
        .setSampler(sampler).setTargetNode(node).setTargetPath(path));
    });
  }
}

const [mode,source,output,bankFile,profile] = process.argv.slice(2);
const doc = await io.read(source);
if (mode === "extract") {
  await writeFile(output,JSON.stringify(extract(doc)),{flag:"wx"});
} else if (["full","compact"].includes(mode)) {
  apply(doc,JSON.parse(await readFile(bankFile)),JSON.parse(await readFile(profile)),mode === "compact");
  await writeFile(output,await io.writeBinary(doc),{flag:"wx"});
} else throw Error("Use extract, full or compact");
