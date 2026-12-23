// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "vk_local.h"
#include "../../../core/ral_ui_policy.h"
#include "../../../../frontend/render_iqm_material.h"
#include "../../../../frontend/r_log.h"  // rilog-channel-mechanism Turn B — renderer.shaders
#include "../../../../../qcommon/maps/meta.h"

// tr_shader.c -- this file deals with the parsing and definition of shaders

R_LOG_DECLARE_CHANNEL( rch_shaders, "renderer.shaders" );

static char *s_shaderText;

static const char *s_extensionOffset;
static int s_extendedShader;

// the shader is parsed into these global variables, then copied into
// dynamically allocated memory if it is valid.
static	shaderStage_t	stages[MAX_SHADER_STAGES];
static	shader_t		shader;
static	texModInfo_t	texMods[MAX_SHADER_STAGES][TR_MAX_TEXMODS+1]; // reserve one additional texmod for lightmap atlas correction

#define FILE_HASH_SIZE		1024
static	shader_t*		hashTable[FILE_HASH_SIZE];

#define MAX_SHADERTEXT_HASH		2048
static const char **shaderTextHashTable[MAX_SHADERTEXT_HASH];

/*
================
return a hash value for the filename
================
*/
#ifdef __GNUCC__
  #warning TODO: check if long is ok here
#endif

#define generateHashValue Com_GenerateHashValue

void RE_RemapShader(const char *shaderName, const char *newShaderName, const char *timeOffset) {
	char		strippedName[MAX_QPATH];
	int			hash;
	shader_t	*sh, *sh2;
	qhandle_t	h;

	sh = R_FindShaderByName( shaderName );
	if (sh == NULL || sh == tr.defaultShader) {
		h = RE_RegisterShaderLightMap(shaderName, 0);
		sh = R_GetShaderByHandle(h);
	}
	if (sh == NULL || sh == tr.defaultShader) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: RE_RemapShader: shader %s not found\n", shaderName );
		return;
	}

	sh2 = R_FindShaderByName( newShaderName );
	if (sh2 == NULL || sh2 == tr.defaultShader) {
		h = RE_RegisterShaderLightMap(newShaderName, 0);
		sh2 = R_GetShaderByHandle(h);
	}

	if (sh2 == NULL || sh2 == tr.defaultShader) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: RE_RemapShader: new shader %s not found\n", newShaderName );
		return;
	}

	// remap all the shaders with the given name
	// even tho they might have different lightmaps
	COM_StripExtension(shaderName, strippedName, sizeof(strippedName));
	hash = generateHashValue(strippedName, FILE_HASH_SIZE);
	for (sh = hashTable[hash]; sh; sh = sh->next) {
		if (Q_stricmp(sh->name, strippedName) == 0) {
			if (sh != sh2) {
				sh->remappedShader = sh2;
			} else {
				sh->remappedShader = NULL;
			}
		}
	}

	if ( timeOffset ) {
		sh2->timeOffset = Q_atof( timeOffset );
	}
}


/*
===============
ParseVector
===============
*/
static qboolean ParseVector( ComParser *parser, const char **text, int count, float *v ) {
	const char	*token;
	int		i;

	// FIXME: spaces are currently required after parens, should change parseext...
	token = COM_ParseExt( parser, text, qfalse );
	if ( strcmp( token, "(" ) != 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parenthesis in shader '%s'\n", shader.name );
		return qfalse;
	}

	for ( i = 0 ; i < count ; i++ ) {
		token = COM_ParseExt( parser, text, qfalse );
		if ( !token[0] ) {
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing vector element in shader '%s'\n", shader.name );
			return qfalse;
		}
		v[i] = Q_atof( token );
	}

	token = COM_ParseExt( parser, text, qfalse );
	if ( strcmp( token, ")" ) != 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parenthesis in shader '%s'\n", shader.name );
		return qfalse;
	}

	return qtrue;
}


/*
===============
NameToAFunc
===============
*/
static unsigned NameToAFunc( const char *funcname )
{
	if ( !Q_stricmp( funcname, "GT0" ) )
	{
		return GLS_ATEST_GT_0;
	}
	if ( !Q_stricmp( funcname, "LT128" ) ) {
		return GLS_ATEST_LT_80;
	}
	if ( !Q_stricmp( funcname, "GE128" ) ) {
		return GLS_ATEST_GE_80;
	}

	R_LOG( rch_shaders, SEV_WARN, "WARNING: invalid alphaFunc name '%s' in shader '%s'\n", funcname, shader.name );
	return 0;
}


/*
===============
NameToSrcBlendMode
===============
*/
static int NameToSrcBlendMode( const char *name )
{
	if ( !Q_stricmp( name, "GL_ONE" ) )
	{
		return GLS_SRCBLEND_ONE;
	}
	if ( !Q_stricmp( name, "GL_ZERO" ) ) {
		return GLS_SRCBLEND_ZERO;
	}
	if ( !Q_stricmp( name, "GL_DST_COLOR" ) ) {
		return GLS_SRCBLEND_DST_COLOR;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_DST_COLOR" ) ) {
		return GLS_SRCBLEND_ONE_MINUS_DST_COLOR;
	}
	if ( !Q_stricmp( name, "GL_SRC_ALPHA" ) ) {
		return GLS_SRCBLEND_SRC_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_SRC_ALPHA" ) ) {
		return GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_DST_ALPHA" ) ) {
		return GLS_SRCBLEND_DST_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_DST_ALPHA" ) ) {
		return GLS_SRCBLEND_ONE_MINUS_DST_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_SRC_ALPHA_SATURATE" ) ) {
		return GLS_SRCBLEND_ALPHA_SATURATE;
	}

	R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown blend mode '%s' in shader '%s', substituting GL_ONE\n", name, shader.name );
	return GLS_SRCBLEND_ONE;
}

/*
===============
NameToDstBlendMode
===============
*/
static int NameToDstBlendMode( const char *name )
{
	if ( !Q_stricmp( name, "GL_ONE" ) )
	{
		return GLS_DSTBLEND_ONE;
	}
	if ( !Q_stricmp( name, "GL_ZERO" ) ) {
		return GLS_DSTBLEND_ZERO;
	}
	if ( !Q_stricmp( name, "GL_SRC_ALPHA" ) ) {
		return GLS_DSTBLEND_SRC_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_SRC_ALPHA" ) ) {
		return GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_DST_ALPHA" ) ) {
		return GLS_DSTBLEND_DST_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_DST_ALPHA" ) ) {
		return GLS_DSTBLEND_ONE_MINUS_DST_ALPHA;
	}
	if ( !Q_stricmp( name, "GL_SRC_COLOR" ) ) {
		return GLS_DSTBLEND_SRC_COLOR;
	}
	if ( !Q_stricmp( name, "GL_ONE_MINUS_SRC_COLOR" ) ) {
		return GLS_DSTBLEND_ONE_MINUS_SRC_COLOR;
	}

	R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown blend mode '%s' in shader '%s', substituting GL_ONE\n", name, shader.name );
	return GLS_DSTBLEND_ONE;
}


/*
===============
NameToGenFunc
===============
*/
static genFunc_t NameToGenFunc( const char *funcname )
{
	if ( !Q_stricmp( funcname, "sin" ) )
	{
		return GF_SIN;
	}
	if ( !Q_stricmp( funcname, "square" ) ) {
		return GF_SQUARE;
	}
	if ( !Q_stricmp( funcname, "triangle" ) ) {
		return GF_TRIANGLE;
	}
	if ( !Q_stricmp( funcname, "sawtooth" ) ) {
		return GF_SAWTOOTH;
	}
	if ( !Q_stricmp( funcname, "inversesawtooth" ) ) {
		return GF_INVERSE_SAWTOOTH;
	}
	if ( !Q_stricmp( funcname, "noise" ) ) {
		return GF_NOISE;
	}
	if ( !Q_stricmp( funcname, "random" ) ) {
		return GF_RANDOM;
	}

	R_LOG( rch_shaders, SEV_WARN, "WARNING: invalid genfunc name '%s' in shader '%s'\n", funcname, shader.name );
	return GF_SIN;
}


/*
===================
ParseWaveForm
===================
*/
static void ParseWaveForm( ComParser *parser, const char **text, waveForm_t *wave )
{
	const char *token;

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing waveform parm in shader '%s'\n", shader.name );
		return;
	}
	wave->func = NameToGenFunc( token );

	// BASE, AMP, PHASE, FREQ
	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing waveform parm in shader '%s'\n", shader.name );
		return;
	}
	wave->base = Q_atof( token );

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing waveform parm in shader '%s'\n", shader.name );
		return;
	}
	wave->amplitude = Q_atof( token );

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing waveform parm in shader '%s'\n", shader.name );
		return;
	}
	wave->phase = Q_atof( token );

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing waveform parm in shader '%s'\n", shader.name );
		return;
	}
	wave->frequency = Q_atof( token );
}


