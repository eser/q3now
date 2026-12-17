// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_WORK_BUDGET_H
#define WIRED_RENDER_WORK_BUDGET_H

#include <stdint.h>

#define WIRED_DEFERRED_BUDGET_NS UINT64_C(200000)

// One estimate per work class. An unavailable timestamp is never a free job.
typedef struct {
	uint64_t estimateNs;
} wiredWorkCost_t;

static inline void wired_work_observe( wiredWorkCost_t *cost, uint64_t ns )
{
	if ( !ns || ns > UINT64_C(1000000000) ) return;
	// React immediately to spikes, recover gradually after cheaper samples.
	if ( ns >= cost->estimateNs ) cost->estimateNs = ns;
	else cost->estimateNs -= (cost->estimateNs - ns + 3) / 4;
}

// Always allow the first item to progress, even on an overloaded device.
static inline int wired_work_admit( const wiredWorkCost_t *cost, uint64_t spentNs,
		uint64_t budgetNs, unsigned submitted )
{
	return !submitted || (spentNs < budgetNs && cost->estimateNs <= budgetNs - spentNs);
}

typedef struct {
	wiredWorkCost_t radiance;
	uint64_t physicalGeneration, radianceGeneration;
	unsigned postponed;
} wiredSkyWork_t;

// A sky measurement covers a batch, so use its full cost as a conservative
// estimate for one slice. The tier and pending source remain hard limits.
static inline unsigned wired_sky_allowance( wiredSkyWork_t *sky, unsigned limit,
		uint64_t spent, unsigned submitted )
{
	if ( !limit ) return 0;
	if ( !wired_work_admit( &sky->radiance, spent, WIRED_DEFERRED_BUDGET_NS, submitted ) ) {
		if ( ++sky->postponed < 4 ) return 0;
		limit = 1;
	}
	sky->postponed = 0;
	while ( limit > 1 && (spent >= WIRED_DEFERRED_BUDGET_NS ||
			sky->radiance.estimateNs > (WIRED_DEFERRED_BUDGET_NS - spent) / limit) ) --limit;
	return limit;
}

#endif
