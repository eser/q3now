// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#pragma once

#include "event.h"
#include "../../protocol.h"

// Shared by server-side bot listeners and game-side NPCs.
static inline qboolean wired_sound_profile( wce_event_type_t type, int param1,
                                             float *volume, float *range ) {
    float baseVolume, maxRange;
    switch ( type ) {
        case WCE_PLAYER_FOOTSTEP:
            baseVolume = (param1 == 1) ? 0.5f : 0.3f;
            maxRange   = (param1 == 1) ? 700.0f : 400.0f;
            break;
        case WCE_PLAYER_JUMP:
            baseVolume = 0.4f; maxRange = 400.0f; break;
        case WCE_PLAYER_FALL:
            baseVolume = 0.4f + param1 * 0.2f;
            if ( baseVolume > 0.9f ) baseVolume = 0.9f;
            maxRange = 400.0f + param1 * 250.0f;
            break;
        case WCE_PLAYER_SWIM:
            baseVolume = 0.2f; maxRange = 300.0f; break;
        case WCE_PLAYER_WATER_ENTER:
        case WCE_PLAYER_WATER_EXIT:
            baseVolume = 0.3f; maxRange = 400.0f; break;
        case WCE_PLAYER_WATER_SUBMERGE:
            baseVolume = 0.2f; maxRange = 300.0f; break;
        case WCE_PLAYER_ATTACK_PRIMARY:
        case WCE_PLAYER_ATTACK_SECONDARY: {
            int w = param1;
            switch ( w ) {
                case WP_GAUNTLET:
                    baseVolume = 0.3f; maxRange = 600.0f;   break;
                case WP_MACHINEGUN:
                    baseVolume = 0.6f; maxRange = 1500.0f;  break;
                case WP_SHOTGUN:
                    baseVolume = 0.8f; maxRange = 2000.0f;  break;
                case WP_GRENADE_LAUNCHER:
                    baseVolume = 0.7f; maxRange = 1800.0f;  break;
                case WP_ROCKET_LAUNCHER:
                    baseVolume = 0.9f; maxRange = 2200.0f;  break;
                case WP_LIGHTNING_GUN:
                    baseVolume = 0.7f; maxRange = 1800.0f;  break;
                case WP_RAILGUN:
                    baseVolume = 0.9f; maxRange = 2200.0f;  break;
                case WP_PLASMA_RIFLE:
                    baseVolume = 0.6f; maxRange = 1500.0f;  break;
                default:
                    baseVolume = 0.7f; maxRange = 1800.0f;  break;
            }
            break;
        }
        case WCE_PLAYER_TAKE_DAMAGE:
            baseVolume = 0.4f + (param1 / 100.0f) * 0.3f;
            if ( baseVolume > 0.9f ) baseVolume = 0.9f;
            maxRange = 800.0f;
            break;
        case WCE_PLAYER_DEATH:
            baseVolume = 0.9f; maxRange = 1500.0f; break;
        case WCE_PLAYER_TAUNT:
            baseVolume = 0.7f; maxRange = 1200.0f; break;
        case WCE_PLAYER_ITEM_PICKUP:
            baseVolume = 0.4f; maxRange = 500.0f; break;
        case WCE_PROJECTILE_IMPACT: {
            int w = param1;
            switch ( w ) {
                case PROJ_ROCKET:
                    baseVolume = 1.0f; maxRange = 2500.0f;  break;
                case PROJ_GRENADE:
                case PROJ_LAVABALL:
                    baseVolume = 0.9f; maxRange = 2000.0f;  break;
                case PROJ_PLASMA:
                    baseVolume = 0.5f; maxRange = 1200.0f;  break;
                default:
                    baseVolume = 0.7f; maxRange = 1500.0f;  break;
            }
            break;
        }
        case WCE_WORLD_SOUND:
            baseVolume = 0.5f; maxRange = 1000.0f; break;
        default:
            return qfalse;
    }

    *volume = baseVolume;
    *range = maxRange;
    return qtrue;
}

static inline float wired_sound_level( float volume, float range, float distance, qboolean blocked ) {
    if ( distance >= range ) return 0;
    float level = volume * (1.0f - distance / range);
    if ( blocked ) level *= 0.4f;
    return level >= 0.05f ? level : 0;
}
