// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef TR_LOCAL_H
#define TR_LOCAL_H

#define USE_VBO				// store static world geometry in VBO
#define USE_FOG_ONLY
#define USE_FOG_COLLAPSE	// not compatible with legacy dlights
#if defined (USE_VBO) && !defined(USE_FOG_ONLY)
#define USE_FOG_ONLY
#endif
/* Reversed-Z projection (far = 0, near = 1) shared by the projection setup in tr_main.c and the
 * backend depth state. It was defined only in the Vulkan header, so moving tr_main.c into this
 * directory silently compiled the projection WITHOUT it (broken depth on walls and the view model). */
#define USE_REVERSED_DEPTH

#define USE_PMLIGHT			// per-pixel (GPU) dynamic lights via \r_dynamiclight 1 (world + models)
#define MAX_REAL_DLIGHTS	(MAX_DLIGHTS*2)
#define MAX_LITSURFS		(MAX_DRAWSURFS)
#define	MAX_FLARES			256

#define MAX_TEXTURE_SIZE	2048 // must be less or equal to 32768

#define USE_BUFFER_CLEAR	/* clear attachments on render pass begin */

#ifdef USE_VBO
#define USE_VBO_GRID		/* put SF_GRID to VBO */
#endif

//#define USE_TESS_NEEDS_NORMAL
//#define USE_TESS_NEEDS_ST2

#include "../../qcommon/q_shared.h"
#include "tr_temporal_batch_request.h"
#include "tr_temporal_history.h"
#include "../frontend/render_antialiasing.h"
#include "../../qcommon/qfiles.h"
#include "../../qcommon/qcommon.h"
#include "../frontend/tr_public.h"
#include "../frontend/render_fog_light.h"
#include "../frontend/render_submission_world.h"
#include "../frontend/render_submission_effects.h"
#include "../ral/core/ral_lighting.h"
#include "../ral/core/ral_material_runtime.h"
#include "tr_common.h"
#include "tr_temporal_entity_cache.h"
#include "../frontend/tr_screenshot.h"
#if FEAT_IQM
#include "iqm.h"
#include "tr_temporal_iqm_motion.h"
#endif // FEAT_IQM

struct q1AnimChain_s; // defined in src/engine/render/frontend/r_q1_texture.h


/* Neutral spellings of the three Vulkan types the renderer's shared structs store.
 * They have exactly the layout of the Vulkan ones: VkSamplerAddressMode is a 32-bit
 * enum, and VkDescriptorSet is a non-dispatchable handle, which the Vulkan headers
 * define as a pointer on 64-bit targets and as a 64-bit integer elsewhere (the same
 * condition they use). vk_local.h asserts the match, so the neutral renderer files
 * need not see a Vulkan header at all. */
typedef int trSamplerAddressMode_t;
#if defined( __LP64__ ) || defined( _WIN64 ) || ( defined( __x86_64__ ) && !defined( __ILP32__ ) ) \
	|| defined( _M_X64 ) || defined( __ia64 ) || defined ( _M_IA64 ) || defined( __aarch64__ ) \
	|| defined( __powerpc64__ )
typedef void *trDescriptorSetHandle_t;   /* the pointer a 64-bit VkDescriptorSet is */
#else
typedef uint64_t trDescriptorSetHandle_t;
#endif

#ifdef USE_VULKAN
/* Backend-neutral renderer header. It names no Vulkan type: the Vulkan layer adds
 * its own declarations in vk_local.h, which includes this file. */
#include "vk_temporal_iqm_geometry.h"
#include "vk_depth_range.h"
#include "../ral/core/ral_residency.h"
// GL constants substitutions
typedef enum {
	GL_NEAREST,
	GL_LINEAR,
	GL_NEAREST_MIPMAP_NEAREST,
	GL_LINEAR_MIPMAP_NEAREST,
	GL_NEAREST_MIPMAP_LINEAR,
	GL_LINEAR_MIPMAP_LINEAR,
	GL_MODULATE,
	GL_ADD,
	GL_ADD_NONIDENTITY,

	GL_BLEND_MODULATE,
	GL_BLEND_ADD,
	GL_BLEND_ALPHA,
	GL_BLEND_ONE_MINUS_ALPHA,
	GL_BLEND_MIX_ALPHA, // SRC_ALPHA + ONE_MINUS_SRC_ALPHA
	GL_BLEND_MIX_ONE_MINUS_ALPHA, // ONE_MINUS_SRC_ALPHA + SRC_ALPHA

	GL_BLEND_DST_COLOR_SRC_ALPHA, // GLS_SRCBLEND_DST_COLOR + GLS_DSTBLEND_SRC_ALPHA

	GL_DECAL,
	GL_BACK_LEFT,
	GL_BACK_RIGHT
} glCompat;

#define GL_INDEX_TYPE		uint32_t
#define MAX_IMAGE_RESIDENCY_MIPS 16
#else
#define GL_INDEX_TYPE		GL_UNSIGNED_INT
#endif

typedef uint32_t glIndex_t;

#define	REFENTITYNUM_BITS	12	// as we actually using only 1 bit for dlight mask in opengl1 renderer
#define	REFENTITYNUM_MASK	((1<<REFENTITYNUM_BITS) - 1)
// the last N-bit number (2^REFENTITYNUM_BITS - 1) is reserved for the special world refentity,
//  and this is reflected by the value of MAX_REFENTITIES (which therefore is not a power-of-2)
#define	MAX_REFENTITIES		((1<<REFENTITYNUM_BITS) - 1)
#define	REFENTITYNUM_WORLD	((1<<REFENTITYNUM_BITS) - 1)
// 14 bits
// can't be increased without changing bit packing for drawsurfs
// see QSORT_SHADERNUM_SHIFT
#define SHADERNUM_BITS	14
#define MAX_SHADERS		(1<<SHADERNUM_BITS)
#define SHADERNUM_MASK	(MAX_SHADERS-1)

typedef struct dlight_s {
	vec3_t	origin;
	vec3_t	origin2;
	vec3_t	dir;		// origin2 - origin

	vec3_t	color;				// range from 0.0 to 1.0, should be color normalized
	float	radius;

	vec3_t	transformed;		// origin in local coordinate system
	vec3_t	transformed2;		// origin2 in local coordinate system
	int		additive;			// texture detail is lost tho when the lightmap is dark
	qboolean linear;
	float coneCode;
	wiredFlashBloom_t flashBloom;
	uint32_t shadowPriority;
#ifdef USE_PMLIGHT
	struct litSurf_s	*head;
	struct litSurf_s	*tail;
#endif
} dlight_t;


// a trRefEntity_t has all the information passed in by
// the client game, as well as some locally derived info
typedef struct {
	refEntity_t	e;
	refEntityMotion_t motion;
	qboolean hasTemporal;
	temporalEntityPoseReceipt_t temporalReceipt;

	float		axisLength;		// compensate for non-normalized axis
	qboolean	lightingCalculated;
	vec3_t		lightDir;		// normalized direction towards light
	vec3_t		ambientLight;	// color normalized to 0-255
	int			ambientLightInt;	// 32 bit rgba packed
	vec3_t		directedLight;
	qboolean	hasLocalIrradiance;
	int32_t		localShQ16[4][3];
	uint64_t	localIrradianceHash;
#ifdef USE_PMLIGHT
	vec3_t		shadowLightDir;	// normalized direction towards light
#endif
	qboolean	intShaderTime;
} trRefEntity_t;


typedef struct {
	vec3_t		origin;			// in world coordinates
	vec3_t		axis[3];		// orientation in world
	vec3_t		viewOrigin;		// viewParms->or.origin in local coordinates
	float		modelMatrix[16];
} orientationr_t;

//===============================================================================

typedef enum {
	SS_BAD,
	SS_PORTAL,			// mirrors, portals, viewscreens
	SS_ENVIRONMENT,		// sky box
	SS_OPAQUE,			// opaque

	SS_DECAL,			// scorch marks, etc.
	SS_SEE_THROUGH,		// ladders, grates, grills that may have small blended edges
						// in addition to alpha test
	SS_BANNER,

	SS_FOG,

	SS_UNDERWATER,		// for items that should be drawn in front of the water plane

	SS_BLEND0,			// regular transparency and filters
	SS_BLEND1,			// generally only used for additive type effects
	SS_BLEND2,
	SS_BLEND3,

	SS_BLEND6,
	SS_STENCIL_SHADOW,
	SS_ALMOST_NEAREST,	// gun smoke puffs

	SS_NEAREST			// blood blobs
} shaderSort_t;


#define MAX_SHADER_STAGES 8

typedef enum {
	GF_NONE,

	GF_SIN,
	GF_SQUARE,
	GF_TRIANGLE,
	GF_SAWTOOTH,
	GF_INVERSE_SAWTOOTH,

	GF_NOISE,
	GF_RANDOM		// per-frame random value in [base, base+amplitude]

} genFunc_t;

typedef enum {
	FT_NONE,
	FT_LINEAR,
	FT_EXP,
	FT_EXP2
} fogType_t;


typedef enum {
	DEFORM_NONE,
	DEFORM_WAVE,
	DEFORM_NORMALS,
	DEFORM_BULGE,
	DEFORM_MOVE,
	DEFORM_AUTOSPRITE,
	DEFORM_AUTOSPRITE2,
	DEFORM_TEXT0,
	DEFORM_TEXT1,
	DEFORM_TEXT2,
	DEFORM_TEXT3,
	DEFORM_TEXT4,
	DEFORM_TEXT5,
	DEFORM_TEXT6,
	DEFORM_TEXT7
} deform_t;

typedef enum {
	AGEN_IDENTITY,
	AGEN_SKIP,
	AGEN_ENTITY,
	AGEN_ONE_MINUS_ENTITY,
	AGEN_VERTEX,
	AGEN_ONE_MINUS_VERTEX,
	AGEN_LIGHTING_SPECULAR,
	AGEN_WAVEFORM,
	AGEN_PORTAL,
	AGEN_CONST
} alphaGen_t;

typedef enum {
	CGEN_BAD,
	CGEN_IDENTITY_LIGHTING,	// full white (linear pipeline)
	CGEN_IDENTITY,			// always (1,1,1,1)
	CGEN_ENTITY,			// grabbed from entity's modulate field
	CGEN_ONE_MINUS_ENTITY,	// grabbed from 1 - entity.modulate
	CGEN_EXACT_VERTEX,		// tess.vertexColors
	CGEN_VERTEX,			// tess.vertexColors (verbatim)
	CGEN_ONE_MINUS_VERTEX,
	CGEN_WAVEFORM,			// programmatically generated
	CGEN_LIGHTING_DIFFUSE,
	CGEN_FOG,				// standard fog
	CGEN_CONST				// fixed color
} colorGen_t;

typedef enum {
	TCGEN_BAD,
	TCGEN_IDENTITY,			// clear to 0,0
	TCGEN_LIGHTMAP,
	TCGEN_TEXTURE,
	TCGEN_ENVIRONMENT_MAPPED,
	TCGEN_ENVIRONMENT_MAPPED_FP, // with correct first-person mapping
	TCGEN_FOG,
	TCGEN_VECTOR			// S and T from world coordinates
} texCoordGen_t;

typedef enum {
	ACFF_NONE,
	ACFF_MODULATE_RGB,
	ACFF_MODULATE_RGBA,
	ACFF_MODULATE_ALPHA
} acff_t;

typedef struct {
	float base;
	float amplitude;
	float phase;
	float frequency;

	genFunc_t	func;
} waveForm_t;

#define TR_MAX_TEXMODS 4

typedef enum {
	TMOD_NONE,
	TMOD_TRANSFORM,
	TMOD_TURBULENT,
	TMOD_SCROLL,
	TMOD_SCALE,
	TMOD_STRETCH,
	TMOD_ROTATE,
	TMOD_ENTITY_TRANSLATE,
	TMOD_OFFSET,
	TMOD_SCALE_OFFSET,
	TMOD_OFFSET_SCALE,
} texMod_t;

#define	MAX_SHADER_DEFORMS	3
typedef struct {
	deform_t	deformation;			// vertex coordinate modification type

	vec3_t		moveVector;
	waveForm_t	deformationWave;
	float		deformationSpread;

	float		bulgeWidth;
	float		bulgeHeight;
	float		bulgeSpeed;
} deformStage_t;


typedef struct {
	texMod_t		type;

	union {

		// used for TMOD_TURBULENT and TMOD_STRETCH
		waveForm_t		wave;

		// used for TMOD_TRANSFORM
		struct {
			float		matrix[2][2];	// s' = s * m[0][0] + t * m[1][0] + trans[0]
			float		translate[2];	// t' = s * m[0][1] + t * m[0][1] + trans[1]
		};

		// used for TMOD_SCALE, TMOD_OFFSET, TMOD_SCALE_OFFSET
		struct {
			float		scale[2];		// s' = s * scale[0] + offset[0]
			float		offset[2];		// t' = t * scale[1] + offset[1]
		};

		// used for TMOD_SCROLL
		float			scroll[2];		// s' = s + scroll[0] * time
										// t' = t + scroll[1] * time
		// used for TMOD_ROTATE
		// + = clockwise
		// - = counterclockwise
		float			rotateSpeed;

	};

} texModInfo_t;


#define MAX_IMAGE_ANIMATIONS		24
#define MAX_IMAGE_ANIMATIONS_VQ3	8

#define LIGHTMAP_INDEX_NONE			0
#define LIGHTMAP_INDEX_SHADER		1
#define LIGHTMAP_INDEX_OFFSET		2
#define LIGHTMAP_PROP_OFFSET		8192	/* propLightmaps[] base; no world BSP produces this many pages */

typedef struct {
	image_t			*image[MAX_IMAGE_ANIMATIONS];
	int				numImageAnimations;
	double			imageAnimationSpeed;	// -EC- set to double

	texCoordGen_t	tcGen;
	vec3_t			tcGenVectors[2];

	int				numTexMods;
	texModInfo_t	*texMods;

	waveForm_t		rgbWave;
	colorGen_t		rgbGen;

	waveForm_t		alphaWave;
	alphaGen_t		alphaGen;

	color4ub_t		constantColor;			// for CGEN_CONST and AGEN_CONST

	acff_t			adjustColorsForFog;

	int				videoMapHandle;
	int				lightmap;				// LIGHTMAP_INDEX_NONE, LIGHTMAP_INDEX_SHADER, LIGHTMAP_INDEX_OFFSET
	qboolean		isVideoMap;
	unsigned int 	isScreenMap : 1;
	unsigned int 	dlight : 1;
	qboolean		loopingImageAnim;		// if qfalse, clamp to last frame instead of looping (imageAnimClamp)
} textureBundle_t;

