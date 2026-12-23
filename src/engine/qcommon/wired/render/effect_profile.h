// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
effect_profile.h — backend-neutral WiredFX authored recipe contract

This is an orchestration ABI, not a particle simulator and not an idDecl
parser.  It keeps the complete, source-verified id Tech 5 idDeclFX action
vocabulary while expressing every reference as a stable integer handle.
Pointers, backend-native objects and game-private types are forbidden so a
profile can cross the native/WASM seam once at registration time.
*/
#pragma once

#include "../../q_shared.h"

#define WIRED_FX_PROFILE_SCHEMA_VERSION 1u
#define WIRED_FX_EVENT_SCHEMA_VERSION 3u
#define WIRED_FX_MAX_ACTIONS 32u
#define WIRED_FX_MAX_PROFILES 64u
#define WIRED_FX_MAX_ENV_RENDER_PARMS 16u
#define WIRED_FX_MAX_FRAME_RENDER_PARMS 16u
#define WIRED_FX_NO_ACTION UINT32_MAX

/* Stable authored profile handles. Append only; recipes live in apps/q3now/content. */
#define WIRED_FX_PROFILE_ROCKET_EXPLOSION 1u
#define WIRED_FX_PROFILE_ROCKET_DETONATION 2u
#define WIRED_FX_PROFILE_ROCKET_UNDERWATER 3u
#define WIRED_FX_PROFILE_ROCKET_TRAIL 4u
#define WIRED_FX_PROFILE_GRENADE_TRAIL 5u
#define WIRED_FX_PROFILE_GRENADE_EXPLOSION 6u
#define WIRED_FX_PROFILE_GRENADE_UNDERWATER 7u
#define WIRED_FX_PROFILE_MACHINEGUN_IMPACT 8u
#define WIRED_FX_PROFILE_MACHINEGUN_IMPACT_REDUCED 9u
#define WIRED_FX_PROFILE_SHOTGUN_IMPACT 10u
#define WIRED_FX_PROFILE_SHOTGUN_IMPACT_REDUCED 11u
#define WIRED_FX_PROFILE_MACHINEGUN_TRACER 12u
#define WIRED_FX_PROFILE_MACHINEGUN_FIRE 13u
#define WIRED_FX_PROFILE_SHOTGUN_FIRE 14u
#define WIRED_FX_PROFILE_SHOTGUN_FIRE_WIDE 15u
#define WIRED_FX_PROFILE_GRENADE_FIRE 16u
#define WIRED_FX_PROFILE_ROCKET_FIRE 17u
#define WIRED_FX_PROFILE_WEAPON_WATER_TRAIL 18u
#define WIRED_FX_PROFILE_WEAPON_WATER_SPLASH 19u
#define WIRED_FX_PROFILE_ROCKET_FLIGHT 20u
#define WIRED_FX_PROFILE_GRENADE_BOUNCE 21u
#define WIRED_FX_PROFILE_SHOTGUN_SMOKE 22u
#define WIRED_FX_PROFILE_SHOTGUN_SMOKE_WIDE 23u
#define WIRED_FX_PROFILE_WORLD_EARTHQUAKE 24u
#define WIRED_FX_PROFILE_ROCKET_LAYERED_EXPLOSION 25u
#define WIRED_FX_PROFILE_ROCKET_LAYERED_DETONATION 26u
#define WIRED_FX_PROFILE_ROCKET_LAYERED_UNDERWATER 27u
#define WIRED_FX_PROFILE_GRENADE_LAYERED_EXPLOSION 28u
#define WIRED_FX_PROFILE_CINEMATIC_LENS_FLARE 29u
#define WIRED_FX_PROFILE_ENERGY_FLASH 30u
#define WIRED_FX_PROFILE_PLASMA_FLASH 31u
#define WIRED_FX_PROFILE_GAUNTLET_FLASH 32u
#define WIRED_FX_PROFILE_LIGHTNING_FLASH 33u
#define WIRED_FX_PROFILE_TELEPORT_IN 34u
#define WIRED_FX_PROFILE_TELEPORT_OUT 35u