/*
===================
ParseTexMod
===================
*/
static void ParseTexMod( ComParser *parser, const char *_text, shaderStage_t *stage )
{
	const char *token;
	const char **text = &_text;
	texModInfo_t *tmi;

	if ( stage->bundle[0].numTexMods == TR_MAX_TEXMODS ) {
		ri.Terminate( TERM_CLIENT_DROP, "ERROR: too many tcMod stages in shader '%s'", shader.name );
		return;
	}

	tmi = &stage->bundle[0].texMods[stage->bundle[0].numTexMods];
	stage->bundle[0].numTexMods++;

	token = COM_ParseExt( parser, text, qfalse );

	//
	// turb
	//
	if ( !Q_stricmp( token, "turb" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing tcMod turb parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.base = Q_atof( token );
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing tcMod turb in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.amplitude = Q_atof( token );
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing tcMod turb in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.phase = Q_atof( token );
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing tcMod turb in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.frequency = Q_atof( token );

		tmi->type = TMOD_TURBULENT;
	}
	//
	// scale
	//
	else if ( !Q_stricmp( token, "scale" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing scale parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->scale[0] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing scale parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->scale[1] = Q_atof( token );
		tmi->type = TMOD_SCALE;
	}
	//
	// scroll
	//
	else if ( !Q_stricmp( token, "scroll" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing scale scroll parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->scroll[0] = Q_atof( token );
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing scale scroll parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->scroll[1] = Q_atof( token );
		tmi->type = TMOD_SCROLL;
	}
	//
	// stretch
	//
	else if ( !Q_stricmp( token, "stretch" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing stretch parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.func = NameToGenFunc( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing stretch parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.base = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing stretch parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.amplitude = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing stretch parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.phase = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing stretch parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->wave.frequency = Q_atof( token );

		tmi->type = TMOD_STRETCH;
	}
	//
	// transform
	//
	else if ( !Q_stricmp( token, "transform" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->matrix[0][0] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->matrix[0][1] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->matrix[1][0] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->matrix[1][1] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->translate[0] = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing transform parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->translate[1] = Q_atof( token );

		tmi->type = TMOD_TRANSFORM;
	}
	//
	// rotate
	//
	else if ( !Q_stricmp( token, "rotate" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing tcMod rotate parms in shader '%s'\n", shader.name );
			return;
		}
		tmi->rotateSpeed = Q_atof( token );
		tmi->type = TMOD_ROTATE;
	}
	//
	// entityTranslate
	//
	else if ( !Q_stricmp( token, "entityTranslate" ) )
	{
		tmi->type = TMOD_ENTITY_TRANSLATE;
	}
	else
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown tcMod '%s' in shader '%s'\n", token, shader.name );
	}
}


// Resolve the role before image creation. Atlas samples are linear distance
// data, whereas display artwork requires sRGB decoding before filtering.
static imgFlags_t wired_ui_image_flags( imgFlags_t flags ) {
	if ( shader.lightmapIndex != LIGHTMAP_2D || ( flags & IMGFLAG_DOMAIN_LINEAR ) )
		return flags;
	flags &= ~( IMGFLAG_PICMIP | IMGFLAG_MIPMAP );
	if ( shader.msdf )
		return flags | IMGFLAG_DOMAIN_LINEAR | IMGFLAG_NOLIGHTSCALE | IMGFLAG_CLAMPTOEDGE;
	if ( !wired_ui_base_level_only( shader.msdf, shader.noMipMaps ? qtrue : qfalse ) )
		flags |= IMGFLAG_MIPMAP;
	return flags | IMGFLAG_UI_SRGB;
}

/*
===================
ParseStage
===================
*/
static qboolean ParseStage( ComParser *parser, shaderStage_t *stage, const char **text )
{
	const char *token;
	int i, depthMaskBits = GLS_DEPTHMASK_TRUE, blendSrcBits = 0, blendDstBits = 0, atestBits = 0, depthFuncBits = 0;
	qboolean depthMaskExplicit = qfalse;

	stage->active = qfalse;

	while ( 1 )
	{
		token = COM_ParseExt( parser, text, qtrue );
		if ( !token[0] )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: no matching '}' found\n" );
			return qfalse;
		}

		if ( token[0] == '}' )
		{
			break;
		}
		//
		// map <name>  /  Block 5d: linearMap / srgbMap / gammaMap <name>
		//   linearMap forces CD_LINEAR (raw fetch) for this stage's texture;
		//   srgbMap / gammaMap force CD_SRGB (sRGB->linear decode at sample).
		//   Plain `map` is display colour, as in the shared Q3 material importer.
		//
		if ( !Q_stricmp( token, "map" ) || !Q_stricmp( token, "linearMap" )
		  || !Q_stricmp( token, "srgbMap" ) || !Q_stricmp( token, "gammaMap" ) ) {
			imgFlags_t domainFlag = IMGFLAG_NONE;
			if ( !Q_stricmp( token, "linearMap" ) )
				domainFlag = IMGFLAG_DOMAIN_LINEAR;
			else if ( !Q_stricmp( token, "srgbMap" ) || !Q_stricmp( token, "gammaMap" ) )
				domainFlag = IMGFLAG_DOMAIN_SRGB;

			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'map' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}

			if ( !Q_stricmp( token, "$whiteimage" ) ) {
				stage->bundle[0].image[0] = tr.whiteImage;
				continue;
			}
			if ( !Q_stricmp( token, "$lightmap" ) ) {
				stage->bundle[0].lightmap = LIGHTMAP_INDEX_SHADER; // regular lightmap
				if ( shader.lightmapIndex < 0 || !tr.lightmaps ) {
					stage->bundle[0].image[0] = tr.whiteImage;
				} else {
					stage->bundle[0].image[0] = tr.lightmaps[shader.lightmapIndex];
				}
				continue;
			}
			if ( Q_stricmpn( token, "*lightmap", 9 ) == 0 && token[9] >= '0' && token[9] <= '9' ) {
				const int lightmapIndex = atoi( token + 9 );
				// tr.lightmaps[] is indexed by atlas PAGE = lightmapIndex / lightmapMod
				// (lightmapMod = cells per page), and has tr.numLightmaps pages.
				// The old `% tr.lightmapMod` produced a cell offset, not a page,
				// and could index past tr.numLightmaps for a large shader-supplied
				// lightmapIndex → stray tr.lightmaps[] read. Bound the page index.
				const int lmPage = ( tr.lightmapMod > 0 ) ? ( lightmapIndex / tr.lightmapMod ) : lightmapIndex;
				if ( lightmapIndex < 0 || tr.lightmaps == NULL || lmPage >= tr.numLightmaps ) {
					stage->bundle[0].image[0] = tr.whiteImage;
				} else {
					stage->bundle[0].lightmap = LIGHTMAP_INDEX_OFFSET + lightmapIndex; //custom index
					stage->bundle[0].image[0] = tr.lightmaps[lmPage];
				}
				continue;
			}
			imgFlags_t flags = IMGFLAG_NONE | domainFlag;	// Block 5d: linear/srgb override

			if ( !shader.noMipMaps )
				flags |= IMGFLAG_MIPMAP;

			if ( !shader.noPicMip )
				flags |= IMGFLAG_PICMIP;

			if ( shader.noLightScale )
				flags |= IMGFLAG_NOLIGHTSCALE;

			stage->bundle[0].image[0] = R_FindImageFile( token, wired_ui_image_flags( flags ) );

			if ( !stage->bundle[0].image[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find '%s' in shader '%s'\n", token, shader.name );
				return qfalse;
			}

		}
		//
		// clampmap <name>
		//
		else if ( !Q_stricmp( token, "clampmap" ) || ( !Q_stricmp( token, "screenMap" ) && s_extendedShader ) ) {
			imgFlags_t flags;

			if ( !Q_stricmp( token, "screenMap" ) ) {
				flags = IMGFLAG_NONE;
				if ( vk.fboActive ) {
					stage->bundle[0].isScreenMap = 1;
					shader.hasScreenMap			 = 1;
				}
			} else {
				flags = IMGFLAG_CLAMPTOEDGE;
			}

			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for '%s' keyword in shader '%s'\n",
						stage->bundle[0].isScreenMap ? "screenMap" : "clampMap", shader.name );
				return qfalse;
			}

			if ( !shader.noMipMaps )
				flags |= IMGFLAG_MIPMAP;

			if ( !shader.noPicMip )
				flags |= IMGFLAG_PICMIP;

			if ( shader.noLightScale )
				flags |= IMGFLAG_NOLIGHTSCALE;

			stage->bundle[0].image[0] = R_FindImageFile( token,
				stage->bundle[0].isScreenMap ? flags : wired_ui_image_flags( flags ) );
			if ( !stage->bundle[0].image[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find '%s' in shader '%s'\n", token, shader.name );
				return qfalse;
			}
		}
		//
		// cubeMap <name> / volumeMap <name>
		//   Loads a .dds cubemap (6 faces) or volume (3D) texture and stores it
		//   in bundle[0].image[0]; image->texType distinguishes it. The DDS
		//   loader classifies by header, so a plain `.dds` path works — the
		//   keyword only records intent (and warns on a mismatch). Shader-side
		//   samplerCube / sampler3D sampling lands with the IBL work (6C2);
		//   until then this is the asset-pipeline half of the feature — a
		//   surface that actually renders with a cube/3D texture bound to a
		//   sampler2D slot will trip a validation-layer view-type mismatch.
		//
		else if ( !Q_stricmp( token, "cubeMap" ) || !Q_stricmp( token, "volumeMap" ) ) {
			qboolean   wantCube = (qboolean)( !Q_stricmp( token, "cubeMap" ) );
			imgFlags_t flags    = wantCube ? IMGFLAG_CUBEMAP : IMGFLAG_NONE;
			const char *kw      = wantCube ? "cubeMap" : "volumeMap";

			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for '%s' keyword in shader '%s'\n", kw, shader.name );
				return qfalse;
			}

			if ( !shader.noMipMaps )
				flags |= IMGFLAG_MIPMAP;
			if ( !shader.noPicMip )
				flags |= IMGFLAG_PICMIP;
			if ( shader.noLightScale )
				flags |= IMGFLAG_NOLIGHTSCALE;

			stage->bundle[0].image[0] = R_FindImageFile( token, flags );
			if ( !stage->bundle[0].image[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find '%s' in shader '%s'\n", token, shader.name );
				return qfalse;
			}

			{
				texType_t got = stage->bundle[0].image[0]->texType;
				texType_t exp = wantCube ? TEXTYPE_CUBE : TEXTYPE_3D;
				if ( got != exp )
					R_LOG( rch_shaders, SEV_WARN, "WARNING: '%s %s' in shader '%s': file is texType %d, expected %d\n",
						kw, token, shader.name, (int)got, (int)exp );
				else
					R_LOG( rch_shaders, SEV_DEBUG, "%s '%s' loaded (texType %s) for shader '%s' — shader-side cube/volume sampling lands with IBL (6C2)\n",
						kw, token, wantCube ? "CUBE" : "3D", shader.name );
			}

			// Phase 7.15.4-a-follow class-C (Eser don't-thrash policy): a cubemap is
			// a large 6-face asset and always-relevant once a shader references it;
			// pin it so the LRU never evicts it (re-stream hitch on look-back). CUBE
			// CASE ONLY — the volumeMap (3D) sibling is left evictable (it is a one-
			// off test asset in the current DDS inventory, not large-always-relevant;
			// pin it only if it turns out map-referenced — see report). Dark — no
			// reader until step-c.
			if ( wantCube && stage->bundle[0].image[0] != NULL ) {
				stage->bundle[0].image[0]->flags |= IMGFLAG_PINNED;
			}
		}
#if FEAT_PARALLAX_MAPPING
		//
		// normalMap <name> — store in bundle[2] for parallax/normal mapping
		//
		else if ( !Q_stricmp( token, "normalMap" ) || !Q_stricmp( token, "bumpMap" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'normalMap' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}

			stage->bundle[2].image[0] = R_FindImageFile( token,
				IMGFLAG_MIPMAP | IMGFLAG_NOLIGHTSCALE | IMGFLAG_DOMAIN_LINEAR );
			if ( !stage->bundle[2].image[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find normalMap '%s' in shader '%s'\n", token,
						shader.name );
			}
		}
#endif
#if FEAT_PBR
		//
		// pbrMap <name> — glTF 2.0 ORM packing:
		//   R = ambient occlusion (linear)
		//   G = roughness (linear)
		//   B = metalness (linear)
		//
		// The keywords pbrMap, roughnessMap, metalnessMap all
		// target the same bundle[3] slot — they expect a single
		// packed ORM texture, not separate per-channel images.
		// Authors using Substance, Blender, Godot, UE5 glTF
		// export get this packing by default.
		//
		// IMGFLAG_NOLIGHTSCALE: linear data, must skip the
		//   r_intensity LUT bake (texture upload-time multiply).
		// IMGFLAG_NO_COMPRESSION: BC1/BC3 compression destroys
		//   the per-channel scalar precision required by PBR
		//   shading. The 4×4 block quantization produces
		//   visible roughness/metalness banding.
		//
		else if ( !Q_stricmp( token, "pbrMap" ) || !Q_stricmp( token, "roughnessMap" ) ||
				  !Q_stricmp( token, "metalnessMap" ) ) {
			int bundleIdx = 3; // bundle[3] for PBR map
			token		  = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'pbrMap' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}

			// IMGFLAG_DOMAIN_LINEAR: ORM (occlusion/roughness/metalness) is
			// linear channel data, not display colour — classify it CD_LINEAR
			// (like linearMap) so a future domain-aware fetch decodes it
			// correctly. The current shader samples pbrMap raw (wired_tex_raw,
			// already linear), so this is metadata hygiene with no visual
			// change today; it just closes the trap where a CD_SRGB tag would
			// wrongly sRGB-decode the ORM if it were ever routed through the
			// domain-aware path.
			stage->bundle[bundleIdx].image[0] = R_FindImageFile( token,
				IMGFLAG_MIPMAP | IMGFLAG_NOLIGHTSCALE | IMGFLAG_NO_COMPRESSION | IMGFLAG_DOMAIN_LINEAR );
			if ( !stage->bundle[bundleIdx].image[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find pbrMap '%s' in shader '%s'\n", token,
						shader.name );
			}
		}
#endif
		//
		// animMap <frequency> <image1> .... <imageN>
		// animMapClamp <frequency> <image1> .... <imageN>
		//
		else if ( !Q_stricmp( token, "animMap" ) || !Q_stricmp( token, "animMapClamp" ) ) {
			int		 totalImages   = 0;
			int		 maxAnimations = s_extendedShader ? MAX_IMAGE_ANIMATIONS : MAX_IMAGE_ANIMATIONS_VQ3;
			qboolean looping	   = (qboolean)( !Q_stricmp( token, "animMap" ) );

			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'animMap' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}
			stage->bundle[0].imageAnimationSpeed = Q_atof( token );
			stage->bundle[0].loopingImageAnim	 = looping;

			// parse up to MAX_IMAGE_ANIMATIONS animations
			while ( 1 ) {
				int num;

				token = COM_ParseExt( parser, text, qfalse );
				if ( !token[0] ) {
					break;
				}
				num = stage->bundle[0].numImageAnimations;
				if ( num < maxAnimations ) {
					imgFlags_t flags = IMGFLAG_NONE;

					if ( !shader.noMipMaps )
						flags |= IMGFLAG_MIPMAP;

					if ( !shader.noPicMip )
						flags |= IMGFLAG_PICMIP;

					if ( shader.noLightScale )
						flags |= IMGFLAG_NOLIGHTSCALE;

					stage->bundle[0].image[num] = R_FindImageFile( token, flags );
					if ( !stage->bundle[0].image[num] ) {
						R_LOG( rch_shaders, SEV_WARN, "WARNING: R_FindImageFile could not find '%s' in shader '%s'\n", token,
								shader.name );
						return qfalse;
					}
					stage->bundle[0].numImageAnimations++;
				}
				totalImages++;
			}

			if ( totalImages > maxAnimations ) {
				R_LOG( rch_shaders, SEV_WARN,
						"WARNING: ignoring excess images for 'animMap' (found %d, max is %d) in shader '%s'\n",
						totalImages, maxAnimations, shader.name );
			}

			// Phase 7.15.4-a class-C pin: a multi-frame animMap bundle is
			// LRU-false-cold — only the frame drawn THIS frame stamps frameUsed,
			// so the sibling frames of a LIVE animated shader look idle to a
			// frameUsed-based LRU and would be wrongly evicted, then stream back
			// in 1/imageAnimationSpeed seconds (a visible hitch every cycle).
			// Pin every frame of the bundle. Distinguishable from world textures
			// by numImageAnimations > 1 (a static world bundle has 0/1). Dark in
			// 7.15.4-a — no reader yet.
			if ( stage->bundle[0].numImageAnimations > 1 ) {
				int af;
				for ( af = 0; af < stage->bundle[0].numImageAnimations; af++ ) {
					if ( stage->bundle[0].image[af] != NULL )
						stage->bundle[0].image[af]->flags |= IMGFLAG_PINNED;
				}
			}
		} else if ( !Q_stricmp( token, "videoMap" ) ) {
			int handle;
			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'videoMap' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}
			handle = ri.CIN_PlayCinematic( token, 0, 0, 256, 256, ( CIN_loop | CIN_silent | CIN_shader ) );
			if ( handle != -1 ) {
				if ( !tr.scratchImage[handle] ) {
					tr.scratchImage[handle] = R_CreateImage( va( "*scratch%i", handle ), NULL, NULL, 256, 256,
															 IMGFLAG_CLAMPTOEDGE | IMGFLAG_RGB | IMGFLAG_NOSCALE );
				}
				stage->bundle[0].isVideoMap		= qtrue;
				stage->bundle[0].videoMapHandle = handle;
				stage->bundle[0].image[0]		= tr.scratchImage[handle];
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: could not load '%s' for 'videoMap' keyword in shader '%s'\n", token,
						shader.name );
			}
		}
		//
		// alphafunc <func>
		//
		else if ( !Q_stricmp( token, "alphaFunc" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'alphaFunc' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}

			atestBits = NameToAFunc( token );
		}
		//
		// depthFunc <func>
		//
		else if ( !Q_stricmp( token, "depthfunc" ) ) {
			token = COM_ParseExt( parser, text, qfalse );

			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameter for 'depthfunc' keyword in shader '%s'\n", shader.name );
				return qfalse;
			}

			if ( !Q_stricmp( token, "lequal" ) ) {
				depthFuncBits = 0;
			} else if ( !Q_stricmp( token, "equal" ) ) {
				depthFuncBits = GLS_DEPTHFUNC_EQUAL;
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown depthfunc '%s' in shader '%s'\n", token, shader.name );
				continue;
			}
		}
		//
		// detail
		//
		else if ( !Q_stricmp( token, "detail" ) ) {
			stage->isDetail = qtrue;
		}
		//
		// blendfunc <srcFactor> <dstFactor>
		// or blendfunc <add|filter|blend>
		//
		else if ( !Q_stricmp( token, "blendfunc" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parm for blendFunc in shader '%s'\n", shader.name );
				continue;
			}
			// check for "simple" blends first
			if ( !Q_stricmp( token, "add" ) ) {
				blendSrcBits = GLS_SRCBLEND_ONE;
				blendDstBits = GLS_DSTBLEND_ONE;
			} else if ( !Q_stricmp( token, "filter" ) ) {
				blendSrcBits = GLS_SRCBLEND_DST_COLOR;
				blendDstBits = GLS_DSTBLEND_ZERO;
			} else if ( !Q_stricmp( token, "blend" ) ) {
				blendSrcBits = GLS_SRCBLEND_SRC_ALPHA;
				blendDstBits = GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
			} else {
				// complex double blends
				blendSrcBits = NameToSrcBlendMode( token );

				token = COM_ParseExt( parser, text, qfalse );
				if ( token[0] == '\0' ) {
					R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parm for blendFunc in shader '%s'\n", shader.name );
					blendDstBits = GLS_DSTBLEND_ONE; // by default
					continue;
				}
				blendDstBits = NameToDstBlendMode( token );
			}

			// clear depth mask for blended surfaces
			if ( !depthMaskExplicit ) {
				depthMaskBits = 0;
			}

		}
		//
		// rgbGen
		//
		else if ( !Q_stricmp( token, "rgbGen" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameters for rgbGen in shader '%s'\n", shader.name );
				continue;
			}

			if ( !Q_stricmp( token, "wave" ) ) {
				ParseWaveForm( parser, text, &stage->bundle[0].rgbWave );
				stage->bundle[0].rgbGen = CGEN_WAVEFORM;
			} else if ( !Q_stricmp( token, "const" ) ) {
				vec3_t color;

				VectorClear( color );

				ParseVector( parser, text, 3, color );
				stage->bundle[0].constantColor.rgba[0] = 255 * color[0];
				stage->bundle[0].constantColor.rgba[1] = 255 * color[1];
				stage->bundle[0].constantColor.rgba[2] = 255 * color[2];

				stage->bundle[0].rgbGen = CGEN_CONST;
			} else if ( !Q_stricmp( token, "identity" ) ) {
				stage->bundle[0].rgbGen = CGEN_IDENTITY;
			} else if ( !Q_stricmp( token, "identityLighting" ) ) {
				stage->bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
			} else if ( !Q_stricmp( token, "entity" ) ) {
				stage->bundle[0].rgbGen = CGEN_ENTITY;
			} else if ( !Q_stricmp( token, "oneMinusEntity" ) ) {
				stage->bundle[0].rgbGen = CGEN_ONE_MINUS_ENTITY;
			} else if ( !Q_stricmp( token, "vertex" ) ) {
				stage->bundle[0].rgbGen = CGEN_VERTEX;
				if ( stage->bundle[0].alphaGen == AGEN_IDENTITY ) {
					stage->bundle[0].alphaGen = AGEN_VERTEX;
				}
			} else if ( !Q_stricmp( token, "exactVertex" ) ) {
				stage->bundle[0].rgbGen = CGEN_EXACT_VERTEX;
			} else if ( !Q_stricmp( token, "lightingDiffuse" ) ) {
				stage->bundle[0].rgbGen = CGEN_LIGHTING_DIFFUSE;
			} else if ( !Q_stricmp( token, "oneMinusVertex" ) ) {
				stage->bundle[0].rgbGen = CGEN_ONE_MINUS_VERTEX;
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown rgbGen parameter '%s' in shader '%s'\n", token, shader.name );
				continue;
			}
		}
		//
		// alphaGen
		//
		else if ( !Q_stricmp( token, "alphaGen" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parameters for alphaGen in shader '%s'\n", shader.name );
				continue;
			}

			if ( !Q_stricmp( token, "wave" ) ) {
				ParseWaveForm( parser, text, &stage->bundle[0].alphaWave );
				stage->bundle[0].alphaGen = AGEN_WAVEFORM;
			} else if ( !Q_stricmp( token, "const" ) ) {
				token								   = COM_ParseExt( parser, text, qfalse );
				stage->bundle[0].constantColor.rgba[3] = 255 * Q_atof( token );
				stage->bundle[0].alphaGen			   = AGEN_CONST;
			} else if ( !Q_stricmp( token, "identity" ) ) {
				stage->bundle[0].alphaGen = AGEN_IDENTITY;
			} else if ( !Q_stricmp( token, "entity" ) ) {
				stage->bundle[0].alphaGen = AGEN_ENTITY;
			} else if ( !Q_stricmp( token, "oneMinusEntity" ) ) {
				stage->bundle[0].alphaGen = AGEN_ONE_MINUS_ENTITY;
			} else if ( !Q_stricmp( token, "vertex" ) ) {
				stage->bundle[0].alphaGen = AGEN_VERTEX;
			} else if ( !Q_stricmp( token, "lightingSpecular" ) ) {
				stage->bundle[0].alphaGen = AGEN_LIGHTING_SPECULAR;
			} else if ( !Q_stricmp( token, "oneMinusVertex" ) ) {
				stage->bundle[0].alphaGen = AGEN_ONE_MINUS_VERTEX;
			} else if ( !Q_stricmp( token, "portal" ) ) {
				stage->bundle[0].alphaGen = AGEN_PORTAL;
				token					  = COM_ParseExt( parser, text, qfalse );
				if ( token[0] == 0 ) {
					shader.portalRange = 256;
					R_LOG( rch_shaders, SEV_WARN,
							"WARNING: missing range parameter for alphaGen portal in shader '%s', defaulting to 256\n",
							shader.name );
				} else {
					shader.portalRange = Q_atof( token );

					if ( shader.portalRange < 0.001f )
						shader.portalRangeR = 0.0f;
					else
						shader.portalRangeR = 1.0f / shader.portalRange;
				}
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown alphaGen parameter '%s' in shader '%s'\n", token, shader.name );
				continue;
			}
		}
		//
		// tcGen <function>
		//
		else if ( !Q_stricmp( token, "texgen" ) || !Q_stricmp( token, "tcGen" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing texgen parm in shader '%s'\n", shader.name );
				continue;
			}

			if ( !Q_stricmp( token, "environment" ) ) {
				const char *t		   = *text;
				stage->bundle[0].tcGen = TCGEN_ENVIRONMENT_MAPPED;
				token				   = COM_ParseExt( parser, text, qfalse );
				if ( Q_stricmp( token, "firstPerson" ) == 0 ) {
					stage->bundle[0].tcGen = TCGEN_ENVIRONMENT_MAPPED_FP;
				} else {
					*text = t; // rewind
				}
			} else if ( !Q_stricmp( token, "lightmap" ) ) {
				stage->bundle[0].tcGen = TCGEN_LIGHTMAP;
			} else if ( !Q_stricmp( token, "texture" ) || !Q_stricmp( token, "base" ) ) {
				stage->bundle[0].tcGen = TCGEN_TEXTURE;
			} else if ( !Q_stricmp( token, "vector" ) ) {
				ParseVector( parser, text, 3, stage->bundle[0].tcGenVectors[0] );
				ParseVector( parser, text, 3, stage->bundle[0].tcGenVectors[1] );

				stage->bundle[0].tcGen = TCGEN_VECTOR;
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown texgen parm in shader '%s'\n", shader.name );
			}
		}
		//
		// tcMod <type> <...>
		//
		else if ( !Q_stricmp( token, "tcMod" ) ) {
			QS_LOCAL( buffer, 1024 );

			while ( 1 ) {
				token = COM_ParseExt( parser, text, qfalse );
				if ( token[0] == 0 )
					break;
				QS_Append( &buffer, token );
				QS_AppendChar( &buffer, ' ' );
			}

			ParseTexMod( parser, QS_CStr( &buffer ), stage );

			continue;
		}
		//
		// depthmask
		//
		else if ( !Q_stricmp( token, "depthwrite" ) ) {
			depthMaskBits	  = GLS_DEPTHMASK_TRUE;
			depthMaskExplicit = qtrue;

			continue;
		} else if ( !Q_stricmp( token, "depthFragment" ) && s_extendedShader ) {
			stage->depthFragment = qtrue;
			continue;
		} else if ( !Q_stricmp( token, "dlight" ) && s_extendedShader ) {
			stage->bundle[0].dlight = 1;
		} else if ( !Q_stricmp( token, "zFadeBounds" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing first parameter for 'zFadeBounds' in shader '%s'\n", shader.name );
				continue;
			}
			stage->zFadeBounds[0] = Q_atof( token );
			token				  = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing second parameter for 'zFadeBounds' in shader '%s'\n", shader.name );
				continue;
			}
			stage->zFadeBounds[1] = Q_atof( token );
			continue;
		} else {
			R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown parameter '%s' in shader '%s'\n", token, shader.name );
			return qfalse;
		}
	}

	//
	// if cgen isn't explicitly specified, use either identity or identitylighting
	//
	if ( stage->bundle[0].rgbGen == CGEN_BAD ) {
		if ( blendSrcBits == 0 ||
			blendSrcBits == GLS_SRCBLEND_ONE ||
			blendSrcBits == GLS_SRCBLEND_SRC_ALPHA ) {
			stage->bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
		} else {
			stage->bundle[0].rgbGen = CGEN_IDENTITY;
		}
	}


	//
	// implicitly assume that a GL_ONE GL_ZERO blend mask disables blending
	//
	if ( ( blendSrcBits == GLS_SRCBLEND_ONE ) && ( blendDstBits == GLS_DSTBLEND_ZERO ) ) {
		blendDstBits = blendSrcBits = 0;
		depthMaskBits = GLS_DEPTHMASK_TRUE;
	}

	// decide which agens we can skip
	if ( stage->bundle[0].alphaGen == AGEN_IDENTITY ) {
		if ( stage->bundle[0].rgbGen == CGEN_IDENTITY || stage->bundle[0].rgbGen == CGEN_LIGHTING_DIFFUSE ) {
			stage->bundle[0].alphaGen = AGEN_SKIP;
		}
	}

	if ( depthMaskExplicit && shader.sort == SS_BAD ) {
		// fix decals on q3wcp18 and other maps
		if ( blendSrcBits == GLS_SRCBLEND_SRC_ALPHA && blendDstBits == GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA /*&& stage->rgbGen == CGEN_VERTEX*/ ) {
			if ( stage->bundle[0].alphaGen != AGEN_SKIP ) {
				// q3wcp18 @ "textures/ctf_unified/floor_decal_blue" : AGEN_VERTEX, CGEN_VERTEX
				// check for grates on tscabdm3
				if ( atestBits == 0 ) {
					depthMaskBits &= ~GLS_DEPTHMASK_TRUE;
				}
			} else {
				// skip for q3wcp14 jumppads and similar
				// q3wcp14 @ "textures/ctf_unified/bounce_blue" : AGEN_SKIP, CGEN_IDENTITY
			}
			shader.sort = shader.polygonOffset ? SS_DECAL : SS_OPAQUE + 0.01f;
		} else if ( blendSrcBits == GLS_SRCBLEND_ZERO && blendDstBits == GLS_DSTBLEND_ONE_MINUS_SRC_COLOR && stage->bundle[0].rgbGen == CGEN_EXACT_VERTEX ) {
			depthMaskBits &= ~GLS_DEPTHMASK_TRUE;
			shader.sort = SS_SEE_THROUGH;
		}
	}

	//
	// default texture coordinate generation
	//
	for ( i = 0; i < NUM_TEXTURE_BUNDLES; i++ ) {
		if ( stage->bundle[i].tcGen == TCGEN_BAD ) {
			if ( stage->bundle[i].lightmap != LIGHTMAP_INDEX_NONE ) {
				stage->bundle[i].tcGen = TCGEN_LIGHTMAP;
			} else {
				stage->bundle[i].tcGen = TCGEN_TEXTURE;
			}
		}
	}

	//
	// compute state bits
	//
	stage->stateBits = depthMaskBits |
		blendSrcBits | blendDstBits |
		atestBits |
		depthFuncBits;

	stage->active = qtrue;

	return qtrue;
}


/*
===============
ParseDeform

deformVertexes wave <spread> <waveform> <base> <amplitude> <phase> <frequency>
deformVertexes normal <frequency> <amplitude>
deformVertexes move <vector> <waveform> <base> <amplitude> <phase> <frequency>
deformVertexes bulge <bulgeWidth> <bulgeHeight> <bulgeSpeed>
deformVertexes autoSprite
deformVertexes autoSprite2
deformVertexes text[0-7]
===============
*/
static void ParseDeform( ComParser *parser, const char **text ) {
	const char	*token;
	deformStage_t	*ds;

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deform parm in shader '%s'\n", shader.name );
		return;
	}

	if ( shader.numDeforms == MAX_SHADER_DEFORMS ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: MAX_SHADER_DEFORMS in '%s'\n", shader.name );
		return;
	}

	ds = &shader.deforms[ shader.numDeforms ];
	shader.numDeforms++;

	if ( !Q_stricmp( token, "autosprite" ) ) {
		ds->deformation = DEFORM_AUTOSPRITE;
		return;
	}

	if ( !Q_stricmp( token, "autosprite2" ) ) {
		ds->deformation = DEFORM_AUTOSPRITE2;
		return;
	}

	if ( !Q_stricmpn( token, "text", 4 ) ) {
		int		n;

		n = token[4] - '0';
		if ( n < 0 || n > 7 ) {
			n = 0;
		}
		ds->deformation = DEFORM_TEXT0 + n;
		return;
	}

	if ( !Q_stricmp( token, "bulge" ) )	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes bulge parm in shader '%s'\n", shader.name );
			return;
		}
		ds->bulgeWidth = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes bulge parm in shader '%s'\n", shader.name );
			return;
		}
		ds->bulgeHeight = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes bulge parm in shader '%s'\n", shader.name );
			return;
		}
		ds->bulgeSpeed = Q_atof( token );

		ds->deformation = DEFORM_BULGE;
		return;
	}

	if ( !Q_stricmp( token, "wave" ) )
	{
		float f;
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes parm in shader '%s'\n", shader.name );
			return;
		}

		f = Q_atof( token );
		if ( f != 0.0f )
		{
			ds->deformationSpread = 1.0f / f;
		}
		else
		{
			ds->deformationSpread = 100.0f;
			R_LOG( rch_shaders, SEV_WARN, "WARNING: illegal div value of 0 in deformVertexes command for shader '%s'\n", shader.name );
		}

		ParseWaveForm( parser, text, &ds->deformationWave );
		ds->deformation = DEFORM_WAVE;
		return;
	}

	if ( !Q_stricmp( token, "normal" ) )
	{
		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes parm in shader '%s'\n", shader.name );
			return;
		}
		ds->deformationWave.amplitude = Q_atof( token );

		token = COM_ParseExt( parser, text, qfalse );
		if ( token[0] == 0 )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes parm in shader '%s'\n", shader.name );
			return;
		}
		ds->deformationWave.frequency = Q_atof( token );

		ds->deformation = DEFORM_NORMALS;
		return;
	}

	if ( !Q_stricmp( token, "move" ) ) {
		int		i;

		for ( i = 0 ; i < 3 ; i++ ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing deformVertexes parm in shader '%s'\n", shader.name );
				return;
			}
			ds->moveVector[i] = Q_atof( token );
		}

		ParseWaveForm( parser, text, &ds->deformationWave );
		ds->deformation = DEFORM_MOVE;
		return;
	}

	R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown deformVertexes subtype '%s' found in shader '%s'\n", token, shader.name );
}


/*
===============
ParseSkyParms

skyParms <outerbox> <cloudheight> <innerbox>
===============
*/
static void ParseSkyParms( ComParser *parser, const char **text ) {
	const char		*token;
	static const char	*suf[6] = {"rt", "bk", "lf", "ft", "up", "dn"};
	char		pathname[MAX_QPATH];
	int			i;
	imgFlags_t imgFlags = IMGFLAG_MIPMAP | IMGFLAG_PICMIP;

	if ( r_neatsky->integer ) {
		imgFlags = IMGFLAG_NONE;
	}

	// outerbox
	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: 'skyParms' missing parameter in shader '%s'\n", shader.name );
		return;
	}
	if ( strcmp( token, "-"  ) != 0 ) {
		for (i=0 ; i<6 ; i++) {
			Com_sprintf( pathname, sizeof(pathname), "%s_%s.tga"
				, token, suf[i] );
			shader.sky.outerbox[i] = R_FindImageFile( pathname, imgFlags | IMGFLAG_CLAMPTOEDGE );

			if ( !shader.sky.outerbox[i] ) {
				shader.sky.outerbox[i] = tr.defaultImage;
			} else {
				// Phase 7.15.4-a-follow class-C (Eser don't-thrash policy): a skybox
				// face is large and always-relevant — a player who looks away long
				// enough would let it go frameUsed-cold, and the LRU would evict it,
				// causing a re-stream hitch on look-back. Pin it so eviction never
				// picks it. Skip the tr.defaultImage fallback above (already class-A
				// pinned by its '*' name). Dark in 7.15.4-a — no reader yet.
				shader.sky.outerbox[i]->flags |= IMGFLAG_PINNED;
			}
		}
	}

	// cloudheight
	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: 'skyParms' missing parameter in shader '%s'\n", shader.name );
		return;
	}
	shader.sky.cloudHeight = Q_atof( token );
	if ( shader.sky.cloudHeight == 0.0 ) {
		shader.sky.cloudHeight = 512.0;
	}
	R_InitSkyTexCoords( shader.sky.cloudHeight );

	// innerbox
	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: 'skyParms' missing parameter in shader '%s'\n", shader.name );
		return;
	}
	if ( strcmp( token, "-"  ) != 0 ) {
		for (i=0 ; i<6 ; i++) {
			Com_sprintf( pathname, sizeof(pathname), "%s_%s.tga"
				, token, suf[i] );
			shader.sky.innerbox[i] = R_FindImageFile( pathname, imgFlags );
			if ( !shader.sky.innerbox[i] ) {
				shader.sky.innerbox[i] = tr.defaultImage;
			}
		}
	}

	shader.isSky = qtrue;
}