#ifdef USE_VULKAN
#if FEAT_PBR
#define NUM_TEXTURE_BUNDLES 4  // 0=diffuse, 1=lightmap, 2=normalmap, 3=pbrmap
#else
#define NUM_TEXTURE_BUNDLES 3
#endif
#else
#define NUM_TEXTURE_BUNDLES 2
#endif

typedef struct {
	qboolean		active;

	textureBundle_t	bundle[NUM_TEXTURE_BUNDLES];

	unsigned		stateBits;					// GLS_xxxx mask
	int			mtEnv;						// 0, GL_MODULATE, GL_ADD, GL_DECAL
	int			mtEnv3;						// 0, GL_MODULATE, GL_ADD, GL_DECAL

	qboolean		isDetail;
	qboolean		depthFragment;

#ifdef USE_VULKAN
	uint32_t		tessFlags;
	uint32_t		numTexBundles;

	uint32_t		vk_pipeline[2]; // normal,fogged
	uint32_t		vk_mirror_pipeline[2];

	uint32_t		vk_pipeline_df; // depthFragment
	uint32_t		vk_mirror_pipeline_df;
#endif

#ifdef USE_VBO
	uint32_t		rgb_offset[NUM_TEXTURE_BUNDLES]; // within current shader
	uint32_t		tex_offset[NUM_TEXTURE_BUNDLES]; // within current shader
#endif

	float			zFadeBounds[2];		// distance-based stage fading [near, far]; {0,0} = disabled

} shaderStage_t;

struct shaderCommands_s;

typedef enum {
	FP_NONE,		// surface is translucent and will just be adjusted properly
	FP_EQUAL,		// surface is opaque but possibly alpha tested
	FP_LE			// surface is translucent, but still needs a fog pass (fog surface)
} fogPass_t;

typedef struct {
	float		cloudHeight;
	image_t		*outerbox[6], *innerbox[6];
} skyParms_t;

typedef struct {
	vec3_t	color;
	float	depthForOpaque;
	fogType_t	type;		// FT_NONE means "use Q3 volume fog only"
	float		density;	// used for FT_EXP, FT_EXP2
	float		farClip;	// used for FT_LINEAR clamping
} fogParms_t;

typedef struct shader_s {
	char		name[MAX_QPATH];		// game path, including extension
	int			lightmapSearchIndex;	// for a shader to match, both name and lightmapIndex must match
	int			lightmapIndex;			// for rendering

	int			index;					// this shader == tr.shaders[index]
	int			sortedIndex;			// this shader == tr.sortedShaders[sortedIndex]

	float		sort;					// lower numbered shaders draw before higher numbered

	qboolean	defaultShader;			// we want to return index 0 if the shader failed to
										// load for some reason, but R_FindShader should
										// still keep a name allocated for it, so if
										// something calls RE_RegisterShader again with
										// the same name, we don't try looking for it again

	qboolean	explicitlyDefined;		// found in a .shader file

	int			surfaceFlags;			// if explicitlyDefined, this will have SURF_* flags
	int			contentFlags;

	qboolean	entityMergable;			// merge across entites optimizable (smoke, blood)

	qboolean	isSky;
	skyParms_t	sky;
	fogParms_t	fogParms;

	float		portalRange;			// distance to fog out at
	float		portalRangeR;

	qboolean	multitextureEnv;		// if shader has multitexture stage(s)

	// True when the baked lightmap is carried by its own trailing single-texture
	// pass (lightmap in bundle[0]) instead of being collapsed into bundle[1] of a
	// diffuse stage. Such shaders (e.g. animated/inset floors whose diffuse stages
	// collapse among themselves and push the lightmap to a separate stage) escape
	// the bundle[1]-keyed r_lightmap whiten; the stage-iterate path uses this to
	// whiten the preceding diffuse stages instead, so r_lightmap 1 still yields a
	// lightmap-only view. Detected at FinishShader after collapse.
	qboolean	separateLightmapPass;
	// Backend projection of the backend-neutral wiredLighting authority. Values
	// are linear radiance; only the first world base-pass stage consumes them.
	vec3_t		emissionRadiance;
	// Backend projection of the immutable cooked material-factor cohort.  Native
	// handles stay adapter-owned; these values are refreshed from RenderSubmission.
	vec4_t		materialBaseColor;
	vec4_t		materialFactors;
	qboolean	materialFactorsReady;
	// The cooked material was authored as PBR (Lua or glTF source), not synthesised
	// from a classic Q3 shader. Only these take the base-pass IBL factors-only route;
	// every classic Q3 material also has materialFactorsReady with default factors.
	qboolean	materialPbrAuthored;

	cullType_t	cullType;				// CT_FRONT_SIDED, CT_BACK_SIDED, or CT_TWO_SIDED
	qboolean	polygonOffset;			// set for decals and other items that must be offset

	unsigned	noMipMaps:1;			// for console fonts, 2D elements, etc.
	unsigned	noPicMip:1;				// for images that must always be full resolution
	unsigned	noLightScale:1;
	unsigned	noVLcollapse:1;			// ignore vertexlight mode

	fogPass_t	fogPass;				// draw a blended pass, possibly with depth test equals

	qboolean	needsNormal;			// not all shaders will need all data to be gathered
	//qboolean	needsST1;
	qboolean	needsST2;
	//qboolean	needsColor;

	int			numDeforms;
	deformStage_t	deforms[MAX_SHADER_DEFORMS];


	int			numUnfoggedPasses;
	shaderStage_t	*stages[MAX_SHADER_STAGES];

#ifdef USE_PMLIGHT
	int			lightingStage;
	int			lightingBundle;
#endif
	qboolean	fogCollapse;
	int			tessFlags;

#ifdef USE_VBO
	// VBO structures
	qboolean	isStaticShader;
	int			svarsSize;
	int			iboOffset;
	int			vboOffset;
	int			normalOffset;
	int			numIndexes;
	int			numVertexes;
	int			curVertexes;
	int			curIndexes;
#endif

	int			hasScreenMap;

	void	(*optimalStageIteratorFunc)( void );

	double	clampTime;						// time this shader is clamped to - set to double for frameloss fix -EC-
	double	timeOffset;						// current time offset for this shader - set to double for frameloss fix -EC-

	struct shader_s *remappedShader;		// current shader this one is remapped too

	qboolean	msdf;				// qtrue if this is an MSDF atlas shader
	float		msdfDistanceRange;	// distance field range from msdf-atlas-gen
	int			msdfAtlasWidth;		// atlas texture width
	int			msdfAtlasHeight;	// atlas texture height

	int              q1NumAnimFrames;  /* diffuse frame count, excluding optional glow bank */
	qboolean         q1Switch;         /* +0 sequence with a separate +A state */
	struct image_s  *q1Glow;           /* unlit layer for the static Q1 lightstyle pass */
	struct image_s  *q1AnimArray;      /* VK_IMAGE_VIEW_TYPE_2D_ARRAY; NULL if unavailable */

	struct	shader_s	*next;
} shader_t;


// trRefdef_t holds everything that comes in refdef_t,
// as well as the locally generated scene information
typedef struct {
	int			x, y, width, height;
	float		fov_x, fov_y;
	vec3_t		vieworg;
	vec3_t		viewaxis[3];		// transformation matrix

	stereoFrame_t	stereoFrame;

	int			time;				// shader animation time in milliseconds (may be pinned)
	int			sceneTime;			// original refdef time for temporal history; unaffected by shader pinning
	int			rdflags;			// RDF_NOWORLDMODEL, etc

	// 1 bits will prevent the associated area from rendering at all
	byte		areamask[MAX_MAP_AREA_BYTES];
	qboolean	areamaskModified;	// qtrue if areamask changed since last scene

	double		floatTime;			// tr.refdef.time / 1000.0 -EC- set to double

	// text messages for deform text shaders
	char		text[MAX_RENDER_STRINGS][MAX_RENDER_STRING_LENGTH];

	int			num_entities;
	trRefEntity_t	*entities;

	unsigned int num_dlights;
	struct dlight_s	*dlights;

	int			numPolys;
	struct srfPoly_s	*polys;

	int			numDrawSurfs;
	struct drawSurf_s	*drawSurfs;
#ifdef USE_PMLIGHT
	int			numLitSurfs;
	struct litSurf_s	*litSurfs;
	// Forward+ deduped lit-surface union — each surface lit by ANY light appears
	// ONCE (the per-light litSurfs[] above has per-(surface,light) duplicates). Built
	// in the per-light walk using surface and entity keys, consumed once by the
	// Forward+ lit pass (which sums the tile's lights per fragment). Reuses litSurf_t
	// entries from a separate pool slice.
	int			numFpUnionSurfs;
	struct litSurf_s	*fpUnionSurfs;
#endif
#ifdef USE_VULKAN
	qboolean	switchRenderPass;
	qboolean	needScreenMap;
#endif
} trRefdef_t;


// Block 5d: per-texture colour domain. CD_SRGB texels are sRGB display
// content and get decoded (sRGBToLinear) at sample time; CD_LINEAR texels
// are linear data (normal/spec/roughness/metal/AO/height masks, framebuffer
// reads, etc.) and are fetched raw. Auto-classified by filename suffix in
// R_CreateImage; overridable per shader stage via linearMap/srgbMap/gammaMap.
typedef enum {
	CD_SRGB   = 0,
	CD_LINEAR = 1,
} colorDomain_t;

typedef struct image_s {
	char		*imgName;			// image path, including extension
	char		*imgName2;			// image path with real file extension
	struct image_s *next;			// for hash search
	int			width, height;		// source image
	int			uploadWidth;		// after power of two and picmip but not including clamp to MAX_TEXTURE_SIZE
	int			uploadHeight;
	uint32_t	mipLevelCount;		// exact VkImage/RAL wrapper mip count
	imgFlags_t	flags;
	colorDomain_t colorDomain;		// Block 5d: CD_SRGB (decode at sample) | CD_LINEAR (raw fetch)
	uint32_t	layerCount;			/* 1 for 2D, 6 for cube, N for VK_IMAGE_VIEW_TYPE_2D_ARRAY */
	texType_t	texType;			// TEXTYPE_2D (default) | _CUBE | _3D — drives VkImageType / view type
	int			depth;				// volume slice count (extent.depth); 1 for 2D / cube
	int			frameUsed;			// for texture usage in frame statistics

#ifdef USE_VULKAN
	int			internalFormat;

	trSamplerAddressMode_t wrapClampMode;   /* a VkSamplerAddressMode value */
	// Descriptor set that contains single descriptor used to access the given image.
	// Native mirror of the RAL-owned combined-sampler group below.
	trDescriptorSetHandle_t descriptor;     /* a VkDescriptorSet */
	// Direct RAL ownership cohort for the exact asset texture. The group owns its
	// arena descriptor and the view is a child of `ral`; teardown order is
	// group -> descriptor/residency views -> texture.
	struct ralBindGroup_s *ralDescriptor;
	struct ralTextureView_s *ralDescriptorView;
	struct ralSampler_s *ralDescriptorSampler;
	// Sole GPU texture identity for ordinary, packed/compressed, cube, array and
	// 3D image_t assets. Native handles are backend-private borrowed mirrors only.
	struct ralTexture_s *ral;
	/* Exact portable identity of this file-backed resident texture.  The key is
	 * stable across eviction/recreate; runtimeResource is refreshed from the
	 * new RAL allocation generation after every re-residency operation. */
	ralTextureCacheKey_t ralTextureCacheKey;
	ralMaterialRuntimeResource_t ralMaterialRuntimeResource;
	qboolean ralTextureCacheKeyReady;
	// Portable sampling view used by the bindless residency path. It currently
	// spans the full mip chain (behavior-preserving); future coarse-parent
	// fallback changes only this view range, never the bindless descriptor ABI.
	struct ralTextureView_s *ralResidencyView;
	// Optional baseMip=1 parent view used only while the residency scheduler
	// holds a coarse fallback in the bindless slot. NULL in normal/full mode.
	struct ralTextureView_s *ralCoarseResidencyView;
	// Persistent page-address + lifecycle authority for the RAL mip chain.
	// MAX_TEXTURE_SIZE currently needs at most 12 levels; keep headroom for
	// future backend limits while retaining owner-local fixed storage.
	uint32_t ralResidencyMipCount;
	ralResidencyPageRecord_t ralMipResidency[MAX_IMAGE_RESIDENCY_MIPS];
	int		ralBindlessSlot;       // index into ral_bindless_set (-1 when not registered)
	// bindless-main-shader: index into the RAL bindless set's sampler-
	// array binding (WIRED_BINDLESS_BIND_SAMPLERS) corresponding to the sampler
	// stored in image->descriptor. Filled at upload_vk_image time alongside
	// vk_find_sampler; -1 when not resolved yet (bindless path not active, or
	// image not yet uploaded).
	int		bindlessSamplerSlot;
	uint64_t	bindlessOwnerGeneration;
#else
	unsigned int		texnum;				// gl texture binding
	int		internalFormat;
	int			TMU;				// only needed for voodoo2
#endif

} image_t;


//=================================================================================

// max surfaces per-skin
// This is an arbitrary limit. Vanilla Q3 only supported 32 surfaces in skins but failed to
// enforce the maximum limit when reading skin files. It was possile to use more than 32
// surfaces which accessed out of bounds memory past end of skin->surfaces hunk block.
#define MAX_SKIN_SURFACES	256

// skins allow models to be retextured without modifying the model file
typedef struct {
	char         name[MAX_QPATH];
	unsigned int nameHash;       // Q_HashSurfaceName( name ) — fast-reject in tr_mesh.c
	shader_t    *shader;
} skinSurface_t;

typedef struct skin_s {
	char		name[MAX_QPATH];		// game path, including extension
	int			numSurfaces;
	skinSurface_t	*surfaces;			// dynamically allocated array of surfaces
} skin_t;


typedef struct {
	int			originalBrushNumber;
	float fogProbes[2];
	vec3_t		bounds[2];

	color4ub_t	colorInt;				// in packed byte format
	vec4_t		color;
	float		tcScale;				// texture coordinate vector scales
	fogParms_t	parms;

	// for clipping distance in fog when outside
	qboolean	hasSurface;
	float		surface[4];
} fog_t;

typedef struct {
	float		eyeT;
	qboolean	eyeOutside;
	vec4_t		fogDistanceVector;
	vec4_t		fogDepthVector;
	const float *fogColor; // vec4_t
} fogProgramParms_t;

#if FEAT_HALO
#define MAX_HALOS 32

typedef struct halo_s {
	vec3_t				origin;
	vec3_t				color;
	vec3_t				transformed;	// viewspace position
	float				scale;
	int					id;
	qboolean			visible;
	struct shader_s		*shader;
} halo_t;
#endif

