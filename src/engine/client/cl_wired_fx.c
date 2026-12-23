// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026-present Wired Engine contributors

/*
Client-owned WiredFX orchestration. Cgame emits one semantic POD event; this
layer schedules the immutable recipe and fans actions out to renderer, audio
and presentation services. Backend-native objects never enter the profile or
event ABI.
*/

#include "client.h"
#include "cl_wired_fx.h"

#include "../../../code/render/frontend/render_effect_runtime.h"
#include "../../../code/render/frontend/render_effect_flash.h"

#include "../qcommon/wired/core/scripting/wired_fx_authoring.h"
#ifdef WIRED_FX_LUA_AUTHORING
#include "../qcommon/wired/core/scripting/wired_scripting.h"
#include <lua.h>
#include <lauxlib.h>
#endif

#include <math.h>
#include <string.h>

#define CL_WIRED_FX_PARTICLE_NAME 64
#define CL_WIRED_FX_MAX_SHAKES 64

typedef struct {
	char name[CL_WIRED_FX_PARTICLE_NAME];
	particleClassHandle_t handle;
	particleClass_t definition;
} clWiredFxParticleName_t;

typedef struct {
	float start;
	float end;
	float magnitude;
	float fadeIn;
	float fadeOut;
	float radius;
	float decayExponent;
	float origin[3];
	float maxAngles[3];
	float maxOffset[3];
	uint32_t mode;
	uint32_t seed;
} clWiredFxShake_t;

typedef struct {
	wiredFxRegistry_t registry;
	wiredFxRuntime_t runtime;
	particleClassHandle_t handles[MAX_PARTICLE_CLASSES];
	clWiredFxParticleName_t particleNames[MAX_PARTICLE_CLASSES];
	uint32_t particleNameCount;
	clWiredFxShake_t shakes[CL_WIRED_FX_MAX_SHAKES];
	wiredFxFrameState_t presentation;
	float windEnd;
	float radialBlurEnd;
	uint64_t actionDispatches[WIRED_FX_ACTION_COUNT];
	/* Log-schema compatibility counter. Strict dispatch never increments it:
	 * an action is executed with its authored semantics, rejected as unsupported,
	 * or dropped because its occurrence lacks required data. */
	uint64_t degradedActions;
	uint64_t flashCandidates, flashSubmitted, hybridSubmitted, flashMasks;
	uint64_t presentationDrops;
	uint64_t profileLoadFailures;
	uint64_t unknownParticleResources;
} clWiredFxState_t;

// During registration the frame owner is set before CG_INIT. During a
// syscall use the executing VM, including nested compositor calls.
static clWiredFxState_t wired_fx_apps[MAX_LOCAL_CGAME_VMS];
static clWiredFxState_t *wired_fx_owner( void ) {
	vm_t *vm = VM_ActiveNativeVM();
	if ( vm ) return &wired_fx_apps[VM_CgameInstance( vm )];
	clientApp_t *app = CL_FrameApp();
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( app == &clientApps[i] ) return &wired_fx_apps[i];
	return &wired_fx_apps[CL_ActiveCgameInstance()];
}
#define s_fx (*wired_fx_owner())

// Cgames number classes in weapon discovery order. Share only byte-identical
// recipes and translate each local ID before handing it to the renderer.
static particleClass_t wired_recipes[MAX_PARTICLE_CLASSES];
static qboolean wired_registered[MAX_PARTICLE_CLASSES];

void wired_fx_release_recipes( void ) {
	memset( wired_registered, 0, sizeof(wired_registered) );
}

particleClassHandle_t wired_fx_handle( particleClassHandle_t local ) {
	if ( local <= 0 || local > MAX_PARTICLE_CLASSES ) return INVALID_PARTICLE_CLASS;
	return s_fx.handles[local-1];
}

static particleClassHandle_t wired_fx_intern( particleClassHandle_t local, const particleClass_t *recipe ) {
	if ( local <= 0 || local > MAX_PARTICLE_CLASSES || !recipe ) return INVALID_PARTICLE_CLASS;
	int freeIndex = -1;
	for ( int i = 0; i < MAX_PARTICLE_CLASSES; ++i ) {
		if ( !wired_registered[i] ) {
			if ( freeIndex < 0 || i == local-1 ) freeIndex = i;
		} else if ( !memcmp( recipe, &wired_recipes[i], sizeof(*recipe) ) ) {
			return s_fx.handles[local-1] = i+1;
		}
	}
	if ( freeIndex < 0 ) Com_Terminate( TERM_CLIENT_DROP, "Particle registry full" );
	if ( re.RegisterParticleClass ) re.RegisterParticleClass( freeIndex+1, recipe );
	wired_recipes[freeIndex] = *recipe;
	wired_registered[freeIndex] = qtrue;
	return s_fx.handles[local-1] = freeIndex+1;
}
LOG_DECLARE_CHANNEL( ch_wired_fx, "wired-fx" );

static uint32_t CL_WiredFx_Hash( const char *text ) {
	uint32_t hash = 2166136261u;
	while ( text && *text ) { hash ^= (uint8_t)*text++; hash *= 16777619u; }
	return hash ? hash : 1u;
}

void CL_WiredFx_BeginRegistration( void ) {
	memset( &s_fx, 0, sizeof( s_fx ) );
	WiredFx_InitRegistry( &s_fx.registry );
	WiredFx_InitRuntime( &s_fx.runtime );
	s_fx.presentation.schemaVersion = WIRED_FX_FRAME_SCHEMA_VERSION;
}

void CL_WiredFx_Stats_f( void ) {
	uint32_t i;
	Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "profiles=%u active=%u admitted=%llu expired=%llu droppedEvents=%llu duplicates=%llu\n",
		s_fx.registry.count, s_fx.runtime.activeCount,
		(unsigned long long)s_fx.runtime.admittedEvents,
		(unsigned long long)s_fx.runtime.expiredEvents,
		(unsigned long long)s_fx.runtime.droppedEvents,
		(unsigned long long)s_fx.runtime.duplicateEvents );
	Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "actions dispatched=%llu unsupported=%llu dropped=%llu degraded=%llu presentationDrops=%llu\n",
		(unsigned long long)s_fx.runtime.dispatchedActions,
		(unsigned long long)s_fx.runtime.unsupportedActions,
		(unsigned long long)s_fx.runtime.droppedActions,
		(unsigned long long)s_fx.degradedActions,
		(unsigned long long)s_fx.presentationDrops );
	Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "flash candidates=%llu submitted=%llu budgetPerScene=%u hybrid=%llu masks=%llu\n",
		(unsigned long long)s_fx.flashCandidates, (unsigned long long)s_fx.flashSubmitted,
		WIRED_FX_FLASH_BUDGET, (unsigned long long)s_fx.hybridSubmitted,
		(unsigned long long)s_fx.flashMasks );
	Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "loadFailures=%llu unknownParticles=%llu frameFlags=0x%x environment=%u parms=%u\n",
		(unsigned long long)s_fx.profileLoadFailures,
		(unsigned long long)s_fx.unknownParticleResources,
		s_fx.presentation.flags, s_fx.presentation.environment,
		s_fx.presentation.renderParmCount );
	for ( i = 0u; i < WIRED_FX_ACTION_COUNT; ++i )
		Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "%-16s %llu\n", WiredFx_ActionTypeName( i ),
			(unsigned long long)s_fx.actionDispatches[i] );
}

void CL_WiredFx_RegisterParticleClass( particleClassHandle_t handle,
		const particleClass_t *particleClass, const char *name ) {
	uint32_t i;
	handle = wired_fx_intern( handle, particleClass );
	if ( !handle || !name || !*name ) return;
	for ( i = 0u; i < s_fx.particleNameCount; ++i ) {
		if ( !Q_stricmp( s_fx.particleNames[i].name, name ) ) {
			s_fx.particleNames[i].handle = handle;
			s_fx.particleNames[i].definition = *particleClass;
			return;
		}
	}
	if ( s_fx.particleNameCount >= ARRAY_LEN( s_fx.particleNames ) ) return;
	Q_strncpyz( s_fx.particleNames[s_fx.particleNameCount].name, name,
		sizeof( s_fx.particleNames[s_fx.particleNameCount].name ) );
	s_fx.particleNames[s_fx.particleNameCount].definition = *particleClass;
	s_fx.particleNames[s_fx.particleNameCount++].handle = handle;
}

