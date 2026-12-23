// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef G_BLACKBOARD_H
#define G_BLACKBOARD_H

// One bounded observation per agent, keyed by its target's entity number
// AND lifetime. The caller owns the number (enemy or beliefThreat.entitynum).
typedef enum {
	WI_OBS_NONE,
	WI_OBS_SIGHT,
	WI_OBS_SOUND,
	WI_OBS_ALERT,
	WI_OBS_DAMAGE,
	WI_OBS_PING
} wired_observation_source_t;

typedef struct {
	int observedAt;
	unsigned int stamp;
	vec3_t origin;
} wired_observation_t;

#define WI_SIGHT_MEMORY_MS 8000
#define WI_CUE_MEMORY_MS 3000

int wired_observation_target( const wired_observation_t *fact );
void wired_renew_identity( int number );
void wired_observe( wired_observation_t *fact, int number, wired_observation_source_t source,
                    const vec3_t origin, int now );
wired_observation_source_t wired_observation_source( const wired_observation_t *fact );
float wired_confidence( const wired_observation_t *fact, int number, int now );

#endif