// Lens-source occlusion (lens-glow unification, B2 thin channel). The game adds
// sources via RE_AddLensSourceToScene (stashed here, NOT projected — backEnd.viewParms
// is invalid at scene-build time); RB_AddLensSourceFlares projects them at render time
// and writes the oracle's registry. Independent of FEAT_HALO (it is the game's
// occlusion read-back channel, not the renderer halo producer).
#define MAX_LENS_SCENE_SOURCES 128

typedef struct {
	vec3_t		origin;			// world position (projected at render time)
	float		radius;			// source radius (oracle sample disc)
	int			id;				// stable per-source key → registry slot
} lensSceneSource_t;

typedef enum {
	PV_NONE = 0,
	PV_PORTAL, // this view is through a portal
	PV_MIRROR, // portal + inverted face culling
	PV_COUNT
} portalView_t;

typedef struct {
	orientationr_t	or;
	orientationr_t	world;
	vec3_t		pvsOrigin;			// may be different than or.origin for portals
	portalView_t portalView;
	int temporalWorldIndex;       // primary-world temporal state owner; -1 for UI/worldless views
	uint64_t temporalFrameId;     // pending history receipt; backend publishes only after submit
	temporalCameraPoseReceipt_t temporalCameraReceipt; // unjittered current/previous camera
	int			frameSceneNum;		// copied from tr.frameSceneNum
	int			frameCount;			// copied from tr.frameCount
	cplane_t	portalPlane;		// clip anything behind this if mirroring
	int			viewportX, viewportY, viewportWidth, viewportHeight;
	int			scissorX, scissorY, scissorWidth, scissorHeight;
	float		fovX, fovY;
	float		projectionMatrix[16];
	cplane_t	frustum[5];
	vec3_t		visBounds[2];
	float		zFar;
	stereoFrame_t	stereoFrame;
#ifdef USE_PMLIGHT
	// each view will have its own dlight set
	unsigned int num_dlights;
	struct dlight_s	*dlights;
#endif
	wiredFogLight_t fogLight;
} viewParms_t;

/*
==============================================================================

SURFACES

==============================================================================
*/

// any changes in surfaceType must be mirrored in rb_surfaceTable[]
typedef enum {
	SF_BAD,
	SF_SKIP,				// ignore
	SF_FACE,
	SF_GRID,
	SF_TRIANGLES,
	SF_POLY,
	SF_MD3,
	SF_MDR,
#if FEAT_IQM
	SF_IQM,
#endif // FEAT_IQM
	SF_FLARE,
	SF_ENTITY,				// surface kinds determined per refEntity_t.reType

	SF_NUM_SURFACE_TYPES,
	SF_MAX = 0x7fffffff			// ensures that sizeof( surfaceType_t ) == sizeof( int )
} surfaceType_t;

typedef struct drawSurf_s {
	unsigned int		sort;			// bit combination for fast compares
	surfaceType_t		*surface;		// any of surface*_t
} drawSurf_t;

#ifdef USE_PMLIGHT
typedef struct litSurf_s {
	unsigned int		sort;			// bit combination for fast compares
	surfaceType_t		*surface;		// any of surface*_t
	struct litSurf_s	*next;
} litSurf_t;
#endif

#define	MAX_FACE_POINTS		64

#define	MAX_PATCH_SIZE		32			// max dimensions of a patch mesh in map file
#define	MAX_GRID_SIZE		(128+1)		// max dimensions of a grid mesh in memory

// when cgame directly specifies a polygon, it becomes a srfPoly_t
// as soon as it is called
typedef struct srfPoly_s {
	surfaceType_t	surfaceType;
	qhandle_t		hShader;
	int				fogIndex;
	int				numVerts;
	polyVert_t		*verts;
} srfPoly_t;


typedef struct srfFlare_s {
	surfaceType_t	surfaceType;
	vec3_t			origin;
	vec3_t			normal;
	vec3_t			color;
} srfFlare_t;

typedef struct srfGridMesh_s {
	surfaceType_t	surfaceType;

	// dynamic lighting information
	int				dlightBits;

	// culling information
	vec3_t			meshBounds[2];
	vec3_t			localOrigin;
	float			meshRadius;

	// lod information, which may be different
	// than the culling information to allow for
	// groups of curves that LOD as a unit
	vec3_t			lodOrigin;
	float			lodRadius;
	int				lodFixed;
	int				lodStitched;
#ifdef USE_VBO
	int				vboItemIndex;
	int				vboExpectIndices;
	int				vboExpectVertices;
#endif
	// vertexes
	int				width, height;
	float			*widthLodError;
	float			*heightLodError;
	drawVert_t		verts[1];		// variable sized
} srfGridMesh_t;


#define	VERTEXSIZE	8
typedef struct {
	surfaceType_t	surfaceType;
	cplane_t	plane;
	vec3_t		faceBounds[2];

	// dynamic lighting information
#ifdef USE_VBO
	int			vboItemIndex;
#endif
	float		*normals;

	// triangle definitions (no normals at points)
	int			numPoints;
	int			numIndices;
	int			ofsIndices;
	shader_t	*altShader;				// Q1 +a frame alt shader (NULL if not a +0 button texture)
	byte		lightStyles[4];			// lightstyle indices per slot (255 = unused)
	float		points[1][VERTEXSIZE];	// variable sized
										// there is a variable length list of indices here also
} srfSurfaceFace_t;


// misc_models in maps are turned into direct geometry by q3map
typedef struct {
	surfaceType_t	surfaceType;

	// dynamic lighting information
#ifdef USE_VBO
	int				vboItemIndex;
#endif

	// culling information (FIXME: use this!)
	vec3_t			bounds[2];
	vec3_t			localOrigin;
	float			radius;

	// triangle definitions
	int				numIndexes;
	int				*indexes;

	int				numVerts;
	drawVert_t		*verts;
} srfTriangles_t;

#if FEAT_IQM
typedef struct {
	vec3_t translate;
	quat_t rotate;
	vec3_t scale;
} iqmTransform_t;

// inter-quake-model
typedef struct {
	int		num_vertexes;
	int		num_triangles;
	int		num_frames;
	int		num_surfaces;
	int		num_joints;
	int		num_poses;
	struct srfIQModel_s	*surfaces;

	int		*triangles;

	// vertex arrays
	float		*positions;
	float		*texcoords;
	float		*normals;
	float		*tangents;
	byte		*colors;
	int		*influences; // [num_vertexes] indexes into influenceBlendVertexes

	// unique list of vertex blend indexes/weights for faster CPU vertex skinning
	byte		*influenceBlendIndexes; // [num_influences]
	union {
		float	*f;
		byte	*b;
	} influenceBlendWeights; // [num_influences]

	// depending upon the exporter, blend indices and weights might be int/float
	// as opposed to the recommended byte/byte, for example Noesis exports
	// int/float whereas the official IQM tool exports byte/byte
	int		blendWeightsType; // IQM_UBYTE or IQM_FLOAT

	char		*jointNames;
	int		*jointParents;
	float		*bindJoints; // [num_joints * 12]
	float		*invBindJoints; // [num_joints * 12]
	iqmTransform_t	*poses; // [num_frames * num_poses]
	float		*bounds;

	// pre-allocated skinning matrices (sized to num_influences)
	int		num_influences;
	float		*influenceVtxMat; // [num_influences * 12]
	float		*influenceNrmMat; // [num_influences * 9]

	// embedded animation data
	int		num_anims;
	char		*animNames;		// packed null-terminated strings
	int		*animFirstFrames;	// [num_anims]
	int		*animNumFrames;		// [num_anims]
	float		*animFramerates;	// [num_anims]
	int		*animFlags;		// [num_anims]

#ifdef USE_VULKAN
	// GPU skinning portable geometry resources (created at load time)
	struct ralBuffer_s *ral_vertex_buffer;
	struct ralBuffer_s *ral_index_buffer;
	int		vk_total_vertexes;  // total vertex count across all surfaces
	int		vk_total_indexes;   // total index count (num_triangles * 3)
	qboolean	vk_gpu_skinning;    // qtrue if GPU skinning VBOs are ready
	uint64_t	ral_vertex_bytes;
	uint64_t	ral_index_bytes;
	uint64_t	temporalContentDigest;
	uint32_t	temporalTopologyGeneration;
	uint32_t	temporalModelAllocationGeneration;
	uint32_t	temporalGeometryGeneration;
	qboolean	temporalStructuralValidated;
	qboolean	temporalH5Eligible;
	vkTemporalIqmGeometryOwner_t temporalGeometry;
#endif
} iqmData_t;

qboolean vk_temporal_iqm_geometry_ensure_after_idle(
	iqmData_t *data, qboolean idleProven );
qboolean vk_temporal_iqm_geometry_get_receipt(
	const iqmData_t *data, vkTemporalIqmGeometryReceipt_t *outReceipt );
qboolean vk_temporal_iqm_geometry_release_after_idle(
	iqmData_t *data, qboolean idleProven );
qboolean R_IqmTemporalModelView( const iqmData_t *data,
	temporalIqmModelView_t *outView );
image_t *R_IqmOrdinaryImageForShader( const shader_t *shader );

// inter-quake-model surface
typedef struct srfIQModel_s {
	surfaceType_t	surfaceType;
	char		name[MAX_QPATH];
	shader_t	*shader;
	iqmData_t	*data;
	int		first_vertex, num_vertexes;
	int		first_triangle, num_triangles;
	int		first_influence, num_influences;
} srfIQModel_t;
#ifdef USE_VULKAN
qboolean vk_temporal_iqm_draw_exact( iqmData_t *data,
	const srfIQModel_t *surface, image_t *ordinaryImage,
	const float currentBones[TEMPORAL_IQM_BONE_ROWS][4],
	const float rasterMvp[16] );
void vk_temporal_iqm_reject_current_draw( void );
#endif
#endif // FEAT_IQM


extern	void (*rb_surfaceTable[SF_NUM_SURFACE_TYPES])(void *);

/*
==============================================================================

BRUSH MODELS

==============================================================================
*/


//
// in memory representation
//

#define	SIDE_FRONT	0
#define	SIDE_BACK	1
#define	SIDE_ON		2

typedef struct msurface_s {
	int					viewCount;		// if == tr.viewCount, already added
	struct shader_s		*shader;
	int					fogIndex;
#ifdef USE_PMLIGHT
	int					vcVisible;		// if == tr.viewCount, is actually VISIBLE in this frame, i.e. passed facecull and has been added to the drawsurf list
	int					lightCount;		// if == tr.lightCount, already added to the litsurf list for the current light
#endif // USE_PMLIGHT
	surfaceType_t		*data;			// any of srf*_t
} msurface_t;


typedef struct mnode_s {
	// common with leaf and node
	int			contents;		// -1 for nodes, to differentiate from leafs
	int			visframe;		// node needs to be traversed if current
	vec3_t		mins, maxs;		// for bounding box culling
	struct mnode_s	*parent;

	// node specific
	cplane_t	*plane;
	struct mnode_s	*children[2];

	// leaf specific
	int			cluster;
	int			area;

	msurface_t	**firstmarksurface;
	int			nummarksurfaces;
} mnode_t;

typedef struct {
	vec3_t		bounds[2];		// for culling
	msurface_t	*firstSurface;
	int			numSurfaces;
} bmodel_t;

// r_unbakeStaticLights world-cluster grid partition (shared: the load-time builder in
// tr_map.c and the SSBO/upload in vk.c). The Forward+ dlights[] SSBO (FP_MAX_LIGHTS=256
// slots, defined in vk.c) is split: runtime dlights [0..FP_MAX_DLIGHTS), extracted BSP
// static lights [FP_STATIC_LIGHT_BASE..256). Static lights load ONCE into their reserved
// slots (never re-shift) so the world grid can store their absolute dlights[] slot.
#define FP_MAX_DLIGHTS        128                        // runtime dlights: dlights[0..127]
#define FP_STATIC_LIGHT_BASE  FP_MAX_DLIGHTS             // static lights: dlights[128..255]
#define FP_MAX_STATIC_LIGHTS  ( 256 - FP_STATIC_LIGHT_BASE )  // 128 (256 == FP_MAX_LIGHTS)
#define FP_MAX_PER_CLUSTER    32                         // per-cell static-light capacity (drops extras)
#define FP_CLUSTER_STRIDE     ( 1 + FP_MAX_PER_CLUSTER ) // uints per cell: [count, idx0..]
#define FP_CLUSTER_CELLSIZE   128.0f                     // world-units/cell (auto-coarsens to fit the cap)
#define FP_CLUSTER_MAX_CELLS  262144                     // 64^3 SSBO budget (~34 MB); larger maps coarsen

// A static (BSP-baked) point light extracted from a worldspawn `light` entity
// when r_unbakeStaticLights is on. Extracted once at map load into the world's
// hunk, then binned into the world-cluster grid (view-independent; static lights ride
// the fp cluster SSBO, NOT the per-frame screen-tile cull). Fields mirror the subset
// vk_forwardplus_capture_dlights / the fp light upload read from a dlight_t.
typedef struct {
	vec3_t	origin;
	float	radius;			// world-unit reach (light-value -> radius, see tr_map.c)
	vec3_t	color;			// sRGB 0-1 (the fp upload decodes to linear)
	vec3_t	origin2;		// == origin (point light, not a tube)
	int		linear;			// 0
} staticLight_t;