/*
=================
ParseSort
=================
*/
static void ParseSort( ComParser *parser, const char **text ) {
	const char	*token;

	token = COM_ParseExt( parser, text, qfalse );
	if ( token[0] == 0 ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: missing sort parameter in shader '%s'\n", shader.name );
		return;
	}

	if ( !Q_stricmp( token, "portal" ) ) {
		shader.sort = SS_PORTAL;
	} else if ( !Q_stricmp( token, "sky" ) ) {
		shader.sort = SS_ENVIRONMENT;
	} else if ( !Q_stricmp( token, "opaque" ) ) {
		shader.sort = SS_OPAQUE;
	} else if ( !Q_stricmp( token, "decal" ) ) {
		shader.sort = SS_DECAL;
	} else if ( !Q_stricmp( token, "seeThrough" ) ) {
		shader.sort = SS_SEE_THROUGH;
	} else if ( !Q_stricmp( token, "banner" ) ) {
		shader.sort = SS_BANNER;
	} else if ( !Q_stricmp( token, "additive" ) ) {
		shader.sort = SS_BLEND1;
	} else if ( !Q_stricmp( token, "nearest" ) ) {
		shader.sort = SS_NEAREST;
	} else if ( !Q_stricmp( token, "underwater" ) ) {
		shader.sort = SS_UNDERWATER;
	} else {
		shader.sort = Q_atof( token );
	}
}


// this table is also present in q3map

typedef struct {
	const char *name;
	int clearSolid, surfaceFlags, contents;
} infoParm_t;

static const infoParm_t infoParms[] = {
	// server relevant contents
	{"water",		1,	0,	CONTENTS_WATER },
	{"slime",		1,	0,	CONTENTS_SLIME },		// mildly damaging
	{"lava",		1,	0,	CONTENTS_LAVA },		// very damaging
	{"playerclip",	1,	0,	CONTENTS_PLAYERCLIP },
	{"monsterclip",	1,	0,	CONTENTS_MONSTERCLIP },
	{"nodrop",		1,	0,	CONTENTS_NODROP },		// don't drop items or leave bodies (death fog, lava, etc)
	{"nonsolid",	1,	SURF_NONSOLID,	0},						// clears the solid flag

	// utility relevant attributes
	{"origin",		1,	0,	CONTENTS_ORIGIN },		// center of rotating brushes
	{"trans",		0,	0,	CONTENTS_TRANSLUCENT },	// don't eat contained surfaces
	{"detail",		0,	0,	CONTENTS_DETAIL },		// don't include in structural bsp
	{"structural",	0,	0,	CONTENTS_STRUCTURAL },	// force into structural bsp even if trans
	{"areaportal",	1,	0,	CONTENTS_AREAPORTAL },	// divides areas
	{"clusterportal", 1,0,  CONTENTS_CLUSTERPORTAL },	// for bots
	{"donotenter",  1,  0,  CONTENTS_DONOTENTER },		// for bots

	{"fog",			1,	0,	CONTENTS_FOG},			// carves surfaces entering
	{"sky",			0,	SURF_SKY,		0 },		// emit light from an environment map
	{"lightfilter",	0,	SURF_LIGHTFILTER, 0 },		// filter light going through it
	{"alphashadow",	0,	SURF_ALPHASHADOW, 0 },		// test light on a per-pixel basis
	{"hint",		0,	SURF_HINT,		0 },		// use as a primary splitter

	// server attributes
	{"slick",		0,	SURF_SLICK,		0 },
	{"noimpact",	0,	SURF_NOIMPACT,	0 },		// don't make impact explosions or marks
	{"nomarks",		0,	SURF_NOMARKS,	0 },		// don't make impact marks, but still explode
	{"ladder",		0,	SURF_LADDER,	0 },
	{"nodamage",	0,	SURF_NODAMAGE,	0 },
	{"metalsteps",	0,	SURF_METALSTEPS,0 },
	{"flesh",		0,	SURF_FLESH,		0 },
	{"nosteps",		0,	SURF_NOSTEPS,	0 },

	// drawsurf attributes
	{"nodraw",		0,	SURF_NODRAW,	0 },	// don't generate a drawsurface (or a lightmap)
	{"pointlight",	0,	SURF_POINTLIGHT, 0 },	// sample lighting at vertexes
	{"nolightmap",	0,	SURF_NOLIGHTMAP,0 },	// don't generate a lightmap
	{"nodlight",	0,	SURF_NODLIGHT, 0 },		// don't ever add dynamic lights
	{"dust",		0,	SURF_DUST, 0}			// leave a dust trail when walking on this surface
};


/*
===============
ParseSurfaceParm

surfaceparm <name>
===============
*/
static void ParseSurfaceParm( ComParser *parser, const char **text ) {
	const char	*token;
	int		numInfoParms = ARRAY_LEN( infoParms );
	int		i;

	token = COM_ParseExt( parser, text, qfalse );
	for ( i = 0 ; i < numInfoParms ; i++ ) {
		if ( !Q_stricmp( token, infoParms[i].name ) ) {
			shader.surfaceFlags |= infoParms[i].surfaceFlags;
			shader.contentFlags |= infoParms[i].contents;
#if 0
			if ( infoParms[i].clearSolid ) {
				si->contents &= ~CONTENTS_SOLID;
			}
#endif
			break;
		}
	}
}


typedef enum {
	res_invalid = -1,
	res_false = 0,
	res_true = 1
} resultType;

typedef enum {
	brIF,
	brELIF,
	brELSE
} branchType;

typedef enum {
	maskOR,
	maskAND
} resultMask;


static void derefVariable( const char *name, char *buf, int size )
{
	if ( !Q_stricmp( name, "vid_width" ) ) {
		Com_sprintf( buf, size, "%i", glConfig.vidWidth );
		return;
	}
	if ( !Q_stricmp( name, "vid_height" ) ) {
		Com_sprintf( buf, size, "%i", glConfig.vidHeight );
		return;
	}
	ri.Cvar_VariableStringBuffer( name, buf, size );
}


/*
===============
ParseCondition

if ( $cvar|<integer value> [<condition> $cvar|<integer value> [ [ || .. ] && .. ] ] )
{ shader stage }
[ else
{ shader stage } ]
===============
*/
static qboolean ParseCondition( ComParser *parser, const char **text, resultType *res )
{
	char lval_str[ MAX_CVAR_VALUE_STRING ];
	char rval_str[ MAX_CVAR_VALUE_STRING ];
	tokenType_t lval_type;
	tokenType_t rval_type;
	const char *token;
	tokenType_t op;
	resultMask	rm;
	qboolean	str;
	int r, r0;

	r = 0;			// resulting value
	rm = maskOR;	// default mask

	for ( ;; )
	{
		rval_str[0] = '\0';
		rval_type = TK_GENERIC;

		// expect l-value at least
		token = COM_ParseComplex( parser, text, qfalse );
		if ( token[0] == '\0' ) {
			R_LOG( rch_shaders, SEV_WARN, "WARNING: expecting lvalue for condition in shader %s\n", shader.name );
			return qfalse;
		}

		Q_strncpyz( lval_str, token, sizeof( lval_str ) );
		lval_type = parser->tokentype;

		// get operator
		token = COM_ParseComplex( parser, text, qfalse );
		if ( parser->tokentype >= TK_EQ && parser->tokentype <= TK_LTE )
		{
			op = parser->tokentype;

			// expect r-value
			token = COM_ParseComplex( parser, text, qfalse );
			if ( token[0] == '\0' ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: expecting rvalue for condition in shader %s\n", shader.name );
				return qfalse;
			}

			Q_strncpyz( rval_str, token, sizeof( rval_str ) );
			rval_type = parser->tokentype;

			// read next token, expect '||', '&&' or ')', allow newlines
			/*token =*/ COM_ParseComplex( parser, text, qtrue );
		}
		else if ( parser->tokentype == TK_SCOPE_CLOSE || parser->tokentype == TK_OR || parser->tokentype == TK_AND )
		{
			// no r-value, assume 'not zero' comparison
			op = TK_NEQ;
		}
		else
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: unexpected operator '%s' for comparison in shader %s\n", token, shader.name );
			return qfalse;
		}

		str = qfalse;

		if ( lval_type == TK_QUOTED ) {
			str = qtrue;
		} else {
			// dereference l-value
			if ( lval_str[0] == '$' ) {
				derefVariable( lval_str + 1, lval_str, sizeof( lval_str ) );
			}
		}

		if ( rval_type == TK_QUOTED ) {
			str = qtrue;
		} else {
			// dereference r-value
			if ( rval_str[0] == '$' ) {
				derefVariable( rval_str + 1, rval_str, sizeof( rval_str ) );
			}
		}

		// evaluate expression
		if ( str ) {
			// string comparison
			switch ( op ) {
				case TK_EQ:  r0 = strcmp( lval_str, rval_str ) == 0; break;
				case TK_NEQ: r0 = strcmp( lval_str, rval_str ) != 0; break;
				case TK_GT:  r0 = strcmp( lval_str, rval_str ) >  0; break;
				case TK_GTE: r0 = strcmp( lval_str, rval_str ) >= 0; break;
				case TK_LT:  r0 = strcmp( lval_str, rval_str ) <  0; break;
				case TK_LTE: r0 = strcmp( lval_str, rval_str ) <= 0; break;
				default:     r0 = 0; break;
			}
		} else {
			// integer comparison
			int lval = atoi( lval_str );
			int rval = atoi( rval_str );
			switch ( op ) {
				case TK_EQ:  r0 = ( lval == rval ); break;
				case TK_NEQ: r0 = ( lval != rval ); break;
				case TK_GT:  r0 = ( lval >  rval ); break;
				case TK_GTE: r0 = ( lval >= rval ); break;
				case TK_LT:  r0 = ( lval <  rval ); break;
				case TK_LTE: r0 = ( lval <= rval ); break;
				default:     r0 = 0; break;
			}
		}

		if ( rm == maskOR )
			r |= r0;
		else
			r &= r0;

		if ( parser->tokentype == TK_OR ) {
			rm = maskOR;
			continue;
		}

		if ( parser->tokentype == TK_AND ) {
			rm = maskAND;
			continue;
		}

		if ( parser->tokentype != TK_SCOPE_CLOSE ) {
			R_LOG( rch_shaders, SEV_WARN, "WARNING: expecting ')' in shader %s\n", shader.name );
			return qfalse;
		}

		break;
	}

	if ( res )
		*res = r ? res_true : res_false;

	return qtrue;
}


/*
=================
FinishStage
=================
*/
static void FinishStage( shaderStage_t *stage )
{
	int i, n;

	if ( !tr.mergeLightmaps ) {
		return;
	}

	for ( i = 0; i < ARRAY_LEN( stage->bundle ); i++ ) {
		textureBundle_t *bundle = &stage->bundle[i];
		// offset lightmap coordinates
		if ( bundle->lightmap >= LIGHTMAP_INDEX_OFFSET ) {
			if ( bundle->tcGen == TCGEN_LIGHTMAP ) {
				texModInfo_t *tmi = &bundle->texMods[bundle->numTexMods];
				float x, y;
				const int lightmapIndex = R_GetLightmapCoords( bundle->lightmap - LIGHTMAP_INDEX_OFFSET, &x, &y );
				// rescale tcMod transform
				for ( n = 0; n < bundle->numTexMods; n++ ) {
					tmi = &bundle->texMods[n];
					if ( tmi->type == TMOD_TRANSFORM ) {
						tmi->translate[0] *= tr.lightmapScale[0];
						tmi->translate[1] *= tr.lightmapScale[1];
					}
				}
				bundle->image[0] = tr.lightmaps[lightmapIndex];
				tmi->type = TMOD_OFFSET;
				tmi->offset[0] = x - tr.lightmapOffset[0];
				tmi->offset[1] = y - tr.lightmapOffset[1];
				bundle->numTexMods++;
			}
			continue;
		}
		// adjust texture coordinates to map on proper lightmap
		if ( bundle->lightmap == LIGHTMAP_INDEX_SHADER ) {
			if ( bundle->tcGen != TCGEN_LIGHTMAP ) {
				texModInfo_t *tmi = &bundle->texMods[bundle->numTexMods];
				tmi->type = TMOD_SCALE_OFFSET;
				tmi->scale[0] = tr.lightmapScale[0];
				tmi->scale[1] = tr.lightmapScale[1];
				tmi->offset[0] = tr.lightmapOffset[0];
				tmi->offset[1] = tr.lightmapOffset[1];
				bundle->numTexMods++;
			} else {
				for ( n = 0; n < bundle->numTexMods; n++ ) {
					texModInfo_t *tmi = &bundle->texMods[n];
					if ( tmi->type == TMOD_TRANSFORM ) {
						tmi->translate[0] *= tr.lightmapScale[0];
						tmi->translate[1] *= tr.lightmapScale[1];
					} else {
						// TODO: correct other transformations?
					}
				}
			}
			continue;
		}
		// revert lightmap texcoord correction if needed
		if ( bundle->lightmap == LIGHTMAP_INDEX_NONE ) {
			if ( bundle->tcGen == TCGEN_LIGHTMAP && shader.lightmapIndex >= 0 ) {
				texModInfo_t *tmi;
				for ( n = bundle->numTexMods; n > 0; --n ) {
					bundle->texMods[n] = bundle->texMods[n - 1];
				}
				tmi = &bundle->texMods[0];
				tmi->type = TMOD_OFFSET_SCALE;
				tmi->offset[0] = -tr.lightmapOffset[0];
				tmi->offset[1] = -tr.lightmapOffset[1];
				tmi->scale[0] = 1.0f / tr.lightmapScale[0];
				tmi->scale[1] = 1.0f / tr.lightmapScale[1];
				bundle->numTexMods++;
			}
		}
	}
}


/*
=================
ParseShader

The current text pointer is at the explicit text definition of the
shader.  Parse it into the global shader variable.  Later functions
will optimize it.
=================
*/
static qboolean ParseShader( ComParser *parser, const char **text )
{
	resultType res;
	branchType branch;
	const char *token;
	int numStages;

	numStages = 0;

	s_extendedShader = (*text >= s_extensionOffset);

	token = COM_ParseExt( parser, text, qtrue );
	if ( token[0] != '{' )
	{
		R_LOG( rch_shaders, SEV_WARN, "WARNING: expecting '{', found '%s' instead in shader '%s'\n", token, shader.name );
		return qfalse;
	}

	res = res_invalid;

	while ( 1 )
	{
		//token = COM_ParseExt( parser, text, qtrue );
		token = COM_ParseComplex( parser, text, qtrue );
		if ( !token[0] )
		{
			R_LOG( rch_shaders, SEV_WARN, "WARNING: no concluding '}' in shader %s\n", shader.name );
			return qfalse;
		}
		// end of shader definition
		if ( token[0] == '}' )
		{
			break;
		}
		// stage definition
		if ( token[0] == '{' ) {
			if ( numStages >= MAX_SHADER_STAGES ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: too many stages in shader %s (max is %i)\n", shader.name,
						MAX_SHADER_STAGES );
				return qfalse;
			}

			if ( !ParseStage( parser, &stages[numStages], text ) ) {
				return qfalse;
			}

			FinishStage( &stages[numStages] );
			numStages++;
			continue;
		}
		// skip stuff that only the QuakeEdRadient needs
		if ( !Q_stricmpn( token, "qer", 3 ) ) {
			SkipRestOfLine( parser, text );
			continue;
		}
		// sun parms
		if ( !Q_stricmp( token, "q3map_sun" ) || !Q_stricmp( token, "q3map_sunExt" ) ) {
			float a, b;

			token		   = COM_ParseExt( parser, text, qfalse );
			tr.sunLight[0] = Q_atof( token );
			token		   = COM_ParseExt( parser, text, qfalse );
			tr.sunLight[1] = Q_atof( token );
			token		   = COM_ParseExt( parser, text, qfalse );
			tr.sunLight[2] = Q_atof( token );

			VectorNormalize( tr.sunLight );

			token = COM_ParseExt( parser, text, qfalse );
			a	  = Q_atof( token );
			VectorScale( tr.sunLight, a, tr.sunLight );

			token = COM_ParseExt( parser, text, qfalse );
			a	  = Q_atof( token );
			a	  = a / 180 * M_PI;

			token = COM_ParseExt( parser, text, qfalse );
			b	  = Q_atof( token );
			b	  = b / 180 * M_PI;

			tr.sunDirection[0] = cos( a ) * cos( b );
			tr.sunDirection[1] = sin( a ) * cos( b );
			tr.sunDirection[2] = sin( b );

			SkipRestOfLine( parser, text );
			continue;
		}
		if ( !Q_stricmp( token, "deformVertexes" ) ) {
			ParseDeform( parser, text );
			continue;
		}
		if ( !Q_stricmp( token, "tesssize" ) ) {
			SkipRestOfLine( parser, text );
			continue;
		}
		if ( !Q_stricmp( token, "clampTime" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] ) {
				shader.clampTime = Q_atof( token );
			}
		}
		// skip stuff that only the q3map needs
		else if ( !Q_stricmpn( token, "q3map", 5 ) ) {
			SkipRestOfLine( parser, text );
			continue;
		}
		// skip stuff that only q3map or the server needs
		else if ( !Q_stricmp( token, "surfaceParm" ) ) {
			ParseSurfaceParm( parser, text );
			continue;
		}
		// no mip maps
		else if ( !Q_stricmp( token, "nomipmaps" ) ) {
			shader.noMipMaps = 1;
			shader.noPicMip	 = 1;
			continue;
		}
		// no picmip adjustment
		else if ( !Q_stricmp( token, "nopicmip" ) ) {
			shader.noPicMip = 1;
			continue;
		} else if ( !Q_stricmp( token, "novlcollapse" ) && s_extendedShader ) {
			shader.noVLcollapse = 1;
			continue;
		}
		// polygonOffset
		else if ( !Q_stricmp( token, "polygonOffset" ) ) {
			shader.polygonOffset = qtrue;
			continue;
		}
		// entityMergable, allowing sprite surfaces from multiple entities
		// to be merged into one batch.  This is a savings for smoke
		// puffs and blood, but can't be used for anything where the
		// shader calcs (not the surface function) reference the entity color or scroll
		else if ( !Q_stricmp( token, "entityMergable" ) ) {
			shader.entityMergable = qtrue;
			continue;
		}
		// fogParms
		else if ( !Q_stricmp( token, "fogParms" ) ) {
			qboolean fogLineComplete = qfalse;

			if ( !ParseVector( parser, text, 3, shader.fogParms.color ) ) {
				return qfalse;
			}

			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing parm for 'fogParms' keyword in shader '%s'\n", shader.name );
				continue;
			}
			shader.fogParms.depthForOpaque = Q_atof( token );

			// Optional Spearmint fog type: linear / exp / exp2 [density] [farClip]
			token = COM_ParseExt( parser, text, qfalse );
			if ( !token[0] ) {
				/* COM_ParseExt already consumed the line break. Calling
				 * SkipRestOfLine here would discard the closing brace (or the
				 * first token of the next shader) and corrupt the remaining
				 * imported shader stream. */
				fogLineComplete = qtrue;
			} else if ( !isdigit( (unsigned char)token[0] ) ) {
				if ( !Q_stricmp( token, "linear" ) ) {
					shader.fogParms.type = FT_LINEAR;
				} else if ( !Q_stricmp( token, "exp" ) ) {
					shader.fogParms.type = FT_EXP;
				} else if ( !Q_stricmp( token, "exp2" ) ) {
					shader.fogParms.type = FT_EXP2;
				} else {
					shader.fogParms.type = FT_NONE;
				}
				token = COM_ParseExt( parser, text, qfalse );
				if ( token[0] ) {
					shader.fogParms.density = Q_atof( token );
					token					= COM_ParseExt( parser, text, qfalse );
					if ( token[0] ) {
						shader.fogParms.farClip = Q_atof( token );
					} else fogLineComplete = qtrue;
				}
				else fogLineComplete = qtrue;
			}

			// skip any old gradient directions
			if ( !fogLineComplete )
				SkipRestOfLine( parser, text );
			continue;
		}
		// portal
		else if ( !Q_stricmp( token, "portal" ) ) {
			shader.sort = SS_PORTAL;
			continue;
		}
		// skyparms <cloudheight> <outerbox> <innerbox>
		else if ( !Q_stricmp( token, "skyparms" ) ) {
			ParseSkyParms( parser, text );
			if ( r_neatsky->integer ) {
				shader.noPicMip	 = 1;
				shader.noMipMaps = 1;
			}
			continue;
		}
		// light <value> determines flaring in q3map, not needed here
		else if ( !Q_stricmp( token, "light" ) ) {
			COM_ParseExt( parser, text, qfalse );
			continue;
		}
		// cull <face>
		else if ( !Q_stricmp( token, "cull" ) ) {
			token = COM_ParseExt( parser, text, qfalse );
			if ( token[0] == 0 ) {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: missing cull parms in shader '%s'\n", shader.name );
				continue;
			}

			if ( !Q_stricmp( token, "none" ) || !Q_stricmp( token, "twosided" ) || !Q_stricmp( token, "disable" ) ) {
				shader.cullType = CT_TWO_SIDED;
			} else if ( !Q_stricmp( token, "back" ) || !Q_stricmp( token, "backside" ) ||
						!Q_stricmp( token, "backsided" ) ) {
				shader.cullType = CT_BACK_SIDED;
			} else {
				R_LOG( rch_shaders, SEV_WARN, "WARNING: invalid cull parm '%s' in shader '%s'\n", token, shader.name );
			}
			continue;
		}
		// sort
		else if ( !Q_stricmp( token, "sort" ) ) {
			ParseSort( parser, text );
			continue;
		}
		// conditional stage definition
		else if ( ( !Q_stricmp( token, "if" ) || !Q_stricmp( token, "else" ) || !Q_stricmp( token, "elif" ) ) &&
				  s_extendedShader ) {
			if ( Q_stricmp( token, "if" ) == 0 ) {
				branch = brIF;
			} else {
				if ( res == res_invalid ) {
					// we don't have any previous 'if' statements
					R_LOG( rch_shaders, SEV_WARN, "WARNING: unexpected '%s' in '%s'\n", token, shader.name );
					return qfalse;
				}
				if ( Q_stricmp( token, "else" ) == 0 )
					branch = brELSE;
				else
					branch = brELIF;
			}

			if ( branch != brELSE ) { // we can set/update result
				token = COM_ParseComplex( parser, text, qfalse );
				if ( parser->tokentype != TK_SCOPE_OPEN ) {
					R_LOG( rch_shaders, SEV_WARN, "WARNING: expecting '(' in '%s'\n", shader.name );
					return qfalse;
				}
				if ( !ParseCondition( parser, text, ( branch == brIF || res == res_true ) ? &res : NULL ) ) {
					R_LOG( rch_shaders, SEV_WARN, "WARNING: error parsing condition in '%s'\n", shader.name );
					return qfalse;
				}
			}

			if ( res == res_false ) {
				// skip next stage or keyword until newline
				token = COM_ParseExt( parser, text, qtrue );
				if ( token[0] == '{' )
					SkipBracedSection( parser, text, 1 /* depth */ );
				else
					SkipRestOfLine( parser, text );
			} else {
				// parse next tokens as usual
			}

			if ( branch == brELSE )
				res = res_invalid; // finalize branch
			else
				res ^= 1; // or toggle for possible "elif" / "else" statements

			continue;
		} else {
			R_LOG( rch_shaders, SEV_WARN, "WARNING: unknown general shader parameter '%s' in '%s'\n", token, shader.name );
			return qfalse;
		}
	}

	//
	// ignore shaders that don't have any stages, unless it is a sky or fog
	//
	if ( numStages == 0 && !shader.isSky && !(shader.contentFlags & CONTENTS_FOG ) ) {
		return qfalse;
	}

	shader.explicitlyDefined = qtrue;

	return qtrue;
}

