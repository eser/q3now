// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../../core/ral_optics.h"
#include "../../core/ral_ui_policy.h"
#include "ral_opengl_module.h"
#include "render_pbr_control.h"
#include "render_texture_sampling.h"
#include "render_dynamic_light_control.h"
#include "ral_opengl_lighting.h"
#include "maps/map_format_registry.h"
#include "render_image_decode.h"
#include "render_iqm_atlas.h"
#include "render_q1_miptex.h"
#include "render_q1_brush.h"
#include "render_sky_atlas.h"
#include "render_lighting_project_cook.h"
#include "render_material_project_cook.h"
#include "render_world_material_usage.h"
#include "render_material_runtime_owner.h"
#include "render_lighting_sidecar.h"
#include "render_submission_lighting.h"
#include "render_material_script.h"
#include "render_local_fog.h"
#include "tr_public.h"
#include "tr_screenshot.h"

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#endif
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
	ralOpenGlLighting_t *resource;
	ralOpenGlLightingReceipt_t receipt;
} wiredOpenGlWorldLighting_t;

typedef struct {
	refimport_t					  imports;
	refexport_t					  exports;
	ralOpenGlCore_t				 *core;
	ralOpenGlCoreReceipt_t		  coreReceipt;
	ralOpenGlProduct_t			 *product;
	renderSubmissionState_t		  frontend;
	renderMaterialScriptCatalog_t materialScripts;
	renderMaterialRuntimeOwner_t  materialRuntimeOwner;
	uint64_t                      publishedMaterialGeneration;
	renderLightingSidecarReceipt_t lightingSidecar;
	renderIrradianceSidecarReceipt_t irradianceSidecar;
	wiredOpenGlWorldLighting_t      worldLighting[MAX_RENDER_WORLDS];
	ralOpenGlModuleFrameReceipt_t published;
	glconfig_t					  config;
	const mapFile_t				 *loadedWorld;
	const mapFile_t				 *loadedWorlds[MAX_RENDER_WORLDS];
	int                               activeWorldIndex;
	uint64_t					  moduleGeneration;
	uint64_t					  nextGeneration;
	uint64_t					  currentFrameGeneration;
	uint64_t					  presentedFrames;
	uint64_t					  lastLoggedWorldDigest;
	qboolean					  loggedCompleteContentReceipt;
	qhandle_t					  defaultMaterial;
	qboolean					  loaded;
	qboolean					  registered;
	qboolean                       resetRegistrationAssets;
	qboolean					  frameOpen;
	qboolean					  glInitialized;
	qboolean					  screenshotCommandsRegistered;
	qboolean					  screenshotPending;
	qboolean					  screenshotSilent;
	qboolean					  loggedInvalidEntityOrigin;
	char						  screenshotName[MAX_OSPATH];
	int							  logChannel;
	int							  receiptLogChannel;
	cvar_t						 *brightness;
	cvar_t *pbr;
	cvar_t pbrDefault;
	cvar_t *dynamicLight;
	cvar_t dynamicLightDefault;
	cvar_t						  brightnessFallback;
	cvar_t *aerialHaze;
	cvar_t aerialHazeFallback;
	cvar_t *shaderTimeOverride;
#ifdef _WIN32
	cvar_t *asyncPresent;
#endif
	cvar_t *gpuSpeeds, *ambientScale, *directedScale;
	int timingChannel;
	cvar_t *lightmapBoost;
	cvar_t lightmapBoostFallback;
	cvar_t *skyPhysicalBlend;
	cvar_t skyPhysicalBlendFallback;
	cvar_t *lens;
	cvar_t lensFallback;
	cvar_t *exposureControls[WIRED_OPTICAL_CONTROL_COUNT];
	cvar_t exposureDefaults[WIRED_OPTICAL_CONTROL_COUNT];
} wiredOpenGlModuleState_t;

static wiredOpenGlModuleState_t s_module;
static uint64_t					s_moduleCounter;
refimport_t						ri;

static uint64_t NextGeneration( void )
{
	if ( s_module.nextGeneration >= UINT64_MAX - 1u )
		return 0u;
	return ++s_module.nextGeneration;
}

static qboolean ReceiptValid( const ralOpenGlModuleFrameReceipt_t *receipt )
{
	return receipt && receipt->schemaVersion == RAL_OPENGL_MODULE_SCHEMA_VERSION &&
		   receipt->backendType == RAL_BACKEND_OPENGL && receipt->moduleGeneration && receipt->frameGeneration &&
		   RalOpenGl_CoreReceiptExact( &receipt->core, &receipt->core ) &&
		   RenderSubmission_ReceiptExact( &receipt->frontend, &receipt->frontend ) &&
		   RalOpenGl_ProductFrameReceiptExact( &receipt->product, &receipt->product ) &&
		   Ral_AtmospherePlanReceiptExact( &receipt->atmosphere, &receipt->atmosphere ) &&
		   receipt->frontend.ownerGeneration == receipt->moduleGeneration &&
		   receipt->frontend.frameGeneration == receipt->frameGeneration &&
		   receipt->product.productGeneration == receipt->moduleGeneration &&
		   receipt->product.frameGeneration == receipt->frameGeneration &&
		   receipt->atmosphere.frameGeneration == receipt->frameGeneration &&
		   !memcmp( &receipt->atmosphere, &receipt->product.atmosphere, sizeof( receipt->atmosphere ) ) &&
		   receipt->product.plan.frontendFrameDigest == receipt->frontend.frameDigest &&
		   receipt->product.lensSourceCount == receipt->frontend.lensSourceCount &&
		   receipt->frontend.lensSourceDroppedCount == 0u &&
		   receipt->product.unresolvedCount == 0u && receipt->product.fallbackCount == 0u &&
		   receipt->product.fatalCount == 0u && receipt->ready == qtrue;
}

Q_EXPORT qboolean RalOpenGl_ModuleFrameReceiptExact( const ralOpenGlModuleFrameReceipt_t *a,
													 const ralOpenGlModuleFrameReceipt_t *b )
{
	return ReceiptValid( a ) && ReceiptValid( b ) && !memcmp( a, b, sizeof( *a ) );
}

Q_EXPORT qboolean WiredOpenGl_GetFrameReceipt( ralOpenGlModuleFrameReceipt_t *outReceipt )
{
	if ( !outReceipt || !ReceiptValid( &s_module.published ) )
		return qfalse;
	*outReceipt = s_module.published;
	return qtrue;
}

static void LogFailure( const char *reason )
{
	if ( !s_module.exports.initFailed && s_module.imports.LogCh && s_module.logChannel >= 0 )
		s_module.imports.LogCh( s_module.logChannel, SEV_WARN, "Wired native OpenGL RAL: lifecycle failure (%s)\n",
								reason );
	s_module.exports.initFailed = qtrue;
}

qboolean RB_ScheduleScreenshot( int typeMask, const char *fileName, qboolean silent )
{
	if ( typeMask != SCREENSHOT_PNG || !fileName || !fileName[0] || s_module.screenshotPending || !s_module.product ||
		 strlen( fileName ) >= sizeof( s_module.screenshotName ) )
		return qfalse;
	(void)snprintf( s_module.screenshotName, sizeof( s_module.screenshotName ), "%s", fileName );
	s_module.screenshotSilent  = silent;
	s_module.screenshotPending = qtrue;
	return qtrue;
}

void R_LevelShot( void )
{
	if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
		s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
								"Wired native OpenGL RAL: levelshot capture is not supported\n" );
}

static qboolean CompleteScreenshot( void )
{
	byte	*pixels;
	uint64_t bytes;
	if ( !s_module.screenshotPending )
		return qtrue;
	bytes = (uint64_t)s_module.config.vidWidth * (uint64_t)s_module.config.vidHeight * 3u;
	if ( s_module.config.vidWidth <= 0 || s_module.config.vidHeight <= 0 || bytes > UINT32_MAX )
		return qfalse;
	pixels = (byte *)malloc( (size_t)bytes );
	if ( !pixels )
		return qfalse;
	if ( !RalOpenGl_ProductReadbackRgb( s_module.product, pixels, (uint32_t)bytes ) ||
		 !R_SaveScreenshotPNG( s_module.screenshotName, pixels,
			s_module.config.vidWidth, s_module.config.vidHeight, "opengl" ) ) {
		free( pixels );
		return qfalse;
	}
	free( pixels );
	if ( !s_module.screenshotSilent )
		R_ScreenshotPrintSaved( s_module.screenshotName );
	s_module.screenshotPending = qfalse;
	s_module.screenshotName[0] = '\0';
	return qtrue;
}

static ralOpenGlProc_t ResolveGl( const char *name, void *userData )
{
	wiredOpenGlModuleState_t *module = (wiredOpenGlModuleState_t *)userData;
	ralOpenGlProc_t			  proc;
	if ( !module || !module->imports.GL_GetProcAddress )
		return NULL;
	proc = (ralOpenGlProc_t)module->imports.GL_GetProcAddress( name );
	if ( !proc && module->imports.LogCh && module->logChannel >= 0 )
		module->imports.LogCh( module->logChannel, SEV_WARN,
							   "Wired native OpenGL RAL: required entry point unavailable (%s)\n",
							   name ? name : "<null>" );
	return proc;
}

static qboolean PublishDecodedMaterialIdentity( qhandle_t handle,
		renderAssetKind_t kind, const char *resolved, const byte *pixels,
		uint32_t width, uint32_t height, qboolean noMipMaps ) {
	char canonical[MAX_QPATH];
	uint64_t sourceId = 0u, byteSize = 0u;
	unsigned filesystemGeneration = 0u;
	ralTextureCacheKey_t key;
	renderTextureSnapshot_t snapshot;
	if ( handle <= 0 || !resolved || !resolved[0] || !pixels || !width || !height
			|| !RenderSubmission_TextureSnapshot( &s_module.frontend, handle,
				&snapshot ) || snapshot.ready != qtrue
			|| !snapshot.rgba8 || !snapshot.width || !snapshot.height
			|| !s_module.imports.FS_ResolveResource
			|| !s_module.imports.FS_ResolveResource( resolved, canonical,
				sizeof( canonical ), &sourceId, &byteSize,
				&filesystemGeneration ) || !sourceId || !byteSize
			|| !filesystemGeneration ) return qfalse;
	/* One interned material name owns one immutable decoded snapshot. Preserve
	 * its first provenance when an extension alias resolves another image later. */
	if ( snapshot.textureCacheKeyReady )
		return Ral_TextureCacheKeyValid( &snapshot.textureCacheKey )
			&& snapshot.textureCacheKey.asset.width == snapshot.width
			&& snapshot.textureCacheKey.asset.height == snapshot.height;
	if ( !Ral_MaterialRuntimeTextureKeyBuild( sourceId,
			filesystemGeneration, snapshot.rgba8, snapshot.width, snapshot.height,
			kind == RENDER_ASSET_MSDF ? qfalse : qtrue,
			wired_ui_base_level_only( kind == RENDER_ASSET_MSDF, noMipMaps ),
			RAL_TEXTURE_RESIDENCY_STREAMED, &key ) ) return qfalse;
	return RenderSubmission_SetTextureCacheKey( &s_module.frontend,
		handle, &key );
}

static qhandle_t RegisterScriptedTextureResource( renderAssetKind_t kind,
		const renderMaterialScriptEntry_t *scripted, const char *imageName,
		qboolean clampToEdge ) {
	byte *pixels = NULL;
	uint32_t width = 0u, height = 0u;
	char resolved[MAX_QPATH];
	qhandle_t handle;
	if ( !scripted || !imageName || !imageName[0] || imageName[0] == '*'
			|| !RenderImage_DecodeRgba8( imageName, &pixels, &width, &height,
				resolved ) ) return 0;
	handle = RenderSubmission_RegisterStageTexture( &s_module.frontend, kind,
		imageName, clampToEdge, pixels, width, height );
	if ( handle && !PublishDecodedMaterialIdentity( handle, kind, resolved,
			pixels, width, height, scripted->noMipMaps ) ) handle = 0;
	ri.Free( pixels );
	return handle;
}