typedef enum {
	WIRED_FX_ACTION_LIGHT = 0,
	WIRED_FX_ACTION_PARTICLE,
	WIRED_FX_ACTION_DECAL,
	WIRED_FX_ACTION_DECAL2,
	WIRED_FX_ACTION_MODEL,
	WIRED_FX_ACTION_SOUND,
	WIRED_FX_ACTION_SCREEN_SHAKE,
	WIRED_FX_ACTION_CONTROLLER_SHAKE,
	WIRED_FX_ACTION_WIND,
	WIRED_FX_ACTION_RENDER_PARM,
	WIRED_FX_ACTION_ENV_OVERRIDE,
	WIRED_FX_ACTION_ENV_CHANGE,
	WIRED_FX_ACTION_FLARE,
	WIRED_FX_ACTION_RADIAL_BLUR,
	WIRED_FX_ACTION_RIBBON,
	WIRED_FX_ACTION_FADE_PARENT,
	WIRED_FX_ACTION_GODRAY,
	WIRED_FX_ACTION_SPRITE,
	/* Wired extension: a two-point, engine-managed persistent primitive. Unlike
	 * transient ribbon strips, a beam is submitted once and owns its lifetime. */
	WIRED_FX_ACTION_BEAM,
	WIRED_FX_ACTION_COUNT
} wiredFxActionType_t;

typedef enum {
	WIRED_FX_ORIGIN_START = 0,
	WIRED_FX_ORIGIN_TRACK,
	WIRED_FX_ORIGIN_TRACK_LOCAL,
	WIRED_FX_ORIGIN_EXTERNAL,
	WIRED_FX_ORIGIN_MIDPOINT
} wiredFxOriginType_t;

typedef enum {
	WIRED_FX_ROTATION_START_AXIS = 0,
	WIRED_FX_ROTATION_START_AXIS_PARENT,
	WIRED_FX_ROTATION_TRACK_AXIS,
	WIRED_FX_ROTATION_TRACK_AXIS_PARENT,
	WIRED_FX_ROTATION_TRACK_LOCAL_AXIS,
	WIRED_FX_ROTATION_EXPLICIT_ANGLES,
	WIRED_FX_ROTATION_EXPLICIT_CURVES,
	WIRED_FX_ROTATION_EXPLICIT_CURVES_LOCAL,
	WIRED_FX_ROTATION_EXTERNAL
} wiredFxRotationType_t;

typedef enum {
	WIRED_FX_PATH_SAMPLING_CENTERED = 0,
	WIRED_FX_PATH_SAMPLING_ENDPOINT,
	WIRED_FX_PATH_SAMPLING_RANDOM_SPACING,
	WIRED_FX_PATH_SAMPLING_COUNT
} wiredFxPathSampling_t;

#define WIRED_FX_ACTION_RESTART                 0x00000001u
#define WIRED_FX_ACTION_LOOP                    0x00000002u
#define WIRED_FX_ACTION_NO_SHADOWS              0x00000004u
#define WIRED_FX_ACTION_FILTER_HIGH_VIOLENCE    0x00000008u
#define WIRED_FX_ACTION_OPTIONAL_RESOURCE       0x00000010u
#define WIRED_FX_ACTION_TRACK_VELOCITY          0x00000020u
#define WIRED_FX_ACTION_USE_GPU_LIFECYCLE       0x00000040u
#define WIRED_FX_ACTION_VIEW_DEPTH_HACK          0x00000080u
#define WIRED_FX_ACTION_ANALYTIC_BURST          0x00000100u

typedef struct {
	uint32_t handle;
	float value[4];
} wiredFxRenderParmValue_t;

typedef struct {
	uint32_t material;
	/* `radius` is the initial extent. `radiusEnd` optionally animates that
	 * extent over the light lifetime; an all-zero value preserves the legacy
	 * constant-radius contract for programmatically constructed profiles. */
	float radius[3];
	float radiusEnd[3];
	float intensity;
	float radiusJitter;
	/* Forward extension of a flash along the event's normalized Z axis. */
	float forwardReach;
	float coneInner, coneOuter, fill, bounce, volume;
	uint32_t attenuation, cookie;
	float bloomGain, bloomRadius, bloomPower, bloomTint[3];
	/* Optional presentation lifetime. Zero inherits the profile duration. */
	float lifetime;
	/* Optional backdated start, shared with sprite timing for legacy
	 * explosion recipes whose visual and light lived on one local entity. */
	float startTimeJitter;
	/* Zero keeps continuous sampling; values >= 2 quantize the inclusive
	 * [0, radiusJitter] range for legacy recipes that used integer jitter. */
	uint32_t radiusJitterSteps;
	uint32_t startTimeJitterSteps;
} wiredFxLightAction_t;