/*
========================================================================================

SHADER OPTIMIZATION AND FOGGING

========================================================================================
*/

/*
===================
ComputeStageIteratorFunc

See if we can use on of the simple fastpath stage functions,
otherwise set to the generic stage function
===================
*/
static void ComputeStageIteratorFunc( void )
{
	//
	// see if this should go into the sky path
	//
	if ( shader.isSky )
	{
		shader.optimalStageIteratorFunc = RB_StageIteratorSky;
	}
	else
	{
		shader.optimalStageIteratorFunc = RB_StageIteratorGeneric;
	}
}


#define TEST
#define TEST_A

typedef struct {
	int		blendA;
	int		blendB;

	int		multitextureEnv;
	int		multitextureBlend;
} collapse_t;

static const collapse_t collapse[] = {
	{ 0, GLS_DSTBLEND_SRC_COLOR | GLS_SRCBLEND_ZERO,
		GL_MODULATE, 0 },

	{ 0, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR,
		GL_MODULATE, 0 },

	{ GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR,
		GL_MODULATE, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR },

	{ GLS_DSTBLEND_SRC_COLOR | GLS_SRCBLEND_ZERO, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR,
		GL_MODULATE, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR },

	{ GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR, GLS_DSTBLEND_SRC_COLOR | GLS_SRCBLEND_ZERO,
		GL_MODULATE, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR },

	{ GLS_DSTBLEND_SRC_COLOR | GLS_SRCBLEND_ZERO, GLS_DSTBLEND_SRC_COLOR | GLS_SRCBLEND_ZERO,
		GL_MODULATE, GLS_DSTBLEND_ZERO | GLS_SRCBLEND_DST_COLOR },

	{ 0, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE,
		GL_ADD, 0 },

	{ GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE,
		GL_ADD, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE },

	{ GLS_DSTBLEND_ONE | GLS_SRCBLEND_SRC_ALPHA, GLS_DSTBLEND_ONE | GLS_SRCBLEND_SRC_ALPHA,
		GL_BLEND_ALPHA, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE},

	{ GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA,
		GL_BLEND_ONE_MINUS_ALPHA, GLS_DSTBLEND_ONE | GLS_SRCBLEND_ONE},

	{ 0, GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA | GLS_SRCBLEND_SRC_ALPHA,
		GL_BLEND_MIX_ALPHA, 0},

	{ 0, GLS_DSTBLEND_SRC_ALPHA | GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA,
		GL_BLEND_MIX_ONE_MINUS_ALPHA, 0},

	{ 0, GLS_DSTBLEND_SRC_ALPHA | GLS_SRCBLEND_DST_COLOR,
		GL_BLEND_DST_COLOR_SRC_ALPHA, 0},

#if 0
	{ 0, GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA | GLS_SRCBLEND_SRC_ALPHA,
		GL_DECAL, 0 },
#endif
	{ -1 }
};


/*
================
CollapseMultitexture

Attempt to combine two stages into a single multitexture stage
FIXME: I think modulated add + modulated add collapses incorrectly
=================
*/
static int CollapseMultitexture( unsigned int st0bits, shaderStage_t *st0, shaderStage_t *st1, int num_stages ) {
	int abits, bbits;
	int i, mtEnv;
	textureBundle_t tmpBundle;
	qboolean nonIdenticalColors;
	qboolean swapLightmap;

#ifndef USE_VULKAN
	if ( !qglActiveTextureARB ) {
		return 0;
	}
#endif

	// make sure both stages are active
	if ( !st0->active || !st1->active ) {
		return 0;
	}

	if ( st0->depthFragment || (st0->stateBits & GLS_ATEST_BITS) ) {
		return 0;
	}

#ifndef USE_VULKAN
	// on voodoo2, don't combine different tmus
	if ( glConfig.driverType == GLDRV_VOODOO ) {
		if ( st0->bundle[0].image[0]->TMU ==
			 st1->bundle[0].image[0]->TMU ) {
			return 0;
		}
	}
#endif

	abits = st0bits; // st0->stateBits;
	bbits = st1->stateBits;

	// make sure that both stages have identical state other than blend modes
	if ( ( abits & ~( GLS_BLEND_BITS | GLS_DEPTHMASK_TRUE ) ) !=
		( bbits & ~( GLS_BLEND_BITS | GLS_DEPTHMASK_TRUE ) ) ) {
		return 0;
	}

	abits &= GLS_BLEND_BITS;
	bbits &= GLS_BLEND_BITS;

	// search for a valid multitexture blend function
	for ( i = 0; collapse[i].blendA != -1 ; i++ ) {
		if ( abits == collapse[i].blendA && bbits == collapse[i].blendB ) {
			break;
		}
	}

	// nothing found
	if ( collapse[i].blendA == -1 ) {
		return 0;
	}

	mtEnv = collapse[i].multitextureEnv;

	// GL_ADD is a separate extension
	if ( mtEnv == GL_ADD && !glConfig.textureEnvAddAvailable ) {
		return 0;
	}

#ifdef USE_VULKAN
	if ( mtEnv == GL_ADD && st0->bundle[0].rgbGen != CGEN_IDENTITY ) {
		mtEnv = GL_ADD_NONIDENTITY;
	}

	if ( st0->mtEnv && st0->mtEnv != mtEnv ) {
		// we don't support different blend modes in 3x mode, yet
		return 0;
	}
#else
	// an add collapse can only have identity colors
	if ( mtEnv == GL_ADD && st0->rgbGen != CGEN_IDENTITY ) {
		return 0;
	}
#endif

	nonIdenticalColors = qfalse;

	// make sure waveforms have identical parameters
	if ( ( st0->bundle[0].rgbGen != st1->bundle[0].rgbGen ) || ( st0->bundle[0].alphaGen != st1->bundle[0].alphaGen ) )
	{
		nonIdenticalColors = qtrue;
	}

	if ( st0->bundle[0].rgbGen == CGEN_WAVEFORM )
	{
		if ( memcmp( &st0->bundle[0].rgbWave, &st1->bundle[0].rgbWave, sizeof( stages[0].bundle[0].rgbWave )  ) != 0 )
		{
			nonIdenticalColors = qtrue;
		}
	}

	if ( st0->bundle[0].alphaGen == AGEN_WAVEFORM )
	{
		if ( memcmp( &st0->bundle[0].alphaWave, &st1->bundle[0].alphaWave, sizeof( stages[0].bundle[0].alphaWave )  ) != 0 )
		{
			nonIdenticalColors = qtrue;
		}
	}

	if ( nonIdenticalColors )
	{
#ifdef USE_VULKAN
		switch ( mtEnv )
		{
			case GL_ADD:
			case GL_ADD_NONIDENTITY: mtEnv = GL_BLEND_ADD; break;
			case GL_MODULATE: mtEnv = GL_BLEND_MODULATE; break;
		}
#else
		return 0;
#endif
	}

	switch ( mtEnv ) {
		case GL_MODULATE:
		case GL_ADD:
			swapLightmap = qtrue;
			break;
		default:
			swapLightmap = qfalse;
			break;
	}

	// make sure that lightmaps are in bundle 1
	if ( swapLightmap && st0->bundle[0].lightmap != LIGHTMAP_INDEX_NONE && !st0->mtEnv )
	{
		tmpBundle = st0->bundle[0];
		st0->bundle[0] = st1->bundle[0];
		st0->bundle[1] = tmpBundle;
	}
	else
	{
#ifdef USE_VULKAN
		if ( st0->mtEnv )
			st0->bundle[2] = st1->bundle[0]; // add to third bundle
		else
#endif
			st0->bundle[1] = st1->bundle[0];
	}

#ifdef USE_VULKAN
	if ( st0->mtEnv )
	{
		st0->mtEnv3 = mtEnv;
	}
	else
#endif
	{
		// set the new blend state bits
		st0->stateBits &= ~GLS_BLEND_BITS;
		st0->stateBits |= collapse[i].multitextureBlend;

		st0->mtEnv = mtEnv;
		shader.multitextureEnv = qtrue;
	}

	st0->numTexBundles++;

	//
	// move down subsequent shaders
	//
	if ( num_stages > 2 )
	{
		memmove( st1, st1+1, sizeof( stages[0] ) * ( num_stages - 2 ) );
	}

	memset( st0 + num_stages - 1, 0, sizeof( stages[0] ) );

#ifdef USE_VULKAN
	if ( vk.maxBoundDescriptorSets >= 8 && num_stages >= 3 && !st0->mtEnv3 )
	{
		if ( mtEnv == GL_BLEND_ONE_MINUS_ALPHA || mtEnv == GL_BLEND_ALPHA || mtEnv == GL_BLEND_MIX_ALPHA || mtEnv == GL_BLEND_MIX_ONE_MINUS_ALPHA || mtEnv == GL_BLEND_DST_COLOR_SRC_ALPHA )
		{
			// pass original state bits so recursive detection will work for these shaders
			return 1 + CollapseMultitexture( st0bits, st0, st1, num_stages - 1 );
		}
		if ( abits == 0 )
		{
			return 1 + CollapseMultitexture( st0->stateBits, st0, st1, num_stages - 1 );
		}
	}
#endif

	return 1;
}


#ifdef USE_PMLIGHT

static int tcmodWeight2( const shaderStage_t* st )
{
	for ( int i = 0; i < st->bundle[0].numTexMods; i++ ) {
		switch ( st->bundle[0].texMods[i].type ) {
		case TMOD_NONE:
		case TMOD_SCALE:
		case TMOD_TRANSFORM:
		case TMOD_OFFSET:
		case TMOD_SCALE_OFFSET:
		case TMOD_OFFSET_SCALE:
			break;
		default:
			return 0;
		}
	}
	return 1;
}


/*
====================
FindLightingStage

Find proper stage for dlight pass.
Perform it before multitexture collapse for simplification and to preserve all info (e.g. isDetail)

Key complex shaders to validate/check:
[q3dm0]
* textures/base_wall/comp3 -> stage #3
[arena17]
* textures/sfx/diamond2cjumppad -> stage #0
* textures/sfx/launchpad_diamond -> stage #1
* textures/base_floor/diamond2c_ow -> stage #1
[q3wcp17]
* textures/scanctf2/bounce_white -> stage #0
[q3wcp18]
* textures/ctf_unified/weapfloor_* -> stage #1
[q3w8]
* textures/ctf_cas_v/bounce_red_v -> stage #0
[lun3dm5]
* textures/lun3dm5/c_crete6gs -> stage #1
* textures/lun3dm5/c_crete6j -> stage #4
[pom]
* textures/sockter/ter_mossgravel -> stage #1
[simpsons_q3]
* textures/simpsons/generic_white -> stage #0 (lightmap)

====================
*/
static void FindLightingStage( const int stage ) {
	int i, selected, lightmap, whiteImage;

	for ( i = 0; i < stage; i++ ) {
		if ( stages[i].bundle[0].image[0] == NULL ) {
			continue; // sanity check
		}
		if ( stages[i].bundle[0].dlight ) {
			shader.lightingStage = i;
			return; // already defined via 'dlight' keyword
		}
	}

	if ( shader.isSky || (shader.surfaceFlags & (SURF_NODLIGHT | SURF_SKY)) /* || shader.sort == SS_ENVIRONMENT || shader.sort >= SS_FOG */ ) {
		return;
	}

	selected = -2;
	lightmap = -2;
	whiteImage = -1;
	for ( i = 0; i < stage; i++ ) {
		const shaderStage_t *st = &stages[i];
		const textureBundle_t *b = &st->bundle[0];
		if ( !st->active ) {
			break;
		}
		if ( b->lightmap != LIGHTMAP_INDEX_NONE ) {
			// 1. prefer stages near lightmap
			if ( selected == i - 1 ) {
				break;
			}
			lightmap = i;
			continue;
		}
		if ( b->tcGen != TCGEN_TEXTURE ) {
			continue;
		}
		if ( b->image[0] == tr.whiteImage ) {
			if ( whiteImage < 0 ) {
				whiteImage = i;
			}
			continue;
		}
		if ( selected >= 0 ) {
			// 2. skip detail textures
			if ( st->isDetail ) {
				continue;
			}
			// 3. prefer non-animated stages
			if ( stages[selected].bundle[0].numImageAnimations < b->numImageAnimations ) {
				continue;
			}
			// 4. prefer static tcgens
			if ( tcmodWeight2( &stages[selected] ) > tcmodWeight2( st ) ) {
				continue;
			}
			// 5. special case for lun3dm5 crete6gs stage #2
			if ( ( st->stateBits & GLS_BLEND_BITS ) == ( GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_SRC_COLOR ) ) {
				if ( ( stages[selected].stateBits & GLS_BLEND_BITS ) == ( GLS_SRCBLEND_ONE | GLS_DSTBLEND_SRC_ALPHA ) ) {
					continue;
				}
			}
			// 6. special case for q3w8 bounce_red_v/bounce_blue_v
			if ( ( st->stateBits == ( GLS_SRCBLEND_ONE | GLS_DSTBLEND_ONE ) ) ) {
				if ( stages[selected].stateBits == ( GLS_DEPTHMASK_TRUE | GLS_ATEST_GE_80 ) ) {
					break;
				}
			}
		}
		selected = i;
		// 1. prefer stages near lightmap
		if ( i == lightmap + 1 ) {
			break;
		}
	}

	// 7. special case for simpsons_q3 textures/simpsons/generic_white - use the only available lighmap
	if ( selected < 0 /*&& whiteImage >= 0*/ && lightmap >= 0 ) {
		selected = lightmap;
	}

	if ( selected >= 0 ) {
		shader.lightingStage = selected;
		stages[selected].bundle[0].dlight = 1;
	}
}


/*
====================
FindLightingStage

Set shader.lightingStage and shader.lightingBundle depending from marked .dlight field
====================
*/
static void FindLightingBundle( void )
{
	int i, n;

	if ( shader.lightingStage < 0 ) {
		return;
	}

	shader.lightingStage = -1;

	// allow dynamic lights on transparent surfaces (SS_BLEND*, SS_DECAL,
	// SS_BANNER, SS_UNDERWATER, etc.) but not on the fog pass itself or
	// the sky box - the fog pass has no diffuse stage to light
	if ( shader.isSky || (shader.surfaceFlags & SURF_SKY) || shader.sort == SS_ENVIRONMENT || shader.sort == SS_FOG ) {
		return;
	}

	for ( i = 0; i < shader.numUnfoggedPasses; i++ ) {
		const shaderStage_t* st = &stages[i];
		if ( !st->active ) {
			break;
		}
		for ( n = 0; n < st->numTexBundles; n++ ) {
			if ( st->bundle[n].dlight ) {
				shader.lightingStage = i;
				shader.lightingBundle = n;
			}
		}
	}
}
#endif // USE_PMLIGHT


/*
=============
FixRenderCommandList
https://zerowing.idsoftware.com/bugzilla/show_bug.cgi?id=493
Arnout: this is a nasty issue. Shaders can be registered after drawsurfaces are generated
but before the frame is rendered. This will, for the duration of one frame, cause drawsurfaces
to be rendered with bad shaders. To fix this, need to go through all render commands and fix
sortedIndex.
==============
*/
static void FixRenderCommandList( int newShader ) {
	renderCommandList_t	*cmdList = &backEndData->commands;

	if ( cmdList ) {
		const void *curCmd = cmdList->cmds;

		*( (int *)( cmdList->cmds + cmdList->used ) ) = RC_END_OF_LIST;

		while ( 1 ) {
			curCmd = PADP(curCmd, sizeof(void *));

			switch ( *(const int *)curCmd ) {
			case RC_SET_COLOR:
				{
				const setColorCommand_t *sc_cmd = (const setColorCommand_t *)curCmd;
				curCmd = (const void *)(sc_cmd + 1);
				break;
				}
			case RC_STRETCH_PIC:
			case RC_STRETCH_PIC_OVERLAY:	// same struct — advance identically
				{
				const stretchPicCommand_t *sp_cmd = (const stretchPicCommand_t *)curCmd;
				curCmd = (const void *)(sp_cmd + 1);
				break;
				}
			case RC_DRAW_LINE:
				{
				const drawLineCommand_t *dl_cmd = (const drawLineCommand_t *)curCmd;
				curCmd = (const void *)(dl_cmd + 1);
				break;
				}
			case RC_DRAW_SURFS:
				{
				drawSurf_t	*drawSurf;
				int			fogNum;
				int			entityNum;
				int			dlightMap;
				int			sortedIndex;
				const drawSurfsCommand_t *ds_cmd =  (const drawSurfsCommand_t *)curCmd;

				drawSurf = ds_cmd->drawSurfs;
				for ( int i = 0; i < ds_cmd->numDrawSurfs; i++, drawSurf++ ) {
					entityNum = ( drawSurf->sort >> QSORT_REFENTITYNUM_SHIFT ) & REFENTITYNUM_MASK;
					fogNum = ( drawSurf->sort >> QSORT_FOGNUM_SHIFT ) & FOGNUM_MASK;
					dlightMap = drawSurf->sort & DLIGHT_MASK;
					sortedIndex = (( drawSurf->sort >> QSORT_SHADERNUM_SHIFT ) & SHADERNUM_MASK);
					if ( sortedIndex >= newShader ) {
						/* SortNewShader has already shifted every old shader at and
						 * after the insertion point by exactly one slot. Do not resolve
						 * the stale key through the already-shifted table: that selects
						 * the preceding shader for this frame. */
						sortedIndex++;
						drawSurf->sort = (sortedIndex << QSORT_SHADERNUM_SHIFT) | (entityNum << QSORT_REFENTITYNUM_SHIFT) | ( fogNum << QSORT_FOGNUM_SHIFT ) | (int)dlightMap;
					}
				}
				curCmd = (const void *)(ds_cmd + 1);
				break;
				}
			case RC_DRAW_BUFFER:
				{
				const drawBufferCommand_t *db_cmd = (const drawBufferCommand_t *)curCmd;
				curCmd = (const void *)(db_cmd + 1);
				break;
				}
			case RC_SWAP_BUFFERS:
				{
				const swapBuffersCommand_t *sb_cmd = (const swapBuffersCommand_t *)curCmd;
				curCmd = (const void *)(sb_cmd + 1);
				break;
				}
			case RC_FINISHBLOOM:
				{
				const finishBloomCommand_t *fb_cmd = (const finishBloomCommand_t *)curCmd;
				curCmd = (const void *)(fb_cmd + 1);
				break;
				}
			case RC_COLORMASK:
				{
				const colorMaskCommand_t *cm_cmd = (const colorMaskCommand_t *)curCmd;
				curCmd = (const void *)(cm_cmd + 1);
				break;
				}
			case RC_CLEARDEPTH:
				{
				const clearDepthCommand_t *cd_cmd = (const clearDepthCommand_t *)curCmd;
				curCmd = (const void *)(cd_cmd + 1);
				break;
				}
			case RC_CLEARCOLOR:
				{
				const clearColorCommand_t *cc_cmd = (const clearColorCommand_t *)curCmd;
				curCmd = (const void *)(cc_cmd + 1);
				break;
				}
			case RC_SET_MSDF_OUTLINE:
				{
				const setMsdfOutlineCommand_t *oc_cmd = (const setMsdfOutlineCommand_t *)curCmd;
				curCmd = (const void *)(oc_cmd + 1);
				break;
				}
			case RC_END_OF_LIST:
			default:
				return;
			}
		}
	}
}


static qboolean EqualACgen( const shaderStage_t *st1, const shaderStage_t *st2 )
{
	if ( st1 == NULL || st2 == NULL ) {
		return qfalse;
	}

	if ( st1->bundle[0].adjustColorsForFog != st2->bundle[0].adjustColorsForFog ) {
		return qfalse;
	}

	return qtrue;
}


static qboolean EqualRGBgen( const shaderStage_t *st1, const shaderStage_t *st2 )
{
	if ( st1 == NULL || st2 == NULL ) {
		return qfalse;
	}

	if ( st1->bundle[0].rgbGen != st2->bundle[0].rgbGen || st1->active != st2->active ) {
		return qfalse;
	}

	if ( st1->bundle[0].rgbGen == CGEN_CONST ) {
		if ( st1->bundle[0].constantColor.u32 != st2->bundle[0].constantColor.u32 ) {
			return qfalse;
		}
	}

	if ( st1->bundle[0].rgbGen == CGEN_WAVEFORM ) {
		if ( memcmp( &st1->bundle[0].rgbWave, &st2->bundle[0].rgbWave, sizeof( st1->bundle[0].rgbWave ) ) != 0 ) {
			return qfalse;
		}
	}

	if ( st1->bundle[0].alphaGen != st2->bundle[0].alphaGen ) {
		return qfalse;
	}

	if ( st1->bundle[0].alphaGen == AGEN_CONST ) {
		if ( st1->bundle[0].rgbGen != CGEN_CONST ) {
			if ( st1->bundle[0].constantColor.rgba[3] != st2->bundle[0].constantColor.rgba[3] ) {
				return qfalse;
			}
		}
	}

	if ( st1->bundle[0].alphaGen == AGEN_WAVEFORM ) {
		if ( memcmp( &st1->bundle[0].alphaWave, &st2->bundle[0].alphaWave, sizeof( st1->bundle[0].alphaWave ) ) != 0 ) {
			return qfalse;
		}
	}

	return qtrue;
}


