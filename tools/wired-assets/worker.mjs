// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import { compileGLB } from "./compiler.mjs";

// Transfer a copy of the source buffer so the editor keeps its editable document.
self.onmessage = async ({data: {request, bytes, options}}) => {
  try {
    const {manifest, files} = await compileGLB(bytes, options);
    self.postMessage({request, manifest, files}, [...files.values()].map(file => file.buffer));
  } catch (error) {
    self.postMessage({request, error: error.message});
  }
};
