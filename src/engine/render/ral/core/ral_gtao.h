// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_GTAO_H
#define WIRED_RAL_GTAO_H
#include <math.h>

typedef struct {
    float radius, intensity;
    int quality, show;
} wired_gtao_t;

static inline int wired_gtao_slices(int q) { return q <= 0 ? 2 : q == 1 ? 3 : q == 2 ? 4 : 6; }
static inline int wired_gtao_steps(int q) { return q <= 0 ? 2 : q == 1 ? 3 : q == 2 ? 4 : 5; }

static inline int wired_gtao_active(int enabled, int show, int reader, int *hold) {
    *hold = reader ? 8 : *hold > 0 ? *hold - 1 : 0;
    return enabled && (show || *hold);
}

// Current view coordinates use right/up/forward. Engine axes are forward/left/up.
// Store one camera per AO resolve, independent of TAA availability.
typedef struct { float origin[3], basis[3][3], scale[3]; } wired_gtao_camera_t;
typedef struct { float rows[3][4]; } wired_gtao_motion_t;

static inline wired_gtao_motion_t wired_gtao_motion(wired_gtao_camera_t *previous,
        const float origin[3], const float axis[3][3], float tanX, float tanY) {
    wired_gtao_camera_t current;
    wired_gtao_motion_t motion = {{{0}}};
    for (int i=0; i<3; ++i) {
        current.origin[i] = origin[i];
        current.basis[0][i] = -axis[1][i];
        current.basis[1][i] = axis[2][i];
        current.basis[2][i] = axis[0][i];
    }
    current.scale[0] = 0.5f/fmaxf(tanX,0.001f);
    current.scale[1] = -0.5f/fmaxf(tanY,0.001f);
    current.scale[2] = 1.0f;
    for (int row=0; row<3; ++row) {
        for (int i=0; i<3; ++i) {
            float k = previous->basis[row][i]*previous->scale[row];
            for (int col=0; col<3; ++col)
                motion.rows[row][col] += k*current.basis[col][i];
            motion.rows[row][3] += k*(origin[i]-previous->origin[i]);
        }
    }
    *previous = current;
    return motion;
}

// Dispatch 2 reuses pixel coordinates. Compare the complete stored projection
// and pose, so even a small FOV change still takes the reprojected path.
static inline int wired_gtao_prepare_mode(const wired_gtao_camera_t *a, const wired_gtao_camera_t *b) {
    for (int i=0; i<3; ++i) {
        if (a->origin[i]!=b->origin[i] || a->scale[i]!=b->scale[i]) return 1;
        for (int j=0; j<3; ++j)
            if (a->basis[i][j]!=b->basis[i][j]) return 1;
    }
    return 2;
}

/* Forward depth, six float4s. OpenGL window depth halves the near term. */
typedef struct { float x, y, nearTerm, radius, intensity, slices, steps, farTerm, phase, prepare, reserved[2]; wired_gtao_motion_t motion; } wired_gtao_params_t;
static inline wired_gtao_params_t wired_gtao_params(wired_gtao_t ao, float fovX, float fovY,
        float nearTerm, float farTerm, wired_gtao_camera_t *previous,
        const float origin[3], const float axis[3][3]) {
    const float k = 0.00872664626f;
    wired_gtao_params_t p = { tanf(fovX*k), tanf(fovY*k), nearTerm, ao.radius, ao.intensity,
        (float)wired_gtao_slices(ao.quality), (float)wired_gtao_steps(ao.quality), farTerm, 0, 0, {0,0}, {{{0}}} };
    wired_gtao_camera_t prior = *previous;
    p.motion = wired_gtao_motion(previous,origin,axis,p.x,p.y);
    p.prepare = (float)wired_gtao_prepare_mode(&prior, previous);
    return p;
}
// Zero disables history. Alternate the two interleaved direction sets.
static inline int wired_gtao_phase(int valid, int phase) {
    return valid ? 1 + (phase & 1) : 0;
}
#endif