#ifdef WIRED_FX_LUA_AUTHORING
static qboolean CL_WiredFx_PushFileResult( lua_State *L, const char *path ) {
	fileHandle_t file;
	char *source;
	char chunkName[MAX_QPATH + 2];
	int length = FS_FOpenFileRead( path, &file, qfalse );
	int status;
	if ( length <= 0 || !file ) return qfalse;
	source = Z_Malloc( length + 1 );
	FS_Read( source, length, file ); source[length] = '\0'; FS_FCloseFile( file );
	Com_sprintf( chunkName, sizeof( chunkName ), "@%s", path );
	status = luaL_loadbuffer( L, source, (size_t)length, chunkName ); Z_Free( source );
	if ( status == 0 ) status = lua_pcall( L, 0, 1, 0 );
	if ( status != 0 ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_wired_fx), "Lua load failed for '%s': %s\n",
			path, lua_tostring( L, -1 ) ); lua_pop( L, 1 ); return qfalse;
	}
	if ( !lua_istable( L, -1 ) ) { lua_pop( L, 1 ); return qfalse; }
	return qtrue;
}

#endif

#if defined(WIRED_FX_LUA_AUTHORING) || defined(WIRED_WEB_FX)
static uint32_t CL_WiredFx_ResolveResource( wiredFxResourceType_t type,
		const char *name, void *userData, const uint32_t *field ) {
	uint32_t i;
	(void)userData;
	(void)field;
	switch ( type ) {
	case WIRED_FX_RESOURCE_MATERIAL: return re.RegisterShader ? (uint32_t)re.RegisterShader( name ) : 0u;
	case WIRED_FX_RESOURCE_PARTICLE_CLASS:
		for ( i = 0u; i < s_fx.particleNameCount; ++i )
			if ( !Q_stricmp( s_fx.particleNames[i].name, name ) ) return (uint32_t)s_fx.particleNames[i].handle;
		s_fx.unknownParticleResources++; return 0u;
	case WIRED_FX_RESOURCE_MODEL: return re.RegisterModel ? (uint32_t)re.RegisterModel( name ) : 0u;
	case WIRED_FX_RESOURCE_SOUND: {
		/* With no sound backend every registration returns 0, which the authoring layer
		 * treats as a missing asset and rejects the whole profile (all weapon effects with a
		 * sound). Hand out a stable non-zero placeholder instead; nothing plays it. */
		const uint32_t handle = (uint32_t)S_RegisterSound( name, qfalse );
		return handle ? handle : ( S_BackendAvailable() ? 0u : CL_WiredFx_Hash( name ) );
	}
	case WIRED_FX_RESOURCE_FLARE:
		/* A flare may be presented either as an RT_SPRITE or, when the
		 * author requests an anamorphic aspect, through the shared beam
		 * primitive. Primitive registration returns the same public shader
		 * handle while also publishing Vulkan's compact stage catalog. */
		if ( re.RegisterPrimitiveShader )
			return (uint32_t)re.RegisterPrimitiveShader( name );
		return re.RegisterShader ? (uint32_t)re.RegisterShader( name ) : 0u;
	case WIRED_FX_RESOURCE_RIBBON: return re.RegisterPrimitiveShader ? (uint32_t)re.RegisterPrimitiveShader( name ) : 0u;
	case WIRED_FX_RESOURCE_CURVE:
	case WIRED_FX_RESOURCE_RENDER_PARM:
	case WIRED_FX_RESOURCE_ENVIRONMENT:
		return CL_WiredFx_Hash( name );
	default: return 0u;
	}
}
#endif

#ifdef WIRED_WEB_FX
typedef struct {
	size_t offset;
	wiredFxResourceType_t kind;
	const char *name;
} wiredFxLink_t;

static void wired_load_fx_profile( uint32_t handle, const byte *data, size_t size,
		const wiredFxLink_t *links ) {
	wiredFxProfile_t profile = {0};
	if ( size > sizeof( profile ) ) goto fail;
	memcpy( &profile, data, size );
	for ( ; links->name; ++links ) {
		if ( links->offset + sizeof( uint32_t ) > size ) goto fail;
		uint32_t resource = CL_WiredFx_ResolveResource( links->kind, links->name, NULL, NULL );
		memcpy( (byte *)&profile + links->offset, &resource, sizeof( resource ) );
	}
	if ( WiredFx_RegisterProfile( &s_fx.registry, handle, &profile ) ) return;
fail:
	s_fx.profileLoadFailures++;
	Com_Log( SEV_ERROR, LOG_CH(ch_wired_fx), "Rejected compiled WiredFX profile %u\n", handle );
}
#endif

void CL_WiredFx_LoadProfiles( void ) {
#ifdef WIRED_FX_LUA_AUTHORING
	lua_State *L = WiredScript_GetState();
	wiredFxAuthoringResolver_t resolver = { CL_WiredFx_ResolveResource, NULL };
	int base, manifest, count, i;
	if ( !L ) return;
	base = lua_gettop( L );
	if ( !CL_WiredFx_PushFileResult( L, "scripts/effects/manifest.lua" ) ) {
		lua_settop( L, base );
		Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "No WiredFX manifest; runtime remains empty\n" );
		return;
	}
	manifest = lua_gettop( L ); count = (int)lua_objlen( L, manifest );
	for ( i = 1; i <= count; ++i ) {
		uint32_t handle = 0u;
		const char *path = NULL;
		wiredFxProfile_t profile;
		char error[192];
		error[0] = '\0';
		lua_rawgeti( L, manifest, i );
		if ( lua_istable( L, -1 ) ) {
			lua_getfield( L, -1, "handle" ); if ( lua_isnumber( L, -1 ) ) handle = (uint32_t)lua_tonumber( L, -1 ); lua_pop( L, 1 );
			lua_getfield( L, -1, "path" ); if ( lua_isstring( L, -1 ) ) path = lua_tostring( L, -1 ); lua_pop( L, 1 );
			if ( handle && path ) {
				char pathCopy[MAX_QPATH]; Q_strncpyz( pathCopy, path, sizeof( pathCopy ) );
				if ( CL_WiredFx_PushFileResult( L, pathCopy ) &&
					 WiredFxAuthoring_ReadProfile( &profile, L, -1, &resolver, error, sizeof( error ) ) &&
					 WiredFx_RegisterProfile( &s_fx.registry, handle, &profile ) ) {
					lua_pop( L, 1 );
					Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "registered profile %u '%s' (%u actions)\n",
						handle, pathCopy, profile.actionCount );
				} else {
					if ( lua_istable( L, -1 ) && lua_gettop( L ) > manifest + 1 ) lua_pop( L, 1 );
					s_fx.profileLoadFailures++;
					Com_Log( SEV_ERROR, LOG_CH(ch_wired_fx), "rejected profile %u '%s': %s\n",
						handle, pathCopy, error[0] ? error : "load/validation failure" );
				}
			}
		}
		lua_pop( L, 1 );
	}
	lua_settop( L, base );
#elif defined(WIRED_WEB_FX)
#include "wired_web_fx.inc"
#endif
}

qboolean CL_WiredFx_SubmitEvent( const wiredFxEvent_t *event ) {
	return WiredFx_SubmitEvent( &s_fx.runtime, &s_fx.registry, event );
}

typedef struct {
	float now;
	const refdef_t *refdef;
	wiredFlashList_t flashes;
} clWiredFxDispatchContext_t;