typedef struct {
	char		name[MAX_QPATH];		// ie: maps/tim_dm2.bsp
	char		baseName[MAX_QPATH];	// ie: tim_dm2

	int			dataSize;

	int			numShaders;
	dshader_t	*shaders;

	int			numBModels;		// inline submodel count; bmodels[0] = worldspawn
	bmodel_t	*bmodels;

	int			numplanes;
	cplane_t	*planes;

	int			numnodes;		// includes leafs
	int			numDecisionNodes;
	mnode_t		*nodes;

	int			numsurfaces;
	msurface_t	*surfaces;

	int			nummarksurfaces;
	msurface_t	**marksurfaces;

	int			numfogs;
	wiredFogLight_t fogLight;
	fog_t		*fogs;

	vec3_t		lightGridOrigin;
	vec3_t		lightGridSize;
	vec3_t		lightGridInverseSize;
	int			lightGridBounds[3];
	byte		*lightGridData;


	int			numClusters;
	int			clusterBytes;
	const byte	*vis;			// may be passed in by CM_LoadMap to save space

	byte		*novis;			// clusterBytes of 0xff

	char		*entityString;
	const char	*entityParsePoint;

	qboolean	lightStyles;		// true if this is a Q1 map with per-slot lightmaps

	// BSP static lights extracted for Forward+ when r_unbakeStaticLights is on.
	// Loaded once (hunk-backed, freed with the world); numStaticLights stays 0 when
	// the cvar is off, so the default path is byte-identical. staticLightDim is the
	// tuned lightmap-boost multiplier that bounds the additive double-count (1.0 when
	// off / no lights).
	int				numStaticLights;
	staticLight_t	*staticLights;
	float			staticLightDim;

	// World-space cluster grid binning the static lights (r_unbakeStaticLights), built
	// ONCE at map load so a fragment's static-light set depends only on its WORLD
	// position, not the camera (view-independent — no per-frame screen-tile cull). Each
	// cell holds a [count, idx0..] list of ABSOLUTE dlights[] slots (FP_STATIC_LIGHT_BASE+k);
	// the flat buffer (numClusterCells * FP_CLUSTER_STRIDE uints) is uploaded to the GPU
	// once. Hunk-backed, freed with the world. numClusterCells stays 0 when the cvar is off.
	int				clusterGridDims[3];
	vec3_t			clusterGridOrigin;
	float			clusterCellSize;
	int				numClusterCells;
	uint32_t		*clusterFlat;
} world_t;

//======================================================================

typedef enum {
	MOD_BAD,
	MOD_BRUSH,
	MOD_MESH,
	MOD_MDR,
#if FEAT_IQM
	MOD_IQM,
#endif // FEAT_IQM
} modtype_t;

typedef struct model_s {
	char		name[MAX_QPATH];
	modtype_t	type;
	int			index;		// model = tr.models[model->index]

	int			dataSize;	// just for listing purposes
	const world_t *brushOwner; // BSP submodels and props live in this world's Level arena
	bmodel_t	*bmodel;		// only if type == MOD_BRUSH
	md3Header_t	*md3[MD3_MAX_LODS];	// only if type == MOD_MESH
	void	*modelData;			// only if type == (MOD_MDR | MOD_IQM)

	int			 numLods;
} model_t;

#define	MAX_MOD_KNOWN	1024

void		R_ModelInit (void);
model_t		*R_GetModelByHandle( qhandle_t hModel );
int			R_LerpTag( orientation_t *tag, qhandle_t handle, int startFrame, int endFrame,
					 float frac, const char *tagName );
void		R_ModelBounds( qhandle_t handle, vec3_t mins, vec3_t maxs );
#if FEAT_IQM
int		R_GetIQMAnimations( qhandle_t handle, iqmAnimInfo_t *anims, int maxAnims );
#endif // FEAT_IQM
int		R_GetMDLAnimations( qhandle_t handle, mdlAnimRange_t *anims, int maxAnims );

void		R_Modellist_f (void);

//====================================================

#define	MAX_DRAWIMAGES			2048
#define	MAX_SKINS				1024


#define	MAX_DRAWSURFS			0x20000
#define	DRAWSURF_MASK			(MAX_DRAWSURFS-1)

/*

the drawsurf sort data is packed into a single 32 bit value so it can be
compared quickly during the qsorting process

the bits are allocated as follows:

0 - 1	: dlightmap index
//2		: used to be clipped flag REMOVED - 03.21.00 rad
2 - 6	: fog index
11 - 20	: entity index
21 - 31	: sorted shader index

	TTimo - 1.32
0-1   : dlightmap index
2-6   : fog index
7-16  : entity index
17-30 : sorted shader index
*/
#define	DLIGHT_BITS 1 // qboolean in opengl1 renderer
#define	DLIGHT_MASK ((1<<DLIGHT_BITS)-1)
#define	FOGNUM_BITS 5
#define	FOGNUM_MASK ((1<<FOGNUM_BITS)-1)

#define	QSORT_FOGNUM_SHIFT	DLIGHT_BITS
#define	QSORT_REFENTITYNUM_SHIFT (QSORT_FOGNUM_SHIFT + FOGNUM_BITS)
#define	QSORT_SHADERNUM_SHIFT	(QSORT_REFENTITYNUM_SHIFT+REFENTITYNUM_BITS)
#if (QSORT_SHADERNUM_SHIFT+SHADERNUM_BITS) > 32
	#error "Need to update sorting, too many bits."
#endif
#define QSORT_REFENTITYNUM_MASK (REFENTITYNUM_MASK << QSORT_REFENTITYNUM_SHIFT)

extern	int			gl_filter_min, gl_filter_max;

/*
** performanceCounters_t
*/
typedef struct {
	int		c_sphere_cull_patch_in, c_sphere_cull_patch_clip, c_sphere_cull_patch_out;
	int		c_box_cull_patch_in, c_box_cull_patch_clip, c_box_cull_patch_out;
	int		c_sphere_cull_md3_in, c_sphere_cull_md3_clip, c_sphere_cull_md3_out;
	int		c_box_cull_md3_in, c_box_cull_md3_clip, c_box_cull_md3_out;

	int		c_leafs;
	int		c_dlightSurfaces;
	int		c_dlightSurfacesCulled;
	int		c_particleEmitters;
	int		c_particleParticles;
	int		c_particleSpawnRequests;
	int		c_particleDroppedRequests;
	int		c_particleDroppedParticles;
#ifdef USE_PMLIGHT
	int		c_light_cull_out;
	int		c_light_cull_in;
	int		c_lit_leafs;
	int		c_lit_surfs;
	int		c_lit_culls;
	int		c_lit_masks;
#endif
} frontEndCounters_t;

#define	FOG_TABLE_SIZE		256
#define FUNCTABLE_SIZE		1024
#define FUNCTABLE_SIZE2		10
#define FUNCTABLE_MASK		(FUNCTABLE_SIZE-1)

// the renderer front end should never modify glstate_t
typedef struct {
	unsigned int		currenttextures[ MAX_TEXTURE_UNITS ];
	int			currenttmu;
	qboolean	finishCalled;
	int		texEnv[2];
	cullType_t	faceCulling;
	unsigned	glStateBits;
	unsigned	glClientStateBits[ MAX_TEXTURE_UNITS ];
	int			currentArray;
} glstate_t;

typedef struct glstatic_s {
	// unmodified width/height according to actual \r_mode*
	int windowWidth;
	int windowHeight;
	int captureWidth;
	int captureHeight;
	int initTime;
	qboolean deviceSupportsGamma;
} glstatic_t;

typedef struct {
	int		c_surfaces, c_shaders, c_vertexes, c_indexes, c_totalIndexes;
	/* TASK-89: exact projection-2D batch attribution.  c_2dLastClass is
	 * per-frame scratch (0 none, 1 white, 2 MSDF, 3 other) used to count
	 * only white<->MSDF alternations; the entire struct is cleared at frame end. */
	int		c_2dShaders, c_2dWhiteShaders, c_2dMsdfShaders, c_2dOtherShaders;
	int		c_2dWhiteMsdfTransitions, c_2dLastClass;
	float	c_overDraw;

	int		c_dlightVertexes;
	int		c_dlightIndexes;

	int		c_flareAdds;
	int		c_flareTests;
	int		c_flareRenders;
	int		c_particleComputes;
	int		c_particleDraws;
	int		c_particleChildEvents;
	int		c_particleChildParticles;
	int		c_particleChildDroppedEvents;
	int		c_particleChildDroppedParticles;
	int		c_atmosphereParticles;
	int		c_atmosphereComputes;
	int		c_atmosphereDraws;
	int		c_atmosphereFroxels;
	int		c_atmosphereDispatches;
	int		c_atmosphereClouds;
	int		c_atmosphereHeightgrid;
	int		c_atmosphereDepth;
	int		c_atmosphereTemporalReuse;
	int		c_atmosphereTemporalReject;
	int		c_skyPendingWork;
	int		c_skyInFlightWork;
	int		c_skyAdmittedWork;
	int		c_skyCompletedWork;
	int		c_skyCancelledWork;

	int		msec;			// total msec for backend run
#ifdef USE_PMLIGHT
	int		c_lit_batches;
	int		c_lit_vertices;
	int		c_lit_indices;
	int		c_lit_indices_latecull_in;
	int		c_lit_indices_latecull_out;
	int		c_lit_vertices_lateculltest;
#endif
} backEndCounters_t;

typedef struct videoFrameCommand_s {
	int					commandId;
	int					width;
	int					height;
	byte				*captureBuffer;
	byte				*encodeBuffer;
	qboolean			motionJpeg;
} videoFrameCommand_t;

// SCREENSHOT_* type/destination mask now lives in
// src/engine/render/frontend/tr_screenshot.h (included via the top of this header).

// all state modified by the back end is separated
// from the front end state
// One deferred overlay quad (a HUD widget fill flagged `composite overlay`).
// Display/sRGB-space geometry + color + shader, replayed by the gamma present
// pass after the scene has been gamma-encoded onto the swapchain image.
#define MAX_OVERLAY_QUADS  256
typedef struct {
	float		positions[4][2];
	float		s1, t1, s2, t2;
	color4ub_t	color;
	shader_t	*shader;
} overlayQuad_t;

typedef struct {
	trRefdef_t	refdef;
	viewParms_t	viewParms;
	orientationr_t	or;
	backEndCounters_t	pc;
	qboolean	isHyperspace;
	const trRefEntity_t *currentEntity;
	qboolean	skyRenderedThisView;	// flag for drawing sun

	qboolean	projection2D;	// if qtrue, drawstretchpic doesn't need to change modes
	color4ub_t	color2D;
	qboolean	doneSurfaces;   // done any 3d surfaces already
	trRefEntity_t	entity2D;	// currentEntity will point at this when doing 2D rendering

	int		screenshotMask;		// tga | jpg | bmp | png
	char	screenshotTGA[ MAX_OSPATH ];
	char	screenshotJPG[ MAX_OSPATH ];
	char	screenshotBMP[ MAX_OSPATH ];
	char	screenshotPNG[ MAX_OSPATH ];
	qboolean screenShotTGAsilent;
	qboolean screenShotJPGsilent;
	qboolean screenShotBMPsilent;
	qboolean screenShotPNGsilent;
	videoFrameCommand_t	vcmd;	// avi capture

	qboolean throttle;
	qboolean drawConsole;
	qboolean doneShadows;

	qboolean screenMapDone;
	qboolean doneBloom;
	qboolean doneUIPass;	// Block 8 (Delta 2): single source of truth for "the 3D→2D transition orchestrator already ran this frame" — set when render_pass.ui (gameplay: after bloom/tonemap/SMAA) or render_pass.ui_clear (pure-2D) was opened on img 265. Subsequent transition-site calls in the same frame are no-ops. Resets per frame next to doneBloom. (Replaces the old doneTonemap once-guard.)
	qboolean sceneRenderedThisFrame;	// HUD-translucency fix (2026-06-30): set by the FRONT END (R_AddDrawSurfCmd) the moment a real world scene is queued (rdflags & RDF_NOWORLDMODEL excluded — UI 3D model previews don't count). RB_TransitionToUI reads it to decide LOAD-the-world (gameplay → HUD blends over the tonemapped scene) vs CLEAR-to-black (pure-2D menu/loading). Replaces the unreliable back-end command-stream pre-scan (rb_frameHas3D), which couldn't see RDF_NOWORLDMODEL and mis-classified gameplay frames as pure-2D → UI pass CLEARed img265 to black → translucent panels/console read as grey-over-black instead of see-through. Reset per frame in RE_BeginFrame.

	// loading throttle: last time a buffer swap actually presented while
	// tr.mapLoading was set. Used with r_loadingFpsCap.
	int		lastLoadingSwapMsec;

	// Overlay (post-gamma) 2D quads. RB_StretchPicOverlay records HUD widgets
	// flagged `composite overlay` here instead of routing them through the
	// linear-HDR UI pass; the gamma present pass replays them onto the
	// swapchain image in display/sRGB space (light-independent legibility).
	// Reset per frame in RE_BeginFrame alongside the done* flags.
	overlayQuad_t	overlayQuads[ MAX_OVERLAY_QUADS ];
	int		numOverlayQuads;

} backEndState_t;

typedef struct drawSurfsCommand_s drawSurfsCommand_t;

