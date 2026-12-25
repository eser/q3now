// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_GTAO_CONTROL_H
#define WIRED_RENDER_GTAO_CONTROL_H
#include "tr_public.h"
#include "../ral/core/ral_gtao.h"
typedef struct { cvar_t *enabled, *radius, *intensity, *quality, *show; } wired_gtao_controls_t;
static inline void wired_gtao_register(wired_gtao_controls_t *c, const refimport_t *ri) {
#if FEAT_AO
    if (!ri->Cvar_Get || !ri->Cvar_CheckRange) return;
    c->enabled = ri->Cvar_Get("r_ao", "1", CVAR_ARCHIVE | CVAR_NODEFAULT);
    c->radius = ri->Cvar_Get("r_aoRadius", "12", CVAR_ARCHIVE);
    c->intensity = ri->Cvar_Get("r_aoIntensity", "1", CVAR_ARCHIVE);
    c->quality = ri->Cvar_Get("r_aoQuality", "2", CVAR_ARCHIVE);
    c->show = ri->Cvar_Get("r_showAO", "0", CVAR_CHEAT);
    if (c->enabled) ri->Cvar_CheckRange(c->enabled, "0", "1", CV_INTEGER);
    if (c->radius) ri->Cvar_CheckRange(c->radius, "1", "512", CV_FLOAT);
    if (c->intensity) ri->Cvar_CheckRange(c->intensity, "0", "1", CV_FLOAT);
    if (c->quality) ri->Cvar_CheckRange(c->quality, "0", "3", CV_INTEGER);
    if (c->show) ri->Cvar_CheckRange(c->show, "0", "1", CV_INTEGER);
#else
    (void)c; (void)ri;
#endif
}
static inline wired_gtao_t wired_gtao_read(const wired_gtao_controls_t *c) {
    wired_gtao_t ao = {0,0,0,0};
    if (c->enabled && c->enabled->integer && c->radius && c->intensity && c->quality && c->show) {
        ao.radius = c->radius->value;
        ao.intensity = c->intensity->value;
        ao.quality = c->quality->integer;
        ao.show = c->show->integer;
    }
    return ao;
}
#endif