static void CL_WiredFx_CopyEventAxis( vec3_t out[3], const wiredFxEvent_t *event ) {
	int i;
	for ( i = 0; i < 3; ++i ) VectorCopy( &event->axis[i * 3], out[i] );
}

static wiredFxDispatchResult_t CL_WiredFx_ActionTransform( vec3_t origin, vec3_t axis[3],
		const wiredFxAction_t *action, const wiredFxEvent_t *event ) {
	vec3_t direction;
	int i;

	CL_WiredFx_CopyEventAxis( axis, event );
	switch ( (wiredFxRotationType_t)action->rotationType ) {
	case WIRED_FX_ROTATION_TRACK_AXIS:
	case WIRED_FX_ROTATION_TRACK_AXIS_PARENT:
	case WIRED_FX_ROTATION_TRACK_LOCAL_AXIS:
		if ( event->flags & WIRED_FX_EVENT_HAS_VELOCITY ) {
			VectorCopy( event->velocity, direction );
		} else if ( event->flags & WIRED_FX_EVENT_HAS_END_ORIGIN ) {
			VectorSubtract( event->endOrigin, event->origin, direction );
		} else {
			return WIRED_FX_DISPATCH_DROPPED;
		}
		if ( VectorNormalize( direction ) == 0.0f ) {
			return WIRED_FX_DISPATCH_DROPPED;
		}
		VectorCopy( direction, axis[0] );
		MakeNormalVectors( axis[0], axis[1], axis[2] );
		break;
	case WIRED_FX_ROTATION_EXPLICIT_ANGLES:
		AnglesToAxis( action->rotationDegrees, axis );
		break;
	case WIRED_FX_ROTATION_EXPLICIT_CURVES:
	case WIRED_FX_ROTATION_EXPLICIT_CURVES_LOCAL:
		/* A static angle is not the authored curve. Do not render a different
		 * effect while curve sampling is unavailable. */
		return WIRED_FX_DISPATCH_UNSUPPORTED;
	case WIRED_FX_ROTATION_EXTERNAL:
		/* External transforms require an explicit portable binding contract. */
		return WIRED_FX_DISPATCH_UNSUPPORTED;
	default:
		break;
	}

	switch ( (wiredFxOriginType_t)action->originType ) {
	case WIRED_FX_ORIGIN_MIDPOINT:
		if ( event->flags & WIRED_FX_EVENT_HAS_END_ORIGIN ) {
			VectorAdd( event->origin, event->endOrigin, origin );
			VectorScale( origin, 0.5f, origin );
		} else {
			return WIRED_FX_DISPATCH_DROPPED;
		}
		break;
	case WIRED_FX_ORIGIN_TRACK:
	case WIRED_FX_ORIGIN_TRACK_LOCAL:
	case WIRED_FX_ORIGIN_EXTERNAL:
		if ( event->flags & WIRED_FX_EVENT_HAS_END_ORIGIN ) {
			VectorCopy( event->endOrigin, origin );
		} else {
			return WIRED_FX_DISPATCH_DROPPED;
		}
		break;
	default:
		VectorCopy( event->origin, origin );
		break;
	}
	for ( i = 0; i < 3; ++i ) VectorMA( origin, action->offset[i], axis[i], origin );
	return WIRED_FX_DISPATCH_EXECUTED;
}

static qboolean CL_WiredFx_OptionalResourceMissing( const wiredFxAction_t *action ) {
	if ( ( action->flags & WIRED_FX_ACTION_OPTIONAL_RESOURCE ) == 0u ) return qfalse;
	switch ( (wiredFxActionType_t)action->type ) {
	case WIRED_FX_ACTION_LIGHT: return action->payload.light.material == 0u;
	case WIRED_FX_ACTION_PARTICLE: return action->payload.particle.particleClass == 0u;
	case WIRED_FX_ACTION_DECAL:
	case WIRED_FX_ACTION_DECAL2: return action->payload.decal.material == 0u;
	case WIRED_FX_ACTION_MODEL: return action->payload.model.model == 0u;
	case WIRED_FX_ACTION_SOUND: return action->payload.sound.sound == 0u;
	case WIRED_FX_ACTION_RENDER_PARM: return action->payload.renderParm.handle == 0u;
	case WIRED_FX_ACTION_ENV_OVERRIDE:
	case WIRED_FX_ACTION_ENV_CHANGE: return action->payload.environment.environment == 0u;
	case WIRED_FX_ACTION_FLARE: return action->payload.flare.flare == 0u;
	case WIRED_FX_ACTION_RIBBON:
	case WIRED_FX_ACTION_BEAM: return action->payload.ribbon.ribbon == 0u;
	case WIRED_FX_ACTION_GODRAY: return action->payload.godray.material == 0u;
	case WIRED_FX_ACTION_SPRITE: return action->payload.sprite.material == 0u;
	default: return qfalse;
	}
}

static float CL_WiredFx_FadeForDuration( const wiredFxAction_t *action,
		float age, float duration ) {
	float fade = 1.0f;
	if ( action->fadeInTime > 0.0f ) fade = MIN( fade, age / action->fadeInTime );
	if ( action->fadeOutTime > 0.0f && duration > 0.0f )
		fade = MIN( fade, MAX( duration - age, 0.0f ) / action->fadeOutTime );
	return Com_Clamp( 0.0f, 1.0f, fade );
}

static float CL_WiredFx_FadeAtAge( const wiredFxProfile_t *profile,
		const wiredFxAction_t *action, float age ) {
	return CL_WiredFx_FadeForDuration( action, age, profile->duration );
}

static float CL_WiredFx_Fade( const wiredFxProfile_t *profile,
		const wiredFxAction_t *action, const wiredFxEvent_t *event, float now ) {
	return CL_WiredFx_FadeAtAge( profile, action,
		MAX( now - event->startTimeSeconds, 0.0f ) );
}

static clWiredFxShake_t *CL_WiredFx_AllocateShake( float start ) {
	uint32_t i;

	for ( i = 0u; i < CL_WIRED_FX_MAX_SHAKES; ++i ) {
		clWiredFxShake_t *shake = &s_fx.shakes[i];
		if ( shake->end <= start ) return shake;
	}
	/* Match the retired cgame pool: preserve every admitted active shake and
	 * drop a new one when all 64 slots are occupied. */
	return NULL;
}

static qboolean CL_WiredFx_SetRenderParm( uint32_t handle, const float value[4] ) {
	uint32_t i;
	for ( i = 0u; i < s_fx.presentation.renderParmCount; ++i ) {
		if ( s_fx.presentation.renderParms[i].handle == handle ) {
			Vector4Copy( value, s_fx.presentation.renderParms[i].value );
			return qtrue;
		}
	}
	if ( s_fx.presentation.renderParmCount >= WIRED_FX_MAX_FRAME_RENDER_PARMS ) {
		s_fx.presentationDrops++;
		return qfalse;
	}
	i = s_fx.presentation.renderParmCount++;
	s_fx.presentation.renderParms[i].handle = handle;
	Vector4Copy( value, s_fx.presentation.renderParms[i].value );
	return qtrue;
}

static void CL_WiredFx_StartShake( float start, const wiredFxAction_t *action,
		const wiredFxEvent_t *event ) {
	clWiredFxShake_t *shake = CL_WiredFx_AllocateShake( start );
	qboolean override = ( event->flags & WIRED_FX_EVENT_HAS_SHAKE_OVERRIDE ) != 0u;
	float duration;
	if ( !shake ) return;
	memset( shake, 0, sizeof( *shake ) );
	duration = override ? event->shakeDurationSeconds : action->duration;
	shake->start = start;
	shake->end = start + MAX( duration, 0.001f );
	shake->magnitude = action->payload.screenShake.magnitude * event->intensity;
	shake->fadeIn = override ? event->shakeFadeInSeconds : action->fadeInTime;
	shake->fadeOut = override ? event->shakeFadeOutSeconds : action->fadeOutTime;
	shake->radius = override ? event->shakeRadius : action->payload.screenShake.radius;
	shake->decayExponent = action->payload.screenShake.decayExponent;
	shake->mode = action->payload.screenShake.mode;
	shake->seed = event->seed;
	VectorCopy( event->origin, shake->origin );
	VectorCopy( action->payload.screenShake.maxAngles, shake->maxAngles );
	VectorCopy( action->payload.screenShake.maxOffset, shake->maxOffset );
}