static qboolean RegisterSkyProgramResources( renderAssetKind_t kind,
		const renderMaterialScriptEntry_t *scripted,
		qhandle_t outerTextures[RAL_MATERIAL_SKY_FACE_COUNT],
		qhandle_t innerTextures[RAL_MATERIAL_SKY_FACE_COUNT] ) {
	static const char *suffixes[RAL_MATERIAL_SKY_FACE_COUNT] = {
		"rt", "bk", "lf", "ft", "up", "dn"
	};
	const char *prefixes[2];
	qhandle_t *textureSets[2] = { outerTextures, innerTextures };
	if ( !scripted || !scripted->sky || !outerTextures || !innerTextures )
		return qfalse;
	memset( outerTextures, 0,
		RAL_MATERIAL_SKY_FACE_COUNT * sizeof( outerTextures[0] ) );
	memset( innerTextures, 0,
		RAL_MATERIAL_SKY_FACE_COUNT * sizeof( innerTextures[0] ) );
	prefixes[0] = scripted->skyBoxPrefix;
	prefixes[1] = scripted->skyInnerBoxPrefix;
	for ( uint32_t box = 0u; box < 2u; ++box ) {
		if ( !prefixes[box][0] ) continue;
		for ( uint32_t face = 0u; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face ) {
			char path[MAX_QPATH];
			const int length = snprintf( path, sizeof( path ), "%s_%s",
				prefixes[box], suffixes[face] );
			if ( length <= 0 || length >= (int)sizeof( path ) ) return qfalse;
			textureSets[box][face] = RegisterScriptedTextureResource( kind, scripted,
				path, qtrue );
			if ( textureSets[box][face] <= 0 ) return qfalse;
		}
	}
	for ( uint32_t stageIndex = 0u; stageIndex < scripted->stageCount;
			++stageIndex ) {
		const renderMaterialScriptStage_t *stage = &scripted->stages[stageIndex];
		if ( stage->imageSource != RENDER_MATERIAL_STAGE_IMAGE ) continue;
		if ( stage->imageName[0]
				&& !RegisterScriptedTextureResource( kind, scripted, stage->imageName,
					stage->clampToEdge ) ) return qfalse;
		for ( uint32_t frame = 0u; frame < stage->animationFrameCount; ++frame ) {
			const char *frameName = scripted->animationFrameNames[
				stage->animationFrameOffset + frame];
			if ( !RegisterScriptedTextureResource( kind, scripted, frameName,
					stage->clampToEdge ) ) return qfalse;
		}
	}
	return qtrue;
}

typedef struct {
	renderAssetKind_t kind;
	const renderMaterialScriptEntry_t *scripted;
	qhandle_t owner;
} scriptedStageContext_t;

static qhandle_t ResolveScriptedStage( void *context,
		const renderMaterialScriptStage_t *stage, const char *imageName ) {
	const scriptedStageContext_t *source = (const scriptedStageContext_t *)context;
	/* Reuse the already decoded primary only for the same sampler usage. */
	if ( !source->scripted->skyBoxPrefix[0]
			&& stage->clampToEdge == source->scripted->clampToEdge
			&& !strcasecmp( imageName, source->scripted->imageName ) )
		return source->owner;
	const qhandle_t handle = RegisterScriptedTextureResource( source->kind,
		source->scripted, imageName, stage->clampToEdge );
	if ( !handle && ri.Log ) ri.Log( SEV_WARN,
		"material '%s': unresolved stage image '%s'\n",
		source->scripted->name, imageName );
	return handle;
}

static qboolean ApplyScriptedMaterial( renderAssetKind_t kind,
		const renderMaterialScriptEntry_t *scripted, qhandle_t handle ) {
	renderMaterialStageSnapshot_t stages[RENDER_MATERIAL_MAX_STAGES];
	qhandle_t skyOuterTextures[RAL_MATERIAL_SKY_FACE_COUNT] = { 0 };
	qhandle_t skyInnerTextures[RAL_MATERIAL_SKY_FACE_COUNT] = { 0 };
	if ( !scripted || !scripted->name[0] ) return handle > 0;
	renderAlphaMode_t alpha;
	float cutoff;
	qboolean writeDepth;
	wired_script_raster_policy( scripted, &alpha, &cutoff, &writeDepth );
	if ( !handle
			|| !RenderSubmission_SetMaterialRasterPolicy( &s_module.frontend,
				handle, alpha, cutoff, writeDepth )
			|| !RenderSubmission_SetMaterialSort( &s_module.frontend, handle,
				scripted->sort )
			|| !RenderSubmission_SetMaterialCullMode( &s_module.frontend, handle,
				scripted->cullMode )
			|| !RenderSubmission_SetMaterialSky( &s_module.frontend, handle,
				scripted->sky )
			|| !RenderSubmission_SetMaterialSkyBox( &s_module.frontend, handle,
				scripted->skyBoxPrefix[0] ? qtrue : qfalse )
			|| !RenderSubmission_SetMaterialSkyCloudHeight( &s_module.frontend,
				handle, scripted->skyCloudHeight )
			|| !RenderSubmission_SetMaterialNoDraw( &s_module.frontend, handle,
				scripted->noDraw ) ) return qfalse;
	if ( ( scripted->sky || scripted->hasTcTransform )
			&& !RenderSubmission_SetMaterialSkyProjection( &s_module.frontend,
				handle, scripted->skyScale, scripted->skyScroll ) ) return qfalse;
	if ( scripted->stageCount ) {
		scriptedStageContext_t context = { kind, scripted, handle };
		if ( !RenderMaterialScript_BuildStages( scripted, ResolveScriptedStage,
				&context, stages )
				|| !RenderSubmission_SetMaterialStages( &s_module.frontend, handle,
					stages, scripted->stageCount ) ) return qfalse;
	}
	return !scripted->sky
		|| ( RegisterSkyProgramResources( kind, scripted,
			skyOuterTextures, skyInnerTextures )
			&& RenderSubmission_SetMaterialAuthoredSkySource(
				&s_module.frontend, handle, &scripted->skySource )
			&& RenderSubmission_SetMaterialAuthoredSkyTextures(
				&s_module.frontend, handle, skyOuterTextures,
				skyInnerTextures ) );
}

static qhandle_t RegisterImageSource( renderAssetKind_t kind, const char *name, const char *imageName, qboolean clamp )
{
	static const byte			white[4] = { 255u, 255u, 255u, 255u };
	renderMaterialScriptEntry_t scripted;
	byte					   *pixels = NULL;
	uint32_t					width = 0u, height = 0u;
	char						resolved[MAX_QPATH];
	qhandle_t					handle;
	memset( &scripted, 0, sizeof( scripted ) );
	if ( name && RenderMaterialScript_Lookup( &s_module.materialScripts, name, &scripted ) ) {
		imageName = scripted.imageName;
		clamp	  = scripted.clampToEdge;
	}
	/* BSP catalogs use the exact `noshader` sentinel for geometry without an
	 * authored material. It is a defined neutral material, not a missing-asset
	 * fallback; every other unresolved authored name remains a hard failure. */
	if ( name && ( name[0] == '*' || !strcmp( name, "noshader" ) ) )
		return RenderSubmission_RegisterMaterialImage( &s_module.frontend, kind, name, qtrue, white, 1u, 1u );
	/* Stage-less fog volumes carry material metadata without a drawable
	 * image. Keep the authored identity for the shared BSP fog loader. */
	if ( scripted.noDraw && !scripted.stageCount ) {
		handle = RenderSubmission_RegisterMaterialImage( &s_module.frontend,
			kind, name, clamp, NULL, 0u, 0u );
		return ApplyScriptedMaterial( kind, &scripted, handle ) ? handle : 0;
	}
	if ( scripted.skyBoxPrefix[0] ) {
		if ( !wired_sky_atlas_decode( &ri, scripted.skyBoxPrefix, &pixels,
				&width, &height ) ) return 0;
		handle = RenderSubmission_RegisterMaterialImage( &s_module.frontend,
			kind, name, qtrue, pixels, width, height );
		ri.Free( pixels );
		if ( !handle || !ApplyScriptedMaterial( kind, &scripted, handle ) ) return 0;
		if ( (scripted.hasLighting || scripted.surfaceLight > 0) && !RenderMaterialScript_ApplyLighting(
				&s_module.materialScripts, name, &s_module.frontend, handle ) ) return 0;
		return handle;
	}
	if ( imageName && RenderImage_DecodeRgba8( imageName, &pixels, &width, &height, resolved ) ) {
		/* Decoding may resolve an extension or a VFS alias, but the material identity stays the authored name the BSP and model
		 * batches look up (as on Metal and WebGPU). */
		const char *identityName = name && name[0] ? name : resolved;
		handle = RenderSubmission_RegisterMaterialImage( &s_module.frontend, kind,
			identityName, clamp, pixels, width, height );
		if ( handle && !PublishDecodedMaterialIdentity( handle, kind, resolved,
				pixels, width, height,
				scripted.name[0] ? scripted.noMipMaps : qfalse ) ) handle = 0;
		ri.Free( pixels );
		if ( handle && scripted.name[0]
				&& !ApplyScriptedMaterial( kind, &scripted, handle ) ) return 0;
		if ( handle && (scripted.hasLighting || scripted.surfaceLight > 0) &&
			 !RenderMaterialScript_ApplyLighting( &s_module.materialScripts, name,
				 &s_module.frontend, handle ) ) return 0;
		return handle;
	}
	return 0;
}

static qhandle_t RegisterImage( renderAssetKind_t kind, const char *name, qboolean clamp )
{
	return RegisterImageSource( kind, name, name, clamp );
}

static qhandle_t RegisterModel( const char *name )
{
	void				 *bytes = NULL;
	renderModelSnapshot_t model;
	qhandle_t			  handle;
	int					  byteCount;
	char				  canonical[MAX_QPATH];
	if ( !name || !name[0] )
		return 0;
	if ( wired_q1_is_prop( name ) )
		return wired_q1_register_prop( &s_module.frontend, &s_module.imports, name );
	if ( name[0] == '*' ) {
		s_module.frontend.prepareBrush = wired_q1_prepare_brush;
		/* a brush entity (door, plat, train): a refused one would silently not draw */
		handle = RenderSubmission_RegisterBspModel( &s_module.frontend, name );
		if ( !handle && s_module.imports.LogCh && s_module.logChannel >= 0 )
			s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
				"Wired native OpenGL RAL: model rejected path=%s stage=inline-bsp\n", name );
		return handle;
	}
	if ( s_module.imports.FS_ResolveResource
			&& s_module.imports.FS_ResolveResource( name, canonical,
				sizeof( canonical ), NULL, NULL, NULL ) ) name = canonical;
	if ( !s_module.imports.FS_ReadFile || !s_module.imports.FS_FreeFile )
		return 0;
	byteCount = s_module.imports.FS_ReadFile( name, &bytes );
	if ( byteCount <= 0 || !bytes ) {
		if ( bytes )
			s_module.imports.FS_FreeFile( bytes );
		return 0;
	}
	handle = RenderSubmission_RegisterModelData( &s_module.frontend, name, bytes, (uint32_t)byteCount );
	s_module.imports.FS_FreeFile( bytes );
	if ( !handle || !RenderSubmission_ModelSnapshot( &s_module.frontend, handle, &model ) )
		return 0;
	if ( model.format == RENDER_MODEL_MDL ) return handle; // Embedded skins are already resident.
	for ( uint32_t i = 0u; i < model.batchCount; ++i ) {
		qhandle_t material = RegisterImage( RENDER_ASSET_MATERIAL, model.batches[i].materialName, qfalse );
		if ( !material || !wired_register_iqm_atlas( &s_module.frontend, &model, handle, i, material, ri.Free ) )
			return 0;
	}
	return handle;
}

static qhandle_t RegisterSkin( const char *name )
{
	return RenderSubmission_RegisterAsset( &s_module.frontend, RENDER_ASSET_SKIN, name );
}
static qhandle_t RegisterShader( const char *name )
{
	return RegisterImage( RENDER_ASSET_MATERIAL, name, qfalse );
}
static qhandle_t RegisterShaderNoMip( const char *name )
{
	return RegisterImage( RENDER_ASSET_MATERIAL, name, qtrue );
}
static qhandle_t RegisterLightMap( const char *name, int lightmap )
{
	return RegisterImage( lightmap == LIGHTMAP_NONE ? RENDER_ASSET_MATERIAL : RENDER_ASSET_LIGHTMAP, name, qtrue );
}
static qhandle_t RegisterMsdf( const char *name, float range, int width, int height )
{
	char   imageName[MAX_QPATH];
	size_t length;
	(void)range;
	(void)width;
	(void)height;
	if ( !name || ( length = strlen( name ) ) < 6u || strcmp( name + length - 6u, "_atlas" ) )
		return RegisterImage( RENDER_ASSET_MSDF, name, qtrue );
	if ( length - 6u + 4u >= sizeof( imageName ) )
		return 0;
	memcpy( imageName, name, length - 6u );
	memcpy( imageName + length - 6u, ".png", 5u );
	return RegisterImageSource( RENDER_ASSET_MSDF, name, imageName, qtrue );
}
static qhandle_t RegisterPrimitive( const char *name )
{
	return RegisterImage( RENDER_ASSET_PRIMITIVE_MATERIAL, name, qfalse );
}

