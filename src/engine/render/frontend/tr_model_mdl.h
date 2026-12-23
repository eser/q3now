// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
tr_model_mdl.h  —  Q1 MDL alias model loader, shared across all renderers.

Builds a synthetic md3Header_t blob in hunk memory for mod->md3[lod].
===========================================================================
*/
#pragma once

#include "../../qcommon/q_shared.h"
#include "../../qcommon/qfiles.h"
#include "tr_public.h"

#include "render_mdl.h"

/*
MDL_BuildMD3Buffer
------------------
Parse an MDL file (buffer/filesize), upload skins via R_Q1_CreateImageFn
(must have been registered before this call), and build a self-contained
synthetic md3Header_t blob allocated with ri.Malloc.

On success:
  *outBuf  = pointer to the allocated md3 blob (caller must ri.Free it)
  *outSize = size of the blob in bytes
  returns qtrue

On failure: returns qfalse, *outBuf = NULL.

The resulting blob is a valid md3 layout in little-endian format so that
each renderer can pass it straight to its own static R_LoadMD3().

Skin shader names use the convention "*mdl_<path hash>_skin<N>" so that
the renderers find them via R_FindShader after upload.
*/
qboolean MDL_BuildMD3Buffer( const void *buffer, int filesize,
                              const char *modName,
                              void **outBuf, int *outSize );

/*
MDL_DeriveAnimRanges — pure prefix-grouping of frame names into animation ranges.

Given the per-frame names carried from the Q1 .mdl (via md3Frame_t.name), derive
one range per contiguous run of frames whose name shares the same label (the name
with its trailing digits stripped: "walk1".."walk8" -> label "walk"). This is the
Q1-animation-range derivation the renderer's GetMDLAnimations query returns and the
cgame CG_ParseMDLAnimations consumes. Kept pure (frame-name array in, range array
out — no renderer state) so it is directly unit-testable.

  frameNames : numFrames entries of char[16] (the md3Frame_t.name values)
  out        : filled with up to maxOut { label, first_frame, num_frames }
  returns    : the number of ranges written.
*/
int MDL_DeriveAnimRanges( const char (*frameNames)[16], int numFrames,
                          mdlAnimRange_t *out, int maxOut );
