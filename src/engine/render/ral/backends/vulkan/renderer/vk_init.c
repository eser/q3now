// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// tr_init.c -- functions that are not called every frame

#include "../../../core/ral_optics.h"
#include "../../../../frontend/render_gpu_memory.h"
#include "../../../core/ral_allocation.h"
#include "vk_local.h"
#include "../../../../frontend/render_texture_sampling.h"
#include "../../../../frontend/render_dynamic_light_control.h"
#include "maps/map_format_registry.h"
#include "../../../../frontend/r_log.h" // rilog-channel-mechanism — R_LOG / R_LOG_DECLARE_CHANNEL
#include "../../../../frontend/render_submission.h"
#include "../../../../frontend/render_diffuse_mean.h"
#include "../../../../frontend/render_sky_bindings.h"
#include "../../../../frontend/render_lighting_project_cook.h"
#include "../../../../frontend/render_material_project_cook.h"
#include "../../../../frontend/render_world_material_usage.h"
#include "../../../../frontend/render_material_runtime_owner.h"
#include "../../../../frontend/render_lighting_sidecar.h"
#include "../../../../frontend/render_material_script.h"
#include "../../../../frontend/render_image_decode.h"
#include "../../../../frontend/render_q1_miptex.h"
#include "../../../core/ral_atmosphere_conformance.h"
#include "vk_fixtures.h"
#include "../ral_vulkan_lighting.h"
#include "vk_ral_textures.h"
#include "vk_sky_material.h"
#include "../../../../../qcommon/wired/wired_build_stamp.h" // WIRED_BUILD_ID / WIRED_BUILD_DATE (this DLL's own stamp)
#ifdef USE_VULKAN
#include "vk_ral_textures.h" // \ral_textures dump cmd registration
#endif
#include <stdlib.h>
#include <limits.h>

// rilog-channel-mechanism — TU-local handles for the renderer sub-channels
// used in this file. Turn A wired rch_init for GfxInfo + R_Init/RE_Shutdown
// banners; Turn B routes the remaining VarInfo / GL-extension probe / VkInfo
// dump banners through the same rch_init. The screenshot-command warnings
// belong to per-frame command surface and route through rch_cmd. Engine
// root `renderer` is floored to WARN; both sub-channels inherit.
R_LOG_DECLARE_CHANNEL( rch_init, "renderer.init" );
R_LOG_DECLARE_CHANNEL( rch_cmd, "renderer.cmd" );

static int s_r_device_mod = -1;

/* ---- Persistent backend storage (Step 3.6 — Renderer_Arena) -------------
   backEndData must survive level teardown across async spawn phases.
   It is NOT allocated from the hunk — it lives in a named arena so map
   transitions cannot free it AND the allocation shows up in /meminfo
   alongside the other persistent arenas (Maps, WiredScript, Console,
   Audio, Font, WiredUI_HUD). The arena holds exactly one allocation —
   the backEndData_t header + poly pool — and is destroyed only at
   REF_KEEP_WINDOW / REF_DESTROY_WINDOW / REF_UNLOAD_DLL teardown.

   Arena migration: malloc/free → Arena_Create / Arena_Destroy.
   No size, layout, or lifetime change.
   -----------------------------------------------------------------------*/
static arena_t *s_backEndArena		 = NULL;
static void	   *s_backEndStorage	 = NULL;
static size_t	s_backEndStorageSize = 0;

glconfig_t glConfig;

qboolean textureFilterAnisotropic;
int		 maxAnisotropy;
int		 gl_version;
int		 gl_clamp_mode; // GL_CLAMP or GL_CLAMP_TO_EGGE

glstate_t glState;

glstatic_t gls;

#ifdef USE_VULKAN
static void VkInfo_f( void );
#endif
static void GfxInfo( void );
static void VarInfo( void );
static void GL_SetDefaultState( void );

cvar_t *r_flareSize;
cvar_t *r_flareFade;
cvar_t *r_flareCoeff;
cvar_t *r_flareTarget;

/* c2-shadertime-pin — dev/C2-smoke-only override of the wall-clock-driven
 * shader animation time. When non-zero, RE_RenderScene clamps the inputs
 * to wave-shader / tcMod / deform evaluation (tr.refdef.time +
 * tr.refdef.floatTime) to this fixed value (seconds). Defaults to 0.0 →
 * no override → wall-clock-driven shader animation as in normal gameplay.
 * Set by the C2 smoke harness via +set; CVAR_CHEAT keeps it dev-only and
 * non-archive so it never persists to config.cfg. */
cvar_t *r_pinShaderTime;

cvar_t *r_useGlFog;
cvar_t *r_defaultFogParmsType;
cvar_t *r_globalLinearFogDrawSky;

cvar_t *r_detailTextures;

cvar_t *r_znear;
cvar_t *r_zproj;
cvar_t *r_stereoSeparation;

cvar_t *r_skipBackEnd;

//cvar_t	*r_anaglyphMode;

cvar_t *r_saturation;
cvar_t *r_dither;
cvar_t *r_chromaticAberration;
cvar_t *r_presentBits;
#if FEAT_DEPTH_CLAMP
cvar_t *r_depthClamp;
#endif

static cvar_t *r_ignorehwgamma;

cvar_t *r_teleporterFlash;

cvar_t *r_fastsky;
cvar_t *r_neatsky;
cvar_t *r_drawSky;
cvar_t *r_drawSun;
cvar_t *r_dynamiclight;
static cvar_t r_dynamiclightStandalone;
cvar_t *r_mergeLightmaps;
cvar_t *r_lightmapAtlas;
cvar_t *r_loadingFpsCap;
wiredLightControls_t wired_vk_light_controls;
#ifdef USE_VULKAN
cvar_t *r_device;
#ifdef USE_VBO
cvar_t *r_vbo;
#endif
cvar_t *r_fbo;
cvar_t *r_hdr;
// legacy-mainpath-retire: r_bindlessMainPath cvar retired (declaration
// in tr_local.h also gone). Bindless is the sole main path post-retire.
cvar_t *r_hdrDisplay;		// HDR10 swapchain colorspace (BT.2020 + PQ)
cvar_t *r_hdrPeakLuminance; // HDR10 display peak (nits) — tonemap shoulder + metadata hint
cvar_t *r_hdrMinLuminance;	// HDR10 display min (nits) — metadata hint only
cvar_t *r_hdrAutoExposure;	// histogram auto-exposure master toggle
#ifndef NDEBUG
cvar_t *r_hdrHistogramDebug;  // developer histogram readback + log (debug build only)
cvar_t *r_brdfLutDebug;		  // developer BRDF LUT readback + log (debug build only)
cvar_t *r_probeSourceDebug;	  // developer IBL source-cube readback + log (debug build only)
cvar_t *r_probeRadianceDebug; // developer IBL convolve readback + log (debug build only)
#endif
cvar_t *r_hdrExposureKey;	   // middle-grey target
cvar_t *r_hdrExposurePctLow;   // low histogram percentile clip
cvar_t *r_hdrExposurePctHigh;  // high histogram percentile clip
cvar_t *r_hdrAdaptionRateUp;   // exposure multiplier rises; output brightens
cvar_t *r_hdrAdaptionRateDown; // exposure multiplier falls; output darkens
cvar_t *r_hdrExposureMin;	   // exposure clamp floor
cvar_t *r_hdrExposureMax;	   // exposure clamp ceiling
#if FEAT_PBR
cvar_t *r_pbr;
#endif
cvar_t *r_forwardPlus;
cvar_t *r_unbakeStaticLights;
#if FEAT_SHADOW_MAPPING
cvar_t *r_dlightShadows;
cvar_t *r_shadowModels, *r_dlightShadowTestHeight, *r_csm;
cvar_t *r_dlightShadowK;
cvar_t *r_dlightShadowTest;
cvar_t *r_dlightShadowTestN;
cvar_t *r_dlightShadowCount;
cvar_t *r_shadowCasterCull;
cvar_t *r_dlightShadowProfile;
cvar_t *r_shadowAtestTest;
cvar_t *r_shadowTranslucent;
cvar_t *r_hizVerify;
cvar_t *r_worldIndirect;
cvar_t *r_dbgExactHold;
cvar_t *r_dbgTemporalRepeatResolve;
cvar_t *r_dbgTemporalRepeatStore;
cvar_t *r_dbgTemporalFold;
cvar_t *r_dbgTemporalQuality;
cvar_t *r_dbgTemporalBootstrap;
cvar_t *r_dbgTemporalEffectMask;
cvar_t *r_dbgWorldPhase;
cvar_t *r_dbgWorldCoverage;
cvar_t *r_dbgWorldDropIdx;
cvar_t *r_dbgWorldReplay;
cvar_t *r_dbgExtraSplit;
cvar_t *r_shadowTranslucentOpacity;
#endif
cvar_t *r_bloom;
cvar_t *r_bloomPasses;
cvar_t *r_vrs;
#ifdef __APPLE__
cvar_t *r_vkApplePinkBarrier;
#endif
cvar_t *r_bloomThreshold;
cvar_t *r_bloomIntensity;
cvar_t *r_opticalSpread;
cvar_t *r_bloomThresholdMode;
cvar_t *r_renderWidth;
cvar_t *r_renderHeight;
cvar_t *r_renderScale;
cvar_t *r_ext_supersample;
cvar_t *r_depthFade;
cvar_t *r_depthFadeScale;
#if FEAT_PARALLAX_MAPPING
cvar_t *r_parallaxMapping;
#endif
#if FEAT_AO
cvar_t *r_ao;
cvar_t *r_aoRadius;
cvar_t	*r_atmosphereAerialHaze;
cvar_t	*r_skyPhysicalBlend; // physical sky relight strength of the authored composition (TASK-239, user-approved 0.6 on 2026-09-13)
cvar_t *r_presentHz;
cvar_t *r_asyncPresent;
cvar_t	*r_vkSplitPresent;
cvar_t *r_aoQuality;
cvar_t *r_aoIntensity;
cvar_t *r_showAO;
// SSCS (directional screen-space contact shadow) — folded into the AO pass,
// gated on r_shadows (cast) + a real map sun. Tuning only; the on/off is r_shadows.
cvar_t *r_sscsRadius;
cvar_t *r_sscsStrength;
#endif
cvar_t *r_asyncCompute;		  // async-compute: AO on the dedicated compute queue
cvar_t *r_asyncTextureUpload; // async-transfer: pipeline texture uploads on the dedicated transfer queue
#if FEAT_TONEMAP
cvar_t *r_tonemap;
cvar_t *r_tonemapExposure;
cvar_t *r_lottes_contrast;
cvar_t *r_lottes_shoulder;
cvar_t *r_lottes_mid_in;
cvar_t *r_lottes_mid_out;
cvar_t *r_lottes_hdr_max;
#endif
#if FEAT_COLOR_GRADING
cvar_t *r_colorGrading;
cvar_t *r_grade_tint_r;
cvar_t *r_grade_tint_g;
cvar_t *r_grade_tint_b;
cvar_t *r_grade_saturation;
cvar_t *r_grade_contrast;
#endif
#if FEAT_SUNRAYS
cvar_t *r_drawSunRays;
cvar_t *r_sunRayIntensity;
cvar_t *r_sunRayDecay;
#endif
cvar_t *r_aa;
cvar_t *r_lerpLightstyles;
#endif // USE_VULKAN

cvar_t *r_dlightBacks;

cvar_t *r_lodbias;
cvar_t *r_lodscale;

cvar_t *r_norefresh;
cvar_t *r_drawEntities;
cvar_t *r_drawWorld;
cvar_t *r_speeds;
cvar_t *r_gpuSpeeds;
cvar_t *r_profileMarkers;
cvar_t *r_temporalInputTest;
cvar_t *r_vkDebugTiming;
cvar_t *r_frameSpikeUs;
cvar_t *r_fullbright;
cvar_t *r_novis;
cvar_t *r_nocull;
cvar_t *r_gpuBatchDecomp; // host frame-current cull drives the VBO-eligible world draw
cvar_t *r_facePlaneCull;
cvar_t *r_showCluster;
cvar_t *r_nocurves;

// File-scope refexport_t. Hoisted to module-top so R_Init can check
// s_re.initFailed (set by R_DeclineInit via vk_initialize's caps-decline path)
// without forward-reference juggling. GetRefAPI populates this struct and
// returns its address; cl_main keeps a pointer (s_re_dll) and polls
// initFailed after BeginRegistration.
static refexport_t				 s_re;
static renderSubmissionState_t	 s_frontendSubmission;
static qhandle_t wired_vk_material_handles[MAX_SHADERS];
static qhandle_t wired_vk_light_models[MAX_MOD_KNOWN];
static renderModelBatch_t *wired_vk_light_batches[MAX_MOD_KNOWN];
static const mapFile_t			*s_frontendLoadedWorld;
/* The world whose materials are being registered (FrontendLoadWorld); a Quake 1 map supplies embedded miptex images. */
static const mapFile_t			*s_frontendEmbeddedTextureWorld;
static const mapFile_t             *s_frontendLoadedWorlds[MAX_RENDER_WORLDS];
static int                          s_frontendActiveWorldIndex = -1;
/* Per world slot and material index: the cooked material came from a PBR or glTF
 * source rather than a classic Q3 shader. Filled with the factor publication. */
static uint8_t s_frontendPbrAuthored[MAX_RENDER_WORLDS][RENDER_SUBMISSION_MAX_MATERIALS];
static renderMaterialScriptCatalog_t s_frontendMaterialScripts;
static renderMaterialRuntimeOwner_t s_frontendMaterialRuntimeOwner;
static renderLightingSidecarReceipt_t s_frontendLightingSidecar;
static renderIrradianceSidecarReceipt_t s_frontendIrradianceSidecar;
static ralVulkanLighting_t *s_frontendDirectionalLighting;
static ralVulkanLightingReceipt_t s_frontendDirectionalLightingReceipt;
static renderSubmissionReceipt_t s_frontendPublished;
static uint64_t					 s_frontendModuleGeneration;
static uint64_t					 s_frontendFrameGeneration;
static uint64_t					 s_frontendLastLoggedWorldDigest;
static qboolean					 s_frontendLoggedCompleteReceipt;
static qboolean					 s_frontendLoggedIrradianceReceipt;
static qboolean					 s_frontendEmissiveProxiesBridged;

void R_DeclineInit( void )
{
	s_re.initFailed = qtrue;
}

cvar_t *r_allowExtensions;

cvar_t *r_ext_compressed_textures;
cvar_t *r_ext_multitexture;
cvar_t *r_ext_compiled_vertex_array;
cvar_t *r_ext_texture_env_add;
cvar_t *r_ext_texture_filter_anisotropic;
cvar_t *r_ext_max_anisotropy;

cvar_t *r_ignoreGLErrors;

//cvar_t	*r_stencilBits;
cvar_t *r_textureBits;
// r_useRALTextures / r_useRALBuffers /
// r_useRALPipelines retired (RAL backend unconditional now).
cvar_t *r_ext_alpha_to_coverage;

cvar_t *r_drawBuffer;
cvar_t *r_lightmap;
cvar_t *r_vertexLight;
cvar_t *r_shadows;
cvar_t *r_flares;
cvar_t *r_lens;
cvar_t *r_halos;
cvar_t *r_nobind;
cvar_t *r_singleShader;
cvar_t *r_roundImagesDown;
cvar_t *r_colorMipLevels;
cvar_t *r_picmip;
cvar_t *r_nomip;
cvar_t *r_showTris;
cvar_t *r_showIrradianceProbes;
cvar_t *r_showEmissiveLights;
cvar_t *r_showSky;
cvar_t *r_showNormals;
cvar_t *r_finish;
cvar_t *r_clear;
cvar_t *r_textureMode;
cvar_t *r_offsetFactor;
cvar_t *r_offsetUnits;
cvar_t *r_gamma;
cvar_t *r_intensity;
cvar_t *r_lockpvs;
cvar_t *r_noportals;
cvar_t *r_portalOnly;

cvar_t *r_subdivisions;
cvar_t *r_lodCurveError;

cvar_t *r_brightness;
cvar_t *r_mapSaturation;
cvar_t *r_lightmapSaturation;
cvar_t *r_lightmapBoost; // world-lightmap overbright (vanilla-x2 = 4.6 default; live)

cvar_t *r_debugSurface;
cvar_t *r_simpleMipMaps;

cvar_t *r_showImages;
cvar_t *r_defaultImage;

cvar_t *r_ambientScale;
cvar_t *r_directedScale;
cvar_t *r_debugLight;
cvar_t *r_debugSort;
cvar_t *r_printShaders;
cvar_t *r_saveFontData;

cvar_t *r_marksOnTriangleMeshes;

cvar_t *r_gpuDecals;	  // GPU decal projector pass (RB_DrawDecals) on/off
cvar_t *r_atmosphericGPU; // GPU-resident atmospheric weather: 1 = draw, 0 = skip (no weather)
cvar_t *r_particles;	  // GPU particle pass (RB_DrawParticles) on/off

cvar_t *r_aviMotionJpegQuality;
cvar_t *r_screenshotJpegQuality;

static cvar_t *r_maxpolys;
static cvar_t *r_maxpolyverts;
int			   max_polys;
int			   max_polyverts;

#ifdef USE_VULKAN

#include "vk.h"
Vk_Instance vk;
Vk_World	vk_world;

#else

static char gl_extensions[32768];

#define GLE( ret, name, ... ) ret( APIENTRY *q##name )( __VA_ARGS__ );
QGL_Core_PROCS;
QGL_Ext_PROCS;
#undef GLE

typedef struct {
	void	  **symbol;
	const char *name;
} sym_t;

#define GLE( ret, name, ... ) { (void **)&q##name, XSTRING( name ) },
static sym_t core_procs[] = { QGL_Core_PROCS };
static sym_t ext_procs[]  = { QGL_Ext_PROCS };
#undef GLE


/*
==================
R_ResolveSymbols

returns NULL on success or last failed symbol name otherwise
==================
*/
static const char *R_ResolveSymbols( sym_t *syms, int count )
{
	for ( int i = 0; i < count; i++ ) {
		*syms[i].symbol = ri.GL_GetProcAddress( syms[i].name );
		if ( *syms[i].symbol == NULL ) {
			return syms[i].name;
		}
	}
	return NULL;
}


static void R_ClearSymbols( sym_t *syms, int count )
{
	for ( int i = 0; i < count; i++ ) {
		*syms[i].symbol = NULL;
	}
}


static void R_ClearSymTables( void )
{
	R_ClearSymbols( core_procs, ARRAY_LEN( core_procs ) );
	R_ClearSymbols( ext_procs, ARRAY_LEN( ext_procs ) );
}

#endif


// for modular renderer
#ifdef USE_RENDERER_DLOPEN
void QDECL Com_Log_Impl( log_severity_t severity, int channel, const char *fmt, ... )
{
	char	buf[MAXPRINTMSG];
	va_list argptr;
	(void)channel; // renderer DLL routes everything through ri.Log → "renderer"
	va_start( argptr, fmt );
	vsnprintf( buf, sizeof( buf ), fmt, argptr );
	va_end( argptr );
	R_LOG( rch_init, severity, "%s", buf );
}

// Stub for q_shared.c's LOG_CH expansion. The renderer DLL has no access
// to the engine's channel registry; everything is routed through ri.Log to
// the top-level "renderer" channel anyway, so the returned id is unused.
int Log_GetChannel( const char *name )
{
	(void)name;
	return 0;
}

void NORETURN QDECL Com_Terminate( terminationReason_t reason, const char *fmt, ... )
{
	char	buf[MAXPRINTMSG];
	va_list argptr;
	va_start( argptr, fmt );
	vsnprintf( buf, sizeof( buf ), fmt, argptr );
	va_end( argptr );
	ri.Terminate( reason, "%s", buf );
}
#endif


#ifndef USE_VULKAN
/*
** R_HaveExtension
*/
static qboolean R_HaveExtension( const char *ext )
{
	const char *ptr = Q_stristr( gl_extensions, ext );
	if ( ptr == NULL )
		return qfalse;
	ptr += strlen( ext );
	return ( ( *ptr == ' ' ) || ( *ptr == '\0' ) ); // verify its complete string.
}


/*
** R_InitExtensions
*/
static void R_InitExtensions( void )
{
	GLint  max_texture_size = 0;
	float  version;
	size_t len;

	if ( !qglGetString( GL_EXTENSIONS ) ) {
		ri.Terminate( TERM_UNRECOVERABLE,
					  "OpenGL installation is broken. Please fix video drivers and/or restart your system" );
	}

	// get our config strings
	Q_strncpyz( glConfig.vendor_string, (char *)qglGetString( GL_VENDOR ), sizeof( glConfig.vendor_string ) );
	Q_strncpyz( glConfig.renderer_string, (char *)qglGetString( GL_RENDERER ), sizeof( glConfig.renderer_string ) );
	len = strlen( glConfig.renderer_string );
	if ( len && glConfig.renderer_string[len - 1] == '\n' )
		glConfig.renderer_string[len - 1] = '\0';
	Q_strncpyz( glConfig.version_string, (char *)qglGetString( GL_VERSION ), sizeof( glConfig.version_string ) );

	Q_strncpyz( gl_extensions, (char *)qglGetString( GL_EXTENSIONS ), sizeof( gl_extensions ) );
	Q_strncpyz( glConfig.extensions_string, gl_extensions, sizeof( glConfig.extensions_string ) );

	version	   = Q_atof( (const char *)qglGetString( GL_VERSION ) );
	gl_version = (int)( version * 10.001 );

	glConfig.textureCompression = TC_NONE;

	glConfig.textureEnvAddAvailable = qfalse;

	textureFilterAnisotropic = qfalse;
	maxAnisotropy			 = 0;

	qglLockArraysEXT   = NULL;
	qglUnlockArraysEXT = NULL;

	glConfig.numTextureUnits  = 1;
	qglMultiTexCoord2fARB	  = NULL;
	qglActiveTextureARB		  = NULL;
	qglClientActiveTextureARB = NULL;

	gl_clamp_mode = GL_CLAMP; // by default

	// OpenGL driver constants
	qglGetIntegerv( GL_MAX_TEXTURE_SIZE, &max_texture_size );
	glConfig.maxTextureSize = max_texture_size;

	// stubbed or broken drivers may have reported 0...
	if ( glConfig.maxTextureSize <= 0 )
		glConfig.maxTextureSize = 0;
	else if ( glConfig.maxTextureSize > MAX_TEXTURE_SIZE )
		glConfig.maxTextureSize = MAX_TEXTURE_SIZE; // ResampleTexture() relies on that maximum

	if ( !r_allowExtensions->integer ) {
		R_LOG( rch_init, SEV_INFO, "*** IGNORING OPENGL EXTENSIONS ***\n" );
		return;
	}

	R_LOG( rch_init, SEV_INFO, "Initializing OpenGL extensions\n" );

	if ( R_HaveExtension( "GL_EXT_texture_edge_clamp" ) || R_HaveExtension( "GL_SGIS_texture_edge_clamp" ) ) {
		gl_clamp_mode = GL_CLAMP_TO_EDGE;
		R_LOG( rch_init, SEV_INFO, "...using GL_EXT_texture_edge_clamp\n" );
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_EXT_texture_edge_clamp not found\n" );
		R_LOG( rch_init, SEV_WARN, "...Degraded texture support likely!\n" );
	}

	// GL_EXT_texture_compression_s3tc
	if ( R_HaveExtension( "GL_ARB_texture_compression" ) && R_HaveExtension( "GL_EXT_texture_compression_s3tc" ) ) {
		if ( r_ext_compressed_textures->integer ) {
			glConfig.textureCompression = TC_S3TC_ARB;
			R_LOG( rch_init, SEV_INFO, "...using GL_EXT_texture_compression_s3tc\n" );
		} else {
			R_LOG( rch_init, SEV_INFO, "...ignoring GL_EXT_texture_compression_s3tc\n" );
		}
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_EXT_texture_compression_s3tc not found\n" );
	}

	// GL_S3_s3tc
	if ( glConfig.textureCompression == TC_NONE && r_ext_compressed_textures->integer ) {
		if ( R_HaveExtension( "GL_S3_s3tc" ) ) {
			if ( r_ext_compressed_textures->integer ) {
				glConfig.textureCompression = TC_S3TC;
				R_LOG( rch_init, SEV_INFO, "...using GL_S3_s3tc\n" );
			} else {
				glConfig.textureCompression = TC_NONE;
				R_LOG( rch_init, SEV_INFO, "...ignoring GL_S3_s3tc\n" );
			}
		} else {
			R_LOG( rch_init, SEV_INFO, "...GL_S3_s3tc not found\n" );
		}
	}

	// GL_EXT_texture_env_add
	if ( R_HaveExtension( "EXT_texture_env_add" ) ) {
		if ( r_ext_texture_env_add->integer ) {
			glConfig.textureEnvAddAvailable = qtrue;
			R_LOG( rch_init, SEV_INFO, "...using GL_EXT_texture_env_add\n" );
		} else {
			glConfig.textureEnvAddAvailable = qfalse;
			R_LOG( rch_init, SEV_INFO, "...ignoring GL_EXT_texture_env_add\n" );
		}
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_EXT_texture_env_add not found\n" );
	}

	// GL_ARB_multitexture
	if ( R_HaveExtension( "GL_ARB_multitexture" ) ) {
		if ( r_ext_multitexture->integer ) {
			qglMultiTexCoord2fARB	  = ri.GL_GetProcAddress( "glMultiTexCoord2fARB" );
			qglActiveTextureARB		  = ri.GL_GetProcAddress( "glActiveTextureARB" );
			qglClientActiveTextureARB = ri.GL_GetProcAddress( "glClientActiveTextureARB" );

			if ( qglActiveTextureARB && qglClientActiveTextureARB ) {
				GLint textureUnits = 0;

				qglGetIntegerv( GL_MAX_ACTIVE_TEXTURES_ARB, &textureUnits );

				if ( textureUnits > 1 ) {
					GLint max_shader_units = 0;
					GLint max_bind_units   = 0;

					qglGetIntegerv( GL_MAX_TEXTURE_IMAGE_UNITS, &max_shader_units );
					qglGetIntegerv( GL_MAX_COMBINED_TEXTURE_IMAGE_UNITS, &max_bind_units );

					if ( max_bind_units > max_shader_units )
						max_bind_units = max_shader_units;
					if ( max_bind_units > MAX_TEXTURE_UNITS )
						max_bind_units = MAX_TEXTURE_UNITS;

					glConfig.numTextureUnits = MAX( textureUnits, max_bind_units );
					R_LOG( rch_init, SEV_INFO, "...using GL_ARB_multitexture\n" );
				} else {
					qglMultiTexCoord2fARB	  = NULL;
					qglActiveTextureARB		  = NULL;
					qglClientActiveTextureARB = NULL;
					R_LOG( rch_init, SEV_INFO, "...not using GL_ARB_multitexture, < 2 texture units\n" );
				}
			}
		} else {
			R_LOG( rch_init, SEV_INFO, "...ignoring GL_ARB_multitexture\n" );
		}
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_ARB_multitexture not found\n" );
	}

	// GL_EXT_compiled_vertex_array
	if ( R_HaveExtension( "GL_EXT_compiled_vertex_array" ) ) {
		if ( r_ext_compiled_vertex_array->integer ) {
			R_LOG( rch_init, SEV_INFO, "...using GL_EXT_compiled_vertex_array\n" );
			qglLockArraysEXT   = ri.GL_GetProcAddress( "glLockArraysEXT" );
			qglUnlockArraysEXT = ri.GL_GetProcAddress( "glUnlockArraysEXT" );
			if ( !qglLockArraysEXT || !qglUnlockArraysEXT ) {
				ri.Terminate( TERM_UNRECOVERABLE, "bad getprocaddress" );
			}
		} else {
			R_LOG( rch_init, SEV_INFO, "...ignoring GL_EXT_compiled_vertex_array\n" );
		}
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_EXT_compiled_vertex_array not found\n" );
	}

	if ( R_HaveExtension( "GL_EXT_texture_filter_anisotropic" ) ) {
		if ( r_ext_texture_filter_anisotropic->integer ) {
			qglGetIntegerv( GL_MAX_TEXTURE_MAX_ANISOTROPY_EXT, &maxAnisotropy );
			if ( maxAnisotropy <= 0 ) {
				R_LOG( rch_init, SEV_INFO, "...GL_EXT_texture_filter_anisotropic not properly supported!\n" );
				maxAnisotropy = 0;
			} else {
				R_LOG( rch_init, SEV_INFO, "...using GL_EXT_texture_filter_anisotropic (max: %i)\n", maxAnisotropy );
				textureFilterAnisotropic = qtrue;
				maxAnisotropy			 = MIN( r_ext_texture_filter_anisotropic->integer, maxAnisotropy );
			}
		} else {
			R_LOG( rch_init, SEV_INFO, "...ignoring GL_EXT_texture_filter_anisotropic\n" );
		}
	} else {
		R_LOG( rch_init, SEV_INFO, "...GL_EXT_texture_filter_anisotropic not found\n" );
	}
}
#endif


/*
** InitOpenGL
**
** This function is responsible for initializing a valid OpenGL subsystem.  This
** is done by calling VKimp_Init then
** setting variables, checking GL constants, and reporting the gfx system config
** to the user.
*/
static void InitOpenGL( void )
{
	//
	// initialize OS specific portions of the renderer
	//
	// VKimp_Init directly or indirectly references the following cvars:
	//		- r_fullscreen
	//		- r_mode
	//		- r_(color|depth|stencil)bits
	//		- r_ignorehwgamma
	//		- r_gamma
	//

	if ( glConfig.vidWidth == 0 ) {
		if ( !ri.VKimp_Init ) {
			ri.Terminate( TERM_UNRECOVERABLE, "Vulkan interface is not initialized" );
		}

		// This function is responsible for initializing a valid Vulkan subsystem.
		ri.VKimp_Init( &glConfig );

		gls.windowWidth	 = glConfig.vidWidth;
		gls.windowHeight = glConfig.vidHeight;

		gls.captureWidth  = glConfig.vidWidth;
		gls.captureHeight = glConfig.vidHeight;

		ri.CL_SetScaling( 1.0, glConfig.vidWidth, glConfig.vidHeight );

		if ( r_fbo->integer ) {
			if ( r_renderScale->integer ) {
				glConfig.vidWidth  = r_renderWidth->integer;
				glConfig.vidHeight = r_renderHeight->integer;
			}

			/* Screenshot/readback remains in the native presentation domain.
			 * glConfig now owns only the independently scaled 3D extent; binding
			 * capture to it would shrink HUD/menu/console screenshots and undo the
			 * output/render separation at the last step. */
			ri.CL_SetScaling( 1.0, gls.captureWidth, gls.captureHeight );

			if ( r_ext_supersample->integer ) {
				glConfig.vidWidth *= 2;
				glConfig.vidHeight *= 2;
				/* This changes only the internal 3D target. The client restores
				 * HUD/menu/console geometry and DPI from the presentation receipt;
				 * feeding the supersample factor through CL_SetScaling would make
				 * the console the sole UI surface to scale twice. */
			}
		}

		// vk_initialize returns qfalse on a RECOVERABLE init failure (bindless
		// caps decline). The renderer flags re.initFailed inside that path;
		// cl_main reads the flag and advances cl_renderer to the next renderer.
		// Bail out of InitOpenGL without touching the rest of the init chain.
		if ( !vk_initialize() ) {
			return;
		}

		glConfig.deviceSupportsGamma = qfalse;

		ri.GLimp_InitGamma( &glConfig );

		gls.deviceSupportsGamma = glConfig.deviceSupportsGamma;

		if ( r_ignorehwgamma->integer )
			glConfig.deviceSupportsGamma = qfalse;

		// print info
		GfxInfo();

		gls.initTime = ri.Milliseconds();
	}

#ifdef USE_VULKAN
	if ( !vk.active ) {
		// might happen after REF_KEEP_WINDOW
		if ( !vk_initialize() ) {
			// Recoverable caps decline; re.initFailed is set, cl_main will
			// advance cl_renderer. Bail before vk_init_descriptors / the
			// `!vk.active` Terminate below.
			return;
		}
		gls.initTime = ri.Milliseconds();
	}
	if ( vk.active ) {
		vk_init_descriptors();
	} else {
		ri.Terminate( TERM_UNRECOVERABLE, "Recursive error during Vulkan initialization" );
	}
#endif

	// set default state
	GL_SetDefaultState();

	tr.inited = qtrue;
}