static qboolean PrepareWorldMaterials( const mapFile_t *bsp )
{
	byte used[RENDER_SUBMISSION_MAX_MATERIALS];
	byte	*rgba = NULL;
	uint32_t side = 0u;
	uint64_t pixels;
	if ( !RenderWorldMaterialUsage_Build( bsp, used, sizeof( used ) ) || bsp->numLightmapPages < 0 ||
		 bsp->lightmapPageSize < 0 ) {
		if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
			s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
									"Wired native OpenGL RAL: invalid world material catalog\n" );
		return qfalse;
	}
	for ( int i = 0; i < bsp->numShaders; ++i ) {
		const dshader_t *shader = &bsp->shaders[i];
		char			 embeddedImage[MAX_QPATH];
		if ( !used[i] )
			continue;
		/* A Quake 1 world material draws its embedded miptex (the cook's reference, so the identities agree). */
		if ( !RenderSubmission_MaterialHandle( &s_module.frontend, shader->shader ) &&
			 !( RenderQ1Miptex_MaterialImage( bsp, shader->shader, embeddedImage )
					? RegisterImageSource( RENDER_ASSET_MATERIAL, shader->shader, embeddedImage, qfalse )
					: RegisterShader( shader->shader ) ) ) {
			if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
				s_module.imports.LogCh(
					s_module.logChannel, SEV_WARN,
					"Wired native OpenGL RAL: world material registration failed shader=%d name=%s\n", i,
					shader->shader );
			return qfalse;
		}
	}
	if ( bsp->numLightmapPages == 0 )
		return qtrue;
	if ( !bsp->lightmapData || bsp->lightmapPageSize <= 0 || ( bsp->lightmapPageSize % 3 ) != 0 )
		return qfalse;
	pixels = (uint32_t)bsp->lightmapPageSize / 3u;
	if ( !pixels || pixels > RENDER_SUBMISSION_MAX_MATERIAL_BYTES / 4u )
		return qfalse;
	for ( side = 1u; (uint64_t)side * side < pixels; ++side )
		if ( side >= RENDER_SUBMISSION_MAX_IMAGE_DIMENSION )
			return qfalse;
	if ( (uint64_t)side * side != pixels || side > RENDER_SUBMISSION_MAX_IMAGE_DIMENSION )
		return qfalse;
	rgba = (byte *)ri.Malloc( (int)( pixels * 4u ) );
	if ( !rgba )
		return qfalse;
	for ( int i = 0; i < bsp->numLightmapPages; ++i ) {
		char		name[MAX_QPATH];
		const byte *rgb = bsp->lightmapData + (size_t)i * (size_t)bsp->lightmapPageSize;
		for ( uint64_t pixel = 0u; pixel < pixels; ++pixel ) {
			rgba[pixel * 4u + 0u] = rgb[pixel * 3u + 0u];
			rgba[pixel * 4u + 1u] = rgb[pixel * 3u + 1u];
			rgba[pixel * 4u + 2u] = rgb[pixel * 3u + 2u];
			rgba[pixel * 4u + 3u] = 255u;
		}
		if ( !RenderSubmission_LightmapMaterialName( name, (uint32_t)bsp->checksum, i ) ||
			 !RenderSubmission_RegisterMaterialImage( &s_module.frontend, RENDER_ASSET_LIGHTMAP, name, qtrue, rgba,
													  side, side ) ) {
			if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
				s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
										"Wired native OpenGL RAL: world lightmap registration failed page=%d side=%u\n",
										i, side );
			ri.Free( rgba );
			return qfalse;
		}
	}
	ri.Free( rgba );
	return qtrue;
}

static void DestroyDirectionalLighting( int worldIndex ) {
	wiredOpenGlWorldLighting_t *slot;
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS ) return;
	slot = &s_module.worldLighting[worldIndex];
	if ( s_module.product && s_module.activeWorldIndex == worldIndex )
		(void)RalOpenGl_ProductSetDirectionalLighting( s_module.product, NULL );
	if ( slot->resource && s_module.core )
		(void)RalOpenGl_LightingDestroy( s_module.core, &s_module.coreReceipt,
			slot->resource, &slot->receipt );
	memset( slot, 0, sizeof( *slot ) );
}

static qboolean UploadDirectionalLighting( int worldIndex ) {
	const renderDirectionalLightingRecord_t *record;
	ralLightingRuntimePlan_t plan;
	ralStaticLightingCapabilities_t capabilities = { qtrue, qtrue, qtrue, qtrue };
	wiredOpenGlWorldLighting_t *slot;
	uint64_t digest;
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS ) return qfalse;
	slot = &s_module.worldLighting[worldIndex];
	DestroyDirectionalLighting( worldIndex );
	if ( s_module.lightingSidecar.status ==
			RENDER_LIGHTING_SIDECAR_MISSING_COMPATIBILITY )
		return RalOpenGl_ProductSetDirectionalLighting( s_module.product, NULL );
	if ( !RenderSubmission_DirectionalLightingSnapshot( &s_module.frontend,
			&record, &digest ) || !record || !digest
			|| !Ral_LightingRuntimePlanBuild( RAL_BACKEND_OPENGL,
				NextGeneration(), record->ownedArtifactBytes,
				record->artifactByteLength, &record->artifact, &capabilities,
				&plan ) ) return qfalse;
	if ( !RalOpenGl_LightingUpload( s_module.core, &s_module.coreReceipt,
		record->ownedArtifactBytes, record->artifactByteLength, &plan,
		&slot->resource, &slot->receipt ) )
		return qfalse;
	if ( !RalOpenGl_ProductSetDirectionalLighting( s_module.product,
			&slot->receipt ) ) {
		DestroyDirectionalLighting( worldIndex );
		return qfalse;
	}
	return qtrue;
}

static qboolean PublishMaterialRuntimeWorld( const mapFile_t *bsp,
		int worldIndex ) {
#if defined( NDEBUG )
	renderMaterialPackageDiagnostic_t diagnostic;
	uint64_t generation;
	if ( s_module.materialRuntimeOwner.ready != qtrue
			&& !RenderMaterialRuntimeOwner_Init(
				&s_module.materialRuntimeOwner, &s_module.imports ) ) return qfalse;
	if ( !RenderSubmission_WorldLifecycleGeneration( &s_module.frontend,
			worldIndex, &generation ) ) return qfalse;
	memset( &diagnostic, 0, sizeof( diagnostic ) );
	if ( !RenderMaterialRuntimeOwner_PublishWorld(
			&s_module.materialRuntimeOwner, bsp, worldIndex, generation,
			RalOpenGl_ProductResolveMaterialRuntimeResource,
			s_module.product, &diagnostic ) ) {
		if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
			s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
				"Wired native OpenGL RAL: cooked material catalog rejected world=%d reason=%u item=%u runtime=%u key=%llu\n",
				worldIndex, (unsigned)diagnostic.reason,
				(unsigned)diagnostic.itemIndex,
				(unsigned)diagnostic.runtime.reason,
				(unsigned long long)diagnostic.runtime.cacheKeyHash );
		return qfalse;
	}
	if ( !RalOpenGl_ProductSetMaterialRuntimeCatalog( s_module.product,
			RenderMaterialRuntimeOwner_World(
				&s_module.materialRuntimeOwner, worldIndex ),
			&s_module.frontend ) ) return qfalse;
#else
	(void)bsp; (void)worldIndex;
#endif
	return qtrue;
}

#ifdef _WIN32
/* WGL allows different threads to draw and swap the same DC after the
 * drawing thread flushes. Keep the GL context and all SDL calls on the
 * main thread. The two events hand ownership of one back buffer back
 * and forth. There is never a queue of frames to present. */
enum { WIRED_SWAP_COMPLETE, WIRED_SWAP_PENDING, WIRED_SWAP_WAITING };

static struct {
	HANDLE thread, submit, done;
	volatile LONG completion;
	HDC dc;
	void (APIENTRY *flush)(void);
	BOOL ok;
	qboolean timing;
	LARGE_INTEGER begin, duration;
	DWORD workerId;
	uint64_t swapTicks, waitTicks, maxSwapTicks, maxWaitTicks;
	uint64_t frequency;
	unsigned slowSwaps, slowWaits;
	unsigned samples;
	qboolean stopping, pending, disabled;
} s_present;

static DWORD WINAPI wired_gl_present_thread( LPVOID arg ) {
	(void)arg;
	while ( WaitForSingleObject( s_present.submit, INFINITE ) == WAIT_OBJECT_0 ) {
		if ( s_present.stopping ) break;
		LARGE_INTEGER end;
		if ( s_present.timing ) QueryPerformanceCounter( &s_present.begin );
		s_present.ok = SwapBuffers( s_present.dc );
		if ( s_present.timing ) {
			QueryPerformanceCounter( &end );
			s_present.duration.QuadPart = end.QuadPart - s_present.begin.QuadPart;
		}
		/* Publish the result before waking a registered waiter. The common
		 * case completes during frontend work and needs no kernel event. */
		if ( InterlockedExchange( &s_present.completion, WIRED_SWAP_COMPLETE ) == WIRED_SWAP_WAITING )
			SetEvent( s_present.done );
	}
	return 0;
}

static void wired_gl_reset_present_stats( void ) {
	s_present.samples = s_present.slowSwaps = s_present.slowWaits = 0;
	s_present.swapTicks = s_present.waitTicks = 0;
	s_present.maxSwapTicks = s_present.maxWaitTicks = 0;
}

static void wired_gl_join_present( void ) {
	if ( !s_present.pending ) return;
	LARGE_INTEGER start, end;
	if ( s_present.timing ) QueryPerformanceCounter( &start );
	/* Register atomically with completion so the worker cannot miss the
	 * wakeup. Only this thread submits, and there is at most one waiter. */
	if ( InterlockedCompareExchange( &s_present.completion, WIRED_SWAP_WAITING,
			WIRED_SWAP_PENDING ) == WIRED_SWAP_PENDING )
		WaitForSingleObject( s_present.done, INFINITE );
	s_present.pending = qfalse;
	if ( !s_present.ok ) {
		s_present.disabled = qtrue;
		if ( ri.LogCh && s_module.logChannel >= 0 )
			ri.LogCh( s_module.logChannel, SEV_WARN, "OpenGL async swap failed, returning to SDL\n" );
		s_module.imports.GLimp_EndFrame();
	} else if ( s_present.timing ) {
		QueryPerformanceCounter( &end );
		const uint64_t swap = s_present.duration.QuadPart;
		const uint64_t wait = end.QuadPart - start.QuadPart;
		const uint64_t hz = s_present.frequency;
		s_present.swapTicks += swap;
		s_present.waitTicks += wait;
		if ( swap > s_present.maxSwapTicks ) s_present.maxSwapTicks = swap;
		if ( wait > s_present.maxWaitTicks ) s_present.maxWaitTicks = wait;
		/* Compare ticks before rounding to microseconds. A slow swap may
		 * overlap CPU work and cost less than 4 ms on the main thread. */
		if ( swap * 250 > hz ) {
			++s_present.slowSwaps;
			/* Raw QPC timestamps correlate the worker with GPUView/CSwitch.
			 * Log on the main thread only, after measuring the join. */
			ri.LogCh( s_module.timingChannel, SEV_DEBUG,
				"opengl swap stall v1: tid=%lu start_qpc=%llu end_qpc=%llu hz=%llu join_ticks=%llu\n",
				(unsigned long)s_present.workerId, (unsigned long long)s_present.begin.QuadPart,
				(unsigned long long)( s_present.begin.QuadPart + swap ),
				(unsigned long long)hz, (unsigned long long)wait );
		}
		s_present.slowWaits += wait * 250 > hz;
		if ( ++s_present.samples == 200 ) {
			ri.LogCh( s_module.timingChannel, SEV_DEBUG,
				"opengl async present v1: frames=200 swap_us=%llu wait_us=%llu "
				"max_swap_us=%llu max_wait_us=%llu swap_gt4ms=%u wait_gt4ms=%u\n",
				(unsigned long long)( s_present.swapTicks * 1000000 / hz ),
				(unsigned long long)( s_present.waitTicks * 1000000 / hz ),
				(unsigned long long)( s_present.maxSwapTicks * 1000000 / hz ),
				(unsigned long long)( s_present.maxWaitTicks * 1000000 / hz ),
				s_present.slowSwaps, s_present.slowWaits );
			wired_gl_reset_present_stats();
		}
	} else if ( s_present.samples ) {
		wired_gl_reset_present_stats();
	}
}

