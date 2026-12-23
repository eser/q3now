// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_OPTICS_H
#define WIRED_RAL_OPTICS_H
#include "ral_bloom.h"

#define WIRED_HDR_DEFAULT "1"
#define WIRED_HDR_RANGE "0", "1"
#define WIRED_HDR_CONTROL 18
#define WIRED_OPTICAL_CONTROL_COUNT (WIRED_HDR_CONTROL + 1)

/* Resolve per frame. Never overwrite archived preferences when HDR is off. */
static inline int wired_hdr_effect(int hdr, int requested) {
    return hdr ? requested : 0;
}

static inline float wired_hdr_exposure(int hdr, float requested) {
    return hdr ? requested : 1.0f;
}

#define WIRED_TONE_EXPOSURE "1.13"
#define WIRED_LOTTES_CONTRAST "1.51"
#define WIRED_LOTTES_WHITE "12"
#define WIRED_BLOOM_THRESHOLD "0.28"
#define WIRED_BLOOM_INTENSITY "0.43"
#define WIRED_OPTICAL_SPREAD "1"
#define WIRED_OPTICAL_CONTROLS \
    {"r_lottes_contrast", WIRED_LOTTES_CONTRAST, "0.5", "3"}, \
    {"r_lottes_hdr_max", WIRED_LOTTES_WHITE, "1", "64"}, \
    {"r_bloom", "1", "0", "1"}, {"r_bloomPasses", "2", "1", "4"}, \
    {"r_bloomThresholdMode", "0", "0", "2"}, \
    {"r_bloomThreshold", WIRED_BLOOM_THRESHOLD, "0", "65504"}, \
    {"r_bloomIntensity", WIRED_BLOOM_INTENSITY, "0", "65504"}, \
    {"r_opticalSpread", WIRED_OPTICAL_SPREAD, "0", "1.5"}, \
    {"r_hdr", WIRED_HDR_DEFAULT, WIRED_HDR_RANGE}

typedef struct {
    float contrast, white, spread;
    ralBloomSettings_t bloom;
} ralOptics_t;
#define WIRED_OPTICS_FROM_CONTROLS(c) { (c)[10]->value, (c)[11]->value, (c)[17]->value, \
    { (c)[12]->integer, (c)[13]->integer, (c)[14]->integer, (c)[15]->value, (c)[16]->value } }
#endif