/*
** trGlobals_t
**
** Most renderer globals are defined here.
** backend functions should never modify any of these fields,
** but may read fields that aren't dynamically modified
** by the frontend.
*/
typedef struct {
	qboolean				registered;		// cleared at shutdown, set at beginRegistration
	qboolean				inited;			// cleared at shutdown, set at InitOpenGL

	int						visCount;		// incremented every time a new vis cluster is entered
	int						frameCount;		// incremented every frame
	int						sceneCount;		// incremented every scene
	int						viewCount;		// incremented every view (twice a scene if portaled)
											// and every R_MarkFragments call
#ifdef USE_PMLIGHT
	int						lightCount;		// incremented for each dlight in the view
#endif

	int						frameSceneNum;	// zeroed at RE_BeginFrame

	qboolean				worldMapLoaded;
	world_t					*world;

	const byte				*externalVisData;	// from RE_SetWorldVisData, shared with CM_Load

	image_t					*defaultImage;
	image_t					*scratchImage[ MAX_VIDEO_HANDLES + MAX_RENDER_APP_WORLDS ];
	image_t					*fogImage;
	image_t					*dlightImage;	// inverse-quare highlight for projective adding
	image_t					*flareImage;
	image_t					*blackImage;
	image_t					*whiteImage;			// full of 0xff
	image_t					*identityLightImage;	// full white 8x8 (linear pipeline)

	shader_t				*defaultShader;
	shader_t				*whiteShader;
	shader_t				*cinematicShader;
	shader_t				*shadowShader;

	shader_t				*flareShader;
	shader_t				*sunShader;

	int						numLightmaps;
	image_t					**lightmaps;
	image_t					**lightmapsStyle[3];	// Q1 style-slot 1/2/3 lightmap images
	int						numLightmapsStyle;		// count (== numLightmaps for Q1 maps)

	// Load-time sun-visibility mask, allocated in parallel
	// with lightmaps[] (count == numLightmaps, identical page dims). Page i .r
	// holds the per-texel sun mask; RGBA8 (no R8 path) so .gba are unused.
	image_t					**sunMaskAtlas;

	image_t					**propLightmaps;		/* uploaded prop BSP lightmap pages (Z_Malloc, reset per level) */
	int						numPropLightmaps;		/* count of valid entries in propLightmaps[] */
	int						maxPropLightmaps;		/* allocated capacity of propLightmaps[] */

	float					lightstyleValues[64];	// per-style animation intensity [0,1]
	char					lightstylePatterns[64][64]; // per-style pattern string (max LIGHTSTYLE_PATTERN_MAX)

	qboolean				mergeLightmaps;
	float					lightmapOffset[2];	// current shader lightmap offset
	float					lightmapScale[2];	// for lightmap atlases
	int						lightmapMod;		// for lightmap atlases

	trRefEntity_t			*currentEntity;
	trRefEntity_t			worldEntity;		// point currentEntity at this when rendering world
	int						currentEntityNum;
	int						shiftedEntityNum;	// currentEntityNum << QSORT_REFENTITYNUM_SHIFT
	model_t					*currentModel;

	viewParms_t				viewParms;

	// tr.identityLight, tr.identityLightByte, and
	// tr.overbrightBits removed — linear-pipeline migration. Sites
	// that referenced them now use literal 1.0f / 255 / 0. r_brightness
	// drives the pre-tonemap exposure_bias spec constant (vk.c).
	// The former per-map worldLinearize*
	// opt-in (Daemon `_q3map2_cmdline` convention) is retired — the
	// engine is now self-consistently linear end-to-end, so colour
	// texels are sRGB-decoded unconditionally in the world fragment
	// shaders and the lightmap-texel call sites of R_ColorShiftLightingBytes
	// store the byte verbatim (the ×2 q3map2-overbright doubling moved to
	// the shader's LIGHTMAP_BOOST). Vertex-light / light-grid call sites
	// still use the byte-space << 1 — a separate model-lighting boost
	// migration retires that.

	orientationr_t			or;					// for current entity

	trRefdef_t				refdef;

	int						viewCluster;
#ifdef USE_PMLIGHT
	dlight_t				*light;				// current light during R_RecursiveLightNode
#endif
	vec3_t					sunLight;			// from the sky shader for this level
	vec3_t					sunDirection;
	qboolean				sunHasSource;		// true only if a shader's sun/q3map_sun keyword moved sunDirection off the engine default; gates sun-rays + the CSM sun-mask off on sunless maps

	frontEndCounters_t		pc;
	int						frontEndMsec;		// not in pc due to clearing issue

	//
	// put large tables at the end, so most elements will be
	// within the +/32K indexed range on risc processors
	//
	model_t					*models[MAX_MOD_KNOWN];
	int						numModels;

	int						numImages;
	image_t					*images[MAX_DRAWIMAGES];

	// shader indexes from other modules will be looked up in tr.shaders[]
	// shader indexes from drawsurfs will be looked up in sortedShaders[]
	// lower indexed sortedShaders must be rendered first (opaque surfaces before translucent)
	int						numShaders;
	shader_t				*shaders[MAX_SHADERS];
	shader_t				*sortedShaders[MAX_SHADERS];

	int						numSkins;
	skin_t					*skins[MAX_SKINS];

	float					sinTable[FUNCTABLE_SIZE];
	float					squareTable[FUNCTABLE_SIZE];
	float					triangleTable[FUNCTABLE_SIZE];
	float					sawToothTable[FUNCTABLE_SIZE];
	float					inverseSawToothTable[FUNCTABLE_SIZE];
	float					fogTable[FOG_TABLE_SIZE];

	qboolean				mapLoading;

	int						needScreenMap;
#ifdef USE_VULKAN
	drawSurfsCommand_t		*drawSurfCmd;
	int						numDrawSurfCmds;
	int						lastRenderCommand;
	int						numFogs; // read before parsing shaders
#endif

	qboolean				vertexLightingAllowed;

	float					msdfOutlineWidth;		// current MSDF outline width (SDF units)
	float					msdfOutlineColor[4];	// current MSDF outline color (RGBA)
	float					msdfGlowWidth;			// current MSDF glow width (SDF units)
	float					msdfGlowColor[4];		// current MSDF glow color (RGBA)
	float					msdfShadowOffset[2];	// shadow pixel offset (0,0 = disabled)
	float					msdfShadowColor[4];		// shadow color (a=0 = disabled)

	int						globalFog;
	fogType_t				globalFogType;
	vec3_t					globalFogColor;
	float					globalFogDepthForOpaque;
	float					globalFogDensity;
	qboolean				fogEnabled;
	fogType_t				fogTypeCurrent;

#if FEAT_HALO
	int						haloShader;
#endif
} trGlobals_t;


extern backEndState_t	backEnd;
extern trGlobals_t	tr;

extern int	gl_clamp_mode;

extern glstate_t	glState;		// outside of TR since it shouldn't be cleared during ref re-init

extern glstatic_t gls;

extern void myGlMultMatrix(const float *a, const float *b, float *out);

#ifdef USE_VULKAN

#endif

//
// cvars
//
extern cvar_t	*r_flareSize;
extern cvar_t	*r_flareFade;
extern cvar_t	*r_flareCoeff;			// coefficient for the flare intensity falloff function.
extern cvar_t	*r_flareTarget;			// exposure-invariant flare brightness target (post-tonemap operating point).

extern cvar_t	*r_pinShaderTime;		// c2-shadertime-pin — dev-only; pin shader animation time for deterministic C2 captures.

extern cvar_t	*r_znear;				// near Z clip plane
extern cvar_t	*r_zproj;				// z distance of projection plane
extern cvar_t	*r_stereoSeparation;			// separation of cameras for stereo rendering

extern cvar_t	*r_lodbias;				// push/pull LOD transitions
extern cvar_t	*r_lodscale;

extern cvar_t	*r_teleporterFlash;		// teleport hyperspace visual

extern cvar_t	*r_fastsky;				// controls whether sky should be cleared or drawn
extern cvar_t	*r_neatsky;				// nomip and nopicmip for skyboxes
extern cvar_t	*r_drawSky;				// sky pass on/off, uniform Q1+Q3 (default 1)
extern cvar_t	*r_drawSun;				// controls drawing of sun quad
extern cvar_t	*r_dynamiclight;		// dynamic lights enabled/disabled
extern cvar_t	*r_mergeLightmaps;
extern cvar_t	*r_lightmapAtlas;	// alias for r_mergeLightmaps
extern cvar_t	*r_loadingFpsCap;	// swap throttle during map loads
#ifdef USE_PMLIGHT
//extern cvar_t	*r_dlightSpecPower;		// 1 - 32
//extern cvar_t	*r_dlightSpecColor;		// -1.0 - 1.0
extern cvar_t	*r_dlightScale;			// 0.1 - 1.0
extern cvar_t	*r_dlightIntensity;		// 0.1 - 1.0
#endif
extern cvar_t	*r_dlightSaturation;	// 0.0 - 1.0
#ifdef USE_VULKAN
extern cvar_t	*r_device;
#ifdef USE_VBO
extern cvar_t	*r_vbo;
#endif
extern cvar_t	*r_fbo;
extern cvar_t	*r_hdr;
// legacy-mainpath-retire STEP 4: r_bindlessMainPath cvar retired (the legacy
// rotating-set main path it gated is gone). Bindless is now the SOLE main path.
extern cvar_t	*r_hdrDisplay;        // HDR10 swapchain colorspace
extern cvar_t	*r_hdrPeakLuminance;  // HDR10 display peak (nits)
extern cvar_t	*r_hdrMinLuminance;   // HDR10 display min (nits)
// Histogram auto-exposure. r_hdrAutoExposure gates the (future) compute path;
// the rest are per-frame tuning carried in the scene-exposure UBO. The tuning
// cvars are deliberately NOT in CVG_RENDERER — they feed a per-frame buffer, so
// a runtime tweak must not trigger a post-process pipeline rebake.
extern cvar_t	*r_hdrAutoExposure;   // master toggle for histogram auto-exposure
#ifndef NDEBUG
extern cvar_t	*r_hdrHistogramDebug; // developer: read histogram back + log a bin summary (debug build only)
extern cvar_t	*r_brdfLutDebug;      // developer: read the BRDF integration LUT back + log a few texels (debug build only)
extern cvar_t	*r_probeSourceDebug;  // developer: read the IBL analytic-sky source cube back + log a few texels (debug build only)
extern cvar_t	*r_probeRadianceDebug; // developer: read the IBL convolved radiance/irradiance cubes back + log a few texels (debug build only)
#endif
extern cvar_t	*r_hdrExposureKey;    // middle-grey target the average maps to
extern cvar_t	*r_hdrExposurePctLow; // low histogram percentile clipped before averaging
extern cvar_t	*r_hdrExposurePctHigh;// high histogram percentile clipped before averaging
extern cvar_t	*r_hdrAdaptionRateUp; // exposure multiplier rises; output brightens
extern cvar_t	*r_hdrAdaptionRateDown;// exposure multiplier falls; output darkens
extern cvar_t	*r_hdrExposureMin;    // clamp floor for the computed exposure
extern cvar_t	*r_hdrExposureMax;    // clamp ceiling for the computed exposure
#if FEAT_PBR
extern cvar_t	*r_pbr;
#endif
extern cvar_t	*r_forwardPlus;       // tiled (Forward+) dynamic lighting; 0 = PMLIGHT per-light-pass (default)
extern cvar_t	*r_unbakeStaticLights; // extract BSP static lights into Forward+ + dim baked lightmap; 0 = off (default, byte-identical)
#if FEAT_SHADOW_MAPPING
extern cvar_t	*r_dlightShadows;     // omni shadows for runtime point dlights; 1 = on (default), 0 = off
extern cvar_t *r_shadowModels, *r_dlightShadowTestHeight, *r_csm;
extern cvar_t	*r_dlightShadowK;     // number of shadow-casting dlights (top-K brightest); 1 = single brightest (default)
extern cvar_t	*r_dlightShadowTest; // test-only (CVAR_CHEAT): inject a synthetic dlight to verify omni shadows headless
extern cvar_t	*r_dlightShadowTestN; // test-only (CVAR_CHEAT): how many synthetic dlights (1..4) to inject in a ring
extern cvar_t	*r_dlightShadowCount; // diagnostic (CVAR_CHEAT): log per-frame count + peak of shadow-eligible dlights
extern cvar_t *r_shadowCasterCull;
extern cvar_t	*r_dlightShadowProfile; // diagnostic (CVAR_CHEAT): wall-clock the omni-shadow bake (us/frame + pass count)
extern cvar_t	*r_dbgTemporalRepeatResolve;
extern cvar_t	*r_dbgTemporalRepeatStore;
extern cvar_t	*r_dbgTemporalFold;
extern cvar_t	*r_dbgTemporalQuality;
extern cvar_t	*r_dbgTemporalBootstrap;
extern cvar_t	*r_dbgTemporalEffectMask;
extern cvar_t	*r_dbgExactHold;            // exact temporal pass: 1 (default) held open across consecutive exact draws, 0 the older close-and-reopen per draw, 2 leak control for tests
extern cvar_t	*r_dbgWorldPhase;           // measurement: split eligible world batches into two phases (1 even/odd items, 2 all in phase 2, 3 all in phase 1)
extern cvar_t	*r_dbgWorldCoverage;        // measurement: per-view world coverage counters (listed / invoked / queued / issued BSP surfaces), logged every 600 views
extern cvar_t	*r_dbgWorldDropIdx;         // measurement: with r_dbgWorldPhase 5, drop exactly one opaque world item per frame (the first with N/2 < indexes <= N)
extern cvar_t	*r_dbgWorldReplay;          // measurement: how phase 2 is produced (1 = CPU rebuild of the world surfaces)
extern cvar_t	*r_dbgExtraSplit;           // measurement: redundant pass split at the opaque->transparent crossing
extern cvar_t	*r_worldIndirect;           // 1 = world batches draw through indexed-indirect commands
extern cvar_t	*r_hizVerify;               // 1/2 = Hi-Z occlusion verification (log only)
extern cvar_t	*r_shadowTranslucent;         // 1 = translucent mesh casters cast a dithered shadow
extern cvar_t	*r_shadowTranslucentOpacity;  // base coverage fraction of a translucent caster
extern cvar_t	*r_shadowAtestTest;  // test-only (CVAR_CHEAT): inject a synthetic alpha-tested CSM caster (1 = holed, 2 = forced solid)
#endif
extern cvar_t	*r_bloom;
extern cvar_t	*r_bloomPasses;
extern cvar_t	*r_vrs;
#ifdef __APPLE__
extern cvar_t	*r_vkApplePinkBarrier;
#endif
extern cvar_t	*r_bloomThreshold;
extern cvar_t	*r_bloomIntensity;
extern cvar_t	*r_opticalSpread;
extern cvar_t	*r_bloomThresholdMode;
extern cvar_t	*r_ext_supersample;
//extern cvar_t	*r_ext_alpha_to_coverage;
extern cvar_t	*r_renderWidth;
extern cvar_t	*r_renderHeight;
extern cvar_t	*r_renderScale;
extern cvar_t	*r_depthFade;
extern cvar_t	*r_depthFadeScale;
#if FEAT_PARALLAX_MAPPING
extern cvar_t	*r_parallaxMapping;
#endif
#if FEAT_AO
extern cvar_t	*r_ao;
extern cvar_t	*r_aoRadius;
extern cvar_t	*r_atmosphereAerialHaze;
extern cvar_t	*r_skyPhysicalBlend;
extern cvar_t	*r_vkSplitPresent;
extern cvar_t	*r_aoQuality;
extern cvar_t	*r_aoIntensity;
extern cvar_t	*r_showAO;
extern cvar_t	*r_sscsRadius;
extern cvar_t	*r_sscsStrength;
#endif
// async-compute: not FEAT_AO-gated — the depthFade snapshot's concurrent
// graphics/compute sharing reads it even when AO is compiled out (the image is
// shared for bloom/depth-fade too), and it is a general engine flag.
extern cvar_t	*r_asyncCompute;   // run eligible compute (AO) on the dedicated compute queue
extern cvar_t	*r_asyncTextureUpload;   // pipeline texture uploads on the dedicated transfer queue
#if FEAT_TONEMAP
extern cvar_t	*r_tonemap;
extern cvar_t	*r_tonemapExposure;
extern cvar_t	*r_lottes_contrast;
extern cvar_t	*r_lottes_shoulder;
extern cvar_t	*r_lottes_mid_in;
extern cvar_t	*r_lottes_mid_out;
extern cvar_t	*r_lottes_hdr_max;
#endif
#if FEAT_COLOR_GRADING
extern cvar_t	*r_colorGrading;
extern cvar_t	*r_grade_tint_r;
extern cvar_t	*r_grade_tint_g;
extern cvar_t	*r_grade_tint_b;
extern cvar_t	*r_grade_saturation;
extern cvar_t	*r_grade_contrast;
#endif
#if FEAT_SUNRAYS
extern cvar_t	*r_drawSunRays;
extern cvar_t	*r_sunRayIntensity;
extern cvar_t	*r_sunRayDecay;
#endif
extern cvar_t	*r_aa;
extern cvar_t	*r_lerpLightstyles;		// 0=10Hz stepped, 1=smooth lerp between pattern chars
#endif