static void wired_gl_stop_present( void ) {
	wired_gl_join_present();
	if ( s_present.thread ) {
		s_present.stopping = qtrue;
		SetEvent( s_present.submit );
		WaitForSingleObject( s_present.thread, INFINITE );
		CloseHandle( s_present.thread );
	}
	if ( s_present.submit ) CloseHandle( s_present.submit );
	if ( s_present.done ) CloseHandle( s_present.done );
	memset( &s_present, 0, sizeof( s_present ) );
}

static qboolean wired_gl_async_swap( void ) {
	if ( s_present.disabled || !s_module.asyncPresent || s_module.asyncPresent->integer != 1
			|| !ri.Cvar_VariableIntegerValue || ri.Cvar_VariableIntegerValue( "r_swapInterval" )
			|| !ri.Cvar_VariableString || strcmp( ri.Cvar_VariableString( "r_drawBuffer" ), "GL_BACK" )
			|| ( ri.CL_IsMinimized && ri.CL_IsMinimized() ) ) return qfalse;
	if ( !s_present.thread ) {
		LARGE_INTEGER hz;
		QueryPerformanceFrequency( &hz );
		s_present.frequency = hz.QuadPart;
		HMODULE gl = GetModuleHandleA( "opengl32.dll" );
		HDC (WINAPI *current)(void) = gl ? (HDC (WINAPI *)(void))GetProcAddress( gl, "wglGetCurrentDC" ) : NULL;
		int (WINAPI *interval)(void) = (int (WINAPI *)(void))ResolveGl( "wglGetSwapIntervalEXT", &s_module );
		s_present.dc = current && interval && !interval() ? current() : NULL;
		s_present.flush = (void (APIENTRY *)(void))ResolveGl( "glFlush", &s_module );
		s_present.submit = CreateEventW( NULL, FALSE, FALSE, NULL );
		s_present.done = CreateEventW( NULL, FALSE, FALSE, NULL );
		if ( s_present.dc && s_present.flush && s_present.submit && s_present.done )
			s_present.thread = CreateThread( NULL, 0, wired_gl_present_thread, NULL, 0, &s_present.workerId );
		if ( ri.LogCh && s_module.logChannel >= 0 )
			ri.LogCh( s_module.logChannel, SEV_INFO, "OpenGL async presentation: %s\n",
				s_present.thread ? "active" : "unavailable" );
		if ( !s_present.thread ) {
			wired_gl_stop_present();
			s_present.disabled = qtrue;
			return qfalse;
		}
	}
	s_present.timing = ri.LogCh && s_module.timingChannel >= 0
		&& s_module.gpuSpeeds && s_module.gpuSpeeds->integer == 1;
	s_present.flush();
	InterlockedExchange( &s_present.completion, WIRED_SWAP_PENDING );
	if ( !SetEvent( s_present.submit ) ) {
		s_present.disabled = qtrue;
		return qfalse;
	}
	s_present.pending = qtrue;
	return qtrue;
}
#endif

static void LoadWorld( const mapFile_t *bsp, int worldIndex )
{
#ifdef _WIN32
	wired_gl_join_present();
#endif
	s_module.publishedMaterialGeneration = 0;
	s_module.frontend.computePage = wired_gl_page;
	s_module.frontend.pageOwner = s_module.product;
	s_module.frontend.pageLog = ri.Log;
	wired_material_world_budget( &s_module.frontend, worldIndex );
	wired_light_cache_configure( &s_module.frontend, ri.Cvar_Get, NULL );
	wired_light_editor_attach( &s_module.frontend, &ri );
	RalOpenGl_ProductResetLensVisibility( s_module.product );
	if ( !PrepareWorldMaterials( bsp ) )
		LogFailure( "frontend-world-materials" );
	else if ( !RenderSubmission_LoadWorld( &s_module.frontend, bsp, worldIndex ) )
		LogFailure( "frontend-world-geometry" );
	else if ( !RalOpenGl_ProductPrepareMaterialResources( s_module.product,
			&s_module.frontend ) )
		LogFailure( "native-material-residency" );
	else if ( !PublishMaterialRuntimeWorld( bsp, worldIndex ) )
		LogFailure( "material-runtime-catalog" );
	else if ( !RenderLightingSidecar_LoadDirectional( &s_module.frontend,
			&s_module.imports, bsp->name, &s_module.lightingSidecar ) )
		LogFailure( "frontend-directional-lighting-sidecar" );
	else if ( !RenderLightingSidecar_LoadIrradiance( &s_module.frontend,
			&s_module.imports, bsp->name, &s_module.irradianceSidecar ) )
		LogFailure( "frontend-irradiance-lighting-sidecar" );
	else if ( !UploadDirectionalLighting( worldIndex ) )
		LogFailure( "native-directional-lighting-upload" );
	else {
		wired_load_local_fog( &s_module.frontend, worldIndex, &s_module.materialScripts );
		s_module.loadedWorlds[worldIndex] = bsp;
		s_module.activeWorldIndex = worldIndex;
		s_module.loadedWorld = bsp;
	}
}

static qboolean SelectWorld( int worldIndex )
{
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS
			|| !s_module.loadedWorlds[worldIndex]
			|| !RenderSubmission_SelectWorld( &s_module.frontend, worldIndex ) ) return qfalse;
	if ( !RalOpenGl_ProductSetDirectionalLighting( s_module.product,
			s_module.worldLighting[worldIndex].resource
				? &s_module.worldLighting[worldIndex].receipt : NULL ) ) return qfalse;
	if ( s_module.activeWorldIndex != worldIndex ) {
		s_module.publishedMaterialGeneration = 0;
		RalOpenGl_ProductResetLensVisibility( s_module.product );
	}
	s_module.activeWorldIndex = worldIndex;
	s_module.loadedWorld = s_module.loadedWorlds[worldIndex];
#if defined( NDEBUG )
	/* The owner replaces a catalog only at world load/unload. Late material
	 * and stage registrations still require a full publication. Publishing
	 * factors can itself advance the generation, so remember it afterwards. */
	if ( s_module.publishedMaterialGeneration != s_module.frontend.nextMaterialGeneration ) {
		const renderMaterialRuntimeCatalog_t *catalog =
			RenderMaterialRuntimeOwner_World( &s_module.materialRuntimeOwner, worldIndex );
		if ( !RalOpenGl_ProductSetMaterialRuntimeCatalog(
				s_module.product, catalog, &s_module.frontend ) ) return qfalse;
		s_module.publishedMaterialGeneration = catalog ? s_module.frontend.nextMaterialGeneration : 0;
	}
#endif
	return qtrue;
}

static qboolean UnloadWorld( int worldIndex )
{
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS ) return qfalse;
	if ( s_module.loadedWorlds[worldIndex]
			&& !wired_gl_finish_world( s_module.core, &s_module.coreReceipt ) ) return qfalse;
	if ( s_module.activeWorldIndex == worldIndex ) {
		s_module.publishedMaterialGeneration = 0;
		RalOpenGl_ProductResetLensVisibility( s_module.product );
	}
	if ( s_module.activeWorldIndex == worldIndex
			&& !RalOpenGl_ProductSetMaterialRuntimeCatalog(
				s_module.product, NULL, &s_module.frontend ) ) return qfalse;
	if ( s_module.activeWorldIndex == worldIndex
			&& !RalOpenGl_ProductUnloadSkyRadianceResources(
				s_module.product ) ) return qfalse;
	DestroyDirectionalLighting( worldIndex );
	if ( !RenderSubmission_UnloadWorld( &s_module.frontend, worldIndex ) ) return qfalse;
	RalOpenGl_ProductUnloadHeightgrid( s_module.product, worldIndex );
	RenderMaterialRuntimeOwner_UnloadWorld(
		&s_module.materialRuntimeOwner, worldIndex );
	s_module.loadedWorlds[worldIndex] = NULL;
	if ( s_module.activeWorldIndex == worldIndex ) {
		s_module.loadedWorld = NULL;
		for ( int i = 0; i < MAX_RENDER_WORLDS; ++i )
			if ( s_module.loadedWorlds[i] ) { (void)SelectWorld( i ); break; }
	}
	return qtrue;
}

static int ResidentWorldCount( void )
{
	return RenderSubmission_ResidentWorldCount( &s_module.frontend );
}

static qboolean wired_gpu_memory( refGpuMemory_t *out ) {
	return RalOpenGl_ProductGpuMemory( s_module.product, out );
}

static qboolean WorldContentIdentity( int worldIndex, uint64_t *outIdentity )
{
	return RenderSubmission_WorldContentIdentity( &s_module.frontend,
		worldIndex, outIdentity );
}

static qboolean CookLightingProject( const char *derivedRoot )
{
	renderLightingProjectCookRequest_t request;
	renderLightingProjectCookReceipt_t receipt;
	char worldStem[RENDER_LIGHTING_PROJECT_WORLD_STEM_CAPACITY];
	return s_module.loadedWorld &&
		RenderLightingProjectCook_DefaultRequest( s_module.loadedWorld,
			derivedRoot, &request, worldStem ) &&
		RenderLightingProjectCook_Execute( &s_module.frontend,
			s_module.loadedWorld, &s_module.imports, &request, &receipt ) &&
		RenderLightingProjectCook_ReceiptValid( &receipt );
}

static qboolean CookMaterialProject( const char *derivedRoot )
{
	renderMaterialProjectCookReceipt_t receipt;
	renderMaterialProjectCookDiagnostic_t diagnostic;
	uint64_t generation;
	qboolean cooked;
	if ( !s_module.loadedWorld ) return qfalse;
	generation = (uint32_t)s_module.loadedWorld->checksum;
	if ( !generation ) generation = 1u;
	cooked = RenderMaterialProjectCook_Execute( &s_module.materialScripts,
		s_module.loadedWorld, &s_module.imports, derivedRoot, generation,
		&receipt, &diagnostic );
	if ( !cooked ) {
		const char *shaderName = diagnostic.shaderIndex <
			(uint32_t)s_module.loadedWorld->numShaders
			? s_module.loadedWorld->shaders[diagnostic.shaderIndex].shader : "<none>";
		s_module.imports.Log( SEV_ERROR,
			"material project cook rejected: reason=%u shader=%u '%s' dependency=%u source=%u cook=%u\n",
			(unsigned)diagnostic.reason, diagnostic.shaderIndex, shaderName,
			diagnostic.dependencyIndex, (unsigned)diagnostic.source.reason,
			(unsigned)diagnostic.cook.reason );
		return qfalse;
	}
	return RenderMaterialProjectCook_LogTelemetry( &receipt,
		&s_module.imports );
}

