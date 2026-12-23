// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#pragma once

typedef struct {
	float x, y, w, h;
	int rgb, label;
} wired_paint_t;

typedef struct {
	int count, used;
#ifdef __APPLE__
    unsigned char *rgba;
#endif
	wired_paint_t items[4096];
	char text[65536];
} wired_picture_t;

typedef enum {
	WIRED_POINTER_UNKNOWN, WIRED_POINTER_TAP, WIRED_POINTER_CLICK
} wired_pointer_kind_t;

#ifdef __APPLE__
#ifdef __cplusplus
extern "C" {
#endif
enum { WIRED_SCENE_W = 1280, WIRED_SCENE_H = 720 };
void *wired_scene_create(const void *bytes, unsigned length);
int wired_scene_art(void *scene,const void *bytes,unsigned size);
void wired_scene_paint(void *scene,wired_picture_t *picture);
void wired_scene_destroy(void *scene);
void wired_scene_begin(void *scene, const float *view);
// xyz, size, yaw, roll, cut, flash, bottom, pitch, noShadow, local Y pivot
int wired_scene_model(void *scene, const char *name, const float *params);
int wired_scene_render(void *scene, unsigned char *rgba);
double wired_surface_clock(void);
void *wired_surface_attach(int x, int y, int width, int height, int screenW, int screenH);
enum { WIRED_POINTER_MOVE, WIRED_POINTER_PRESS, WIRED_SPACE, WIRED_RETURN, WIRED_ESCAPE, WIRED_PREVIOUS, WIRED_NEXT,
       WIRED_DIGIT_ONE, WIRED_INPUT_COUNT = WIRED_DIGIT_ONE + 5 };
void wired_surface_input(void *surface, void *worker, int active, int taps, int pressure);
wired_pointer_kind_t wired_surface_click_kind(void *surface, double stamp);
void wired_surface_input_probe(void *surface, void *worker, int delay, int action, float dx, float dy);
enum { WIRED_INPUT_DEVICE, WIRED_INPUT_SDL, WIRED_INPUT_TAP, WIRED_INPUT_PRESSURE };
int wired_canvas_input(void *worker, int action, float dx, float dy, double stamp, int source);
void wired_surface_pump(void *surface, void *worker, int automated);
void wired_surface_detach(void *surface);
void wired_surface_enqueue(void *surface, const wired_picture_t *picture, int x, int y, double stamp);
unsigned wired_surface_devices(void *surface);
unsigned wired_surface_completed(void *surface);
unsigned wired_surface_presented(void *surface);
#ifdef __cplusplus
}
#endif
#endif
