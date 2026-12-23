// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Byte layout shared by Metal and WebGPU. Palette slot zero is identity.
typedef struct {
    float position[3];
    uint8_t color[4];
    float uv[2];
    uint8_t joints[4], weights[4];
} wired_glb_vertex;

typedef struct {
    char name[96];
    uint32_t first, count;
} wired_glb_mesh;

typedef struct {
    uint32_t mesh_count, vertex_count, index_count, matrix_count, width, height;
    wired_glb_mesh *meshes;
    wired_glb_vertex *vertices;
    uint32_t *indices;
    uint8_t *orm;
    float *palette;
} wired_glb;

// The loader owns a private copy. The caller may discard the package bytes.
wired_glb *wired_glb_load(const void *bytes, uint32_t length);
int wired_glb_sample(wired_glb *library, float seconds);
void wired_glb_free(wired_glb *library);

#ifdef __cplusplus
}
#endif