static qboolean InitializeOwners( void )
{
	ralOpenGlCoreCreateInfo_t info;
	uint64_t				  coreGeneration = NextGeneration();
	if ( !coreGeneration || !s_module.imports.GLimp_InitOpenGL46 || !s_module.imports.GLimp_Shutdown ||
		 !s_module.imports.GLimp_EndFrame || !s_module.imports.GL_GetProcAddress )
		return qfalse;
	memset( &s_module.config, 0, sizeof( s_module.config ) );
	s_module.imports.GLimp_InitOpenGL46( &s_module.config );
	s_module.glInitialized = qtrue;
	memset( &info, 0, sizeof( info ) );
	info.generation		 = coreGeneration;
	info.contextIdentity = (uintptr_t)&s_module;
	info.resolveProc	 = ResolveGl;
	info.resolveUserData = &s_module;
	if ( !RalOpenGl_CoreCreate( &info, &s_module.core, &s_module.coreReceipt ) ) {
		LogFailure( "core-create" );
		goto fail;
	}
	if ( !RalOpenGl_ProductCreate( s_module.core, &s_module.coreReceipt, s_module.moduleGeneration,
								   &s_module.product ) ) {
		LogFailure( "product-create" );
		goto fail;
	}
	if ( ri.Cvar_Get ) {
		const int flags = CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH;
		cvar_t *mode = ri.Cvar_Get( "r_textureMode", WIRED_TEXTURE_MODE_DEFAULT, flags );
		cvar_t *enable = ri.Cvar_Get( "r_ext_texture_filter_anisotropic", "1", flags );
		cvar_t *limit = ri.Cvar_Get( "r_ext_max_anisotropy", WIRED_TEXTURE_ANISOTROPY_DEFAULT, flags );
		ralSamplerCreateInfo_t sampling;
		if ( mode && enable && limit && wired_texture_sampling_policy( mode->string,
				enable->integer ? qtrue : qfalse, limit->value, &sampling ) )
			wired_gl_texture_sampling( s_module.product, &sampling );
	}
	if ( !RalOpenGl_ProductSetOutputExtent( s_module.product, (uint32_t)s_module.config.vidWidth,
											(uint32_t)s_module.config.vidHeight ) ) {
		LogFailure( "product-output-extent" );
		goto fail;
	}
	(void)snprintf( s_module.config.renderer_string, sizeof( s_module.config.renderer_string ),
					"Wired native OpenGL 4.6 RAL" );
	(void)snprintf( s_module.config.vendor_string, sizeof( s_module.config.vendor_string ), "%s",
					s_module.coreReceipt.caps.vendorName );
	(void)snprintf( s_module.config.version_string, sizeof( s_module.config.version_string ), "OpenGL %u.%u Core",
					s_module.coreReceipt.versionMajor, s_module.coreReceipt.versionMinor );
	s_module.config.maxTextureSize	= (int)s_module.coreReceipt.caps.maxTextureDimension2D;
	s_module.config.numTextureUnits = (int)s_module.coreReceipt.caps.maxSampledTexturesPerShaderStage;
	return qtrue;
fail:
	wired_light_cache_shutdown( &s_module.frontend );
	RalOpenGl_ProductDestroy( s_module.product );
	s_module.product = NULL;
	RalOpenGl_CoreDestroy( s_module.core );
	s_module.core = NULL;
	s_module.imports.GLimp_Shutdown( qtrue );
	s_module.glInitialized = qfalse;
	return qfalse;
}

/* r_aa (0 off, 1 TAA default, 2 SMAA), the only anti-aliasing setting: the same cvar, default and range as the Vulkan, Metal and
 * WebGPU renderers, mapped by the shared render_antialiasing.h. */
static void RegisterAntiAliasing( void ) {
	static qboolean noted;
	cvar_t *aa;
	/* Published for the video menu. */
	if ( ri.Cvar_Get && ri.Cvar_Set ) { ri.Cvar_Get( "r_aaSupported", "1", CVAR_TEMP ); ri.Cvar_Set( "r_aaSupported", "1" ); }
	if ( noted || !ri.Cvar_Get || !ri.Cvar_CheckRange ) return;
	aa = ri.Cvar_Get( "r_aa", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	if ( !aa ) return;
	ri.Cvar_CheckRange( aa, "0", "2", CV_INTEGER );
	if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( aa, RENDER_AA_CVAR_DESCRIPTION );
	if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( aa, CVG_RENDERER );
	noted = qtrue;
}

/* r_aa follows live; one line per 1000 anti-aliased frames is the gameplay evidence (TAA resolved vs bootstrap, SMAA). */
static qboolean ApplyAntiAliasing( void ) {
	static uint32_t lastLoggedFrames;
	cvar_t *aa = ri.Cvar_Get ? ri.Cvar_Get( "r_aa", "1", CVAR_ARCHIVE | CVAR_NODEFAULT ) : NULL;
	const renderAntialiasingPlan_t plan = RenderAntialiasing_Resolve( aa ? aa->integer : RENDER_AA_OFF, 0 );
	uint32_t resolved = 0u, bootstrap = 0u, smaaFrames = 0u;
	if ( !RalOpenGl_ProductSetAntiAliasing( s_module.product, &plan ) ) return qfalse;
	RalOpenGl_ProductAntiAliasingCounts( s_module.product, &resolved, &bootstrap, &smaaFrames );
	if ( resolved + bootstrap + smaaFrames >= lastLoggedFrames + 1000u && s_module.imports.LogCh && s_module.logChannel >= 0 ) {
		uint32_t motionRecorded = 0u, motionPrevious = 0u, motionDraws = 0u;
		lastLoggedFrames = resolved + bootstrap + smaaFrames;
		RalOpenGl_ProductEntityMotionCounts( s_module.product, &motionRecorded, &motionPrevious, &motionDraws );
		s_module.imports.LogCh( s_module.logChannel, SEV_INFO,
			"Wired native OpenGL RAL: aa frames taa-resolved=%u taa-bootstrap=%u smaa=%u entity-motion recorded=%u previous=%u draws=%u\n",
			resolved, bootstrap, smaaFrames, motionRecorded, motionPrevious, motionDraws );
	}
	return qtrue;
}

static void BeginRegistration( glconfig_t *config )
{
	if ( !s_module.pbr )
		s_module.pbr = wired_render_pbr_register( &ri, &s_module.pbrDefault );
	if ( !s_module.pbr ) { LogFailure( "pbr-cvar" ); return; }
	if ( !s_module.dynamicLight )
		s_module.dynamicLight = wired_render_dynamic_light_register( &ri, &s_module.dynamicLightDefault );
	if ( !s_module.dynamicLight ) { LogFailure( "dynamiclight-cvar" ); return; }
	if ( !config || !s_module.loaded || s_module.frameOpen ) {
		LogFailure( "begin-registration-state" );
		return;
	}
	if ( !s_module.core && !InitializeOwners() ) {
		LogFailure( "owner-initialization" );
		return;
	}
	RegisterAntiAliasing();
	if ( !s_module.brightness ) {
		if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
			memset( &s_module.brightnessFallback, 0,
				sizeof( s_module.brightnessFallback ) );
			s_module.brightnessFallback.value = 1.4f;
			s_module.brightnessFallback.integer = 1;
			s_module.brightness = &s_module.brightnessFallback;
		} else {
			s_module.brightness = ri.Cvar_Get( "r_brightness", "1.4",
				CVAR_ARCHIVE | CVAR_NODEFAULT );
			if ( !s_module.brightness ) {
				LogFailure( "display-visibility-cvar" );
				return;
			}
			ri.Cvar_CheckRange( s_module.brightness, "0", "32", CV_FLOAT );
			if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( s_module.brightness,
				"Continuous display visibility scalar; default 1.4, 1.0 is authored identity, fractional values are preserved." );
			if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( s_module.brightness, CVG_RENDERER );
		}
	}
	if ( !s_module.aerialHaze ) {
		if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
			memset( &s_module.aerialHazeFallback, 0, sizeof( s_module.aerialHazeFallback ) );
			s_module.aerialHazeFallback.value = 1.0f;
			s_module.aerialHazeFallback.integer = 1;
			s_module.aerialHaze = &s_module.aerialHazeFallback;
		} else {
			s_module.aerialHaze = ri.Cvar_Get( "r_atmosphereAerialHaze", "1",
				CVAR_ARCHIVE | CVAR_NODEFAULT );
			if ( !s_module.aerialHaze ) {
				LogFailure( "aerial-haze-cvar" );
				return;
			}
			ri.Cvar_CheckRange( s_module.aerialHaze, "0", "1", CV_FLOAT );
			if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( s_module.aerialHaze,
				"Aerial-perspective tint of analytic weather media by sky radiance (0 = flat media colour)." );
			if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( s_module.aerialHaze, CVG_RENDERER );
		}
	}
	if ( ri.Cvar_Get ) {
#ifdef _WIN32
		s_module.asyncPresent = ri.Cvar_Get( "r_asyncPresent", "0", CVAR_TEMP );
		if ( s_module.asyncPresent && ri.Cvar_SetDescription ) ri.Cvar_SetDescription( s_module.asyncPresent,
			"Experimental single-frame WGL presentation worker with VSync off." );
#endif
		s_module.gpuSpeeds = ri.Cvar_Get( "r_gpuSpeeds", "0", CVAR_CHEAT );
		s_module.ambientScale = ri.Cvar_Get( "r_ambientScale", "0.6", CVAR_CHEAT );
		s_module.directedScale = ri.Cvar_Get( "r_directedScale", "1", CVAR_CHEAT );
	}
	if ( !s_module.shaderTimeOverride && ri.Cvar_Get )
		s_module.shaderTimeOverride = ri.Cvar_Get( "r_pinShaderTime", "0", CVAR_CHEAT | CVAR_TEMP );
	/* r_lightmapBoost is shared with the Vulkan, Metal and WebGPU renderers (same name, default and range). */
	if ( !s_module.lightmapBoost ) {
		if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
			memset( &s_module.lightmapBoostFallback, 0, sizeof( s_module.lightmapBoostFallback ) );
			s_module.lightmapBoostFallback.value = 4.6f;
			s_module.lightmapBoostFallback.integer = 4;
			s_module.lightmapBoost = &s_module.lightmapBoostFallback;
		} else {
			s_module.lightmapBoost = ri.Cvar_Get( "r_lightmapBoost", "4.6", CVAR_ARCHIVE | CVAR_NODEFAULT );
			if ( !s_module.lightmapBoost ) {
				LogFailure( "lightmap-boost-cvar" );
				return;
			}
			ri.Cvar_CheckRange( s_module.lightmapBoost, "1", "24", CV_FLOAT );
		}
	}
	/* r_lens gates the lens occlusion oracle exactly like Vulkan (default off);
	 * a host without cvars (contract tests) keeps the oracle enabled. */
	if ( !s_module.lens ) {
		if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
			memset( &s_module.lensFallback, 0, sizeof( s_module.lensFallback ) );
			s_module.lensFallback.value = 1.0f; s_module.lensFallback.integer = 1;
			s_module.lens = &s_module.lensFallback;
		} else {
			s_module.lens = ri.Cvar_Get( "r_lens", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
			if ( !s_module.lens ) { LogFailure( "lens-cvar" ); return; }
			ri.Cvar_CheckRange( s_module.lens, "0", "1", CV_INTEGER );
			if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( s_module.lens, "Depth-sampled lens occlusion oracle for flares (replaces the per-flare dot-probe with a smooth N-tap visibility). Requires r_fbo 1 + r_flares 1." );
			if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( s_module.lens, CVG_RENDERER );
		}
	}
	if ( !s_module.skyPhysicalBlend ) {
		if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
			memset( &s_module.skyPhysicalBlendFallback, 0, sizeof( s_module.skyPhysicalBlendFallback ) );
			s_module.skyPhysicalBlendFallback.value = 0.6f;
			s_module.skyPhysicalBlendFallback.integer = 0;
			s_module.skyPhysicalBlend = &s_module.skyPhysicalBlendFallback;
		} else {
			s_module.skyPhysicalBlend = ri.Cvar_Get( "r_skyPhysicalBlend", "0.6",
				CVAR_ARCHIVE | CVAR_NODEFAULT );
			if ( !s_module.skyPhysicalBlend ) {
				LogFailure( "sky-physical-blend-cvar" );
				return;
			}
			ri.Cvar_CheckRange( s_module.skyPhysicalBlend, "0", "1", CV_FLOAT );
			if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( s_module.skyPhysicalBlend,
				"0..1: how strongly the physical sky relights the authored sky in physical mode (1 = full relight, 0 = authored)." );
			if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( s_module.skyPhysicalBlend, CVG_RENDERER );
		}
	}
	/* A failed registration may have populated only a prefix. Retry until
	 * the last control is present before EndFrame can consume the array. */
	if ( !s_module.exposureControls[WIRED_HDR_CONTROL] ) {
		static const struct { const char *name, *value, *min, *max; } controls[] = {
			{ "r_hdrAutoExposure", "1", "0", "1" },
			{ "r_hdrExposureKey", "0.0123", "0.01", "1" },
			{ "r_hdrExposurePctLow", "0.5", "0", "1" },
			{ "r_hdrExposurePctHigh", "0.2", "0", "1" },
			{ "r_hdrAdaptionRateUp", "1.5", "0", "100" },
			{ "r_hdrAdaptionRateDown", "0.5", "0", "100" },
			{ "r_hdrExposureMin", "0.25", "0.01", "1" },
			{ "r_hdrExposureMax", "8", "1", "64" },
			{ "r_tonemap", "3", "0", "4" },
			{ "r_tonemapExposure", WIRED_TONE_EXPOSURE, "0.1", "8" },
        WIRED_OPTICAL_CONTROLS
		};
		for ( unsigned i = 0; i < ARRAY_LEN(controls); ++i ) {
			cvar_t *cvar;
			if ( !ri.Cvar_Get || !ri.Cvar_CheckRange ) {
				cvar = &s_module.exposureDefaults[i];
				cvar->value = (float)atof( controls[i].value );
				cvar->integer = (int)cvar->value;
			} else {
				cvar = ri.Cvar_Get( controls[i].name, controls[i].value,
					CVAR_ARCHIVE | CVAR_NODEFAULT );
				if ( !cvar ) { LogFailure( "exposure-cvar" ); return; }
				ri.Cvar_CheckRange( cvar, controls[i].min, controls[i].max,
					(i == WIRED_HDR_CONTROL || i == 0 ||  i == 8 || (i >= 12 && i <= 14)) ? CV_INTEGER : CV_FLOAT );
				if ( ri.Cvar_SetGroup ) ri.Cvar_SetGroup( cvar, CVG_NONE );
				if ( ri.Cvar_SetDescription ) ri.Cvar_SetDescription( cvar,
					"GPU HDR exposure and tone mapping, applied before UI." );
			}
			s_module.exposureControls[i] = cvar;
		}
	}
	if ( s_module.resetRegistrationAssets ) {
		if ( !RalOpenGl_ProductResetRegistrationAssets( s_module.product, &s_module.frontend ) ) {
			LogFailure( "registration-assets-reset" ); return;
		}
		s_module.defaultMaterial = 0;
		s_module.resetRegistrationAssets = qfalse;
	}
	if ( !s_module.frontend.initialized && !RenderSubmission_Init( &s_module.frontend, s_module.moduleGeneration ) ) {
		LogFailure( "frontend-initialization" );
		return;
	}
	if ( !s_module.materialScripts.ready && !RenderMaterialScript_Load( &s_module.materialScripts, &ri ) ) {
		LogFailure( "material-script-catalog" );
		return;
	}
	if ( !s_module.defaultMaterial )
		s_module.defaultMaterial = RegisterImage( RENDER_ASSET_MATERIAL, "*white", qtrue );
	if ( !s_module.defaultMaterial ) {
		LogFailure( "default-material" );
		return;
	}
	if ( !s_module.screenshotCommandsRegistered && ri.Cmd_AddCommand && ri.Cmd_RemoveCommand ) {
		R_ScreenshotRegisterCommands();
		s_module.screenshotCommandsRegistered = qtrue;
	}
	s_module.registered = qtrue;
	*config				= s_module.config;
	if ( s_module.imports.LogCh && s_module.receiptLogChannel >= 0 )
		s_module.imports.LogCh( s_module.receiptLogChannel, SEV_INFO,
								"Wired native OpenGL RAL: registration ready logical=%dx%d version=%u.%u device=%s driver=%s\n",
								s_module.config.vidWidth, s_module.config.vidHeight, s_module.coreReceipt.versionMajor,
								s_module.coreReceipt.versionMinor, s_module.coreReceipt.caps.deviceName,
								s_module.coreReceipt.caps.driverVersion );
}