static uint32_t CL_WiredFx_RandomStep( uint32_t *seed ) {
	*seed = *seed * 1664525u + 1013904223u;
	return *seed;
}

static float CL_WiredFx_Random01( uint32_t *seed ) {
	return (float)( ( CL_WiredFx_RandomStep( seed ) >> 8 ) & 0xffffu ) / 65535.0f;
}

static uint32_t CL_WiredFx_SpatialSeed( const float origin[3] ) {
	uint32_t seed = (uint32_t)(int)( origin[0] * 8.0f ) * 73856093u
		^ (uint32_t)(int)( origin[1] * 8.0f ) * 19349663u
		^ (uint32_t)(int)( origin[2] * 8.0f ) * 83492791u;
	return seed ? seed : 1u;
}

/* Short ballistic bursts need no persistent particle buffer. Replay the same
 * random sequence at each age, including the draws for expired particles. */
static wiredFxDispatchResult_t CL_WiredFx_AnalyticBurst( const wiredFxAction_t *action,
		const wiredFxEvent_t *event, const vec3_t origin, vec3_t axis[3], float age ) {
	const particleClass_t *cls = NULL;
	uint32_t seed = event->seed ^ action->actionId;
	for ( unsigned i = 0; i < s_fx.particleNameCount; ++i ) {
		if ( s_fx.particleNames[i].handle == (particleClassHandle_t)action->payload.particle.particleClass ) {
			cls = &s_fx.particleNames[i].definition;
			break;
		}
	}
	if ( !cls || !re.AddRefEntityToScene || cls->emitMode != EMIT_POINT ||
		 cls->scatterShape != SCATTER_PERP_DISC || cls->velocityShape != VEL_AXIAL_PLUS_CUBE ||
		 cls->paletteCount != 1 || cls->gravityScale || cls->drag || cls->frameCount > 1 )
		return WIRED_FX_DISPATCH_UNSUPPORTED;
	if ( age < 0 || age >= cls->lifetimeMean + cls->lifetimeJitter ) return WIRED_FX_DISPATCH_EXECUTED;
	refEntity_t sprite = {0};
	sprite.reType = RT_SPRITE;
	sprite.customShader = cls->shader;
	sprite.renderfx = RF_NOSHADOW;
	sprite.shaderTime.f = event->startTimeSeconds + action->delay[0];
	vec4_t palette;
	Vector4Copy( cls->colorPalette[0], palette );
	if ( action->colorSource == WIRED_FX_COLOR_EVENT )
		WiredFx_ResolveColor( palette, cls->colorPalette[0], action, event );
	for ( unsigned i = 0; i < action->payload.particle.maxParticles; ++i ) {
		float life = cls->lifetimeMean + cls->lifetimeJitter * (2 * CL_WiredFx_Random01( &seed ) - 1);
		float angle = 2 * M_PI * CL_WiredFx_Random01( &seed );
		float r = cls->scatterMagnitude * sqrtf( CL_WiredFx_Random01( &seed ) );
		vec3_t jitter;
		for ( int j = 0; j < 3; ++j ) jitter[j] = cls->cubeJitter * (2 * CL_WiredFx_Random01( &seed ) - 1);
		if ( age >= life ) continue;
		float t = age / life;
		VectorMA( origin, r * cosf( angle ), axis[0], sprite.origin );
		VectorMA( sprite.origin, r * sinf( angle ), axis[1], sprite.origin );
		VectorMA( sprite.origin, age * cls->axialSpeed, axis[2], sprite.origin );
		VectorMA( sprite.origin, age, jitter, sprite.origin );
		sprite.radius = cls->sizeStart + t * (cls->sizeEnd - cls->sizeStart);
		for ( int j = 0; j < 4; ++j ) {
			float c = palette[j] * (1 + t * (cls->colorEndMult[j] - 1));
			sprite.shader.rgba[j] = (byte)(255 * Com_Clamp( 0, 1, c ));
		}
		re.AddRefEntityToScene( &sprite, qfalse );
	}
	return WIRED_FX_DISPATCH_EXECUTED;
}

