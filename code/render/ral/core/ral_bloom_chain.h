// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_BLOOM_CHAIN_H
#define WIRED_RAL_BLOOM_CHAIN_H
#include "ral_optics.h"

enum { WIRED_EXTRACT, WIRED_KARIS, WIRED_DOWN, WIRED_UP, WIRED_COMPOSITE, WIRED_BLOOM_PROGRAMS };
enum { WIRED_BLOOM_TARGETS = 2 * WIRED_BLOOM_MAX_LEVELS, WIRED_BLOOM_SOURCE = WIRED_BLOOM_TARGETS };
typedef struct {
    unsigned program, input, extra, target, width, height;
} wiredBloomPass_t;
typedef struct {
    float settings[4], centerScale[4], tintPower[4];
    unsigned count;
    wiredBloomPass_t passes[WIRED_BLOOM_TARGETS + 1];
} wiredBloomChain_t;

// GL and WebGPU sample TAA history read-only. Reuse the full-size extraction
// target for the result, and keep tent sums separate from their input mips.
static inline int wired_bloom_chain(const ralOptics_t *o, unsigned w, unsigned h,
        wiredBloomChain_t *chain) {
    ralBloomPlan_t p;
    if (!Ral_BloomPlanBuild(&o->bloom,w,h,&p) || !p.levels) return 0;
    chain->settings[0] = o->bloom.threshold;
    chain->settings[1] = (float)o->bloom.thresholdMode;
    chain->settings[2] = p.compositeScale;
    chain->settings[3] = o->spread;
    unsigned n = 0;
    chain->passes[n++] = (wiredBloomPass_t){WIRED_EXTRACT,WIRED_BLOOM_SOURCE,WIRED_BLOOM_SOURCE,0,w,h};
    for (unsigned i=1; i<=p.levels; ++i)
        chain->passes[n++] = (wiredBloomPass_t){i==1 ? WIRED_KARIS : WIRED_DOWN,i-1,i-1,i,p.width[i],p.height[i]};
    unsigned top = p.levels;
    for (unsigned i=p.levels-1; i>0; --i) {
        unsigned dst = WIRED_BLOOM_MAX_LEVELS+i;
        chain->passes[n++] = (wiredBloomPass_t){WIRED_UP,top,i,dst,p.width[i],p.height[i]};
        top = dst;
    }
    chain->passes[n++] = (wiredBloomPass_t){WIRED_COMPOSITE,top,p.levels,0,w,h};
    chain->count = n;
    return n == p.passCount;
}
#endif