static void EndRegistration( void )
{
	if ( !s_module.registered || s_module.frameOpen )
		LogFailure( "end-registration-state" );
}

static void BeginFrame( stereoFrame_t stereo )
{
	uint64_t generation = NextGeneration();
	(void)stereo;
	if ( !generation || !s_module.registered || s_module.frameOpen ||
		 !RenderSubmission_BeginFrame( &s_module.frontend, generation ) ) {
		LogFailure( "begin-frame-state" );
		return;
	}
	wired_light_controls_register( &s_module.frontend.lightControls, &ri );
	wired_shadow_register( &s_module.frontend, &ri, s_module.coreReceipt.caps.maxStorageBufferRange );
	s_module.currentFrameGeneration = generation;
	s_module.frameOpen				= qtrue;
	s_module.frontend.pbrEnabled = s_module.pbr && s_module.pbr->integer != 0 ? qtrue : qfalse;
}

static void EndFrame( int *frontEndMsec, int *backEndMsec )
{
#ifdef _WIN32
	/* Frontend submission records CPU data only. Acquire the back buffer
	 * before the first draw, including when switching back to SDL. */
	wired_gl_join_present();
#endif
	ralOpenGlModuleFrameReceipt_t  receipt;
	ralDisplayVisibilityPlan_t visibility;
	ralExposureSettings_t exposure;
	qboolean					   completeContent, worldChanged, logContent;
	if ( frontEndMsec )
		*frontEndMsec = 0;
	if ( backEndMsec )
		*backEndMsec = 0;
	if ( !s_module.frameOpen ) {
		LogFailure( "end-frame-state" );
		return;
	}
	memset( &receipt, 0, sizeof( receipt ) );
	receipt.schemaVersion	 = RAL_OPENGL_MODULE_SCHEMA_VERSION;
	receipt.backendType		 = RAL_BACKEND_OPENGL;
	receipt.moduleGeneration = s_module.moduleGeneration;
	receipt.frameGeneration	 = s_module.currentFrameGeneration;
	if ( !RenderSubmission_EndFrame( &s_module.frontend, receipt.frameGeneration, &receipt.frontend ) ) {
		s_module.frameOpen				= qfalse;
		s_module.currentFrameGeneration = 0u;
		LogFailure( "frontend-end-frame" );
		return;
	}
	RalOpenGl_ProductSetShaderTime( s_module.product,
		s_module.shaderTimeOverride ? s_module.shaderTimeOverride->value : 0 );
	if ( !s_module.brightness
			|| !Ral_DisplayVisibilityPlanBuild( s_module.brightness->value, &visibility )
			|| !RalOpenGl_ProductSetDisplayVisibility( s_module.product, &visibility )
			|| !s_module.aerialHaze
			|| !RalOpenGl_ProductSetAerialHaze( s_module.product, s_module.aerialHaze->value )
			|| !s_module.lightmapBoost
			|| !RalOpenGl_ProductSetLightmapBoost( s_module.product, s_module.lightmapBoost->value )
			|| !ApplyAntiAliasing()
			|| !s_module.skyPhysicalBlend
			|| !Ral_SkySurfaceSetPhysicalBlendScale( s_module.skyPhysicalBlend->value ) ) {
		s_module.frameOpen = qfalse;
		s_module.currentFrameGeneration = 0u;
		LogFailure( "display-visibility" );
		return;
	}
	exposure = (ralExposureSettings_t){
		s_module.exposureControls[0]->integer, s_module.exposureControls[1]->value,
		s_module.exposureControls[2]->value, s_module.exposureControls[3]->value,
		s_module.exposureControls[4]->value, s_module.exposureControls[5]->value,
		s_module.exposureControls[6]->value, s_module.exposureControls[7]->value };
	ralOptics_t optics = WIRED_OPTICS_FROM_CONTROLS(s_module.exposureControls);
	const int hdr = s_module.exposureControls[WIRED_HDR_CONTROL]->integer;
	exposure.enabled = wired_hdr_effect(hdr, exposure.enabled);
	optics.bloom.enabled = wired_hdr_effect(hdr, optics.bloom.enabled);
	if ( !RalOpenGl_ProductSetOptics( s_module.product, &optics )
			|| !RalOpenGl_ProductSetExposure( s_module.product, &exposure,
			(uint32_t)wired_hdr_effect(hdr, s_module.exposureControls[8]->integer),
			wired_hdr_exposure(hdr, s_module.exposureControls[9]->value) ) ) {
		s_module.frameOpen = qfalse; s_module.currentFrameGeneration = 0u;
		LogFailure( "exposure-state" ); return;
	}
	const qboolean timing = s_module.gpuSpeeds && s_module.gpuSpeeds->integer == 1;
	const uint64_t block = wired_gl_frame_timer_begin( s_module.product, timing );
	if ( !RalOpenGl_ProductRender( s_module.product, &s_module.frontend, &receipt.frontend, receipt.frameGeneration,
								   &receipt.product ) ) {
		s_module.frameOpen				= qfalse;
		s_module.currentFrameGeneration = 0u;
		LogFailure( "product-render" );
		return;
	}
	if ( timing ) wired_gl_frame_timer_end( s_module.product );
	if ( block && s_module.timingChannel >= 0 )
		s_module.imports.LogCh( s_module.timingChannel, SEV_DEBUG,
			"opengl gpu timeline v1: frames=200 execution_ns=%llu\n", (unsigned long long)block );
	receipt.atmosphere = receipt.product.atmosphere;
	if ( !CompleteScreenshot() ) {
		s_module.frameOpen				= qfalse;
		s_module.currentFrameGeneration = 0u;
		LogFailure( "screenshot-capture" );
		return;
	}
	if ( s_module.imports.FrameStage ) {
		s_module.imports.FrameStage( 0, WIRED_FRAME_SUBMITTED );
		s_module.imports.FrameStage( 0, WIRED_FRAME_PRESENT_REQUESTED );
	}
	wired_gl_frame_mark( s_module.product );
#ifdef _WIN32
	/* Screenshot readback and PNG encoding have already completed on the
	 * context thread. Keep the same swap owner across captured frames. */
	if ( !receipt.frontend.sceneRendered || !receipt.frontend.worldLoaded || !wired_gl_async_swap() )
#endif
		s_module.imports.GLimp_EndFrame();
	receipt.presentedFrames			= ++s_module.presentedFrames;
	receipt.core					= s_module.coreReceipt;
	receipt.ready					= qtrue;
	s_module.frameOpen				= qfalse;
	s_module.currentFrameGeneration = 0u;
	if ( !ReceiptValid( &receipt ) ) {
		LogFailure( "published-receipt" );
		return;
	}
	s_module.published = receipt;
	completeContent	   = receipt.product.plan.loweredWorldBatchCount > 0u &&
					  receipt.product.plan.loweredModelEntityCount > 0u &&
					  receipt.product.plan.loweredUiPrimitiveCount > 0u;
	worldChanged = receipt.frontend.worldDigest != s_module.lastLoggedWorldDigest;
	if ( worldChanged )
		s_module.loggedCompleteContentReceipt = qfalse;
	logContent = worldChanged || ( completeContent && !s_module.loggedCompleteContentReceipt );
	if ( receipt.frontend.worldLoaded && receipt.frontend.sceneRendered && logContent && s_module.imports.LogCh &&
		 s_module.receiptLogChannel >= 0 ) {
		s_module.imports.LogCh(
			s_module.receiptLogChannel, SEV_INFO,
			"Wired native OpenGL RAL: content receipt map=%s asset=%016llx world=%016llx frame=%016llx surfaces=%u "
			"vertices=%u indices=%u assets=%u materials=%u resolvedMaterials=%u materialBytes=%u models=%u "
			"modelBytes=%u entities=%u temporalEntities=%u polygons=%u lights=%u ui=%u loweredWorld=%u worldBatches=%u "
			"loweredEntity=%u entityBatches=%u modelEntities=%u primitiveEntities=%u loweredPolygons=%u "
			"loweredLights=%u effectBatches=%u loweredUi=%u texturedUi=%u msdfUi=%u nativeDraws=%u unresolved=%u "
			"fallback=%u fatal=%u\n",
			s_module.loadedWorld ? s_module.loadedWorld->name : "<unknown>",
			(unsigned long long)receipt.frontend.assetDigest, (unsigned long long)receipt.frontend.worldDigest,
			(unsigned long long)receipt.frontend.frameDigest, receipt.frontend.worldSurfaceCount,
			receipt.frontend.worldVertexCount, receipt.frontend.worldIndexCount, receipt.frontend.registeredAssetCount,
			receipt.frontend.registeredMaterialCount, receipt.frontend.resolvedMaterialCount,
			receipt.frontend.materialBytes, receipt.frontend.registeredModelCount, receipt.frontend.modelBytes,
			receipt.frontend.entityCount, receipt.frontend.temporalEntityCount, receipt.frontend.polygonCount,
			receipt.frontend.lightCount, receipt.frontend.uiPrimitiveCount, receipt.product.plan.loweredWorldIndexCount,
			receipt.product.plan.loweredWorldBatchCount, receipt.product.plan.loweredEntityIndexCount,
			receipt.product.plan.loweredEntityBatchCount, receipt.product.plan.loweredModelEntityCount,
			receipt.product.plan.loweredPrimitiveEntityCount, receipt.product.plan.loweredPolygonCount,
			receipt.product.plan.loweredLightCount, receipt.product.plan.loweredEffectBatchCount,
			receipt.product.plan.loweredUiPrimitiveCount, receipt.product.plan.texturedUiPrimitiveCount,
			receipt.product.plan.msdfUiPrimitiveCount, receipt.product.native.nativeDrawCount,
			receipt.product.unresolvedCount, receipt.product.fallbackCount, receipt.product.fatalCount );
		s_module.lastLoggedWorldDigest = receipt.frontend.worldDigest;
		if ( completeContent )
			s_module.loggedCompleteContentReceipt = qtrue;
	}
}