static wiredFxDispatchResult_t CL_WiredFx_Dispatch( const wiredFxProfile_t *profile,
		const wiredFxAction_t *action, const wiredFxEvent_t *event, uint32_t actionIndex,
		uint32_t cycle, float scheduledTime, void *userData ) {
	clWiredFxDispatchContext_t *context = userData;
	vec3_t origin;
	vec3_t actionAxis[3];
	float color[4];
	float fade = CL_WiredFx_Fade( profile, action, event, context->now );
	wiredFxDispatchResult_t transformResult;
	(void)cycle;
	WiredFx_ResolveColor( color, action->color, action, event );
	color[3] *= fade;
	if ( action->type < WIRED_FX_ACTION_COUNT ) s_fx.actionDispatches[action->type]++;
	transformResult = CL_WiredFx_ActionTransform( origin, actionAxis, action, event );
	if ( transformResult != WIRED_FX_DISPATCH_EXECUTED ) return transformResult;
	if ( CL_WiredFx_OptionalResourceMissing( action ) ) {
		return WIRED_FX_DISPATCH_DROPPED;
	}
	switch ( (wiredFxActionType_t)action->type ) {
	case WIRED_FX_ACTION_LIGHT:
		if ( !re.AddLightToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		{
			qboolean flash = ( action->startConditionMask & WIRED_FX_CONDITION_MUZZLE_PRESENT ) != 0;
			uint32_t jitterSeed = event->seed ^ action->actionId ^ ( flash ? 0u : cycle * 0x9E3779B9u );
			uint32_t timeSeed = event->seed;
			float startJitter;
			float age;
			float lifetime = action->payload.light.lifetime > 0.0f
				? action->payload.light.lifetime : profile->duration;
			float lightFade;
			float jitter;
			float startRadius;
			float endRadius;
			float lightRadius;
			float radiusFraction;
			qboolean animatedRadius;
			if ( action->payload.light.startTimeJitterSteps >= 2u ) {
				uint32_t step = CL_WiredFx_RandomStep( &timeSeed ) %
					action->payload.light.startTimeJitterSteps;
				startJitter = action->payload.light.startTimeJitter * (float)step /
					(float)( action->payload.light.startTimeJitterSteps - 1u );
			} else {
				startJitter = action->payload.light.startTimeJitter *
					CL_WiredFx_Random01( &timeSeed );
			}
			age = MAX( context->now - ( event->startTimeSeconds - startJitter ), 0.0f );
			lightFade = CL_WiredFx_FadeForDuration( action, age, lifetime );
			if ( lifetime > 0.0f && age > lifetime ) return WIRED_FX_DISPATCH_EXECUTED;
			if ( action->payload.light.radiusJitterSteps >= 2u ) {
				uint32_t step = CL_WiredFx_RandomStep( &jitterSeed ) %
					action->payload.light.radiusJitterSteps;
				jitter = action->payload.light.radiusJitter * (float)step /
					(float)( action->payload.light.radiusJitterSteps - 1u );
			} else {
				jitter = action->payload.light.radiusJitter * CL_WiredFx_Random01( &jitterSeed );
			}
			startRadius = MAX( action->payload.light.radius[0],
				MAX( action->payload.light.radius[1], action->payload.light.radius[2] ) );
			endRadius = MAX( action->payload.light.radiusEnd[0],
				MAX( action->payload.light.radiusEnd[1], action->payload.light.radiusEnd[2] ) );
			/* Zero is the compatibility sentinel for profiles assembled directly in
			 * C. Lua-authored actions inherit radius into radiusEnd when omitted. */
			if ( endRadius == 0.0f ) endRadius = startRadius;
			animatedRadius = endRadius != startRadius;
			radiusFraction = lifetime > 0.0f
				? Com_Clamp( 0.0f, 1.0f, age / lifetime ) : 1.0f;
			if ( flash ) {
				wiredFlashLight_t light;
				float scale = action->payload.light.intensity * event->intensity;
				float reach = action->payload.light.forwardReach;
				if ( reach > 0 && !re.AddLinearLightToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
				wired_flash_sample( &light, origin, actionAxis[2], color,
					scale * ( startRadius + jitter ), scale * ( endRadius + jitter ),
					reach, radiusFraction, lightFade );
				if ( action->payload.light.coneOuter > 0 && re.AddHybridLightToScene ) {
					VectorCopy( actionAxis[2], light.end );
					if ( VectorNormalize( light.end ) > 0 ) {
						light.profile = &action->payload.light;
						light.coneCode = s_fx.registry.coneCodes[event->profile - 1u][actionIndex];
						light.local = !!(event->conditionMask & WIRED_FX_CONDITION_LOCAL_VIEW);
						light.shadows = !(action->flags & WIRED_FX_ACTION_NO_SHADOWS);
						light.radius += reach;
						reach = 0;
					} else VectorCopy( origin, light.end );
				}
				++s_fx.flashCandidates;
				wired_flash_offer( &context->flashes, light, context->refdef->vieworg,
					context->refdef->viewaxis[0], reach, event->conditionMask & WIRED_FX_CONDITION_LOCAL_VIEW );
				return WIRED_FX_DISPATCH_EXECUTED;
			}
			lightRadius = startRadius + ( endRadius - startRadius ) * radiusFraction + jitter;
			// Animated emitters fade in radiance. Legacy lights shrink instead.
			lightRadius *= action->payload.light.intensity * event->intensity;
			if ( animatedRadius ) VectorScale( color, lightFade, color );
			else lightRadius *= lightFade;
			if ( (action->flags & WIRED_FX_ACTION_NO_SHADOWS) && re.AddHybridLightToScene ) {
				wiredHybridLight_t point = {0};
				if ( lightRadius <= 0 || lightFade <= 0 ) return WIRED_FX_DISPATCH_EXECUTED;
				VectorCopy( origin, point.origin );
				VectorCopy( color, point.color );
				point.radius = lightRadius;
				point.shadowPriority = WIRED_FX_UNSHADOWED_POINT;
				re.AddHybridLightToScene( &point );
			} else {
				re.AddLightToScene( origin, lightRadius, color[0], color[1], color[2] );
			}
		return WIRED_FX_DISPATCH_EXECUTED;
		}
	case WIRED_FX_ACTION_PARTICLE: {
		emitterDesc_t desc;
		uint32_t count = action->payload.particle.maxParticles;
		qboolean authoredCount = qfalse;
		float pathSpacing = 0.0f;
		float pathPhase = 0.0f;
		qboolean usesPath = ( event->flags & WIRED_FX_EVENT_HAS_END_ORIGIN ) != 0u &&
			( event->pathSpacing > 0.0f || action->payload.particle.trailSpacing > 0.0f ||
			  action->payload.particle.spawnRate > 0.0f );
		if ( action->flags & WIRED_FX_ACTION_ANALYTIC_BURST )
			return CL_WiredFx_AnalyticBurst( action, event, origin, actionAxis,
				context->now - scheduledTime + cycle * action->duration );
		if ( !re.EmitParticles ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		if ( usesPath ) {
			float spacing = event->pathSpacing > 0.0f ? event->pathSpacing
				: action->payload.particle.trailSpacing;
			pathSpacing = spacing;
			if ( spacing > 0.0f ) {
				vec3_t delta;
				float distance;
				VectorSubtract( event->endOrigin, event->origin, delta );
				distance = VectorLength( delta );
				if ( action->payload.particle.pathSampling ==
					 WIRED_FX_PATH_SAMPLING_RANDOM_SPACING ) {
					uint32_t phaseSeed = event->seed ^ action->actionId;
					pathPhase = floorf( CL_WiredFx_Random01( &phaseSeed ) * spacing );
					count = pathPhase < distance
						? (uint32_t)ceilf( ( distance - pathPhase ) / spacing ) : 0u;
				} else {
					count = (uint32_t)ceilf( distance / spacing );
				}
				authoredCount = qtrue;
			}
		}
		if ( action->payload.particle.spawnRate > 0.0f ) {
			uint32_t rateCount;
			if ( action->payload.particle.rateBoundaryAligned ) {
				float nowBoundary = event->startTimeSeconds * action->payload.particle.spawnRate;
				float oldBoundary = ( event->startTimeSeconds - event->timeSpanSeconds ) *
					action->payload.particle.spawnRate;
				rateCount = (uint32_t)MAX( 0.0f,
					floorf( nowBoundary + 0.0001f ) - floorf( oldBoundary + 0.0001f ) );
			} else {
				rateCount = (uint32_t)ceilf(
					action->payload.particle.spawnRate * event->timeSpanSeconds );
			}
			if ( !authoredCount || rateCount > count ) count = rateCount;
			authoredCount = qtrue;
		}
		if ( count > action->payload.particle.maxParticles )
			count = action->payload.particle.maxParticles;
		if ( authoredCount && count == 0u ) return WIRED_FX_DISPATCH_EXECUTED;
		memset( &desc, 0, sizeof( desc ) ); desc.cls = (particleClassHandle_t)action->payload.particle.particleClass;
		desc.count = (int)count;
		VectorCopy( origin, desc.origin );
		VectorCopy( event->flags & WIRED_FX_EVENT_HAS_VELOCITY ? event->velocity : &event->axis[6], desc.axis );
		VectorNormalize( desc.axis );
		if ( usesPath ) {
			vec3_t path, direction, shift;
			VectorCopy( event->endOrigin, desc.end );
			VectorSubtract( desc.end, desc.origin, path );
			if ( action->payload.particle.pathSampling == WIRED_FX_PATH_SAMPLING_ENDPOINT ) {
				/* EMIT_PATH samples bin centres. This shift reproduces the legacy
				 * projectile helper's endpoint-inclusive distribution. */
				VectorScale( path, 0.5f / (float)count, shift );
				VectorAdd( desc.origin, shift, desc.origin );
				VectorAdd( desc.end, shift, desc.end );
			} else if ( action->payload.particle.pathSampling ==
					   WIRED_FX_PATH_SAMPLING_RANDOM_SPACING && pathSpacing > 0.0f ) {
				/* Rebuild an exact fixed-spacing segment around the requested sample
				 * centres: random leading phase, then one particle per spacing unit. */
				VectorNormalize2( path, direction );
				VectorMA( event->origin, pathPhase - 0.5f * pathSpacing,
					direction, desc.origin );
				VectorMA( event->origin,
					pathPhase + ( (float)count - 0.5f ) * pathSpacing,
					direction, desc.end );
			}
		}
		Vector4Copy( color, desc.colorTint );
		re.EmitParticles( &desc ); return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_DECAL: case WIRED_FX_ACTION_DECAL2: {
		decalDesc_t desc;
		if ( !re.AddDecalToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		memset( &desc, 0, sizeof( desc ) ); VectorCopy( origin, desc.origin );
		VectorCopy( &event->axis[6], desc.normal ); VectorNormalize( desc.normal );
		desc.radius = action->payload.decal.size * event->sizeScale;
		desc.orientation = DEG2RAD( action->payload.decal.angle
			+ (float)( ( event->seed ^ action->actionId ) & 0xffffu )
				* ( 360.0f / 65536.0f ) ); Vector4Copy( color, desc.rgba );
		desc.shader = (qhandle_t)action->payload.decal.material; desc.lifetime = action->duration;
		{
			static unsigned decalDispatches;
			if ( ++decalDispatches <= 3u )
				Com_Log( SEV_INFO, LOG_CH(ch_wired_fx), "decal action dispatched: radius %.1f material %u lifetime %.1f at %.0f %.0f %.0f\n",
					desc.radius, (unsigned)desc.shader, desc.lifetime, desc.origin[0], desc.origin[1], desc.origin[2] );
		}
		re.AddDecalToScene( &desc ); return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_MODEL: {
		const wiredFxModelAction_t *model = &action->payload.model;
		refEntity_t entity = {0};
		if ( !re.AddRefEntityToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		entity.reType = RT_MODEL;
		entity.hModel = (qhandle_t)model->model;
		entity.customShader = (qhandle_t)model->material;
		entity.shaderTime.f = event->startTimeSeconds;
		if ( action->flags & WIRED_FX_ACTION_NO_SHADOWS ) entity.renderfx |= RF_NOSHADOW;
		VectorCopy( origin, entity.origin );
		AxisCopy( actionAxis, entity.axis );
		if ( model->radialScale[0] || model->radialScale[1] || model->twistDegrees || model->warp ) {
			// A rotating elliptical wave distorts the energy surface locally.
			// Evaluate from event time so frame rate does not affect the motion.
			float t = profile->duration > 0 ? Com_Clamp( 0, 1,
				(context->now - event->startTimeSeconds) / profile->duration ) : 0;
			float u = t * t * (3 - 2 * t);
			float radius = (model->radialScale[0] ? model->radialScale[0] : 1) * (1-u)
				+ (model->radialScale[1] ? model->radialScale[1] : 1) * u;
			float wave = model->warp * sinf( DEG2RAD( 720 * t ) );
			float angle = DEG2RAD( model->twistDegrees * u );
			float cs = cosf( angle ), sn = sinf( angle );
			for ( int i = 0; i < 3; ++i ) {
				entity.axis[0][i] = radius * (1+wave) * (cs*actionAxis[0][i] + sn*actionAxis[1][i]);
				entity.axis[1][i] = radius * (1-wave) * (cs*actionAxis[1][i] - sn*actionAxis[0][i]);
			}
			entity.nonNormalizedAxes = qtrue;
		}
		// Additive model shaders use rgbGen entity for their fade.
		for ( int i = 0; i < 4; ++i )
			entity.shader.rgba[i] = (byte)( Com_Clamp( 0, 1, color[i] * (i < 3 ? fade : 1) ) * 255.0f );
		re.AddRefEntityToScene( &entity, qfalse );
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_SOUND: {
		if ( action->payload.sound.looping ) {
			if ( !( event->flags & WIRED_FX_EVENT_HAS_SOURCE_ENTITY ) )
				return WIRED_FX_DISPATCH_DROPPED;
			S_AddLoopingSound( event->sourceEntityNum, origin,
				( event->flags & WIRED_FX_EVENT_HAS_VELOCITY ) ? event->velocity : vec3_origin,
				(sfxHandle_t)action->payload.sound.sound );
			return WIRED_FX_DISPATCH_EXECUTED;
		}
		if ( action->payload.sound.sourceBound ) {
			if ( !( event->flags & WIRED_FX_EVENT_HAS_SOURCE_ENTITY ) )
				return WIRED_FX_DISPATCH_DROPPED;
			S_StartSound( NULL, event->sourceEntityNum,
				action->payload.sound.channel,
				(sfxHandle_t)action->payload.sound.sound );
		} else {
			S_StartSound( origin, ENTITYNUM_WORLD,
				action->payload.sound.channel,
				(sfxHandle_t)action->payload.sound.sound );
		}
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_SCREEN_SHAKE:
		CL_WiredFx_StartShake( scheduledTime, action, event );
		return WIRED_FX_DISPATCH_EXECUTED;
	case WIRED_FX_ACTION_CONTROLLER_SHAKE:
		/* Haptics need a portable input-service contract. Camera shake is a
		 * different authored action, so never substitute it here. */
		return WIRED_FX_DISPATCH_UNSUPPORTED;
	case WIRED_FX_ACTION_WIND: {
		uint32_t mixed = event->seed ^ action->actionId * 0x9E3779B9u;
		float fraction = (float)( mixed & 0xffffu ) / 65535.0f;
		float angle = DEG2RAD( action->payload.wind.angle );
		float strength = action->payload.wind.strength[0] +
			( action->payload.wind.strength[1] - action->payload.wind.strength[0] ) * fraction;
		s_fx.presentation.flags |= WIRED_FX_FRAME_HAS_WIND;
		s_fx.presentation.windDirection[0] = cosf( angle );
		s_fx.presentation.windDirection[1] = sinf( angle );
		s_fx.presentation.windDirection[2] = 0.0f;
		s_fx.presentation.windStrength = strength * action->payload.wind.multiplier * event->intensity;
		s_fx.windEnd = scheduledTime + MAX( action->duration, 0.001f );
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_RENDER_PARM:
		if ( !CL_WiredFx_SetRenderParm( action->payload.renderParm.handle,
			action->payload.renderParm.value ) ) return WIRED_FX_DISPATCH_DROPPED;
		s_fx.presentation.flags |= WIRED_FX_FRAME_HAS_RENDER_PARMS;
		return WIRED_FX_DISPATCH_EXECUTED;
	case WIRED_FX_ACTION_ENV_OVERRIDE:
		s_fx.presentation.renderParmCount = 0u;
		memset( s_fx.presentation.renderParms, 0, sizeof( s_fx.presentation.renderParms ) );
		/* fall through: override replaces, change merges */
	case WIRED_FX_ACTION_ENV_CHANGE: {
		uint32_t i;
		s_fx.presentation.environment = action->payload.environment.environment;
		s_fx.presentation.flags |= WIRED_FX_FRAME_HAS_ENVIRONMENT;
		for ( i = 0u; i < action->payload.environment.renderParmCount; ++i ) {
			if ( !CL_WiredFx_SetRenderParm( action->payload.environment.renderParms[i].handle,
				action->payload.environment.renderParms[i].value ) ) return WIRED_FX_DISPATCH_DROPPED;
		}
		if ( s_fx.presentation.renderParmCount ) s_fx.presentation.flags |= WIRED_FX_FRAME_HAS_RENDER_PARMS;
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_FLARE: case WIRED_FX_ACTION_GODRAY: {
		refEntity_t entity;
		vec3_t spriteOrigin;
		float intensity = Com_Clamp( 0.0f, 4.0f, event->intensity );
		float layerIntensity = intensity;
		float radius;
		float depth = 0.0f;
		float aspect = action->type == WIRED_FX_ACTION_FLARE && action->payload.flare.aspect > 0.0f
			? action->payload.flare.aspect : 1.0f;
		qhandle_t shader;
		if ( !re.AddRefEntityToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		if ( action->type == WIRED_FX_ACTION_FLARE ) {
			const float intensityPower = action->payload.flare.intensityPower > 0.0f
				? action->payload.flare.intensityPower : 1.0f;
			layerIntensity = powf( intensity, intensityPower );
		}
		VectorCopy( origin, spriteOrigin );
		if ( action->type == WIRED_FX_ACTION_FLARE && action->payload.flare.autosprite &&
				 context->refdef ) {
			vec3_t toSource, opticalCentre, sourceDelta;
			VectorSubtract( origin, context->refdef->vieworg, toSource );
			depth = DotProduct( toSource, context->refdef->viewaxis[0] );
			if ( depth <= 0.0f ) return WIRED_FX_DISPATCH_EXECUTED;
			VectorMA( context->refdef->vieworg, depth,
				context->refdef->viewaxis[0], opticalCentre );
			VectorSubtract( origin, opticalCentre, sourceDelta );
			VectorMA( opticalCentre, action->payload.flare.position[0],
				sourceDelta, spriteOrigin );
		}
		if ( action->type == WIRED_FX_ACTION_GODRAY ) {
			int channel;
			for ( channel = 0; channel < 4; ++channel )
				color[channel] = color[channel] * action->payload.godray.color[channel]
					* action->payload.godray.colorScale * intensity;
			shader = (qhandle_t)action->payload.godray.material;
			radius = event->sizeScale * (float)action->payload.godray.size;
		} else {
			int channel;
			for ( channel = 0; channel < 4; ++channel )
				color[channel] *= layerIntensity;
			shader = (qhandle_t)action->payload.flare.flare;
			radius = event->sizeScale * ( action->payload.flare.size > 0.0f
				? action->payload.flare.size : 1.0f );
			if ( action->payload.flare.screenSpace && context->refdef && depth > 0.0f ) {
				/* size is a radius in 720p reference pixels. Project that fixed
				 * angular extent to world units at this source depth. */
				radius *= depth * tanf( DEG2RAD( context->refdef->fov_y * 0.5f ) ) / 360.0f;
			}
		}
		if ( action->type == WIRED_FX_ACTION_FLARE && context->refdef &&
			 action->payload.flare.autosprite ) {
			VectorMA( spriteOrigin, radius * action->payload.flare.position[1],
				context->refdef->viewaxis[1], spriteOrigin );
			VectorMA( spriteOrigin, radius * action->payload.flare.position[2],
				context->refdef->viewaxis[2], spriteOrigin );
		}
		/* One material-aware quad path owns every flare layer.  A beam with
		 * aspect 1 is the circular radial sprite; wider aspects are anamorphic
		 * streaks.  Keeping both on the same primitive preserves texture stages,
		 * additive coverage and no-depth semantics across RAL backends. */
		if ( action->type == WIRED_FX_ACTION_FLARE && context->refdef ) {
			beamDesc_t beam;
			vec3_t screenAxis;
			const float rotation = DEG2RAD( action->payload.flare.screenRotation );
			const float halfWidth = radius * aspect;
			if ( !re.AddBeamToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
			memset( &beam, 0, sizeof( beam ) );
			VectorScale( context->refdef->viewaxis[1], cosf( rotation ), screenAxis );
			VectorMA( screenAxis, sinf( rotation ), context->refdef->viewaxis[2], screenAxis );
			VectorMA( spriteOrigin, halfWidth, screenAxis, beam.start );
			VectorMA( spriteOrigin, -halfWidth, screenAxis, beam.end );
			beam.startWidth = beam.endWidth = radius;
			Vector4Copy( color, beam.startColor );
			Vector4Copy( color, beam.endColor );
			beam.shader = shader;
			beam.axialCopies = 1;
			beam.startEntityNum = beam.endEntityNum = -1;
			beam.flags = PRIM_FLAG_ADDITIVE | PRIM_FLAG_NO_DEPTH_TEST;
			re.AddBeamToScene( &beam );
			return WIRED_FX_DISPATCH_EXECUTED;
		}
		memset( &entity, 0, sizeof( entity ) );
		entity.reType = RT_SPRITE;
		entity.customShader = shader;
		entity.radius = radius;
		VectorCopy( spriteOrigin, entity.origin );
		for ( int channel = 0; channel < 4; ++channel )
			entity.shader.rgba[channel] = (byte)( Com_Clamp( 0, 1, color[channel] ) * 255.0f );
		re.AddRefEntityToScene( &entity, qfalse ); return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_RIBBON:
	case WIRED_FX_ACTION_BEAM: {
		uint32_t i, count = action->payload.ribbon.count;
		float age = MAX( context->now - event->startTimeSeconds, 0.0f );
		float lifeFade = 1.0f;
		uint32_t seed = CL_WiredFx_SpatialSeed( event->origin );
		if ( action->type == WIRED_FX_ACTION_BEAM ) {
			if ( !re.AddBeamToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		} else if ( !re.AddRibbonToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		if ( action->payload.ribbon.lifetime > 0.0f ) {
			if ( age > action->payload.ribbon.lifetime ) return WIRED_FX_DISPATCH_EXECUTED;
			if ( action->payload.ribbon.fadeOut > 0.0f &&
				 age > action->payload.ribbon.lifetime - action->payload.ribbon.fadeOut )
				lifeFade = ( action->payload.ribbon.lifetime - age ) / action->payload.ribbon.fadeOut;
		}
		for ( i = 0u; i < count; ++i ) {
			ribbonPoint_t points[2]; ribbonDesc_t desc;
			vec3_t end;
			memset( points, 0, sizeof( points ) ); memset( &desc, 0, sizeof( desc ) );
			VectorCopy( origin, points[0].pos );
			if ( count == 1u && ( event->flags & WIRED_FX_EVENT_HAS_END_ORIGIN ) ) {
				VectorCopy( event->endOrigin, end );
			} else {
				vec3_t direction;
				float tangentA = CL_WiredFx_Random01( &seed ) * 2.0f - 1.0f;
				float tangentB = CL_WiredFx_Random01( &seed ) * 2.0f - 1.0f;
				float length = action->payload.ribbon.length[0]
					+ CL_WiredFx_Random01( &seed ) *
						( action->payload.ribbon.length[1] - action->payload.ribbon.length[0] );
				float normalScale = action->payload.ribbon.normalScale[0]
					+ CL_WiredFx_Random01( &seed ) *
						( action->payload.ribbon.normalScale[1] - action->payload.ribbon.normalScale[0] );
				VectorScale( &event->axis[6], normalScale, direction );
				VectorMA( direction, tangentA * action->payload.ribbon.spread, &event->axis[0], direction );
				VectorMA( direction, tangentB * action->payload.ribbon.spread, &event->axis[3], direction );
				VectorNormalize( direction );
				VectorMA( origin, length, direction, end );
			}
			VectorCopy( end, points[1].pos );
			points[0].width = action->payload.ribbon.width * event->sizeScale;
			points[1].width = action->payload.ribbon.endWidth * event->sizeScale;
			for ( int channel = 0; channel < 4; ++channel ) {
				points[0].rgba[channel] = color[channel] * action->payload.ribbon.startColor[channel] * lifeFade;
				points[1].rgba[channel] = color[channel] * action->payload.ribbon.endColor[channel] * lifeFade;
			}
			if ( action->type == WIRED_FX_ACTION_BEAM ) {
				beamDesc_t beam;
				memset( &beam, 0, sizeof( beam ) );
				VectorCopy( points[0].pos, beam.start );
				VectorCopy( points[1].pos, beam.end );
				beam.startWidth = points[0].width;
				beam.endWidth = points[1].width;
				Vector4Copy( points[0].rgba, beam.startColor );
				Vector4Copy( points[1].rgba, beam.endColor );
				beam.shader = (qhandle_t)action->payload.ribbon.ribbon;
				beam.duration = action->payload.ribbon.lifetime;
				beam.fadeOut = action->payload.ribbon.fadeOut;
				beam.axialCopies = 1;
				beam.startEntityNum = -1;
				beam.endEntityNum = -1;
				re.AddBeamToScene( &beam );
			} else {
				desc.points = points; desc.numPoints = 2;
				desc.shader = (qhandle_t)action->payload.ribbon.ribbon;
				re.AddRibbonToScene( &desc );
			}
		}
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	case WIRED_FX_ACTION_RADIAL_BLUR:
		s_fx.presentation.flags |= WIRED_FX_FRAME_HAS_RADIAL_BLUR;
		s_fx.presentation.radialBlurScale = action->payload.radialBlur.maxScale *
			event->intensity * fade;
		s_fx.radialBlurEnd = scheduledTime + MAX( action->duration, 0.001f );
		return WIRED_FX_DISPATCH_EXECUTED;
	case WIRED_FX_ACTION_FADE_PARENT: return WIRED_FX_DISPATCH_EXECUTED;
	case WIRED_FX_ACTION_SPRITE: {
		refEntity_t entity;
		uint32_t seed = event->seed ^ action->actionId;
		uint32_t timeSeed = event->seed;
		float lifetime = action->payload.sprite.lifetime > 0.0f
			? action->payload.sprite.lifetime : profile->duration;
		float jitter;
		if ( action->payload.sprite.startTimeJitterSteps >= 2u ) {
			uint32_t step = CL_WiredFx_RandomStep( &timeSeed ) %
				action->payload.sprite.startTimeJitterSteps;
			jitter = action->payload.sprite.startTimeJitter * (float)step /
				(float)( action->payload.sprite.startTimeJitterSteps - 1u );
		} else {
			jitter = action->payload.sprite.startTimeJitter * CL_WiredFx_Random01( &timeSeed );
		}
		float startTime = event->startTimeSeconds - jitter;
		float age = MAX( context->now - startTime, 0.0f );
		float fraction = lifetime > 0.0f ? Com_Clamp( 0.0f, 1.0f, age / lifetime ) : 0.0f;
		if ( !re.AddRefEntityToScene ) return WIRED_FX_DISPATCH_UNSUPPORTED;
		if ( lifetime > 0.0f && age > lifetime )
			return WIRED_FX_DISPATCH_EXECUTED;
		color[3] = action->color[3] * event->color[3] *
			CL_WiredFx_FadeForDuration( action, age, lifetime );
		memset( &entity, 0, sizeof( entity ) );
		entity.reType = RT_SPRITE;
		entity.customShader = (qhandle_t)action->payload.sprite.material;
		entity.radius = ( action->payload.sprite.radius[0]
			+ ( action->payload.sprite.radius[1] - action->payload.sprite.radius[0] ) * fraction ) * event->sizeScale;
		entity.rotation = action->payload.sprite.randomRotation
			? (float)( CL_WiredFx_RandomStep( &seed ) % 360u ) : 0.0f;
		entity.shaderTime.f = startTime;
		/* First-person weapon geometry owns the bounded weapon depth range.
		 * View-attached muzzle sprites must opt into the same range or nearby
		 * world decals can occlude smoke that physically starts at tag_flash. */
		if ( ( action->flags & WIRED_FX_ACTION_VIEW_DEPTH_HACK ) &&
				( event->conditionMask & WIRED_FX_CONDITION_LOCAL_VIEW ) )
			entity.renderfx = RF_DEPTHHACK | RF_FIRST_PERSON;
		VectorCopy( origin, entity.origin );
		VectorMA( entity.origin, age, action->payload.sprite.velocity, entity.origin );
		const float *orbit = action->payload.sprite.orbit;
		if ( orbit[0] || orbit[1] ) {
			float angle = DEG2RAD( orbit[2] + orbit[3] * fraction );
			float radius = (orbit[0] + (orbit[1] - orbit[0]) * fraction) * event->sizeScale;
			VectorMA( entity.origin, radius * cosf( angle ), actionAxis[0], entity.origin );
			VectorMA( entity.origin, radius * sinf( angle ), actionAxis[1], entity.origin );
		}
		for ( int channel = 0; channel < 4; ++channel )
			entity.shader.rgba[channel] = (byte)( Com_Clamp( 0, 1, color[channel] ) * 255.0f );
		re.AddRefEntityToScene( &entity, qfalse );
		return WIRED_FX_DISPATCH_EXECUTED;
	}
	default: return WIRED_FX_DISPATCH_UNSUPPORTED;
	}
}

void CL_WiredFx_ServiceScene( refdef_t *refdef ) {
	clWiredFxDispatchContext_t context;
	float now;
	if ( !refdef ) return;
	now = (float)refdef->time * 0.001f;
	context.now = now;
	context.refdef = refdef;
	context.flashes.count = 0;
	if ( now >= s_fx.windEnd ) {
		s_fx.presentation.flags &= ~WIRED_FX_FRAME_HAS_WIND;
		VectorClear( s_fx.presentation.windDirection );
		s_fx.presentation.windStrength = 0.0f;
	}
	if ( now >= s_fx.radialBlurEnd ) {
		s_fx.presentation.flags &= ~WIRED_FX_FRAME_HAS_RADIAL_BLUR;
		s_fx.presentation.radialBlurScale = 0.0f;
	}
	WiredFx_Service( &s_fx.runtime, &s_fx.registry, now, refdef->vieworg,
		CL_WiredFx_Dispatch, &context );
	int shadowAvailable = 1;
	s_fx.flashSubmitted += context.flashes.count;
	for ( unsigned i = 0; i < context.flashes.count; ++i ) {
		const wiredFlashLight_t *light = &context.flashes.lights[i];
		if ( light->profile ) {
			wiredHybridLight_t h = wired_flash_build( light, refdef, shadowAvailable );
			if ( h.shadowPriority ) shadowAvailable = 0;
			re.AddHybridLightToScene( &h );
			++s_fx.hybridSubmitted;
			if ( wired_flash_temporal_mask( &h.bloom ) ) ++s_fx.flashMasks;
		} else if ( VectorCompare( light->origin, light->end ) )
			re.AddLightToScene( light->origin, light->radius, light->color[0], light->color[1], light->color[2] );
		else
			re.AddLinearLightToScene( light->origin, light->end, light->radius,
				light->color[0], light->color[1], light->color[2] );
	}
	refdef->wiredFx = s_fx.presentation;
	{
		vec3_t angleDelta = { 0.0f, 0.0f, 0.0f };
		uint32_t i;
		for ( i = 0u; i < CL_WIRED_FX_MAX_SHAKES; ++i ) {
			clWiredFxShake_t *shake = &s_fx.shakes[i];
			float duration, age, remaining, envelope = 1.0f, distanceScale = 1.0f;
			if ( now < shake->start || now >= shake->end ) continue;
			duration = MAX( shake->end - shake->start, 0.001f );
			age = now - shake->start;
			remaining = ( shake->end - now ) / duration;
			if ( shake->fadeIn > 0.0f && age < shake->fadeIn )
				envelope = age / shake->fadeIn;
			if ( shake->fadeOut > 0.0f && remaining * duration < shake->fadeOut )
				envelope = MIN( envelope, remaining * duration / shake->fadeOut );
			if ( shake->radius > 0.0f ) {
				float distance = Distance( refdef->vieworg, shake->origin );
				if ( distance >= shake->radius ) distanceScale = 0.0f;
				else distanceScale = 1.0f - distance / shake->radius;
			}
			envelope *= distanceScale * shake->magnitude;
			if ( shake->mode == 1u ) {
				float kick = powf( remaining, shake->decayExponent ) * envelope;
				angleDelta[PITCH] -= shake->maxAngles[PITCH] * kick;
				angleDelta[YAW] += shake->maxAngles[YAW] * kick;
				angleDelta[ROLL] += shake->maxAngles[ROLL] * kick *
					( ( shake->seed & 1u ) ? 1.0f : -1.0f );
			} else {
				uint32_t noise = shake->seed ^ (uint32_t)refdef->time * 0x9E3779B9u;
				float randomValue[6];
				int channel;
				for ( channel = 0; channel < 6; ++channel )
					randomValue[channel] = CL_WiredFx_Random01( &noise ) * 2.0f - 1.0f;
				refdef->vieworg[0] += randomValue[0] * shake->maxOffset[0] * envelope;
				refdef->vieworg[1] += randomValue[1] * shake->maxOffset[1] * envelope;
				refdef->vieworg[2] += randomValue[2] * shake->maxOffset[2] * envelope;
				angleDelta[PITCH] += randomValue[3] * shake->maxAngles[PITCH] * envelope;
				angleDelta[YAW] += randomValue[4] * shake->maxAngles[YAW] * envelope;
				angleDelta[ROLL] += randomValue[5] * shake->maxAngles[ROLL] * envelope;
			}
		}
		if ( angleDelta[0] != 0.0f || angleDelta[1] != 0.0f || angleDelta[2] != 0.0f ) {
			vec3_t deltaAxis[3], shakenAxis[3];
			AnglesToAxis( angleDelta, deltaAxis );
			MatrixMultiply( deltaAxis, refdef->viewaxis, shakenAxis );
			AxisCopy( shakenAxis, refdef->viewaxis );
		}
	}
}