/*
==================
GL_CheckErrors
==================
*/
void GL_CheckErrors( void )
{
#ifdef USE_VULKAN
#else
	int			err;
	const char *s;
	char		buf[32];

	err = qglGetError();
	if ( err == GL_NO_ERROR ) {
		return;
	}
	if ( r_ignoreGLErrors->integer ) {
		return;
	}
	switch ( err ) {
	case GL_INVALID_ENUM:
		s = "GL_INVALID_ENUM";
		break;
	case GL_INVALID_VALUE:
		s = "GL_INVALID_VALUE";
		break;
	case GL_INVALID_OPERATION:
		s = "GL_INVALID_OPERATION";
		break;
	case GL_STACK_OVERFLOW:
		s = "GL_STACK_OVERFLOW";
		break;
	case GL_STACK_UNDERFLOW:
		s = "GL_STACK_UNDERFLOW";
		break;
	case GL_OUT_OF_MEMORY:
		s = "GL_OUT_OF_MEMORY";
		break;
	default:
		Com_sprintf( buf, sizeof( buf ), "%i", err );
		s = buf;
		break;
	}

	ri.Terminate( TERM_UNRECOVERABLE, "GL_CheckErrors: %s", s );
#endif
}


/*
==============================================================================

						SCREEN SHOTS

NOTE TTimo
some thoughts about the screenshots system:
screenshots get written in fs_homepath + fs_gamedir
q3now q3 .. base/screenshots/ *.png

one command: "screenshot" (see src/engine/render/frontend/tr_screenshot.c for the
token grammar — png|jpg|bmp|tga|clipboard|silent|levelshot|<filename>)
we use statics to store a count and start writing the first screenshot/screenshot????.tga (.jpg) available
(with FS_FileExists / FS_FOpenFileWrite calls)
FIXME: the statics don't get a reinit between fs_game changes

==============================================================================
*/

/*
==================
RB_ReadPixels

Reads an image but takes care of alignment issues for reading RGB images.

Reads a minimum offset for where the RGB data starts in the image from
integer stored at pointer offset. When the function has returned the actual
offset was written back to address offset. This address will always have an
alignment of packAlign to ensure efficient copying.

Stores the length of padding after a line of pixels to address padlen

Return value must be freed with ri.Hunk_FreeTempMemory()
==================
*/
static byte *RB_ReadPixels( int x, int y, int width, int height, size_t *offset, int *padlen, int lineAlign )
{
#ifdef USE_VULKAN
	byte *buffer, *bufstart;
	int	  bufAlign;
	int	  packAlign = 1;

	int linelen = width * 3;

	bufAlign = MAX( packAlign, 16 ); // for SIMD

	// Allocate a few more bytes so that we can choose an alignment we like
	//buffer = ri.Hunk_AllocateTempMemory(padwidth * height + *offset + bufAlign - 1);
	buffer	 = ri.Hunk_AllocateTempMemory( width * height * 4 + *offset + bufAlign - 1 );
	bufstart = PADP( (intptr_t)buffer + *offset, bufAlign );

	vk_read_pixels( bufstart, width, height );

	*offset = bufstart - buffer;
	*padlen = PAD( linelen, packAlign ) - linelen;

	return buffer;
#else
	byte *buffer, *bufstart;
	int	  padwidth, linelen;
	int	  bufAlign;
	GLint packAlign;

	qglGetIntegerv( GL_PACK_ALIGNMENT, &packAlign );

	linelen = width * 3;

	if ( packAlign < lineAlign )
		padwidth = PAD( linelen, lineAlign );
	else
		padwidth = PAD( linelen, packAlign );

	bufAlign = MAX( packAlign, 16 ); // for SIMD

	// Allocate a few more bytes so that we can choose an alignment we like
	buffer	 = ri.Hunk_AllocateTempMemory( padwidth * height + *offset + bufAlign - 1 );
	bufstart = PADP( (intptr_t)buffer + *offset, bufAlign );

	qglReadPixels( x, y, width, height, GL_RGB, GL_UNSIGNED_BYTE, bufstart );

	*offset = bufstart - buffer;
	*padlen = PAD( linelen, packAlign ) - linelen;

	return buffer;
#endif
}


/*
==================
RB_TakeScreenshot
==================
*/
void RB_TakeScreenshot( int x, int y, int width, int height, const char *fileName )
{
	const int header_size = 18;
	byte	 *allbuf, *buffer;
	byte	 *srcptr, *destptr;
	byte	 *endline, *endmem;
	byte	  temp;
	int		  linelen, padlen;
	size_t	  offset, memcount;

	offset = header_size;
	allbuf = RB_ReadPixels( x, y, width, height, &offset, &padlen, 0 );
	buffer = allbuf + offset - header_size;

	memset( buffer, 0, header_size );
	buffer[2]  = 2; // uncompressed type
	buffer[12] = width & 255;
	buffer[13] = width >> 8;
	buffer[14] = height & 255;
	buffer[15] = height >> 8;
	buffer[16] = 24; // pixel size

	// swap rgb to bgr and remove padding from line endings
	linelen = width * 3;

	srcptr = destptr = allbuf + offset;
	endmem			 = srcptr + ( linelen + padlen ) * height;

	while ( srcptr < endmem ) {
		endline = srcptr + linelen;

		while ( srcptr < endline ) {
			temp	   = srcptr[0];
			*destptr++ = srcptr[2];
			*destptr++ = srcptr[1];
			*destptr++ = temp;

			srcptr += 3;
		}

		// Skip the pad
		srcptr += padlen;
	}

	memcount = linelen * height;

	// gamma correction
	R_GammaCorrect( allbuf + offset, memcount );

	ri.FS_WriteFile( fileName, buffer, memcount + header_size );

	ri.Hunk_FreeTempMemory( allbuf );
}


/*
==================
RB_TakeScreenshotJPEG
==================
*/
void RB_TakeScreenshotJPEG( int x, int y, int width, int height, const char *fileName )
{
	byte  *buffer;
	size_t offset = 0, memcount;
	int	   padlen;

	buffer	 = RB_ReadPixels( x, y, width, height, &offset, &padlen, 0 );
	memcount = ( width * 3 + padlen ) * height;

	// gamma correction
	R_GammaCorrect( buffer + offset, memcount );

	ri.CL_SaveJPG( fileName, r_screenshotJpegQuality->integer, width, height, buffer + offset, padlen );
	ri.Hunk_FreeTempMemory( buffer );
}


static void FillBMPHeader( byte *buffer, int width, int height, int memcount, int header_size )
{
	memset( buffer, 0, header_size );

	// bitmap file header
	buffer[0]	 = 'B';
	buffer[1]	 = 'M';
	int filesize = memcount + header_size;
	buffer[2]	 = ( filesize >> 0 ) & 255;
	buffer[3]	 = ( filesize >> 8 ) & 255;
	buffer[4]	 = ( filesize >> 16 ) & 255;
	buffer[5]	 = ( filesize >> 24 ) & 255;
	buffer[10]	 = header_size; // data offset

	// bitmap info header
	buffer[14] = 40; // size of this header
	buffer[18] = ( width >> 0 ) & 255;
	buffer[19] = ( width >> 8 ) & 255;
	buffer[20] = ( width >> 16 ) & 255;
	buffer[21] = ( width >> 24 ) & 255;

	buffer[22] = ( height >> 0 ) & 255;
	buffer[23] = ( height >> 8 ) & 255;
	buffer[24] = ( height >> 16 ) & 255;
	buffer[25] = ( height >> 24 ) & 255;
	buffer[26] = 1;	 // number of color planes
	buffer[28] = 24; // bpp

	buffer[34] = ( memcount >> 0 ) & 255;
	buffer[35] = ( memcount >> 8 ) & 255;
	buffer[36] = ( memcount >> 16 ) & 255;
	buffer[37] = ( memcount >> 24 ) & 255;
	buffer[38] = 0xC4; // horizontal dpi
	buffer[39] = 0x0E; // horizontal dpi
	buffer[42] = 0xC4; // vertical dpi
	buffer[43] = 0x0E; // vertical dpi
}


/*
==================
RB_TakeScreenshotBMP
==================
*/
void RB_TakeScreenshotBMP( int x, int y, int width, int height, const char *fileName, int clipboardOnly )
{
	byte	 *allbuf;
	byte	 *buffer; // destination buffer
	byte	 *srcptr, *srcline;
	byte	 *destptr, *dstline;
	byte	 *endmem;
	byte	  temp[4];
	size_t	  memcount, offset;
	const int header_size = 54; // bitmapfileheader(14) + bitmapinfoheader(40)
	int		  scanlen, padlen;
	int		  scanpad, len;

	offset = header_size;

	allbuf = RB_ReadPixels( x, y, width, height, &offset, &padlen, 4 );
	buffer = allbuf + offset;

	// scanline length
	scanlen	 = PAD( width * 3, 4 );
	scanpad	 = scanlen - width * 3;
	memcount = scanlen * height;

	// swap rgb to bgr and add line padding
	if ( scanpad == 0 && padlen == 0 ) {
		// fastest case
		srcptr = destptr = allbuf + offset;
		endmem			 = srcptr + scanlen * height;
		while ( srcptr < endmem ) {
			temp[0]	   = srcptr[0];
			destptr[0] = srcptr[2];
			destptr[2] = temp[0];
			destptr += 3;
			srcptr += 3;
		}
	} else {
		// move destination buffer forward if source padding is greater than for BMP
		if ( padlen > scanpad )
			buffer += ( width * 3 + padlen - scanlen ) * height;
		// point on last line
		srcptr	= allbuf + offset + ( height - 1 ) * ( width * 3 + padlen );
		destptr = buffer + ( height - 1 ) * scanlen;
		len		= ( width * 3 - 3 );
		while ( destptr >= buffer ) {
			srcline = srcptr + len;
			dstline = destptr + len;
			while ( srcline >= srcptr ) {
				temp[2]	   = srcline[0];
				temp[1]	   = srcline[1];
				temp[0]	   = srcline[2];
				dstline[0] = temp[0];
				dstline[1] = temp[1];
				dstline[2] = temp[2];
				dstline -= 3;
				srcline -= 3;
			}
			srcptr -= ( width * 3 + padlen );
			destptr -= scanlen;
		}
	}

	// fill this last to avoid data overwrite in case when we're moving destination buffer forward
	FillBMPHeader( buffer - header_size, width, height, memcount, header_size );

	// gamma correction
	R_GammaCorrect( buffer, memcount );

	if ( clipboardOnly ) {
		// copy starting from bitmapinfoheader
		ri.Sys_SetClipboardBitmap( buffer - 40, memcount + 40 );
	} else {
		ri.FS_WriteFile( fileName, buffer - header_size, memcount + header_size );
	}

	ri.Hunk_FreeTempMemory( allbuf );
}


/*
==================
RB_TakeScreenshotPNG

PNG encoder via tr_image_png_write.c. Inputs are the
RB_ReadPixels output convention (bottom-up RGB, no padding). When
clipboardOnly is non-zero, the encoded PNG bytes go to
ri.Sys_SetClipboardImagePNG instead of FS_WriteFile — the cross-platform
clipboard path that lifts the earlier Windows-only restriction.
==================
*/
void RB_TakeScreenshotPNG( int x, int y, int width, int height, const char *fileName, int clipboardOnly )
{
	byte  *allbuf;
	byte  *buffer;
	byte  *pngBytes = NULL;
	int	   pngLen	= 0;
	size_t offset	= 0;
	int	   padlen;

	allbuf = RB_ReadPixels( x, y, width, height, &offset, &padlen, 0 );
	buffer = allbuf + offset;

	// vk_read_pixels produces tightly-packed RGB with no padding; if the
	// GL path ever introduces padding here, compact in-place first.
	if ( padlen != 0 ) {
		byte *src = buffer;
		byte *dst = buffer;
		int	  i;
		for ( i = 0; i < height; i++ ) {
			if ( src != dst )
				memmove( dst, src, width * 3 );
			src += width * 3 + padlen;
			dst += width * 3;
		}
	}

	// gamma correction (matches existing TGA/BMP path)
	R_GammaCorrect( buffer, (size_t)width * 3 * height );

	if ( !clipboardOnly ) {
		R_SaveScreenshotPNG( fileName, buffer, width, height, "vulkan" );
		ri.Hunk_FreeTempMemory( allbuf );
		return;
	}
	if ( !R_EncodeScreenshotPNG( buffer, width, height, "vulkan",
			&pngBytes, &pngLen ) ) {
		R_LOG( rch_cmd, SEV_WARN, "RB_TakeScreenshotPNG: encode failed\n" );
		ri.Hunk_FreeTempMemory( allbuf );
		return;
	}

	ri.Sys_SetClipboardImagePNG( pngBytes, pngLen );

	ri.Free( pngBytes );
	ri.Hunk_FreeTempMemory( allbuf );
}


/*
====================
R_LevelShot

levelshots are specialized 128*128 thumbnails for
the menu system, sampled down from full screen distorted images

Non-static — called by the shared screenshot grammar (src/engine/render/frontend/
tr_screenshot.c) via the R_LevelShot hook.
====================
*/
void R_LevelShot( void )
{
	char   checkname[MAX_OSPATH];
	byte  *buffer;
	byte  *source, *allsource;
	byte  *src, *dst;
	size_t offset = 0;
	int	   padlen;
	int	   x, y;
	int	   r, g, b;
	float  xScale, yScale;
	int	   xx, yy;

	Com_sprintf( checkname, sizeof( checkname ), "levelshots/%s.tga", tr.world->baseName );

	allsource = RB_ReadPixels( 0, 0, gls.captureWidth, gls.captureHeight, &offset, &padlen, 0 );
	source	  = allsource + offset;

	buffer = ri.Hunk_AllocateTempMemory( 128 * 128 * 3 + 18 );
	memset( buffer, 0, 18 );
	buffer[2]  = 2; // uncompressed type
	buffer[12] = 128;
	buffer[14] = 128;
	buffer[16] = 24; // pixel size

	// resample from source — drive the scale and row stride from the SAME
	// dimensions RB_ReadPixels filled (gls.captureWidth/Height), not
	// glConfig.vidWidth/Height: when supersampling / render-scale makes those
	// differ, the old stride read past the captured buffer.
	xScale = gls.captureWidth / 512.0f;
	yScale = gls.captureHeight / 384.0f;
	for ( y = 0; y < 128; y++ ) {
		for ( x = 0; x < 128; x++ ) {
			r = g = b = 0;
			for ( yy = 0; yy < 3; yy++ ) {
				for ( xx = 0; xx < 4; xx++ ) {
					src = source + ( 3 * gls.captureWidth + padlen ) * (int)( ( y * 3 + yy ) * yScale ) +
						  3 * (int)( ( x * 4 + xx ) * xScale );
					r += src[0];
					g += src[1];
					b += src[2];
				}
			}
			dst	   = buffer + 18 + 3 * ( y * 128 + x );
			dst[0] = b / 12;
			dst[1] = g / 12;
			dst[2] = r / 12;
		}
	}

	// gamma correction
	R_GammaCorrect( buffer + 18, 128 * 128 * 3 );

	ri.FS_WriteFile( checkname, buffer, 128 * 128 * 3 + 18 );

	ri.Hunk_FreeTempMemory( buffer );
	ri.Hunk_FreeTempMemory( allsource );

	R_LOG( rch_cmd, SEV_INFO, "Wrote %s\n", checkname );
}


/*
==================
RB_ScheduleScreenshot

Screenshot grammar hook (see src/engine/render/frontend/tr_screenshot.h). The shared
grammar resolves (typeMask, fileName, silent); this schedules the capture
in the Vulkan backend via the screenshotMask model — the actual write
happens at end of RE_EndFrame. Returns qfalse when the screenshot cannot
be taken (minimized with no FBO) or is already scheduled for that format.
==================
*/
qboolean RB_ScheduleScreenshot( int typeMask, const char *fileName, qboolean silent )
{
	if ( ri.CL_IsMinimized() && !RE_CanMinimize() ) {
		R_LOG( rch_cmd, SEV_WARN,
			   "WARNING: unable to take screenshot when minimized because FBO is not available/enabled.\n" );
		return qfalse;
	}

	// already-scheduled gate (per-format)
	if ( backEnd.screenshotMask & ( typeMask & ( SCREENSHOT_TGA | SCREENSHOT_JPG | SCREENSHOT_BMP | SCREENSHOT_PNG ) ) )
		return qfalse;

	backEnd.screenshotMask |= typeMask;
	if ( typeMask & SCREENSHOT_JPG ) {
		backEnd.screenShotJPGsilent = silent;
		Q_strncpyz( backEnd.screenshotJPG, fileName, sizeof( backEnd.screenshotJPG ) );
	} else if ( typeMask & SCREENSHOT_BMP ) {
		backEnd.screenShotBMPsilent = silent;
		Q_strncpyz( backEnd.screenshotBMP, fileName, sizeof( backEnd.screenshotBMP ) );
	} else if ( typeMask & SCREENSHOT_PNG ) {
		backEnd.screenShotPNGsilent = silent;
		Q_strncpyz( backEnd.screenshotPNG, fileName, sizeof( backEnd.screenshotPNG ) );
	} else {
		backEnd.screenShotTGAsilent = silent;
		Q_strncpyz( backEnd.screenshotTGA, fileName, sizeof( backEnd.screenshotTGA ) );
	}
	return qtrue;
}


//============================================================================

/*
==================
RB_TakeVideoFrameCmd
==================
*/
const void *RB_TakeVideoFrameCmd( const void *data )
{
	const videoFrameCommand_t *cmd;
	byte					  *cBuf;
	size_t					   memcount, linelen;
	int						   padwidth, avipadwidth, padlen, avipadlen;
	int						   packAlign;

	cmd = (const videoFrameCommand_t *)data;

#ifdef USE_VULKAN
	packAlign = 1;
#else
	qglGetIntegerv( GL_PACK_ALIGNMENT, &packAlign );
#endif

	linelen = cmd->width * 3;

	// Alignment stuff for glReadPixels
	padwidth = PAD( linelen, packAlign );
	padlen	 = padwidth - linelen;
	// AVI line padding
	avipadwidth = PAD( linelen, AVI_LINE_PADDING );
	avipadlen	= avipadwidth - linelen;

	cBuf = PADP( cmd->captureBuffer, packAlign );

#ifdef USE_VULKAN
	vk_read_pixels( cBuf, cmd->width, cmd->height );
#else
	qglReadPixels( 0, 0, cmd->width, cmd->height, GL_RGB, GL_UNSIGNED_BYTE, cBuf );
#endif

	memcount = padwidth * cmd->height;

	// gamma correction
	R_GammaCorrect( cBuf, memcount );

	if ( cmd->motionJpeg ) {
		memcount = ri.CL_SaveJPGToBuffer( cmd->encodeBuffer, linelen * cmd->height, r_aviMotionJpegQuality->integer,
										  cmd->width, cmd->height, cBuf, padlen );
		ri.CL_WriteAVIVideoFrame( cmd->encodeBuffer, memcount );
	} else {
		byte *lineend, *memend;
		byte *srcptr, *destptr;

		srcptr	= cBuf;
		destptr = cmd->encodeBuffer;
		memend	= srcptr + memcount;

		// swap R and B and remove line paddings
		while ( srcptr < memend ) {
			lineend = srcptr + linelen;
			while ( srcptr < lineend ) {
				*destptr++ = srcptr[2];
				*destptr++ = srcptr[1];
				*destptr++ = srcptr[0];
				srcptr += 3;
			}

			memset( destptr, '\0', avipadlen );
			destptr += avipadlen;

			srcptr += padlen;
		}

		ri.CL_WriteAVIVideoFrame( cmd->encodeBuffer, avipadwidth * cmd->height );
	}

	return (const void *)( cmd + 1 );
}


//============================================================================

/*
** GL_SetDefaultState
*/
static void GL_SetDefaultState( void )
{
#ifdef USE_VULKAN
	GL_TextureMode( r_textureMode->string );

	glState.glStateBits = GLS_DEPTHTEST_DISABLE | GLS_DEPTHMASK_TRUE;
#else
	glState.currenttmu	 = 0;
	glState.currentArray = 0;

	for ( int i = 0; i < MAX_TEXTURE_UNITS; i++ ) {
		glState.currenttextures[i]	 = 0;
		glState.glClientStateBits[i] = 0;
	}

	qglClearDepth( 1.0f );

	qglCullFace( GL_FRONT );
	glState.faceCulling = -1;

	qglColor4f( 1.0f, 1.0f, 1.0f, 1.0f );

	// initialize downstream texture unit if we're running
	// in a multitexture environment
	if ( qglActiveTextureARB ) {
		qglActiveTextureARB( GL_TEXTURE1_ARB );
		GL_TextureMode( r_textureMode->string );
		GL_TexEnv( GL_MODULATE );
		qglDisable( GL_TEXTURE_2D );
		qglDisableClientState( GL_TEXTURE_COORD_ARRAY );
		qglActiveTextureARB( GL_TEXTURE0_ARB );
	}

	qglEnable( GL_TEXTURE_2D );
	GL_TextureMode( r_textureMode->string );
	GL_TexEnv( GL_MODULATE );

	qglShadeModel( GL_SMOOTH );
	qglDepthFunc( GL_LEQUAL );

	// the vertex array is always enabled, but the color and texture
	// arrays are enabled and disabled around the compiled vertex array call
	qglEnableClientState( GL_VERTEX_ARRAY );

	qglDisableClientState( GL_TEXTURE_COORD_ARRAY );
	qglDisableClientState( GL_COLOR_ARRAY );
	qglDisableClientState( GL_NORMAL_ARRAY );

	//
	// make sure our GL state vector is set correctly
	//
	glState.glStateBits = GLS_DEPTHTEST_DISABLE | GLS_DEPTHMASK_TRUE;

	qglPolygonMode( GL_FRONT_AND_BACK, GL_FILL );
	qglDepthMask( GL_TRUE );
	qglDisable( GL_DEPTH_TEST );
	qglEnable( GL_SCISSOR_TEST );
	qglDisable( GL_CULL_FACE );
	qglDisable( GL_BLEND );
#endif
}


/*
================
R_PrintLongString

Workaround for ri.Printf's 1024 characters buffer limit.
================
*/
static void R_PrintLongString( const char *string )
{
	char		buffer[1024];
	const char *p;
	int			size = strlen( string );

	p = string;
	while ( size > 0 ) {
		Q_strncpyz( buffer, p, sizeof( buffer ) );
		R_LOG( rch_init, SEV_DEBUG, "%s", buffer );
		p += 1023;
		size -= 1023;
	}
}


/*
================
GfxInfo

Prints persistent rendering configuration
================
*/
static void GfxInfo( void )
{
	const char *fsstrings[] = { "windowed", "fullscreen" };
	const char *fs;
	int			mode;
#ifdef USE_VULKAN
	R_LOG( rch_init, SEV_INFO, "\n" );
	R_LOG( rch_init, SEV_INFO, "VK_VENDOR: %s\n", glConfig.vendor_string );
	R_LOG( rch_init, SEV_INFO, "VK_RENDERER: %s\n", glConfig.renderer_string );
	R_LOG( rch_init, SEV_INFO, "VK_VERSION: %s\n", glConfig.version_string );

	if ( vk.driverNote[0] != '\0' ) {
		R_LOG( rch_init, SEV_INFO, "%s", vk.driverNote );
	}

	R_LOG( rch_init, SEV_INFO, "\n" );
	R_LOG( rch_init, SEV_INFO, "VK_MAX_TEXTURE_SIZE: %d\n", glConfig.maxTextureSize );
	R_LOG( rch_init, SEV_INFO, "VK_MAX_TEXTURE_UNITS: %d\n", glConfig.numTextureUnits );
#else
	const char *enablestrings[] = { "disabled", "enabled" };

	R_LOG( rch_init, SEV_INFO, "\n" );
	R_LOG( rch_init, SEV_INFO, "GL_VENDOR: %s\n", glConfig.vendor_string );
	R_LOG( rch_init, SEV_INFO, "GL_RENDERER: %s\n", glConfig.renderer_string );
	R_LOG( rch_init, SEV_INFO, "GL_VERSION: %s\n", glConfig.version_string );
	R_LOG( rch_init, SEV_DEBUG, "GL_EXTENSIONS: " );
	R_PrintLongString( glConfig.extensions_string );
	R_LOG( rch_init, SEV_INFO, "\n" );
	R_LOG( rch_init, SEV_INFO, "GL_MAX_TEXTURE_SIZE: %d\n", glConfig.maxTextureSize );
	R_LOG( rch_init, SEV_INFO, "GL_MAX_TEXTURE_UNITS_ARB: %d\n", glConfig.numTextureUnits );
#endif

	R_LOG( rch_init, SEV_INFO, "\n" );
	R_LOG( rch_init, SEV_INFO, "PIXELFORMAT: color(%d-bits) Z(%d-bit) stencil(%d-bits)\n", glConfig.colorBits,
		   glConfig.depthBits, glConfig.stencilBits );
#ifdef USE_VULKAN
	R_LOG( rch_init, SEV_INFO, " presentation: %s\n", vk_format_string( vk.present_format.format ) );
	if ( vk.color_format != vk.present_format.format ) {
		R_LOG( rch_init, SEV_INFO, " color: %s\n", vk_format_string( vk.color_format ) );
	}
	if ( vk.capture_format != vk.present_format.format || vk.capture_format != vk.color_format ) {
		R_LOG( rch_init, SEV_INFO, " capture: %s\n", vk_format_string( vk.capture_format ) );
	}
	R_LOG( rch_init, SEV_INFO, " depth: %s\n", vk_format_string( vk.depth_format ) );

	// HDR pipeline state snapshot (captured during
	// setup_surface_formats + vk_create_attachments). Extends the
	// PIXELFORMAT block above with the full HDR plumbing —
	// requested vs. effective r_hdr, SFLOAT capability, bloom
	// format / pass count.
	R_LOG( rch_init, SEV_INFO, "\n" );
	vk_hdr_state_print();
#endif
	if ( glConfig.isFullscreen ) {
		const char *modefs = ri.Cvar_VariableString( "r_modeFullscreen" );
		if ( *modefs )
			mode = atoi( modefs );
		else
			mode = ri.Cvar_VariableIntegerValue( "r_mode" );
		fs = fsstrings[1];
	} else {
		mode = ri.Cvar_VariableIntegerValue( "r_mode" );
		fs	 = fsstrings[0];
	}

	if ( glConfig.vidWidth != gls.windowWidth || glConfig.vidHeight != gls.windowHeight ) {
		R_LOG( rch_init, SEV_INFO, "RENDER: %d x %d, MODE: %d, %d x %d %s hz:", glConfig.vidWidth, glConfig.vidHeight,
			   mode, gls.windowWidth, gls.windowHeight, fs );
	} else {
		R_LOG( rch_init, SEV_INFO, "MODE: %d, %d x %d %s hz:", mode, gls.windowWidth, gls.windowHeight, fs );
	}

	if ( glConfig.displayFrequency ) {
		R_LOG( rch_init, SEV_INFO, "%d\n", glConfig.displayFrequency );
	} else {
		R_LOG( rch_init, SEV_INFO, "N/A\n" );
	}

#ifndef USE_VULKAN
	R_LOG( rch_init, SEV_INFO, "multitexture: %s\n", enablestrings[qglActiveTextureARB != 0] );
	R_LOG( rch_init, SEV_INFO, "compiled vertex arrays: %s\n", enablestrings[qglLockArraysEXT != 0] );
	R_LOG( rch_init, SEV_INFO, "texenv add: %s\n", enablestrings[glConfig.textureEnvAddAvailable != 0] );
	R_LOG( rch_init, SEV_INFO, "compressed textures: %s\n", enablestrings[glConfig.textureCompression != TC_NONE] );
#endif
}


/*
================
VarInfo

Prints info that may change every R_Init() call
================
*/
static void VarInfo( void )
{
	/* overbright bits removed; r_brightness drives the
	 * pre-tonemap exposure_bias spec constant. Log records hardware-
	 * vs-software gamma path only. */
	if ( glConfig.deviceSupportsGamma ) {
		R_LOG( rch_init, SEV_DEBUG, "GAMMA: hardware path\n" );
	} else {
		R_LOG( rch_init, SEV_DEBUG, "GAMMA: software path\n" );
	}

	R_LOG( rch_init, SEV_INFO, "texturemode: %s\n", r_textureMode->string );
	R_LOG( rch_init, SEV_INFO, "texture bits: %d\n", r_textureBits->integer ? r_textureBits->integer : 32 );
	R_LOG( rch_init, SEV_INFO, "picmip: %d%s\n", r_picmip->integer, r_nomip->integer ? ", worldspawn only" : "" );

#ifdef USE_VULKAN
	if ( r_vertexLight->integer ) {
		R_LOG( rch_init, SEV_INFO, "HACK: using vertex lightmap approximation\n" );
	}
#else
	if ( r_vertexLight->integer || glConfig.hardwareType == GLHW_PERMEDIA2 ) {
		R_LOG( rch_init, SEV_INFO, "HACK: using vertex lightmap approximation\n" );
	} else if ( glConfig.hardwareType == GLHW_RAGEPRO ) {
		R_LOG( rch_init, SEV_INFO, "HACK: ragePro approximations\n" );
	} else if ( glConfig.hardwareType == GLHW_RIVA128 ) {
		R_LOG( rch_init, SEV_INFO, "HACK: riva128 approximations\n" );
	}
#endif
	if ( r_finish->integer ) {
		R_LOG( rch_init, SEV_INFO, "Forcing glFinish\n" );
	}
}


/*
===============
GfxInfo_f
===============
*/
static void GfxInfo_f( void )
{
	GfxInfo();
	VarInfo();
}


#ifdef USE_VULKAN
static void VkInfo_f( void )
{
	R_LOG( rch_init, SEV_INFO, "max_vertex_usage: %iKb\n", (int)( ( vk.stats.vertex_buffer_max + 1023 ) / 1024 ) );
	R_LOG( rch_init, SEV_INFO, "max_push_size: %ib\n", vk.stats.push_size_max );

	R_LOG( rch_init, SEV_INFO, "pipeline handles: %i\n", vk.pipeline_create_count );
	R_LOG( rch_init, SEV_INFO, "pipeline descriptors: %i, base: %i\n", vk.pipelines_count, vk.pipelines_world_base );
}
#endif


/*
===============
RE_SyncRender
===============
*/
static void RE_SyncRender( void )
{
#ifdef USE_VULKAN
	if ( vk.device )
		vk_wait_idle();
#else
	if ( qglFinish && backEnd.doneSurfaces )
		qglFinish();
#endif
}


qboolean R_ShadowDlightActive( void )
{
	// dlight-omni stays its own LATCH sub-toggle: it renders only from `cast` up AND
	// when r_dlightShadows is on, keeping its 6-pass-per-frame cost opt-in.
	if ( !r_shadows->integer )
		return qfalse;
	return ( r_dlightShadows && r_dlightShadows->integer ) ? qtrue : qfalse;
}

/*
===============
R_AntialiasingPlan

Resolves r_aa and the r_temporalInputTest diagnostic into one plan
(render_antialiasing.h, shared by every renderer).  Called per frame from the
SMAA gate and per primary view from the temporal prepare, so it only reads two
cached cvar values.
===============
*/
void R_AntialiasingPlan( renderAntialiasingPlan_t *outPlan )
{
	const renderAntialiasingPlan_t plan = RenderAntialiasing_Resolve( r_aa ? r_aa->integer : RENDER_AA_OFF,
		r_temporalInputTest && r_temporalInputTest->integer ? 1 : 0 );

	if ( outPlan ) {
		*outPlan = plan;
	}
}

int R_AntialiasingSmaaQuality( void )
{
	renderAntialiasingPlan_t plan;
	R_AntialiasingPlan( &plan );
	return plan.smaaQuality;
}

int R_AntialiasingTemporalRequested( void )
{
	renderAntialiasingPlan_t plan;
	R_AntialiasingPlan( &plan );
	return plan.temporalRequested;
}