static void Shutdown( refShutdownCode_t code )
{
#ifdef _WIN32
	wired_gl_stop_present();
#endif
	wired_light_editor_detach( &s_module.frontend );
	if ( !s_module.loaded )
		return;
	if ( s_module.frameOpen )
		RenderSubmission_CancelFrame( &s_module.frontend );
	s_module.frameOpen				= qfalse;
	s_module.currentFrameGeneration = 0u;
	s_module.loadedWorld			= NULL;
	for ( int i = 0; i < MAX_RENDER_WORLDS; ++i )
		DestroyDirectionalLighting( i );
	(void)RalOpenGl_ProductSetMaterialRuntimeCatalog(
		s_module.product, NULL, &s_module.frontend );
	s_module.publishedMaterialGeneration = 0;
	RenderMaterialRuntimeOwner_Destroy( &s_module.materialRuntimeOwner );
	if ( code == REF_LEVEL_ONLY ) {
		/* Loading UI still borrows this registration until BeginRegistration. */
		s_module.resetRegistrationAssets = qtrue;
		if ( !RalOpenGl_ProductResetLevelResources( s_module.product ) )
			LogFailure( "level-product-resource-reset" );
		if ( !RenderSubmission_ResetEffectRegistries( &s_module.frontend ) )
			LogFailure( "level-effect-registry-reset" );
		return;
	}
	if ( s_module.screenshotCommandsRegistered && ri.Cmd_RemoveCommand ) {
		R_ScreenshotUnregisterCommands();
		s_module.screenshotCommandsRegistered = qfalse;
	}
	s_module.screenshotPending = qfalse;
	s_module.screenshotName[0] = '\0';
	wired_light_cache_shutdown( &s_module.frontend );
	RalOpenGl_ProductDestroy( s_module.product );
	s_module.product = NULL;
	RalOpenGl_CoreDestroy( s_module.core );
	s_module.core = NULL;
	RenderSubmission_Reset( &s_module.frontend );
	if ( s_module.glInitialized && s_module.imports.GLimp_Shutdown )
		s_module.imports.GLimp_Shutdown( code == REF_UNLOAD_DLL ? qtrue : qfalse );
	s_module.glInitialized = qfalse;
	if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
		s_module.imports.LogCh( s_module.logChannel, SEV_INFO, "Wired native OpenGL RAL: shutdown complete code=%d\n",
								(int)code );
	memset( &s_module.published, 0, sizeof( s_module.published ) );
	s_module.loaded		= qfalse;
	s_module.registered = qfalse;
}

static void ClearScene( void )
{
	if ( s_module.frameOpen && !RenderSubmission_ClearScene( &s_module.frontend ) )
		LogFailure( "clear-scene" );
}
static qboolean PrepareEntity( const refEntity_t *entity, refEntity_t *outSubmitted )
{
	if ( !s_module.frameOpen || !entity || !outSubmitted )
		return qfalse;
	if ( (unsigned)entity->reType >= RT_MAX_REF_ENTITY_TYPE ) {
		if ( s_module.imports.Terminate )
			s_module.imports.Terminate( TERM_CLIENT_DROP, "OpenGL RAL AddEntity: bad reType %d", entity->reType );
		return qfalse;
	}
	if ( s_module.frontend.entityCount >= RENDER_SUBMISSION_MAX_ENTITIES ) {
		if ( s_module.imports.LogCh && s_module.logChannel >= 0 )
			s_module.imports.LogCh( s_module.logChannel, SEV_DEBUG,
									"Wired native OpenGL RAL: dropping entity at capacity\n" );
		return qfalse;
	}
	if ( isnan( entity->origin[0] ) || isnan( entity->origin[1] ) || isnan( entity->origin[2] ) ) {
		if ( !s_module.loggedInvalidEntityOrigin && s_module.imports.LogCh && s_module.logChannel >= 0 ) {
			s_module.loggedInvalidEntityOrigin = qtrue;
			s_module.imports.LogCh( s_module.logChannel, SEV_WARN,
									"Wired native OpenGL RAL: dropping entity with NaN origin\n" );
		}
		return qfalse;
	}
	*outSubmitted = *entity;
	if ( outSubmitted->reType == RT_MODEL && outSubmitted->hModel == 0 && outSubmitted->customShader == 0 )
		outSubmitted->customShader = s_module.defaultMaterial;
	return qtrue;
}
static void wired_gl_sample_model_lighting( uint32_t index )
{
	wired_sample_model_lighting( &s_module.frontend, index,
		s_module.ambientScale ? s_module.ambientScale->value : 0.6f,
		s_module.directedScale ? s_module.directedScale->value : 1.0f );
}

static void AddEntity( const refEntity_t *entity, qboolean shaderTime )
{
	refEntity_t submitted;
	const cmSkin_t *skin = NULL;
	(void)shaderTime;
	if ( !PrepareEntity( entity, &submitted ) )
		return;
	if ( submitted.characterSkin && s_module.imports.GetCharacterSkin )
		skin = s_module.imports.GetCharacterSkin( submitted.characterSkin );
	const uint32_t index = s_module.frontend.entityCount;
	if ( !RenderSubmission_AddEntitySkinned( &s_module.frontend, &submitted, NULL, skin ) )
		LogFailure( "entity" );
	else wired_gl_sample_model_lighting( index );
}
static void AddEntityTemporal( const refEntity_t *entity, const refEntityMotion_t *motion )
{
	refEntity_t submitted;
	const cmSkin_t *skin = NULL;
	if ( !s_module.frameOpen || !entity || !RefEntityMotion_IsValid( motion ) )
		return;
	if ( !PrepareEntity( entity, &submitted ) )
		return;
	if ( submitted.characterSkin && s_module.imports.GetCharacterSkin )
		skin = s_module.imports.GetCharacterSkin( submitted.characterSkin );
	const uint32_t index = s_module.frontend.entityCount;
	if ( !RenderSubmission_AddEntitySkinned( &s_module.frontend, &submitted, motion, skin ) )
		LogFailure( "temporal-entity" );
	else wired_gl_sample_model_lighting( index );
}
static void AddPoly( qhandle_t shader, int vertices, const polyVert_t *data, int count )
{
	if ( s_module.frameOpen && !RenderSubmission_AddPoly( &s_module.frontend, shader, vertices, data, count ) )
		LogFailure( "poly" );
}
static void AddLight( const vec3_t origin, float intensity, float red, float green, float blue )
{
	if ( s_module.dynamicLight && !s_module.dynamicLight->integer ) return;	/* r_dynamiclight 0: a successful no-op, not a submission failure */
	if ( s_module.frameOpen &&
		 !RenderSubmission_AddLight( &s_module.frontend, origin, NULL, intensity, red, green, blue ) )
		LogFailure( "light" );
}
static void AddHybridLight( const wiredHybridLight_t *light ) {
	if ( !s_module.frameOpen || ( s_module.dynamicLight && !s_module.dynamicLight->integer ) ) return;
	if ( !RenderSubmission_AddHybridLight( &s_module.frontend, light ) ) LogFailure( "hybrid-light" );
}

static void AddLinearLight( const vec3_t start, const vec3_t end, float intensity, float red, float green, float blue )
{
	if ( s_module.dynamicLight && !s_module.dynamicLight->integer ) return;
	if ( s_module.frameOpen &&
		 !RenderSubmission_AddLight( &s_module.frontend, start, end, intensity, red, green, blue ) )
		LogFailure( "linear-light" );
}
static void RenderScene( const refdef_t *view, int worldIndex )
{
	if ( s_module.frameOpen && !RenderSubmission_RenderScene( &s_module.frontend, view, worldIndex ) )
		LogFailure( "scene" );
}
static void SetColor( const float *color )
{
	if ( !RenderSubmission_SetColor( &s_module.frontend, color ) )
		LogFailure( "color" );
}
static void SetUiTransform( const refUiTransform_t *transform )
{
	if ( !RenderSubmission_SetUiTransform( &s_module.frontend, transform ) )
		LogFailure( "ui-transform" );
}
static void DrawPic( float x, float y, float width, float height, float s1, float t1, float s2, float t2,
					 qhandle_t shader )
{
	if ( s_module.frameOpen &&
		 !RenderSubmission_AddUiQuad( &s_module.frontend, x, y, width, height, s1, t1, s2, t2, 0.0f, shader ) )
		LogFailure( "ui" );
}
static void DrawRotatedPic( float x, float y, float width, float height, float s1, float t1, float s2, float t2,
							float angle, qhandle_t shader )
{
	if ( s_module.frameOpen &&
		 !RenderSubmission_AddUiQuad( &s_module.frontend, x, y, width, height, s1, t1, s2, t2, angle, shader ) )
		LogFailure( "ui-rotated" );
}
static void DrawLine( float x1, float y1, float x2, float y2, float width, qhandle_t shader )
{
	if ( s_module.frameOpen && !RenderSubmission_AddUiLine( &s_module.frontend, x1, y1, x2, y2, width, shader ) )
		LogFailure( "ui-line" );
}
static void DrawBackdrop( float x, float y, float width, float height, float time, float mouseX, float mouseY,
						  float transition )
{
	DrawPic( x, y, width, height, time, mouseX, mouseY, transition, WIRED_UI_BACKDROP_MATERIAL );
}

