// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { dirname, join } from "node:path";
import { compileGLB } from "./compiler.mjs";

const [source, output, id, options] = process.argv.slice(2);
if (!id) throw Error("Usage: node cli.mjs source.glb new-output-directory model/id [options.json]");
const recipe = options ? JSON.parse(await readFile(options, "utf8")) : {};
const {manifest,files} = await compileGLB(new Uint8Array(await readFile(source)), {...recipe,id});
await mkdir(output);
for (const [name,bytes] of files) {
  const path = join(output,name);
  await mkdir(dirname(path),{recursive:true});
  await writeFile(path,bytes,{flag:"wx"});
}
console.log(manifest.model,manifest.meshes.length,"meshes",manifest.joints,"joints",manifest.clips.length,"clips",manifest.frames,"frames");