typedef struct {
	float centerScale[4], tintPower[4];
} wiredFlashBloom_t;

// temporal_resolve.comp reserves the low byte for quality settings.
static inline uint32_t wired_flash_temporal_mask( const wiredFlashBloom_t *flash ) {
	const float *uv = flash->centerScale;
	if ( !(uv[0] >= 0 && uv[0] <= 1 && uv[1] >= 0 && uv[1] <= 1 && uv[3] >= 1) ) return 0;
	return ((uint32_t)(uv[0] * 255 + .5f) << 8) | ((uint32_t)(uv[1] * 255 + .5f) << 16)
		| ((uint32_t)(255 / uv[3] + .5f) << 24);
}

typedef struct {
	float origin[3], direction[3], color[3], radius;
	float coneCode;
	uint32_t shadowPriority;
	wiredFlashBloom_t bloom;
} wiredHybridLight_t;

/* Explicitly unshadowed point source. Priority zero is already used by
 * ordinary point lights and non-shadowing cones. */
#define WIRED_FX_UNSHADOWED_POINT 0xffffffffu

typedef struct {
	uint32_t particleClass;
	uint32_t maxParticles;
	float velocityScale;
	float minVelocity;
	float spawnRate;
	float trailSpacing;
	float screenExcludeAngle;
	uint32_t rateBoundaryAligned;
	uint32_t pathSampling;
} wiredFxParticleAction_t;

typedef struct {
	uint32_t material;
	float angle;
	float depth;
	float size;
} wiredFxDecalAction_t;

typedef struct {
	uint32_t model;
	uint32_t material;
	/* Zero scale endpoints preserve unit axes in older profiles. */
	float radialScale[2], twistDegrees, warp;
} wiredFxModelAction_t;

typedef struct {
	uint32_t sound;
	int32_t channel;
	uint32_t looping; // entity-bound looping sound; zero remains one-shot
	/* One-shot spatialization follows the event source entity instead of using
	 * the event's fixed world origin. Requires HAS_SOURCE_ENTITY at dispatch. */
	uint32_t sourceBound;
} wiredFxSoundAction_t;

typedef struct {
	float magnitude;
	float controllerScale;
	float maxAngles[3];
	float maxOffset[3];
	float radius;
	float decayExponent;
	uint32_t mode;
} wiredFxScreenShakeAction_t;

typedef struct {
	float highMagnitude;
	float lowMagnitude;
	float highDuration;
	float lowDuration;
	uint32_t amplitudeCurve;
} wiredFxControllerShakeAction_t;

typedef struct {
	float angle;
	float multiplier;
	float strength[2];
} wiredFxWindAction_t;

typedef struct {
	uint32_t handle;
	float value[4];
} wiredFxRenderParmAction_t;

typedef struct {
	uint32_t environment;
	uint32_t renderParmCount;
	wiredFxRenderParmValue_t renderParms[WIRED_FX_MAX_ENV_RENDER_PARMS];
} wiredFxEnvironmentAction_t;

typedef struct {
	uint32_t flare;
	/* With autosprite enabled, x is the optical-axis position: 1 = source,
	 * 0 = optical centre at source depth, negative values mirror across it.
	 * y/z offset the layer in camera-right/camera-up units of its own size;
	 * this permits authored prism separation without backend-specific shaders. */
	float position[3];
	uint32_t autosprite;
	/* Interpret size as radius pixels at a 720-line reference height, then
	 * project it to the source depth. This keeps optical artifacts camera-bound. */
	uint32_t screenSpace;
	float size;
	/* Width / height ratio. Non-square flares use a camera-facing quad so
	 * anamorphic streaks do not depend on backend-specific tcMod support. */
	float aspect;
	/* Clockwise screen-plane rotation in degrees for non-square layers. */
	float screenRotation;
	/* Per-layer response to the semantic source intensity. Zero/one is linear;
	 * values below one retain veiling glare, values above one gate hot cores. */
	float intensityPower;
} wiredFxFlareAction_t;

typedef struct {
	float maxScale;
} wiredFxRadialBlurAction_t;

typedef struct {
	uint32_t ribbon;
	float width;
	float endWidth;
	uint32_t count;
	float length[2];
	float normalScale[2];
	float spread;
	float lifetime;
	float fadeOut;
	float startColor[4];
	float endColor[4];
} wiredFxRibbonAction_t;