static void NoopVoid( void )
{
}
static void NoopBool( qboolean value )
{
	(void)value;
}
static void NoopHandle( qhandle_t value )
{
	(void)value;
}
static void NoopBytes( const byte *value )
{
	(void)value;
}
static int NoLightForPoint( vec3_t point, vec3_t ambient, vec3_t directed, vec3_t direction )
{
	(void)point;
	if ( ambient )
		memset( ambient, 0, sizeof( vec3_t ) );
	if ( directed )
		memset( directed, 0, sizeof( vec3_t ) );
	if ( direction )
		memset( direction, 0, sizeof( vec3_t ) );
	return 0;
}
static void SubmitEffectSprite( const spriteDesc_t *desc )
{
	if ( !RenderSubmission_AddEffectSprite( &s_module.frontend, desc ) )
		LogFailure( "frontend-effect-sprite" );
}
static void SubmitEffectRibbon( const ribbonDesc_t *desc )
{
	if ( !RenderSubmission_AddEffectRibbon( &s_module.frontend, desc ) )
		LogFailure( "frontend-effect-ribbon" );
}
static void SubmitEffectBeam( const beamDesc_t *desc )
{
	if ( !RenderSubmission_AddEffectBeam( &s_module.frontend, desc ) )
		LogFailure( "frontend-effect-beam" );
}
static void SubmitEffectDecal( const decalDesc_t *desc )
{
	if ( !RenderSubmission_AddEffectDecal( &s_module.frontend, desc ) )
		LogFailure( "frontend-effect-decal" );
}
static void SubmitLensSource( const lensSourceDesc_t *desc )
{
	if ( s_module.lens && !s_module.lens->integer ) return;
	if ( !RenderSubmission_AddLensSource( &s_module.frontend, desc ) )
		LogFailure( "frontend-lens-source" );
}
static qboolean GetLensVisibility( int id, float *visibility )
{
	/* Fail closed with r_lens 0 (Vulkan RE_GetLensVisibility contract). */
	if ( s_module.lens && !s_module.lens->integer ) {
		if ( visibility ) *visibility = 0.0f;
		return qfalse;
	}
	return RalOpenGl_ProductLensVisibility( s_module.product, id, visibility );
}
static void RegisterParticleClass( particleClassHandle_t h, const particleClass_t *v )
{
	if ( !RenderSubmission_RegisterParticleClass( &s_module.frontend, h, v ) )
		LogFailure( "particle-class" );
}
static void SetAtmosphere( const atmosphericDesc_t *v )
{
	if ( !RenderSubmission_SetAtmosphere( &s_module.frontend, v ) )
		LogFailure( "atmosphere-state" );
}
static void AddAtmosphereEmitter( const atmosphereEmitter_t *v )
{
	if ( !RenderSubmission_AddAtmosphereEmitter( &s_module.frontend, v ) )
		LogFailure( "atmosphere-emitter" );
}
static void RegisterAtmosphereEffectProfile( uint32_t handle, const atmosphereEffectProfile_t *v )
{
	if ( !RenderSubmission_RegisterAtmosphereEffectProfile( &s_module.frontend, handle, v ) )
		LogFailure( "atmosphere-effect-profile" );
}
static void AddAtmosphereSurfaceEvent( const atmosphereSurfaceEvent_t *v )
{
	if ( !RenderSubmission_AddAtmosphereSurfaceEvent( &s_module.frontend, v ) )
		LogFailure( "atmosphere-surface-event" );
}
static void AddAtmosphereMediaVolume( const atmosphereMediaVolume_t *v )
{
	if ( !RenderSubmission_AddAtmosphereMediaVolume( &s_module.frontend, v ) )
		LogFailure( "atmosphere-media-volume" );
}
static void SetHeightgrid( const float *v, int c )
{
	if ( !RenderSubmission_SetAtmosphereHeightgrid( &s_module.frontend, v, c ) )
		LogFailure( "atmosphere-heightgrid" );
}
static void SubmitClip( const float *region )
{
	wired_set_ui_clip( &s_module.frontend, region );
}
static void NoOutline( float w, const float *c, float g, const float *gc )
{
	(void)w;
	(void)c;
	(void)g;
	(void)gc;
}
static void NoShadow( float x, float y, const float *c )
{
	(void)x;
	(void)y;
	(void)c;
}
static void wired_gl_draw_raw( int x, int y, int w, int h, int cols, int rows, byte *data, int slot, qboolean dirty )
{
	(void)dirty;
	if ( !s_module.frameOpen || slot < MAX_VIDEO_HANDLES ) return;
	qhandle_t image = wired_frame_image( &s_module.frontend, slot, cols, rows, data );
	if ( image ) DrawPic( x, y, w, h, 0, 0, 1, 1, image );
}
static void NoUpload( int w, int h, int c, int r, byte *d, int n, qboolean dirty )
{
	(void)w;
	(void)h;
	(void)c;
	(void)r;
	(void)d;
	(void)n;
	(void)dirty;
}
static int NoFragments( int n, const vec3_t *p, const vec3_t pr, int mp, vec3_t pb, int mf, markFragment_t *f )
{
	(void)n;
	(void)p;
	(void)pr;
	(void)mp;
	(void)pb;
	(void)mf;
	(void)f;
	return 0;
}
static int SubmitTag( orientation_t *t, qhandle_t m, int s, int e, float f, const char *n )
{
	return RenderSubmission_LerpTag( &s_module.frontend, t, m, s, e, f, n );
}
#if FEAT_IQM
static int wired_get_iqm_animations( qhandle_t model, iqmAnimInfo_t *animations, int count ) {
	return wired_iqm_animations( &s_module.frontend, model, animations, count );
}
#endif

static void ModelBounds( qhandle_t m, vec3_t mins, vec3_t maxs )
{
	RenderSubmission_ModelBounds( &s_module.frontend, m, mins, maxs );
}
static void NoFont( const char *n, int s, fontInfo_t *f )
{
	(void)n;
	(void)s;
	if ( f )
		memset( f, 0, sizeof( *f ) );
}
static void NoRemap( const char *a, const char *b, const char *c )
{
	(void)a;
	(void)b;
	(void)c;
}
static qboolean NoToken( char *b, int s )
{
	if ( b && s > 0 )
		b[0] = '\0';
	return qfalse;
}
static qboolean NoPvs( const vec3_t a, const vec3_t b )
{
	(void)a;
	(void)b;
	return qfalse;
}
static void NoVideo( int h, int w, byte *c, byte *e, qboolean m )
{
	(void)h;
	(void)w;
	(void)c;
	(void)e;
	(void)m;
}
static qboolean CanMinimize( void )
{
	return qtrue;
}
static const glconfig_t *GetConfig( void )
{
	return s_module.core ? &s_module.config : NULL;
}
static qboolean GetMemoryBudget( uint64_t *d, uint64_t *db, uint64_t *h, uint64_t *hb, int *p )
{
	if ( d )
		*d = 0;
	if ( db )
		*db = 0;
	if ( h )
		*h = 0;
	if ( hb )
		*hb = 0;
	if ( p )
		*p = 0;
	return qfalse;
}
static int wired_backend_mdl_animations( qhandle_t model, mdlAnimRange_t *animations, int count ) {
	return wired_mdl_animations( &s_module.frontend, model, animations, count );
}
static void NoLightstyle( int s, const char *p )
{
	(void)s;
	(void)p;
}
static int wired_gl_backlog( uint32_t *displayDelayUs, uint32_t *cadenceUs ) {
	*displayDelayUs = *cadenceUs = 0;
	return wired_gl_frame_backlog( s_module.product );
}

static qboolean NoGpuProfile( refGpuProfileSample_t *s )
{
	if ( s )
		memset( s, 0, sizeof( *s ) );
	return qfalse;
}
static void PresentationChanged( const refPresentationChange_t *change )
{
	if ( !change || !s_module.product )
		return;
#ifdef _WIN32
	wired_gl_stop_present();
#endif
	if ( change->logicalWidth > 0 && change->logicalHeight > 0 &&
		 !RalOpenGl_ProductSetOutputExtent( s_module.product, (uint32_t)change->logicalWidth,
											(uint32_t)change->logicalHeight ) )
		LogFailure( "presentation-extent" );
}

static void FillExports( refexport_t *e )
{
	memset( e, 0, sizeof( *e ) );
	e->Shutdown						   = Shutdown;
	e->BeginRegistration			   = BeginRegistration;
	e->RegisterModel				   = RegisterModel;
	e->RegisterSkin					   = RegisterSkin;
	e->RegisterShader				   = RegisterShader;
	e->RegisterShaderNoMip			   = RegisterShaderNoMip;
	e->RegisterShaderLightMap		   = RegisterLightMap;
	e->RegisterMSDFShader			   = RegisterMsdf;
	e->RegisterPrimitiveShader		   = RegisterPrimitive;
	e->PinShaderImages				   = NoopHandle;
	e->LoadWorld					   = LoadWorld;
	e->SelectWorld                  = SelectWorld;
	e->UnloadWorld                  = UnloadWorld;
	e->ResidentWorldCount           = ResidentWorldCount;
	e->LightEditor = wired_light_editor_access;
	e->GpuMemoryByOwner = wired_gpu_memory;
	e->WorldContentIdentity         = WorldContentIdentity;
	e->SetWorldVisData				   = NoopBytes;
	e->EndRegistration				   = EndRegistration;
	e->ClearScene					   = ClearScene;
	e->AddRefEntityToScene			   = AddEntity;
	e->AddPolyToScene				   = AddPoly;
	e->LightForPoint				   = NoLightForPoint;
	e->AddLightToScene				   = AddLight;
	e->AddAdditiveLightToScene		   = AddLight;
	e->AddLinearLightToScene		   = AddLinearLight;
	e->AddHybridLightToScene		   = AddHybridLight;
	/* Advertise each effect family only after its product path consumes and
	 * draws the canonical snapshot. General particle emitters and rail
	 * ribbons remain fail-closed (NULL) until their complete native lowering
	 * lands; a non-NULL no-op would acknowledge work and silently drop it. */
	e->AddRibbonToScene				   = SubmitEffectRibbon;
	e->AddRailRibbonToScene			   = NULL;
	e->AddBeamToScene				   = SubmitEffectBeam;
	e->AddSpriteToScene				   = SubmitEffectSprite;
	e->EmitParticles				   = NULL;
	e->AddDecalToScene				   = SubmitEffectDecal;
	e->RegisterParticleClass		   = RegisterParticleClass;
	e->SetAtmosphere				   = SetAtmosphere;
	e->SetAtmosphereHeightgrid		   = SetHeightgrid;
	e->AddLensSourceToScene			   = SubmitLensSource;
	e->GetLensVisibility			   = GetLensVisibility;
	e->RenderScene					   = RenderScene;
	e->SetColor						   = SetColor;
	e->SetMSDFOutline				   = NoOutline;
	e->SetMSDFShadow				   = NoShadow;
	e->SetClipRegion				   = SubmitClip;
	e->SetUiTransform				   = SetUiTransform;
	e->DrawStretchPic				   = DrawPic;
	e->DrawMenuBackdrop				   = DrawBackdrop;
	e->DrawStretchPicOverlay		   = DrawPic;
	e->DrawRotatedPic				   = DrawRotatedPic;
	e->DrawLine						   = DrawLine;
	e->DrawStretchRaw				   = wired_gl_draw_raw;
	e->UploadCinematic				   = NoUpload;
	e->BeginFrame					   = BeginFrame;
	e->EndFrame						   = EndFrame;
	e->MarkFragments				   = NoFragments;
#if FEAT_IQM
	e->GetIQMAnimations = wired_get_iqm_animations;
#endif
	e->LerpTag						   = SubmitTag;
	e->ModelBounds					   = ModelBounds;
	e->RegisterFont					   = NoFont;
	e->RemapShader					   = NoRemap;
	e->GetEntityToken				   = NoToken;
	e->inPVS						   = NoPvs;
	e->TakeVideoFrame				   = NoVideo;
	e->ThrottleBackend				   = NoopVoid;
	e->FinishBloom					   = NoopVoid;
	e->SetColorMappings				   = NoopVoid;
	e->CanMinimize					   = CanMinimize;
	e->GetConfig					   = GetConfig;
	e->GetMemoryBudget				   = GetMemoryBudget;
	e->VertexLighting				   = NoopBool;
	e->SyncRender					   = NoopVoid;
	e->GetMDLAnimations				   = wired_backend_mdl_animations;
	e->SetLightstylePattern			   = NoLightstyle;
	e->FrameBacklog = wired_gl_backlog;
	e->GetGpuProfileSample			   = NoGpuProfile;
	e->AddRefEntityToSceneTemporal	   = AddEntityTemporal;
	e->PresentationChanged			   = PresentationChanged;
	e->AddAtmosphereEmitter			   = AddAtmosphereEmitter;
	e->RegisterAtmosphereEffectProfile = RegisterAtmosphereEffectProfile;
	e->AddAtmosphereSurfaceEvent	   = AddAtmosphereSurfaceEvent;
	e->AddAtmosphereMediaVolume		   = AddAtmosphereMediaVolume;
	e->CookLightingProject			   = CookLightingProject;
	e->CookMaterialProject			   = CookMaterialProject;
}

Q_EXPORT refexport_t *QDECL GetRefAPI( int apiVersion, refimport_t *imports )
{
	if ( !imports || apiVersion != REF_API_VERSION || s_module.loaded || s_moduleCounter >= UINT64_MAX - 1u ||
		 !imports->GLimp_InitOpenGL46 || !imports->GLimp_Shutdown || !imports->GLimp_EndFrame ||
		 !imports->GL_GetProcAddress )
		return NULL;
	memset( &s_module, 0, sizeof( s_module ) );
	s_module.imports		   = *imports;
	s_module.moduleGeneration  = ++s_moduleCounter;
	ri						   = *imports;
	s_module.nextGeneration	   = s_module.moduleGeneration;
	s_module.logChannel		   = -1;
	s_module.receiptLogChannel = -1;
	s_module.timingChannel = -1;
	if ( imports->GetLogChannel && imports->LogCh ) {
		s_module.logChannel		   = imports->GetLogChannel( "renderer.init" );
		s_module.timingChannel = imports->GetLogChannel( "renderer.timing" );
		s_module.receiptLogChannel = imports->GetLogChannel( "renderer.receipt" );
	}
	FillExports( &s_module.exports );
	s_module.loaded = qtrue;
	return &s_module.exports;
}
