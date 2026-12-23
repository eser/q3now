# Wired model compiler

See [Wired asset architecture](../../WIRED-ASSETS.md) for the editor project
model, runtime format choices and local distribution rules.

The editable interchange file is a self-contained glTF 2.0 binary (.glb).
The compiler returns IQM v2, PNG textures and a JSON build manifest. Its input
is a byte array and its output is a map of virtual paths to byte arrays.
No disk access or HTTP requests are needed during conversion.

## Build locally

From the repository root, with Node 22 or newer and the SW3Z tool built,
run the following commands. The CLI creates a fresh output directory and
refuses to overwrite an existing directory.

```sh
npm ci --ignore-scripts --prefix tools/wired-assets
npm test --prefix tools/wired-assets
node tools/wired-assets/cli.mjs source.glb build/model-stage models/example recipe.json
tools/sw3z-archiver/cmd/sw3z/sw3z a build/model.sw3z build/model-stage
tools/sw3z-archiver/cmd/sw3z/sw3z t build/model.sw3z
```

The optional recipe is a JSON object. For example, these settings reproduce
the mesh order expected by the local Visor character when the asset ID is
`characters/visor/models/visor_natural` and the model is already in game units.

```json
{
  "units": 1,
  "fps": 30,
  "materialId": "characters/visor/models/visor",
  "meshOrder": ["l_legs", "u_torso", "h_head"]
}
```

Keep this character and packages containing it local. The example names refer
to installed data. The tests construct an original triangle rig in memory.

## Browser integration

Bundle `worker.mjs` as a module worker. The CLI and worker share the same
compiler. An editor can call `openGLB(bytes)` to get a glTF Transform document,
edit it, and serialize it with `saveGLB(document)`. Store the original and
edited GLB separately. Send a copy to the worker for preview or packaging.

```js
import { openGLB, saveGLB } from "./compiler.mjs";

const document = await openGLB(new Uint8Array(await file.arrayBuffer()));
const worker = new Worker(new URL("./worker.mjs", import.meta.url), {type:"module"});
let revision = 0;
worker.onmessage = ({data}) => {
  if (data.request !== revision) return;
  if (data.error) return showBuildError(data.error);
  preview(data.manifest, data.files);
};
async function rebuild() {
  const request = ++revision;
  const bytes = (await saveGLB(document)).slice();
  if (request === revision)
    worker.postMessage({request, bytes, options:{id:"models/example"}}, [bytes.buffer]);
}
```

The host owns file selection, undo, storage, cancellation, preview and packaging.
Terminate the worker when closing a project. Use trusted local files during
development. This importer has size checks but has not been hardened for a
public upload service.

## Supported input

- One scene, triangle primitives, UV0, normals and tangents. Apply mirrored
  transforms before export. Input is Y-up. The compiler maps (x, y, z) to
  (x, -z, y), scales translations and positions by `units`, and flips winding.
- Static meshes or a shared skin with up to 128 joints. Rest transforms must
  agree with inverse binds. Use up to four influences. Keep joint and clip names
  unique and below 64 UTF-8 bytes. Each primitive becomes one IQM mesh.
- LINEAR and STEP skeletal channels are sampled to uniform IQM frames.
  Set animation extras `wiredFps` and `wiredLoop` for per-clip timing.
  The default is 30 Hz without looping. The last sample includes the endpoint.
  Up to 64 clips and 1024 frames share the model budget. Bounds computation
  permits up to 16 million vertices summed across all frames. IQM interpolates
  sampled poses, so STEP transitions may soften between samples.
- Use opaque PNG base color, optionally with tangent normal and packed ORM
  (occlusion, roughness, metallic). Use white for unused occlusion. Bake
  factors into the images. The renderer chooses texture sampling. Materials
  without a texture need baking, and primitives without a material use *white.
- External resources, multiple skins, morph targets, sparse accessors, glTF
  extensions, vertex colors and cubic splines are outside this profile.
  PNGs remain byte-identical for the current Metal and Vulkan IQM loaders.
  KTX2 support for this path is pending.

## Canvas mesh libraries

For TASK-87, Wired's Metal and WebGPU canvases read a self-contained GLB 2.0
library directly. The native and WASM builds use the same
[loader](../../src/engine/render/frontend/wired_glb.c). The editor compiler
above still produces IQM. A canvas library has a narrower authoring contract.

