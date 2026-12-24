// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_DIFFUSE_MEAN_H
#define WIRED_RENDER_DIFFUSE_MEAN_H

#include <math.h>
#include <stddef.h>
#include <stdint.h>

// Bound the work per opaque image. Decode before averaging, ignoring alpha.
static inline void wired_diffuse_mean( const uint8_t *rgba, unsigned width,
		unsigned height, int srgb, float mean[3] )
{
	unsigned nx = width < 32 ? width : 32, ny = height < 32 ? height : 32;
	// Jitter within each cell so repeating patterns do not always hit
	// the same texel. A fixed seed keeps the result stable across loads.
	uint32_t seed = 1;
	unsigned counts[256][3] = {{0}};
	for ( unsigned y = 0; y < ny; ++y ) {
		for ( unsigned x = 0; x < nx; ++x ) {
			seed = 1664525u*seed + 1013904223u;
			unsigned col = ((256*x + (seed >> 24))*width)/(256*nx);
			unsigned row = ((256*y + ((seed >> 16)&255))*height)/(256*ny);
			const uint8_t *pixel = rgba + 4*((size_t)row*width + col);
			for ( int j = 0; j < 3; ++j ) ++counts[pixel[j]][j];
		}
	}
	float sum[3] = {0};
	for ( int i = 1; i < 256; ++i ) {
		if ( !(counts[i][0] | counts[i][1] | counts[i][2]) ) continue;
		float c = i/255.f;
		if ( srgb ) c = c <= .04045f ? c/12.92f : powf((c+.055f)/1.055f, 2.4f);
		for ( int j = 0; j < 3; ++j ) sum[j] += counts[i][j]*c;
	}
	for ( int j = 0; j < 3; ++j ) mean[j] = sum[j]/(nx*ny);
}

// A small linear mip for CPU bounce rays. The source pixels may be freed
// immediately after registration, particularly on Vulkan.
#define WIRED_DIFFUSE_EDGE 32
typedef struct wiredDiffuseMap_s {
	unsigned width, height;
	int clamp;
	uint8_t rgb[WIRED_DIFFUSE_EDGE * WIRED_DIFFUSE_EDGE][3];
} wiredDiffuseMap_t;

static inline void wired_diffuse_map( wiredDiffuseMap_t *map, const uint8_t *rgba,
		unsigned width, unsigned height, int srgb, int clamp )
{
	map->width = width < WIRED_DIFFUSE_EDGE ? width : WIRED_DIFFUSE_EDGE;
	map->height = height < WIRED_DIFFUSE_EDGE ? height : WIRED_DIFFUSE_EDGE;
	map->clamp = clamp;
	float linear[256];
	for ( int i = 0; i < 256; ++i ) {
		float c = i/255.f;
		linear[i] = !srgb ? c : c <= .04045f ? c/12.92f : powf((c+.055f)/1.055f, 2.4f);
	}
	uint32_t seed = 1;
	for ( unsigned y = 0; y < map->height; ++y )
		for ( unsigned x = 0; x < map->width; ++x ) {
			float sum[3] = {0};
			// Up to sixteen stratified taps per cell, including each
			// source pixel exactly once for images up to 128 square.
			unsigned x0 = x*width/map->width, y0 = y*height/map->height;
			unsigned w = (x+1)*width/map->width-x0, h = (y+1)*height/map->height-y0;
			unsigned nx = w < 4 ? w : 4, ny = h < 4 ? h : 4;
			for ( unsigned j = 0; j < ny; ++j )
				for ( unsigned i = 0; i < nx; ++i ) {
					seed = 1664525u*seed + 1013904223u;
					unsigned u = x0 + ((256*i+(seed>>24))*w)/(256*nx);
					unsigned v = y0 + ((256*j+((seed>>16)&255))*h)/(256*ny);
					const uint8_t *pixel = rgba + 4*((size_t)v*width+u);
					for ( int c = 0; c < 3; ++c ) sum[c] += linear[pixel[c]];
				}
			for ( int c = 0; c < 3; ++c )
				map->rgb[y*map->width+x][c] = (uint8_t)(.5f + 255.f*sum[c]/(nx*ny));
		}
}

static inline float wired_diffuse_coord( float uv, int size, int clamp, int indices[2] )
{
	uv = clamp ? fminf(1, fmaxf(0, uv)) : uv-floorf(uv);
	float x = uv*size-.5f;
	int base = (int)floorf(x);
	for ( int i = 0; i < 2; ++i ) {
		int p = base+i;
		if ( p < 0 ) p = clamp ? 0 : size-1;
		if ( p >= size ) p = clamp ? size-1 : 0;
		indices[i] = p;
	}
	return x-base;
}

static inline void wired_diffuse_sample( const wiredDiffuseMap_t *map, const float uv[2], float rgb[3] )
{
	int x[2], y[2];
	float s = wired_diffuse_coord( uv[0], map->width, map->clamp, x );
	float t = wired_diffuse_coord( uv[1], map->height, map->clamp, y );
	for ( int c = 0; c < 3; ++c ) {
		float row[2];
		for ( int j = 0; j < 2; ++j ) {
			unsigned start = y[j]*map->width;
			row[j] = (1-s)*map->rgb[start+x[0]][c] + s*map->rgb[start+x[1]][c];
		}
		rgb[c] = ((1-t)*row[0] + t*row[1])/255.f;
	}
}

#endif