extern cvar_t	*r_dlightBacks;			// dlight non-facing surfaces for continuity

extern	cvar_t	*r_norefresh;			// bypasses the ref rendering
extern	cvar_t	*r_drawEntities;		// disable/enable entity rendering
extern	cvar_t	*r_drawWorld;			// disable/enable world rendering
extern	cvar_t	*r_speeds;				// various levels of information display
extern	cvar_t	*r_gpuSpeeds;			// per-pass GPU timestamp report
extern	cvar_t	*r_profileMarkers;		// semantic RAL dynamic-rendering GPU labels
extern	cvar_t	*r_temporalInputTest;		// default-off projection-jitter diagnostic consumer
extern	cvar_t	*r_vkDebugTiming;		// 200-frame Vulkan host-side timing averages
extern	cvar_t	*r_frameSpikeUs;		// per-frame host-side stage-timing spike report
extern  cvar_t	*r_detailTextures;		// enables/disables detail texturing stages
extern	cvar_t	*r_novis;				// disable/enable usage of PVS
extern	cvar_t	*r_nocull;
extern	cvar_t	*r_gpuBatchDecomp;		// ON = host frame-current cull re-derivation drives the VBO-eligible world draw (CPU per-surface walk retired); 0 = CPU recursion (default)
extern	cvar_t	*r_facePlaneCull;		// enables culling of planar surfaces with back side test
extern	cvar_t	*r_nocurves;
extern	cvar_t	*r_showCluster;

extern cvar_t	*r_gamma;

extern	cvar_t	*r_nobind;						// turns off binding to appropriate textures
extern	cvar_t	*r_singleShader;				// make most world faces use default shader
extern	cvar_t	*r_roundImagesDown;
extern	cvar_t	*r_colorMipLevels;				// development aid to see texture mip usage
extern	cvar_t	*r_picmip;						// controls picmip values
extern	cvar_t	*r_nomip;						// apply picmip only on worldspawn textures
extern	cvar_t	*r_finish;
extern	cvar_t	*r_textureMode;
extern	cvar_t	*r_offsetFactor;
extern	cvar_t	*r_offsetUnits;

extern	cvar_t	*r_fullbright;					// avoid lightmap pass
extern	cvar_t	*r_lightmap;					// render lightmaps only
extern	cvar_t	*r_vertexLight;					// vertex lighting mode for better performance

extern	cvar_t	*r_showTris;					// enables wireframe rendering of the world
extern	cvar_t	*r_showIrradianceProbes;
extern	cvar_t	*r_showEmissiveLights;
extern	cvar_t	*r_showSky;						// forces sky in front of all surfaces
extern	cvar_t	*r_showNormals;					// draws wireframe normals
extern	cvar_t	*r_clear;						// force screen clear every frame

extern	cvar_t	*r_shadows;						// shadow level: 0=off, 1=CSM-cast.

qboolean R_ShadowDlightActive( void );  // dlight-omni wanted (level >= cast && r_dlightShadows)

extern	cvar_t	*r_flares;						// light flares
extern	cvar_t	*r_lens;						// depth-sampled lens occlusion oracle (replaces the dot-probe)
extern	cvar_t	*r_halos;						// direction-independent halo glows, independent of r_flares

extern	cvar_t	*r_useGlFog;
extern	cvar_t	*r_defaultFogParmsType;
extern	cvar_t	*r_globalLinearFogDrawSky;

extern	cvar_t	*r_intensity;

extern	cvar_t	*r_lockpvs;
extern	cvar_t	*r_noportals;
extern	cvar_t	*r_portalOnly;

extern	cvar_t	*r_subdivisions;
extern	cvar_t	*r_lodCurveError;
extern	cvar_t	*r_skipBackEnd;

extern	cvar_t	*r_saturation;
extern	cvar_t	*r_dither;
extern	cvar_t	*r_chromaticAberration;
extern	cvar_t	*r_presentBits;
#if FEAT_DEPTH_CLAMP
extern	cvar_t	*r_depthClamp;
// qtrue when the device enabled the native rasterizer depth-clamp feature (RAL caps).
// qfalse → no native clamp → R_SetupProjectionZ runs the near-plane
// projection-tweak fallback. Defined in vk.c; lets the frontend pick the path without
// reaching into the vk backend struct.
qboolean vk_depth_clamp_supported( void );
#endif

extern	cvar_t	*r_ignoreGLErrors;

extern	cvar_t	*r_brightness;
extern	cvar_t	*r_mapSaturation;
extern	cvar_t	*r_lightmapSaturation;
extern	cvar_t	*r_lightmapBoost;

extern	cvar_t	*r_debugSurface;
extern	cvar_t	*r_simpleMipMaps;

extern	cvar_t	*r_showImages;
extern	cvar_t	*r_defaultImage;
extern	cvar_t	*r_debugSort;

extern	cvar_t	*r_printShaders;

extern cvar_t	*r_marksOnTriangleMeshes;

extern cvar_t	*r_gpuDecals;
extern cvar_t	*r_atmosphericGPU;
extern cvar_t	*r_particles;

//====================================================================

void R_SwapBuffers( int );

void R_RenderView( const viewParms_t *parms );
uint64_t R_TemporalProjectionPrepare( viewParms_t *view );

// Anti-aliasing decisions (r_aa and the r_temporalInputTest diagnostic) resolved
// by render_antialiasing.h.  Every SMAA and temporal enable check in the renderer
// reads these instead of the cvars.
void R_AntialiasingPlan( renderAntialiasingPlan_t *outPlan );
int  R_AntialiasingSmaaQuality( void );
int  R_AntialiasingTemporalRequested( void );
void R_TemporalProjectionFinish( int worldIndex, uint64_t frameId, qboolean queued );
void R_TemporalBackendRecorded( int worldIndex, uint64_t frameId );
void R_TemporalBackendRequestDelivered(
	const temporalBatchRequest_t *request );
qboolean R_TemporalBackendEntityReceiptsBegin( void );
void R_TemporalBackendEntityReceipts( uint32_t drawSurfs,
	uint32_t visibleTemporal, uint32_t accepted, uint32_t previous, uint32_t rejected,
	const temporalEntityPoseReceipt_t *sample );
qboolean R_TemporalBackendSubmitted(
	const temporalBackendSubmitAuthority_t *authority, qboolean submitted,
	const temporalHistoryPendingWriteReceipt_t *authorizedWrite,
	qboolean *outHistoryCommitted,
	temporalHistoryCommittedReceipt_t *outCommitted );
void R_TemporalMarkCameraCut( int worldIndex );
void R_TemporalCancelQueuedFrames( void );
void R_TemporalProjectionDump( void );
void R_TemporalWorldLoaded( int worldIndex );
void R_TemporalHistoryShutdown( void );
void vk_temporal_history_store_shutdown( void );

void R_AddMD3Surfaces( trRefEntity_t *e );
void R_AddNullModelSurfaces( trRefEntity_t *e );
void R_AddBeamSurfaces( trRefEntity_t *e );

void R_AddPolygonSurfaces( void );

void R_DecomposeSort( unsigned sort, int *entityNum, shader_t **shader,
					 int *fogNum, int *dlightMap );

void R_AddDrawSurf( surfaceType_t *surface, shader_t *shader, int fogIndex, int dlightMap );
#ifdef USE_PMLIGHT
void R_DecomposeLitSort( unsigned sort, int *entityNum, shader_t **shader, int *fogNum );
void R_AddLitSurf( surfaceType_t *surface, shader_t *shader, int fogIndex );
qboolean R_LitSurfIsPlain( const shader_t *shader, const dlight_t *dl, int fogIndex );
void R_AddStaticLitWorldSurf( surfaceType_t *surface, shader_t *shader, int fogIndex );
#endif

#define	CULL_IN		0		// completely unclipped
#define	CULL_CLIP	1		// clipped by one or more planes
#define	CULL_OUT	2		// completely outside the clipping planes

void R_LocalPointToWorld( const vec3_t local, vec3_t world );
int R_CullLocalBox( const vec3_t bounds[2] );
int R_CullPointAndRadius( const vec3_t origin, float radius );
int R_CullLocalPointAndRadius( const vec3_t origin, float radius );
int R_CullDlight( const dlight_t *dl );

void R_SetupProjection( viewParms_t *dest, float zProj, qboolean computeFrustum );
void R_RotateForEntity( const trRefEntity_t *ent, const viewParms_t *viewParms, orientationr_t *or );

/*
** GL wrapper/helper functions
*/
const float *GL_Ortho( const float left, const float right, const float bottom, const float top, const float znear, const float zfar );
void	GL_Bind( image_t *image );
void	GL_SelectTexture( int unit );
void	GL_TextureMode( const char *string );
void	GL_CheckErrors( void );
void	GL_State( unsigned stateVector );
void	GL_ClientState( int unit, unsigned stateVector );
#ifndef USE_VULKAN
void	GL_TexEnv( int env );
void	GL_Cull( cullType_t cullType );
#endif

#define GLS_SRCBLEND_ZERO						0x00000001
#define GLS_SRCBLEND_ONE						0x00000002
#define GLS_SRCBLEND_DST_COLOR					0x00000003
#define GLS_SRCBLEND_ONE_MINUS_DST_COLOR		0x00000004
#define GLS_SRCBLEND_SRC_ALPHA					0x00000005
#define GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA		0x00000006
#define GLS_SRCBLEND_DST_ALPHA					0x00000007
#define GLS_SRCBLEND_ONE_MINUS_DST_ALPHA		0x00000008
#define GLS_SRCBLEND_ALPHA_SATURATE				0x00000009
#define GLS_SRCBLEND_BITS						0x0000000f

#define GLS_DSTBLEND_ZERO						0x00000010
#define GLS_DSTBLEND_ONE						0x00000020
#define GLS_DSTBLEND_SRC_COLOR					0x00000030
#define GLS_DSTBLEND_ONE_MINUS_SRC_COLOR		0x00000040
#define GLS_DSTBLEND_SRC_ALPHA					0x00000050
#define GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA		0x00000060
#define GLS_DSTBLEND_DST_ALPHA					0x00000070
#define GLS_DSTBLEND_ONE_MINUS_DST_ALPHA		0x00000080
#define GLS_DSTBLEND_BITS						0x000000f0

#define GLS_BLEND_BITS							(GLS_SRCBLEND_BITS | GLS_DSTBLEND_BITS)

#define GLS_DEPTHMASK_TRUE						0x00000100

#define GLS_POLYMODE_LINE						0x00000200

#define GLS_DEPTHTEST_DISABLE					0x00000400
#define GLS_DEPTHFUNC_EQUAL						0x00000800

#define GLS_ATEST_GT_0							0x00001000
#define GLS_ATEST_LT_80							0x00002000
#define GLS_ATEST_GE_80							0x00003000
#define GLS_ATEST_BITS							0x00003000

#define GLS_DEFAULT								GLS_DEPTHMASK_TRUE

// vertex array states

#define CLS_NONE								0x00000000
#define CLS_COLOR_ARRAY							0x00000001
#define CLS_TEXCOORD_ARRAY						0x00000002
#define CLS_NORMAL_ARRAY						0x00000004

void		RE_StretchRaw( int x, int y, int w, int h, int cols, int rows, byte *data, int client, qboolean dirty );
void		RE_UploadCinematic( int w, int h, int cols, int rows, byte *data, int client, qboolean dirty );

void		RE_BeginFrame( stereoFrame_t stereoFrame );
void		RE_BeginRegistration( glconfig_t *glconfig );
void		RE_LoadWorldMap( const mapFile_t *bsp, int worldIndex );
qboolean wired_vk_upload_light_page( int page, const byte *rgb );
void		R_SetWorldSlot( int worldIndex );
qboolean   R_WorldSlotResident( int worldIndex );
qboolean   R_UnloadWorldSlot( int worldIndex );
int        R_ResidentWorldCount( void );
void       *R_WorldLevelAlloc( size_t size );
size_t     R_WorldLevelUsed( void );
void		RE_SetWorldVisData( const byte *vis );
qhandle_t	RE_RegisterModel( const char *name );
qhandle_t	RE_RegisterSkin( const char *name );

qboolean	RE_GetEntityToken( char *buffer, int size );

model_t		*R_AllocModel( void );

void		R_Init( void );

// Flag the renderer DLL's `re` (refexport_t) so cl_main's post-BeginRegistration
// poll sees a recoverable init failure and advances `cl_renderer` to the next
// entry in the renderer fallback list. Callable from any TU during init; the
// implementation lives in tr_init.c next to the static `re` declaration.
void		R_DeclineInit( void );

void		R_SetColorMappings( void );
void		R_GammaCorrect( byte *buffer, int bufSize );
void		R_ColorShiftLightingBytes( const byte in[4], byte out[4], qboolean hasAlpha, qboolean linearLightmap );

// precise piecewise sRGB EOTF/OETF for host-side colour decodes.
float		R_SRGBToLinear( float c );
float		R_LinearToSRGB( float c );

void	R_ImageList_f( void );
void	R_TestDDS_f( void );	// `testdds <path>` — load + classify a .dds, print texType / layers / format
void	R_TexEvictForce_f( void );	// Phase 7.15.4-b test harness: `r_texEvictForce <N>` — manual evict N oldest unpinned
void	R_TexReregisterAll_f( void );	// Phase 7.15.4-b test harness: `r_texReregisterAll` — restore evicted images (round-trip)
void	R_TexResidencyBudgetTest_f( void ); // mark evicted pages + invoke one production page/byte-budgeted request drain
void	R_TexResidencyMipTest_f( void ); // default-inert parent hold + decoded child upload/promote gate
void	R_TexResidencyMaterialTest_f( void ); // default-inert base+ORM atomic promotion gate
void	R_TexEvictPressureTest_f( void );	// Phase 7.15.4-c test harness: `r_texEvictPressureTest <N>` — synthetic CRITICAL → automatic drain
void	R_SkinList_f( void );
void	Cmd_BSPDump_f( void );

void	R_InitFogTable( void );
float	R_FogFactor( float s, float t );
void	R_InitImages( void );
void	R_DeleteTextures( void );
int		R_SumOfUsedImages( void );
// Phase 7.15.4: do-not-evict predicate read by the texture-LRU victim-scan
// (7.15.4-c). True when the image carries IMGFLAG_PINNED (stamped in 7.15.4-a).
// No caller in 7.15.4-a — the flag is a dark classification until the scan lands.
qboolean R_ImageIsPinned( const image_t *img );
void	R_InitSkins( void );
skin_t	*R_GetSkinByHandle( qhandle_t hSkin );