/*
===============
R_Register
===============
*/
static void R_Register( void )
{
	// the screenshot command + sibling introspection commands
	// (imagelist, testdds, shaderlist, skinlist, modellist, screenshot,
	// gfxinfo, bspdump, vkinfo, ral_textures)
	// were registered here and deregistered in the RE_Shutdown loop, which
	// meant they vanished during the REF_LEVEL_ONLY window of every map
	// transition. They are now registered once per renderer-DLL load via
	// RE_RegisterPersistentCommands (called from GetRefAPI) and deregistered
	// only when the DLL is about to be unloaded (RE_Shutdown's
	// code != REF_LEVEL_ONLY path).

	// Per-build stamp (CVAR_ROM) — this renderer DLL's OWN embedded id/date, read
	// by the engine's `sysinfo` for the renderer row. The DLL is compiled with its
	// own copy of WIRED_BUILD_ID/DATE, so a stale renderer self-reports an older
	// stamp than the engine. ri.Cvar_Get is the renderer→engine cvar route (no ABI
	// change), mirroring how gfxinfo state is surfaced.
	ri.Cvar_Get( "r_buildId", WIRED_BUILD_ID_STR, CVAR_ROM );
	ri.Cvar_Get( "r_buildDate", WIRED_BUILD_DATE, CVAR_ROM );

	//
	// temporary latched variables that can only change over a restart
	//
	r_fullbright = ri.Cvar_Get( "r_fullbright", "0", CVAR_LATCH );
	ri.Cvar_SetDescription( r_fullbright, "Debugging tool to render the entire level without lighting." );

	// r_brightness is the runtime-live user visibility control. RAL derives a
	// bounded exposure trim plus a low-luminance toe curve before tonemapping;
	// it never changes authored light energy. CVG_RENDERER group membership
	// wires it into tr_cmds.c's per-frame check that rebakes the
	// post-process pipeline spec constants on modificationCount change;
	// no vid_restart required.
	//
	// The authored mathematical identity remains 1.0; RAL renderers default to
	// 1.4 as the preferred user-visible shadow/readability calibration. The value
	// remains a continuous scalar and can always be tuned from the console.
	r_brightness = ri.Cvar_Get( "r_brightness", "1.4", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_brightness, "0", "32", CV_FLOAT );
	ri.Cvar_SetDescription( r_brightness, "Continuous user shadow-visibility scalar.\n"
										  "Range 0-32, default 1.4; 1.0 is authored identity.\n"
										  "Fractional values such as 1.4 or 5.2 are preserved;\n"
										  "there are no modes, steps or preset snapping.\n"
										  "The bounded display curve\n"
										  "preserves authored lighting and highlights.\n"
										  "Live: takes effect on next frame via the renderer\n"
										  "post-process pipeline group." );
	ri.Cvar_SetGroup( r_brightness, CVG_RENDERER );

	r_intensity = ri.Cvar_Get( "r_intensity", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_intensity, "1", "255", CV_FLOAT );
	ri.Cvar_SetDescription( r_intensity, "Global texture lighting scale (range 1-255, default 1 = off).\n"
										 "Legacy brighten-only byte-space multiply baked into sRGB texture\n"
										 "bytes at upload (R_LightScaleTexture); not domain-correct as a\n"
										 "linear lighting multiplier — kept as-is for backward compatibility\n"
										 "with user-calibrated values. Vid_restart required." );
	r_singleShader = ri.Cvar_Get( "r_singleShader", "0", CVAR_CHEAT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_singleShader, "Debugging tool that only uses the default shader for all rendering." );
	r_defaultImage = ri.Cvar_Get( "r_defaultImage", "", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription(
		r_defaultImage,
		"Replace default (missing) image texture by either exact file or solid #rgb|#rrggbb background color." );

	r_simpleMipMaps = ri.Cvar_Get( "r_simpleMipMaps", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_simpleMipMaps, "Whether or not to use a simple mipmapping algorithm or a more correct "
											 "one:\n 0: off (proper linear filter)\n 1: on (for slower machines)" );
	r_vertexLight = ri.Cvar_Get( "r_vertexLight", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_SetDescription( r_vertexLight,
							"Set to 1 to use vertex light instead of lightmaps, collapse all multi-stage shaders into "
							"single-stage ones, might cause rendering artifacts." );

	r_picmip = ri.Cvar_Get( "r_picmip", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_CheckRange( r_picmip, "0", "16", CV_INTEGER );
	ri.Cvar_SetDescription( r_picmip, "Set texture quality, lower is better." );

	r_nomip = ri.Cvar_Get( "r_nomip", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_CheckRange( r_nomip, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_nomip, "Apply picmip only on worldspawn textures." );

	r_neatsky = ri.Cvar_Get( "r_neatsky", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_SetDescription( r_neatsky, "Disables texture mipping for skies." );
	r_roundImagesDown = ri.Cvar_Get( "r_roundImagesDown", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_roundImagesDown, "When images are scaled, round images down instead of up." );
	r_colorMipLevels = ri.Cvar_Get( "r_colorMipLevels", "0", CVAR_LATCH );
	ri.Cvar_SetDescription(
		r_colorMipLevels,
		"Debugging tool to artificially color different mipmap levels so that they are more apparent." );
	r_detailTextures = ri.Cvar_Get( "r_detailtextures", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_detailTextures, "Enables usage of shader stages flagged as detail." );
	r_textureBits = ri.Cvar_Get( "r_textureBits", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_textureBits, "Number of texture bits per texture." );

	// r_useRALTextures / r_useRALBuffers /
	// r_useRALPipelines retired; RAL backend is unconditional now
	// (the swapchain itself is a RAL consumer).

	r_mergeLightmaps = ri.Cvar_Get( "r_mergeLightmaps", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_mergeLightmaps, "Merge built-in small lightmaps into bigger lightmaps (atlases)." );

	// lightmap atlas optimization alias. In the Vulkan renderer the atlas
	// is already implemented by R_LoadMergedLightmaps() in tr_map.c,
	// but we expose r_lightmapAtlas as an alias so the cvar name matches
	// CNQ3 and the GL1 renderer. Both cvars must be non-zero for the
	// atlas pack to be built. Vulkan descriptor sets still benefit from
	// fewer image views, so leave this on by default.
	r_lightmapAtlas = ri.Cvar_Get( "r_lightmapAtlas", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_lightmapAtlas, "Pack individual BSP lightmaps into larger atlas textures.\n"
											 " 1: pack into atlases (default, fewer image/descriptor allocations)\n"
											 " 0: one image per lightmap (legacy behaviour)\n"
											 " Works together with r_mergeLightmaps." );

	// cap presentation while map is loading to reduce CPU/GPU contention
	// with BSP parse, lightmap upload, shader compile.
	r_loadingFpsCap = ri.Cvar_Get( "r_loadingFpsCap", "10", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_loadingFpsCap, "0", "60", CV_INTEGER );
	ri.Cvar_SetDescription( r_loadingFpsCap, "Maximum render backend frames per second while loading a map.\n"
											 " 0: no cap (legacy behaviour)\n"
											 " 1-60: cap presentation to this rate. Default 10." );
#if defined( USE_VULKAN ) && defined( USE_VBO )
	r_vbo = ri.Cvar_Get( "r_vbo", "1", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_SetDescription( r_vbo, "Use Vertex Buffer Objects to cache static map geometry, may improve FPS on modern "
								   "GPUs, increases memory usage by 15-30MB (map-dependent)." );
#endif

	// r_mapSaturation is baked into world texture pixel data and
	// fog vertex colors at BSP load (R_FindImageFile, R_LoadFogs).
	// Lightmaps are NOT affected — see r_lightmapSaturation.
	// Vid_restart required.
	r_mapSaturation = ri.Cvar_Get( "r_mapSaturation", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_mapSaturation, "0", "2", CV_FLOAT );
	ri.Cvar_SetDescription( r_mapSaturation, "World texture and fog saturation multiplier baked\n"
											 "into pixel data at BSP load. Range 0.0-2.0,\n"
											 "default 1.0.\n"
											 "  0.0 = grayscale\n"
											 "  1.0 = full color (identity)\n"
											 "  2.0 = super-saturated (clamps on 8-bit)\n"
											 "Vid_restart required. Independent of\n"
											 "r_lightmapSaturation and r_saturation." );

	// r_lightmapSaturation is baked into lightmap pixel data at BSP
	// load (R_ColorShiftLightingBytes). World textures and fog are
	// NOT affected — see r_mapSaturation. Vid_restart required.
	r_lightmapSaturation = ri.Cvar_Get( "r_lightmapSaturation", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_lightmapSaturation, "0", "2", CV_FLOAT );
	ri.Cvar_SetDescription( r_lightmapSaturation, "Lightmap saturation multiplier baked into pixel\n"
												  "data at BSP load. Range 0.0-2.0, default 1.0.\n"
												  "  0.0 = grayscale\n"
												  "  1.0 = full color (identity)\n"
												  "  2.0 = super-saturated (clamps on 8-bit)\n"
												  "Vid_restart required. Independent of\n"
												  "r_mapSaturation and r_saturation." );

	// World-lightmap overbright. The base-pass world shader boosts the lightmap
	// operand in LINEAR space, then applies vanilla's hue-preserving peak
	// normalization before combining it with diffuse. Vanilla Quake 3
	// applied its overbright (×2, or ×4 with r_overBrightBits) in GAMMA space,
	// which — because the value is sRGB-encoded for display afterwards — yields a
	// LARGER effective brightening than the same factor applied in linear space:
	// a linear ×N reads as N^(1/2.2) at display. So matching vanilla's gamma-space
	// ×2 needs a linear boost of 2^2.2 ≈ 4.6 (the default); a linear 2.0 would only
	// reach 2^(1/2.2) ≈ 1.37× and leaves the world ~1.46× darker than vanilla.
	// Fed live to the world shader via the per-draw set-0 UBO (NOT a spec constant),
	// so a runtime change takes effect next frame with no pipeline rebuild.
	//   4.6  = vanilla ×2 (default)
	//   ~21  = vanilla ×4 (r_overBrightBits 2; usually too hot)
	r_lightmapBoost = ri.Cvar_Get( "r_lightmapBoost", "4.6", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lightmapBoost, "1", "24", CV_FLOAT );
	ri.Cvar_SetDescription( r_lightmapBoost, "World-lightmap overbright (linear-domain equivalent of vanilla\n"
											 "overbright-bits). Boosts the LDR lightmap with hue-preserving saturation.\n"
											 "  4.6  = vanilla ×2 (default; 2^2.2 — matches vanilla brightness)\n"
											 "  ~21  = vanilla ×4 (usually too hot)\n"
											 "  2.0  = the old under-brightened value (~1.46× darker than vanilla)\n"
											 "Range 1.0-24.0. Requires \\r_fbo 1. Live: takes effect next frame." );

	r_subdivisions = ri.Cvar_Get( "r_subdivisions", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_subdivisions, "Distance to subdivide bezier curved surfaces. Higher values mean less "
											"subdivision and less geometric complexity." );

	r_maxpolys = ri.Cvar_Get( "r_maxpolys", XSTRING( MAX_POLYS ), CVAR_LATCH );
	// Bound the upper end (and forbid <= 0): these feed sizeof(srfPoly_t)*max_polys
	// + sizeof(polyVert_t)*max_polyverts in R_Init; an unclamped huge/negative
	// value overflows that multiply or requests an absurd allocation.
	ri.Cvar_CheckRange( r_maxpolys, XSTRING( MAX_POLYS ), "262144", CV_INTEGER );
	ri.Cvar_SetDescription( r_maxpolys, "Maximum number of polygons to draw in a scene." );
	r_maxpolyverts = ri.Cvar_Get( "r_maxpolyverts", XSTRING( MAX_POLYVERTS ), CVAR_LATCH );
	ri.Cvar_CheckRange( r_maxpolyverts, XSTRING( MAX_POLYVERTS ), "1048576", CV_INTEGER );
	ri.Cvar_SetDescription( r_maxpolyverts, "Maximum number of polygon vertices to draw in a scene." );

	//
	// archived variables that can change at any time
	//
	r_lodCurveError = ri.Cvar_Get( "r_lodCurveError", "250", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lodCurveError, "-1", "8192", CV_FLOAT );
	ri.Cvar_SetDescription(
		r_lodCurveError,
		"Level of detail error on curved surface grids. Higher values result in better quality at a distance." );
	r_lodbias = ri.Cvar_Get( "r_lodbias", "-2", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_lodbias, "Sets the level of detail of in-game models:\n -2: Ultra (further delays LOD transition in the "
				   "distance)\n -1: Very High (delays LOD transition in the distance)\n 0: High\n 1: Medium\n 2: Low" );
	r_flares = ri.Cvar_Get( "r_flares", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_flares, "Enables halo effects on light sources." );
	r_lens = ri.Cvar_Get( "r_lens", "1", CVAR_ARCHIVE | CVAR_NODEFAULT ); // default 1 (user decision 2026-09-13): cinematic lens flares depend on the oracle
	ri.Cvar_CheckRange( r_lens, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_lens, "Depth-sampled lens occlusion oracle for flares (replaces the per-flare dot-probe "
									"with a smooth N-tap visibility). Requires r_fbo 1 + r_flares 1." );
	r_halos = ri.Cvar_Get( "r_halos", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_halos, "Enables direction-independent halo glows on lights, independent of r_flares surface flares." );
	r_znear = ri.Cvar_Get( "r_znear", "4", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_znear, "0.001", "200", CV_FLOAT );
	ri.Cvar_SetDescription( r_znear, "Viewport distance from view origin (how close objects can be to the player "
									 "before they're clipped out of the scene)." );
	r_zproj = ri.Cvar_Get( "r_zproj", "64", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_zproj, "Projected viewport frustum." );
	r_stereoSeparation = ri.Cvar_Get( "r_stereoSeparation", "64", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_stereoSeparation,
		"Control eye separation. Resulting separation is \\r_zproj divided by this value in standard units." );
	r_ignoreGLErrors = ri.Cvar_Get( "r_ignoreGLErrors", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_ignoreGLErrors, "Ignore OpenGL errors." );
	r_teleporterFlash = ri.Cvar_Get( "r_teleporterFlash", "1", CVAR_ARCHIVE );
	ri.Cvar_SetDescription( r_teleporterFlash,
							"Show a white screen instead of a black screen when being teleported in hyperspace." );
	r_fastsky = ri.Cvar_Get( "r_fastsky", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_fastsky, "Draw flat colored skies." );
	// sky renders by default (modernized-experience default),
	// uniformly across Q1 (RB_StageIteratorGeneric SURF_SKY path) and Q3
	// (RB_StageIteratorSky). 0 disables sky on all maps.
	r_drawSky = ri.Cvar_Get( "r_drawSky", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_drawSky, "Draw skies (0 disables the sky pass on all maps)." );
	// sun disc renders by default wherever sky renders.
	// tr.sunDirection comes from the BSP (`sun` keyword on Q3) or the Q1
	// per-sky table; 0 disables the disc on all maps.
	r_drawSun = ri.Cvar_Get( "r_drawSun", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_drawSun, "Draw sun shader in skies." );
	// Shared RAL control (render_dynamic_light_control.h): 0 = off, 1 = per-pixel GPU
	// dynamic lights on world and models. The older 3-value form (1 = world only, 2 = world +
	// models) is gone; 1 now means what 2 meant, the CPU vertex-lit model tier no longer exists.
	r_dynamiclight = wired_render_dynamic_light_register( &ri, &r_dynamiclightStandalone );
	wired_light_controls_register( &wired_vk_light_controls, &ri );
	r_dlightBacks = ri.Cvar_Get( "r_dlightBacks", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_dlightBacks,
		"Whether or not dynamic lights should light up back-face culled geometry, affects only VQ3 dynamic lights." );
	r_finish = ri.Cvar_Get( "r_finish", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_finish, "Force a glFinish call after rendering a scene." );
	r_textureMode = ri.Cvar_Get( "r_textureMode", WIRED_TEXTURE_MODE_DEFAULT, CVAR_ARCHIVE );
	ri.Cvar_SetDescription(
		r_textureMode,
		"Texture interpolation mode:\n GL_NEAREST: Nearest neighbor interpolation and will therefore appear similar to "
		"Quake II except with the added colored lighting\n GL_LINEAR: Linear interpolation and will appear to blend in "
		"objects that are closer than the resolution that the textures are set as\n GL_NEAREST_MIPMAP_NEAREST: Nearest "
		"neighbor interpolation with mipmapping for bilinear hardware, mipmapping will blend objects that are farther "
		"away than the resolution that they are set as\n GL_LINEAR_MIPMAP_NEAREST: Linear interpolation with "
		"mipmapping for bilinear hardware\n GL_NEAREST_MIPMAP_LINEAR: Nearest neighbor interpolation with mipmapping "
		"for trilinear hardware\n GL_LINEAR_MIPMAP_LINEAR: Linear interpolation with mipmapping for trilinear "
		"hardware" );
	ri.Cvar_SetGroup( r_textureMode, CVG_RENDERER );
	r_gamma = ri.Cvar_Get( "r_gamma", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_gamma, "0.5", "3", CV_FLOAT );
	ri.Cvar_SetDescription( r_gamma, "Gamma correction factor." );
	ri.Cvar_SetGroup( r_gamma, CVG_RENDERER );
	r_facePlaneCull = ri.Cvar_Get( "r_facePlaneCull", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_facePlaneCull, "Enables culling of planar surfaces with back side test." );

	r_ambientScale = ri.Cvar_Get( "r_ambientScale", "0.6", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_ambientScale, "Light grid ambient light scaling on entity models." );
	r_directedScale = ri.Cvar_Get( "r_directedScale", "1", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_directedScale, "Light grid direct light scaling on entity models." );

	//r_anaglyphMode = ri.Cvar_Get( "r_anaglyphMode", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	//ri.Cvar_SetDescription( r_anaglyphMode, "Enable rendering of anaglyph images. Valid options for 3D glasses types:\n 0: Disabled\n 1: Red-cyan\n 2: Red-blue\n 3: Red-green\n 4: Green-magenta" );

	// r_saturation drives the post-process saturation multiplier
	// (tonemap.frag spec constant id 2). Range [0, 2]; 1.0 is
	// identity. Below 1.0 desaturates toward grey; above 1.0
	// super-saturates. Live: takes effect on next frame via CVG_RENDERER
	// group rebake.
	// applied POST-tonemap (display domain), so the
	// multiplier is perceptual — 1.0 is the identity regardless of input
	// domain; verified correct for the linear pipeline. No retune.
	r_saturation = ri.Cvar_Get( "r_saturation", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_saturation, "0", "2", CV_FLOAT );
	ri.Cvar_SetDescription( r_saturation, "Post-process saturation multiplier.\n"
										  "Range 0.0-2.0, default 1.0.\n"
										  "  0.0 = grayscale\n"
										  "  1.0 = full color (identity)\n"
										  "  2.0 = super-saturated (may clamp on 8-bit)\n"
										  "Requires r_fbo 1. Live: takes effect on next frame." );
	ri.Cvar_SetGroup( r_saturation, CVG_RENDERER );

	r_dither = ri.Cvar_Get( "r_dither", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_dither, "0", "2", CV_INTEGER );
	ri.Cvar_SetDescription( r_dither,
							"Set dithering mode:\n 0 - disabled\n 1 - ordered\n 2 - blue-noise\nRequires " S_COLOR_CYAN
							"\\r_fbo 1." );

	// Chromatic aberration (lens fringe) strength, 0..1. Opt-in stylistic effect;
	// default 0 = off (zero cost, byte-identical) to keep competitive readability.
	r_chromaticAberration = ri.Cvar_Get( "r_chromaticAberration", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_chromaticAberration, "0", "1", CV_FLOAT );
	ri.Cvar_SetDescription(
		r_chromaticAberration,
		"Chromatic aberration (radial R/G/B lens fringe) strength, 0..1.\n 0 - off\nRequires " S_COLOR_CYAN
		"\\r_fbo 1." );
	ri.Cvar_SetGroup( r_chromaticAberration, CVG_RENDERER );

#if FEAT_DEPTH_CLAMP
	r_depthClamp = ri.Cvar_Get( "r_depthClamp", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_depthClamp, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_depthClamp,
							"Disable near-plane vertex clipping. Prevents seeing through objects at high FOV." );
#endif
	ri.Cvar_SetGroup( r_dither, CVG_RENDERER );

	r_presentBits = ri.Cvar_Get( "r_presentBits", "24", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_presentBits, "16", "30", CV_INTEGER );
	ri.Cvar_SetDescription( r_presentBits,
							"Select color bits used for presentation surfaces\nRequires " S_COLOR_CYAN "\\r_fbo 1." );

	//
	// temporary variables that can change at any time
	//
	r_showImages = ri.Cvar_Get( "r_showImages", "0", CVAR_TEMP );
	ri.Cvar_SetDescription( r_showImages,
							"Draw all images currently loaded into memory:\n 0: Disabled\n 1: Show images set to "
							"uniform size\n 2: Show images with scaled relative to largest image" );

	// r_layoutDump — visual-regression instrumentation hook. The renderer
	// does not consume this; it is registered here for global visibility so
	// the client-side Wired UI snapshot writer (cl_wired_layout_dump.c) can read
	// it. When non-zero, every completed Clay layout appends each named item's
	// rendered pixel rect + authored colours to layoutdump.jsonl (in the
	// process working directory). Consumed by tools/visual_regression.
	ri.Cvar_SetDescription(
		ri.Cvar_Get( "r_layoutDump", "0", CVAR_TEMP ),
		"Visual-regression instrumentation: when non-zero, the Wired UI Clay pass appends each named item's rendered "
		"rect + authored colours to layoutdump.jsonl (working directory) every frame. 0 = disabled." );

	r_debugLight = ri.Cvar_Get( "r_debugLight", "0", CVAR_TEMP );
	ri.Cvar_SetDescription( r_debugLight, "Debugging tool to print ambient and directed lighting information." );
	r_debugSort = ri.Cvar_Get( "r_debugSort", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription(
		r_debugSort,
		"Debugging tool to filter out shaders with depth sorting order values higher than the set value." );
	r_printShaders = ri.Cvar_Get( "r_printShaders", "0", 0 );
	ri.Cvar_SetDescription( r_printShaders, "Debugging tool to print on console of the number of shaders used." );
	r_saveFontData = ri.Cvar_Get( "r_saveFontData", "0", 0 );

	r_nocurves = ri.Cvar_Get( "r_nocurves", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_nocurves, "Set to 1 to disable drawing world bezier curves. Set to 0 to enable." );
	r_drawWorld = ri.Cvar_Get( "r_drawWorld", "1", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_drawWorld, "Set to 0 to disable drawing the world. Set to 1 to enable." );
	r_lightmap = ri.Cvar_Get( "r_lightmap", "0", 0 );
	ri.Cvar_SetDescription( r_lightmap, "Show only lightmaps on all world surfaces." );
	r_portalOnly = ri.Cvar_Get( "r_portalOnly", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_portalOnly, "Set to 1 to render only first portal view if it is present on the scene." );

	r_flareSize = ri.Cvar_Get( "r_flareSize", "22", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_flareSize, "Radius of light flares. Requires \\r_flares 1." );
	ri.Cvar_CheckRange( r_flareSize, "1", "40", CV_FLOAT );

	r_flareFade = ri.Cvar_Get( "r_flareFade", "10", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_flareFade, "Distance to fade out light flares. Requires \\r_flares 1." );
	r_flareCoeff = ri.Cvar_Get( "r_flareCoeff", "150", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_flareCoeff, "0.1", NULL, CV_FLOAT );
	ri.Cvar_SetDescription( r_flareCoeff,
							"Coefficient for the light flare intensity falloff function. Requires \\r_flares 1." );
	r_flareTarget = ri.Cvar_Get( "r_flareTarget", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_flareTarget, "0.1", "4.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_flareTarget,
							"Exposure-invariant target brightness for light flares — the flare reads at a fixed "
							"display brightness regardless of auto-exposure. Requires \\r_flares 1." );

	/* c2-shadertime-pin — dev-only override of wall-clock-driven shader
	 * animation time, used to make C2 captures deterministic. Pinning
	 * tr.refdef.{time,floatTime} to a fixed value freezes the input to
	 * tess.shaderTime / EvalWaveForm / R_NoiseGet4f / deform evaluation
	 * → wave-driven emissive surfaces sit at a fixed animation phase
	 * across launches. CVAR_CHEAT (dev-only, non-archive), default 0.0
	 * (= disabled = today's behaviour). The C2 smoke harness sets it
	 * via `+set r_pinShaderTime 1.0`. */
	r_pinShaderTime = ri.Cvar_Get( "r_pinShaderTime", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription(
		r_pinShaderTime, "Dev/C2-smoke only: pin shader animation time (seconds) for deterministic captures. 0 = off "
						 "(default, wall-clock-driven gameplay). Non-zero = pin tr.refdef.floatTime to this value." );

	r_useGlFog = ri.Cvar_Get( "r_useGlFog", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_useGlFog, "Enable advanced linear/exp/exp2 fog for explicitly typed map fog volumes." );
	r_defaultFogParmsType = ri.Cvar_Get( "r_defaultFogParmsType", "-1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_defaultFogParmsType,
		"Advanced fog fallback for untyped map fog volumes: -1=classic fogCollapse, 0=linear, 1=exp, 2=exp2." );
	ri.Cvar_CheckRange( r_defaultFogParmsType, "-1", "2", CV_INTEGER );
	r_globalLinearFogDrawSky = ri.Cvar_Get( "r_globalLinearFogDrawSky", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_globalLinearFogDrawSky,
							"Draw sky surfaces through linear global fog (Spearmint compat)." );

	r_skipBackEnd = ri.Cvar_Get( "r_skipBackEnd", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_skipBackEnd, "Skips loading rendering backend." );

	r_lodscale = ri.Cvar_Get( "r_lodscale", "5", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_lodscale, "Set scale for level of detail adjustment." );
	r_norefresh = ri.Cvar_Get( "r_norefresh", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_norefresh, "Bypasses refreshing of the rendered scene." );
	r_drawEntities = ri.Cvar_Get( "r_drawEntities", "1", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_drawEntities, "Draw all world entities." );
	r_nocull = ri.Cvar_Get( "r_nocull", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_nocull, "Draw all culled objects." );
	r_gpuBatchDecomp = ri.Cvar_Get( "r_gpuBatchDecomp", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_SetDescription( r_gpuBatchDecomp,
							"1 = drive the VBO-eligible world draw from a host frame-current cull re-derivation (CPU "
							"per-surface recursion retired); 0 = CPU recursion (default)." );
	r_novis = ri.Cvar_Get( "r_novis", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_novis, "Disables usage of PVS." );
	r_showCluster = ri.Cvar_Get( "r_showCluster", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_showCluster, "Shows current cluster index." );
	r_speeds = ri.Cvar_Get( "r_speeds", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription(
		r_speeds, "Prints renderer debugging stats:\n 0: Disabled\n 1: Backend BSP\n 2: Frontend grid "
				  "culling\n 3: Current view cluster index\n 4: Dynamic lighting\n 5: zFar clipping\n 6: Flares"
				  "\n 7: GPU particles/atmosphere\n 8: 2D batches (white/MSDF/interleave)" );
	r_gpuSpeeds = ri.Cvar_Get( "r_gpuSpeeds", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_gpuSpeeds, "Per-pass GPU timestamp report.\n 0: off\n 1: 200-frame averages\n N(>=2): "
										 "only frames where total GPU time >= N ms" );
	// Profiling instrumentation is local and frame-byte-inert; unlike visual cheat
	// cvars it must survive normal local-server map startup so a capture can be
	// armed without enabling gameplay cheats. Default remains off.
	r_profileMarkers = ri.Cvar_Get( "r_profileMarkers", "0", 0 );
	ri.Cvar_CheckRange( r_profileMarkers, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription(
		r_profileMarkers, "Emit semantic RAL dynamic-rendering GPU debug labels when Vulkan debug-utils is available.\n"
						  " 0: off (default)\n 1: on\n"
						  "Use `ral_dump live markers` for a one-frame backend receipt." );
	wired_renderer_fixtures_register_cvars();
	r_temporalInputTest = ri.Cvar_Get( "r_temporalInputTest", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_temporalInputTest, "0", "2", CV_INTEGER );
	ri.Cvar_SetDescription( r_temporalInputTest,
							"Developer diagnostic that forces the temporal (TAA) path on regardless of r_aa.\n"
							"Players should use r_aa 1 (TAA) instead.\n"
							" 0: temporal path follows r_aa (default)\n"
							" 1: primary world views run the temporal path (jitter, history and resolve)\n"
							" 2: same temporal path, but force-defer ATEST draws as a measurement baseline\n"
							"Use `ral_dump live temporal` for the latest committed receipt." );
	r_vkDebugTiming = ri.Cvar_Get( "r_vkDebugTiming", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_vkDebugTiming, "Print Vulkan host-side timing averages every 200 frames.\n 0: off\n 1: "
											 "on (fence, acquire, submit, present, draw calls, pipeline binds)" );
	r_frameSpikeUs = ri.Cvar_Get( "r_frameSpikeUs", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_frameSpikeUs,
							"Per-frame host-side stage-timing report (CPU side of the Vulkan pipeline).\n 0: off\n "
							"N>0: print stage breakdown for each frame whose total host time >= N us\n Recommended: "
							"12000 (>12ms is a perceptible spike at 120Hz)" );
	r_debugSurface = ri.Cvar_Get( "r_debugSurface", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_debugSurface, "Backend visual debugging tool for bezier mesh surfaces." );
	r_nobind = ri.Cvar_Get( "r_nobind", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_nobind, "Backend debugging tool: Disables texture binding." );
	r_showTris = ri.Cvar_Get( "r_showTris", "0", CVAR_CHEAT );
	r_showIrradianceProbes = ri.Cvar_Get( "r_showIrradianceProbes", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_showIrradianceProbes,
		"Draw local-SH probe cells and contributors: cyan cell edges, red invalid probes, "
		"L0-colored valid probes, and marker size proportional to selected weight." );
	r_showEmissiveLights = ri.Cvar_Get( "r_showEmissiveLights", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_showEmissiveLights,
		"Draw authored emissive-light authority: radiance-colored source bounds and proxies, "
		"axis influence extents, shadow-priority marker size, magenta changed routes, and red rejected routes." );
	ri.Cvar_SetDescription( r_showTris, "Debugging tool: Wireframe rendering of polygon triangles in the world." );
	r_showNormals = ri.Cvar_Get( "r_showNormals", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_showNormals, "Debugging tool: Show wireframe surface normals." );
	r_clear = ri.Cvar_Get( "r_clear", "0", 0 );
	ri.Cvar_SetDescription( r_clear, "Forces screen buffer clearing every frame, removing any hall of mirrors effect "
									 "in void.\n Use \\r_clearColor to set color." );
	r_offsetFactor = ri.Cvar_Get( "r_offsetFactor", "-2", CVAR_CHEAT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_offsetFactor, "Offset factor for shaders with polygonOffset stages." );
	r_offsetUnits = ri.Cvar_Get( "r_offsetunits", "-1", CVAR_CHEAT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_offsetUnits, "Offset units for shaders with polygonOffset stages." );
	r_drawBuffer = ri.Cvar_Get( "r_drawBuffer", "GL_BACK", CVAR_CHEAT );
	ri.Cvar_SetDescription( r_drawBuffer, "Sets which frame buffer to draw into." );
	r_lockpvs = ri.Cvar_Get( "r_lockpvs", "0", CVAR_CHEAT );
	ri.Cvar_SetDescription(
		r_lockpvs,
		"Debugging tool: Locks to current potentially visible set. Useful for testing vis-culling in maps." );
	r_noportals = ri.Cvar_Get( "r_noportals", "0", 0 );
	ri.Cvar_SetDescription( r_noportals, "Disables in-game portals, valid values: 0: Portals enabled\n 1: Portals "
										 "disabled\n 2: Portals and mirrors disabled" );
	r_shadows = ri.Cvar_Get( "r_shadows", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_shadows, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_shadows, "Sun-driven cascaded shadow map with PCF filtering: 0 = off, 1 = cast\n"
									   " (directional CSM sun-cast; + dlight-omni if \\r_dlightShadows). Requires\n"
									   " \\r_fbo 1. Takes effect on the next frame." );
	ri.Cvar_SetGroup( r_shadows, CVG_RENDERER );

	r_marksOnTriangleMeshes = ri.Cvar_Get( "r_marksOnTriangleMeshes", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_marksOnTriangleMeshes, "Enables impact marks on triangle mesh surfaces (ie: MD3 models.) "
													 "Requires impact marks to be enabled in the game code." );

	r_gpuDecals = ri.Cvar_Get( "r_gpuDecals", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_gpuDecals, "Draw the GPU decal ring as surface-aligned projector quads in the main pass. "
										 "With the ring empty (normal play) this is byte-identical to off." );

	r_atmosphericGPU = ri.Cvar_Get( "r_atmosphericGPU", "1", CVAR_ARCHIVE );
	ri.Cvar_SetDescription(
		r_atmosphericGPU,
		"GPU-resident atmospheric weather (rain/snow): 1 = draw the GPU compute pool (spawn/integrate/collide/draw on "
		"the GPU), 0 = skip it (no weather rendered). Gates the renderer's atmospheric compute + draw." );

	r_particles = ri.Cvar_Get( "r_particles", "1", CVAR_ARCHIVE );
	ri.Cvar_SetDescription( r_particles,
							"Draw the GPU particle pass (RB_DrawParticles). Also registers particles as a scene-depth "
							"consumer so the soft-particle depth fade has a fresh depth copy." );

	r_aviMotionJpegQuality = ri.Cvar_Get( "r_aviMotionJpegQuality", "100", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_aviMotionJpegQuality,
							"Controls quality of Jpeg video capture when \\cl_aviMotionJpeg 1." );
	r_screenshotJpegQuality = ri.Cvar_Get( "r_screenshotJpegQuality", "100", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_screenshotJpegQuality,
							"Controls quality of Jpeg screenshots when using screenshotJpeg." );

	// Block 3 (colour closure): bloom-extract is now a soft knee in
	// bloom.frag — extraction = `max(metric(base) - threshold, 0)`
	// (over-threshold *excess*, not the full pixel) across all three
	// threshold modes. The default rebases to 0.32 (≈ sRGBToLinear(0.6),
	// the pre-linear-pipeline 0.6 cutoff in linear radiance): low-radiance
	// pixels contribute nothing, mid-bright surfaces contribute only their
	// over-threshold margin — no more frame-wide blue veil from the sky.
	// r_bloomThresholdMode selects the metric (per-channel / average /
	// luma) that drives the subtraction. The legacy r_bloomModulate cvar
	// and its bloom.frag `base_modulate` spec constant were both removed —
	// the soft knee subsumes that post-tweak.
	r_bloomThreshold = ri.Cvar_Get( "r_bloomThreshold", WIRED_BLOOM_THRESHOLD, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_bloomThreshold,
							"Linear-radiance knee below which a pixel contributes nothing to bloom; over-threshold "
							"excess is extracted via a soft-knee subtraction. Default " WIRED_BLOOM_THRESHOLD "." );
	ri.Cvar_SetGroup( r_bloomThreshold, CVG_RENDERER );

	// Block 3 (colour closure): the three modes now select the *metric*
	// that drives the soft-knee threshold subtraction (over-threshold
	// excess) — not a hard pass/fail gate that emits the full pixel.
	// Default unchanged (0 = per-channel knee).
	r_bloomThresholdMode = ri.Cvar_Get( "r_bloomThresholdMode", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription(
		r_bloomThresholdMode,
		"Bloom soft-knee metric:\n 0: per-channel  excess = max(rgb - threshold, 0)\n 1: average      knee on "
		"(r+g+b)/3, hue-preserving scale\n 2: luma         knee on Rec.709 luma, hue-preserving scale" );
	ri.Cvar_SetGroup( r_bloomThresholdMode, CVG_RENDERER );

	// blend factor left at 0.5. blend.frag adds
	// factor × Σ(blurred bloom mips) into vk.color_image; additive bloom
	// composites correctly in linear domain (it's the gamma-domain version
	// that was wrong), so the factor's meaning is unchanged. Default unchanged.
	r_bloomIntensity = ri.Cvar_Get( "r_bloomIntensity", WIRED_BLOOM_INTENSITY, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_bloomIntensity, "Final bloom blend factor." );
	ri.Cvar_SetGroup( r_bloomIntensity, CVG_RENDERER );
	r_opticalSpread = ri.Cvar_Get( "r_opticalSpread", WIRED_OPTICAL_SPREAD, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_opticalSpread, "0", "1.5", CV_FLOAT );
	ri.Cvar_SetGroup( r_opticalSpread, CVG_RENDERER );

	// Block 3 (colour closure): r_bloomModulate removed — the bloom soft-
	// knee in bloom.frag replaced its "emphasise the bright part" post-
	// tweak (the matching base_modulate spec constant is gone too).

	if ( glConfig.vidWidth )
		return;

	//
	// latched and archived variables that can only change over a vid_restart
	//
	r_allowExtensions =
		ri.Cvar_Get( "r_allowExtensions", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH | CVAR_CHEAT );
	ri.Cvar_SetDescription( r_allowExtensions, "Use all of the OpenGL extensions your card is capable of." );
	r_ext_compressed_textures =
		ri.Cvar_Get( "r_ext_compressed_textures", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH | CVAR_CHEAT );
	ri.Cvar_SetDescription( r_ext_compressed_textures, "Enables texture compression." );
	r_ext_multitexture =
		ri.Cvar_Get( "r_ext_multitexture", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH | CVAR_CHEAT );
	ri.Cvar_SetDescription( r_ext_multitexture, "Enables hardware multi-texturing (0: off, 1: on)." );
	r_ext_compiled_vertex_array =
		ri.Cvar_Get( "r_ext_compiled_vertex_array", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH | CVAR_CHEAT );
	ri.Cvar_SetDescription( r_ext_compiled_vertex_array, "Enables hardware-compiled vertex array rendering method." );
	r_ext_texture_env_add =
		ri.Cvar_Get( "r_ext_texture_env_add", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH | CVAR_CHEAT );
	ri.Cvar_SetDescription( r_ext_texture_env_add,
							"Enables additive blending in multitexturing. Requires \\r_ext_multitexture 1." );

	r_ext_texture_filter_anisotropic =
		ri.Cvar_Get( "r_ext_texture_filter_anisotropic", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ext_texture_filter_anisotropic, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_ext_texture_filter_anisotropic, "Allow anisotropic filtering." );

	r_ext_max_anisotropy = ri.Cvar_Get( "r_ext_max_anisotropy", WIRED_TEXTURE_ANISOTROPY_DEFAULT, CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ext_max_anisotropy, "1", NULL, CV_INTEGER );
	ri.Cvar_SetDescription(
		r_ext_max_anisotropy,
		"Sets maximum anisotropic level for your graphics driver. Requires \\r_ext_texture_filter_anisotropic." );

	//r_stencilBits = ri.Cvar_Get( "r_stencilBits", "8", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	r_ignorehwgamma = ri.Cvar_Get( "r_ignorehwgamma", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ignorehwgamma, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_ignorehwgamma, "Overrides hardware gamma capabilities." );

	r_showSky = ri.Cvar_Get( "r_showSky", "0", CVAR_LATCH );
	ri.Cvar_SetDescription( r_showSky, "Forces sky in front of all surfaces." );
#ifdef USE_VULKAN
	r_device = ri.Cvar_Get( "r_device", "-1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_device, "-2", NULL, CV_INTEGER );
	ri.Cvar_SetDescription( r_device, "Select physical device to render:\n"
									  " 0+ - use explicit device index\n"
									  " -1 - first discrete GPU\n"
									  " -2 - first integrated GPU" );
	s_r_device_mod = r_device->modificationCount;

	// r_fbo live conversion. Previously this was CVAR_LATCH
	// because flipping the FBO chain on/off rebuilds the swapchain
	// (sRGB selection + present format), every render pass, every
	// framebuffer, every attachment image, and the static post-process
	// pipelines. Now wired through CVG_RENDERER ->
	// vk_update_post_process_pipelines, which detects r_fbo change and
	// calls vk_rebuild_for_fbo_change. Expect a noticeable hitch on the
	// change frame (~50-200 ms — closer to vid_restart than r_hdr's
	// FBO-only rebuild because the swapchain itself is recreated).
	r_fbo = ri.Cvar_Get( "r_fbo", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_fbo, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_fbo, "Use framebuffer objects: enables gamma correction in windowed mode\n"
								   "and allows arbitrary video size and screenshot/video capture.\n"
								   "Required for bloom, HDR rendering, anti-aliasing and post-process\n"
								   "saturation/tonemap effects.\n"
								   "Live: takes effect on next frame; expect a noticeable hitch as the\n"
								   "swapchain + FBO chain rebuild." );
	ri.Cvar_SetGroup( r_fbo, CVG_RENDERER );
	// r_hdr live conversion. Previously this was CVAR_LATCH
	// because flipping the color attachment format requires tearing
	// down + recreating the FBO chain (color_image + render_pass.main
	// + dependent pipelines + framebuffers). Now wired through
	// CVG_RENDERER -> vk_update_post_process_pipelines, which detects
	// r_hdr change and calls vk_rebuild_fbo_for_hdr_change. Expect a
	// one-frame hitch on the change frame.
	// legacy-mainpath-retire: r_bindlessMainPath cvar registration
	// retired (the smoke-harness parity gate is gone — there is no longer a
	// legacy main path to A/B against). Caps-based bindless selection is
	// now unconditional; see the cap-decline branch in vk.c:vk_initialize
	// for the recoverable-failure path when bindless is unsupported.

	r_hdr = ri.Cvar_Get( "r_hdr", WIRED_HDR_DEFAULT, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdr, WIRED_HDR_RANGE, CV_INTEGER );
	ri.Cvar_SetDescription( r_hdr, "High dynamic range frame buffer texture format. Requires \\r_fbo 1.\n"
								   "  0: 8 bit BGRA, bypass tone mapping, auto exposure and bloom\n"
								   "  1: 16 bit SFLOAT, true HDR (default), supports values >1.0,\n"
								   "     foundation for tonemap, auto-exposure, and PBR shading.\n"
								   "     Uses LDR if the GPU lacks SFLOAT support.\n"
								   "Live: takes effect on next frame via the renderer post-process\n"
								   "pipeline group; expect a one-frame hitch on the change frame as\n"
								   "the FBO color attachment + render passes + pipelines rebuild." );
	ri.Cvar_SetGroup( r_hdr, CVG_RENDERER );

	// HDR10 display output. r_hdr (above) controls the
	// internal scene-buffer FORMAT (R16F linear render target); r_hdrDisplay
	// controls the SWAPCHAIN colorspace (BT.2020 + PQ ST.2084 vs BT.709 +
	// sRGB). Default 0 = SDR sRGB swapchain (bit-identical to pre-d8).
	// CVG_RENDERER live — a change recreates the swapchain (re-negotiating the
	// colorspace) via the same path r_fbo uses; expect a one-frame hitch. The
	// negotiated/effective state shows in `gfxinfo`.
	r_hdrDisplay = ri.Cvar_Get( "r_hdrDisplay", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrDisplay, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_hdrDisplay, "HDR10 (PQ / ST.2084, BT.2020) display output. Requires \\r_fbo 1,\n"
										  "\\r_hdr 1, an HDR-capable display in HDR mode, and a Vulkan surface\n"
										  "that enumerates VK_COLOR_SPACE_HDR10_ST2084_EXT (else falls back to\n"
										  "SDR with a warning).\n"
										  "  0: SDR sRGB swapchain (default)\n"
										  "  1: HDR10 swapchain — A2B10G10R10_UNORM_PACK32 + HDR10_ST2084.\n"
										  "     The gamma pass PQ-encodes; the tonemap operator uses an HDR\n"
										  "     shoulder peaking at r_hdrPeakLuminance.\n"
										  "Use `gfxinfo` to confirm the negotiated swapchain colorspace.\n"
										  "Live: takes effect on next frame (swapchain recreate; one-frame\n"
										  "hitch) via the renderer post-process pipeline group." );
	ri.Cvar_SetGroup( r_hdrDisplay, CVG_RENDERER );
	// r_hdrPeakLuminance — display peak luminance in nits. Feeds (a) the
	// tonemap operator's HDR shoulder (peak_norm = nits/100, so a fully-
	// bright scene element maps to that normalised value), and (b) the
	// HDR10 mastering-metadata MaxCLL / max-display-luminance hint.
	// "Graphics white" (UI / diffuse-white tonemapped 1.0) maps to ~100
	// nits regardless; only scene highlights reach the peak.
	r_hdrPeakLuminance = ri.Cvar_Get( "r_hdrPeakLuminance", "1000", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrPeakLuminance, "100", "10000", CV_INTEGER );
	ri.Cvar_SetDescription( r_hdrPeakLuminance, "HDR10 display peak luminance (nits, 100-10000, default 1000).\n"
												"Sets the tonemap HDR shoulder and the mastering-metadata hint.\n"
												"Live: takes effect on next frame (post-process pipeline rebuild +\n"
												"vkSetHdrMetadataEXT re-issue). No effect unless r_hdrDisplay 1." );
	ri.Cvar_SetGroup( r_hdrPeakLuminance, CVG_RENDERER );
	r_hdrMinLuminance = ri.Cvar_Get( "r_hdrMinLuminance", "0.01", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrMinLuminance, "0.0001", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrMinLuminance, "HDR10 display minimum luminance (nits, default 0.01) — the\n"
											   "mastering-metadata black-level hint only. Live: re-issues\n"
											   "vkSetHdrMetadataEXT. No effect unless r_hdrDisplay 1." );
	ri.Cvar_SetGroup( r_hdrMinLuminance, CVG_RENDERER );

	// Histogram auto-exposure. The toggle gates the (future) compute path and
	// may rebake; the tuning cvars feed the per-frame scene-exposure UBO, so
	// they are deliberately left OUT of CVG_RENDERER — a runtime tweak updates
	// the buffer next frame with no post-process pipeline rebuild.
	r_hdrAutoExposure = ri.Cvar_Get( "r_hdrAutoExposure", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrAutoExposure, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_hdrAutoExposure, "Histogram-based automatic scene exposure (eye adaptation).\n"
											   "  0: off — exposure is the manual r_brightness value\n"
											   "  1: on (default) — exposure adapts to scene luminance.\n"
											   "Requires \\r_fbo 1 and \\r_hdr 1." );
	ri.Cvar_SetGroup( r_hdrAutoExposure, CVG_RENDERER );

#ifndef NDEBUG
	// Developer GPU->CPU readback diagnostics. Pure readback+log — no effect on
	// the rendered frame. Fenced out of release builds (matches debug_hold_loading
	// / net_forceSendError model): not registered when NDEBUG is defined.
	r_hdrHistogramDebug = ri.Cvar_Get( "r_hdrHistogramDebug", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_hdrHistogramDebug, "0", "2", CV_INTEGER );
	ri.Cvar_SetDescription( r_hdrHistogramDebug,
							"Developer: read the auto-exposure luminance histogram back to the CPU\n"
							"and log a bin summary, to verify the compute pass populates it. No effect\n"
							"on the rendered frame.\n"
							"  1: ~1 Hz summary (exposure_bias + bin peaks)\n"
							"  2: PER-FRAME exposure_bias + ~1 Hz exact bins (for independent metering acceptance)." );

	r_brdfLutDebug = ri.Cvar_Get( "r_brdfLutDebug", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_brdfLutDebug, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_brdfLutDebug, "Developer: read the split-sum BRDF integration LUT back to the CPU and\n"
											"log a few decoded texels once, to verify the one-shot boot compute pass\n"
											"populated it. No effect on the rendered frame." );

	r_probeSourceDebug = ri.Cvar_Get( "r_probeSourceDebug", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_probeSourceDebug, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_probeSourceDebug,
							"Developer: read the IBL analytic-sky source cube back to the CPU and log\n"
							"a few decoded texels once, to verify the one-shot boot compute pass filled\n"
							"a plausible directional sky. No effect on the rendered frame." );

	r_probeRadianceDebug = ri.Cvar_Get( "r_probeRadianceDebug", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_probeRadianceDebug, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_probeRadianceDebug,
							"Developer: read the IBL convolved radiance (mip0) + irradiance cubes back\n"
							"to the CPU and log a few decoded texels once, to verify the convolve passes\n"
							"converged (mip0 tracks the source, irradiance smoothed). No frame effect." );
#endif

	r_hdrExposureKey = ri.Cvar_Get( "r_hdrExposureKey", "0.0123", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrExposureKey, "0.01", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrExposureKey, "Auto-exposure middle-grey key (default 0.0123): the average scene\n"
											  "luminance is exposed to land at this value. 0.0123 is this engine's\n"
											  "measured middle-grey radiance scale, so a well-lit scene auto-exposes\n"
											  "near 1x (not washed out) and a dark scene lifts modestly to readable.\n"
											  "Live: next frame." );

	r_hdrExposurePctLow = ri.Cvar_Get( "r_hdrExposurePctLow", "0.5", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrExposurePctLow, "0.0", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrExposurePctLow, "Auto-exposure low histogram percentile clipped before averaging\n"
												 "(default 0.5) — discards the darkest fraction. Live: next frame." );

	r_hdrExposurePctHigh = ri.Cvar_Get( "r_hdrExposurePctHigh", "0.2", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrExposurePctHigh, "0.0", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrExposurePctHigh,
							"Auto-exposure high histogram percentile clipped before averaging\n"
							"(default 0.2) — discards the brightest fraction. Live: next frame." );

	r_hdrAdaptionRateUp = ri.Cvar_Get( "r_hdrAdaptionRateUp", "1.5", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrAdaptionRateUp, "0.0", "100.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrAdaptionRateUp,
							"Auto-exposure adaptation speed when required exposure rises: the scene\n"
							"darkens and the output brightens (per second, default 1.5). Live: next frame." );

	r_hdrAdaptionRateDown = ri.Cvar_Get( "r_hdrAdaptionRateDown", "0.5", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrAdaptionRateDown, "0.0", "100.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrAdaptionRateDown,
							"Auto-exposure adaptation speed when required exposure falls: the scene\n"
							"brightens and the output darkens (per second, default 0.5). Live: next frame." );

	r_hdrExposureMin = ri.Cvar_Get( "r_hdrExposureMin", "0.25", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrExposureMin, "0.01", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrExposureMin, "Auto-exposure clamp floor (default 0.25): the lowest exposure\n"
											  "multiplier auto-exposure may apply. Live: next frame." );

	r_hdrExposureMax = ri.Cvar_Get( "r_hdrExposureMax", "8.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_hdrExposureMax, "1.0", "64.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_hdrExposureMax, "Auto-exposure clamp ceiling (default 8.0): the highest exposure\n"
											  "multiplier auto-exposure may apply. Live: next frame." );

	r_bloom = ri.Cvar_Get( "r_bloom", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_bloom, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_bloom, "Toggle bloom on the next frame. Requires \\r_hdr 1 and \\r_fbo 1." );
	r_bloomPasses = ri.Cvar_Get( "r_bloomPasses", "2", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_bloomPasses, "1", "4", CV_INTEGER );
	ri.Cvar_SetDescription( r_bloomPasses, "Number of bloom pyramid levels (1-4). Lower = fewer GPU render passes = "
										   "higher FPS. Default 2 is a good balance between quality and performance." );
	r_vrs = ri.Cvar_Get( "r_vrs", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_vrs, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription(
		r_vrs, "Variable-rate shading on the bloom post-process pass only (2x2). Reduces bloom GPU cost; imperceptible "
			   "since bloom is low-frequency. No effect on the HUD, world, or crosshair (those always render at full "
			   "rate). Requires VRS-capable hardware (else 1x1). Default off." );
#ifdef __APPLE__
	r_vkApplePinkBarrier = ri.Cvar_Get( "r_vkApplePinkBarrier", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_vkApplePinkBarrier,
							"MoltenVK: emit explicit tile-cache barrier between main and gamma passes. Disable (0) to "
							"test FPS impact; re-enable (1) if pink glitch appears." );
#endif

	r_ext_supersample = ri.Cvar_Get( "r_ext_supersample", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ext_supersample, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_ext_supersample, "Super-sample anti-aliasing, requires \\r_fbo 1." );
#if 0
	r_ext_alpha_to_coverage = ri.Cvar_Get( "r_ext_alpha_to_coverage", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ext_alpha_to_coverage, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_ext_alpha_to_coverage, "Enables alpha-to-coverage multisampling, requires \\r_fbo 1." );
#endif

	// Modern render-target default. 1280x720 is the baseline;
	// a 4:3 default makes screenshot evidence disagree with the player's framing.
	r_renderWidth = ri.Cvar_Get( "r_renderWidth", "1280", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_renderWidth, "96", NULL, CV_INTEGER );
	ri.Cvar_SetDescription( r_renderWidth, "Video width to render to when \\r_renderScale > 0." );
	r_renderHeight = ri.Cvar_Get( "r_renderHeight", "720", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_renderHeight, "72", NULL, CV_INTEGER );
	ri.Cvar_SetDescription( r_renderHeight, "Video height to render to when \\r_renderScale > 0." );

	r_renderScale = ri.Cvar_Get( "r_renderScale", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_renderScale, "0", "4", CV_INTEGER );
	ri.Cvar_SetDescription( r_renderScale, "Scaling mode to be used with custom render resolution:\n"
										   " 0 - disabled\n"
										   " 1 - nearest filtering, stretch to full size\n"
										   " 2 - nearest filtering, preserve aspect ratio (black bars on sides)\n"
										   " 3 - linear filtering, stretch to full size\n"
										   " 4 - linear filtering, preserve aspect ratio (black bars on sides)\n" );

	r_depthFade = ri.Cvar_Get( "r_depthFade", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_depthFade, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_depthFade, "Soft particle edges: fade transparent surfaces near opaque geometry.\n"
										 " Requires \\r_fbo 1." );

	r_depthFadeScale = ri.Cvar_Get( "r_depthFadeScale", "2.0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( r_depthFadeScale,
							"Soft-particle depth-fade distance scale (larger = wider, softer\n"
							" intersection band). Baked into the shader at pipeline creation (spec constant),\n"
							" so a change applies on \\vid_restart. Default 2.0." );

#if FEAT_PARALLAX_MAPPING
	r_parallaxMapping = ri.Cvar_Get( "r_parallaxMapping", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_parallaxMapping, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_parallaxMapping, "Steep parallax mapping on surfaces with normalMap textures.\n"
											   " Height data from normalmap alpha channel." );
#endif

#if FEAT_AO
	// Default 1 — AO is on by default. Still toggleable: CVAR_ARCHIVE|LATCH means
	// a player can set \r_ao 0 (applies on vid_restart).
	r_ao = ri.Cvar_Get( "r_ao", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_ao, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_ao, "Ambient occlusion (XeGTAO).\n"
									" Requires \\r_fbo 1. Default on; set 0 to disable." );
	// Live-tunable AO knobs (no vid_restart — read each frame by the dispatch).
	r_aoRadius = ri.Cvar_Get( "r_aoRadius", "12", CVAR_ARCHIVE );
	// Aerial-perspective haze for the analytic media composite (TASK-239, user-approved 2026-09-12 at weight 1.0); 0 = legacy flat media colour.
	r_atmosphereAerialHaze = ri.Cvar_Get( "r_atmosphereAerialHaze", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_SetDescription( r_atmosphereAerialHaze, "0..1: tint analytic haze in-scatter by directional sky radiance and a forward sun phase; 0 = flat media colour." );
	r_skyPhysicalBlend = ri.Cvar_Get( "r_skyPhysicalBlend", "0.6", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_skyPhysicalBlend, "0", "1", CV_FLOAT );
	ri.Cvar_SetDescription( r_skyPhysicalBlend, "0..1: how strongly the physical sky relights the authored sky in physical mode (1 = full relight, 0 = authored)." );
	r_asyncPresent = ri.Cvar_Get( "r_asyncPresent", "0", CVAR_TEMP );
	ri.Cvar_CheckRange( r_asyncPresent, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_asyncPresent, "Experimental latest-frame presentation on a Vulkan IMMEDIATE swapchain." );
#ifdef __APPLE__
	r_presentHz = ri.Cvar_Get( "r_presentHz", "-1", CVAR_TEMP );
	ri.Cvar_CheckRange( r_presentHz, "-1", "1000", CV_INTEGER );
	ri.Cvar_SetDescription( r_presentHz, "IMMEDIATE presentation rate. -1 adapts to coalesced macOS presentations, 0 presents every frame, positive values cap requests in Hz." );
#else
	r_presentHz = ri.Cvar_Get( "r_presentHz", "0", CVAR_TEMP );
	ri.Cvar_CheckRange( r_presentHz, "0", "1000", CV_INTEGER );
	ri.Cvar_SetDescription( r_presentHz, "Experimental Vulkan IMMEDIATE presentation rate for offscreen rendering. 0 presents every frame." );
#endif
#ifdef __APPLE__
	// Both submissions share the same slot fence. On MoltenVK the extra
	// submission increases the tail of slot reuse at high frame rates.
	r_vkSplitPresent = ri.Cvar_Get( "r_vkSplitPresent", "0", CVAR_ARCHIVE );
#else
	r_vkSplitPresent = ri.Cvar_Get( "r_vkSplitPresent", "1", CVAR_ARCHIVE );
#endif
	ri.Cvar_CheckRange( r_vkSplitPresent, "0", "2", CV_INTEGER );
	ri.Cvar_SetDescription( r_vkSplitPresent, "0: submit scene and presentation together. 1: only the separate present blit waits on the acquired image. 2 currently behaves as 1." );
	ri.Cvar_CheckRange( r_aoRadius, "1", "512", CV_FLOAT );
	ri.Cvar_SetDescription( r_aoRadius, "XeGTAO world-space sample radius (units)." );
	r_aoQuality = ri.Cvar_Get( "r_aoQuality", "2", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_aoQuality, "0", "3", CV_INTEGER );
	ri.Cvar_SetDescription( r_aoQuality, "XeGTAO quality tier: 0 low, 1 medium, 2 high, 3 ultra (slices/steps)." );
	r_aoIntensity = ri.Cvar_Get( "r_aoIntensity", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_aoIntensity, "0", "1", CV_FLOAT );
	ri.Cvar_SetDescription( r_aoIntensity, "XeGTAO strength: 0 off (no darkening), 1 full." );
	// SSCS directional contact-shadow tuning (the on/off is r_shadows ≥ cast +
	// a real map sun; these only shape it). Live-tunable, read each frame.
	r_sscsRadius = ri.Cvar_Get( "r_sscsRadius", "6", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_sscsRadius, "0", "64", CV_FLOAT );
	ri.Cvar_SetDescription( r_sscsRadius,
							"Directional contact-shadow (SSCS) march length in world units — the fine model-on-ground "
							"contact scale toward the sun. Folded into XeGTAO; active only when \\r_shadows casts and "
							"the map has a real sun. 0 disables the contact fold." );
	r_sscsStrength = ri.Cvar_Get( "r_sscsStrength", "0.6", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_sscsStrength, "0", "1", CV_FLOAT );
	ri.Cvar_SetDescription( r_sscsStrength, "Directional contact-shadow (SSCS) darkening strength where the sun-march "
											"hits a near occluder. 0 off, 1 fully dark." );
	// Debug-visibility view (NOT a developer cvar): output the denoised AO buffer as
	// grayscale instead of compositing it, so the visual gate can capture + assert the
	// AO field directly. Default 0 (normal composite). LATCH (baked into the AO
	// tonemap variant spec const). Registered whenever the current build enables
	// FEAT_AO (the product default; USE_AO=OFF is the explicit permutation).
	r_showAO = ri.Cvar_Get( "r_showAO", "0", CVAR_CHEAT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_showAO, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_showAO, "Debug: show the XeAO buffer grayscale (visual-gate isolation view)." );
#endif

	// Async-compute: DEFAULT 1 now that AO is default-on. When the device exposes a
	// dedicated compute queue family, AO runs on RAL_QUEUE_COMPUTE reading the
	// previous frame's depth snapshot (1-frame-lag), overlapping the
	// frame's graphics (+24% measured). When the queue aliases graphics (WebGPU/
	// MoltenVK/no-dedicated-family), vk_gtao_async_begin returns early on
	// !caps->asyncCompute → the serial graphics-queue AO runs instead, BYTE-IDENTICAL
	// (verified). So default-on is safe on every HW: dedicated-queue GPUs get the
	// overlap, single-queue GPUs get the identical serial result. LATCH: the per-frame
	// compute command buffers + semaphores are allocated at init. Set 0 to force serial.
	r_asyncCompute = ri.Cvar_Get( "r_asyncCompute", "1", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_CheckRange( r_asyncCompute, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_asyncCompute,
							"Run eligible compute (XeGTAO) on the dedicated async-compute queue,\n"
							" overlapping graphics. Default on; falls back to serial (byte-identical) on\n"
							" GPUs without a separate compute queue. Set 0 to force serial." );

	r_asyncTextureUpload = ri.Cvar_Get( "r_asyncTextureUpload", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_asyncTextureUpload, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_asyncTextureUpload,
							"Pipeline eligible texture uploads on the dedicated transfer queue\n"
							" (the copy submits without blocking; the texture shows the default placeholder\n"
							" until a per-frame drain swaps in the real texture and a graphics-queue barrier\n"
							" makes it visible to sampling). Default 1. Boot-critical fonts + the cursor load\n"
							" synchronously at boot; rare fonts lazy-load on first use (block-until-resident);\n"
							" menu decor streams in-frame. Falls back to synchronous when there is no dedicated\n"
							" transfer queue or for built-in / mip-gen / sub-region uploads. Set 0 to force the\n"
							" synchronous path." );

#if FEAT_TONEMAP
	// r_tonemap is in CVG_RENDERER (runtime-live): the operator
	// selection is wired through tonemap_mode (tonemap.frag spec
	// constant id 17). Group membership triggers tonemap pipeline
	// rebake on modificationCount changes; same mechanism as
	// r_brightness, r_saturation, etc.
	// default 0 -> 1 (Reinhard). Previously the default 0
	// defeated the linear HDR pipeline because exposure_bias scaled
	// HDR values past the LDR clamp without roll-off. Mode 0 is still
	// reachable (`r_tonemap 0`) and now means "identity passthrough,
	// hard clip at LDR range" — the legacy behaviour.
	//
	// this cvar and the r_tonemapExposure / r_lottes_*
	// family below all carry defaults verified correct for linear-radiance
	// input — no retune. Rationale per cvar:
	//   r_tonemap 1       = PBR Neutral, the modern hue-preserving operator
	//                       (mid-tones below ~0.8 pass through, soft shoulder
	//                       above) — the right neutral default for linear.
	//   r_tonemapExposure = a *linear* pre-operator multiplier, folds with
	//                       r_brightness; 1.0 is the identity.
	//   r_lottes_*        = canonical Lottes GDC-2016 shape parameters
	//                       (mid_in 0.18 is the photographic 18%-grey LINEAR
	//                       reference; hdr_max 8.0 is a sensible linear HDR
	//                       ceiling) — not domain-sensitive.
	r_tonemap = ri.Cvar_Get( "r_tonemap", "3", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_tonemap, "0", "4", CV_INTEGER );
	ri.Cvar_SetDescription( r_tonemap, "HDR tone mapping operator. Compresses scene radiance to LDR\n"
									   "display range. All operators are hue-preserving except where\n"
									   "noted.\n"
									   "  0 - identity passthrough (HDR clipped at display range, legacy)\n"
									   "  1 - PBR Neutral (default, glTF 2.0 reference, minimal manipulation,\n"
									   "      preserves LDR mid-tones, soft highlight roll-off)\n"
									   "  2 - AgX (modern hue-preserving, sigmoid curve, polished cinematic feel)\n"
									   "  3 - Lottes (configurable filmic, tunable via r_lottes_* cvars)\n"
									   "  4 - Reinhard (classical 1985 reference, alters mid-tones, hue-shift)\n"
									   "Requires r_fbo 1. Live: takes effect on next frame via the\n"
									   "renderer post-process pipeline group." );
	ri.Cvar_SetGroup( r_tonemap, CVG_RENDERER );

	// r_tonemapExposure is the pre-tonemap multiplier (gamma.frag
	// spec constant id 18). Values <1 darken atmospherically
	// before the operator's shoulder kicks in; values >1 brighten.
	// Only takes effect when r_tonemap > 0 — when r_tonemap is 0,
	// the TONEMAP_VAR_BASE varIdx bit is unset and the gamma-with-
	// tonemap pipeline isn't selected, so the exposure write
	// doesn't reach a running shader.
	r_tonemapExposure = ri.Cvar_Get( "r_tonemapExposure", WIRED_TONE_EXPOSURE, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_tonemapExposure, "0.1", "8.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_tonemapExposure, "Pre-tonemap exposure multiplier.\n"
											   "Range 0.1-8.0, default " WIRED_TONE_EXPOSURE ".\n"
											   "Multiplies HDR colour before the tonemap operator;\n"
											   "values below 1.0 darken atmospherically (Doom-3-style\n"
											   "shoulder compression), values above 1.0 brighten.\n"
											   "Requires r_tonemap > 0 and r_fbo 1. Live: takes\n"
											   "effect on next frame." );
	ri.Cvar_SetGroup( r_tonemapExposure, CVG_RENDERER );

	// Lottes (r_tonemap 3) configurable filmic parameters. All five
	// are CVG_RENDERER live cvars — the per-frame check in
	// tr_cmds.c:441 polls the group and triggers
	// vk_update_post_process_pipelines on any change, so a Lottes
	// tweak rebakes the tonemap pipeline's spec constants on the
	// next frame without vid_restart. Defaults match Timothy Lottes's
	// GDC 2016 reference curve.
	r_lottes_contrast = ri.Cvar_Get( "r_lottes_contrast", WIRED_LOTTES_CONTRAST, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lottes_contrast, "0.5", "3.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_lottes_contrast, "Lottes tonemap contrast parameter. Higher = steeper mid-tones.\n"
											   "Default " WIRED_LOTTES_CONTRAST ".\n"
											   "Effective only when r_tonemap 3 is active. Live cvar." );
	ri.Cvar_SetGroup( r_lottes_contrast, CVG_RENDERER );

	r_lottes_shoulder = ri.Cvar_Get( "r_lottes_shoulder", "0.977", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lottes_shoulder, "0.5", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_lottes_shoulder, "Lottes tonemap highlight shoulder softness. Higher = softer roll-off.\n"
											   "Default 0.977 (canonical).\n"
											   "Effective only when r_tonemap 3 is active. Live cvar." );
	ri.Cvar_SetGroup( r_lottes_shoulder, CVG_RENDERER );

	r_lottes_mid_in = ri.Cvar_Get( "r_lottes_mid_in", "0.18", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lottes_mid_in, "0.0", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_lottes_mid_in, "Lottes tonemap input mid-point. Anchors the curve's middle.\n"
											 "Default 0.18 (canonical, 18% gray photographic reference).\n"
											 "Effective only when r_tonemap 3 is active. Live cvar." );
	ri.Cvar_SetGroup( r_lottes_mid_in, CVG_RENDERER );

	r_lottes_mid_out = ri.Cvar_Get( "r_lottes_mid_out", "0.267", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lottes_mid_out, "0.0", "1.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_lottes_mid_out, "Lottes tonemap output mid-point. The display value mid_in maps to.\n"
											  "Default 0.267 (canonical).\n"
											  "Effective only when r_tonemap 3 is active. Live cvar." );
	ri.Cvar_SetGroup( r_lottes_mid_out, CVG_RENDERER );

	r_lottes_hdr_max = ri.Cvar_Get( "r_lottes_hdr_max", WIRED_LOTTES_WHITE, CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_lottes_hdr_max, "1.0", "64.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_lottes_hdr_max, "Lottes tonemap maximum HDR input value (mapped to display white).\n"
											  "Default " WIRED_LOTTES_WHITE ".\n"
											  "Effective only when r_tonemap 3 is active. Live cvar." );
	ri.Cvar_SetGroup( r_lottes_hdr_max, CVG_RENDERER );
#endif

#if FEAT_COLOR_GRADING
	// r_colorGrading is the master enable for the colour-grading post-
	// process pass. Stays CVAR_LATCH because flipping it toggles which
	// shader variant (USE_COLOR_GRADING) the pipeline binds — variant
	// selection is rebuilt by vk_update_post_process_pipelines on the
	// next group reset, but the enable itself requires a vid_restart
	// for the shader-module table to repopulate consistently. Once
	// enabled, the five r_grade_* knobs below are live.
	r_colorGrading = ri.Cvar_Get( "r_colorGrading", "0", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_CheckRange( r_colorGrading, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_colorGrading, "Color grading post-process (tint, saturation, contrast).\n"
											" 0: off (default)\n"
											" 1: on — bind USE_COLOR_GRADING tonemap variant; r_grade_*\n"
											"        live cvars then control the look.\n"
											"Requires \\r_fbo 1. vid_restart required when toggling on/off." );

	// live colour-grading knobs. CVG_RENDERER routes
	// every change through vk_update_post_process_pipelines, which
	// rewrites cg_tint_r/g/b, cg_saturation, cg_contrast spec
	// constants on the next tonemap variant rebuild. Effective only
	// when r_colorGrading 1 (master gate).
	r_grade_tint_r = ri.Cvar_Get( "r_grade_tint_r", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_grade_tint_r, "0.0", "2.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_grade_tint_r, "Colour grading red tint multiplier. 1.0 = neutral, <1.0 less\n"
											"red, >1.0 more red. Live; requires r_colorGrading 1." );
	ri.Cvar_SetGroup( r_grade_tint_r, CVG_RENDERER );

	r_grade_tint_g = ri.Cvar_Get( "r_grade_tint_g", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_grade_tint_g, "0.0", "2.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_grade_tint_g, "Colour grading green tint multiplier. 1.0 = neutral, <1.0 less\n"
											"green, >1.0 more green. Live; requires r_colorGrading 1." );
	ri.Cvar_SetGroup( r_grade_tint_g, CVG_RENDERER );

	r_grade_tint_b = ri.Cvar_Get( "r_grade_tint_b", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_grade_tint_b, "0.0", "2.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_grade_tint_b, "Colour grading blue tint multiplier. 1.0 = neutral, <1.0 less\n"
											"blue, >1.0 more blue. Live; requires r_colorGrading 1." );
	ri.Cvar_SetGroup( r_grade_tint_b, CVG_RENDERER );

	r_grade_saturation = ri.Cvar_Get( "r_grade_saturation", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_grade_saturation, "0.0", "2.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_grade_saturation, "Colour grading saturation. 1.0 = identity, 0.0 = greyscale,\n"
												"2.0 = oversaturated. Distinct from r_saturation (radiance\n"
												"domain, pre-tonemap); this applies post-tonemap in display\n"
												"domain. Live; requires r_colorGrading 1." );
	ri.Cvar_SetGroup( r_grade_saturation, CVG_RENDERER );

	r_grade_contrast = ri.Cvar_Get( "r_grade_contrast", "1.0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_grade_contrast, "0.5", "2.0", CV_FLOAT );
	ri.Cvar_SetDescription( r_grade_contrast, "Colour grading contrast. 1.0 = identity, <1.0 flatter, >1.0\n"
											  "punchier. Applied around the 0.5 luminance pivot. Live;\n"
											  "requires r_colorGrading 1." );
	ri.Cvar_SetGroup( r_grade_contrast, CVG_RENDERER );
#endif

#if FEAT_PBR
	// r_pbr live conversion. Previously this was CVAR_LATCH;
	// the gate at tr_shade.c (PBR pipeline swap on materials with a
	// pbrMap stage) now reads r_pbr->integer live. CVG_RENDERER group
	// membership is documentation-only here — the pipeline cache
	// (vk_find_pipeline_ext) naturally selects PBR vs non-PBR variants
	// per draw based on the live r_pbr value, so no rebuild is
	// triggered, just a different cached pipeline gets bound.
	r_pbr = ri.Cvar_Get( "r_pbr", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_pbr, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_pbr, "Physically based rendering on surfaces with pbrMap textures.\n"
								   " pbrMap follows glTF 2.0 ORM packing:\n"
								   "   R = ambient occlusion (linear)\n"
								   "   G = roughness (linear)\n"
								   "   B = metalness (linear)\n"
								   " Authors using Substance, Blender, Godot, UE5 glTF export\n"
								   " produce this packing by default.\n"
								   " Ambient occlusion consumed by the IBL path.\n"
								   " Live: 0 disables the PBR pipeline swap, 1 enables it." );
	ri.Cvar_SetGroup( r_pbr, CVG_RENDERER );
#endif

	// Tiled (Forward+) dynamic lighting. A depth-aware tile-classification compute
	// bins the dynamic light list into screen tiles so the lit fragment iterates
	// only its tile's lights, instead of the per-light forward pass. 0 (default) =
	// the existing PMLIGHT per-light-pass, byte-identical. LATCH: the tile compute +
	// the lit pipeline are built at init, so a toggle applies on vid_restart.
	r_forwardPlus = ri.Cvar_Get( "r_forwardPlus", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_CheckRange( r_forwardPlus, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_forwardPlus,
							"Tiled (Forward+) dynamic lighting: a compute pass bins lights into screen\n"
							" tiles; the lit fragment iterates only its tile's lights. Scales the dynamic\n"
							" light count. 0 = the per-light-pass PMLIGHT path (default, byte-identical).\n"
							" Latched: applies on vid_restart." );
	ri.Cvar_SetGroup( r_forwardPlus, CVG_RENDERER );

	// Extract BSP `light` entities into the Forward+ dlight set (so static map
	// lighting is dynamic — scales past the 32-dlight PMLIGHT limit), and dim the
	// baked lightmap by a tuned factor to bound the additive double-count (the
	// lightmap is a single pre-summed value → a surgical per-light un-bake is
	// impossible; the global dim is the best runtime approximation). The ON look is
	// an accepted approximation, NOT byte-identical. 0 (default) = don't extract,
	// don't dim → byte-identical. Latched (the extraction runs at map load, the fp
	// pipeline is built at init), so a toggle applies on vid_restart.
	r_unbakeStaticLights = ri.Cvar_Get( "r_unbakeStaticLights", "0", CVAR_ARCHIVE | CVAR_LATCH );
	ri.Cvar_CheckRange( r_unbakeStaticLights, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_unbakeStaticLights,
							"Extract BSP static `light` entities into Forward+ dynamic lighting and dim\n"
							" the baked lightmap to bound the double-count. 0 = off (default, byte-\n"
							" identical). 1 = extract + tuned global dim (an approximation — the baked\n"
							" lightmap can't be surgically un-baked). Latched: applies on vid_restart." );
	ri.Cvar_SetGroup( r_unbakeStaticLights, CVG_RENDERER );

#if FEAT_SHADOW_MAPPING
	// Point-light (omni dlight) shadows. 1 (default) = the brightest visible runtime
	// dlights cast an omni shadow (a 2D-atlas cubemap of the scene depth from the light,
	// sampled per-fragment for occlusion). 0 = dlights cast no shadows (light through
	// walls), byte-identical to the pre-feature path. The shadowed-light budget is
	// r_dlightShadowK (top-K brightest). Runtime dlights only (BSP static lights stay
	// lightmap-baked).
	r_shadowModels = ri.Cvar_Get("r_shadowModels","1",CVAR_ARCHIVE);
	r_csm = ri.Cvar_Get("r_csm","1",CVAR_ARCHIVE);
	r_dlightShadowTestHeight = ri.Cvar_Get("r_dlightShadowTestHeight","200",CVAR_CHEAT);
	ri.Cvar_CheckRange(r_shadowModels,"0","1",CV_INTEGER);
	ri.Cvar_CheckRange(r_csm,"0","1",CV_INTEGER);
	r_shadowCasterCull = ri.Cvar_Get( "r_shadowCasterCull", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_shadowCasterCull, "0", "1", CV_INTEGER );
	r_dlightShadows = ri.Cvar_Get( "r_dlightShadows", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_dlightShadows, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_dlightShadows,
							"Omni shadows for dynamic point lights: the brightest visible runtime dlights\n"
							" render the scene depth from their position (a 2D-atlas cubemap) and the lit\n"
							" fragment depth-compares for occlusion. 1 = on (default). 0 = no dlight shadows\n"
							" (byte-identical to the pre-feature path). Live: toggling allocates/releases the\n"
							" atlas at the next frame boundary (no vid_restart)." );
	ri.Cvar_SetGroup( r_dlightShadows, CVG_RENDERER );

	// Number of shadow-casting dynamic lights (the top-K brightest visible runtime
	// dlights each render an omni shadow into a wider shared atlas strip). 1 (default)
	// = the single brightest light, byte-identical to a one-light budget. Live: a
	// change re-allocates the atlas at the next frame boundary (no vid_restart).
	r_dlightShadowK = ri.Cvar_Get( "r_dlightShadowK", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_dlightShadowK, "1", "4", CV_INTEGER );
	ri.Cvar_SetDescription( r_dlightShadowK,
							"Number of shadow-casting dynamic point lights (top-K brightest). 1 (default)\n"
							" = the single brightest light. Range 1..4. Live (no vid_restart)." );
	ri.Cvar_SetGroup( r_dlightShadowK, CVG_RENDERER );

	// Test-only (CVAR_CHEAT): inject a synthetic dlight each scene so the omni-shadow
	// path can be exercised + spatially verified headless (real dlights need gameplay
	// firing — the firing wall). 0 = off (default, no injection → byte-identical). Value
	// = the light radius; the light is placed at a fixed offset above the view origin.
	r_dlightShadowTest = ri.Cvar_Get( "r_dlightShadowTest", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_dlightShadowTest, "0", "4096", CV_INTEGER );

	// Test-only (CVAR_CHEAT): how many synthetic dlights r_dlightShadowTest injects (1..4),
	// in a ring around the view, to exercise + verify the K-light shadow budget headless.
	r_dlightShadowTestN = ri.Cvar_Get( "r_dlightShadowTestN", "1", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_dlightShadowTestN, "1", "4", CV_INTEGER );

	r_dlightShadowCount = ri.Cvar_Get( "r_dlightShadowCount", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_dlightShadowCount, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_dlightShadowCount,
							"Diagnostic: log the per-frame count + running peak of shadow-eligible dynamic\n"
							" lights (radius > 0 in the view's dlight set) — the candidate set a K-light\n"
							" shadow budget would draw from. 0 = off." );

	// Diagnostic (CVAR_CHEAT): wall-clock the dlight-shadow bake. When set, the omni
	// depth bake is wrapped with a CPU microsecond timer (the deterministic, automatable
	// proxy for the GPU submit cost); the accumulated us + face-pass count over a
	// ~1-second window is logged. NOT pure GPU time — the CPU-submit floor. 0 = off.
	r_dlightShadowProfile = ri.Cvar_Get( "r_dlightShadowProfile", "0", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_dlightShadowProfile, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_dlightShadowProfile,
							"Diagnostic: log the dlight-shadow bake CPU-submit cost (us/frame) + face-pass\n"
							" count over a 1-second window. 0 = off." );

	// Test-only (CVAR_CHEAT): inject a synthetic alpha-tested quad into the CSM
	// caster set so the cut-out shadow path can be exercised + verified headless.
	// The quad uses a procedural half-opaque/half-cut-out texture, so its cast
	// shadow shows a computable hole pattern. 0 = off (no injection). 1 = real
	// alpha-test discard (holed shadow). 2 = the same quad with the discard func set
	// to 0 (solid silhouette) — the failure mode the holed-ness gate must catch.
	// Not latched: the quad (and its discard func) is rebuilt every shadow render,
	// so toggling takes effect next frame with no pipeline rebuild.
	r_shadowAtestTest = ri.Cvar_Get( "r_shadowAtestTest", "0", CVAR_CHEAT );
	// Translucent (blended / additive) mesh casters write a dithered fraction of their
	// fragments into the shadow map; PCF turns that into a partial shadow. 0 = they cast
	// nothing (the previous behaviour). Opacity is the fraction for an additive or
	// filter shader; alpha-blended shaders get 1.5x of it (capped at 1).
	// Hi-Z verification: 1 = build a depth pyramid at the scene-depth-copy seam and count how
	// much of the PVS-visible world surface set it would discard (log only, nothing is drawn
	// differently); 2 = log every sample instead of a rolling window.
	r_hizVerify = ri.Cvar_Get( "r_hizVerify", "0", 0 );
	// 1 = submit each world batch's merged index runs as indexed-indirect commands (one multi-draw
	// call per batch). Nothing is culled; the image is identical. Needs multiDrawIndirect and
	// drawIndirectFirstInstance; otherwise the direct draws stay in use.
	r_worldIndirect = ri.Cvar_Get( "r_worldIndirect", "0", 0 );
	// Measurement only: 1 = one redundant end/reopen of the main pass per frame at the opaque ->
	// transparent crossing, to price the extra pass split a two-phase world draw needs.
	r_dbgExtraSplit = ri.Cvar_Get( "r_dbgExtraSplit", "0", CVAR_CHEAT );
	r_dbgTemporalRepeatResolve = ri.Cvar_Get( "r_dbgTemporalRepeatResolve", "1", CVAR_CHEAT );   // measurement: repeat the (idempotent) resolve dispatch N times
	r_dbgTemporalRepeatStore = ri.Cvar_Get( "r_dbgTemporalRepeatStore", "1", CVAR_CHEAT );   // measurement: repeat the (idempotent) history store dispatch N times
	r_dbgTemporalFold = ri.Cvar_Get( "r_dbgTemporalFold", "1", CVAR_CHEAT );   // 1 (default): the resolve dispatch writes the history pair and the store pass only transitions; 0: the store copy runs too (older behaviour, identity reference)
	r_dbgTemporalQuality = ri.Cvar_Get( "r_dbgTemporalQuality", "7", CVAR_CHEAT );   // resolve quality switches: bit 0 variance clipping, bit 1 velocity dilation, bit 2 spatial fallback, bit 3 set = no output sharpening (A/B work)
	r_dbgTemporalBootstrap = ri.Cvar_Get( "r_dbgTemporalBootstrap", "1", CVAR_CHEAT );   // 1 (default): the first frame of a temporal history is spatially filtered; 0: plain copy
	r_dbgTemporalEffectMask = ri.Cvar_Get( "r_dbgTemporalEffectMask", "1", CVAR_CHEAT );   // 1 (default): translucent/additive/decal/first-person draws invalidate the history beneath them; 0: they keep it
	r_dbgExactHold = ri.Cvar_Get( "r_dbgExactHold", "1", CVAR_CHEAT );   // 1 = default: exact temporal pass held across consecutive exact draws
	r_dbgWorldPhase = ri.Cvar_Get( "r_dbgWorldPhase", "0", CVAR_CHEAT );
	r_dbgWorldCoverage = ri.Cvar_Get( "r_dbgWorldCoverage", "0", CVAR_CHEAT );
	r_dbgWorldDropIdx = ri.Cvar_Get( "r_dbgWorldDropIdx", "3000", CVAR_CHEAT );
	r_dbgWorldReplay = ri.Cvar_Get( "r_dbgWorldReplay", "1", CVAR_CHEAT );
	ri.Cvar_CheckRange( r_worldIndirect, "0", "3", CV_INTEGER );   // 2 = one command per item (image-identical); 3 = cost probe, every second command zeroed (NOT image-correct)
	ri.Cvar_CheckRange( r_hizVerify, "0", "2", CV_INTEGER );
	r_shadowTranslucent = ri.Cvar_Get( "r_shadowTranslucent", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_shadowTranslucent, "0", "1", CV_INTEGER );
	r_shadowTranslucentOpacity = ri.Cvar_Get( "r_shadowTranslucentOpacity", "0.4", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( r_shadowTranslucentOpacity, "0.05", "1", CV_FLOAT );
	ri.Cvar_CheckRange( r_shadowAtestTest, "0", "2", CV_INTEGER );
#endif

#if FEAT_ADVANCED_WATER
	ri.Cvar_Get( "r_waterRefraction", "1", CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH );
	ri.Cvar_SetDescription( ri.Cvar_Get( "r_waterRefraction", "1", 0 ),
							"Advanced water with screen-space refraction, Fresnel, and ripple noise." );
#endif

#if FEAT_SHADOW_MAPPING
	ri.Cvar_Get( "r_csmShowCascades", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( ri.Cvar_Get( "r_csmShowCascades", "0", 0 ), "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( ri.Cvar_Get( "r_csmShowCascades", "0", 0 ),
							"Debug: tint lit-pass output by the cascade sampled per pixel\n"
							" (0 = red, 1 = green, 2 = blue, 3 = yellow)." );
	ri.Cvar_SetGroup( ri.Cvar_Get( "r_csmShowCascades", "0", 0 ), CVG_RENDERER );

	ri.Cvar_Get( "r_csmCull", "1", CVAR_ARCHIVE );
	ri.Cvar_CheckRange( ri.Cvar_Get( "r_csmCull", "1", 0 ), "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( ri.Cvar_Get( "r_csmCull", "1", 0 ),
							"Per-cascade caster cull: skip an entity caster (brush-model / animated\n"
							" mesh / skinned player) from a cascade its bounding sphere doesn't reach.\n"
							" Correctness-preserving (shadows identical); reduces shadow draw calls.\n"
							" 0 draws every entity caster into every cascade (the A/B baseline). Live." );
	ri.Cvar_SetGroup( ri.Cvar_Get( "r_csmCull", "1", 0 ), CVG_RENDERER );
#endif

#if FEAT_SUNRAYS
	// Live-toggle (no latch): a change is picked up by the CVG_RENDERER group, which
	// rebuilds the tonemap variant pipeline (vk_update_post_process_pipelines). When a
	// depth-fade consumer (r_ao) is already on, depthFade is already set up so only the
	// variant swaps; when sun-rays are the sole consumer, vk_tonemap requests a deferred
	// depth-fade rebuild at the next safe frame boundary.
	r_drawSunRays = ri.Cvar_Get( "r_drawSunRays", "0", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_drawSunRays, "0", "1", CV_INTEGER );
	ri.Cvar_SetDescription( r_drawSunRays, "Screen-space crepuscular sun-rays from the map sun.\n"
										   " Requires \\r_fbo 1." );
	ri.Cvar_SetGroup( r_drawSunRays, CVG_RENDERER );
	// Look-tuning for the sun-ray accumulation, fed per-frame into the exposure UBO
	// (no latch — adjustable live). Intensity scales the additive ray contribution;
	// decay is the per-sample falloff along the march toward the sun.
	r_sunRayIntensity = ri.Cvar_Get( "r_sunRayIntensity", "0.4", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_sunRayIntensity, "0", "4", CV_FLOAT );
	ri.Cvar_SetDescription( r_sunRayIntensity, "Sun-ray brightness (additive). 0 = off." );
	r_sunRayDecay = ri.Cvar_Get( "r_sunRayDecay", "0.95", CVAR_ARCHIVE | CVAR_NODEFAULT );
	ri.Cvar_CheckRange( r_sunRayDecay, "0.5", "1", CV_FLOAT );
	ri.Cvar_SetDescription( r_sunRayDecay, "Sun-ray per-sample falloff along the sun march." );
#endif

	// SMAA has no cvar of its own: r_aa 2 selects it at the one preset every renderer runs (render_antialiasing.h). Its resources
	// are allocated when r_fbo 1 and the plan's SMAA quality is the per-frame dispatch gate; a change of r_aa re-runs
	// vk_update_post_process_pipelines through CVG_RENDERER. The edge threshold is a relative-luma delta (delta / max(L, eps)), so
	// it reads the same at LDR and HDR. SMAA reads and writes the tonemapped image (img 265) between vk_tonemap() and the HUD
	// pass, so the HUD stays sharp.

	// r_aa — the only anti-aliasing setting: 0 off, 1 TAA (default), 2 SMAA. TAA is the technique the renderer is built around;
	// SMAA stays as an option for the cases where TAA ghosting affects the player, and is discouraged otherwise. The two are
	// mutually exclusive. The mapping lives in render_antialiasing.h; every SMAA / temporal enable check reads R_AntialiasingPlan()
	// rather than the cvar.
	r_aa = ri.Cvar_Get( "r_aa", "1", CVAR_ARCHIVE | CVAR_NODEFAULT );
	// Published for the video menu (renderers without anti-aliasing publish 0 and the menu replaces the row with a note).
	ri.Cvar_Get( "r_aaSupported", "1", CVAR_TEMP );
	ri.Cvar_Set( "r_aaSupported", "1" );
	ri.Cvar_CheckRange( r_aa, "0", "2", CV_INTEGER );
	ri.Cvar_SetDescription( r_aa, RENDER_AA_CVAR_DESCRIPTION );
	ri.Cvar_SetGroup( r_aa, CVG_RENDERER );

	r_lerpLightstyles = ri.Cvar_Get( "r_lerpLightstyles", "1", CVAR_ARCHIVE );
	ri.Cvar_SetDescription(
		r_lerpLightstyles,
		"Interpolate lightstyle animation between pattern characters for smooth fading (1=on, 0=stepped 10Hz)." );
#endif // USE_VULKAN
}

#define EPSILON 1e-6f

/*
===============
R_Init
===============
*/
void R_Init( void )
{
#ifndef USE_VULKAN
	int err;
#endif
	byte *ptr;
	/* Recoverable init failure belongs to one R_Init attempt.  A frontend
	 * submission rejected during the previous level must not make the next map
	 * look like a fresh Vulkan capability failure. */
	s_re.initFailed = qfalse;

	R_LOG( rch_init, SEV_INFO, "----- R_Init -----\n" );

	// clear all our internal state
	memset( &tr, 0, sizeof( tr ) );
	memset( &backEnd, 0, sizeof( backEnd ) );
	memset( &tess, 0, sizeof( tess ) );
	memset( &glState, 0, sizeof( glState ) );

	// glconfig_t ABI tripwire. Was 11332; bumped to 11340 when vidWidthLogical/
	// vidHeightLogical (2 ints, +8 bytes) were appended for HiDPI font scaling.
	// All native modules (engine + renderer DLLs + gamecl/gamesv) are rebuilt
	// from the same tr_types.h, so they agree on the new size; this constant is
	// the human tripwire that forces that coordinated rebuild.
	if ( sizeof( glconfig_t ) != 11340 )
		ri.Terminate( TERM_UNRECOVERABLE, "Mod ABI incompatible: sizeof(glconfig_t) == %u != 11340",
					  (unsigned int)sizeof( glconfig_t ) );

	if ( (intptr_t)tess.xyz & 15 ) {
		R_LOG( rch_init, SEV_WARN, "tess.xyz not 16 byte aligned\n" );
	}
	memset( tess.constantColor255, 255, sizeof( tess.constantColor255 ) );

	//
	// init function tables
	//
	for ( int i = 0; i < FUNCTABLE_SIZE; i++ ) {
		tr.sinTable[i]	  = sin( DEG2RAD( i * 360.0f / FUNCTABLE_SIZE ) + 0.0001f );
		tr.squareTable[i] = ( i < FUNCTABLE_SIZE / 2 ) ? 1.0f : -1.0f;
		if ( i == 0 ) {
			tr.sawToothTable[i] = EPSILON;
		} else {
			tr.sawToothTable[i] = (float)i / FUNCTABLE_SIZE;
		}
		tr.inverseSawToothTable[i] = 1.0f - tr.sawToothTable[i];
		if ( i < FUNCTABLE_SIZE / 2 ) {
			if ( i < FUNCTABLE_SIZE / 4 ) {
				if ( i == 0 ) {
					tr.triangleTable[i] = EPSILON;
				} else {
					tr.triangleTable[i] = (float)i / ( FUNCTABLE_SIZE / 4 );
				}
			} else {
				tr.triangleTable[i] = 1.0f - tr.triangleTable[i - FUNCTABLE_SIZE / 4];
			}
		} else {
			tr.triangleTable[i] = -tr.triangleTable[i - FUNCTABLE_SIZE / 2];
		}
	}

	R_InitFogTable();

	R_NoiseInit();

	R_Register();

	max_polys	  = r_maxpolys->integer;
	max_polyverts = r_maxpolyverts->integer;

	// Allocate backEndData in a persistent arena so it survives
	// level teardown between async spawn phases AND shows up
	// in /meminfo as "RendererBackEnd". One allocation per arena; the
	// arena is destroyed only on full-shutdown teardown (RE_Shutdown's
	// code != REF_LEVEL_ONLY branch below). Re-grows when r_maxpolys /
	// r_maxpolyverts changes via vid_restart: destroy + recreate.
	{
		size_t bdSize = sizeof( *backEndData ) + sizeof( srfPoly_t ) * max_polys + sizeof( polyVert_t ) * max_polyverts;
		if ( !s_backEndStorage || s_backEndStorageSize < bdSize ) {
			if ( s_backEndArena ) {
				ri.Arena_Destroy( s_backEndArena );
				s_backEndArena = NULL;
			}
			/* +256 covers Arena_Alloc's 16-byte alignment padding plus a
			 * little internal arena header slack; the single allocation
			 * we make consumes bdSize bytes after alignment.
			 * ri.Arena_* bridges to qcommon/arena.c in the engine — the
			 * renderer DLL has no direct link to that translation unit. */
			s_backEndArena		 = ri.Arena_Create( "RendererBackEnd", bdSize + 256 );
			s_backEndStorage	 = ri.Arena_Alloc( s_backEndArena, bdSize, 16 );
			s_backEndStorageSize = bdSize;
			if ( !s_backEndStorage ) {
				ri.Terminate( TERM_UNRECOVERABLE, "R_Init: failed to allocate backEndData (%zu bytes)", bdSize );
			}
		}
		ptr = (byte *)s_backEndStorage;
	}
	backEndData			   = (backEndData_t *)ptr;
	backEndData->polys	   = (srfPoly_t *)( (char *)ptr + sizeof( *backEndData ) );
	backEndData->polyVerts = (polyVert_t *)( (char *)ptr + sizeof( *backEndData ) + sizeof( srfPoly_t ) * max_polys );

	R_InitNextFrame();

	InitOpenGL();

	// If InitOpenGL set the recoverable-init-failure flag via R_DeclineInit
	// (e.g. bindless caps decline), bail out of R_Init before R_InitImages
	// and the rest of the texture/pipeline/shader setup — they all assume a
	// working Vulkan state. cl_main's post-BeginRegistration poll picks up
	// re.initFailed and advances cl_renderer to the next renderer.
	if ( s_re.initFailed ) {
		R_LOG( rch_init, SEV_INFO, "R_Init: bailing — renderer declined init (initFailed=qtrue)\n" );
		return;
	}

	R_InitImages();

#ifdef USE_VULKAN
	// eagerly populate the particle pipeline's per-class
	// sampler array (binding 3) with tr.whiteImage now that
	// R_InitImages has created it. vk_init_particle runs from
	// InitOpenGL above — earlier than R_InitImages — so it cannot
	// touch this binding itself. Re-runs on every R_Init, so
	// vid_restart correctly repopulates against the freshly-recreated
	// tr.whiteImage.
	vk_init_particle_textures();

	// Same eager-init for the decal projector's per-texture sampler array
	// (binding 2): vk_init_decal also runs from InitOpenGL before R_InitImages,
	// so its binding-2 array can only be populated here, against tr.whiteImage.
	vk_init_decal_textures();

	// Atmospheric render descriptors borrow the same shared scene-depth view as
	// particles and decals.  On cold boot that view is published by
	// vk_init_descriptors before R_InitImages, while the image registry itself is
	// only complete here.  Build the atmospheric cohort at this common, stable
	// boundary instead of speculatively during the earlier descriptor pass.
	vk_atmospheric_write_descriptors();

	// Same eager-init pattern for the shared primitive-shader image
	// registry consumed by the ribbon pipeline (binding 2). All 64
	// slots default to tr.whiteImage; per-shader registrations via
	// RE_RegisterPrimitiveShader (called later from cgame init)
	// overwrite the slots they need.
	vk_init_primitive_shader_images();
#endif

	VarInfo();

#ifdef USE_VULKAN
	vk_create_pipelines();
#endif

	R_InitShaders();

	R_InitSkins();

	R_ModelInit();

	R_InitFreeType();

#ifndef USE_VULKAN
	err = qglGetError();
	if ( err != GL_NO_ERROR )
		R_LOG( rch_init, SEV_WARN, "glGetError() = 0x%x\n", err );
#endif

	R_LOG( rch_init, SEV_INFO, "----- finished R_Init -----\n" );
}


/*
===============
RE_RegisterPersistentCommands
RE_RemovePersistentCommands

process-lifetime command registration.

The screenshot family + sibling introspection commands used to be added by
R_Register (per-level) and removed by the RE_Shutdown loop, which meant they
were absent during every REF_LEVEL_ONLY window — including the loading screen.
They are now registered ONCE per renderer-DLL load from GetRefAPI, and removed
only when the DLL is about to be unloaded (RE_Shutdown's code != REF_LEVEL_ONLY
path). Function-pointer targets live in this DLL so the lifecycle correctly
matches DLL load/unload, not level transitions.
===============
*/
static void RE_RegisterPersistentCommands( void )
{
	ri.Cmd_AddCommand( "imagelist", R_ImageList_f );
	ri.Cmd_AddCommand( "testdds", R_TestDDS_f );
	// Phase 7.15.4-b test harness (default-inert, manual, render-thread): force-evict
	// N oldest unpinned textures, and restore evicted ones — exercises the
	// vk_ral_reregister_image round-trip without the real pressure-driven eviction.
	ri.Cmd_AddCommand( "r_texEvictForce", R_TexEvictForce_f );
	ri.Cmd_AddCommand( "r_texReregisterAll", R_TexReregisterAll_f );
	ri.Cmd_AddCommand( "r_texResidencyBudgetTest", R_TexResidencyBudgetTest_f );
	ri.Cmd_AddCommand( "r_texResidencyMipTest", R_TexResidencyMipTest_f );
	ri.Cmd_AddCommand( "r_texResidencyMaterialTest", R_TexResidencyMaterialTest_f );
	// Phase 7.15.4-c synthetic-pressure test (default-inert): drive the AUTOMATIC
	// eviction drain without real CRITICAL pressure (~4% never triggers it).
	ri.Cmd_AddCommand( "r_texEvictPressureTest", R_TexEvictPressureTest_f );
	ri.Cmd_AddCommand( "shaderlist", R_ShaderList_f );
	ri.Cmd_AddCommand( "skinlist", R_SkinList_f );
	ri.Cmd_AddCommand( "modellist", R_Modellist_f );
	// `screenshot` grammar lives in src/engine/render/frontend/tr_screenshot.c — one
	// shared parser across all renderer DLLs.
	R_ScreenshotRegisterCommands();
	ri.Cmd_AddCommand( "gfxinfo", GfxInfo_f );
	ri.Cmd_AddCommand( "bspdump", Cmd_BSPDump_f );
#ifdef USE_VULKAN
	ri.Cmd_AddCommand( "vkinfo", VkInfo_f );
	ri.Cmd_AddCommand( "ral_textures", vk_ral_textures_diag_dump );
#endif
}

static void RE_RemovePersistentCommands( void )
{
	ri.Cmd_RemoveCommand( "imagelist" );
	ri.Cmd_RemoveCommand( "testdds" );
	ri.Cmd_RemoveCommand( "shaderlist" );
	ri.Cmd_RemoveCommand( "skinlist" );
	ri.Cmd_RemoveCommand( "modellist" );
	R_ScreenshotUnregisterCommands();
	ri.Cmd_RemoveCommand( "gfxinfo" );
	ri.Cmd_RemoveCommand( "bspdump" );
#ifdef USE_VULKAN
	ri.Cmd_RemoveCommand( "vkinfo" );
	ri.Cmd_RemoveCommand( "ral_textures" );
#endif
}


/*
===============
RE_Shutdown
===============
*/
static void RE_Shutdown( refShutdownCode_t code )
{
	R_LOG( rch_init, SEV_INFO, "RE_Shutdown( %i )\n", code );

	// the persistent introspection + screenshot command set
	// is owned by RE_RegisterPersistentCommands / RE_RemovePersistentCommands.
	// Only deregister when the DLL is about to be unloaded (any path other
	// than REF_LEVEL_ONLY — CL_ShutdownRef unconditionally unloads the DLL
	// after re.Shutdown returns). On REF_LEVEL_ONLY we deliberately keep them
	// alive so screenshots etc. continue to work across map transitions.
	if ( code != REF_LEVEL_ONLY ) {
		RE_RemovePersistentCommands();
	}

	// `shaderstate` is never registered in renderervk's R_Register, but the
	// removal is preserved as a defensive no-op (matches the historical
	// behaviour of the RE_Shutdown removal loop, and harmlessly catches the
	// case where a future patch starts registering it).
	ri.Cmd_RemoveCommand( "shaderstate" );

	// Release the prop lightmap page-pointer array. The image_t* within it are
	// registration-owned and retired by R_DeleteTextures; only the ri.Malloc'd array itself
	// needs explicit cleanup.
	if ( tr.propLightmaps ) {
		ri.Free( tr.propLightmaps );
		tr.propLightmaps	= NULL;
		tr.numPropLightmaps = 0;
		tr.maxPropLightmaps = 0;
	}

	// Destroy textures unconditionally — including for REF_LEVEL_ONLY.
	//
	// The host releases registration storage after shutdown returns.
	// Retire all GPU images while tr.images still points to live records.
	//
	// RAL texture children are retired before their texture owners; pair
	// R_DeleteTextures with vk_release_resources so the order stays exact.
	//
	// Teardown window: from here the renderer releases GPU resources (textures,
	// then the RAL backend / adopted images / pipelines). Do NOT pump a render
	// frame in this window — it would reference freed GPU resources mid-tear-down.
	R_DeleteTextures();
#ifdef USE_VULKAN
	if ( code != REF_LEVEL_ONLY ) {
		// Temporal's active-only generic layout borrows the RAL bindless BGL.
		// Release layout -> targets -> A2a payload/adoption while that parent and
		// the backend are still alive; raw entMat teardown remains in vk_shutdown.
		vk_temporal_motion_release_before_ral_shutdown();
	}
	// destroyWindow gate threaded through
	// so REF_LEVEL_ONLY (map-transition partial teardown) leaves the RAL
	// backend + sibling pipelines + adopted bindgroups alive across the
	// transition. Mirrors vk_shutdown's preservation of vk.device et al.
	// REF_LEVEL_ONLY = 0 = !destroyWindow ⇒ vk_ral_textures_shutdown
	// returns after the diag dump. REF_KEEP_WINDOW / REF_DESTROY_WINDOW /
	// REF_UNLOAD_DLL run the full teardown.
	vk_ral_textures_shutdown( code != REF_LEVEL_ONLY );
	vk_release_resources();
#endif

	if ( code != REF_LEVEL_ONLY ) {
		R_DoneFreeType();
	}

#ifdef USE_VULKAN
	if ( r_device->modificationCount != s_r_device_mod ) {
		code = REF_UNLOAD_DLL;
	}
#endif

	// shut down platform specific OpenGL/Vulkan stuff
	if ( code != REF_LEVEL_ONLY ) {
#ifdef USE_VULKAN
		vk_shutdown( code );

		memset( &glState, 0, sizeof( glState ) );

		if ( code != REF_KEEP_WINDOW ) {
			if ( ri.VKimp_Shutdown ) {
				ri.VKimp_Shutdown( code == REF_UNLOAD_DLL ? qtrue : qfalse );
			}
			memset( &glConfig, 0, sizeof( glConfig ) );
		}
#else
		R_ClearSymTables();
		memset( &glState, 0, sizeof( glState ) );

		if ( code != REF_KEEP_WINDOW ) {
			if ( ri.GLimp_Shutdown ) {
				ri.GLimp_Shutdown( code == REF_UNLOAD_DLL ? qtrue : qfalse );
			}
			memset( &glConfig, 0, sizeof( glConfig ) );
		}
#endif
	}

	if ( code != REF_LEVEL_ONLY ) {
		ri.FreeAll();
		// Also release the persistent backEndData arena.
		if ( s_backEndArena ) {
			ri.Arena_Destroy( s_backEndArena );
			s_backEndArena = NULL;
		}
		s_backEndStorage	 = NULL;
		s_backEndStorageSize = 0;
	}

	tr.registered = qfalse;
	tr.inited	  = qfalse;
}


/*
=============
RE_EndRegistration

Touch all images to make sure they are resident
=============
*/
static void RE_EndRegistration( void )
{
#ifdef USE_VULKAN
	vk_wait_idle();
#if defined(__APPLE__) && defined(USE_PMLIGHT)
	wired_vk_prepare_linear_light();
#endif
	// command buffer is not in recording state at this stage
	// so we can't issue RB_ShowImages() there
#else
	R_IssuePendingRenderCommands();
	if ( !ri.Sys_LowPhysicalMemory() ) {
		RB_ShowImages();
	}
#endif
}

static void FrontendDecline( qboolean ok, const char *operation )
{
	if ( ok )
		return;
	R_LOG( rch_init, SEV_WARN, "RAL frontend submission rejected %s\n", operation );
	R_DeclineInit();
}

static void FrontendDestroyDirectionalLighting( void ) {
	ralBackend_t *backend = vk_ral_get_backend();
	if ( s_frontendDirectionalLighting && backend )
		(void)RalVulkan_LightingDestroy( backend, s_frontendDirectionalLighting,
			&s_frontendDirectionalLightingReceipt );
	s_frontendDirectionalLighting = NULL;
	memset( &s_frontendDirectionalLightingReceipt, 0,
		sizeof( s_frontendDirectionalLightingReceipt ) );
}

static qboolean FrontendUploadDirectionalLighting( void ) {
	const renderDirectionalLightingRecord_t *record;
	ralLightingRuntimePlan_t plan;
	ralStaticLightingCapabilities_t capabilities = { qtrue, qtrue, qtrue, qtrue };
	ralBackend_t *backend = vk_ral_get_backend();
	uint64_t digest;
	FrontendDestroyDirectionalLighting();
	if ( s_frontendLightingSidecar.status ==
			RENDER_LIGHTING_SIDECAR_MISSING_COMPATIBILITY ) return qtrue;
	if ( !backend || !RenderSubmission_DirectionalLightingSnapshot(
			&s_frontendSubmission, &record, &digest ) || !record || !digest
			|| !Ral_LightingRuntimePlanBuild( RAL_BACKEND_VULKAN,
				record->artifact.artifactGeneration, record->ownedArtifactBytes,
				record->artifactByteLength, &record->artifact, &capabilities,
				&plan ) ) return qfalse;
	return RalVulkan_LightingUpload( backend, record->ownedArtifactBytes,
		record->artifactByteLength, &plan, &s_frontendDirectionalLighting,
		&s_frontendDirectionalLightingReceipt );
}

static qboolean s_frontendResetRegistrationAssets;

static void wired_vk_begin_registration( glconfig_t *config )
{
	// Loading UI may still use the old handles between shutdown and registration.
	// Once the last world is gone, retire their immutable BSP-local texture keys
	// before R_Init registers any images for the next level.
	if ( s_frontendResetRegistrationAssets ) {
		if ( !RenderSubmission_ResetRegistrationAssets( &s_frontendSubmission ) ) {
			FrontendDecline( qfalse, "registration-assets-reset" );
			return;
		}
		s_frontendResetRegistrationAssets = qfalse;
	}
	memset(wired_vk_light_models,0,sizeof(wired_vk_light_models));
	memset(wired_vk_light_batches,0,sizeof(wired_vk_light_batches));
	RE_BeginRegistration( config );
}

static void FrontendShutdown( refShutdownCode_t code )
{
	wired_light_editor_detach( &s_frontendSubmission );
	s_frontendLoadedWorld = NULL;
	s_frontendActiveWorldIndex = -1;
	if ( s_frontendSubmission.frameOpen )
		RenderSubmission_CancelFrame( &s_frontendSubmission );
	FrontendDestroyDirectionalLighting();
	(void)RenderSubmission_PublishMaterialFactors(
		&s_frontendSubmission, 0u, NULL, 0u );
	RenderMaterialRuntimeOwner_Destroy( &s_frontendMaterialRuntimeOwner );
	wired_light_cache_shutdown( &s_frontendSubmission );
	RE_Shutdown( code );
	s_frontendResetRegistrationAssets = ( code == REF_LEVEL_ONLY );
	if ( code == REF_LEVEL_ONLY && !RenderSubmission_ResetEffectRegistries( &s_frontendSubmission ) )
		R_LOG( rch_init, SEV_WARN, "RAL frontend effect registry reset failed during level shutdown\n" );
	if ( code != REF_LEVEL_ONLY ) {
		memset( s_frontendLoadedWorlds, 0, sizeof( s_frontendLoadedWorlds ) );
		RenderSubmission_Reset( &s_frontendSubmission );
		memset( &s_frontendPublished, 0, sizeof( s_frontendPublished ) );
		s_frontendLastLoggedWorldDigest = 0u;
		s_frontendLoggedCompleteReceipt = qfalse;
		s_frontendLoggedIrradianceReceipt = qfalse;
		s_frontendEmissiveProxiesBridged = qfalse;
	}
}

static qboolean FrontendResolveMaterialRuntimeResource( void *context,
		uint64_t cacheKeyHash, ralMaterialRuntimeResource_t *outResource )
{
	const ralMaterialRuntimeResource_t *match = NULL;
	const image_t *matchedImage = NULL;
	(void)context;
	if ( !cacheKeyHash || !outResource ) return qfalse;
	for ( int i = 0; i < tr.numImages; ++i ) {
		const image_t *image = tr.images[i];
		if ( !image || image->ralTextureCacheKeyReady != qtrue
				|| image->ralMaterialRuntimeResource.cacheKeyHash
					!= cacheKeyHash ) continue;
		if ( match || !Ral_TextureResourceReceiptValid(
				&image->ralMaterialRuntimeResource.resource ) ) {
			R_LOG( rch_init, SEV_WARN,
				"RAL Vulkan material resource rejected key=%llu name=%s flags=%u previous=%s previousFlags=%u reason=%s\n",
				(unsigned long long)cacheKeyHash, image->imgName,
				(unsigned)image->flags, matchedImage ? matchedImage->imgName : "none",
				matchedImage ? (unsigned)matchedImage->flags : 0u,
				match ? "duplicate" : "invalid" );
			return qfalse;
		}
		match = &image->ralMaterialRuntimeResource;
		matchedImage = image;
	}
	if ( !match ) {
		R_LOG( rch_init, SEV_WARN,
			"RAL Vulkan material resource rejected key=%llu reason=missing\n",
			(unsigned long long)cacheKeyHash );
		return qfalse;
	}
	*outResource = *match;
	return qtrue;
}

static qboolean FrontendPublishMaterialRuntimeWorld( const mapFile_t *bsp,
		int worldIndex )
{
#if defined( NDEBUG )
	renderMaterialPackageDiagnostic_t diagnostic;
	const renderMaterialRuntimeCatalog_t *catalog;
	renderMaterialFactorPublicationEntry_t factorEntries[
		RENDER_SUBMISSION_MAX_MATERIALS];
	uint32_t factorEntryCount = 0u;
	uint64_t generation;
	if ( s_frontendMaterialRuntimeOwner.ready != qtrue
			&& !RenderMaterialRuntimeOwner_Init(
				&s_frontendMaterialRuntimeOwner, &ri ) ) return qfalse;
	if ( !RenderSubmission_WorldLifecycleGeneration( &s_frontendSubmission,
			worldIndex, &generation ) ) return qfalse;
	memset( &diagnostic, 0, sizeof( diagnostic ) );
	if ( !RenderMaterialRuntimeOwner_PublishWorld(
			&s_frontendMaterialRuntimeOwner, bsp, worldIndex, generation,
			FrontendResolveMaterialRuntimeResource, NULL, &diagnostic ) ) {
		R_LOG( rch_init, SEV_WARN,
			"RAL cooked material catalog rejected world=%d reason=%u item=%u runtime=%u key=%llu\n",
			worldIndex, (unsigned)diagnostic.reason,
			(unsigned)diagnostic.itemIndex,
			(unsigned)diagnostic.runtime.reason,
			(unsigned long long)diagnostic.runtime.cacheKeyHash );
		return qfalse;
	}
	catalog = RenderMaterialRuntimeOwner_World(
		&s_frontendMaterialRuntimeOwner, worldIndex );
	if ( !catalog ) return qfalse;
	for ( uint32_t entry = 0u; entry < catalog->entryCount; ++entry ) {
		const char *name = catalog->entries[entry].semanticName;
		const ralMaterialRuntimePlan_t *plan = &catalog->entries[entry].plan;
		qhandle_t handle = RenderSubmission_MaterialHandle(
			&s_frontendSubmission, name );
		renderMaterialSnapshot_t snapshot;
		ralTextureResourceReceipt_t selected;
		ralMaterialRuntimeResource_t resident;
		if ( !plan || handle <= 0
				|| !RenderSubmission_MaterialSnapshot( &s_frontendSubmission,
					handle, &snapshot ) ) {
			R_LOG( rch_init, SEV_WARN, "RAL Vulkan catalog material=%s reason=snapshot\n", name );
			return qfalse;
		}
		if ( plan->bindingCount == 0u
				&& ( snapshot.noDraw || plan->dependencyCount == 0u ) ) continue;
		if ( snapshot.skyBox ) {
			if ( !wired_sky_bindings_ready( &s_frontendSubmission, &snapshot, plan,
					RAL_BACKEND_VULKAN ) ) return qfalse;
			continue;
		}
		if ( snapshot.textureCacheKeyReady != qtrue
				|| !RenderMaterialRuntimeCatalog_ResolveTexture( catalog, name,
					snapshot.textureCacheKeyHash, &selected )
				|| selected.backendType != RAL_BACKEND_VULKAN
				|| !FrontendResolveMaterialRuntimeResource( NULL,
					snapshot.textureCacheKeyHash, &resident )
				|| !Ral_TextureResourceReceiptExact( &selected,
					&resident.resource ) ) {
			R_LOG( rch_init, SEV_WARN, "RAL Vulkan catalog material=%s reason=texture-binding key=%llu\n",
				name, (unsigned long long)snapshot.textureCacheKeyHash );
			return qfalse;
		}
	}
	for ( uint32_t entry = 0u; entry < catalog->entryCount; ++entry ) {
		const renderMaterialRuntimeCatalogEntry_t *catalogEntry =
			&catalog->entries[entry];
		qhandle_t handle = RenderSubmission_MaterialHandle(
			&s_frontendSubmission, catalogEntry->semanticName );
		if ( handle <= 0 || factorEntryCount >= RENDER_SUBMISSION_MAX_MATERIALS )
			return qfalse;
		factorEntries[factorEntryCount].material = handle;
		factorEntries[factorEntryCount++].factors =
			catalogEntry->plan.material.material.factors;
	}
	if ( !RenderSubmission_PublishMaterialFactors( &s_frontendSubmission,
			catalog->runtimeGeneration, factorEntries,
			factorEntryCount ) ) return qfalse;
#else
	(void)bsp; (void)worldIndex;
#endif
	return qtrue;
}

static shader_t *FrontendShaderByName( const char *name,
		qhandle_t preferredHandle )
{
	shader_t *shader = NULL;
	if ( preferredHandle > 0 && preferredHandle < tr.numShaders )
		shader = tr.shaders[preferredHandle];
	if ( !shader || Q_stricmp( shader->name, name ) ) {
		shader = NULL;
		for ( int index = 0; index < tr.numShaders; ++index ) {
			shader_t *candidate = tr.shaders[index];
			if ( candidate && !candidate->defaultShader
					&& !Q_stricmp( candidate->name, name ) ) {
				shader = candidate;
				break;
			}
		}
	}
	if ( shader && shader->remappedShader ) shader = shader->remappedShader;
	return shader;
}

static image_t *FrontendMaterialBaseImage( const char *name,
		qhandle_t preferredHandle )
{
	shader_t *shader = FrontendShaderByName( name, preferredHandle );
	if ( !shader ) return NULL;
	for ( int stageIndex = 0; stageIndex < shader->numUnfoggedPasses;
			++stageIndex ) {
		shaderStage_t *stage = shader->stages[stageIndex];
		if ( !stage ) continue;
		/* Multitexture collapse can leave the lightmap in bundle 0 and
		 * the authored colour image in bundle 1 (e.g. iron01_m). */
		for ( int bundle = 0; bundle < 2; ++bundle ) {
			image_t *image = stage->bundle[bundle].image[0];
			if ( image && image->ralTextureCacheKeyReady
					&& Ral_TextureCacheKeyValid( &image->ralTextureCacheKey )
					&& Ral_TextureResourceReceiptValid(
						&image->ralMaterialRuntimeResource.resource ) ) return image;
		}
	}
	return NULL;
}

static qboolean wired_vk_light_diffuse( const char *name, float mean[3], wiredDiffuseMap_t *map )
{
	image_t *image = FrontendMaterialBaseImage( name, 0 );
	if ( !image || !image->diffuseMeanReady ) return qfalse;
	VectorCopy( image->diffuseMean, mean );
	if ( image->diffuseMap ) *map = *image->diffuseMap;
	return qtrue;
}

static qhandle_t FrontendRegisterSkyTexture( image_t *image, qboolean clamp )
{
	byte *pixels = NULL;
	uint32_t width = 0u, height = 0u;
	char resolved[MAX_QPATH];
	qhandle_t handle;
	if ( !image || image == tr.defaultImage || !image->imgName
			|| !image->imgName[0] || !image->ralTextureCacheKeyReady
			|| !Ral_TextureCacheKeyValid( &image->ralTextureCacheKey )
			|| !RenderImage_DecodeRgba8( image->imgName, &pixels, &width,
				&height, resolved ) ) return 0;
	handle = RenderSubmission_RegisterStageTexture( &s_frontendSubmission,
		RENDER_ASSET_MATERIAL, image->imgName, clamp, pixels, width, height );
	if ( handle && !RenderSubmission_SetTextureCacheKey( &s_frontendSubmission,
			handle, &image->ralTextureCacheKey ) ) handle = 0;
	ri.Free( pixels );
	return handle;
}

static qhandle_t FrontendResolveSkyStage( void *context,
		const renderMaterialScriptStage_t *source, const char *name )
{
	const shader_t *shader = (const shader_t *)context;
	char canonical[MAX_QPATH];
	if ( !shader || !source || !name || !name[0] ) return 0;
	if ( ri.FS_ResolveResource && ri.FS_ResolveResource( name, canonical,
			sizeof( canonical ), NULL, NULL, NULL ) ) name = canonical;
	// The existing renderer already resolved every image, including animMap
	// frames. Borrow those exact identities/samplers, not a second image loader
	// or an approximation using the collapsed pass's first bundle.
	for ( int pass = 0; pass < shader->numUnfoggedPasses; ++pass ) {
		const shaderStage_t *stage = shader->stages[pass];
		if ( !stage ) continue;
		for ( unsigned bundle = 0u; bundle < NUM_TEXTURE_BUNDLES; ++bundle ) {
			const textureBundle_t *images = &stage->bundle[bundle];
			const int count = images->numImageAnimations > 0
				? images->numImageAnimations : 1;
			for ( int frame = 0; frame < count && frame < MAX_IMAGE_ANIMATIONS; ++frame ) {
				image_t *image = images->image[frame];
				if ( !image || Q_stricmp( image->imgName, name )
						|| ( ( image->flags & IMGFLAG_CLAMPTOEDGE ) != 0 )
							!= ( source->clampToEdge != qfalse ) ) continue;
				return FrontendRegisterSkyTexture( image, source->clampToEdge );
			}
		}
	}
	R_LOG( rch_init, SEV_WARN, "sky material '%s': no exact resident stage image '%s' (clamp=%u)\n",
		shader->name, name, (unsigned)source->clampToEdge );
	return 0;
}

static qboolean FrontendPublishSkyStages( qhandle_t material,
		qhandle_t legacyHandle, const renderMaterialScriptEntry_t *scripted )
{
	renderMaterialStageSnapshot_t stages[RENDER_MATERIAL_MAX_STAGES];
	shader_t *shader = FrontendShaderByName( scripted->name, legacyHandle );
	if ( !scripted->stageCount ) return qtrue;
	if ( !shader || !RenderMaterialScript_BuildStages( scripted,
			FrontendResolveSkyStage, shader, stages )
			|| !RenderSubmission_SetMaterialStages( &s_frontendSubmission,
				material, stages, scripted->stageCount ) ) return qfalse;
	// Registration-only diagnostic, controlled by the existing renderer.init
	// channel in both builds; do not depend on a Debug-only probe readback cvar.
	{
		unsigned frames = 0u, tcmods = 0u;
		for ( unsigned i = 0u; i < scripted->stageCount; ++i ) {
			frames += stages[i].animationFrameCount;
			tcmods += stages[i].tcModCount;
		}
		R_LOG( rch_init, SEV_INFO, "%s material '%s': published stages=%u animation-frames=%u tcmods=%u\n",
			scripted->sky ? "sky" : "emissive", scripted->name, scripted->stageCount, frames, tcmods );
	}
	return qtrue;
}

static qboolean FrontendPublishSkyTextures( qhandle_t material,
		qhandle_t legacyHandle, const char *name,
		const ralMaterialSourceSky_t *source )
{
	shader_t *shader;
	qhandle_t outer[RAL_MATERIAL_SKY_FACE_COUNT] = { 0 };
	qhandle_t inner[RAL_MATERIAL_SKY_FACE_COUNT] = { 0 };
	if ( material <= 0 || !name || !source ) return qfalse;
	shader = FrontendShaderByName( name, legacyHandle );
	if ( !shader ) return qfalse;
	for ( uint32_t face = 0u; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face ) {
		if ( source->outerBox
				&& !( outer[face] = FrontendRegisterSkyTexture(
					shader->sky.outerbox[face], qtrue ) ) ) return qfalse;
		if ( source->innerBox
				&& !( inner[face] = FrontendRegisterSkyTexture(
					shader->sky.innerbox[face], qtrue ) ) ) return qfalse;
	}
	return RenderSubmission_SetMaterialAuthoredSkyTextures(
		&s_frontendSubmission, material, outer, inner );
}

static qhandle_t FrontendEnsureMaterial( renderAssetKind_t kind,
		const char *name, qhandle_t legacyHandle )
{
	static const byte fallbackPixel[4] = { 255u, 255u, 255u, 255u };
	qhandle_t material = RenderSubmission_MaterialHandle( &s_frontendSubmission, name );
	// A registration can outlive the level images. Resolve BSP-local miptex
	// again before publishing the new world's cooked resource catalog.
	if ( material ) {
		char embedded[MAX_QPATH];
		if ( s_frontendEmbeddedTextureWorld &&
				RenderQ1Miptex_MaterialImage( s_frontendEmbeddedTextureWorld, name, embedded ) ) {
			image_t *image = R_FindImageFile( embedded, IMGFLAG_MIPMAP | IMGFLAG_PICMIP );
			if ( !image || !image->ralTextureCacheKeyReady ||
					!RenderSubmission_SetMaterialTextureCacheKey( &s_frontendSubmission,
						material, &image->ralTextureCacheKey ) ) return 0;
		}
		return material;
	}
	material = RenderSubmission_RegisterMaterialImage( &s_frontendSubmission, kind,
		name, qtrue, fallbackPixel, 1u, 1u );
	if ( material && kind == RENDER_ASSET_MATERIAL ) {
		renderMaterialScriptEntry_t scripted;
		if ( RenderMaterialScript_Lookup( &s_frontendMaterialScripts, name,
				&scripted ) ) {
			/* Vulkan's legacy draw parser remains the raster implementation during
			 * cutover, but sky authority must be published through the same
			 * backend-neutral submission contract as Metal/OpenGL/WebGPU. */
			FrontendDecline( RenderSubmission_SetMaterialSky(
				&s_frontendSubmission, material, scripted.sky ), "material-sky" );
			FrontendDecline( RenderSubmission_SetMaterialNoDraw(
				&s_frontendSubmission, material, scripted.noDraw ), "material-nodraw" );
			if ( scripted.sky ) {
				FrontendDecline( FrontendPublishSkyStages( material,
					legacyHandle, &scripted ), "material-sky-stages" );
				FrontendDecline( RenderSubmission_SetMaterialAuthoredSkySource(
					&s_frontendSubmission, material, &scripted.skySource ),
					"material-authored-sky" );
				FrontendDecline( FrontendPublishSkyTextures( material,
					legacyHandle, name, &scripted.skySource ),
					"material-authored-sky-textures" );
				FrontendDecline( RenderSubmission_SetMaterialSkyBox(
					&s_frontendSubmission, material,
					scripted.skyBoxPrefix[0] ? qtrue : qfalse ),
					"material-skybox" );
				FrontendDecline( RenderSubmission_SetMaterialSkyCloudHeight(
					&s_frontendSubmission, material, scripted.skyCloudHeight ),
					"material-sky-height" );
				FrontendDecline( RenderSubmission_SetMaterialSkyProjection(
					&s_frontendSubmission, material, scripted.skyScale,
					scripted.skyScroll ), "material-sky-projection" );
			}
			if ( scripted.hasLighting || scripted.surfaceLight > 0 ) {
				// Share the resident animMap frames and wave operands with the GI producer.
				if ( !scripted.sky ) {
					for ( unsigned i = 0; i < scripted.stageCount; ++i ) {
						const renderMaterialScriptStage_t *stage = scripted.stages+i;
						if ( stage->animationFrameCount <= 1 && stage->rgbGen != RAL_MATERIAL_COLOR_WAVE &&
							stage->alphaGen != RAL_MATERIAL_ALPHA_WAVE ) continue;
						if ( !FrontendPublishSkyStages( material, legacyHandle, &scripted ) )
							R_LOG( rch_init, SEV_WARN, "Using static emission for '%s'\n", name );
						break;
					}
				}
				// The shared light cache also needs the emitting sides of a surface.
				FrontendDecline( RenderSubmission_SetMaterialCullMode(
					&s_frontendSubmission, material, scripted.cullMode ), "material-lighting-cull" );
				FrontendDecline( RenderMaterialScript_ApplyLighting(
					&s_frontendMaterialScripts, name, &s_frontendSubmission,
					material ), "material-lighting" );
			}
		}
	}
	if ( material ) {
		/* A Quake 1 world material draws its embedded miptex: the image is loaded by the cook's reference ("<bsp>#<miptex>",
		 * render_q1_miptex.h) with the implicit-world flags, so its published identity is the cooked texture key. */
		char embeddedImage[MAX_QPATH];
		image_t *image = s_frontendEmbeddedTextureWorld
			&& RenderQ1Miptex_MaterialImage( s_frontendEmbeddedTextureWorld, name, embeddedImage )
			? R_FindImageFile( embeddedImage, IMGFLAG_MIPMAP | IMGFLAG_PICMIP ) : NULL;
		if ( !image || !image->ralTextureCacheKeyReady ) image = FrontendMaterialBaseImage( name, legacyHandle );
		if ( image ) FrontendDecline( RenderSubmission_SetMaterialTextureCacheKey(
			&s_frontendSubmission, material, &image->ralTextureCacheKey ),
			"material-texture-identity" );
	}
	return material;
}

static void FrontendSyncLegacyWorldMaterialState( void )
{
	const renderWorldSnapshot_t *world = &s_frontendSubmission.worldSnapshot;
	if ( !tr.world || !world->ready || !world->batches ) return;
	for ( uint32_t i = 0u; i < world->batchCount; ++i ) {
		const renderWorldBatch_t *batch = &world->batches[i];
		const renderMaterialSnapshot_t *material;
		shader_t *legacy;
		if ( batch->sourceSurfaceIndex >= (uint32_t)tr.world->numsurfaces ) continue;
		legacy = tr.world->surfaces[batch->sourceSurfaceIndex].shader;
		if ( !legacy ) continue;
		VectorClear( legacy->emissionRadiance );
		Vector4Set( legacy->materialBaseColor, 1.0f, 1.0f, 1.0f, 1.0f );
		Vector4Set( legacy->materialFactors, -1.0f, 1.0f, 1.0f, 1.0f );
		legacy->materialFactorsReady = qfalse;
		legacy->materialPbrAuthored = qfalse;
		if ( batch->baseMaterial <= 0 ) continue;
		material = RenderSubmission_MaterialSnapshotView( &s_frontendSubmission,
			batch->baseMaterial );
		if ( !material ) continue;
		if ( material->lighting.ready == qtrue )
			for ( uint32_t channel = 0u; channel < 3u; ++channel )
				legacy->emissionRadiance[channel] =
					(float)material->lighting.emissionRadianceQ16[channel]
					/ (float)RENDER_MATERIAL_LIGHTING_Q16_ONE;
		if ( material->factors.ready == qtrue ) {
			Vector4Copy( material->factors.factors.baseColor,
				legacy->materialBaseColor );
			legacy->materialFactors[0] = material->factors.factors.metallic;
			legacy->materialFactors[1] = material->factors.factors.roughness;
			legacy->materialFactors[2] =
				material->factors.factors.occlusionStrength;
			legacy->materialFactors[3] = 1.0f;
			legacy->materialFactorsReady = qtrue;
			if ( s_frontendActiveWorldIndex >= 0 ) {
				uint32_t materialIndex;
				if ( RenderSubmission_MaterialIndex( &s_frontendSubmission,
						batch->baseMaterial, &materialIndex ) )
					legacy->materialPbrAuthored =
						s_frontendPbrAuthored[s_frontendActiveWorldIndex][materialIndex]
						? qtrue : qfalse;
			}
		}
	}
}

static qhandle_t FrontendRegister( renderAssetKind_t kind, const char *name, qhandle_t handle )
{
	if ( handle > 0 ) {
		if ( kind == RENDER_ASSET_MATERIAL || kind == RENDER_ASSET_MSDF ||
			 kind == RENDER_ASSET_PRIMITIVE_MATERIAL || kind == RENDER_ASSET_LIGHTMAP ) {
			qhandle_t material = FrontendEnsureMaterial( kind, name, handle );
			FrontendDecline( material > 0, "material" );
			if ( handle < MAX_SHADERS ) wired_vk_material_handles[handle] = material;
		}
		else FrontendDecline( RenderSubmission_RecordAsset( &s_frontendSubmission,
			kind, name, handle ), "asset" );
	}
	return handle;
}

// Decode once at registration, never during GI sampling.
static qboolean wired_vk_light_snapshot( qhandle_t handle, renderModelSnapshot_t *out )
{
	if ( handle <= 0 || handle >= MAX_MOD_KNOWN ) return qfalse;
	model_t *model = R_GetModelByHandle(handle);
	if ( !model || model->index != handle ) return qfalse;
	if ( !RenderSubmission_ModelSnapshot(&s_frontendSubmission,wired_vk_light_models[handle],out) ) {
		return qfalse;
	}
	if ( wired_vk_light_batches[handle] ) out->batches = wired_vk_light_batches[handle];
	return qtrue;
}

// Keep the frontend material handles separate from legacy shader indices.
static void wired_vk_light_bind_batches( qhandle_t handle )
{
	renderModelSnapshot_t mesh;
	if ( wired_vk_light_batches[handle] || !wired_vk_light_snapshot(handle,&mesh) ||
		mesh.format == RENDER_MODEL_INLINE_BSP || !mesh.batches || !mesh.batchCount ||
		mesh.batchCount > RENDER_SUBMISSION_MAX_MODEL_BATCHES ) return;
	model_t *model = R_GetModelByHandle(handle);
	renderModelBatch_t *batches = ri.RegistrationAlloc(mesh.batchCount*sizeof(*batches));
	memcpy(batches,mesh.batches,mesh.batchCount*sizeof(*batches));
	md3Surface_t *surface = model->type == MOD_MESH && model->md3[0] ?
		(md3Surface_t *)((byte *)model->md3[0]+model->md3[0]->ofsSurfaces) : NULL;
	for ( unsigned i = 0; i < mesh.batchCount; ++i ) {
		const char *name = batches[i].materialName;
		if ( surface && i < (unsigned)model->md3[0]->numSurfaces ) {
			if ( surface->numShaders ) {
				const md3Shader_t *shader = (const md3Shader_t *)((const byte *)surface+surface->ofsShaders);
				if ( shader->shaderIndex > 0 && shader->shaderIndex < tr.numShaders )
					name = tr.shaders[shader->shaderIndex]->name;
			}
			surface = (md3Surface_t *)((byte *)surface+surface->ofsEnd);
		}
		if ( !name[0] ) continue;
		char base[MAX_QPATH];
		COM_StripExtension(name,base,sizeof(base));
		shader_t *shader = FrontendShaderByName(base,0);
		if ( shader ) batches[i].material = FrontendEnsureMaterial(RENDER_ASSET_MATERIAL,shader->name,shader->index);
	}
	wired_vk_light_batches[handle] = batches;
}

static qhandle_t FrontendRegisterModel( const char *name )
{
	char canonical[MAX_QPATH];
	if ( ri.FS_ResolveResource && ri.FS_ResolveResource( name, canonical,
			sizeof( canonical ), NULL, NULL, NULL ) ) name = canonical;
	qhandle_t handle = FrontendRegister( RENDER_ASSET_MODEL, name, RE_RegisterModel( name ) );
	renderSubmissionState_t *state = &s_frontendSubmission;
	if ( handle > 0 && handle < MAX_MOD_KNOWN && state->lightCacheMix && state->lightCacheMix->value > 0 ) {
		renderModelSnapshot_t existing;
		if ( wired_vk_light_snapshot(handle,&existing) ) {
			wired_vk_light_bind_batches(handle);
			return handle;
		}
		if ( name[0] == '*' ) {
			wired_vk_light_models[handle] = RenderSubmission_RegisterBspModel(state,name);
		} else {
			void *bytes = NULL;
			int length = ri.FS_ReadFile(name,&bytes);
			if ( bytes && length > 0 )
				wired_vk_light_models[handle] = RenderSubmission_RegisterModelData(state,name,bytes,(uint32_t)length);
			if ( bytes ) ri.FS_FreeFile(bytes);
			wired_vk_light_bind_batches(handle);
		}
	}
	return handle;
}
static qhandle_t FrontendRegisterSkin( const char *name )
{
	return FrontendRegister( RENDER_ASSET_SKIN, name, RE_RegisterSkin( name ) );
}
static qhandle_t FrontendRegisterShader( const char *name )
{
	return FrontendRegister( RENDER_ASSET_MATERIAL, name, RE_RegisterShader( name ) );
}
static qhandle_t FrontendRegisterShaderNoMip( const char *name )
{
	return FrontendRegister( RENDER_ASSET_MATERIAL, name, RE_RegisterShaderNoMip( name ) );
}
static qhandle_t FrontendRegisterShaderLightMap( const char *name, int lightmap )
{
	return FrontendRegister( RENDER_ASSET_MATERIAL, name, RE_RegisterShaderLightMap( name, lightmap ) );
}
static qhandle_t FrontendRegisterMsdf( const char *name, float range, int width, int height )
{
	return FrontendRegister( RENDER_ASSET_MSDF, name, RE_RegisterMSDFShader( name, range, width, height ) );
}
qhandle_t FrontendRegisterPrimitive( const char *name )
{
	return FrontendRegister( RENDER_ASSET_PRIMITIVE_MATERIAL, name, RE_RegisterPrimitiveShader( name ) );
}
#include "vk_light_page.inc"
static void FrontendLoadWorld( const mapFile_t *bsp, int worldIndex )
{
	byte used[RENDER_SUBMISSION_MAX_MATERIALS];
	if ( !RenderWorldMaterialUsage_Build( bsp, used, sizeof( used ) ) ) {
		R_DeclineInit();
		return;
	}
	wired_material_world_budget( &s_frontendSubmission, worldIndex );
	RE_LoadWorldMap( bsp, worldIndex );
	s_frontendEmbeddedTextureWorld = bsp;
	for ( int shaderIndex = 0; shaderIndex < bsp->numShaders; ++shaderIndex )
		if ( used[shaderIndex] )
			FrontendDecline( FrontendEnsureMaterial( RENDER_ASSET_MATERIAL,
				bsp->shaders[shaderIndex].shader, 0 ) > 0, "world-material" );
	s_frontendEmbeddedTextureWorld = NULL;
	s_frontendSubmission.computePage = wired_vk_page;
	s_frontendSubmission.lightDiffuse = wired_vk_light_diffuse;
	s_frontendSubmission.lightModelBounds = R_ModelBounds;
	s_frontendSubmission.lightModelSnapshot = wired_vk_light_snapshot;
	s_frontendSubmission.waveTimeOverride = r_pinShaderTime;
	s_frontendSubmission.retainPageLayers = qtrue;
	s_frontendSubmission.pageOwner = vk_ral_get_backend();
	s_frontendSubmission.pageLog = ri.Log;
	s_frontendSubmission.pointShadows.profile = r_dlightShadowProfile;
	wired_light_cache_configure( &s_frontendSubmission, ri.Cvar_Get, wired_vk_upload_light_page );
	wired_light_editor_attach( &s_frontendSubmission, &ri );
	FrontendDecline( RenderSubmission_LoadWorld( &s_frontendSubmission, bsp, worldIndex ), "world" );
	FrontendSyncLegacyWorldMaterialState();
	FrontendDecline( RenderLightingSidecar_LoadDirectional( &s_frontendSubmission,
		&ri, bsp->name, &s_frontendLightingSidecar ), "directional-lighting-sidecar" );
	FrontendDecline( RenderLightingSidecar_LoadIrradiance( &s_frontendSubmission,
		&ri, bsp->name, &s_frontendIrradianceSidecar ), "irradiance-lighting-sidecar" );
	FrontendDecline( FrontendUploadDirectionalLighting(), "directional-lighting-upload" );
	FrontendDecline( FrontendPublishMaterialRuntimeWorld( bsp, worldIndex ),
		"material-runtime-catalog" );
	if ( !s_re.initFailed ) {
		s_frontendLoadedWorlds[worldIndex] = bsp;
		s_frontendLoadedWorld = bsp;
		s_frontendActiveWorldIndex = worldIndex;
		// A newly loaded world is a hard sky/IBL ownership boundary even when it
		// resolves to the same BSP bytes.  The backend-neutral lifecycle generation
		// drives the rebuild; fail closed until that cohort is published.
		vk.probeCurrentProductValid = qfalse;
	}
}

/* The factor publication below is idempotent: it writes nothing and advances no
 * generation unless a factor changed. Re-running it every frame for an unchanged
 * catalog only repeats a name lookup per entry, so remember what the last
 * successful publication saw, per world slot, and skip it while every input is
 * the same. Any registration or publication that touches the material catalog
 * moves materialCount or nextMaterialGeneration and therefore re-publishes. */
typedef struct {
	const renderMaterialRuntimeCatalog_t *catalog;
	uint64_t runtimeGeneration;
	uint32_t entryCount;
	uint32_t materialCount;
	uint64_t nextMaterialGeneration;
	qboolean valid;
} frontendFactorPublishKey_t;
static frontendFactorPublishKey_t s_frontendFactorPublished[MAX_RENDER_WORLDS];

static qboolean FrontendSelectWorld( int worldIndex )
{
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS
			|| !s_frontendLoadedWorlds[worldIndex]
			|| !R_WorldSlotResident( worldIndex )
			|| !RenderSubmission_SelectWorld( &s_frontendSubmission, worldIndex ) ) return qfalse;
	R_SetWorldSlot( worldIndex );
	#if defined( NDEBUG )
	{
		const renderMaterialRuntimeCatalog_t *catalog =
			RenderMaterialRuntimeOwner_World(
				&s_frontendMaterialRuntimeOwner, worldIndex );
		renderMaterialFactorPublicationEntry_t entries[
			RENDER_SUBMISSION_MAX_MATERIALS];
		uint32_t count = 0u;
		frontendFactorPublishKey_t *published =
			&s_frontendFactorPublished[worldIndex];
		if ( !catalog ) return qfalse;
		if ( published->valid && published->catalog == catalog
				&& published->runtimeGeneration == catalog->runtimeGeneration
				&& published->entryCount == catalog->entryCount
				&& published->materialCount == s_frontendSubmission.materialCount
				&& published->nextMaterialGeneration
					== s_frontendSubmission.nextMaterialGeneration ) {
			s_frontendLoadedWorld = s_frontendLoadedWorlds[worldIndex];
			s_frontendActiveWorldIndex = worldIndex;
			return qtrue;
		}
		published->valid = qfalse;
		memset( s_frontendPbrAuthored[worldIndex], 0,
			sizeof( s_frontendPbrAuthored[worldIndex] ) );
		for ( uint32_t entry = 0u; entry < catalog->entryCount; ++entry ) {
			qhandle_t handle = RenderSubmission_MaterialHandle(
				&s_frontendSubmission, catalog->entries[entry].semanticName );
			if ( handle <= 0 || count >= RENDER_SUBMISSION_MAX_MATERIALS )
				return qfalse;
			{
				uint32_t materialIndex;
				if ( catalog->entries[entry].plan.material.material.source
						!= RAL_MATERIAL_SOURCE_Q3
						&& RenderSubmission_MaterialIndex( &s_frontendSubmission,
							handle, &materialIndex ) )
					s_frontendPbrAuthored[worldIndex][materialIndex] = 1u;
			}
			entries[count].material = handle;
			entries[count++].factors =
				catalog->entries[entry].plan.material.material.factors;
		}
		if ( !RenderSubmission_PublishMaterialFactors( &s_frontendSubmission,
				catalog->runtimeGeneration, entries, count ) ) return qfalse;
		published->catalog = catalog;
		published->runtimeGeneration = catalog->runtimeGeneration;
		published->entryCount = catalog->entryCount;
		published->materialCount = s_frontendSubmission.materialCount;
		published->nextMaterialGeneration =
			s_frontendSubmission.nextMaterialGeneration;
		published->valid = qtrue;
	}
	#endif
	s_frontendLoadedWorld = s_frontendLoadedWorlds[worldIndex];
	s_frontendActiveWorldIndex = worldIndex;
	return qtrue;
}

qboolean R_FrontendWorldLifecycleGeneration( uint64_t *outGeneration )
{
	if ( !outGeneration || s_frontendActiveWorldIndex < 0 ) return qfalse;
	return RenderSubmission_WorldLifecycleGeneration( &s_frontendSubmission,
		s_frontendActiveWorldIndex, outGeneration );
}

qboolean R_FrontendDistantWorldSubmission(
		renderDistantWorldSubmission_t *outSubmission )
{
	renderAtmosphereSnapshot_t snapshot;
	const atmosphereEmitter_t *emitters;
	const atmosphereSkyEnvironment_t *sky;
	ralSkyEnvironmentPlanRequest_t request;
	ralSkyEnvironmentPlanReceipt_t plan;
	renderDistantWorldDrawMetric_t metrics[RAL_SKY_DISTANT_MAX_CANDIDATES];
	ralSkyDistantDrawCandidate_t candidates[RAL_SKY_DISTANT_MAX_CANDIDATES];

	if ( !outSubmission || !s_frontendSubmission.frameOpen
			|| !RenderSubmission_AtmosphereSnapshot( &s_frontendSubmission,
				&snapshot, &emitters ) ) return qfalse;
	(void)emitters;
	sky = &snapshot.state.skyEnvironment;
	if ( !( sky->flags & ATMOSPHERE_SKY_DISTANT_SCENE ) ) return qfalse;

	memset( &request, 0, sizeof( request ) );
	request.schemaVersion = RAL_SKY_ENVIRONMENT_SCHEMA_VERSION;
	request.backendType = RAL_BACKEND_VULKAN;
	request.frameGeneration = s_frontendFrameGeneration;
	request.requestedTier = RAL_ATMOSPHERE_TIER_FULL;
	request.mode = (ralSkyEnvironmentMode_t)sky->mode;
	request.sourceRevision = RenderSubmission_SkyEnvironmentDigest( &snapshot );
	request.maxWorkItems = 0u;
	request.crossfadeSeconds = snapshot.state.transitionSeconds;
	request.crossfadeProgress = 1.0f;
	memcpy( request.sunDirection, sky->sunDirection,
		sizeof( request.sunDirection ) );
	memcpy( request.sunRadiance, sky->sunRadiance,
		sizeof( request.sunRadiance ) );
	memcpy( request.moonDirection, sky->moonDirection,
		sizeof( request.moonDirection ) );
	memcpy( request.moonRadiance, sky->moonRadiance,
		sizeof( request.moonRadiance ) );
	memcpy( request.ambientSh, sky->ambientSh,
		sizeof( request.ambientSh ) );
	request.cloudSunOcclusion = sky->cloudSunOcclusion;
	request.skyLuminance = sky->skyLuminance;
	request.exposure = sky->exposure;
	request.opticsVisibility = sky->opticsVisibility;
	request.authoredSkyAvailable =
		( sky->flags & ATMOSPHERE_SKY_AUTHORED_AVAILABLE ) ? qtrue : qfalse;
	request.distantSceneRequested = qtrue;
	request.distantSceneIdentity = sky->distantSceneIdentity;
	memcpy( request.distantSceneOrigin, sky->distantSceneOrigin,
		sizeof( request.distantSceneOrigin ) );
	request.distantSceneScale = sky->distantSceneScale;
	request.distantSceneLodBias = sky->distantSceneLodBias;
	request.capabilities.physicalLuts = qtrue;
	request.capabilities.distantScene = qtrue;
	if ( !request.sourceRevision
			|| !Ral_SkyEnvironmentPlan( &request, &plan )
			|| !plan.distantSceneActive ) return qfalse;
	return RenderSubmission_DistantWorldSubmissionForActiveView(
		&s_frontendSubmission, &plan, RAL_SKY_DISTANT_MAX_LOD_LEVELS,
		RAL_SKY_DISTANT_MAX_VISIBLE_DRAWS, metrics,
		RAL_SKY_DISTANT_MAX_CANDIDATES, candidates,
		RAL_SKY_DISTANT_MAX_CANDIDATES, outSubmission );
}

static image_t *FrontendImageForTextureHandle( qhandle_t handle )
{
	renderTextureSnapshot_t texture;
	if ( handle <= 0 || !RenderSubmission_TextureSnapshot(
			&s_frontendSubmission, handle, &texture ) || !texture.ready
			|| !texture.textureCacheKeyReady
			|| !Ral_TextureCacheKeyValid( &texture.textureCacheKey ) ) return NULL;
	for ( int index = 0; index < tr.numImages; ++index ) {
		image_t *image = tr.images[index];
		if ( image && image->ralTextureCacheKeyReady
				&& Ral_TextureCacheKeyExact( &texture.textureCacheKey,
					&image->ralTextureCacheKey )
				&& image->ralDescriptorView
				&& Ral_TextureResourceReceiptValid(
					&image->ralMaterialRuntimeResource.resource ) ) return image;
	}
	return NULL;
}

qboolean R_FrontendAtmosphereEffectWorkloadSnapshot( uint32_t maxParticles,
		renderAtmosphereEffectWorkloadSnapshot_t *outSnapshot )
{
	if ( !outSnapshot ) return qfalse;
	return RenderSubmission_AtmosphereEffectWorkloadSnapshot( &s_frontendSubmission,
		maxParticles, outSnapshot );
}

qboolean R_FrontendAtmosphereEffectGpuPayload( uint32_t maxParticles,
		uint32_t firstParticle,
		renderAtmosphereEffectGpuWorkload_t outWorkloads[RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS],
		renderAtmosphereEffectWorkloadSnapshot_t *outSnapshot )
{
	if ( !outWorkloads || !outSnapshot ) return qfalse;
	return RenderSubmission_AtmosphereEffectGpuPayload( &s_frontendSubmission,
		maxParticles, firstParticle, outWorkloads, outSnapshot );
}

/* Resolve each admitted workload's class shader to its authored image, exactly
 * like the WiredFX particle path; unauthored/default shaders fall back to the
 * white image so the shared procedural taper still shapes the quad. */
qboolean R_FrontendAtmosphereEffectImages( uint32_t maxParticles,
		image_t *outImages[RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS] )
{
	renderAtmosphereEffectWorkloadSnapshot_t effects;
	uint32_t i;
	if ( !outImages || !tr.whiteImage ) return qfalse;
	for ( i = 0u; i < RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS; ++i )
		outImages[i] = tr.whiteImage;
	if ( !RenderSubmission_AtmosphereEffectWorkloadSnapshot( &s_frontendSubmission,
			maxParticles, &effects ) ) return qtrue;
	for ( i = 0u; i < effects.admittedEmitterCount
			&& i < RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS; ++i ) {
		shader_t *shader = R_GetShaderByHandle( effects.workloads[i].particleClass.shader );
		if ( shader && shader != tr.defaultShader && !shader->defaultShader
				&& shader->stages[0] && shader->stages[0]->bundle[0].image[0] )
			outImages[i] = shader->stages[0]->bundle[0].image[0];
	}
	return qtrue;
}

qboolean R_FrontendSkyCaptureTime( int *outTimeMs, int *outSceneTimeMs )
{
	renderWorldSnapshot_t world;
	if ( !outTimeMs || !outSceneTimeMs || !RenderSubmission_WorldSnapshot(
			&s_frontendSubmission, &world ) ) return qfalse;
	int timeMs = world.timeMs;
	if ( r_pinShaderTime && r_pinShaderTime->value > 0.0f ) {
		const double milliseconds = (double)r_pinShaderTime->value * 1000.0;
		if ( !isfinite( milliseconds ) || milliseconds > INT_MAX ) return qfalse;
		timeMs = (int)milliseconds;
	}
	*outTimeMs = timeMs;
	*outSceneTimeMs = world.timeMs;
	return qtrue;
}

qboolean R_FrontendSkyMaterialPacket( int captureTimeMs,
		ralFrontendSkyMaterial_t *outPacket )
{
	renderMaterialSnapshot_t material;
	ralFrontendSkyMaterial_t candidate;
	qhandle_t handles[RENDER_MATERIAL_MAX_STAGES];
	char name[MAX_QPATH];
	if ( !outPacket ) return qfalse;
	memset( &candidate, 0, sizeof( candidate ) );
	if ( !RenderSubmission_ActiveSkyMaterial( &s_frontendSubmission,
			&material, name ) ) {
		*outPacket = candidate;
		return qtrue;
	}
	// Sky captures have no surface lightmap. A $lightmap dependency must be
	// handled by a surface-specific capture, never replaced by the base image.
	if ( !wired_sky_material_pack( &material, 0, captureTimeMs,
			&candidate.params, handles ) ) return qfalse;
	for ( uint32_t stage = 0u; stage < RENDER_MATERIAL_MAX_STAGES; ++stage ) {
		const qboolean sampled = stage < material.stageCount
			&& material.stages[stage].imageSource != 2u;
		image_t *image = sampled ? FrontendImageForTextureHandle( handles[stage] )
			: tr.whiteImage; // Only unused bindings and explicit $whiteimage.
		if ( !image || !image->ralDescriptorView || !image->ralDescriptorSampler )
			return qfalse;
		candidate.stageViews[stage] = image->ralDescriptorView;
		candidate.stageSamplers[stage] = image->ralDescriptorSampler;
	}
	candidate.revision = material.digest;
	candidate.animated = RenderSubmission_MaterialStagesUseTime( &material );
	candidate.ready = qtrue;
	*outPacket = candidate;
	return qtrue;
}

qboolean R_FrontendActiveSkySource( ralFrontendSkySource_t *outSource )
{
	renderMaterialSnapshot_t material;
	char semanticName[MAX_QPATH];
	image_t *fallback;
	if ( !outSource ) return qfalse;
	memset( outSource, 0, sizeof( *outSource ) );
	fallback = tr.whiteImage;
	if ( !fallback || !fallback->ralDescriptorView ) return qfalse;
	for ( uint32_t face = 0u; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face )
		outSource->outerFaces[face] = fallback->ralDescriptorView;
	outSource->revision = 1u;
	if ( !RenderSubmission_ActiveSkyMaterial( &s_frontendSubmission,
			&material, semanticName ) ) return qtrue;
	outSource->revision = material.digest;
	if ( !material.authoredSkySource.outerBox ) return qtrue;
	if ( !material.authoredSkyTexturesReady ) return qfalse;

#if defined( NDEBUG )
	{
		const renderMaterialRuntimeCatalog_t *catalog =
			RenderMaterialRuntimeOwner_World( &s_frontendMaterialRuntimeOwner,
				s_frontendActiveWorldIndex );
		const ralMaterialRuntimePlan_t *plan =
			RenderMaterialRuntimeCatalog_Lookup( catalog, semanticName );
		if ( !plan || !plan->sky.present || !plan->sky.authored.outerBox )
			return qfalse;
		for ( uint32_t face = 0u; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face ) {
			ralTextureResourceReceipt_t expected;
			image_t *image = FrontendImageForTextureHandle(
				material.authoredSkyOuterTextures[face] );
			if ( !image
					|| !Ral_MaterialRuntimePlanResolveDependencyTexture( plan,
						plan->sky.authored.outerDependencies[face], &expected )
					|| !Ral_TextureResourceReceiptExact( &expected,
						&image->ralMaterialRuntimeResource.resource ) ) return qfalse;
		}
	}
#endif
	for ( uint32_t face = 0u; face < RAL_MATERIAL_SKY_FACE_COUNT; ++face ) {
		image_t *image = FrontendImageForTextureHandle(
			material.authoredSkyOuterTextures[face] );
		if ( !image ) return qfalse;
		outSource->outerFaces[face] = image->ralDescriptorView;
		outSource->revision ^= image->ralMaterialRuntimeResource.resource.textureIdentity
			+ UINT64_C( 0x9e3779b97f4a7c15 )
			+ ( outSource->revision << 6u ) + ( outSource->revision >> 2u );
	}
	outSource->authoredOuterBox = qtrue;
	return qtrue;
}

static qboolean FrontendUnloadWorld( int worldIndex )
{
	const qboolean unloadingActive = s_frontendActiveWorldIndex == worldIndex;
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS
			|| ( unloadingActive && !RenderSubmission_PublishMaterialFactors(
				&s_frontendSubmission, 0u, NULL, 0u ) )
			|| !RenderSubmission_UnloadWorld( &s_frontendSubmission, worldIndex )
			|| !R_UnloadWorldSlot( worldIndex ) ) return qfalse;
	RenderMaterialRuntimeOwner_UnloadWorld(
		&s_frontendMaterialRuntimeOwner, worldIndex );
	s_frontendLoadedWorlds[worldIndex] = NULL;
	if ( unloadingActive ) {
		s_frontendLoadedWorld = NULL;
		s_frontendActiveWorldIndex = -1;
		for ( int replacement = 0; replacement < MAX_RENDER_WORLDS; ++replacement )
			if ( s_frontendLoadedWorlds[replacement] ) {
				(void)FrontendSelectWorld( replacement );
				break;
			}
	}
	return qtrue;
}

static int FrontendResidentWorldCount( void )
{
	return RenderSubmission_ResidentWorldCount( &s_frontendSubmission );
}

static qboolean wired_gpu_memory( refGpuMemory_t *out ) {
	wired_gpu_cache_set_t seen = { { 0 } };
	if ( !out ) return qfalse;
#ifdef USE_VBO
	wired_vbo_memory( out );
#endif
	for ( int i = 0; i < tr.numImages; ++i ) {
		const image_t *image = tr.images[i];
		ralAllocationReceipt_t allocation;
		if ( !image || !image->ral ) continue;
		wired_gpu_cache_add( out, &seen, (uintptr_t)image->ral,
			Ral_TextureGetAllocationReceipt( image->ral, &allocation ) ? allocation.committedSize : 0 );
	}
	return qtrue;
}

static qboolean FrontendWorldContentIdentity( int worldIndex,
		uint64_t *outIdentity )
{
	return RenderSubmission_WorldContentIdentity( &s_frontendSubmission,
		worldIndex, outIdentity );
}

static qboolean FrontendCookLightingProject( const char *derivedRoot )
{
	renderLightingProjectCookRequest_t request;
	renderLightingProjectCookReceipt_t receipt;
	char worldStem[RENDER_LIGHTING_PROJECT_WORLD_STEM_CAPACITY];
	return s_frontendLoadedWorld &&
		RenderLightingProjectCook_DefaultRequest( s_frontendLoadedWorld,
			derivedRoot, &request, worldStem ) &&
		RenderLightingProjectCook_Execute( &s_frontendSubmission,
			s_frontendLoadedWorld, &ri, &request, &receipt ) &&
		RenderLightingProjectCook_ReceiptValid( &receipt );
}

static qboolean FrontendCookMaterialProject( const char *derivedRoot )
{
	renderMaterialProjectCookReceipt_t receipt;
	renderMaterialProjectCookDiagnostic_t diagnostic;
	uint64_t generation;
	qboolean cooked;
	if ( !s_frontendLoadedWorld ) return qfalse;
	generation = (uint32_t)s_frontendLoadedWorld->checksum;
	if ( !generation ) generation = 1u;
	cooked = RenderMaterialProjectCook_Execute( &s_frontendMaterialScripts,
		s_frontendLoadedWorld, &ri, derivedRoot, generation, &receipt,
		&diagnostic );
	if ( !cooked ) {
		const char *shaderName = diagnostic.shaderIndex <
			(uint32_t)s_frontendLoadedWorld->numShaders
			? s_frontendLoadedWorld->shaders[diagnostic.shaderIndex].shader : "<none>";
		ri.Log( SEV_ERROR,
			"material project cook rejected: reason=%u shader=%u '%s' dependency=%u source=%u cook=%u\n",
			(unsigned)diagnostic.reason, diagnostic.shaderIndex, shaderName,
			diagnostic.dependencyIndex, (unsigned)diagnostic.source.reason,
			(unsigned)diagnostic.cook.reason );
		return qfalse;
	}
	return RenderMaterialProjectCook_LogTelemetry( &receipt, &ri );
}
static void FrontendBeginFrame( stereoFrame_t stereoFrame )
{
	RE_BeginFrame( stereoFrame );
	if ( s_frontendFrameGeneration == UINT64_MAX - 1u ) {
		R_DeclineInit();
		return;
	}
	FrontendDecline( RenderSubmission_BeginFrame( &s_frontendSubmission, ++s_frontendFrameGeneration ), "begin-frame" );
	FrontendSyncLegacyWorldMaterialState();
}
static void FrontendEndFrame( int *frontEndMsec, int *backEndMsec )
{
	qboolean worldChanged, completeContent, logContent;
	RE_EndFrame( frontEndMsec, backEndMsec );
	FrontendDecline(
		RenderSubmission_EndFrame( &s_frontendSubmission, s_frontendFrameGeneration, &s_frontendPublished ),
		"end-frame" );
	worldChanged	= ( s_frontendPublished.worldDigest != s_frontendLastLoggedWorldDigest ) ? qtrue : qfalse;
	completeContent = ( s_frontendPublished.entityCount > 0u && s_frontendPublished.uiPrimitiveCount > 0u &&
						s_frontendSubmission.worldSnapshot.batchCount > 0u &&
						s_frontendSubmission.worldSnapshot.patchBatchCount > 0u && tr.numModels > 1 )
						  ? qtrue
						  : qfalse;
	if ( worldChanged ) {
		s_frontendLoggedCompleteReceipt = qfalse;
		s_frontendLoggedIrradianceReceipt = qfalse;
	}
	logContent = ( worldChanged || ( completeContent && !s_frontendLoggedCompleteReceipt ) ) ? qtrue : qfalse;
	if ( s_frontendPublished.worldLoaded == qtrue && s_frontendPublished.sceneRendered == qtrue && logContent ) {
		uint32_t materialWorld = 0u, lightmappedWorld = 0u;
		for ( uint32_t batch = 0u; batch < s_frontendSubmission.worldSnapshot.batchCount; ++batch ) {
			const renderWorldBatch_t *worldBatch = &s_frontendSubmission.worldSnapshot.batches[batch];
			if ( worldBatch->shaderIndex >= 0 )
				materialWorld++;
			if ( worldBatch->lightmapIndex >= 0 )
				lightmappedWorld++;
		}
		R_LOG( rch_init, SEV_INFO,
			   "Wired Vulkan RAL: content receipt asset=%016llx world=%016llx frame=%016llx surfaces=%u vertices=%u "
			   "indices=%u assets=%u materials=%u entities=%u localIrradianceEntities=%u irradianceVolumes=%u ui=%u worldBatches=%u patchWorld=%u materialWorld=%u "
			   "lightmappedWorld=%u modelAssets=%u\n",
			   (unsigned long long)s_frontendPublished.assetDigest, (unsigned long long)s_frontendPublished.worldDigest,
			   (unsigned long long)s_frontendPublished.frameDigest, s_frontendPublished.worldSurfaceCount,
			   s_frontendPublished.worldVertexCount, s_frontendPublished.worldIndexCount,
			   s_frontendPublished.registeredAssetCount, s_frontendPublished.registeredMaterialCount,
			   s_frontendPublished.entityCount, s_frontendPublished.localIrradianceEntityCount,
			   s_frontendPublished.irradianceVolumeCount, s_frontendPublished.uiPrimitiveCount,
			   s_frontendSubmission.worldSnapshot.batchCount, s_frontendSubmission.worldSnapshot.patchBatchCount,
			   materialWorld, lightmappedWorld, tr.numModels > 1 ? (uint32_t)( tr.numModels - 1 ) : 0u );
		s_frontendLastLoggedWorldDigest = s_frontendPublished.worldDigest;
		if ( completeContent )
			s_frontendLoggedCompleteReceipt = qtrue;
	}
	if ( s_frontendPublished.irradianceVolumeCount > 0u
		 && s_frontendPublished.localIrradianceEntityCount > 0u
		 && !s_frontendLoggedIrradianceReceipt ) {
		R_LOG( rch_init, SEV_INFO,
			   "Wired Vulkan RAL: irradiance receipt volumes=%u entities=%u\n",
			   s_frontendPublished.irradianceVolumeCount,
			   s_frontendPublished.localIrradianceEntityCount );
		s_frontendLoggedIrradianceReceipt = qtrue;
	}
}
static void FrontendClearScene( void )
{
	RE_ClearScene();
	FrontendDecline( RenderSubmission_ClearScene( &s_frontendSubmission ), "clear-scene" );
	s_frontendEmissiveProxiesBridged = qfalse;
}

static void FrontendBridgeEmissiveProxyLights( void )
{
	const ralEmissiveRouteReceipt_t *routes;
	const ralLightDescription_t *proxies;
	const renderEmissiveRoutingReceipt_t *receipt;
	uint32_t routeCount, proxyCount;
	if ( s_frontendEmissiveProxiesBridged ||
		 !RenderSubmission_EmissiveAuthoritySnapshot( &s_frontendSubmission,
			&routes, &routeCount, &proxies, &proxyCount, &receipt ) ) return;
	(void)routes;
	(void)routeCount;
	(void)receipt;
	for ( uint32_t index = 0u; index < proxyCount; ++index ) {
		const ralLightDescription_t *proxy = &proxies[index];
		vec3_t origin;
		if ( !( proxy->flags & RAL_LIGHT_CONTRIBUTE_DIRECT ) ) continue;
		origin[0] = (float)proxy->position.x / RAL_LIGHT_Q16_ONE;
		origin[1] = (float)proxy->position.y / RAL_LIGHT_Q16_ONE;
		origin[2] = (float)proxy->position.z / RAL_LIGHT_Q16_ONE;
		RE_AddLightToScene( origin,
			(float)proxy->rangeQ16 / RAL_LIGHT_Q16_ONE,
			(float)proxy->radianceQ16[0] / RAL_LIGHT_Q16_ONE,
			(float)proxy->radianceQ16[1] / RAL_LIGHT_Q16_ONE,
			(float)proxy->radianceQ16[2] / RAL_LIGHT_Q16_ONE );
	}
	s_frontendEmissiveProxiesBridged = qtrue;
}
// Vulkan raster commands retain legacy handles. The GI producer needs
// the corresponding frontend material when a sprite or model overrides it.
static void wired_vk_submit_entity( const refEntity_t *entity, const refEntityMotion_t *motion, qboolean milliseconds )
{
	if ( !entity ) return;
	refEntity_t submitted = *entity;
	if ( entity->customShader > 0 )
		submitted.customShader = entity->customShader < MAX_SHADERS ? wired_vk_material_handles[entity->customShader] : 0;
	if ( milliseconds ) submitted.shaderTime.f = entity->shaderTime.i*.001f;
	FrontendDecline( RenderSubmission_AddEntity( &s_frontendSubmission, &submitted, motion ), "entity" );
}

static void FrontendAddEntity( const refEntity_t *entity, qboolean shaderTime )
{
	RE_AddRefEntityToScene( entity, shaderTime );
	wired_vk_submit_entity( entity, NULL, shaderTime );
}
static void FrontendAddEntityTemporal( const refEntity_t *entity, const refEntityMotion_t *motion )
{
	RE_AddRefEntityToSceneTemporal( entity, motion );
	wired_vk_submit_entity( entity, motion, qfalse );
}
static void FrontendAddPoly( qhandle_t shader, int vertices, const polyVert_t *data, int count )
{
	RE_AddPolyToScene( shader, vertices, data, count );
	FrontendDecline( RenderSubmission_AddPoly( &s_frontendSubmission, shader, vertices, data, count ), "poly" );
}
static void FrontendAddLight( const vec3_t origin, float intensity, float red, float green, float blue )
{
	RE_AddLightToScene( origin, intensity, red, green, blue );
	FrontendDecline( RenderSubmission_AddLight( &s_frontendSubmission, origin, NULL, intensity, red, green, blue ),
					 "light" );
}
static void FrontendAddAdditiveLight( const vec3_t origin, float intensity, float red, float green, float blue )
{
	RE_AddAdditiveLightToScene( origin, intensity, red, green, blue );
	FrontendDecline( RenderSubmission_AddLight( &s_frontendSubmission, origin, NULL, intensity, red, green, blue ),
					 "additive-light" );
}
static void FrontendAddHybridLight( const wiredHybridLight_t *light ) {
	if ( !RenderSubmission_AddHybridLight( &s_frontendSubmission, light ) ) {
		FrontendDecline( qfalse, "hybrid-light" );
		return;
	}
	RE_AddHybridLightToScene( light );
}

static void FrontendAddLinearLight( const vec3_t start, const vec3_t end, float intensity, float red, float green,
									float blue )
{
	RE_AddLinearLightToScene( start, end, intensity, red, green, blue );
	FrontendDecline( RenderSubmission_AddLight( &s_frontendSubmission, start, end, intensity, red, green, blue ),
					 "linear-light" );
}
qboolean FrontendTrySetAtmosphere( const atmosphericDesc_t *atmosphere )
{
	renderAtmosphereSnapshot_t snapshot;
	const atmosphereEmitter_t *emitters;
	if ( !RenderSubmission_SetAtmosphere( &s_frontendSubmission, atmosphere ) ||
		 !RenderSubmission_AtmosphereSnapshot( &s_frontendSubmission, &snapshot, &emitters ) ) {
		return qfalse;
	}
	(void)emitters;
	RE_SetAtmosphere( &snapshot.state );
	return qtrue;
}
static void FrontendSetAtmosphere( const atmosphericDesc_t *atmosphere )
{
	FrontendDecline( FrontendTrySetAtmosphere( atmosphere ), "atmosphere-state" );
}
qboolean FrontendTryAddAtmosphereEmitter( const atmosphereEmitter_t *emitter )
{
	atmosphereEffectProfile_t profile;
	qboolean				  accepted = RenderSubmission_AddAtmosphereEmitter( &s_frontendSubmission, emitter );
	if ( accepted && emitter && emitter->profile > 0u &&
		 RenderSubmission_GetAtmosphereEffectProfile( &s_frontendSubmission, emitter->profile, &profile ) )
		RE_EmitAtmosphereProfile( emitter, &profile );
	return accepted;
}
void FrontendAddAtmosphereEmitter( const atmosphereEmitter_t *emitter )
{
	FrontendDecline( FrontendTryAddAtmosphereEmitter( emitter ), "atmosphere-emitter" );
}
qboolean FrontendTryRegisterAtmosphereEffectProfile( uint32_t handle, const atmosphereEffectProfile_t *profile )
{
	atmosphereEffectProfile_t resolved;
	qboolean accepted = RenderSubmission_RegisterAtmosphereEffectProfile( &s_frontendSubmission, handle, profile );
	if ( accepted )
		accepted = RenderSubmission_GetAtmosphereEffectProfile( &s_frontendSubmission, handle, &resolved );
	if ( accepted )
		accepted = vk_particle_shadow_write_atmosphere_profile( handle - 1u, &resolved );
	return accepted;
}
static void FrontendRegisterAtmosphereEffectProfile( uint32_t handle, const atmosphereEffectProfile_t *profile )
{
	FrontendDecline( FrontendTryRegisterAtmosphereEffectProfile( handle, profile ), "atmosphere-effect-profile" );
}
static void FrontendRegisterParticleClass( particleClassHandle_t handle, const particleClass_t *particleClass )
{
	qboolean accepted = RenderSubmission_RegisterParticleClass( &s_frontendSubmission, handle, particleClass );
	if ( accepted )
		RE_RegisterParticleClass( handle, particleClass );
	FrontendDecline( accepted, "particle-class" );
}
static void FrontendAddAtmosphereSurfaceEvent( const atmosphereSurfaceEvent_t *event )
{
	FrontendDecline( RenderSubmission_AddAtmosphereSurfaceEvent( &s_frontendSubmission, event ),
					 "atmosphere-surface-event" );
}
qboolean FrontendTryAddAtmosphereMediaVolume( const atmosphereMediaVolume_t *volume )
{
	return RenderSubmission_AddAtmosphereMediaVolume( &s_frontendSubmission, volume );
}
void FrontendAddAtmosphereMediaVolume( const atmosphereMediaVolume_t *volume )
{
	FrontendDecline( FrontendTryAddAtmosphereMediaVolume( volume ), "atmosphere-media-volume" );
}
renderSubmissionState_t *wired_renderer_frontend_submission( void )
{
	return &s_frontendSubmission;
}

#define FRONTEND_IRRADIANCE_DEBUG_MAX_ENTITIES 12u

static void FrontendIrradianceDebugQuad( const vec3_t center, const vec3_t right,
		const vec3_t up, float halfExtent, const byte color[4] ) {
	polyVert_t vertices[4];
	static const float texCoords[4][2] = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } };
	uint32_t index;
	memset( vertices, 0, sizeof( vertices ) );
	for ( index = 0u; index < 4u; ++index ) {
		const float rightScale = index == 0u || index == 3u ? -halfExtent : halfExtent;
		const float upScale = index < 2u ? -halfExtent : halfExtent;
		VectorCopy( center, vertices[index].xyz );
		VectorMA( vertices[index].xyz, rightScale, right, vertices[index].xyz );
		VectorMA( vertices[index].xyz, upScale, up, vertices[index].xyz );
		vertices[index].st[0] = texCoords[index][0];
		vertices[index].st[1] = texCoords[index][1];
		memcpy( vertices[index].modulate.rgba, color, 4u );
	}
	FrontendAddPoly( tr.whiteShader->index, 4, vertices, 1 );
}

static void FrontendIrradianceDebugSegment( const vec3_t start, const vec3_t end,
		const refdef_t *view, float width, const byte color[4] ) {
	polyVert_t vertices[4];
	vec3_t direction, side;
	uint32_t index;
	VectorSubtract( end, start, direction );
	if ( VectorLengthSquared( direction ) <= 0.0001f ) return;
	CrossProduct( direction, view->viewaxis[0], side );
	if ( VectorNormalize( side ) == 0.0f ) VectorCopy( view->viewaxis[1], side );
	VectorScale( side, width, side );
	memset( vertices, 0, sizeof( vertices ) );
	VectorSubtract( start, side, vertices[0].xyz );
	VectorAdd( start, side, vertices[1].xyz );
	VectorAdd( end, side, vertices[2].xyz );
	VectorSubtract( end, side, vertices[3].xyz );
	for ( index = 0u; index < 4u; ++index ) {
		vertices[index].st[0] = index == 0u || index == 3u ? 0.0f : 1.0f;
		vertices[index].st[1] = index < 2u ? 0.0f : 1.0f;
		memcpy( vertices[index].modulate.rgba, color, 4u );
	}
	FrontendAddPoly( tr.whiteShader->index, 4, vertices, 1 );
}

static int64_t FrontendIrradianceFloorDiv( int64_t numerator, int32_t denominator ) {
	int64_t quotient = numerator / denominator;
	if ( numerator < 0 && numerator % denominator ) quotient--;
	return quotient;
}

static int64_t FrontendIrradiancePositionQ16( float value ) {
	double scaled = (double)value * RAL_LIGHT_Q16_ONE;
	return (int64_t)( scaled < 0.0 ? scaled - 0.5 : scaled + 0.5 );
}

static byte FrontendIrradianceDebugChannel( int32_t q16 ) {
	int64_t value = (int64_t)q16 * 255 / RAL_LIGHT_Q16_ONE;
	return (byte)( value < 0 ? 0 : ( value > 255 ? 255 : value ) );
}

static void FrontendDrawEmissiveDebug( const refdef_t *view )
{
	const ralEmissiveRouteReceipt_t *routes;
	const ralLightDescription_t *proxies;
	const renderEmissiveRoutingReceipt_t *receipt;
	static uint64_t lastRouteDigest;
	uint32_t routeCount, proxyCount;
	qboolean dirty;
	static const byte influenceColor[4] = { 32, 220, 255, 255 };
	if ( !r_showEmissiveLights || !r_showEmissiveLights->integer || !tr.whiteShader ||
		 !RenderSubmission_EmissiveAuthoritySnapshot( &s_frontendSubmission,
			&routes, &routeCount, &proxies, &proxyCount, &receipt ) ) return;
	dirty = lastRouteDigest != receipt->routeDigest ? qtrue : qfalse;
	lastRouteDigest = receipt->routeDigest;
	for ( uint32_t routeIndex = 0u; routeIndex < routeCount; ++routeIndex ) {
		const ralEmissiveRouteReceipt_t *route = &routes[routeIndex];
		vec3_t center, corners[8];
		byte color[4] = {
			FrontendIrradianceDebugChannel( route->radianceQ16[0] ),
			FrontendIrradianceDebugChannel( route->radianceQ16[1] ),
			FrontendIrradianceDebugChannel( route->radianceQ16[2] ), 255 };
		if ( route->proxyReason != RAL_EMISSIVE_PROXY_ACCEPTED ) {
			color[0] = 255; color[1] = 24; color[2] = 24;
		} else if ( dirty ) {
			color[0] = 255; color[1] = 48; color[2] = 220;
		}
		for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
			const int32_t minimum = axis == 0u ? route->boundsMin.x :
				( axis == 1u ? route->boundsMin.y : route->boundsMin.z );
			const int32_t maximum = axis == 0u ? route->boundsMax.x :
				( axis == 1u ? route->boundsMax.y : route->boundsMax.z );
			center[axis] = (float)( (int64_t)minimum + maximum ) /
				( 2.0f * RAL_LIGHT_Q16_ONE );
		}
		for ( uint32_t corner = 0u; corner < 8u; ++corner ) {
			corners[corner][0] = (float)( ( corner & 1u ) ? route->boundsMax.x : route->boundsMin.x ) /
				RAL_LIGHT_Q16_ONE;
			corners[corner][1] = (float)( ( corner & 2u ) ? route->boundsMax.y : route->boundsMin.y ) /
				RAL_LIGHT_Q16_ONE;
			corners[corner][2] = (float)( ( corner & 4u ) ? route->boundsMax.z : route->boundsMin.z ) /
				RAL_LIGHT_Q16_ONE;
		}
		for ( uint32_t edge = 0u; edge < 12u; ++edge ) {
			static const uint8_t edges[12][2] = {
				{0,1},{2,3},{4,5},{6,7},{0,2},{1,3},{4,6},{5,7},{0,4},{1,5},{2,6},{3,7}
			};
			FrontendIrradianceDebugSegment( corners[edges[edge][0]], corners[edges[edge][1]],
				view, 0.45f, color );
		}
		FrontendIrradianceDebugQuad( center, view->viewaxis[1], view->viewaxis[2],
			2.0f + (float)( route->shadowPriority > 12u ? 12u : route->shadowPriority ) * 0.25f, color );
	}
	for ( uint32_t proxyIndex = 0u; proxyIndex < proxyCount; ++proxyIndex ) {
		const ralLightDescription_t *proxy = &proxies[proxyIndex];
		vec3_t center, endpoint;
		byte color[4] = {
			FrontendIrradianceDebugChannel( proxy->radianceQ16[0] ),
			FrontendIrradianceDebugChannel( proxy->radianceQ16[1] ),
			FrontendIrradianceDebugChannel( proxy->radianceQ16[2] ), 255 };
		center[0] = (float)proxy->position.x / RAL_LIGHT_Q16_ONE;
		center[1] = (float)proxy->position.y / RAL_LIGHT_Q16_ONE;
		center[2] = (float)proxy->position.z / RAL_LIGHT_Q16_ONE;
		FrontendIrradianceDebugQuad( center, view->viewaxis[1], view->viewaxis[2],
			2.0f + (float)( proxy->shadowPriority > 12u ? 12u : proxy->shadowPriority ) * 0.25f, color );
		for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
			VectorCopy( center, endpoint );
			endpoint[axis] += (float)proxy->rangeQ16 / RAL_LIGHT_Q16_ONE;
			FrontendIrradianceDebugSegment( center, endpoint, view, 0.8f, influenceColor );
		}
	}
}

static void FrontendDrawIrradianceDebug( const refdef_t *view,
		const renderEntityCommand_t *commands, uint32_t entityCount ) {
	const renderIrradianceVolumeRecord_t *volumes;
	uint32_t volumeCount, entityIndex, drawnEntities = 0u;
	uint64_t volumeDigest;
	static const byte cellColor[4] = { 32, 220, 255, 255 };
	if ( !r_showIrradianceProbes || !r_showIrradianceProbes->integer || !tr.whiteShader ||
		 !commands || !RenderSubmission_IrradianceVolumeSnapshot( &s_frontendSubmission,
			&volumes, &volumeCount, &volumeDigest ) || !volumes || !volumeDigest ) return;
	for ( entityIndex = 0u; entityIndex < entityCount &&
		 drawnEntities < FRONTEND_IRRADIANCE_DEBUG_MAX_ENTITIES; ++entityIndex ) {
		const renderEntityCommand_t *command = &commands[entityIndex];
		const renderIrradianceVolumeRecord_t *volume = NULL;
		ralIrradianceDebugReceipt_t debug;
		vec3_t corners[8];
		uint32_t volumeIndex, corner, edge;
		int64_t cell[3];
		if ( !command->hasLocalIrradiance ) continue;
		for ( volumeIndex = 0u; volumeIndex < volumeCount; ++volumeIndex )
			if ( volumes[volumeIndex].placement.volumeId == command->localIrradiance.volumeId ) {
				volume = &volumes[volumeIndex]; break;
			}
		if ( !volume || !Ral_IrradianceDebugBuild( &volume->placement, &volume->volume,
			&command->localIrradiance, volume->coefficientBytes, volume->coefficientByteLength,
			volume->validityBytes, volume->validityCount, &debug ) ) continue;
		cell[0] = FrontendIrradianceFloorDiv(
			FrontendIrradiancePositionQ16( command->entity.origin[0] ) - volume->placement.origin.x,
			volume->placement.spacing.x );
		cell[1] = FrontendIrradianceFloorDiv(
			FrontendIrradiancePositionQ16( command->entity.origin[1] ) - volume->placement.origin.y,
			volume->placement.spacing.y );
		cell[2] = FrontendIrradianceFloorDiv(
			FrontendIrradiancePositionQ16( command->entity.origin[2] ) - volume->placement.origin.z,
			volume->placement.spacing.z );
		for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
			if ( cell[axis] < 0 ) cell[axis] = 0;
			if ( cell[axis] >= (int64_t)volume->placement.dimensions[axis] - 1 )
				cell[axis] = (int64_t)volume->placement.dimensions[axis] - 2;
		}
		for ( corner = 0u; corner < 8u; ++corner ) {
			const uint32_t x = (uint32_t)cell[0] + ( corner & 1u );
			const uint32_t y = (uint32_t)cell[1] + ( ( corner >> 1u ) & 1u );
			const uint32_t z = (uint32_t)cell[2] + ( ( corner >> 2u ) & 1u );
			corners[corner][0] = (float)( (int64_t)volume->placement.origin.x +
				(int64_t)volume->placement.spacing.x * x ) / RAL_LIGHT_Q16_ONE;
			corners[corner][1] = (float)( (int64_t)volume->placement.origin.y +
				(int64_t)volume->placement.spacing.y * y ) / RAL_LIGHT_Q16_ONE;
			corners[corner][2] = (float)( (int64_t)volume->placement.origin.z +
				(int64_t)volume->placement.spacing.z * z ) / RAL_LIGHT_Q16_ONE;
		}
		for ( edge = 0u; edge < 12u; ++edge ) {
			static const uint8_t edges[12][2] = {
				{0,1},{2,3},{4,5},{6,7},{0,2},{1,3},{4,6},{5,7},{0,4},{1,5},{2,6},{3,7}
			};
			FrontendIrradianceDebugSegment( corners[edges[edge][0]], corners[edges[edge][1]],
				view, 0.35f, cellColor );
		}
		for ( corner = 0u; corner < 8u; ++corner ) {
			const uint32_t x = (uint32_t)cell[0] + ( corner & 1u );
			const uint32_t y = (uint32_t)cell[1] + ( ( corner >> 1u ) & 1u );
			const uint32_t z = (uint32_t)cell[2] + ( ( corner >> 2u ) & 1u );
			const uint32_t probeIndex = x + volume->placement.dimensions[0] *
				( y + volume->placement.dimensions[1] * z );
			const ralIrradianceDebugProbe_t *selected = NULL;
			byte color[4] = { 120, 120, 120, 255 };
			float size = 1.5f;
			for ( uint32_t selectedIndex = 0u; selectedIndex < debug.selectedProbeCount; ++selectedIndex )
				if ( debug.selected[selectedIndex].probeIndex == probeIndex ) {
					selected = &debug.selected[selectedIndex]; break;
				}
			if ( !volume->validityBytes[probeIndex] ) {
				color[0] = 255; color[1] = 32; color[2] = 32;
			} else if ( selected ) {
				vec3_t coefficientDirection, rayEnd;
				color[0] = FrontendIrradianceDebugChannel( selected->coefficientsQ16[0][0] );
				color[1] = FrontendIrradianceDebugChannel( selected->coefficientsQ16[0][1] );
				color[2] = FrontendIrradianceDebugChannel( selected->coefficientsQ16[0][2] );
				size += 5.0f * (float)selected->weightQ16 / RAL_LIGHT_Q16_ONE;
				for ( uint32_t axis = 0u; axis < 3u; ++axis )
					coefficientDirection[axis] = (float)( selected->coefficientsQ16[axis + 1u][0] +
						selected->coefficientsQ16[axis + 1u][1] + selected->coefficientsQ16[axis + 1u][2] ) /
						( 3.0f * RAL_LIGHT_Q16_ONE );
				if ( VectorNormalize( coefficientDirection ) > 0.0f ) {
					VectorMA( corners[corner], 8.0f, coefficientDirection, rayEnd );
					FrontendIrradianceDebugSegment( corners[corner], rayEnd, view, 0.5f, color );
				}
			}
			FrontendIrradianceDebugQuad( corners[corner], view->viewaxis[1], view->viewaxis[2],
				size, color );
		}
		drawnEntities++;
	}
}

static void FrontendRenderScene( const refdef_t *view, int worldIndex )
{
	const renderEntityCommand_t *entityCommands;
	uint32_t entityCount;
	if ( view && !( view->rdflags & RDF_NOWORLDMODEL ) ) R_SetWorldSlot( worldIndex );
#ifdef USE_VULKAN
	renderAtmosphereMediaSnapshot_t	  mediaSnapshot;
	renderSurfaceClimateSnapshot_t	  surfaceSnapshot;
	const atmosphereMediaVolume_t	 *mediaVolumes;
	const renderSurfaceClimateTile_t *surfaceTiles;
	ralAtmosphereSurfaceTile_t		  gpuSurfaceTiles[RAL_ATMOSPHERE_MAX_SURFACE_TILES];
	wired_renderer_fixtures_inject_frontend( view );
	if ( RenderSubmission_AtmosphereMediaSnapshot( &s_frontendSubmission, &mediaSnapshot, &mediaVolumes ) )
		RE_SetAtmosphereMediaVolumes( mediaVolumes, mediaSnapshot.count, mediaSnapshot.digest );
	if ( RenderSubmission_AtmosphereSurfaceSnapshot( &s_frontendSubmission, &surfaceSnapshot, &surfaceTiles ) &&
		 surfaceSnapshot.tileCount <= RAL_ATMOSPHERE_MAX_SURFACE_TILES ) {
		memset( gpuSurfaceTiles, 0, sizeof( gpuSurfaceTiles ) );
		for ( uint32_t i = 0u; i < surfaceSnapshot.tileCount; ++i ) {
			gpuSurfaceTiles[i].tileX	  = surfaceTiles[i].tileX;
			gpuSurfaceTiles[i].tileY	  = surfaceTiles[i].tileY;
			gpuSurfaceTiles[i].eventMask  = surfaceTiles[i].eventMask;
			gpuSurfaceTiles[i].climate[0] = surfaceTiles[i].wetness;
			gpuSurfaceTiles[i].climate[1] = surfaceTiles[i].frost;
			gpuSurfaceTiles[i].climate[2] = surfaceTiles[i].snow;
			gpuSurfaceTiles[i].climate[3] = surfaceTiles[i].melt;
		}
		RE_SetAtmosphereSurfaceTiles( gpuSurfaceTiles, surfaceSnapshot.tileCount, surfaceSnapshot.generation );
	}
#endif
	FrontendDrawEmissiveDebug( view );
	FrontendDecline( RenderSubmission_RenderScene( &s_frontendSubmission, view, worldIndex ), "scene" );
	FrontendBridgeEmissiveProxyLights();
	entityCommands = RenderSubmission_EntityCommands( &s_frontendSubmission, &entityCount );
	if ( entityCommands ) {
		for ( uint32_t entityIndex = 0u; entityIndex < entityCount; ++entityIndex ) {
			if ( entityCommands[entityIndex].modelGi.taps[0].anchor[3] )
				wired_vk_entity_gi(entityIndex,&entityCommands[entityIndex].modelGi);
			if ( !entityCommands[entityIndex].hasLocalIrradiance ) continue;
			FrontendDecline( RE_SetRefEntityLocalIrradiance( entityIndex,
				entityCommands[entityIndex].localIrradiance.blendedCoefficientsQ16,
				entityCommands[entityIndex].localIrradiance.coefficientHash ),
				"vulkan-entity-irradiance" );
		}
		FrontendDrawIrradianceDebug( view, entityCommands, entityCount );
	}
	RE_RenderScene( view, worldIndex );
}
static void FrontendSetColor( const float *color )
{
	RE_SetColor( color );
	FrontendDecline( RenderSubmission_SetColor( &s_frontendSubmission, color ), "ui-color" );
}
static void FrontendSetUiTransform( const refUiTransform_t *transform )
{
	RE_SetUiTransform( transform );
	FrontendDecline( RenderSubmission_SetUiTransform( &s_frontendSubmission, transform ),
		"ui-transform" );
}
static void wired_submit_clip( const float *region )
{
	wired_set_ui_clip( &s_frontendSubmission, region );
}
static void FrontendStretchPic( float x, float y, float width, float height, float s1, float t1, float s2, float t2,
								qhandle_t material )
{
	FrontendDecline(
		wired_submit_ui_pic( &s_frontendSubmission, x, y, width, height, s1, t1, s2, t2, material, RE_StretchPic ),
		"ui-quad" );
}
static void FrontendStretchPicOverlay( float x, float y, float width, float height, float s1, float t1, float s2,
									   float t2, qhandle_t material )
{
	FrontendDecline(
		wired_submit_ui_pic( &s_frontendSubmission, x, y, width, height, s1, t1, s2, t2, material, RE_StretchPicOverlay ),
		"ui-overlay" );
}
static void FrontendRotatedPic( float x, float y, float width, float height, float s1, float t1, float s2, float t2,
								float angle, qhandle_t material )
{
	RE_RotatedPic( x, y, width, height, s1, t1, s2, t2, angle, material );
	FrontendDecline(
		RenderSubmission_AddUiQuad( &s_frontendSubmission, x, y, width, height, s1, t1, s2, t2, angle, material ),
		"ui-rotated" );
}
static void FrontendDrawLine( float x1, float y1, float x2, float y2, float width, qhandle_t material )
{
	RE_DrawLine( x1, y1, x2, y2, width, material );
	FrontendDecline( RenderSubmission_AddUiLine( &s_frontendSubmission, x1, y1, x2, y2, width, material ), "ui-line" );
}
static void FrontendMenuBackdrop( float x, float y, float width, float height, float time, float mouseX, float mouseY,
								  float transition )
{
	RE_DrawMenuBackdrop( x, y, width, height, time, mouseX, mouseY, transition );
	FrontendDecline( RenderSubmission_AddUiQuad( &s_frontendSubmission, x, y, width, height, time, mouseX, mouseY,
												 transition, 0.0f, INT_MAX ),
					 "ui-backdrop" );
}

#ifdef USE_RENDERER_DLOPEN
Q_EXPORT
#endif
qboolean WiredVulkan_GetFrontendReceipt( renderSubmissionReceipt_t *outReceipt )
{
	if ( !outReceipt || !RenderSubmission_ReceiptExact( &s_frontendPublished, &s_frontendPublished ) )
		return qfalse;
	*outReceipt = s_frontendPublished;
	return qtrue;
}


/*
@@@@@@@@@@@@@@@@@@@@@
GetRefAPI
@@@@@@@@@@@@@@@@@@@@@
*/
#ifdef USE_RENDERER_DLOPEN
Q_EXPORT refexport_t *QDECL GetRefAPI( int apiVersion, refimport_t *rimp )
{
#else
refexport_t *GetRefAPI( int apiVersion, refimport_t *rimp )
{
#endif

#define re s_re

	ri = *rimp;

	memset( &re, 0, sizeof( re ) );

	if ( apiVersion != REF_API_VERSION ) {
		R_LOG( rch_init, SEV_INFO, "Mismatched REF_API_VERSION: expected %i, got %i\n", REF_API_VERSION, apiVersion );
		return NULL;
	}
	if ( s_frontendModuleGeneration == UINT64_MAX - 1u ||
		 !RenderSubmission_Init( &s_frontendSubmission, ++s_frontendModuleGeneration ) )
		return NULL;
	memset( &s_frontendMaterialScripts, 0, sizeof( s_frontendMaterialScripts ) );
	if ( !RenderMaterialScript_Load( &s_frontendMaterialScripts, &ri ) ) {
		RenderSubmission_Reset( &s_frontendSubmission );
		return NULL;
	}
	memset( wired_vk_material_handles, 0, sizeof(wired_vk_material_handles) );
	s_frontendFrameGeneration		= s_frontendModuleGeneration;
	s_frontendLastLoggedWorldDigest = 0u;
	memset( &s_frontendPublished, 0, sizeof( s_frontendPublished ) );

	// the RE_ functions are Renderer Entry points

	re.Shutdown = FrontendShutdown;

	re.BeginRegistration	   = wired_vk_begin_registration;
	re.RegisterModel		   = FrontendRegisterModel;
	re.RegisterSkin			   = FrontendRegisterSkin;
	re.RegisterShader		   = FrontendRegisterShader;
	re.RegisterShaderNoMip	   = FrontendRegisterShaderNoMip;
	re.RegisterShaderLightMap  = FrontendRegisterShaderLightMap;
	re.RegisterMSDFShader	   = FrontendRegisterMsdf;
	re.RegisterPrimitiveShader = FrontendRegisterPrimitive;
	re.PinShaderImages		   = RE_PinShaderImages;
	re.LoadWorld			   = FrontendLoadWorld;
	re.SelectWorld             = FrontendSelectWorld;
	re.UnloadWorld             = FrontendUnloadWorld;
	re.ResidentWorldCount      = FrontendResidentWorldCount;
	re.LightEditor = wired_light_editor_access;
	re.GpuMemoryByOwner = wired_gpu_memory;
	re.WorldContentIdentity    = FrontendWorldContentIdentity;
	re.SetWorldVisData		   = RE_SetWorldVisData;
	re.EndRegistration		   = RE_EndRegistration;

	re.BeginFrame		   = FrontendBeginFrame;
	re.EndFrame			   = FrontendEndFrame;
	re.PresentationChanged = RE_PresentationChanged;
	re.FrameBacklog = wired_vk_frame_backlog;
	re.GetGpuProfileSample = vk_gpu_profile_sample;

	re.MarkFragments = R_MarkFragments;
	re.LerpTag		 = R_LerpTag;
	re.ModelBounds	 = R_ModelBounds;

	re.ClearScene					   = FrontendClearScene;
	re.AddRefEntityToScene			   = FrontendAddEntity;
	re.AddRefEntityToSceneTemporal	   = FrontendAddEntityTemporal;
	re.AddPolyToScene				   = FrontendAddPoly;
	re.LightForPoint				   = R_LightForPoint;
	re.AddLightToScene				   = FrontendAddLight;
	re.AddAdditiveLightToScene		   = FrontendAddAdditiveLight;
	re.AddLinearLightToScene		   = FrontendAddLinearLight;
	re.AddHybridLightToScene		   = FrontendAddHybridLight;
	re.AddRibbonToScene				   = RE_AddRibbonToScene;
	re.AddBeamToScene				   = RE_AddBeamToScene;
	re.AddRailRibbonToScene			   = RE_AddRailRibbonToScene;
	re.AddSpriteToScene				   = RE_AddSpriteToScene;
	re.EmitParticles				   = RE_EmitParticles;
	re.AddDecalToScene				   = RE_AddDecalToScene;
	re.RegisterParticleClass		   = FrontendRegisterParticleClass;
	re.SetAtmosphere				   = FrontendSetAtmosphere;
	re.SetAtmosphereHeightgrid		   = RE_SetAtmosphereHeightgrid;
	re.AddAtmosphereEmitter			   = FrontendAddAtmosphereEmitter;
	re.RegisterAtmosphereEffectProfile = FrontendRegisterAtmosphereEffectProfile;
	re.AddAtmosphereSurfaceEvent	   = FrontendAddAtmosphereSurfaceEvent;
	re.AddAtmosphereMediaVolume		   = FrontendAddAtmosphereMediaVolume;
	re.CookLightingProject			   = FrontendCookLightingProject;
	re.CookMaterialProject			   = FrontendCookMaterialProject;
	re.AddLensSourceToScene			   = RE_AddLensSourceToScene;
	re.GetLensVisibility			   = RE_GetLensVisibility;
#if FEAT_HALO
	re.AddHaloToScene = RE_AddHaloToScene;
#endif
	re.GetGlobalFog = RE_GetGlobalFog;
	re.GetViewFog	= RE_GetViewFog;

	re.RenderScene = FrontendRenderScene;

	re.SetColor				 = FrontendSetColor;
	re.SetClipRegion		 = wired_submit_clip;
	re.SetUiTransform		 = FrontendSetUiTransform;
	re.SetMSDFOutline		 = RE_SetMSDFOutline;
	re.SetMSDFShadow		 = RE_SetMSDFShadow;
	re.DrawStretchPic		 = FrontendStretchPic;
	re.DrawMenuBackdrop		 = FrontendMenuBackdrop;
	re.DrawStretchPicOverlay = FrontendStretchPicOverlay;
	re.DrawRotatedPic		 = FrontendRotatedPic;
	re.DrawLine				 = FrontendDrawLine;
	re.DrawStretchRaw		 = RE_StretchRaw;
	re.UploadCinematic		 = RE_UploadCinematic;

	re.RegisterFont	  = RE_RegisterFont;
	re.RemapShader	  = RE_RemapShader;
	re.GetEntityToken = RE_GetEntityToken;
	re.inPVS		  = R_inPVS;

	re.TakeVideoFrame	= RE_TakeVideoFrame;
	re.SetColorMappings = R_SetColorMappings;

	re.ThrottleBackend = RE_ThrottleBackend;
	re.FinishBloom	   = RE_FinishBloom;
	re.CanMinimize	   = RE_CanMinimize;
	re.GetConfig	   = RE_GetConfig;
	re.GetMemoryBudget = vk_ral_query_memory_budget;
	re.VertexLighting  = RE_VertexLighting;
	re.SyncRender	   = RE_SyncRender;

#if FEAT_IQM
	re.GetIQMAnimations = R_GetIQMAnimations;
#endif // FEAT_IQM
	re.GetMDLAnimations = R_GetMDLAnimations;

	re.SetLightstylePattern = RE_SetLightstylePattern;

	// register the persistent command set ONCE per
	// renderer-DLL load. ri (the engine import table) is populated above
	// (`ri = *rimp;`) so ri.Cmd_AddCommand is valid here. Survives
	// REF_LEVEL_ONLY teardown; removed by RE_Shutdown when code != REF_LEVEL_ONLY
	// (immediately before CL_ShutdownRef unloads the DLL).
	RE_RegisterPersistentCommands();

	return &re;
#undef re
}