- Use a single embedded buffer with tightly packed, non-sparse accessors.
  Each uniquely named mesh has one root node with identity placement and
  one indexed triangle primitive. Bake transforms before export. The app
  supplies placement per draw.
- Supply float32 `POSITION` VEC3, normalized uint8 `COLOR_0` VEC4 in linear
  space and uint16 indices. Lighting uses face normals and opaque colours.
- For PBR, use float32 `TEXCOORD_0` VEC2 and one shared opaque material.
  Bind the same embedded PNG (up to 2048²) to `occlusionTexture` and
  `metallicRoughnessTexture` with unit factors. Sample linear red as
  occlusion, green as perceptual roughness and blue as metallic. Use nearest
  filtering and clamp to edge. Libraries without materials get a matte texel.
- For skins, supply inverse bind matrices and four influences per vertex.
  Use uint8/uint16 joint indices and float32 or normalized uint8/uint16
  weights. Each skin has at most 128 joints, with 255 across the library.
  Up to 64 independent clips loop together. STEP and LINEAR translation,
  scale and quaternion rotation tracks may each write a node component once.
  Instances of the same mesh share a pose. Morphs, separate material maps,
  required extensions and authored punctual lights are outside this subset.
- The limits are 16 MiB per file, 1 MiB of JSON, 128 meshes, 500,000 vertices
  and 1,500,000 indices. Each frame allows 512 draws and 3,000,000 submitted
  indices before the shadow pass replays the geometry.

For lighting equations, regenerate Metal with
`node src/engine/render/ral/backends/webgpu/canvas_brdf.mjs --generate`.
The web build checks that output and extracts the matching functions from
the portable WGSL catalog.

## Project boundary

A future map document can reference the asset ID in each instance and keep
its transform, gameplay properties, brushes, collision and lighting editable.
Model revisions can then replace preview resources without rewriting geometry
into every map instance. Keep the asset ID stable across content changes.
Cache builds by source bytes, recipe and compiler version. The manifest is
build metadata. Existing Wired maps still use their own BSP pipeline.

## Editable Visor revisions

Use [the local Blender revision procedure](../../WIRED-ASSETS.md#rebuilding-visor).
`tools/visor_build.sh` exports a GLB and recipe, runs this CLI, then adds the
editable Blender source and masked neutral atlas to a private delta. The
launcher verifies and applies it in `pax01.sw3z`. Keep the compiler independent
of private source files, game-specific tint selection and archive packaging.

### Offline q3now humanoid animation

See [local humanoid motion library](../../WIRED-ASSETS.md#local-humanoid-motion-library).
The [local motion workflow](../../WIRED-ASSETS.md#local-humanoid-motion-library)
reads private inputs from `assets/_sources/models/visor/` and
`assets/_sources/models/bastion/`. Keep generated test exports under `build/`.

Run `node humanoid.mjs extract source.glb bank.json` on a baked Z-up Visor rig.
Use `node humanoid.mjs full target.glb output.glb bank.json profile.json`
for both geometry variants. Bastion's `compact.glb` has fewer vertices and
the same frame counts as `full.glb`. Both keep all jump frames and animate
breathing through the waist socket with the lower body planted.
The profile maps anatomical roles to joint names. See ../bastion/humanoid.json.
Targets need a pelvis under a common rig root, identity rest joint rotations,
and the same socket hierarchy and units as Bastion. The solver transfers torso lean and
targets each wrist relative to the waist socket. A two-bone solve uses the
sampled elbow to choose the bend direction. Legs follow the sampled joint
directions with vertical foot correction. Foot locking and individual finger
contact remain unsolved. The browser compiler still takes
ordinary animated GLB as input.

For private launcher imports, [the WVD2 procedure](../../WIRED-ASSETS.md#rebuilding-visor)
uses the original demo as the common base for separate Visor and Bastion
patches. Both characters ship locally in one pax01.sw3z. Patch generation
and verification stay outside the browser compiler.

For external legacy brush maps see [Wired map projects](../../tests/TASK-80.md).
The separate map driver reads project-local sources and publishes derived
packages. The portable GLB compiler retains its byte-array interface.