int R_ComputeLOD( trRefEntity_t *ent );

const void *RB_TakeVideoFrameCmd( const void *data );

float R_ClampDenorm( float v );

//
// tr_shader.c
//
shader_t	*R_FindShader( const char *name, int lightmapIndex, qboolean mipRawImage );
shader_t	*R_GetShaderByHandle( qhandle_t hShader );
shader_t	*R_GetShaderByState( int index, long *cycleTime );
shader_t	*R_FindShaderByName( const char *name );
void		R_InitShaders( void );
void		R_ShaderList_f( void );
void		RE_RemapShader(const char *oldShader, const char *newShader, const char *timeOffset);


//
// tr_surface.c
//
#ifdef USE_VBO_GRID
void		RB_SurfaceGridEstimate( srfGridMesh_t *cv, int *numVertexes, int *numIndexes );
#endif

/*
====================================================================

TESSELATOR/SHADER DECLARATIONS

====================================================================
*/

typedef struct stageVars
{
	color4ub_t	colors[NUM_TEXTURE_BUNDLES][SHADER_MAX_VERTEXES]; // we need at least 2xSHADER_MAX_VERTEXES for shadows and normals
	vec2_t		texcoords[NUM_TEXTURE_BUNDLES][SHADER_MAX_VERTEXES];
	vec2_t		*texcoordPtr[NUM_TEXTURE_BUNDLES];
} stageVars_t;

typedef struct shaderCommands_s
{
#pragma pack(push,16)
	glIndex_t	indexes[SHADER_MAX_INDEXES] QALIGN(16);
	vec4_t		xyz[SHADER_MAX_VERTEXES*2] QALIGN(16); // 2x needed for shadows
	vec4_t		normal[SHADER_MAX_VERTEXES] QALIGN(16);
	vec2_t		texCoords[2][SHADER_MAX_VERTEXES] QALIGN(16);
	vec2_t		texCoords00[SHADER_MAX_VERTEXES] QALIGN(16);
	color4ub_t	vertexColors[SHADER_MAX_VERTEXES] QALIGN(16);
	stageVars_t	svars QALIGN(16);

	color4ub_t	constantColor255[SHADER_MAX_VERTEXES] QALIGN(16);
#pragma pack(pop)

#ifdef USE_VBO
	surfaceType_t	surfType;
	int			vboIndex;
	int			vboStage;
	qboolean	allowVBO;
#endif

	shader_t	*shader;
	double		shaderTime;	// -EC- set to double for frameloss fix
	int			fogNum;
	int			numIndexes;
	int			numVertexes;

#ifdef USE_PMLIGHT
	const dlight_t* light;
	qboolean	dlightPass;
	qboolean	dlightUpdateParams;
	qboolean	forwardPlusPass;	// Forward+ tile-sum lit pass (the dlightPass sibling) — routes the surface end to VK_ForwardPlusPass
#endif

#ifdef USE_VULKAN
	Vk_Depth_Range depthRange;
	byte		q1SurfaceStyles[4];	// lightstyle slot indices for current face (255=unused)
#endif

	// info extracted from current shader
#ifdef USE_TESS_NEEDS_NORMAL
	int			needsNormal;
#endif
#ifdef USE_TESS_NEEDS_ST2
	int			needsST2;
#endif

	int			numPasses;
	shaderStage_t **xstages;

} shaderCommands_t;

extern	shaderCommands_t	tess;

void RB_BeginSurface( shader_t *shader, int fogNum );
void RB_EndSurface( void );
void RB_CheckOverflow( int verts, int indexes );
#define RB_CHECKOVERFLOW(v,i) RB_CheckOverflow(v,i)

void RB_StageIteratorGeneric( void );
void RB_StageIteratorSky( void );

void RB_AddQuadStamp( const vec3_t origin, const vec3_t left, const vec3_t up, color4ub_t color );
void RB_AddQuadStampExt( const vec3_t origin, const vec3_t left, const vec3_t up, color4ub_t color, float s1, float t1, float s2, float t2 );
void RB_AddQuadStamp2( float x, float y, float w, float h, float s1, float t1, float s2, float t2, color4ub_t color );
void RB_AddQuadStamp2D( const float positions[4][2], float s1, float t1,
	float s2, float t2, color4ub_t color );

void RB_ShowImages( void );


/*
============================================================

WORLD MAP

============================================================
*/

void R_AddBrushModelSurfaces( trRefEntity_t *e );
void R_AddWorldSurfaces( void );

// Free + NULL renderer-zone (TAG_RENDERER) scratch statics on renderer teardown so a
// later Z_FreeTags(TAG_RENDERER) doesn't leave them dangling (the #96 stale-static
// zone re-free class). Called from vk_release_resources. Idempotent. The composite-
// order + shadow-verify ones are _DEBUG-only (so are their statics).
void R_ReleaseWorldCullStatics( void );          // tr_world.c (s_flat_* host-cull statics)
#if defined(_DEBUG)
void R_ReleaseCompositeOrderStatics( void );     // tr_main.c
void VBO_ReleaseShadowVerifyStatics( void );     // vk_vbo.c
#endif

qboolean R_inPVS( const vec3_t p1, const vec3_t p2 );
qhandle_t R_RegisterBSP( const char *name, model_t *mod );


/*
============================================================

FLARES

============================================================
*/

void R_ClearFlares( void );

void RB_AddFlare( void *surface, int fogNum, vec3_t point, vec3_t color, vec3_t normal );
void RB_AddDlightFlares( void );
void RB_RenderFlares( void );

// Lens-source occlusion (lens-glow B2): project the game-registered lens sources at
// render time (backEnd.viewParms valid) and write their oracle registry records.
extern int r_numLensSources;   // stashed by RE_AddLensSourceToScene this frame
void RB_AddLensSourceFlares( void );

/*
============================================================

LIGHTS

============================================================
*/
void R_DlightBmodel( bmodel_t *bmodel );
void R_SetupEntityLighting( const trRefdef_t *refdef, trRefEntity_t *ent );
void R_TransformDlights( int count, dlight_t *dl, orientationr_t *or );
int R_LightForPoint( vec3_t point, vec3_t ambientLight, vec3_t directedLight, vec3_t lightDir );

#ifdef USE_PMLIGHT
void VK_LightingPass( void );
void VK_ForwardPlusPass( void );
qboolean R_LightCullBounds( const dlight_t* dl, const vec3_t mins, const vec3_t maxs );
#endif // USE_PMLIGHT

void R_DrawElements( int numIndexes, const glIndex_t *indexes );
void R_ComputeColors( const int bundle, color4ub_t *dest, const shaderStage_t *pStage );
void R_ComputeTexCoords( const int b, const textureBundle_t *bundle );

/*
============================================================

SHADOWS

============================================================
*/

void RB_ShadowTessEnd( void );
void RB_ShadowFinish( void );

/*
============================================================

SKIES

============================================================
*/

void R_InitSkyTexCoords( float cloudLayerHeight );
void R_DrawSkyBox( const shaderCommands_t *shader );
void RB_DrawSun( float scale, shader_t *shader );

/*
============================================================

CURVE TESSELATION

============================================================
*/

#define PATCH_STITCHING

srfGridMesh_t *R_SubdividePatchToGrid( int width, int height,
								drawVert_t points[MAX_PATCH_SIZE*MAX_PATCH_SIZE] );
srfGridMesh_t *R_GridInsertColumn( srfGridMesh_t *grid, int column, int row, vec3_t point, float loderror );
srfGridMesh_t *R_GridInsertRow( srfGridMesh_t *grid, int row, int column, vec3_t point, float loderror );
void R_FreeSurfaceGridMesh( srfGridMesh_t *grid );

/*
============================================================

MARKERS, POLYGON PROJECTION ON WORLD POLYGONS

============================================================
*/

int R_MarkFragments( int numPoints, const vec3_t *points, const vec3_t projection,
				   int maxPoints, vec3_t pointBuffer, int maxFragments, markFragment_t *fragmentBuffer );


/*
============================================================

SCENE GENERATION

============================================================
*/

void R_InitNextFrame( void );
void R_TemporalCommandBatchReset( void );

void RE_ClearScene( void );
void RE_AddRefEntityToScene( const refEntity_t *ent, qboolean intShaderTime );
void RE_AddRefEntityToSceneTemporal( const refEntity_t *ent,
	const refEntityMotion_t *motion );
qboolean RE_SetRefEntityLocalIrradiance( uint32_t sceneEntityIndex,
	const int32_t coefficientsQ16[4][3], uint64_t coefficientHash );
void RE_AddPolyToScene( qhandle_t hShader , int numVerts, const polyVert_t *verts, int num );
void RE_AddLightToScene( const vec3_t org, float intensity, float r, float g, float b );
void RE_AddAdditiveLightToScene( const vec3_t org, float intensity, float r, float g, float b );
void RE_AddHybridLightToScene( const wiredHybridLight_t *light );
void RE_AddLinearLightToScene( const vec3_t start, const vec3_t end, float intensity, float r, float g, float b );
void RE_AddRibbonToScene( const ribbonDesc_t *desc );
void RE_AddBeamToScene( const beamDesc_t *desc );
void RE_AddRailRibbonToScene( const railRibbonDesc_t *desc );
void RE_AddSpriteToScene( const spriteDesc_t *desc );
void RE_EmitParticles( const emitterDesc_t *desc );
void RE_EmitAtmosphereProfile( const atmosphereEmitter_t *emitter,
	const atmosphereEffectProfile_t *profile );
void RE_ResetAtmosphereEffectRuntime( void );
void RE_AddDecalToScene( const decalDesc_t *desc );
void RE_AddLensSourceToScene( const lensSourceDesc_t *desc );
qboolean RE_GetLensVisibility( int id, float *outVis );
void RE_RegisterParticleClass( particleClassHandle_t handle, const particleClass_t *cls );

// vk.c — primitive ribbon backend
void vk_init_ribbon( void );
void vk_shutdown_ribbon( void );
void vk_init_railribbon( void );
void vk_shutdown_railribbon( void );
void RB_DrawRibbons( void );
void RB_DrawRailRibbons( void );

// vk.c — primitive sprite backend
void vk_init_sprite( void );
void vk_shutdown_sprite( void );
void RB_DrawSprites( void );

// vk.c — primitive beam backend (engine-managed pool, mixed
// transient + persistent slots with lifetime fade).
void vk_init_beam( void );
void vk_shutdown_beam( void );
void RB_DrawBeams( void );

// vk.c — primitive particle backend (compute + graphics)
void vk_init_particle( void );
void vk_shutdown_particle( void );
void RB_RunParticleCompute( void );
void vk_world_scene_sample( const trRefdef_t *refdef );
void vk_world_scene_latch( void );
void RB_DrawParticles( void );

// vk.c — GPU decal ring + projector render pass (surface-aligned quads)
void vk_init_decal( void );
void vk_shutdown_decal( void );
void RB_DrawDecals( void );

// tr_scene.c / vk.c — GPU-resident atmospheric weather (rain/snow). The cgame
// emits one descriptor on weather change (RE_SetAtmosphere) plus the collision
// heightgrid (RE_SetAtmosphereHeightgrid); the renderer's dedicated pool then
// self-spawns / integrates / collides / draws every frame.
void RE_SetAtmosphere( const atmosphericDesc_t *desc );
void RE_SetAtmosphereHeightgrid( const float *grid, int count );
void vk_init_atmospheric( void );
void vk_shutdown_atmospheric( void );
void vk_atmospheric_write_descriptors( void );
void RB_RunAtmosphericCompute( void );
void RB_DrawAtmospheric( void );

// vk.c — eager populate the projector's sampler array (binding 2) from the
// decal-texture registry. Called from R_Init AFTER R_InitImages creates
// tr.whiteImage (same phase constraint as vk_init_particle_textures), and
// after any descriptor-pool reset that re-allocates the render descriptor sets.
void vk_init_decal_textures( void );

// vk.c — phase 5: write one slot of the per-class sampler array
// (binding 3 of the particle render descriptor set) on every per-
// frame descriptor set. Called from RE_RegisterParticleClass once
// the resolved image is in hand. The call advances the RAL particle
// texture-registry generation; the current
// command slot replaces its immutable arena bind group before rendering.
struct image_s;
void vk_particle_set_class_image( int handle, struct image_s *image );
void vk_particle_set_frame_image( int frameSlot, struct image_s *image );


// vk.c — phase 5: eager populate the per-class sampler array
// (binding 3) with tr.whiteImage in every slot. Called once from
// R_Init AFTER R_InitImages creates tr.whiteImage. Required because
// vk_init_particle runs at vk_initialize-time, before
// R_InitImages, when tr.whiteImage is still NULL. Subsequent
// per-class slot writes by RE_RegisterParticleClass overwrite
// individual slots.
void vk_init_particle_textures( void );
#if FEAT_HALO
void RE_AddHaloToScene( const vec3_t org, float r, float g, float b, float scale, int id, qboolean visible );
void RB_AddHaloFlares( void );
void R_ClearHalos( void );
#endif

void *R_GetCommandBuffer( int bytes );
void RE_GetGlobalFog( refFogType_t *type, vec3_t color, float *depthForOpaque, float *density );
void RE_GetViewFog( const vec3_t origin, refFogType_t *type, vec3_t color,
	float *depthForOpaque, float *density, qboolean *useColorArray );
void RB_Fog( int fogNum );
void R_FogOff( void );
void RB_FogOn( void );
int  R_BoundsFogNum( const vec3_t mins, const vec3_t maxs );
qboolean R_IsGlobalFog( int fogNum );

void RE_RenderScene( const refdef_t *fd, int worldIndex );
void RE_SetLightstylePattern( int style, const char *pattern );

/*
=============================================================

UNCOMPRESSING BONES

=============================================================
*/

#define MC_BITS_X (16)
#define MC_BITS_Y (16)
#define MC_BITS_Z (16)
#define MC_BITS_VECT (16)

#define MC_SCALE_X (1.0f/64)
#define MC_SCALE_Y (1.0f/64)
#define MC_SCALE_Z (1.0f/64)

void MC_UnCompress(float mat[3][4],const unsigned char * comp);

/*
=============================================================

ANIMATED MODELS

=============================================================
*/

void R_MDRAddAnimSurfaces( trRefEntity_t *ent );
void RB_MDRSurfaceAnim( mdrSurface_t *surface );
#if FEAT_IQM
qboolean R_LoadIQM (model_t *mod, void *buffer, int filesize, const char *name );
void R_AddIQMSurfaces( trRefEntity_t *ent );
void RB_IQMSurfaceAnim( const surfaceType_t *surface );
int R_IQMLerpTag( orientation_t *tag, iqmData_t *data,
                  int startFrame, int endFrame,
                  float frac, const char *tagName );