typedef struct {
	uint32_t material;
	float radius[2];
	float velocity[3];
	/* Optional action-local visual lifetime. Zero inherits profile duration. */
	float lifetime;
	/* Advances the complete sprite lifecycle, matching legacy explosion start-time
	 * skew without making the shader clock disagree with radius/alpha. */
	float startTimeJitter;
	/* Zero keeps continuous sampling; values >= 2 quantize the inclusive range. */
	uint32_t startTimeJitterSteps;
	uint32_t randomRotation;
	/* Initial/final orbit radius, initial angle and sweep in degrees. */
	float orbit[4];
} wiredFxSpriteAction_t;

typedef struct {
	uint32_t material;
	float color[4];
	float colorScale;
	uint32_t size;
	uint32_t sourceSize;
} wiredFxGodrayAction_t;

typedef union {
	wiredFxLightAction_t light;
	wiredFxParticleAction_t particle;
	wiredFxDecalAction_t decal;
	wiredFxModelAction_t model;
	wiredFxSoundAction_t sound;
	wiredFxScreenShakeAction_t screenShake;
	wiredFxControllerShakeAction_t controllerShake;
	wiredFxWindAction_t wind;
	wiredFxRenderParmAction_t renderParm;
	wiredFxEnvironmentAction_t environment;
	wiredFxFlareAction_t flare;
	wiredFxRadialBlurAction_t radialBlur;
	wiredFxRibbonAction_t ribbon;
	wiredFxGodrayAction_t godray;
	wiredFxSpriteAction_t sprite;
} wiredFxActionPayload_t;

typedef struct {
	uint32_t type;                 // wiredFxActionType_t
	uint32_t flags;                // WIRED_FX_ACTION_* bits
	uint32_t actionId;             // stable authoring identity; non-zero
	uint32_t groupId;              // optional stable group identity
	uint32_t parentAction;         // WIRED_FX_NO_ACTION or an earlier action
	uint32_t fireAction;           // WIRED_FX_NO_ACTION or any action index
	uint32_t originType;           // wiredFxOriginType_t
	uint32_t rotationType;         // wiredFxRotationType_t
	uint64_t startConditionMask;
	uint64_t stopConditionMask;
	uint64_t extraConditionMask;
	float delay[2];                // random range in seconds
	float duration;
	float fadeInTime;
	float fadeOutTime;
	float lodNear;
	float lodFar;
	float boundsRadius;
	float offset[3];
	float rotationDegrees[3];
	float color[4];
	uint32_t maxInstances;         // hard action-local admission budget
	uint32_t colorSource;          // WIRED_FX_COLOR_* (formerly reserved)
	float tintStrength;            // RGB interpolation only, never changes opacity
	uint32_t reserved;
	wiredFxActionPayload_t payload;
} wiredFxAction_t;

typedef struct {
	uint32_t schemaVersion;
	uint32_t actionCount;
	uint32_t maxActiveActions;
	uint32_t maxInstances;
	uint32_t parentProfile;        // zero or an earlier registered handle
	uint32_t actionOverrideMask;   // child action slots replacing parent slots
	uint32_t flags;                // reserved; zero in schema 1
	uint32_t seed;
	float duration;                // zero derives the maximum from actions
	float lodNear;
	float lodFar;
	float boundsRadius;
	wiredFxAction_t actions[WIRED_FX_MAX_ACTIONS];
	uint32_t reserved[8];
} wiredFxProfile_t;

#define WIRED_FX_COLOR_DEFAULT 0u
#define WIRED_FX_COLOR_EVENT   1u

#define WIRED_FX_EVENT_HAS_END_ORIGIN 0x00000001u
#define WIRED_FX_EVENT_HAS_VELOCITY   0x00000002u
#define WIRED_FX_EVENT_UNDERWATER     0x00000004u
#define WIRED_FX_EVENT_FREE_AIR       0x00000008u
#define WIRED_FX_EVENT_HAS_SOURCE_ENTITY 0x00000010u
#define WIRED_FX_EVENT_HAS_SHAKE_OVERRIDE 0x00000020u
// RGB is an optional palette, not a multiplier for unmodified actions.
#define WIRED_FX_EVENT_OPTIONAL_TINT 0x00000040u