static qboolean EqualTCgen( int bundle, const shaderStage_t *st1, const shaderStage_t *st2 )
{
	const textureBundle_t *b1, *b2;
	int tm;

	if ( st1 == NULL || st2 == NULL )
		return qfalse;

	if ( st1->active != st2->active )
		return qfalse;

	b1 = &st1->bundle[ bundle ];
	b2 = &st2->bundle[ bundle ];

	if ( b1->tcGen != b2->tcGen ) {
		return qfalse;
	}

	if ( b1->tcGen == TCGEN_VECTOR ) {
		if ( memcmp( b1->tcGenVectors, b2->tcGenVectors, sizeof( b1->tcGenVectors ) ) != 0 ) {
			return qfalse;
		}
	}

	//if ( b1->tcGen == TCGEN_ENVIRONMENT_MAPPED_FP ) {
	//	if ( b1->isScreenMap != b2->isScreenMap ) {
	//		return qfalse;
	//	}
	//}

	//if ( b1->tcGen != TCGEN_LIGHTMAP && b1->lightmap != b2->lightmap && r_mergeLightmaps->integer ) {
	//	return qfalse;
	//}

	if ( b1->numTexMods != b2->numTexMods ) {
		return qfalse;
	}

	for ( tm = 0; tm < b1->numTexMods; tm++ ) {
		const texModInfo_t *tm1 = &b1->texMods[ tm ];
		const texModInfo_t *tm2 = &b2->texMods[ tm ];

		if ( tm1->type != tm2->type ) {
			return qfalse;
		}

		if ( tm1->type == TMOD_TURBULENT || tm1->type == TMOD_STRETCH ) {
			if ( memcmp( &tm1->wave, &tm2->wave, sizeof( tm1->wave ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_SCROLL ) {
			if ( memcmp( tm1->scroll, tm2->scroll, sizeof( tm1->scroll ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_SCALE ) {
			if ( memcmp( tm1->scale, tm2->scale, sizeof( tm1->scale ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_OFFSET ) {
			if ( memcmp( tm1->offset, tm2->offset, sizeof( tm1->offset ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_SCALE_OFFSET ) {
			if ( memcmp( tm1->scale, tm2->scale, sizeof( tm1->scale ) ) != 0 ) {
				return qfalse;
			}
			if ( memcmp( tm1->offset, tm2->offset, sizeof( tm1->offset ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_TRANSFORM ) {
			if ( memcmp( tm1->matrix, tm2->matrix, sizeof( tm1->matrix ) ) != 0 ) {
				return qfalse;
			}
			if ( memcmp( tm1->translate, tm2->translate, sizeof( tm1->translate ) ) != 0 ) {
				return qfalse;
			}
			continue;
		}

		if ( tm1->type == TMOD_ROTATE && tm1->rotateSpeed != tm2->rotateSpeed ) {
			return qfalse;
		}
	}

	return qtrue;
}


/*
==============
SortNewShader

Positions the most recently created shader in the tr.sortedShaders[]
array so that the shader->sort key is sorted relative to the other
shaders.

Sets shader->sortedIndex
==============
*/
// returns positive if 'a' should sort after 'b', negative if before, zero if equal
// transparent surfaces ("classes" such as sprites, beams, decals) need stable
// per-class ordering so they always render in the same relative order across
// map loads regardless of shader registration order
static int R_CompareShadersForSort( const shader_t *a, const shader_t *b )
{
	if ( a->sort < b->sort ) return -1;
	if ( a->sort > b->sort ) return 1;
	if ( a->polygonOffset != b->polygonOffset )
		return (int)a->polygonOffset - (int)b->polygonOffset;
	return (int)a->cullType - (int)b->cullType;
}

static void SortNewShader( void ) {
	int		i;
	shader_t	*newShader;

	newShader = tr.shaders[ tr.numShaders - 1 ];

	for ( i = tr.numShaders - 2 ; i >= 0 ; i-- ) {
		if ( R_CompareShadersForSort( tr.sortedShaders[ i ], newShader ) <= 0 ) {
			break;
		}
		tr.sortedShaders[i+1] = tr.sortedShaders[i];
		tr.sortedShaders[i+1]->sortedIndex++;
	}

	// Arnout: fix rendercommandlist
	// https://zerowing.idsoftware.com/bugzilla/show_bug.cgi?id=493
	FixRenderCommandList( i+1 );

	newShader->sortedIndex = i+1;
	tr.sortedShaders[i+1] = newShader;
}


/*
====================
GeneratePermanentShader
====================
*/
static shader_t *GeneratePermanentShader( void ) {
	shader_t	*newShader;
	int			i, b;
	int			size, hash;

	if ( tr.numShaders >= MAX_SHADERS ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: GeneratePermanentShader - MAX_SHADERS hit\n");
		return tr.defaultShader;
	}

	newShader = ri.RegistrationAlloc( sizeof( shader_t ) );

	*newShader = shader;

	tr.shaders[ tr.numShaders ] = newShader;
	newShader->index = tr.numShaders;

	tr.sortedShaders[ tr.numShaders ] = newShader;
	newShader->sortedIndex = tr.numShaders;

	tr.numShaders++;

	for ( i = 0 ; i < newShader->numUnfoggedPasses ; i++ ) {
		if ( !stages[i].active ) {
			break;
		}
		newShader->stages[i] = ri.RegistrationAlloc( sizeof( stages[i] ) );
		*newShader->stages[i] = stages[i];

		for ( b = 0 ; b < NUM_TEXTURE_BUNDLES ; b++ ) {
			size = newShader->stages[i]->bundle[b].numTexMods * sizeof( texModInfo_t );
			if ( size ) {
				newShader->stages[i]->bundle[b].texMods = ri.RegistrationAlloc( size );
				memcpy( newShader->stages[i]->bundle[b].texMods, stages[i].bundle[b].texMods, size );
			}
		}
	}

	SortNewShader();

	hash = generateHashValue(newShader->name, FILE_HASH_SIZE);
	newShader->next = hashTable[hash];
	hashTable[hash] = newShader;

	return newShader;
}


/*
=================
VertexLightingCollapse

If vertex lighting is enabled, only render a single
pass, trying to guess which is the correct one to best approximate
what it is supposed to look like.
=================
*/
static void VertexLightingCollapse( void ) {
	int		stage;
	shaderStage_t	*bestStage;
	int		bestImageRank;
	int		rank;
	qboolean vertexColors;

	// if we aren't opaque, just use the first pass
	if ( shader.sort == SS_OPAQUE ) {

		// pick the best texture for the single pass
		bestStage = &stages[0];
		bestImageRank = -999999;
		vertexColors = qfalse;

		for ( stage = 0; stage < MAX_SHADER_STAGES; stage++ ) {
			shaderStage_t *pStage = &stages[stage];

			if ( !pStage->active ) {
				break;
			}
			rank = 0;

			if ( pStage->bundle[0].lightmap != LIGHTMAP_INDEX_NONE ) {
				rank -= 100;
			}
			if ( pStage->bundle[0].tcGen != TCGEN_TEXTURE ) {
				rank -= 5;
			}
			if ( pStage->bundle[0].numTexMods ) {
				rank -= 5;
			}
			if ( pStage->bundle[0].rgbGen != CGEN_IDENTITY && pStage->bundle[0].rgbGen != CGEN_IDENTITY_LIGHTING ) {
				rank -= 3;
			}

			if ( rank > bestImageRank  ) {
				bestImageRank = rank;
				bestStage = pStage;
			}

			// detect missing vertex colors on ojfc-17 for green/dark pink flags
			if ( pStage->bundle[0].rgbGen != CGEN_IDENTITY || pStage->bundle[0].tcGen == TCGEN_LIGHTMAP || pStage->stateBits & GLS_ATEST_BITS ) {
				vertexColors = qtrue;
			}
		}

		stages[0].bundle[0] = bestStage->bundle[0];
		stages[0].stateBits &= ~( GLS_DSTBLEND_BITS | GLS_SRCBLEND_BITS );
		stages[0].stateBits |= GLS_DEPTHMASK_TRUE;
		if ( shader.lightmapIndex == LIGHTMAP_NONE ) {
			stages[0].bundle[0].rgbGen = CGEN_LIGHTING_DIFFUSE;
		} else {
			if ( vertexColors ) {
				stages[0].bundle[0].rgbGen = CGEN_EXACT_VERTEX;
			} else {
				stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
			}
		}
		stages[0].bundle[0].alphaGen = AGEN_SKIP;
	} else {
		// don't use a lightmap (tesla coils)
		if ( stages[0].bundle[0].lightmap != LIGHTMAP_INDEX_NONE ) {
			stages[0] = stages[1];
		}

		// if we were in a cross-fade cgen, hack it to normal
		if ( stages[0].bundle[0].rgbGen == CGEN_ONE_MINUS_ENTITY || stages[1].bundle[0].rgbGen == CGEN_ONE_MINUS_ENTITY ) {
			stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
		}
		if ( ( stages[0].bundle[0].rgbGen == CGEN_WAVEFORM && stages[0].bundle[0].rgbWave.func == GF_SAWTOOTH )
			&& ( stages[1].bundle[0].rgbGen == CGEN_WAVEFORM && stages[1].bundle[0].rgbWave.func == GF_INVERSE_SAWTOOTH ) ) {
			stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
		}
		if ( ( stages[0].bundle[0].rgbGen == CGEN_WAVEFORM && stages[0].bundle[0].rgbWave.func == GF_INVERSE_SAWTOOTH )
			&& ( stages[1].bundle[0].rgbGen == CGEN_WAVEFORM && stages[1].bundle[0].rgbWave.func == GF_SAWTOOTH ) ) {
			stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
		}
	}

	for ( stage = 1; stage < MAX_SHADER_STAGES; stage++ ) {
		shaderStage_t *pStage = &stages[stage];

		if ( !pStage->active ) {
			break;
		}

		memset( pStage, 0, sizeof( *pStage ) );
	}
}


/*
===============
InitShader
===============
*/
static void InitShader( const char *name, int lightmapIndex ) {
	// clear the global shader
	memset( &shader, 0, sizeof( shader ) );
	memset( &stages, 0, sizeof( stages ) );

	Q_strncpyz( shader.name, name, sizeof( shader.name ) );
	shader.lightmapIndex = lightmapIndex;

	// we need to know original (unmodified) lightmap index
	// because shader search functions expects this
	// otherwise they will fail and cause massive duplication
	shader.lightmapSearchIndex = shader.lightmapIndex;

	for ( int i = 0 ; i < MAX_SHADER_STAGES ; i++ ) {
		stages[i].bundle[0].texMods = texMods[i];
	}

#ifdef USE_PMLIGHT
	shader.lightingBundle = 0;
	shader.lightingStage = -1;
#endif
}


static void DetectNeeds( void )
{
	int i, n;

	for ( i = 0; i < MAX_SHADER_STAGES; i++ )
	{
		if ( !stages[i].active )
			break;

		for ( n = 0; n < NUM_TEXTURE_BUNDLES; n++ ) {
			const texCoordGen_t t = stages[i].bundle[n].tcGen;
			if ( t == TCGEN_LIGHTMAP )
			{
				shader.needsST2 = qtrue;
			}
			if ( t == TCGEN_ENVIRONMENT_MAPPED || t == TCGEN_ENVIRONMENT_MAPPED_FP )
			{
				shader.needsNormal = qtrue;
			}
			if ( stages[i].bundle[n].alphaGen == AGEN_LIGHTING_SPECULAR || stages[i].bundle[n].rgbGen == CGEN_LIGHTING_DIFFUSE )
			{
				shader.needsNormal = qtrue;
			}
		}
#if 0
		t1 = stages[i].bundle[0].tcGen;
		t2 = stages[i].bundle[1].tcGen;

		if ( t1 == TCGEN_LIGHTMAP || t2 == TCGEN_LIGHTMAP )
		{
			shader.needsST2 = qtrue;
		}
		if ( t1 == TCGEN_ENVIRONMENT_MAPPED || t1 == TCGEN_ENVIRONMENT_MAPPED_FP )
		{
			shader.needsNormal = qtrue;
		}
		if ( t2 == TCGEN_ENVIRONMENT_MAPPED || t2 == TCGEN_ENVIRONMENT_MAPPED_FP )
		{
			shader.needsNormal = qtrue;
		}
		if ( stages[i].bundle[0].alphaGen == AGEN_LIGHTING_SPECULAR || stages[i].bundle[0].rgbGen == CGEN_LIGHTING_DIFFUSE )
		{
			shader.needsNormal = qtrue;
		}
#endif
	}
	for ( i = 0; i < shader.numDeforms; i++ )
	{
		if ( shader.deforms[i].deformation == DEFORM_WAVE || shader.deforms[i].deformation == DEFORM_NORMALS || shader.deforms[i].deformation == DEFORM_BULGE ) {
			shader.needsNormal = qtrue;
		}
		if ( shader.deforms[i].deformation >= DEFORM_TEXT0 && shader.deforms[i].deformation <= DEFORM_TEXT7 ) {
			shader.needsNormal = qtrue;
		}
	}
}


/*
=========================
FinishShader

Returns a freshly allocated shader with all the needed info
from the current global working shader
=========================
*/
static shader_t *FinishShader( void ) {
	int			stage, i, n, m;
	qboolean	hasLightmapStage;
	qboolean	vertexLightmap;
	qboolean	colorBlend;
	qboolean	depthMask;
	qboolean	fogCollapse;
	shaderStage_t *lastStage[NUM_TEXTURE_BUNDLES];

	hasLightmapStage = qfalse;
	vertexLightmap = qfalse;
	colorBlend = qfalse;
	depthMask = qfalse;
	fogCollapse = qfalse;

	//
	// set sky stuff appropriate
	//
	if ( shader.isSky ) {
		shader.sort = SS_ENVIRONMENT;
	}

	//
	// set polygon offset
	//
	if ( shader.polygonOffset && shader.sort == SS_BAD ) {
		shader.sort = SS_DECAL;
	}

	//
	// set appropriate stage information
	//
	for ( stage = 0; stage < MAX_SHADER_STAGES; ) {
		shaderStage_t *pStage = &stages[stage];

		if ( !pStage->active ) {
			break;
		}

		// check for a missing texture
		if ( pStage->bundle[0].image[0] == NULL ) {
			R_LOG( rch_shaders, SEV_WARN, "Shader %s has a stage with no image\n", shader.name );
			pStage->active = qfalse;
			stage++;
			continue;
		}

		//
		// ditch this stage if it's detail and detail textures are disabled
		//
		if ( pStage->isDetail && !r_detailTextures->integer )
		{
			int index;

			for(index = stage + 1; index < MAX_SHADER_STAGES; index++)
			{
				if(!stages[index].active)
					break;
			}

			if(index < MAX_SHADER_STAGES)
				memmove(pStage, pStage + 1, sizeof(*pStage) * (index - stage));
			else
			{
				if(stage + 1 < MAX_SHADER_STAGES)
					memmove(pStage, pStage + 1, sizeof(*pStage) * (index - stage - 1));

				memset(&stages[index - 1], 0, sizeof(*stages));
			}

			continue;
		}

		//
		// default texture coordinate generation
		//
		if ( pStage->bundle[0].lightmap != LIGHTMAP_INDEX_NONE ) {
			if ( pStage->bundle[0].tcGen == TCGEN_BAD ) {
				pStage->bundle[0].tcGen = TCGEN_LIGHTMAP;
			}
			hasLightmapStage = qtrue;
		} else {
			if ( pStage->bundle[0].tcGen == TCGEN_BAD ) {
				pStage->bundle[0].tcGen = TCGEN_TEXTURE;
			}
		}

		// not a true lightmap but we want to leave existing
		// behaviour in place and not print out a warning
		//if (pStage->rgbGen == CGEN_VERTEX) {
		//  vertexLightmap = qtrue;
		//}

		if ( pStage->stateBits & GLS_DEPTHMASK_TRUE ) {
			depthMask = qtrue;
		}

		//
		// determine fog color adjustment
		//
		if ( ( pStage->stateBits & ( GLS_SRCBLEND_BITS | GLS_DSTBLEND_BITS ) ) &&
			 ( stages[0].stateBits & ( GLS_SRCBLEND_BITS | GLS_DSTBLEND_BITS ) ) ) {
			int blendSrcBits = pStage->stateBits & GLS_SRCBLEND_BITS;
			int blendDstBits = pStage->stateBits & GLS_DSTBLEND_BITS;

			// fog color adjustment only works for blend modes that have a contribution
			// that aproaches 0 as the modulate values aproach 0 --
			// GL_ONE, GL_ONE
			// GL_ZERO, GL_ONE_MINUS_SRC_COLOR
			// GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA

			// modulate, additive
			if ( ( ( blendSrcBits == GLS_SRCBLEND_ONE ) && ( blendDstBits == GLS_DSTBLEND_ONE ) ) ||
				( ( blendSrcBits == GLS_SRCBLEND_ZERO ) && ( blendDstBits == GLS_DSTBLEND_ONE_MINUS_SRC_COLOR ) ) ) {
				pStage->bundle[0].adjustColorsForFog = ACFF_MODULATE_RGB;
			}
			// strict blend
			else if ( ( blendSrcBits == GLS_SRCBLEND_SRC_ALPHA ) && ( blendDstBits == GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA ) )
			{
				pStage->bundle[0].adjustColorsForFog = ACFF_MODULATE_ALPHA;
			}
			// premultiplied alpha
			else if ( ( blendSrcBits == GLS_SRCBLEND_ONE ) && ( blendDstBits == GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA ) )
			{
				pStage->bundle[0].adjustColorsForFog = ACFF_MODULATE_RGBA;
			} else {
				// we can't adjust this one correctly, so it won't be exactly correct in fog
			}

			colorBlend = qtrue;
		}

		stage++;
	}

	// there are times when you will need to manually apply a sort to
	// opaque alpha tested shaders that have later blend passes
	if ( shader.sort == SS_BAD ) {
		if ( colorBlend ) {
			// see through item, like a grill or grate
			if ( depthMask ) {
				shader.sort = SS_SEE_THROUGH;
			} else {
				shader.sort = SS_BLEND0;
			}
		} else {
			shader.sort = SS_OPAQUE;
		}
	}

	DetectNeeds();

	// fix alphaGen flags to avoid redundant comparisons in R_ComputeColors()
	for ( i = 0; i < MAX_SHADER_STAGES; i++ ) {
		shaderStage_t *pStage = &stages[ i ];
		if ( !pStage->active )
			break;
		if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY && pStage->bundle[0].alphaGen == AGEN_IDENTITY )
			pStage->bundle[0].alphaGen = AGEN_SKIP;
		else if ( pStage->bundle[0].rgbGen == CGEN_CONST && pStage->bundle[0].alphaGen == AGEN_CONST )
			pStage->bundle[0].alphaGen = AGEN_SKIP;
		else if ( pStage->bundle[0].rgbGen == CGEN_VERTEX && pStage->bundle[0].alphaGen == AGEN_VERTEX )
			pStage->bundle[0].alphaGen = AGEN_SKIP;
	}

	// whiteimage + "filter" texture == texture
	if ( stage > 1 && stages[0].bundle[0].image[0] == tr.whiteImage && stages[0].bundle[0].numImageAnimations <= 1 && stages[0].bundle[0].rgbGen == CGEN_IDENTITY && stages[0].bundle[0].alphaGen == AGEN_SKIP ) {
		if ( stages[1].stateBits == ( GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_ZERO ) ) {
			stages[1].stateBits = stages[0].stateBits & ( GLS_DEPTHMASK_TRUE | GLS_DEPTHTEST_DISABLE | GLS_DEPTHFUNC_EQUAL );
#ifdef USE_PMLIGHT
			stages[1].bundle[0].dlight |= stages[0].bundle[0].dlight;
#endif
			memmove( &stages[0], &stages[1], sizeof( stages[0] ) * ( stage - 1 ) );
			stages[stage - 1].active = qfalse;
			stage--;
		}
	}

	// identity texture + "filter" whiteimage rgbGen == texture + rgbGen
	if ( stage > 1 ) {
		if ( stages[0].bundle[0].rgbGen == CGEN_IDENTITY && stages[0].bundle[0].alphaGen == AGEN_SKIP && stages[1].bundle[0].alphaGen == AGEN_SKIP ) {
			if ( ( stages[1].stateBits & GLS_BLEND_BITS ) == ( GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_ZERO ) ) {
				if ( stages[1].bundle[0].image[0] == tr.whiteImage && !stages[1].bundle[0].dlight ) {
					stages[0].bundle[0].rgbGen = stages[1].bundle[0].rgbGen;
					if ( stage > 2 ) {
						memmove( &stages[1], &stages[2], sizeof( stages[0] ) * ( stage - 2 ) );
					}
					stages[stage - 1].active = qfalse;
					stage--;
				}
			}
		}
	}

	//
	// if we are in r_vertexLight mode, never use a lightmap texture
	//
	if ( stage > 1 && ( ( r_vertexLight->integer && tr.vertexLightingAllowed && !shader.noVLcollapse ) /* || glConfig.hardwareType == GLHW_PERMEDIA2) */ ) ) {
		VertexLightingCollapse();
		stage = 1;
		hasLightmapStage = qfalse;
	}

	for ( i = 0; i < stage; i++ ) {
		stages[ i ].numTexBundles = 1;
	}

#ifdef USE_PMLIGHT
	FindLightingStage( stage );
#endif

	//
	// look for multitexture potential
	//
	if ( r_ext_multitexture->integer ) {
		for ( i = 0; i < stage-1; i++ ) {
			stage -= CollapseMultitexture( stages[i+0].stateBits,  &stages[i+0], &stages[i+1], stage-i );
		}
	}

	if ( shader.lightmapIndex >= 0 && !hasLightmapStage ) {
		if ( vertexLightmap ) {
			R_LOG( rch_shaders, SEV_DEBUG, "WARNING: shader '%s' has VERTEX forced lightmap!\n", shader.name );
		} else {
			R_LOG( rch_shaders, SEV_DEBUG, "WARNING: shader '%s' has lightmap but no lightmap stage!\n", shader.name );
			shader.lightmapIndex = LIGHTMAP_NONE;
		}
	}

	//
	// compute number of passes
	//
	shader.numUnfoggedPasses = stage;

	// Detect a separate (trailing) lightmap pass: a stage whose bundle[0] is a
	// lightmap. Normal lightmapped surfaces collapse the lightmap into bundle[1]
	// of a diffuse stage (so bundle[0].lightmap is NONE there); only shaders whose
	// lightmap escaped that collapse keep it in bundle[0] of its own pass. The VK
	// r_lightmap whiten keys on bundle[1], so it misses these; the stage-iterate
	// path uses this flag to whiten the preceding diffuse stages instead.
	shader.separateLightmapPass = qfalse;
	for ( i = 0; i < stage; i++ ) {
		if ( stages[i].bundle[0].lightmap != LIGHTMAP_INDEX_NONE ) {
			shader.separateLightmapPass = qtrue;
			break;
		}
	}

	// markShadow (the player contact-shadow decal) stores its blob SHAPE in the
	// texture's ALPHA channel, but its shipped blend is GL_ZERO
	// GL_ONE_MINUS_SRC_COLOR — a colour-only multiply that ignores alpha. The
	// texture's RGB is a near-flat mid-grey, so the shaped blob is dropped and the
	// decal becomes a weak, shapeless grey multiply: visible on bright floor but
	// imperceptible on darker surfaces. Render it alpha-aware instead — switch the
	// stage to a standard alpha blend so the alpha-stored shape (and the
	// vertex-alpha height fade) drives a shaped darkening that shows on every floor
	// surface class. Keyed on the markShadow class only (the .shader is read-only,
	// archive-resident); impact/explosion marks keep their correct RGB-shape blend.
	if ( stage == 1 && !Q_stricmp( shader.name, "markShadow" ) ) {
		stages[0].stateBits = ( stages[0].stateBits & ~GLS_BLEND_BITS )
			| GLS_SRCBLEND_SRC_ALPHA | GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
	}

	// fogonly shaders don't have any normal passes
	if ( stage == 0 && !shader.isSky )
		shader.sort = SS_FOG;

	if ( shader.sort <= SS_OPAQUE ) {
		shader.fogPass = FP_EQUAL;
	} else if ( shader.contentFlags & CONTENTS_FOG ) {
		shader.fogPass = FP_LE;
	}

#ifdef USE_VULKAN

#ifdef USE_FOG_COLLAPSE
	if ( vk.maxBoundDescriptorSets >= 6 && !(shader.contentFlags & CONTENTS_FOG) && shader.fogPass != FP_NONE ) {
		fogCollapse = qtrue;
		if ( stage == 1 ) {
			// we can always fog-collapse single-stage shaders
		} else {
			if ( tr.numFogs ) {
				// check for (un)acceptable blend modes
				for ( i = 0; i < stage; i++ ) {
					const uint32_t blendBits = stages[i].stateBits & GLS_BLEND_BITS;
					switch ( blendBits & GLS_SRCBLEND_BITS ) {
					case GLS_SRCBLEND_DST_COLOR:
					case GLS_SRCBLEND_ONE_MINUS_DST_COLOR:
					case GLS_SRCBLEND_DST_ALPHA:
					case GLS_SRCBLEND_ONE_MINUS_DST_ALPHA:
						fogCollapse = qfalse;
						break;
					}
					switch ( blendBits & GLS_DSTBLEND_BITS ) {
						case GLS_DSTBLEND_DST_ALPHA:
						case GLS_DSTBLEND_ONE_MINUS_DST_ALPHA:
						fogCollapse = qfalse;
						break;
					}
				}
				if ( fogCollapse ) {
					for ( i = 1; i < stage; i++ ) {
						const uint32_t blendBits = stages[i].stateBits & GLS_BLEND_BITS;
						if ( blendBits == (GLS_SRCBLEND_SRC_ALPHA | GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA) || blendBits == (GLS_SRCBLEND_ONE | GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA) ) {
							if ( stages[i].bundle[0].adjustColorsForFog == ACFF_NONE ) {
								fogCollapse = qfalse;
								break;
							}
						}
					}
				}
				if ( fogCollapse ) {
					// correct add mode
					for ( i = 1; i < stage; i++ ) {
						const uint32_t blendBits = stages[i].stateBits & GLS_BLEND_BITS;
						if ( blendBits == (GLS_SRCBLEND_ONE | GLS_DSTBLEND_ONE) ) {
							stages[i].bundle[0].adjustColorsForFog = ACFF_MODULATE_RGBA;
						}
					}
				}
			}
		}
	}
	if ( tr.numFogs == 0 ) {
		// if there is no fogs - assume that we can apply all color optimizations without any restrictions
		fogCollapse = qtrue;
	}
#endif

	shader.tessFlags = TESS_XYZ;

	{
		Vk_Pipeline_Def def;

		memset( &def, 0, sizeof( def ) );
		def.face_culling = shader.cullType;
		def.polygon_offset = shader.polygonOffset;

		if ( (stages[0].stateBits & GLS_DEPTHMASK_TRUE) == 0 ) {
			def.allow_discard = 1;
		}

		for ( i = 0; i < stage; i++ ) {
			int env_mask;
			int b;
			shaderStage_t *pStage = &stages[i];
			def.state_bits = pStage->stateBits;

			// Block 5d: per-slot colour-domain bitmask (bit N = bundle N's
			// texture is CD_LINEAR → raw fetch in gen_frag.tmpl). slot N <->
			// bundle N <-> textureN. Wired to fragment spec constant id 4.
			// Only the domain-aware sampleColorTex slots (0..2, texture0/1/2)
			// have a shader consumer; the pbrMap slot (bundle 3, when present)
			// is fetched raw via wired_tex_raw and ignores the bit. We still
			// cover every bundle so the mask stays a faithful image of the
			// stage rather than assuming a fixed slot count.
			def.tex_domain = 0;
			for ( b = 0; b < NUM_TEXTURE_BUNDLES; b++ ) {
				if ( pStage->bundle[b].image[0] != NULL
				  && pStage->bundle[b].image[0]->colorDomain == CD_LINEAR )
					def.tex_domain |= ( 1 << b );
			}

			// Which slot holds the lightmap (0 = none, else bundle index + 1). Wired to
			// gen_frag.tmpl spec constant id 26 (lightmap_slot): the world overbright
			// (LIGHTMAP_BOOST) is applied to this operand at sample time, so it follows
			// the lightmap through every combine branch + the lone single-texture pass —
			// not just the modulate-default collapse. Slot 0/1/2 map to texture0/1/2;
			// the first lightmap-bearing bundle wins (a stage carries at most one).
			def.lightmap_slot = 0;
			for ( b = 0; b < 3; b++ ) {
				if ( pStage->bundle[b].lightmap != LIGHTMAP_INDEX_NONE ) {
					def.lightmap_slot = b + 1;
					break;
				}
			}

			if ( pStage->mtEnv3 ) {
				switch ( pStage->mtEnv3 ) {
					case GL_MODULATE:
						pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_MULTI_TEXTURE_MUL3;
						break;
					case GL_ADD:
						pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_MULTI_TEXTURE_ADD3_1_1;
						break;
					case GL_ADD_NONIDENTITY:
						pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_MULTI_TEXTURE_ADD3;
						break;

					case GL_BLEND_MODULATE:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_MUL;
						break;
					case GL_BLEND_ADD:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_ADD;
						break;
					case GL_BLEND_ALPHA:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_ALPHA;
						break;
					case GL_BLEND_ONE_MINUS_ALPHA:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_ONE_MINUS_ALPHA;
						break;
					case GL_BLEND_MIX_ONE_MINUS_ALPHA:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_MIX_ONE_MINUS_ALPHA;
						break;
					case GL_BLEND_MIX_ALPHA:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_MIX_ALPHA;
						break;
					case GL_BLEND_DST_COLOR_SRC_ALPHA:
						pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_RGBA2 | TESS_ST0 | TESS_ST1 | TESS_ST2;
						def.shader_type = TYPE_BLEND3_DST_COLOR_SRC_ALPHA;
						break;

					default:
						break;
				}
			}
			else {
				switch ( pStage->mtEnv ) {
				case GL_MODULATE:
					pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_MULTI_TEXTURE_MUL2;
					if ( ( pStage->bundle[0].adjustColorsForFog == ACFF_NONE && pStage->bundle[1].adjustColorsForFog == ACFF_NONE ) || fogCollapse ) {
						if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY && pStage->bundle[1].rgbGen == CGEN_IDENTITY ) {
							if ( pStage->bundle[1].alphaGen == AGEN_SKIP && pStage->bundle[0].alphaGen == AGEN_SKIP ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_MUL2_IDENTITY;
							}
						}
						else if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[1].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[0].alphaGen == pStage->bundle[1].alphaGen ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP || pStage->bundle[0].alphaGen == AGEN_IDENTITY ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_MUL2_FIXED_COLOR;
								/* identityLightByte → 255 (linear). */
								def.color.rgb = 255;
								def.color.alpha = 255;
							}
						}
					}
					break;
				case GL_ADD:
					pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_MULTI_TEXTURE_ADD2_1_1;
					if ( ( pStage->bundle[0].adjustColorsForFog == ACFF_NONE && pStage->bundle[1].adjustColorsForFog == ACFF_NONE ) || fogCollapse ) {
						if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY && pStage->bundle[1].rgbGen == CGEN_IDENTITY ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP && pStage->bundle[1].alphaGen == AGEN_SKIP ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_ADD2_IDENTITY;
							}
						}
						else if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[1].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[0].alphaGen == pStage->bundle[1].alphaGen ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP || pStage->bundle[0].alphaGen == AGEN_IDENTITY ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_ADD2_FIXED_COLOR;
								/* identityLightByte → 255 (linear). */
								def.color.rgb = 255;
								def.color.alpha = 255;
							}
						}
					}
					break;
				case GL_ADD_NONIDENTITY:
					pStage->tessFlags = TESS_RGBA0 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_MULTI_TEXTURE_ADD2;
					if ( ( pStage->bundle[0].adjustColorsForFog == ACFF_NONE && pStage->bundle[1].adjustColorsForFog == ACFF_NONE ) || fogCollapse ) {
						if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY && pStage->bundle[1].rgbGen == CGEN_IDENTITY ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP && pStage->bundle[1].alphaGen == AGEN_SKIP ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_ADD2_IDENTITY;
							}
						}
						else if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[1].rgbGen == CGEN_IDENTITY_LIGHTING && pStage->bundle[0].alphaGen == pStage->bundle[1].alphaGen ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP || pStage->bundle[0].alphaGen == AGEN_IDENTITY ) {
								pStage->tessFlags = TESS_ST0 | TESS_ST1;
								def.shader_type = TYPE_MULTI_TEXTURE_ADD2_FIXED_COLOR;
								/* identityLightByte → 255 (linear). */
								def.color.rgb = 255;
								def.color.alpha = 255;
							}
						}
					}
					break;
				// extended blending modes
				case GL_BLEND_MODULATE:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_MUL;
					break;
				case GL_BLEND_ADD:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_ADD;
					break;
				case GL_BLEND_ALPHA:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_ALPHA;
					break;
				case GL_BLEND_ONE_MINUS_ALPHA:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_ONE_MINUS_ALPHA;
					break;
				case GL_BLEND_MIX_ALPHA:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_MIX_ALPHA;
					break;
				case GL_BLEND_MIX_ONE_MINUS_ALPHA:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_MIX_ONE_MINUS_ALPHA;
					break;
				case GL_BLEND_DST_COLOR_SRC_ALPHA:
					pStage->tessFlags = TESS_RGBA0 | TESS_RGBA1 | TESS_ST0 | TESS_ST1;
					def.shader_type = TYPE_BLEND2_DST_COLOR_SRC_ALPHA;
					break;

				default:
					pStage->tessFlags = TESS_RGBA0 | TESS_ST0;
					def.shader_type = TYPE_SIGNLE_TEXTURE;
					if ( pStage->bundle[0].adjustColorsForFog == ACFF_NONE || fogCollapse ) {
						if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP ) {
								pStage->tessFlags = TESS_ST0;
								def.shader_type = TYPE_SINGLE_TEXTURE_IDENTITY;
							}
						}
						else if ( pStage->bundle[0].rgbGen == CGEN_IDENTITY_LIGHTING ) {
							if ( pStage->bundle[0].alphaGen == AGEN_SKIP || pStage->bundle[0].alphaGen == AGEN_IDENTITY ) {
								pStage->tessFlags = TESS_ST0;
								def.shader_type = TYPE_SINGLE_TEXTURE_FIXED_COLOR;
								/* identityLightByte → 255 (linear). */
								def.color.rgb = 255;
								def.color.alpha = 255;
							}
						}
						else if ( pStage->bundle[0].rgbGen == CGEN_ENTITY ) {
							if ( pStage->bundle[0].alphaGen == AGEN_ENTITY || pStage->bundle[0].alphaGen == AGEN_SKIP || pStage->bundle[0].alphaGen == AGEN_IDENTITY ) {
								pStage->tessFlags = TESS_ST0 | TESS_ENT0;
								def.shader_type = TYPE_SINGLE_TEXTURE_ENT_COLOR;
							}
						}
					}
					break;
				}
			} // switch mtEnv3 / mtEnv

			for ( env_mask = 0, n = 0; n < pStage->numTexBundles; n++ ) {
				if ( pStage->bundle[n].numTexMods ) {
					continue;
				}
				if ( pStage->bundle[n].tcGen == TCGEN_ENVIRONMENT_MAPPED && ( pStage->bundle[n].lightmap == LIGHTMAP_INDEX_NONE || !tr.mergeLightmaps ) ) {
					env_mask |= (1 << n);
				}
			}

			if ( env_mask == 1 && !pStage->depthFragment ) {
				if ( def.shader_type >= TYPE_GENERIC_BEGIN && def.shader_type <= TYPE_GENERIC_END ) {
					def.shader_type++; // switch to *_ENV version
					shader.tessFlags |= TESS_NNN | TESS_VPOS;
					pStage->tessFlags &= ~TESS_ST0;
					pStage->tessFlags |= TESS_ENV;
					pStage->bundle[0].tcGen = TCGEN_BAD;
				}
			}

			def.mirror = qfalse;
			pStage->vk_pipeline[0] = vk_find_pipeline_ext( 0, &def, qtrue );
			def.mirror = qtrue;
			pStage->vk_mirror_pipeline[0] = vk_find_pipeline_ext( 0, &def, qfalse );

			if ( pStage->depthFragment ) {
				def.mirror = qfalse;
				def.shader_type = TYPE_SINGLE_TEXTURE_DF;
				pStage->vk_pipeline_df = vk_find_pipeline_ext( 0, &def, qtrue );
				def.mirror = qtrue;
				def.shader_type = TYPE_SINGLE_TEXTURE_DF;
				pStage->vk_mirror_pipeline_df = vk_find_pipeline_ext( 0, &def, qfalse );
			}

#ifdef USE_FOG_COLLAPSE
			if ( fogCollapse && tr.numFogs > 0 ) {
				Vk_Pipeline_Def def;
				Vk_Pipeline_Def def_mirror;

				vk_get_pipeline_def( pStage->vk_pipeline[0], &def );
				vk_get_pipeline_def( pStage->vk_mirror_pipeline[0], &def_mirror );

				def.fog_stage = 1;
				def_mirror.fog_stage = 1;
				def.acff = pStage->bundle[0].adjustColorsForFog;
				def_mirror.acff = pStage->bundle[0].adjustColorsForFog;

				pStage->vk_pipeline[1] = vk_find_pipeline_ext( 0, &def, qfalse );
				pStage->vk_mirror_pipeline[1] = vk_find_pipeline_ext( 0, &def_mirror, qfalse );

				pStage->bundle[0].adjustColorsForFog = ACFF_NONE; // will be handled in shader from now

				shader.fogCollapse = qtrue;
			}
#endif
		}
	}
#endif // USE_VULKAN

#ifdef USE_PMLIGHT
	FindLightingBundle();
#endif

#if 1
	// try to avoid redundant per-stage computations
	memset( lastStage, 0, sizeof( lastStage ) );
	for ( i = 0; i < shader.numUnfoggedPasses - 1; i++ ) {
		if ( !stages[ i+1 ].active )
			break;
		for ( n = 0; n < NUM_TEXTURE_BUNDLES; n++ ) {
			if ( stages[ i ].bundle[ n ].image[ 0 ] != NULL ) {
				lastStage[ n ] = &stages[ i ];
			}
			// NOLINTNEXTLINE(clang-analyzer-core.NullDereference) — EqualTCgen handles NULL lastStage[n] internally; analyzer doesn't see the guard
			if ( EqualTCgen( n, lastStage[ n ], &stages[ i+1 ] ) && (lastStage[n]->tessFlags & (TESS_ST0 << n) ) ) {
				stages[ i+1 ].tessFlags &= ~(TESS_ST0 << n);
			}
			if ( EqualRGBgen( lastStage[n], &stages[ i+1 ] ) && EqualACgen( lastStage[n], &stages[ i+1 ] ) && (lastStage[n]->tessFlags & (TESS_RGBA0 << n) ) ) {
				stages[ i+1 ].tessFlags &= ~(TESS_RGBA0 << n);
			}
		}
	}
#endif

	// make sure that amplitude for TMOD_STRETCH is not zero
	for ( i = 0; i < shader.numUnfoggedPasses; i++ ) {
		if ( !stages[i].active ) {
			continue;
		}
		for ( n = 0; n < stages[i].numTexBundles; n++ ) {
			for ( m = 0; m < stages[i].bundle[n].numTexMods; m++ ) {
				if ( stages[i].bundle[n].texMods[m].type == TMOD_STRETCH ) {
					if ( fabsf( stages[i].bundle[n].texMods[m].wave.amplitude ) < 1e-6f ) {
						if ( stages[i].bundle[n].texMods[m].wave.amplitude >= 0.0f ) {
							stages[i].bundle[n].texMods[m].wave.amplitude = 1e-6f;
						} else {
							stages[i].bundle[n].texMods[m].wave.amplitude = -1e-6f;
						}
					}
				}
			}
		}
	}

	// determine which stage iterator function is appropriate
	ComputeStageIteratorFunc();

	return GeneratePermanentShader();
}

//========================================================================================

/*
====================
FindShaderInShaderText

Scans the combined text description of all the shader files for
the given shader name.

return NULL if not found

If found, it will return a valid shader
=====================
*/
static const char *FindShaderInShaderText( ComParser *parser, const char *shadername ) {

	const char *token, *p;

	int i, hash;

	hash = generateHashValue(shadername, MAX_SHADERTEXT_HASH);

	if(shaderTextHashTable[hash])
	{
		for (i = 0; shaderTextHashTable[hash][i]; i++)
		{
			p = shaderTextHashTable[hash][i];
			token = COM_ParseExt(parser, &p, qtrue);
			if(!Q_stricmp(token, shadername))
				return p;
		}
	}

	return NULL;
}


/*
==================
R_FindShaderByName

Will always return a valid shader, but it might be the
default shader if the real one can't be found.
==================
*/
shader_t *R_FindShaderByName( const char *name ) {
	char		strippedName[MAX_QPATH];
	int			hash;
	shader_t	*sh;

	if ( (name==NULL) || (name[0] == 0) ) {
		return tr.defaultShader;
	}

	COM_StripExtension(name, strippedName, sizeof(strippedName));

	hash = generateHashValue(strippedName, FILE_HASH_SIZE);

	//
	// see if the shader is already loaded
	//
	for (sh=hashTable[hash]; sh; sh=sh->next) {
		// NOTE: if there was no shader or image available with the name strippedName
		// then a default shader is created with lightmapIndex == LIGHTMAP_NONE, so we
		// have to check all default shaders otherwise for every call to R_FindShader
		// with that same strippedName a new default shader is created.
		if (Q_stricmp(sh->name, strippedName) == 0) {
			// match found
			return sh;
		}
	}

	return tr.defaultShader;
}


/*
===============
R_CreateDefaultShading
===============
*/
static void R_CreateDefaultShading( image_t *image ) {
	if ( shader.lightmapIndex == LIGHTMAP_NONE ) {
		// dynamic colors at vertexes
		stages[0].bundle[0].image[0] = image;
		stages[0].active = qtrue;
		stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
		stages[0].bundle[0].rgbGen = CGEN_LIGHTING_DIFFUSE;
		stages[0].stateBits = GLS_DEFAULT;
	} else if ( shader.lightmapIndex == LIGHTMAP_BY_VERTEX ) {
		// explicit colors at vertexes
		stages[0].bundle[0].image[0] = image;
		stages[0].active = qtrue;
		stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
		stages[0].bundle[0].rgbGen = CGEN_EXACT_VERTEX;
		stages[0].bundle[0].alphaGen = AGEN_SKIP;
		stages[0].stateBits = GLS_DEFAULT;
	} else if ( shader.lightmapIndex == LIGHTMAP_2D ) {
		// GUI elements
		stages[0].bundle[0].image[0] = image;
		stages[0].active = qtrue;
		stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
		stages[0].bundle[0].rgbGen = CGEN_VERTEX;
		stages[0].bundle[0].alphaGen = AGEN_VERTEX;
		stages[0].stateBits = GLS_DEPTHTEST_DISABLE |
			GLS_SRCBLEND_SRC_ALPHA |
			GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
	} else if ( shader.lightmapIndex == LIGHTMAP_WHITEIMAGE ) {
		// fullbright level
		stages[0].active = qtrue;
		stages[0].bundle[0].image[0] = image;
		stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
		stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
		stages[0].stateBits = GLS_DEFAULT;
	} else {
		// two pass lightmap
		// Safety: if the map was compiled without lightmaps, tr.lightmaps
		// can be NULL here. Fall back to the white image so we render
		// un-lit rather than crashing (e.g. b0_beta5).
		if ( tr.lightmaps == NULL || shader.lightmapIndex >= tr.numLightmaps ) {
			stages[0].bundle[0].image[0] = tr.whiteImage;
		} else {
			stages[0].bundle[0].image[0] = tr.lightmaps[shader.lightmapIndex];
		}
		stages[0].bundle[0].lightmap = LIGHTMAP_INDEX_SHADER;
		stages[0].active = qtrue;
		stages[0].bundle[0].tcGen = TCGEN_LIGHTMAP;
		stages[0].bundle[0].rgbGen = CGEN_IDENTITY;	// lightmaps are scaled on creation
											// for identitylight
		stages[0].stateBits = GLS_DEFAULT;

		stages[1].bundle[0].image[0] = image;
		stages[1].active = qtrue;
		stages[1].bundle[0].tcGen = TCGEN_TEXTURE;
		stages[1].bundle[0].rgbGen = CGEN_IDENTITY;
		stages[1].stateBits |= GLS_SRCBLEND_DST_COLOR | GLS_DSTBLEND_ZERO;
	}
}

/* Synthetic Q1 shader builder — must be included after R_CreateDefaultShading
   and before R_FindShader so it can reference stages[], shader, texMods[],
   InitShader(), and FinishShader() from this translation unit. */
#include "../../../../frontend/r_q1_shaderbuild.inc"

/*
===============
R_FindShader

Will always return a valid shader, but it might be the
default shader if the real one can't be found.

In the interest of not requiring an explicit shader text entry to
be defined for every single image used in the game, three default
shader behaviors can be auto-created for any image:

If lightmapIndex == LIGHTMAP_NONE, then the image will have
dynamic diffuse lighting applied to it, as appropriate for most
entity skin surfaces.

If lightmapIndex == LIGHTMAP_2D, then the image will be used
for 2D rendering unless an explicit shader is found

If lightmapIndex == LIGHTMAP_BY_VERTEX, then the image will use
the vertex rgba modulate values, as appropriate for misc_model
pre-lit surfaces.

Other lightmapIndex values will have a lightmap stage created
and src*dest blending applied with the texture, as appropriate for
most world construction surfaces.

===============
*/
static shader_t *wired_find_shader( const char *name, int lightmapIndex, qboolean mipRawImage, qboolean msdf ) {
	char		strippedName[MAX_QPATH];
	unsigned long hash;
	const char	*shaderText;
	image_t		*image;
	shader_t	*sh;
	ComParser	parser = { 0 };

	if ( name[0] == '\0' ) {
		return tr.defaultShader;
	}

	// use (fullbright) vertex lighting if the bsp file doesn't have
	// lightmaps
	const qboolean propPage = lightmapIndex >= LIGHTMAP_PROP_OFFSET && R_Q1_IsActive()
		&& tr.propLightmaps && lightmapIndex - LIGHTMAP_PROP_OFFSET < tr.numPropLightmaps;
	if ( !propPage && lightmapIndex >= 0 && lightmapIndex >= tr.numLightmaps ) {
		lightmapIndex = LIGHTMAP_BY_VERTEX;
	} else if ( lightmapIndex < LIGHTMAP_2D ) {
		// negative lightmap indexes cause stray pointers (think tr.lightmaps[lightmapIndex])
		R_LOG( rch_shaders, SEV_WARN, "WARNING: shader '%s' has invalid lightmap index of %d\n", name, lightmapIndex  );
		lightmapIndex = LIGHTMAP_BY_VERTEX;
	}

	COM_StripExtension(name, strippedName, sizeof(strippedName));

	hash = generateHashValue(strippedName, FILE_HASH_SIZE);

	//
	// see if the shader is already loaded
	//
	for (sh = hashTable[hash]; sh; sh = sh->next) {
		// NOTE: if there was no shader or image available with the name strippedName
		// then a default shader is created with lightmapIndex == LIGHTMAP_NONE, so we
		// have to check all default shaders otherwise for every call to R_FindShader
		// with that same strippedName a new default shader is created.
		if ( (sh->lightmapSearchIndex == lightmapIndex || sh->defaultShader) &&	!Q_stricmp(sh->name, strippedName)) {
			// match found
			return sh;
		}
	}

	/* Q1 embedded miptex: build synthetic shader before the text-file path.
	   The hash lookup above already handles repeated requests quickly. */
	if ( R_Q1_IsActive() ) {
		shader_t *q1sh = R_Q1_BuildSyntheticShader( strippedName, lightmapIndex );
		if ( q1sh ) return q1sh;
		// Only synthetic Q1 shaders understand the separate prop atlas.
		if ( propPage ) lightmapIndex = LIGHTMAP_BY_VERTEX;
	}

	InitShader( strippedName, lightmapIndex );
	shader.msdf = msdf;

	// FIXME: set these "need" values appropriately
	//shader.needsNormal = qtrue;
	//shader.needsST1 = qtrue;
	//shader.needsST2 = qtrue;
	//shader.needsColor = qtrue;

	//
	// attempt to define shader from an explicit parameter file
	//
	shaderText = FindShaderInShaderText( &parser, strippedName );
	if ( shaderText ) {
		// enable this when building a pak file to get a global list
		// of all explicit shaders
		if ( r_printShaders->integer ) {
			R_LOG( rch_shaders, SEV_INFO, "*SHADER* %s\n", name );
		}

		if ( !ParseShader( &parser, &shaderText ) ) {
			// had errors, so use default shader
			shader.defaultShader = qtrue;
		}

		return FinishShader();
	}

	//
	// if not defined in the in-memory shader descriptions,
	// look for a single supported image file
	//
	{
		imgFlags_t flags;

		flags = mipRawImage ? IMGFLAG_MIPMAP | IMGFLAG_PICMIP : IMGFLAG_CLAMPTOEDGE;
		image = R_FindImageFile( name, wired_ui_image_flags( flags ) );
		if ( !image ) {
			// q3now meta-remap fallback (see src/engine/renderer/tr_shader.c
			// for the full rationale). Recursion-guarded.
			const char *remapped = R_TryRemapShader( name );
			if ( remapped && Q_stricmp( remapped, name ) != 0 ) {
				R_PushNullRemap();
				shader_t *result = wired_find_shader( remapped, lightmapIndex, mipRawImage, msdf );
				R_PopRemap();
				if ( result && !result->defaultShader && result != tr.defaultShader ) {
					return result;
				}
			}
			R_LOG( rch_shaders, SEV_WARN,
				"WARNING: R_FindShader could not find material image '%s'; using default shader\n",
				name );
			shader.defaultShader = qtrue;
			return FinishShader();
		}
	}

	//
	// create the default shading commands
	//
	R_CreateDefaultShading( image );
#if FEAT_PBR
	char normal[MAX_QPATH], orm[MAX_QPATH];
	if ( lightmapIndex == LIGHTMAP_NONE && wired_iqm_maps(name,normal,orm) ) {
		const int dataFlags = IMGFLAG_MIPMAP | IMGFLAG_NOLIGHTSCALE
			| IMGFLAG_NO_COMPRESSION | IMGFLAG_DOMAIN_LINEAR;
		image_t *normalImage = R_FindImageFile(normal,dataFlags);
		image_t *ormImage = R_FindImageFile(orm,dataFlags);
		if ( normalImage && ormImage ) {
			stages[0].bundle[2].image[0] = normalImage;
			stages[0].bundle[3].image[0] = ormImage;
			R_LOG(rch_shaders,SEV_INFO,"IQM PBR: %s + %s\n",normal,orm);
		}
	}
#endif
	return FinishShader();
}


shader_t *R_FindShader( const char *name, int lightmapIndex, qboolean mipRawImage ) {
	return wired_find_shader( name, lightmapIndex, mipRawImage, qfalse );
}

qhandle_t RE_RegisterShaderFromImage(const char *name, int lightmapIndex, image_t *image, qboolean mipRawImage) {
	unsigned long hash;
	shader_t	*sh;

	hash = generateHashValue(name, FILE_HASH_SIZE);

	// probably not necessary since this function
	// only gets called from tr_font.c with lightmapIndex == LIGHTMAP_2D
	// but better safe than sorry.
	if ( lightmapIndex >= tr.numLightmaps ) {
		lightmapIndex = LIGHTMAP_WHITEIMAGE;
	}
	// Mirror R_FindShader's low-side guard: a below-LIGHTMAP_2D index is copied
	// verbatim into shader.lightmapIndex and later dereferences tr.lightmaps[]
	// (stray pointer). Normalize negatives to per-vertex lighting.
	else if ( lightmapIndex < LIGHTMAP_2D ) {
		lightmapIndex = LIGHTMAP_BY_VERTEX;
	}

	//
	// see if the shader is already loaded
	//
	for (sh=hashTable[hash]; sh; sh=sh->next) {
		// NOTE: if there was no shader or image available with the name strippedName
		// then a default shader is created with lightmapIndex == LIGHTMAP_NONE, so we
		// have to check all default shaders otherwise for every call to R_FindShader
		// with that same strippedName a new default shader is created.
		if ( (sh->lightmapSearchIndex == lightmapIndex || sh->defaultShader) && !Q_stricmp(sh->name, name)) {
			// match found
			return sh->index;
		}
	}

	InitShader( name, lightmapIndex );

	// FIXME: set these "need" values appropriately
	//shader.needsNormal = qtrue;
	//shader.needsST1 = qtrue;
	//shader.needsST2 = qtrue;
	//shader.needsColor = qtrue;

	//
	// create the default shading commands
	//
	R_CreateDefaultShading( image );

	sh = FinishShader();

	return sh->index;
}


/*
====================
RE_RegisterShaderLightMap

This is the exported shader entry point for the rest of the system
It will always return an index that will be valid.

This should really only be used for explicit shaders, because there is no
way to ask for different implicit lighting modes (vertex, lightmap, etc)
====================
*/
qhandle_t RE_RegisterShaderLightMap( const char *name, int lightmapIndex ) {
	shader_t	*sh;

	if ( strlen( name ) >= MAX_QPATH ) {
		R_LOG( rch_shaders, SEV_INFO, "Shader name exceeds MAX_QPATH\n" );
		return 0;
	}

	sh = R_FindShader( name, lightmapIndex, qtrue );

	// we want to return 0 if the shader failed to
	// load for some reason, but R_FindShader should
	// still keep a name allocated for it, so if
	// something calls RE_RegisterShader again with
	// the same name, we don't try looking for it again
	if ( sh->defaultShader ) {
		return 0;
	}

	return sh->index;
}


/*
====================
RE_RegisterShader

This is the exported shader entry point for the rest of the system
It will always return an index that will be valid.

This should really only be used for explicit shaders, because there is no
way to ask for different implicit lighting modes (vertex, lightmap, etc)
====================
*/
qhandle_t RE_RegisterShader( const char *name ) {
	shader_t	*sh;

	if ( !name ) {
		R_LOG( rch_shaders, SEV_INFO, "NULL shader\n" );
		return 0;
	}

	if ( strlen( name ) >= MAX_QPATH ) {
		R_LOG( rch_shaders, SEV_INFO, "Shader name exceeds MAX_QPATH\n" );
		return 0;
	}

	// "*white" resolves to the engine built-in <white> shader (real-white
	// texel + CGEN_EXACT_VERTEX → TYPE_SIGNLE_TEXTURE). The generic 2D
	// fallback path produces a TYPE_SINGLE_TEXTURE_IDENTITY/FIXED_COLOR
	// stage that samples tr.defaultImage and ignores per-quad vertex
	// color, which turned every UI re.SetColor()+DrawStretchPic fill into
	// pure white. Mirrors the "*white" name tr.whiteImage is registered
	// under in tr_image.c.
	if ( tr.whiteShader && !Q_stricmp( name, "*white" ) ) {
		return tr.whiteShader->index;
	}

	sh = R_FindShader( name, LIGHTMAP_2D, qtrue );

	// we want to return 0 if the shader failed to
	// load for some reason, but R_FindShader should
	// still keep a name allocated for it, so if
	// something calls RE_RegisterShader again with
	// the same name, we don't try looking for it again
	if ( sh->defaultShader ) {
		return 0;
	}

	return sh->index;
}


/*
====================
RE_RegisterShaderNoMip

For menu graphics that should never be picmiped
====================
*/
qhandle_t RE_RegisterShaderNoMip( const char *name ) {
	shader_t	*sh;

	if ( strlen( name ) >= MAX_QPATH ) {
		R_LOG( rch_shaders, SEV_INFO, "Shader name exceeds MAX_QPATH\n" );
		return 0;
	}

	sh = R_FindShader( name, LIGHTMAP_2D, qfalse );

	// we want to return 0 if the shader failed to
	// load for some reason, but R_FindShader should
	// still keep a name allocated for it, so if
	// something calls RE_RegisterShader again with
	// the same name, we don't try looking for it again
	if ( sh->defaultShader ) {
		return 0;
	}

	return sh->index;
}

/*
====================
RE_RegisterMSDFShader

Pass the atlas role through shader parsing, including remapped images.
====================
*/
qhandle_t RE_RegisterMSDFShader( const char *name, float distanceRange, int atlasWidth, int atlasHeight )
{
	shader_t *sh;
	if ( !name || strlen( name ) >= MAX_QPATH ) return 0;
	sh = wired_find_shader( name, LIGHTMAP_2D, qfalse, qtrue );
	if ( sh == tr.defaultShader || sh->defaultShader ) return 0;
	sh->msdf = qtrue;
	sh->msdfDistanceRange = distanceRange;
	sh->msdfAtlasWidth = atlasWidth;
	sh->msdfAtlasHeight = atlasHeight;
	return sh->index;
}

/*
====================
Q3 shader-system enum → wired primitive enum helpers.

GLS_*BLEND_* state-bit values, CGEN_* / AGEN_* enum values are
internal to the shader system; map to the public primBlend/primRgb/
primAlphaGen enums declared in qcommon/wired/render/primitives.h.

Unmapped values fall back to a sensible default. Mapping is
intentionally lossy: lighting-diffuse, waveform, fog, etc. are not
applicable to overlay primitive geometry and collapse to identity.
====================
*/
static primBlendFactor_t prim_blend_from_GLS_src( unsigned glsBits )
{
	switch ( glsBits & GLS_SRCBLEND_BITS ) {
	case GLS_SRCBLEND_ZERO:                return PRIM_BLEND_ZERO;
	case GLS_SRCBLEND_ONE:                 return PRIM_BLEND_ONE;
	case GLS_SRCBLEND_DST_COLOR:           return PRIM_BLEND_DST_COLOR;
	case GLS_SRCBLEND_ONE_MINUS_DST_COLOR: return PRIM_BLEND_ONE_MINUS_DST_COLOR;
	case GLS_SRCBLEND_SRC_ALPHA:           return PRIM_BLEND_SRC_ALPHA;
	case GLS_SRCBLEND_ONE_MINUS_SRC_ALPHA: return PRIM_BLEND_ONE_MINUS_SRC_ALPHA;
	case GLS_SRCBLEND_DST_ALPHA:           return PRIM_BLEND_DST_ALPHA;
	case GLS_SRCBLEND_ONE_MINUS_DST_ALPHA: return PRIM_BLEND_ONE_MINUS_DST_ALPHA;
	// GLS_SRCBLEND_ALPHA_SATURATE: no equivalent in primitive enum;
	// fall back to ONE (most-additive interpretation).
	default:                               return PRIM_BLEND_ONE;
	}
}

static primBlendFactor_t prim_blend_from_GLS_dst( unsigned glsBits )
{
	switch ( glsBits & GLS_DSTBLEND_BITS ) {
	case GLS_DSTBLEND_ZERO:                return PRIM_BLEND_ZERO;
	case GLS_DSTBLEND_ONE:                 return PRIM_BLEND_ONE;
	case GLS_DSTBLEND_SRC_COLOR:           return PRIM_BLEND_SRC_COLOR;
	case GLS_DSTBLEND_ONE_MINUS_SRC_COLOR: return PRIM_BLEND_ONE_MINUS_SRC_COLOR;
	case GLS_DSTBLEND_SRC_ALPHA:           return PRIM_BLEND_SRC_ALPHA;
	case GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA: return PRIM_BLEND_ONE_MINUS_SRC_ALPHA;
	case GLS_DSTBLEND_DST_ALPHA:           return PRIM_BLEND_DST_ALPHA;
	case GLS_DSTBLEND_ONE_MINUS_DST_ALPHA: return PRIM_BLEND_ONE_MINUS_DST_ALPHA;
	default:                               return PRIM_BLEND_ONE;
	}
}

static primRgbGen_t prim_rgbGen_from_shader( colorGen_t cgen )
{
	switch ( cgen ) {
	case CGEN_IDENTITY:          return PRIM_RGBGEN_IDENTITY;
	case CGEN_IDENTITY_LIGHTING: return PRIM_RGBGEN_IDENTITY_LIGHTING;
	case CGEN_VERTEX:            return PRIM_RGBGEN_VERTEX;
	case CGEN_EXACT_VERTEX:      return PRIM_RGBGEN_VERTEX;
	// CGEN_WAVEFORM: not exposed yet; collapse to
	// IDENTITY. CGEN_LIGHTING_DIFFUSE / FOG / ENTITY don't apply
	// to overlay primitives; collapse to IDENTITY.
	default:                     return PRIM_RGBGEN_IDENTITY;
	}
}

// recover the original (pre-collapse) per-bundle blend
// factors from a multi-texture combiner enum. Q3's
// CollapseMultitexture (tr_shader.c) folds two adjacent stages with
// compatible blends into a single multi-bundle stage and stores the
// combiner kind in stage->mtEnv. The primitive pipeline wants to
// render each bundle as a separate draw call, so we invert this
// mapping at registration time.
//
// Pre-collapse stage 1's blend → mtEnv (the collapse table at
// tr_shader.c:2056-2101) → the inverse below. Bundle 0 keeps its
// own blend (stage->stateBits, post-collapse multitextureBlend);
// bundle 1+ recovers via this helper.
static void prim_blend_from_mtEnv( int mtEnv,
                                   primBlendFactor_t *outSrc,
                                   primBlendFactor_t *outDst )
{
	switch ( mtEnv ) {
	case GL_ADD:
	case GL_ADD_NONIDENTITY:
	case GL_BLEND_ADD:
		// blendfunc add: ONE / ONE.
		*outSrc = PRIM_BLEND_ONE;
		*outDst = PRIM_BLEND_ONE;
		break;
	case GL_MODULATE:
	case GL_BLEND_MODULATE:
		// blendfunc filter: DST_COLOR / ZERO.
		*outSrc = PRIM_BLEND_DST_COLOR;
		*outDst = PRIM_BLEND_ZERO;
		break;
	case GL_BLEND_ALPHA:
		// SRC_ALPHA + ONE (additive with alpha).
		*outSrc = PRIM_BLEND_SRC_ALPHA;
		*outDst = PRIM_BLEND_ONE;
		break;
	case GL_BLEND_ONE_MINUS_ALPHA:
		// ONE_MINUS_SRC_ALPHA + ONE.
		*outSrc = PRIM_BLEND_ONE_MINUS_SRC_ALPHA;
		*outDst = PRIM_BLEND_ONE;
		break;
	case GL_BLEND_MIX_ALPHA:
	case GL_DECAL:
		// SRC_ALPHA + ONE_MINUS_SRC_ALPHA (standard alpha blend).
		*outSrc = PRIM_BLEND_SRC_ALPHA;
		*outDst = PRIM_BLEND_ONE_MINUS_SRC_ALPHA;
		break;
	case GL_BLEND_MIX_ONE_MINUS_ALPHA:
		// ONE_MINUS_SRC_ALPHA + SRC_ALPHA.
		*outSrc = PRIM_BLEND_ONE_MINUS_SRC_ALPHA;
		*outDst = PRIM_BLEND_SRC_ALPHA;
		break;
	case GL_BLEND_DST_COLOR_SRC_ALPHA:
		// DST_COLOR + SRC_ALPHA.
		*outSrc = PRIM_BLEND_DST_COLOR;
		*outDst = PRIM_BLEND_SRC_ALPHA;
		break;
	default:
		// Unknown environment — log and default to additive. Visible-
		// but-wrong is preferable to invisible-and-silent.
		R_LOG( rch_shaders, SEV_WARN,
			"prim_blend_from_mtEnv: unknown mtEnv=%d, defaulting to ONE/ONE\n",
			mtEnv );
		*outSrc = PRIM_BLEND_ONE;
		*outDst = PRIM_BLEND_ONE;
		break;
	}
}

static primAlphaGen_t prim_alphaGen_from_shader( alphaGen_t agen )
{
	switch ( agen ) {
	case AGEN_VERTEX:   return PRIM_ALPHAGEN_VERTEX;
	case AGEN_IDENTITY: return PRIM_ALPHAGEN_IDENTITY;
	// AGEN_WAVEFORM / PORTAL / LIGHTING_SPECULAR / CONST: not
	// exposed; collapse to IDENTITY.
	default:            return PRIM_ALPHAGEN_IDENTITY;
	}
}


/*
====================
RE_RegisterPrimitiveShader

Like RE_RegisterShader, but additionally walks the resolved shader's
stages and registers per-stage rendering parameters into the wired
primitive shader infrastructure:

  1. stage[0]'s diffuse image goes into vk_primitive_shader_images
     at slot `h` (preserving the single-stage handle convention).
     stages > 0 with a different image get a slot via
     vk_alloc_primitive_shader_image_slot.

  2. Per-stage data (image slot, blend factors, tcMod scale + scroll,
     rgbGen, alphaGen) lands in vk.primitive_stages_mapped at index
     [h * PRIMITIVE_STAGE_MAX + stageNumber].

  3. vk.primitive_shader_stage_counts[h] records how many stages
     were populated; consumers (beam.vert / RB_DrawBeams)
     read this to drive multi-stage draws.

Stages are walked up to PRIMITIVE_STAGE_MAX (4); excess stages are
dropped silently. Inactive stages or stages with no image bail the
walk (Q3 stage arrays are contiguous; first inactive ends).

tcMod scope: only TMOD_SCALE and TMOD_SCROLL are decoded — the two
modes used by every primitive shader in tree (lightning, helix
trail, sparks). Other tcMod types (turbulent, stretch, rotate,
transform) are ignored; a shader that needs them will visually
render without the tcMod. Future turn extends.

Use this for shader handles that will be passed to
trap_R_AddRibbonToScene or trap_R_AddBeamToScene. Use plain
RE_RegisterShader for handles consumed only by the legacy poly
path or by particle classes (particle has its own registry).

Returns the same handle RE_RegisterShader would; failure cases
(invalid name, out-of-handle-range) silently skip the registry
write.
====================
*/
qhandle_t RE_RegisterPrimitiveShader( const char *name )
{
	qhandle_t  h;
	shader_t  *sh;
	int        s;
	int        b;
	int        logicalStageOut;
#ifdef USE_VULKAN
	int        primSlot = 0;
	image_t   *firstImage = NULL;
#endif

	h = RE_RegisterShader( name );
	if ( h <= 0 ) return h;
	// sanity bound for the qhandle→slot indirection table.
	// MAX_SHADERS in tr_local.h is 1<<14 = 16384; an exotic asset base
	// could in theory hit this, but that already breaks every other
	// shader-handle consumer in the engine.
	if ( h >= MAX_SHADERS ) return h;

	sh = R_GetShaderByHandle( h );
	if ( sh == NULL || sh == tr.defaultShader ) return h;

#ifdef USE_VULKAN
	// allocate a primitive registry slot for this shader.
	// Reuse if already registered (idempotent across vid_restart's
	// re-registration). Stage 0 bundle 0's image determines the slot;
	// subsequent bundles either share that slot (same image) or get
	// their own via the allocator.
	primSlot = (int)vk.qhandle_to_prim_slot[h];
	if ( primSlot == PRIMITIVE_SLOT_INVALID ) {
		image_t *stage0Image = NULL;
		if ( sh->stages[0] != NULL && sh->stages[0]->active
		  && sh->stages[0]->bundle[0].image[0] != NULL ) {
			stage0Image = sh->stages[0]->bundle[0].image[0];
		}
		if ( stage0Image == NULL ) {
			R_LOG( rch_shaders, SEV_WARN,
				"RE_RegisterPrimitiveShader: %s has no stage 0 image\n",
				name );
			return h;
		}
		primSlot = vk_alloc_primitive_shader_image_slot( stage0Image );
		if ( primSlot < 0 ) {
			R_LOG( rch_shaders, SEV_WARN,
				"RE_RegisterPrimitiveShader: %s slot exhausted (max %d primitive shaders)\n",
				name, PRIMITIVE_SHADER_IMAGE_MAX - 1 );
			return h;
		}
		vk.qhandle_to_prim_slot[h] = (uint8_t)primSlot;
		firstImage = stage0Image;
	} else {
		// Re-registration path — recover firstImage from stage 0.
		firstImage = ( sh->stages[0] != NULL && sh->stages[0]->active )
			? sh->stages[0]->bundle[0].image[0]
			: NULL;
	}
#endif

	logicalStageOut = 0;

	// outer loop over shader stages, inner loop over bundles
	// within each stage. Q3's parser collapses adjacent compatible
	// stages into multi-bundle stages (CollapseMultitexture at
	// tr_shader.c:2112), so an "original stage" from shader.script may
	// end up as a bundle on stage 0. We unfold the collapse here so the
	// primitive pipeline sees one logical stage per (stage, bundle) pair
	// — preserving multi-stage interference for shaders like
	// lightningBolt where two stages with `blendfunc add` collapsed
	// into stage[0].bundle[0]+bundle[1].
	for ( s = 0; s < MAX_SHADER_STAGES && logicalStageOut < PRIMITIVE_STAGE_MAX; s++ ) {
		shaderStage_t *ss;
		int            numBundles;

		ss = sh->stages[s];
		if ( ss == NULL || !ss->active ) {
			break;
		}

		numBundles = (int)ss->numTexBundles;
		if ( numBundles < 1 ) numBundles = 1;
		if ( numBundles > NUM_TEXTURE_BUNDLES ) numBundles = NUM_TEXTURE_BUNDLES;

		for ( b = 0; b < numBundles && logicalStageOut < PRIMITIVE_STAGE_MAX; b++ ) {
			textureBundle_t   *bundle;
			image_t           *bundleImage;
			int                imageSlot;
			vec2_t             uvScale;
			vec2_t             uvScroll;
			primBlendFactor_t  srcBlend;
			primBlendFactor_t  dstBlend;
			int                t;

			bundle = &ss->bundle[b];
			bundleImage = bundle->image[0];
			if ( bundleImage == NULL ) {
				continue; // empty bundle — skip without breaking the walk
			}

#ifdef USE_VULKAN
			// Image slot allocation:
			// - First emitted stage uses primSlot (already allocated).
			// - Bundles whose image matches firstImage reuse primSlot
			//   (the typical multi-stage case for the same texture
			//   sampled with different tcMods).
			// - Bundles with different images allocate new slots.
			if ( logicalStageOut == 0 ) {
				imageSlot = primSlot;
			} else if ( bundleImage == firstImage ) {
				imageSlot = primSlot;
			} else {
				imageSlot = vk_alloc_primitive_shader_image_slot( bundleImage );
				if ( imageSlot < 0 ) {
					R_LOG( rch_shaders, SEV_WARN,
						"RE_RegisterPrimitiveShader: %s stage %d bundle %d "
						"image-slot exhaustion; dropping bundle\n",
						name, s, b );
					break; // out of inner loop
				}
			}
#else
			imageSlot = (int)h;
#endif

			// Per-bundle blend factor decoding.
			if ( b == 0 ) {
				// Bundle 0 — stage's own state bits. Post-collapse this
				// is the multitextureBlend value (e.g. ONE/ONE for an
				// ADD+ADD collapse); for non-collapsed single-bundle
				// stages it's the stage's own blendfunc.
				srcBlend = prim_blend_from_GLS_src( ss->stateBits );
				dstBlend = prim_blend_from_GLS_dst( ss->stateBits );
			} else {
				// Bundle 1+ — recover the original (pre-collapse)
				// stage's blend from the multi-texture combiner kind.
				prim_blend_from_mtEnv( ss->mtEnv, &srcBlend, &dstBlend );
			}

			// Decode tcMod scale + scroll from THIS bundle (not always
			// bundle[0]). TMOD_SCALE_OFFSET and TMOD_OFFSET_SCALE share
			// the scale[] fields; treat them as scale here. Other tcMod
			// types (turbulent, stretch, rotate, transform) intentionally
			// ignored for this turn.
			uvScale[0]  = 1.0f;
			uvScale[1]  = 1.0f;
			uvScroll[0] = 0.0f;
			uvScroll[1] = 0.0f;
			for ( t = 0; t < bundle->numTexMods; t++ ) {
				const texModInfo_t *tm = &bundle->texMods[t];
				if ( tm->type == TMOD_SCALE
				  || tm->type == TMOD_SCALE_OFFSET
				  || tm->type == TMOD_OFFSET_SCALE )
				{
					uvScale[0] = tm->scale[0];
					uvScale[1] = tm->scale[1];
				} else if ( tm->type == TMOD_SCROLL ) {
					uvScroll[0] = tm->scroll[0];
					uvScroll[1] = tm->scroll[1];
				}
			}

#ifdef USE_VULKAN
			// GPU-side stage data indexed by
			// [primSlot * PRIMITIVE_STAGE_MAX + logicalStageOut].
			if ( vk.primitive_stages_mapped != NULL ) {
				VkPrimitiveStageGPU *dst =
					(VkPrimitiveStageGPU *)vk.primitive_stages_mapped
					+ (size_t)primSlot * PRIMITIVE_STAGE_MAX
					+ (size_t)logicalStageOut;

				// Block 5d-followup: bits 0..30 carry the registry slot;
				// bit 31 the bundle image's colour domain (CD_LINEAR →
				// beam.frag samples raw). beam.vert passes imageSlot
				// through as fragImageSlot; beam.frag masks the slot
				// before the range clamp. Every primitive image is
				// CD_SRGB today → bit 31 is 0 → no behaviour change.
				dst->imageSlot   = (uint32_t)imageSlot
				                 | ( bundleImage->colorDomain == CD_LINEAR ? 0x80000000u : 0u );
				dst->blendPacked = ( (uint32_t)srcBlend << 16 ) | (uint32_t)dstBlend;
				dst->rgbGen      = (uint32_t)prim_rgbGen_from_shader  ( bundle->rgbGen );
				dst->alphaGen    = (uint32_t)prim_alphaGen_from_shader( bundle->alphaGen );
				dst->uvScale[0]  = uvScale[0];
				dst->uvScale[1]  = uvScale[1];
				dst->uvScroll[0] = uvScroll[0];
				dst->uvScroll[1] = uvScroll[1];
			}
#endif

			logicalStageOut++;
		}
	}

#ifdef USE_VULKAN
	// stage count is the number of emitted (logical) stages,
	// which expands collapsed multi-bundle stages back into per-bundle
	// entries. Indexed by primSlot, not qhandle.
	vk.primitive_shader_stage_counts[primSlot] = logicalStageOut;
#endif

	if ( logicalStageOut == 0 ) {
		// No usable stages found — shader has no images or all stages
		// inactive. The qhandle still resolves; consumers see slot 0
		// (whiteImage) via the fragment-shader fallback.
		R_LOG( rch_shaders, SEV_WARN,
			"RE_RegisterPrimitiveShader: %s has no usable stages\n", name );
	}

	return h;
}

/*
====================
RE_PinShaderImages

Phase 7.15.4-a class-B/C post-register pin. Stamps IMGFLAG_PINNED onto every
image of every active stage/bundle of the resolved shader. Called by the CALLER
(font / console / WiredUI registration code) AFTER it registers a UI/persistent
atlas shader — the pin is keyed to caller intent ("this is a do-not-evict asset"),
NOT to the registration path (RegisterShaderNoMip is also used by world no-mip
shaders, so pinning there would over-pin). Idempotent (OR-in). Dark in 7.15.4-a:
IMGFLAG_PINNED has no reader until the victim-scan lands in 7.15.4-c.

A class-B atlas resolves to its image via the standard runtime field path:
shader_t.stages[s] (NULL-terminated, ->active) -> bundle[b] (NUM_TEXTURE_BUNDLES)
-> image[k] (0..numImageAnimations, animMap frames included — so this also covers
the class-C animMap sibling frames of a UI shader). tr.defaultShader is left
untouched (a bad handle must not pin the shared default's whiteImage).
====================
*/
void RE_PinShaderImages( qhandle_t hShader ) {
	shader_t *sh;
	int       s, b, k;

	sh = R_GetShaderByHandle( hShader );
	if ( sh == NULL || sh == tr.defaultShader ) {
		return;
	}

	for ( s = 0; s < MAX_SHADER_STAGES; s++ ) {
		shaderStage_t *stage = sh->stages[s];
		if ( stage == NULL ) {
			break;            // stages[] is NULL-terminated
		}
		if ( !stage->active ) {
			continue;
		}
		for ( b = 0; b < NUM_TEXTURE_BUNDLES; b++ ) {
			textureBundle_t *bundle = &stage->bundle[b];
			int n = bundle->numImageAnimations;
			if ( n < 1 ) n = 1;   // a static bundle has image[0] with numImageAnimations 0
			if ( n > MAX_IMAGE_ANIMATIONS ) n = MAX_IMAGE_ANIMATIONS;
			for ( k = 0; k < n; k++ ) {
				if ( bundle->image[k] != NULL ) {
					bundle->image[k]->flags |= IMGFLAG_PINNED;
				}
			}
		}
	}
}

/*
====================
R_GetShaderByHandle

When a handle is passed in by another module, this range checks
it and returns a valid (possibly default) shader_t to be used internally.
====================
*/
shader_t *R_GetShaderByHandle( qhandle_t hShader ) {
	if ( hShader < 0 ) {
	  R_LOG( rch_shaders, SEV_WARN, "R_GetShaderByHandle: out of range hShader '%d'\n", hShader );
		return tr.defaultShader;
	}
	if ( hShader >= tr.numShaders ) {
		R_LOG( rch_shaders, SEV_WARN, "R_GetShaderByHandle: out of range hShader '%d'\n", hShader );
		return tr.defaultShader;
	}
	return tr.shaders[hShader];
}

/*
===============
R_ShaderList_f

Dump information on all valid shaders to the console
A second parameter will cause it to print in sorted order
===============
*/
void	R_ShaderList_f (void) {
	int			i;
	int			count;
	const shader_t *sh;

	R_LOG( rch_shaders, SEV_INFO, "-----------------------\n");

	count = 0;
	for ( i = 0 ; i < tr.numShaders ; i++ ) {
		if ( ri.Cmd_Argc() > 1 ) {
			sh = tr.sortedShaders[i];
		} else {
			sh = tr.shaders[i];
		}

		R_LOG( rch_shaders, SEV_INFO, "%i ", sh->numUnfoggedPasses );

		if ( sh->lightmapIndex >= 0 ) {
			R_LOG( rch_shaders, SEV_INFO, "L ");
		} else {
			R_LOG( rch_shaders, SEV_INFO, "  ");
		}
		if ( sh->multitextureEnv ) {
			R_LOG( rch_shaders, SEV_INFO, "MT(x) " ); // TODO: per-stage statistics?
		} else {
			R_LOG( rch_shaders, SEV_INFO, "      " );
		}
		if ( sh->explicitlyDefined ) {
			R_LOG( rch_shaders, SEV_INFO, "E " );
		} else {
			R_LOG( rch_shaders, SEV_INFO, "  " );
		}

		if ( sh->optimalStageIteratorFunc == RB_StageIteratorGeneric ) {
			R_LOG( rch_shaders, SEV_INFO, "gen " );
		} else if ( sh->optimalStageIteratorFunc == RB_StageIteratorSky ) {
			R_LOG( rch_shaders, SEV_INFO, "sky " );
		} else {
			R_LOG( rch_shaders, SEV_INFO, "    " );
		}

		if ( sh->defaultShader ) {
			R_LOG( rch_shaders, SEV_INFO, ": %s (DEFAULTED)\n", sh->name );
		} else {
			R_LOG( rch_shaders, SEV_INFO, ": %s\n", sh->name );
		}
		count++;
	}
	R_LOG( rch_shaders, SEV_INFO, "%i total shaders\n", count);
	R_LOG( rch_shaders, SEV_INFO, "------------------\n");
}


#define	MAX_SHADER_FILES 16384

static int loadShaderBuffers( char **shaderFiles, const int numShaderFiles, char **buffers )
{
	char filename[MAX_QPATH+8];
	char shaderName[MAX_QPATH];
	const char *p, *token;
	long summand, sum = 0;
	int shaderLine;
	const char *shaderStart;
	qboolean denyErrors;
	ComParser parser;

	// load and parse shader files
	for ( int i = 0; i < numShaderFiles; i++ )
	{
		// NOLINTNEXTLINE(clang-analyzer-core.NullDereference) — numShaderFiles == 0 when shaderFiles is NULL; loop body unreachable in that case
		Com_sprintf( filename, sizeof( filename ), "scripts/%s", shaderFiles[i] );
		//R_LOG( rch_shaders, SEV_DEBUG, "...loading '%s'\n", filename );
		summand = ri.FS_ReadFile( filename, (void **)&buffers[i] );

		if ( !buffers[i] )
			ri.Terminate( TERM_CLIENT_DROP, "Couldn't load %s", filename );

		// comment some buggy shaders from pak0
		if ( summand == 35910 && strcmp( shaderFiles[i], "sky.shader" ) == 0 )
		{
			if ( memcmp( buffers[i] + 0x3D3E, "\tcloudparms ", 12 ) == 0 )
			{
				memcpy( buffers[i] + 0x27D7, "/*", 2 );
				memcpy( buffers[i] + 0x2A93, "*/", 2 );

				memcpy( buffers[i] + 0x3CA9, "/*", 2 );
				memcpy( buffers[i] + 0x3FC2, "*/", 2 );
			}
		}
		else if ( summand == 116073 && strcmp( shaderFiles[i], "sfx.shader" ) == 0 )
		{
			if ( memcmp( buffers[i] + 93457, "textures/sfx/xfinalfog\r\n", 24 ) == 0 )
			{
				memcpy( buffers[i] + 93457, "/*", 2 );
				memcpy( buffers[i] + 93663, "*/", 2 );
			}
		}

		p = buffers[i];
		COM_BeginParseSession( &parser, filename );

		shaderStart = NULL;
		denyErrors = qfalse;

		while ( 1 )
		{
			token = COM_ParseExt( &parser, &p, qtrue );

			if ( !*token )
				break;

			Q_strncpyz( shaderName, token, sizeof( shaderName ) );
			shaderLine = COM_GetCurrentParseLine( &parser );

			token = COM_ParseExt( &parser, &p, qtrue );
			if ( token[0] != '{' || token[1] != '\0' )
			{
				R_LOG( rch_shaders, SEV_DEBUG, "File %s: shader \"%s\" " \
					"on line %d missing opening brace", filename, shaderName, shaderLine );
				if ( token[0] )
					R_LOG( rch_shaders, SEV_DEBUG, " (found \"%s\" on line %d)\n", token, COM_GetCurrentParseLine( &parser ) );
				else
					R_LOG( rch_shaders, SEV_DEBUG, "\n" );

				if ( denyErrors || !p )
				{
					R_LOG( rch_shaders, SEV_WARN, "Ignoring entire file '%s' due to error.\n", filename );
					ri.FS_FreeFile( buffers[i] );
					buffers[i] = NULL;
					break;
				}

				SkipRestOfLine( &parser, &p );
				shaderStart = p;
				continue;
			}

			if ( !SkipBracedSection( &parser, &p, 1 ) )
			{
				R_LOG( rch_shaders, SEV_WARN, "WARNING: Ignoring shader file %s. Shader \"%s\" " \
					"on line %d missing closing brace.\n", filename, shaderName, shaderLine );
				ri.FS_FreeFile( buffers[i] );
				buffers[i] = NULL;
				break;
			}

			denyErrors = qtrue;
		}

		if ( buffers[ i ] ) {
			if ( shaderStart ) {
				summand -= (shaderStart - buffers[i]);
				if ( summand >= 0 ) {
					memmove( buffers[i], shaderStart, summand + 1 );
				}
			}
			//sum += summand;
			sum += COM_Compress( buffers[ i ] );
		}
	}

	return sum;
}


/*
====================
ScanAndLoadShaderFiles

Finds and loads all .shader files, combining them into
a single large text block that can be scanned for shader names
=====================
*/
static void ScanAndLoadShaderFiles( void )
{
	char **shaderFiles, **shaderxFiles;
	char *buffers[MAX_SHADER_FILES];
	char *xbuffers[MAX_SHADER_FILES];
	int numShaderFiles, numShaderxFiles;
	int i;
	const char *token, *hashMem;
	char *textEnd;
	const char *p, *oldp;
	int shaderTextHashTableSizes[MAX_SHADERTEXT_HASH], hash, size;
	ComParser parser = { 0 };

	long sum = 0;

	// scan for legacy shader files
	shaderFiles = ri.FS_ListFiles( "scripts", ".shader", &numShaderFiles );

	if ( 1 ) {
		// if ARB shaders available - scan for extended shader files
		shaderxFiles = ri.FS_ListFiles( "scripts", ".shaderx", &numShaderxFiles );
	} else {
		shaderxFiles = NULL;
		numShaderxFiles = 0;
	}

	if ( (!shaderFiles || !numShaderFiles) && (!shaderxFiles || !numShaderxFiles) ) {
		R_LOG( rch_shaders, SEV_WARN, "WARNING: no shader files found\n" );
		return;
	}

	if ( numShaderFiles > MAX_SHADER_FILES ) {
		numShaderFiles = MAX_SHADER_FILES;
	}
	if ( numShaderxFiles > MAX_SHADER_FILES ) {
		numShaderxFiles = MAX_SHADER_FILES;
	}

	sum = 0;
	sum += loadShaderBuffers( shaderxFiles, numShaderxFiles, xbuffers );
	sum += loadShaderBuffers( shaderFiles, numShaderFiles, buffers );

	// build single large buffer
	s_shaderText = ri.RegistrationAlloc( sum + numShaderxFiles*2 + numShaderFiles*2 + 1 );
	s_shaderText[ 0 ] = s_shaderText[ sum + numShaderxFiles*2 + numShaderFiles*2 ] = '\0';

	textEnd = s_shaderText;

	// free in reverse order, so the temp files are all dumped
	// legacy shaders
	for ( i = numShaderFiles - 1; i >= 0 ; i-- ) {
		// NOLINTNEXTLINE(clang-analyzer-security.ArrayBound) — buffers[] sized for numShaderFiles upstream; loop index is bounded by it
		if ( buffers[ i ] ) {
			textEnd = Q_stradd( textEnd, buffers[ i ] );
			textEnd = Q_stradd( textEnd, "\n" );
			ri.FS_FreeFile( buffers[ i ] );
		}
	}

	// if shader text >= s_extensionOffset then it is an extended shader
	// normal shaders will never encounter that
	s_extensionOffset = textEnd;

	// extended shaders
	for ( i = numShaderxFiles - 1; i >= 0 ; i-- ) {
		// NOLINTNEXTLINE(clang-analyzer-security.ArrayBound) — xbuffers[] sized for numShaderxFiles upstream; loop index is bounded by it
		if ( xbuffers[ i ] ) {
			textEnd = Q_stradd( textEnd, xbuffers[ i ] );
			textEnd = Q_stradd( textEnd, "\n" );
			ri.FS_FreeFile( xbuffers[ i ] );
		}
	}

	// free up memory
	if ( shaderxFiles )
		ri.FS_FreeFileList( shaderxFiles );
	if ( shaderFiles )
		ri.FS_FreeFileList( shaderFiles );

	//COM_Compress( s_shaderText );
	memset( shaderTextHashTableSizes, 0, sizeof( shaderTextHashTableSizes ) );
	size = 0;

	p = s_shaderText;
	// look for shader names
	while ( 1 ) {
		token = COM_ParseExt( &parser, &p, qtrue );
		if ( token[0] == 0 ) {
			break;
		}
		hash = generateHashValue(token, MAX_SHADERTEXT_HASH);
		shaderTextHashTableSizes[hash]++;
		size++;
		SkipBracedSection(&parser, &p, 0);
	}

	size += MAX_SHADERTEXT_HASH;

	hashMem = ri.RegistrationAlloc( size * sizeof(char *) );

	for (i = 0; i < MAX_SHADERTEXT_HASH; i++) {
		shaderTextHashTable[i] = (const char **) hashMem;
		hashMem = ((char *) hashMem) + ((shaderTextHashTableSizes[i] + 1) * sizeof(char *));
	}

	p = s_shaderText;
	// look for shader names
	while ( 1 ) {
		oldp = p;
		token = COM_ParseExt( &parser, &p, qtrue );
		if ( token[0] == 0 ) {
			break;
		}

		hash = generateHashValue(token, MAX_SHADERTEXT_HASH);
		shaderTextHashTable[hash][--shaderTextHashTableSizes[hash]] = (char*)oldp;

		SkipBracedSection(&parser, &p, 0);
	}
}


/*
====================
CreateInternalShaders
====================
*/
static void CreateInternalShaders( void ) {
	tr.numShaders = 0;

	// init the default shader
	InitShader( "<default>", LIGHTMAP_NONE );
	stages[0].bundle[0].image[0] = tr.defaultImage;
	stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
	stages[0].active = qtrue;
	stages[0].stateBits = GLS_DEFAULT;
	tr.defaultShader = FinishShader();

	InitShader( "<white>", LIGHTMAP_NONE );
	stages[0].bundle[0].image[0] = tr.whiteImage;
	stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
	stages[0].active = qtrue;
	stages[0].bundle[0].rgbGen = CGEN_EXACT_VERTEX;
	// alphaGen VERTEX so SetColor()'s per-vertex alpha is honoured. Without it the
	// default AGEN_IDENTITY clamps alpha to 255 in R_ComputeColors for any rgbGen
	// other than CGEN_VERTEX (CGEN_EXACT_VERTEX is distinct), forcing every 2D
	// whiteShader fill opaque — so SetColor(alpha<1)+DrawStretchPic never blended.
	// This completes the CGEN_EXACT_VERTEX migration, which made RGB per-vertex but
	// left alpha identity-clamped.
	stages[0].bundle[0].alphaGen = AGEN_VERTEX;
	stages[0].stateBits = GLS_DEPTHTEST_DISABLE | GLS_SRCBLEND_SRC_ALPHA | GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
	tr.whiteShader = FinishShader();

	// shadow shader is just a marker
	InitShader( "<stencil shadow>", LIGHTMAP_NONE );
	stages[0].bundle[0].image[0] = tr.defaultImage;
	stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
	stages[0].active = qtrue;
	stages[0].stateBits = GLS_DEFAULT;
	shader.sort = SS_STENCIL_SHADOW;
	tr.shadowShader = FinishShader();

	InitShader( "<cinematic>", LIGHTMAP_NONE );
	stages[0].bundle[0].image[0] = tr.defaultImage; // will be updated by specific cinematic images
	stages[0].bundle[0].tcGen = TCGEN_TEXTURE;
	stages[0].active = qtrue;
	stages[0].bundle[0].rgbGen = CGEN_IDENTITY_LIGHTING;
	stages[0].stateBits = GLS_DEPTHTEST_DISABLE;
	tr.cinematicShader = FinishShader();
}


/*
====================
CreateExternalShaders
====================
*/
static void CreateExternalShaders( void ) {
	tr.flareShader = R_FindShader( "flareModern", LIGHTMAP_NONE, qtrue );

	// Fog colour adjustment only — depth test is left as authored in the shader.
	// Forcing GLS_DEPTHTEST_DISABLE here caused flares to render through walls.
	if(!tr.flareShader->defaultShader)
	{
		int index;

		for(index = 0; index < tr.flareShader->numUnfoggedPasses; index++)
		{
			tr.flareShader->stages[index]->bundle[0].adjustColorsForFog = ACFF_NONE;
		}
	}

	tr.sunShader = R_FindShader( "sun", LIGHTMAP_NONE, qtrue );
}


/*
==================
R_InitShaders
==================
*/
void R_InitShaders( void ) {
	R_LOG( rch_shaders, SEV_INFO, "Initializing Shaders\n" );

	memset(hashTable, 0, sizeof(hashTable));

	CreateInternalShaders();

	ScanAndLoadShaderFiles();

	CreateExternalShaders();
}
