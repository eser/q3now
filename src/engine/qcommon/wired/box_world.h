// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_BOX_WORLD_H
#define WIRED_BOX_WORLD_H
#include <stddef.h>

typedef struct wired_box_world wired_box_world;
typedef struct { float x,y,z; } wired_box_vec;

typedef struct {
    float weight,capacity,overload,delay,margin,nudge,breakSpeed,minAge,maxAge,maxAngle;
} wired_box_structure;
enum { WIRED_BOX_FREE, WIRED_BOX_FIXED, WIRED_BOX_STRESSED, WIRED_BOX_COMPOUND, WIRED_BOX_CRUSHED };

// Seal an axis-aligned stack after placing all members. Angles are radians.
int wired_box_seal(wired_box_world *w,int group,wired_box_structure config);
int wired_box_state(const wired_box_world *w,int handle);

// Y up. Handles are stable until removal or reset. All boxes have unit mass.
size_t wired_box_bytes(void);
void wired_box_reset(wired_box_world *w,float floorY,float gravity);
int wired_box_add(wired_box_world *w,int group,wired_box_vec center,wired_box_vec half,float yaw);
void wired_box_remove(wired_box_world *w,int group);
// One-shot motion thresholds sampled at each fixed step. Read crossings
// in simulation order after stepping, before adding or removing boxes.
void wired_box_watch(wired_box_world *w,int handle,float distance,float tiltRadians,float floorY);
int wired_box_crossing(wired_box_world *w,wired_box_vec *position,float *age);
void wired_box_step(wired_box_world *w,float seconds);
void wired_box_impulse(wired_box_world *w,int handle,wired_box_vec point,wired_box_vec impulse);
int wired_box_pose(const wired_box_world *w,int handle,wired_box_vec *center,wired_box_vec *angles);
#endif