#define WIRED_FX_CONDITION_MATERIAL_DEFAULT 0x0000000000000001ull
#define WIRED_FX_CONDITION_MATERIAL_METAL   0x0000000000000002ull
#define WIRED_FX_CONDITION_MATERIAL_FLESH   0x0000000000000004ull
#define WIRED_FX_CONDITION_UNDERWATER       0x0000000000000008ull
#define WIRED_FX_CONDITION_FREE_AIR         0x0000000000000010ull
#define WIRED_FX_CONDITION_MATERIAL_DUST    0x0000000000000020ull
#define WIRED_FX_CONDITION_VARIANT_0        0x0000000000000040ull
#define WIRED_FX_CONDITION_VARIANT_1        0x0000000000000080ull
#define WIRED_FX_CONDITION_VARIANT_2        0x0000000000000100ull
#define WIRED_FX_CONDITION_VARIANT_3        0x0000000000000200ull
#define WIRED_FX_CONDITION_RICOCHET         0x0000000000000400ull
#define WIRED_FX_CONDITION_LOCAL_VIEW       0x0000000000000800ull
#define WIRED_FX_CONDITION_FIRE_ONESHOT      0x0000000000001000ull
#define WIRED_FX_CONDITION_MUZZLE_PRESENT    0x0000000000002000ull
#define WIRED_FX_CONDITION_DRY_SECONDARY     0x0000000000004000ull

/*
One semantic effect occurrence. The event carries only per-occurrence state;
all authored composition and lifecycle policy is referenced by `profile`.
The app may classify a hit surface with materialClass without exposing a
renderer material or native backend handle.
*/
typedef struct {
	uint32_t schemaVersion;
	uint32_t profile;
	uint32_t eventId;
	uint32_t flags;
	uint32_t seed;
	uint32_t materialClass;
	uint64_t conditionMask;
	uint64_t extraConditionMask;
	float startTimeSeconds;
	float origin[3];
	float endOrigin[3];
	float velocity[3];
	float axis[9];
	float color[4];
	float intensity;
	float sizeScale;
	int32_t sourceEntityNum;  // valid when HAS_SOURCE_ENTITY is set
	uint32_t variant;         // authored event selection/debug identity
	float pathSpacing;        // zero uses the action's authored spacing
	float timeSpanSeconds;    // bounded emission interval for spawnRate actions
	/* Optional per-occurrence values for semantic world earthquakes. Ordinary
	 * authored effects keep these zero and use their screenShake action values. */
	float shakeDurationSeconds;
	float shakeFadeInSeconds;
	float shakeFadeOutSeconds;
	float shakeRadius;
} wiredFxEvent_t;

// A missing palette leaves authored RGB alone. Older events retain their
// original multiplicative modulation, including the alpha channel.
static inline void WiredFx_ResolveColor( float out[4], const float base[4],
		const wiredFxAction_t *action, const wiredFxEvent_t *event ) {
	for ( int i = 0; i < 3; ++i ) {
		if ( event->flags & WIRED_FX_EVENT_OPTIONAL_TINT )
			out[i] = action->colorSource == WIRED_FX_COLOR_EVENT
				? base[i] + ( event->color[i] - base[i] ) * action->tintStrength : base[i];
		else
			out[i] = base[i] * event->color[i];
	}
	out[3] = base[3] * event->color[3];
}

/*
Per-frame presentation state produced by typed actions that affect the whole
view rather than submitting scene primitives. It remains a pointer-free part
of refdef_t, so every renderer backend receives the same bounded contract.
Unsupported presentation features fail closed and are reported as unsupported;
neither the client nor a backend may substitute a different visual or input
effect. The client never passes a native object or backend-specific command
through this seam.
*/
#define WIRED_FX_FRAME_SCHEMA_VERSION 1u
#define WIRED_FX_FRAME_HAS_WIND          0x00000001u
#define WIRED_FX_FRAME_HAS_RENDER_PARMS  0x00000002u
#define WIRED_FX_FRAME_HAS_ENVIRONMENT   0x00000004u
#define WIRED_FX_FRAME_HAS_RADIAL_BLUR   0x00000008u

typedef struct {
	uint32_t schemaVersion;
	uint32_t flags;
	uint32_t environment;
	uint32_t renderParmCount;
	float windDirection[3];
	float windStrength;
	float radialBlurScale;
	float reservedFloat[3];
	wiredFxRenderParmValue_t renderParms[WIRED_FX_MAX_FRAME_RENDER_PARMS];
	uint32_t reserved[8];
} wiredFxFrameState_t;
