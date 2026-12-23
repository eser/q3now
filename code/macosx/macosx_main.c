// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../../src/engine/qcommon/q_shared.h"
#include "../../src/engine/qcommon/qcommon.h"

#if defined(__APPLE__) && !defined(HEADLESS)
#include <pthread/qos.h>

void Sys_SetMainThreadPolicy( void ) {
	/* The client shares the interactive class with its task workers.
	 * Map loads and variable render work cannot honor a fixed 2 ms
	 * real-time computation budget. Keep the OS default on failure. */
	if ( qos_class_self() != QOS_CLASS_USER_INTERACTIVE )
		(void)pthread_set_qos_class_self_np( QOS_CLASS_USER_INTERACTIVE, 0 );
}
#elif defined(__APPLE__)
#include <mach/mach.h>
#include <mach/thread_act.h>
#include <mach/thread_policy.h>
#include <mach/mach_time.h>

void Sys_SetMainThreadPolicy( void ) {
	mach_timebase_info_data_t tb;
	mach_timebase_info( &tb );
	/* 4 ms period, 2 ms computation budget — tells Darwin we're latency-sensitive */
	uint64_t period_abs  = 4000000ULL * tb.denom / tb.numer;
	uint64_t computation = 2000000ULL * tb.denom / tb.numer;
	uint64_t constraint  = 4000000ULL * tb.denom / tb.numer;
	thread_time_constraint_policy_data_t policy = {
		.period      = (uint32_t)period_abs,
		.computation = (uint32_t)computation,
		.constraint  = (uint32_t)constraint,
		.preemptible = TRUE,
	};
	thread_policy_set( mach_thread_self(),
	                   THREAD_TIME_CONSTRAINT_POLICY,
	                   (thread_policy_t)&policy,
	                   THREAD_TIME_CONSTRAINT_POLICY_COUNT );
}
#else
void Sys_SetMainThreadPolicy( void ) { /* no-op on non-Apple */ }
#endif