#endif // FEAT_IQM

/*
=============================================================
=============================================================
*/
void	R_TransformModelToClip( const vec3_t src, const float *modelMatrix, const float *projectionMatrix,
							vec4_t eye, vec4_t dst );
void	R_TransformClipToWindow( const vec4_t clip, const viewParms_t *view, vec4_t normalized, vec4_t window );

// Result of projecting one world-space light point (a halo/flare position, or
// a synthesised sun-direction point) through model+projection+view to the screen.
// Superset of everything the two lens projection sites need from one
// model->clip->screen transform: the halo/flare path (RB_AddFlare) reads the
// integer window coords + eyeZ + raw clip; the sunray UBO fill reads the float
// screen UV + the behind-near gate. The helper fills every field each call in the
// originals' exact float-op order, so each site reproduces its value bit-for-bit.
typedef struct {
	// Raw clip-space output of R_TransformModelToClip. The halo path reads
	// clip[2]&clip[3] for its USE_REVERSED_DEPTH drawZ bias and iterates
	// clip[0..2] against +/-clip[3] for the completely-off-screen reject; the
	// sunray path tests clip[3] > 0 (behindNear).
	vec4_t		clip;

	// eye[2] from the model-space transform — the halo flare's depth-sort key.
	float		eyeZ;

	// Integer-rounded, viewport-LOCAL window coords straight out of
	// R_TransformClipToWindow (its (int)(x+0.5) rounding) — NOT yet offset by
	// view->viewportX/Y; the halo site adds that itself, as the original did.
	// Stored as float to carry the integral value bit-for-bit before the site's
	// int math; windowZ is the normalized depth, kept for completeness.
	float		windowX;
	float		windowY;
	float		windowZ;

	// Float screen UV for the sunray tonemap quad, computed exactly as the
	// original fill: invW = 0.5f/clip[3]; screenU = 0.5f + clip[0]*invW. NO
	// viewport scale, NO integer rounding, NO Y flip. Valid only when
	// behindNear == qfalse; otherwise left at 0.5,0.5 (the sunray fallback).
	float		screenU;
	float		screenV;

	// qtrue when clip[3] <= 0 (point at/behind the near plane): the sunray site
	// emits no rays. ( clip[3] > 0  <=>  behindNear == qfalse. )
	qboolean	behindNear;

	// Advisory: qtrue when the point passed the completely-off-screen clip
	// reject AND the integer window landed inside the viewport. The halo site
	// keeps its own explicit rejects inline for a 1:1 trace; this is exposed for
	// future callers and is not load-bearing for byte-identity.
	qboolean	onScreen;
} lensScreenProj_t;

void	R_ProjectLightToScreen( const vec3_t worldPos, const orientationr_t *model,
							const viewParms_t *view, lensScreenProj_t *out );

void	RB_DeformTessGeometry( void );

void	RB_CalcEnvironmentTexCoords( float *dstTexCoords );
void	RB_CalcEnvironmentTexCoordsFP( float *dstTexCoords, int screenMap );
void	RB_CalcFogTexCoords( float *dstTexCoords );
const fogProgramParms_t *RB_CalcFogProgramParms( void );
void	RB_CalcScrollTexCoords( const float scroll[2], float *srcTexCoords, float *dstTexCoords );
void	RB_CalcRotateTexCoords( float rotSpeed, float *srcTexCoords, float *dstTexCoords );
void	RB_CalcScaleTexCoords( const float scale[2], float *srcTexCoords, float *dstTexCoords );
void	RB_CalcTurbulentTexCoords( const waveForm_t *wf, float *srcTexCoords, float *dstTexCoords );
void	RB_CalcTransformTexCoords( const texModInfo_t *tmi, float *srcTexCoords, float *dstTexCoords );
void	RB_CalcModulateColorsByFog( unsigned char *dstColors );
void	RB_CalcModulateAlphasByFog( unsigned char *dstColors );
void	RB_CalcModulateRGBAsByFog( unsigned char *dstColors );
void	RB_CalcWaveAlpha( const waveForm_t *wf, unsigned char *dstColors );
void	RB_CalcWaveColor( const waveForm_t *wf, unsigned char *dstColors );
void	RB_CalcAlphaFromEntity( unsigned char *dstColors );
void	RB_CalcAlphaFromOneMinusEntity( unsigned char *dstColors );
void	RB_CalcStretchTexCoords( const waveForm_t *wf, float *srcTexCoords, float *dstTexCoords );
void	RB_CalcColorFromEntity( unsigned char *dstColors );
void	RB_CalcColorFromOneMinusEntity( unsigned char *dstColors );
void	RB_CalcSpecularAlpha( unsigned char *alphas );
void	RB_CalcDiffuseColor( unsigned char *colors );

/*
=============================================================

RENDERER BACK END FUNCTIONS

=============================================================
*/

void RB_ExecuteRenderCommands( const void *data,
	const temporalBatchRequest_t *temporalRequest );

/*
=============================================================

RENDERER BACK END COMMAND QUEUE

=============================================================
*/

#define	MAX_RENDER_COMMANDS	0x80000

typedef struct {
	byte	cmds[MAX_RENDER_COMMANDS];
	int		used;
	temporalBatchRequest_t temporalRequest;
} renderCommandList_t;

typedef struct {
	int		commandId;
	float	color[4];
} setColorCommand_t;

typedef struct {
	int		commandId;
	int		buffer;
	uint64_t temporalRequestToken;
} drawBufferCommand_t;

typedef struct {
	int		commandId;
	image_t	*image;
	int		width;
	int		height;
	void	*data;
} subImageCommand_t;

typedef struct {
	int		commandId;
} swapBuffersCommand_t;

typedef struct {
	int		commandId;
} finishBloomCommand_t;

typedef struct {
	int		commandId;
	shader_t	*shader;
	float	x, y;
	float	w, h;
	float	s1, t1;
	float	s2, t2;
	float	positions[4][2];
} stretchPicCommand_t;

// WiredUI SCENE procedural backdrop (menubg.frag). Records a blended full-viewport
// draw into the currently-open 2D UI pass; the backend writes the 8-float MenuBgBlock
// UBO and issues a RAL fullscreen-quad draw. Drawn as the backmost UI layer.
typedef struct {
	int		commandId;
	float	x, y;
	float	w, h;
	float	time;
	float	mouseX, mouseY;
	float	transition;
} menuBackdropCommand_t;

typedef struct {
	int		commandId;
	shader_t	*shader;
	float	x1, y1;
	float	x2, y2;
	float	width;
	float	positions[4][2];
} drawLineCommand_t;

typedef struct drawSurfsCommand_s {
	int		commandId;
	trRefdef_t	refdef;
	viewParms_t	viewParms;
	drawSurf_t *drawSurfs;
	int		numDrawSurfs;
	int		worldIndex;
	qboolean	clearDepth;
	qboolean	resetSkyVisibility;
	qboolean	finalizeView;
} drawSurfsCommand_t;

typedef struct
{
	int commandId;

	uint32_t rgba[4];
} colorMaskCommand_t;

typedef struct
{
	int commandId;
} clearDepthCommand_t;

typedef struct
{
	int commandId;
} clearColorCommand_t;

typedef struct {
	int   commandId;
	float outlineWidth;
	float outlineColor[4];
	float glowWidth;
	float glowColor[4];
} setMsdfOutlineCommand_t;

typedef struct {
	int   commandId;
	float shadowOffset[2];
	float shadowColor[4];
} setMsdfShadowCommand_t;

typedef struct {
	int		commandId;
	shader_t	*shader;
	float	x, y;
	float	w, h;
	float	s1, t1;
	float	s2, t2;
	float	angle;
	float	positions[4][2];
} rotatedPicCommand_t;

typedef enum {
	RC_END_OF_LIST,
	RC_SET_COLOR,
	RC_STRETCH_PIC,
	RC_ROTATED_PIC,
	RC_DRAW_LINE,
	RC_DRAW_SURFS,
	RC_DRAW_BUFFER,
	RC_SWAP_BUFFERS,
	RC_FINISHBLOOM,
	RC_COLORMASK,
	RC_CLEARDEPTH,
	RC_CLEARCOLOR,
	RC_SET_MSDF_OUTLINE,
	RC_SET_MSDF_SHADOW,
	RC_STRETCH_PIC_OVERLAY,	// post-gamma display-space HUD fill (composite overlay)
	RC_MENU_BACKDROP	// WiredUI SCENE procedural backdrop (blended fullscreen into the UI pass)
} renderCommand_t;


// these are sort of arbitrary limits.
// the limits apply to the sum of all scenes in a frame --
// the main view, all the 3D icons, etc
#define	MAX_POLYS		8192
#define	MAX_POLYVERTS	32768

// all of the information needed by the back end must be
// contained in a backEndData_t
typedef struct {
	drawSurf_t	drawSurfs[MAX_DRAWSURFS];
#ifdef USE_PMLIGHT
	litSurf_t	litSurfs[MAX_LITSURFS];
	litSurf_t	*fpUnionBuckets[1024];
	litSurf_t	fpUnionSurfs[MAX_LITSURFS];  // Forward+ deduped lit-surface union (each surface once)
	dlight_t	dlights[MAX_REAL_DLIGHTS];
#else
	dlight_t	dlights[MAX_DLIGHTS];
#endif

	trRefEntity_t	entities[MAX_REFENTITIES];
	srfPoly_t	*polys;//[MAX_POLYS];
	polyVert_t	*polyVerts;//[MAX_POLYVERTS];
#if FEAT_HALO
	halo_t	halos[MAX_HALOS];
#endif
	lensSceneSource_t	lensSources[MAX_LENS_SCENE_SOURCES];
	renderCommandList_t	commands;
} backEndData_t;

extern	int		max_polys;
extern	int		max_polyverts;

extern	backEndData_t	*backEndData;

void RB_ExecuteRenderCommands( const void *data,
	const temporalBatchRequest_t *temporalRequest );
void RB_TakeScreenshot( int x, int y, int width, int height, const char *fileName );
void RB_TakeScreenshotJPEG( int x, int y, int width, int height, const char *fileName );
void RB_TakeScreenshotBMP( int x, int y, int width, int height, const char *fileName, int clipboard );
void RB_TakeScreenshotPNG( int x, int y, int width, int height, const char *fileName, int clipboard );

qboolean R_AddDrawSurfCmd( drawSurf_t *drawSurfs, int numDrawSurfs );
qboolean R_CommandBufferCanReserve( int bytes );
qboolean R_AddDrawSurfPassCmd( drawSurf_t *drawSurfs, int numDrawSurfs,
	int worldIndex, qboolean clearDepth, qboolean resetSkyVisibility,
	qboolean finalizeView );

qboolean R_FrontendDistantWorldSubmission(
	renderDistantWorldSubmission_t *outSubmission );

void RE_SetColor( const float *rgba );
void RE_SetUiTransform( const refUiTransform_t *transform );
void RE_TransformUiPoint( float *x, float *y );
void RE_SetMSDFOutline( float outlineWidth, const float *outlineColor,
                         float glowWidth, const float *glowColor );
void RE_SetMSDFShadow( float offsetX, float offsetY, const float *color );
void RE_StretchPic ( float x, float y, float w, float h,
					  float s1, float t1, float s2, float t2, qhandle_t hShader );
void RE_DrawMenuBackdrop( float x, float y, float w, float h,
					  float time, float mouseX, float mouseY, float transition );
void RE_StretchPicOverlay ( float x, float y, float w, float h,
					  float s1, float t1, float s2, float t2, qhandle_t hShader );
void RE_RotatedPic( float x, float y, float w, float h,
					  float s1, float t1, float s2, float t2, float angle, qhandle_t hShader );
void RE_DrawLine( float x1, float y1, float x2, float y2, float width, qhandle_t hShader );
void RE_BeginFrame( stereoFrame_t stereoFrame );
void RE_PresentationChanged( const refPresentationChange_t *change );
void RE_EndFrame( int *frontEndMsec, int *backEndMsec );
void RE_TakeVideoFrame( int width, int height,
		byte *captureBuffer, byte *encodeBuffer, qboolean motionJpeg );

void RE_FinishBloom( void );
void RE_ThrottleBackend( void );
qboolean RE_CanMinimize( void );
const glconfig_t *RE_GetConfig( void );
void RE_VertexLighting( qboolean allowed );
qboolean R_FrontendWorldLifecycleGeneration( uint64_t *outGeneration );
typedef struct {
	uint64_t revision;
	qboolean authoredOuterBox;
	struct ralTextureView_s *outerFaces[RAL_MATERIAL_SKY_FACE_COUNT];
} ralFrontendSkySource_t;
qboolean R_FrontendActiveSkySource( ralFrontendSkySource_t *outSource );
/* Semantic atmosphere emitters (breath/mist/debris): shared frontend workload
 * snapshot/payload plus the authored class images for the weather pass. */
qboolean R_FrontendAtmosphereEffectWorkloadSnapshot( uint32_t maxParticles,
	renderAtmosphereEffectWorkloadSnapshot_t *outSnapshot );
qboolean R_FrontendAtmosphereEffectGpuPayload( uint32_t maxParticles,
	uint32_t firstParticle,
	renderAtmosphereEffectGpuWorkload_t outWorkloads[RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS],
	renderAtmosphereEffectWorkloadSnapshot_t *outSnapshot );
qboolean R_FrontendAtmosphereEffectImages( uint32_t maxParticles,
	image_t *outImages[RENDER_SUBMISSION_MAX_ATMOSPHERE_EFFECT_WORKLOADS] );

#ifndef USE_VULKAN
#define GLE( ret, name, ... ) extern ret ( APIENTRY * q##name )( __VA_ARGS__ );
	QGL_Core_PROCS;
	QGL_Ext_PROCS;
#undef GLE
#endif

#ifdef USE_VBO
// VBO functions
extern void R_BuildWorldVBO( msurface_t *surf, int surfCount, int worldIndex );
extern void wired_vbo_memory( refGpuMemory_t *out );
extern void VBO_SelectWorld( int worldIndex );
extern void VBO_UnloadWorld( int worldIndex );
extern void VBO_ShutdownWorlds( void );

extern void VBO_PushData( int itemIndex, shaderCommands_t *input );
extern void VBO_UnBind( void );

extern void VBO_Cleanup( void );
extern void VBO_QueueItem( int itemIndex );
extern void VBO_ClearQueue( void );
extern void VBO_Flush( void );
#endif

int R_GetLightmapCoords( const int lightmapIndex, float *x, float *y );

#endif //TR_LOCAL_H
