// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_FRONTEND_SUBMISSION_H
#define WIRED_RENDER_FRONTEND_SUBMISSION_H

#include "q_shared.h"
#include "tr_public.h"
#include "render_submission_material.h"
#include "render_submission_model.h"
#include "render_submission_ui.h"
#include "render_submission_world.h"
#include "render_shadow_depth.h"
#include "render_work_budget.h"
struct wiredDiffuseMap_s;
#include "render_submission_lighting.h"
#include "render_submission_effects.h"
#include "render_fog_light.h"
#include "render_dynamic_light_control.h"
#include "../ral/core/ral_gtao.h"

#ifdef __cplusplus
extern "C" {
#endif

#define RENDER_SUBMISSION_SCHEMA_VERSION 28u

typedef enum {
	RENDER_ASSET_MODEL = 1,
	RENDER_ASSET_SKIN,
	RENDER_ASSET_MATERIAL,
	RENDER_ASSET_MSDF,
	RENDER_ASSET_PRIMITIVE_MATERIAL,
	RENDER_ASSET_LIGHTMAP,
	RENDER_ASSET_LINEAR_DATA
} renderAssetKind_t;

typedef struct {
	uint32_t schemaVersion;
	uint64_t ownerGeneration;
	uint64_t frameGeneration;
	uint64_t assetDigest;
	uint64_t materialDigest;
	uint64_t modelDigest;
	uint64_t worldDigest;
	uint64_t sceneDigest;
	uint64_t uiDigest;
	uint64_t atmosphereDigest;
	uint64_t atmosphereGeneration;
	uint64_t atmosphereProfileDigest;
	uint64_t atmosphereProfileGeneration;
	uint64_t particleClassDigest;
	uint64_t particleClassGeneration;
	uint64_t surfaceClimateDigest;
	uint64_t surfaceClimateGeneration;
	uint64_t atmosphereMediaDigest;
	uint64_t irradianceVolumeDigest;
	uint64_t directionalLightingDigest;
	uint64_t frameDigest;
	uint64_t effectPrimitiveDigest;
	uint32_t worldSurfaceCount;
	uint32_t worldVertexCount;
	uint32_t worldIndexCount;
	uint32_t registeredAssetCount;
	uint32_t registeredMaterialCount;
	uint32_t resolvedMaterialCount;
	uint32_t materialBytes;
	uint32_t stageTextureCount;
	uint32_t stageTextureBytes;
	uint32_t registeredModelCount;
	uint32_t modelBytes;
	uint32_t entityCount;
	uint32_t temporalEntityCount;
	uint32_t localIrradianceEntityCount;
	uint32_t irradianceVolumeCount;
	uint32_t directionalLightingCount;
	uint32_t polygonCount;
	uint32_t lightCount;
	uint32_t effectSpriteCount;
	uint32_t effectEmitterCount;
	uint32_t effectDecalCount;
	uint32_t effectRibbonCount;
	uint32_t effectRibbonPointCount;
	uint32_t effectBeamCount;
	uint32_t effectPrimitiveDroppedCount;
	uint32_t lensSourceCount;
	uint32_t lensSourceDroppedCount;
	uint32_t atmosphereEmitterCount;
	uint32_t atmosphereProfileCount;
	uint32_t particleClassCount;
	uint32_t surfaceClimateTileCount;
	uint32_t atmosphereSurfaceEventCount;
	uint32_t surfaceClimateEvictionCount;
	uint32_t atmosphereMediaVolumeCount;
	uint32_t atmosphereMediaDroppedCount;
	uint32_t uiPrimitiveCount;
	qboolean worldLoaded;
	qboolean sceneRendered;
	qboolean atmosphereActive;
	qboolean ready;
} renderSubmissionReceipt_t;

qboolean wired_light_grid_layout( const mapFile_t *world, float size[3], float origin[3], uint32_t bounds[3] );

typedef struct wiredPageTarget_s {
	const struct renderSubmissionState_s *frontend;
	qhandle_t handle;
	int page;
	unsigned layer;
	// Output remains private until the last strip, including any atlas border.
	unsigned firstRow, rows;
	qboolean publish;
	qboolean reuse;
	size_t immutableBegin, immutableEnd;
	// Output on successful poll only. Never retain this pointer between calls.
	uint64_t *gpuNs;
	qboolean *computeOnly;
} wiredPageTarget_t;

#define WIRED_PAGE_LAYERS 16
// Each flight retains unblended RGB separately from atlas-ready output.
#define WIRED_PAGE_RAW_BYTES (WIRED_PAGE_LAYERS * 132u * 132u * 4u)

// Nonblocking page producer. Input submits a job, NULL input polls it,
// NULL output releases the slot. Return pending (0), ready (1) or failed (-1).
typedef int (*wiredPageCompute_t)( void *owner, void **job, const void *input,
	int bytes, const wiredPageTarget_t *target );

/* Min, max and linear scattering colour + extinction in stops/unit. */
typedef struct { float data[3][4]; } wiredFogBox_t;
typedef struct { wiredFogBox_t boxes[4]; float light[4][4]; } wiredFogView_t;

/* One retained BSP lowering per client app.  The submission state remains a
 * single serialized frame recorder, while map-owned geometry/visibility can
 * stay resident independently for every app slot. */
typedef struct {
	const mapFile_t          *map;
	float                     q1Sun[3];
	struct wiredLightCache_s *lightCache;
	uint32_t fogCount;
	wiredFogBox_t *fogBoxes;
	wiredFogLight_t fogLight;
	/* Monotonic load identity, distinct from content identity. Reloading the
	 * same BSP is still a lifecycle boundary for temporal/GPU products. */
	uint64_t                  lifecycleGeneration;
	renderAtmosphereHeightgrid_t heightgrid;
	byte                     *surfaceVisibility;
	uint32_t                  surfaceVisibilityBytes;
	qboolean                  visibilityValid;
	int                       visibilityCluster;
	byte                      visibilityAreaMask[MAX_MAP_AREA_BYTES];
	renderWorldSnapshot_t     snapshot;
	uint64_t                  digest;
	uint64_t                  contentIdentity;
	uint32_t                  surfaceCount;
	uint32_t                  vertexCount;
	uint32_t                  indexCount;
	/* Map-specific lighting artifacts are owned directly by the slot. */
	renderIrradianceVolumeRecord_t irradianceVolumes[RENDER_SUBMISSION_MAX_IRRADIANCE_VOLUMES];
	renderDirectionalLightingRecord_t directionalLighting;
	uint64_t                  irradianceVolumeDigest;
	uint64_t                  directionalLightingDigest;
	uint32_t                  irradianceVolumeCount;
	uint32_t                  directionalLightingCount;
	qboolean                  loaded;
} renderSubmissionWorldSlot_t;

typedef struct renderSubmissionState_s {
	wiredPointShadows_t pointShadows;
	wiredLightControls_t lightControls;
	/* Application control, sampled once before scene submission. Standalone
	 * RAL clients keep material PBR enabled; engine modules publish r_pbr. */
	qboolean pbrEnabled;
	wired_gtao_t gtao;
	uint64_t				   ownerGeneration;
	uint64_t				   assetDigest;
	uint64_t				   materialDigest;
	uint64_t				   modelDigest;
	uint64_t				   worldDigest;
	uint64_t				   sceneDigest;
	uint64_t				   uiDigest;
	uint64_t				   atmosphereDigest;
	uint64_t				   atmosphereEmitterDigest;
	uint64_t				   atmosphereGeneration;
	uint64_t				   atmosphereProfileDigest;
	uint64_t				   atmosphereProfileGeneration;
	uint64_t				   particleClassDigest;
	uint64_t				   particleClassGeneration;
	uint64_t				   surfaceClimateDigest;
	uint64_t				   surfaceClimateGeneration;
	uint64_t				   atmosphereMediaDigest;
	uint64_t				   irradianceVolumeDigest;
	uint64_t				   directionalLightingDigest;
	uint64_t				   currentFrameGeneration;
	uint64_t				   sealedFrameGeneration;
	uint32_t				   worldSurfaceCount;
	uint32_t				   worldVertexCount;
	uint32_t				   worldIndexCount;
	uint32_t				   registeredAssetCount;
	uint32_t				   registeredMaterialCount;
	uint32_t				   resolvedMaterialCount;
	uint32_t				   materialWorldCount;
	uint32_t				   materialBytes;
	uint32_t				   msdfBytes;
	uint32_t				   materialCount;
	uint32_t				   stageTextureCount;
	uint32_t				   stageTextureBytes;
	uint32_t				   modelCount;
	uint32_t				   modelBytes;
	uint32_t				   entityCount;
	uint32_t				   temporalEntityCount;
	uint32_t				   localIrradianceEntityCount;
	uint32_t				   characterSkinCount;
	uint32_t				   irradianceVolumeCount;
	uint32_t				   directionalLightingCount;
	uint32_t				   polygonCount;
	uint32_t				   lightCount;
	uint32_t                  effectSpriteCount;
	uint32_t                  effectEmitterCount;
	uint32_t                  effectDecalCount;
	uint32_t                  effectRibbonCount;
	uint32_t                  effectRibbonPointCount;
	uint32_t                  effectBeamCount;
	uint32_t                  effectPrimitiveDroppedCount;
	uint32_t                  lensSourceCount;
	uint32_t                  lensSourceDroppedCount;
	uint32_t				   emissiveProxyFrameLightCount;
	uint32_t				   atmosphereEmitterCount;
	uint32_t				   atmosphereProfileCount;
	uint32_t				   particleClassCount;
	uint32_t				   surfaceClimateTileCount;
	uint32_t				   atmosphereSurfaceEventCount;
	uint32_t				   surfaceClimateEvictionCount;
	uint32_t				   atmosphereMediaVolumeCount;
	uint32_t				   atmosphereMediaDroppedCount;
	uint32_t				   uiPrimitiveCount;
	uint32_t				   nextHandle;
	uint64_t				   nextMaterialGeneration;
	uint64_t				   nextModelGeneration;
	float					   color[4];
	refUiTransform_t		   uiTransform;
	qboolean				   uiTransformActive;
	float                      uiClip[4];
	qboolean                   uiClipActive;
	renderMaterialRecord_t	   materials[RENDER_SUBMISSION_MAX_MATERIALS];
	renderTextureRecord_t	   stageTextures[RENDER_SUBMISSION_MAX_STAGE_TEXTURES];
	renderModelRecord_t		   models[RENDER_SUBMISSION_MAX_MODELS];
	renderEntityCommand_t	   entities[RENDER_SUBMISSION_MAX_ENTITIES];
	renderCharacterSkinSnapshot_t characterSkins[RENDER_SUBMISSION_MAX_CHARACTER_SKINS];
	/* These pointers address either the active world's slot-owned records or
	 * the fallback records while no world is selected.  Ownership is never
	 * duplicated between the active view and a slot. */
	renderIrradianceVolumeRecord_t fallbackIrradianceVolumes[RENDER_SUBMISSION_MAX_IRRADIANCE_VOLUMES];
	renderDirectionalLightingRecord_t fallbackDirectionalLighting;
	renderIrradianceVolumeRecord_t *irradianceVolumes;
	renderDirectionalLightingRecord_t *directionalLighting;
	ralEmissiveRouteReceipt_t emissiveRoutes[RENDER_SUBMISSION_MAX_EMISSIVE_ROUTES];
	ralLightDescription_t emissiveProxyLights[RENDER_SUBMISSION_MAX_EMISSIVE_PROXY_LIGHTS];
	renderEmissiveRoutingReceipt_t emissiveRouting;
	/* Process-owned bounded storage. Keeping the HiDPI console budget inline
	 * made every stack-local submission state pay hundreds of KiB and overflowed
	 * the conformance test stack. Init/Reset own this allocation explicitly. */
	renderUiPrimitive_t		  *uiPrimitives;
	renderPolyCommand_t		  *polyCommands;
	polyVert_t				  *polyVertices;
	renderLightCommand_t	  *lights;
	spriteDesc_t              *effectSprites;
	emitterDesc_t             *effectEmitters;
	decalDesc_t               *effectDecals;
	renderEffectRibbonCommand_t *effectRibbons;
	ribbonPoint_t             *effectRibbonPoints;
	beamDesc_t                *effectBeams;
	lensSourceDesc_t           lensSources[RENDER_SUBMISSION_MAX_LENS_SOURCES];
	uint64_t                   effectPrimitiveDigest;
	uint64_t                   lensSourceDigest;
	wiredPageCompute_t computePage;
	// Backends with placeholder pixels provide the original diffuse data.
	qboolean (*lightModelSnapshot)( qhandle_t handle, renderModelSnapshot_t *model );
	void (*lightModelBounds)( qhandle_t handle, vec3_t mins, vec3_t maxs );
	cvar_t *lightCacheOcclusion, *lightCacheModelBounce, *lightCacheModelSamples, *lightCacheModelPixelGI;
	qboolean (*lightDiffuse)( const char *name, float mean[3], struct wiredDiffuseMap_s *map );
	qboolean retainPageLayers;
	void *pageOwner;
	void (QDECL *pageLog)( log_severity_t, const char *, ... );
	cvar_t *lightCacheMix, *lightCacheBudget, *lightCacheTemporal, *lightCacheBounces, *lightCacheGather, *lightCacheEmissive, *pageProfile;
	qboolean (*uploadLightPage)( int page, const byte *rgb );
	uint32_t lightPagesThisFrame;
	uint64_t deferredWorkNs;
	uint64_t lightPagesPublished;
	renderSubmissionWorldSlot_t worlds[MAX_RENDER_WORLDS];
	uint64_t                   nextWorldLifecycleGeneration;
	int32_t                    activeWorldIndex;
	/* Serialized active-slot aliases retained for existing frontend consumers.
	 * SelectWorld changes only these aliases; ownership remains in worlds[]. */
	const mapFile_t		  *worldMap;
	byte				  *worldSurfaceVisibility;
	uint32_t			   worldSurfaceVisibilityBytes;
	atmosphereFrameState_t	   atmosphere;
	atmosphereEmitter_t		   atmosphereEmitters[RENDER_SUBMISSION_MAX_ATMOSPHERE_EMITTERS];
	atmosphereEffectProfile_t  atmosphereProfiles[ATMOSPHERE_EFFECT_MAX_PROFILES];
	particleClass_t			   particleClasses[MAX_PARTICLE_CLASSES];
	atmosphereMediaVolume_t	   atmosphereMediaVolumes[RENDER_SUBMISSION_MAX_ATMOSPHERE_MEDIA_VOLUMES];
	qboolean				   atmosphereProfileRegistered[ATMOSPHERE_EFFECT_MAX_PROFILES];
	qboolean				   particleClassRegistered[MAX_PARTICLE_CLASSES];
	renderSurfaceClimateTile_t surfaceClimateTiles[RENDER_SUBMISSION_MAX_SURFACE_CLIMATE_TILES];
	uint32_t				   atmosphereSurfaceEventIds[RENDER_SUBMISSION_MAX_ATMOSPHERE_SURFACE_EVENTS];
	uint32_t				   polyCommandCount;
	uint32_t				   polyCommandCapacity;
	uint32_t				   polyVertexCount;
	uint32_t				   polyVertexCapacity;
	uint32_t				   lightCapacity;
	wiredFlashBloom_t flashBloom;
	const cvar_t *waveTimeOverride;
	renderWorldSnapshot_t	   worldSnapshot;
	qboolean				   worldLoaded;
	qboolean				   sceneRendered;
	qboolean				   atmosphereReady;
	qboolean				   initialized;
	qboolean				   frameOpen;
	/* Every frame RenderSubmission_BeginFrame opened (render_temporal_view.h: the temporal frame number), and whether a scene of
	 * the current frame was a camera cut (RenderSubmission_ViewCameraCut). */
	uint64_t				   frameSerial;
	qboolean				   frameCameraCut;
	qboolean				   emissiveAuthorityDirty;
	// EndFrame seals the retained native-free payload for backend consumption.
	// It remains readable until the next BeginFrame or CancelFrame.
	qboolean frameSealed;
	/* Installed by clients supporting embedded BSP textures. */
	qboolean separateBrushLightmaps;
	void (*prepareBrush)( struct renderSubmissionState_s *, const mapFile_t *, int,
		renderWorldVertex_t *, renderModelBatch_t * );
} renderSubmissionState_t;

qhandle_t wired_register_brush_geometry( renderSubmissionState_t *state, const char *name,
	const mapFile_t *prop, uint32_t firstSurface, uint32_t surfaceCount );

static inline int wired_profile_shadow( const renderSubmissionState_t *state )
{
	return state && state->pageProfile && state->pageProfile->integer && !(state->frameSerial % 32);
}

static inline void wired_gpu_pass( const renderSubmissionState_t *state, const char *pass,
		const char *work, const char *scope, uint64_t ns )
{
	if ( state && state->pageLog && state->pageProfile && state->pageProfile->integer )
		state->pageLog( state->pointShadows.profile && state->pointShadows.profile->integer ? SEV_WARN : SEV_INFO,
			"gpu-pass v1: pass=%s work=%s scope=%s valid=%d ns=%llu\n",
			pass, work, scope, ns != 0, (unsigned long long)ns );
}

static inline unsigned wired_sky_schedule( const renderSubmissionState_t *state,
		wiredSkyWork_t *sky, unsigned limit, uint64_t physicalFrame, uint64_t physicalNs,
		uint64_t radianceFrame, uint64_t radianceNs )
{
	if ( physicalNs && physicalFrame && physicalFrame != sky->physicalGeneration ) {
		sky->physicalGeneration = physicalFrame;
		wired_gpu_pass( state, "sky", "physical", "batch", physicalNs );
	}
	if ( radianceNs && radianceFrame && radianceFrame != sky->radianceGeneration ) {
		sky->radianceGeneration = radianceFrame;
		wired_work_observe( &sky->radiance, radianceNs );
		wired_gpu_pass( state, "sky", "radiance", "batch", radianceNs );
	}
	return wired_sky_allowance( sky, limit, state ? state->deferredWorkNs : 0,
		state ? state->lightPagesThisFrame : 0 );
}

void wired_light_cache_configure( renderSubmissionState_t *state,
	cvar_t *(*get)( const char *, const char *, int ),
	qboolean (*upload)( int, const byte * ) );
void wired_light_cache_destroy( renderSubmissionWorldSlot_t *slot );
qboolean wired_light_editor_access( wiredLightSnapshot_t *out, int argc, const char *const *argv );
void wired_light_editor_attach( renderSubmissionState_t *state, const refimport_t *imports );
void wired_light_editor_detach( renderSubmissionState_t *state );
qboolean wired_light_snapshot( renderSubmissionWorldSlot_t *slot, const char *text, int length );
qboolean wired_light_edit( renderSubmissionState_t *state, int world, int argc, const char *const *argv );
void wired_light_cache_shutdown( renderSubmissionState_t *state );
void wired_light_cache_prepare( renderSubmissionState_t *state, int worldIndex );
qboolean wired_light_cache_set_power( renderSubmissionState_t *state, int worldIndex,
	unsigned lightIndex, float power );
int wired_light_model_patches( const renderSubmissionWorldSlot_t *slot, int depth );
int wired_light_model_samples( const renderSubmissionWorldSlot_t *slot, unsigned entityIndex );
void wired_light_cache_update( renderSubmissionState_t *state, const refdef_t *view );
qboolean wired_publish_light_page( renderSubmissionState_t *state, int page, const byte *rgb );

qboolean  RenderSubmission_Init( renderSubmissionState_t *state, uint64_t ownerGeneration );
void	  RenderSubmission_Reset( renderSubmissionState_t *state );
/* Registration boundary only: caller must retire native borrowers first.
 * Requires no open frame or resident world; keeps handles/generations monotonic
 * and reusable frame storage intact. Never call during loading-UI teardown. */
qboolean RenderSubmission_ResetRegistrationAssets( renderSubmissionState_t *state );
qboolean  RenderSubmission_ReadableFrameGeneration(
	const renderSubmissionState_t *state, uint64_t *outFrameGeneration );
qhandle_t RenderSubmission_RegisterAsset( renderSubmissionState_t *state, renderAssetKind_t kind, const char *name );
qhandle_t RenderSubmission_RegisterMaterialImage( renderSubmissionState_t *state, renderAssetKind_t kind,
											  const char *name, qboolean clampToEdge, const byte *rgba8,
											  uint32_t width, uint32_t height );
qhandle_t RenderSubmission_RegisterStageTexture( renderSubmissionState_t *state,
	renderAssetKind_t kind, const char *name, qboolean clampToEdge,
	const byte *rgba8, uint32_t width, uint32_t height );
qboolean  RenderSubmission_SetTextureCacheKey( renderSubmissionState_t *state,
	qhandle_t handle, const ralTextureCacheKey_t *textureCacheKey );
qboolean  RenderSubmission_SetMaterialTextureCacheKey(
	renderSubmissionState_t *state, qhandle_t handle,
	const ralTextureCacheKey_t *textureCacheKey );
qboolean  RenderSubmission_PublishMaterialFactors(
	renderSubmissionState_t *state, uint64_t runtimeGeneration,
	const renderMaterialFactorPublicationEntry_t *entries,
	uint32_t entryCount );
qboolean  RenderSubmission_SetMaterialRasterPolicy( renderSubmissionState_t *state, qhandle_t handle,
										renderAlphaMode_t alphaMode, float alphaCutoff,
										qboolean depthWrite );
qboolean  RenderSubmission_SetMaterialSort( renderSubmissionState_t *state,
	qhandle_t handle, float sort );
qboolean  RenderSubmission_SetMaterialCullMode( renderSubmissionState_t *state,
	qhandle_t handle, renderCullMode_t cullMode );
qboolean  RenderSubmission_SetMaterialSky( renderSubmissionState_t *state,
	qhandle_t handle, qboolean sky );
qboolean  RenderSubmission_SetMaterialAuthoredSkySource(
	renderSubmissionState_t *state, qhandle_t handle,
	const ralMaterialSourceSky_t *source );
qboolean  RenderSubmission_SetMaterialAuthoredSkyAverage(
	renderSubmissionState_t *state, qhandle_t handle,
	const float average[3] );
qboolean  RenderSubmission_SetMaterialAuthoredSkyTextures(
	renderSubmissionState_t *state, qhandle_t handle,
	const qhandle_t outerTextures[RAL_MATERIAL_SKY_FACE_COUNT],
	const qhandle_t innerTextures[RAL_MATERIAL_SKY_FACE_COUNT] );
qboolean  RenderSubmission_SetMaterialSkyBox( renderSubmissionState_t *state,
	qhandle_t handle, qboolean skyBox );
qboolean  RenderSubmission_SetMaterialSkyCloudHeight( renderSubmissionState_t *state,
	qhandle_t handle, float cloudHeight );
qboolean  RenderSubmission_SetMaterialNoDraw( renderSubmissionState_t *state,
	qhandle_t handle, qboolean noDraw );
qboolean  RenderSubmission_SetMaterialSkyProjection( renderSubmissionState_t *state,
	qhandle_t handle, const float scale[2], const float scroll[2] );
qboolean  RenderSubmission_SetMaterialSkySecondary( renderSubmissionState_t *state,
	qhandle_t handle, qhandle_t secondaryMaterial, renderAlphaMode_t alphaMode,
	const float scale[2], const float scroll[2] );
qboolean  RenderSubmission_SetMaterialStages( renderSubmissionState_t *state,
	qhandle_t handle, const renderMaterialStageSnapshot_t *stages,
	uint32_t stageCount );
/* Bounded dependency query on a validated immutable stage snapshot. */
qboolean RenderSubmission_MaterialStagesUseTime( const renderMaterialSnapshot_t *material );
qboolean  RenderSubmission_SetMaterialLighting( renderSubmissionState_t *state, qhandle_t handle,
											 const renderMaterialLighting_t *lighting );
qboolean  RenderSubmission_RecordAsset( renderSubmissionState_t *state, renderAssetKind_t kind, const char *name,
										qhandle_t handle );
qboolean  RenderSubmission_LoadWorld( renderSubmissionState_t *state, const mapFile_t *bsp, int worldIndex );
qboolean  RenderSubmission_SelectWorld( renderSubmissionState_t *state, int worldIndex );
qboolean  RenderSubmission_UnloadWorld( renderSubmissionState_t *state, int worldIndex );
qboolean  RenderSubmission_WorldResident( const renderSubmissionState_t *state, int worldIndex );
qhandle_t wired_frame_image( renderSubmissionState_t *state, int slot, int width, int height, const byte *rgba );
void wired_material_world_budget( renderSubmissionState_t *state, int incoming );
int       RenderSubmission_ResidentWorldCount( const renderSubmissionState_t *state );
/* Select the first drawable sky material referenced by the active world.
 * The result is a value snapshot plus its semantic name; no backend handle or
 * catalog pointer crosses this frontend boundary. */
qboolean  RenderSubmission_ActiveSkyMaterial( const renderSubmissionState_t *state,
	renderMaterialSnapshot_t *outMaterial, char outSemanticName[MAX_QPATH] );
void wired_shadow_register( renderSubmissionState_t *state, const refimport_t *imports, uint64_t storageBytes );
qboolean  RenderSubmission_BeginFrame( renderSubmissionState_t *state, uint64_t frameGeneration );
/* The temporal frame number (render_temporal_view.h): the frame being submitted, counting every frame. Whether one of its scenes cut
 * the camera is RenderSubmission_ViewCameraCut. */
uint64_t  RenderSubmission_FrameSerial( const renderSubmissionState_t *state );
void	  RenderSubmission_CancelFrame( renderSubmissionState_t *state );
qboolean  RenderSubmission_ClearScene( renderSubmissionState_t *state );
qboolean  RenderSubmission_AddEntity( renderSubmissionState_t *state, const refEntity_t *entity,
									  const refEntityMotion_t *motion );
qboolean  RenderSubmission_AddEntitySkinned( renderSubmissionState_t *state,
	const refEntity_t *entity, const refEntityMotion_t *motion,
	const cmSkin_t *characterSkin );
qboolean  RenderSubmission_AddPoly( renderSubmissionState_t *state, qhandle_t material, int verticesPerPoly,
									const polyVert_t *vertices, int polygonCount );
#define WIRED_SURFACE_LIGHT_LIMIT 4u
typedef struct {
	float position[4], radiance[4], endpoint[4];
} wiredSurfaceLight_t;
typedef struct {
	wiredSurfaceLight_t lights[WIRED_SURFACE_LIGHT_LIMIT];
} wiredSurfaceLights_t;
// Stable descending contribution, valid until the scene changes.
typedef struct {
	const renderLightCommand_t *lights[WIRED_SURFACE_LIGHT_LIMIT];
} wiredSurfaceSelection_t;
void wired_pack_light( const renderLightCommand_t *light, wiredSurfaceLight_t *record );
void wired_pack_selection( const wiredSurfaceSelection_t *selection, uint32_t count,
		wiredSurfaceLights_t *packed );
uint32_t wired_select_surface_lights( const renderLightCommand_t *lights, uint32_t lightCount,
		const float boundsCenter[3], float boundsRadius, wiredSurfaceSelection_t *selection );
uint32_t wired_surface_lights( const renderSubmissionState_t *frontend,
		const float boundsCenter[3], float boundsRadius, wiredSurfaceSelection_t *selection );
uint32_t wired_model_lights( const renderSubmissionState_t *frontend,
		const renderWorldVertex_t *vertices, const uint32_t *indices, uint32_t count,
		wiredSurfaceSelection_t *lights );
qboolean  RenderSubmission_AddHybridLight( renderSubmissionState_t *state, const wiredHybridLight_t *light );
qboolean  RenderSubmission_AddLight( renderSubmissionState_t *state, const vec3_t origin, const vec3_t end,
									 float intensity, float red, float green, float blue );
qboolean  RenderSubmission_RenderScene( renderSubmissionState_t *state, const refdef_t *view, int worldIndex );
qboolean  RenderSubmission_SetColor( renderSubmissionState_t *state, const float *rgba );
/* Command-stream renderers mirror the same clipped picture as the RAL submission. */
typedef void (*wired_ui_pic_sink_t)( float, float, float, float, float, float, float, float, qhandle_t );
qboolean wired_submit_ui_pic( renderSubmissionState_t *state, float x, float y, float width, float height,
	float s1, float t1, float s2, float t2, qhandle_t material, wired_ui_pic_sink_t sink );
void      wired_set_ui_clip( renderSubmissionState_t *state, const float *region );
qboolean  RenderSubmission_SetUiTransform( renderSubmissionState_t *state,
	const refUiTransform_t *transform );
qboolean  RenderSubmission_AddUiQuad( renderSubmissionState_t *state, float x, float y, float width, float height,
									  float s1, float t1, float s2, float t2, float rotation, qhandle_t material );
qboolean  RenderSubmission_AddUiLine( renderSubmissionState_t *state, float x1, float y1, float x2, float y2,
									  float width, qhandle_t material );
uint64_t  RenderSubmission_FrameDigest( const renderSubmissionState_t *state );
qboolean  RenderSubmission_EndFrame( renderSubmissionState_t *state, uint64_t frameGeneration,
									 renderSubmissionReceipt_t *outReceipt );
qboolean  RenderSubmission_ReceiptExact( const renderSubmissionReceipt_t *a, const renderSubmissionReceipt_t *b );

#ifdef __cplusplus
}
#endif

#endif
