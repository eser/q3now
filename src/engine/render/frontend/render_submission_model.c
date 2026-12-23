// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_submission.h"
#include "qfiles.h"
#include "maps/map_format_registry.h"

#include <limits.h>
#include <math.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

#define MODEL_FNV_OFFSET UINT64_C(1469598103934665603)
#define MODEL_FNV_PRIME UINT64_C(1099511628211)
#define IQM_VERSION 2u

typedef struct {
	char magic[16];
	uint32_t version, filesize, flags;
	uint32_t numText, ofsText, numMeshes, ofsMeshes;
	uint32_t numVertexArrays, numVertexes, ofsVertexArrays;
	uint32_t numTriangles, ofsTriangles, ofsAdjacency;
	uint32_t numJoints, ofsJoints, numPoses, ofsPoses, numAnims, ofsAnims;
	uint32_t numFrames, numFrameChannels, ofsFrames, ofsBounds;
	uint32_t numComment, ofsComment, numExtensions, ofsExtensions;
} neutralIqmHeader_t;

typedef struct {
	uint32_t name, material, firstVertex, numVertexes, firstTriangle, numTriangles;
} neutralIqmMesh_t;

typedef struct { uint32_t vertex[3]; } neutralIqmTriangle_t;
typedef struct { uint32_t type, flags, format, size, offset; } neutralIqmVertexArray_t;

enum {
	NEUTRAL_IQM_POSITION = 0,
	NEUTRAL_IQM_TEXCOORD = 1,
	NEUTRAL_IQM_NORMAL = 2,
	NEUTRAL_IQM_COLOR = 6,
	NEUTRAL_IQM_UBYTE = 1,
	NEUTRAL_IQM_FLOAT = 7
};

static uint64_t ModelHash( uint64_t digest, const void *data, size_t size ) {
	const byte *bytes = (const byte *)data;
	for ( size_t i = 0u; i < size; ++i ) {
		digest ^= bytes[i]; digest *= MODEL_FNV_PRIME;
	}
	return digest;
}

static qboolean ModelRange( uint32_t byteCount, uint32_t offset,
		uint32_t count, size_t stride ) {
	return ( offset <= byteCount && (uint64_t)count * stride
		<= (uint64_t)byteCount - offset ) ? qtrue : qfalse;
}

static qboolean ModelFinite( const float *values, size_t count ) {
	for ( size_t i = 0u; i < count; ++i )
		if ( !isfinite( values[i] ) ) return qfalse;
	return qtrue;
}

void wired_model_free_snapshot( renderModelSnapshot_t *snapshot ) {
	if ( !snapshot ) return;
	free( (void *)snapshot->palette );
	free( (void *)snapshot->influences );
	free( (void *)snapshot->positions );
	free( (void *)snapshot->normals );
	free( (void *)snapshot->texCoords );
	free( (void *)snapshot->lightmapCoords );
	free( (void *)snapshot->colors );
	free( (void *)snapshot->indices );
	if ( snapshot->format == RENDER_MODEL_MDL && snapshot->batches )
		free( snapshot->batches[0].mdlSkins );
	free( snapshot->mdlAnimations );
	free( (void *)snapshot->batches );
	free( (void *)snapshot->tags );
	free( snapshot->animations );
	memset( snapshot, 0, sizeof( *snapshot ) );
}

static size_t wired_model_stream_bytes( const renderModelSnapshot_t *s ) {
	return (size_t)(s->palette ? 1 : s->frameCount) * s->vertexCount * sizeof(vec3_t);
}

static uint64_t SnapshotBytes( const renderModelSnapshot_t *snapshot ) {
	return 2ull * wired_model_stream_bytes( snapshot )
		+ (snapshot->palette ? (uint64_t)snapshot->frameCount * snapshot->tagCount * sizeof(*snapshot->palette)
			+ (uint64_t)snapshot->vertexCount * sizeof(*snapshot->influences) : 0)
		+ (uint64_t)snapshot->vertexCount * 2u * sizeof( float )
		+ ( snapshot->lightmapCoords ? (uint64_t)snapshot->vertexCount * 2u * sizeof( float ) : 0u )
		+ ( snapshot->colors ? (uint64_t)snapshot->vertexCount * sizeof( color4ub_t ) : 0u )
		+ (uint64_t)snapshot->indexCount * sizeof( uint32_t )
		+ (uint64_t)snapshot->batchCount * sizeof( renderModelBatch_t )
		+ (uint64_t)snapshot->frameCount * snapshot->tagCount
			* sizeof( renderModelTag_t )
		+ (snapshot->mdlAnimations ? snapshot->frameCount * sizeof(mdlAnimRange_t)
			+ snapshot->batches[0].mdlSkinCount * sizeof(qhandle_t) : 0u)
		+ snapshot->animCount * sizeof( iqmAnimInfo_t );
}

static uint64_t SnapshotDigest( const char *name,
		const renderModelSnapshot_t *snapshot ) {
	uint64_t digest = ModelHash( MODEL_FNV_OFFSET, name, strlen( name ) + 1u );
	const uint32_t facts[] = { (uint32_t)snapshot->format, snapshot->frameCount,
		snapshot->vertexCount, snapshot->indexCount, snapshot->batchCount,
		snapshot->tagCount };
	digest = ModelHash( digest, facts, sizeof( facts ) );
	if ( snapshot->mdlCount ) digest = ModelHash( digest, snapshot->mdlAnimations,
		snapshot->mdlCount * sizeof(mdlAnimRange_t) );
	if ( snapshot->animCount ) digest = ModelHash( digest, snapshot->animations,
		snapshot->animCount * sizeof( iqmAnimInfo_t ) );
	digest = ModelHash( digest, snapshot->positions, wired_model_stream_bytes(snapshot) );
	digest = ModelHash( digest, snapshot->normals, wired_model_stream_bytes(snapshot) );
	if ( snapshot->palette ) {
		digest = ModelHash( digest, snapshot->palette,
			(size_t)snapshot->frameCount * snapshot->tagCount * sizeof(*snapshot->palette) );
		digest = ModelHash( digest, snapshot->influences,
			(size_t)snapshot->vertexCount * sizeof(*snapshot->influences) );
	}
	digest = ModelHash( digest, snapshot->texCoords,
		(size_t)snapshot->vertexCount * 2u * sizeof( float ) );
	if ( snapshot->lightmapCoords ) digest = ModelHash( digest, snapshot->lightmapCoords,
		(size_t)snapshot->vertexCount * 2u * sizeof( float ) );
	if ( snapshot->colors ) digest = ModelHash( digest, snapshot->colors,
		(size_t)snapshot->vertexCount * sizeof( color4ub_t ) );
	digest = ModelHash( digest, snapshot->indices,
		(size_t)snapshot->indexCount * sizeof( uint32_t ) );
	digest = ModelHash( digest, snapshot->tags,
		(size_t)snapshot->frameCount * snapshot->tagCount
			* sizeof( renderModelTag_t ) );
	for ( uint32_t i = 0u; i < snapshot->batchCount; ++i ) {
		const renderModelBatch_t *batch = &snapshot->batches[i];
		digest = ModelHash( digest, batch, offsetof( renderModelBatch_t, material ) );
		digest = ModelHash( digest, &batch->material, offsetof(renderModelBatch_t,surfaceName)-offsetof(renderModelBatch_t,material) );
		if ( batch->mdlSkinCount ) digest = ModelHash( digest, batch->mdlSkins,
			batch->mdlSkinCount * sizeof(*batch->mdlSkins) );
		digest = ModelHash( digest, batch->surfaceName,
			strlen( batch->surfaceName ) + 1u );
		digest = ModelHash( digest, batch->materialName,
			strlen( batch->materialName ) + 1u );
	}
	return digest ? digest : 1u;
}

static qhandle_t RegisterModelAsset( renderSubmissionState_t *state,
		const char *name ) {
	qhandle_t handle;
	uint32_t kind = (uint32_t)RENDER_ASSET_MODEL;
	if ( !state || state->nextHandle >= INT_MAX
			|| state->registeredAssetCount == UINT32_MAX ) return 0;
	handle = (qhandle_t)state->nextHandle++;
	state->assetDigest = ModelHash( state->assetDigest, &kind, sizeof( kind ) );
	state->assetDigest = ModelHash( state->assetDigest, &handle, sizeof( handle ) );
	state->assetDigest = ModelHash( state->assetDigest, name, strlen( name ) + 1u );
	state->registeredAssetCount++;
	return handle;
}

static void CacheModelBounds( renderModelRecord_t *record ) {
	const renderModelSnapshot_t *s = &record->snapshot;
	uint32_t count = s->format == RENDER_MODEL_INLINE_BSP ? s->indexCount : s->vertexCount;
	memset( record->bounds, 0, sizeof( record->bounds ) );
	/* First pose only. Inline geometry stores all world vertices, but its
	 * index set identifies the brush; never include another brush's vertices. */
	for ( uint32_t v = 0; s->positions && v < count; ++v ) {
		uint32_t vertex = s->format == RENDER_MODEL_INLINE_BSP ? s->indices[v] : v;
		vec3_t point;
		wired_model_sample( s, 0, vertex, point, NULL );
		for ( unsigned axis = 0; axis < 3u; ++axis ) {
			float value = point[axis];
			if ( !v || value < record->bounds[0][axis] ) record->bounds[0][axis] = value;
			if ( !v || value > record->bounds[1][axis] ) record->bounds[1][axis] = value;
		}
	}
}

static void CacheFileModelBounds( renderModelRecord_t *record,
		const void *bytes, uint32_t byteCount ) {
	uint32_t offset = 0u, limit = byteCount, boundsSize = 0u;
	float bounds[6];
	CacheModelBounds( record );
	/* Preserve authored first-frame bounds when the source includes them.
	 * Geometry-only imports supported by the decoder retain computed bounds. */
	if ( record->snapshot.format == RENDER_MODEL_MD3 ) {
		md3Header_t header;
		memcpy( &header, bytes, sizeof( header ) );
		offset = (uint32_t)LittleLong( header.ofsFrames );
		limit = (uint32_t)LittleLong( header.ofsEnd );
		boundsSize = sizeof( md3Frame_t );
		if ( offset < sizeof( header ) ) return;
	} else if ( record->snapshot.format == RENDER_MODEL_IQM ) {
		neutralIqmHeader_t header;
		memcpy( &header, bytes, sizeof( header ) );
		offset = (uint32_t)LittleLong( header.ofsBounds );
		limit = (uint32_t)LittleLong( header.filesize );
		boundsSize = 8u * sizeof( float ); /* IQM bounds plus XY/full radii. */
		if ( offset < sizeof( header ) ) return;
	}
	if ( !offset || limit > byteCount || !ModelRange( limit, offset, 1u, boundsSize ) ) return;
	memcpy( bounds, (const byte *)bytes + offset, sizeof( bounds ) );
	for ( unsigned i = 0u; i < 6u; ++i ) bounds[i] = LittleFloat( bounds[i] );
	if ( !ModelFinite( bounds, 6u ) ) return;
	for ( unsigned axis = 0; axis < 3u; ++axis )
		if ( bounds[axis] > bounds[axis + 3u] ) return;
	memcpy( record->bounds, bounds, sizeof( bounds ) );
}

static qboolean DecodeMd3( const void *fileBytes, uint32_t byteCount,
		renderModelSnapshot_t *out ) {
	const byte *bytes = (const byte *)fileBytes;
	md3Header_t header;
	uint32_t totalVertices = 0u, totalIndices = 0u, offset;
	if ( byteCount < sizeof( header ) ) return qfalse;
	memcpy( &header, bytes, sizeof( header ) );
	header.ident = LittleLong( header.ident ); header.version = LittleLong( header.version );
	header.numFrames = LittleLong( header.numFrames );
	header.numTags = LittleLong( header.numTags );
	header.numSurfaces = LittleLong( header.numSurfaces );
	header.ofsTags = LittleLong( header.ofsTags );
	header.ofsSurfaces = LittleLong( header.ofsSurfaces );
	header.ofsEnd = LittleLong( header.ofsEnd );
	if ( header.ident != MD3_IDENT || header.version != MD3_VERSION
			|| header.numFrames <= 0
			|| (uint32_t)header.numFrames > RENDER_SUBMISSION_MAX_MODEL_FRAMES
			|| header.numTags < 0 || header.numTags > MD3_MAX_TAGS
			|| header.numSurfaces < 0
			|| header.numSurfaces > (int32_t)RENDER_SUBMISSION_MAX_MODEL_BATCHES
			|| header.ofsEnd > byteCount || header.ofsSurfaces > header.ofsEnd
			|| ( header.numTags && !ModelRange( header.ofsEnd, header.ofsTags,
				(uint32_t)header.numFrames * (uint32_t)header.numTags,
				sizeof( md3Tag_t ) ) ) ) return qfalse;
	out->format = RENDER_MODEL_MD3;
	out->frameCount = (uint32_t)header.numFrames;
	out->tagCount = (uint32_t)header.numTags;
	if ( out->tagCount ) {
		out->tags = (renderModelTag_t *)calloc(
			(size_t)out->frameCount * out->tagCount, sizeof( renderModelTag_t ) );
		if ( !out->tags ) return qfalse;
		for ( uint32_t i = 0u; i < out->frameCount * out->tagCount; ++i ) {
			md3Tag_t source;
			renderModelTag_t *target = &((renderModelTag_t *)out->tags)[i];
			memcpy( &source, bytes + header.ofsTags + (size_t)i * sizeof( source ),
				sizeof( source ) );
			(void)snprintf( target->name, sizeof( target->name ), "%.*s",
				(int)sizeof( source.name ), source.name );
			for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
				target->origin[axis] = LittleFloat( source.origin[axis] );
				for ( uint32_t component = 0u; component < 3u; ++component )
					target->axis[axis][component] =
						LittleFloat( source.axis[axis][component] );
			}
			if ( !ModelFinite( target->origin, 3u )
					|| !ModelFinite( &target->axis[0][0], 9u ) ) return qfalse;
		}
	}
	if ( header.numSurfaces == 0 ) {
		return qtrue;
	}
	offset = header.ofsSurfaces;
	for ( int32_t i = 0; i < header.numSurfaces; ++i ) {
		md3Surface_t surface;
		uint32_t end;
		if ( !ModelRange( header.ofsEnd, offset, 1u, sizeof( surface ) ) ) return qfalse;
		memcpy( &surface, bytes + offset, sizeof( surface ) );
		surface.ident = LittleLong( surface.ident );
		surface.numFrames = LittleLong( surface.numFrames );
		surface.numShaders = LittleLong( surface.numShaders );
		surface.numVerts = LittleLong( surface.numVerts );
		surface.numTriangles = LittleLong( surface.numTriangles );
		surface.ofsTriangles = LittleLong( surface.ofsTriangles );
		surface.ofsShaders = LittleLong( surface.ofsShaders );
		surface.ofsSt = LittleLong( surface.ofsSt );
		surface.ofsXyzNormals = LittleLong( surface.ofsXyzNormals );
		surface.ofsEnd = LittleLong( surface.ofsEnd );
		if ( surface.ident != MD3_IDENT || surface.numFrames != header.numFrames
				|| surface.numVerts <= 0 || surface.numTriangles <= 0
				|| surface.numVerts > MD3_MAX_VERTS
				|| surface.numTriangles > MD3_MAX_TRIANGLES
				|| surface.numShaders < 0 || surface.numShaders > MD3_MAX_SHADERS
				|| surface.ofsEnd < sizeof( surface )
				|| surface.ofsEnd > header.ofsEnd - offset ) return qfalse;
		end = offset + surface.ofsEnd;
		if ( !ModelRange( end, offset + surface.ofsTriangles,
				(uint32_t)surface.numTriangles, sizeof( md3Triangle_t ) )
				|| !ModelRange( end, offset + surface.ofsSt,
					(uint32_t)surface.numVerts, sizeof( md3St_t ) )
				|| !ModelRange( end, offset + surface.ofsXyzNormals,
					(uint32_t)surface.numVerts * (uint32_t)header.numFrames,
					sizeof( md3XyzNormal_t ) )
				|| ( surface.numShaders && !ModelRange( end,
					offset + surface.ofsShaders, (uint32_t)surface.numShaders,
					sizeof( md3Shader_t ) ) ) ) return qfalse;
		if ( (uint32_t)surface.numVerts > RENDER_SUBMISSION_MAX_MODEL_VERTICES
				- totalVertices || (uint32_t)surface.numTriangles * 3u
				> RENDER_SUBMISSION_MAX_MODEL_INDICES - totalIndices ) return qfalse;
		totalVertices += (uint32_t)surface.numVerts;
		totalIndices += (uint32_t)surface.numTriangles * 3u;
		offset = end;
	}
	out->vertexCount = totalVertices; out->indexCount = totalIndices;
	out->batchCount = (uint32_t)header.numSurfaces;
	out->positions = (float *)calloc( (size_t)out->frameCount * totalVertices * 3u,
		sizeof( float ) );
	out->normals = (float *)calloc( (size_t)out->frameCount * totalVertices * 3u,
		sizeof( float ) );
	out->texCoords = (float *)calloc( (size_t)totalVertices * 2u, sizeof( float ) );
	out->indices = (uint32_t *)calloc( totalIndices, sizeof( uint32_t ) );
	out->batches = (renderModelBatch_t *)calloc( out->batchCount,
		sizeof( renderModelBatch_t ) );
	if ( !out->positions || !out->normals || !out->texCoords
			|| !out->indices || !out->batches ) return qfalse;
	offset = header.ofsSurfaces;
	uint32_t vertexBase = 0u, indexBase = 0u;
	for ( uint32_t i = 0u; i < out->batchCount; ++i ) {
		md3Surface_t surface; renderModelBatch_t *batch =
			(renderModelBatch_t *)&out->batches[i];
		memcpy( &surface, bytes + offset, sizeof( surface ) );
		surface.numVerts = LittleLong( surface.numVerts );
		surface.numTriangles = LittleLong( surface.numTriangles );
		surface.numShaders = LittleLong( surface.numShaders );
		surface.ofsTriangles = LittleLong( surface.ofsTriangles );
		surface.ofsShaders = LittleLong( surface.ofsShaders );
		surface.ofsSt = LittleLong( surface.ofsSt );
		surface.ofsXyzNormals = LittleLong( surface.ofsXyzNormals );
		surface.ofsEnd = LittleLong( surface.ofsEnd );
		batch->firstVertex = vertexBase; batch->vertexCount = (uint32_t)surface.numVerts;
		batch->firstIndex = indexBase;
		batch->indexCount = (uint32_t)surface.numTriangles * 3u;
		(void)snprintf( batch->surfaceName, sizeof( batch->surfaceName ), "%.*s",
			(int)MIN( sizeof( surface.name ), sizeof( batch->surfaceName ) - 1u ), surface.name );
		for ( char *cursor = batch->surfaceName; *cursor; ++cursor )
			if ( *cursor >= 'A' && *cursor <= 'Z' ) *cursor += 'a' - 'A';
		if ( surface.numShaders ) {
			const md3Shader_t *shader = (const md3Shader_t *)( bytes + offset
				+ surface.ofsShaders );
			(void)snprintf( batch->materialName, sizeof( batch->materialName ),
				"%.*s", (int)sizeof( shader->name ), shader->name );
		}
		if ( !batch->materialName[0] )
			(void)snprintf( batch->materialName, sizeof( batch->materialName ), "*white" );
		for ( uint32_t vertex = 0u; vertex < batch->vertexCount; ++vertex ) {
			md3St_t st; memcpy( &st, bytes + offset + surface.ofsSt
				+ (size_t)vertex * sizeof( st ), sizeof( st ) );
			((float *)out->texCoords)[( vertexBase + vertex ) * 2u + 0u] = LittleFloat( st.st[0] );
			((float *)out->texCoords)[( vertexBase + vertex ) * 2u + 1u] = LittleFloat( st.st[1] );
			for ( uint32_t frame = 0u; frame < out->frameCount; ++frame ) {
				md3XyzNormal_t xyz; size_t source = (size_t)frame * batch->vertexCount + vertex;
				memcpy( &xyz, bytes + offset + surface.ofsXyzNormals
					+ source * sizeof( xyz ), sizeof( xyz ) );
				for ( uint32_t axis = 0u; axis < 3u; ++axis )
					((float *)out->positions)[((size_t)frame * totalVertices
						+ vertexBase + vertex ) * 3u + axis]
						= (float)(int16_t)LittleShort( xyz.xyz[axis] ) * (float)MD3_XYZ_SCALE;
				{
					const uint16_t packed = (uint16_t)LittleShort( xyz.normal );
					const float latitude = (float)( ( packed >> 8u ) & 0xffu )
						* ( 2.0f * (float)M_PI / 255.0f );
					const float longitude = (float)( packed & 0xffu )
						* ( 2.0f * (float)M_PI / 255.0f );
					float *normal = (float *)out->normals + ( (size_t)frame
						* totalVertices + vertexBase + vertex ) * 3u;
					normal[0] = cosf( latitude ) * sinf( longitude );
					normal[1] = sinf( latitude ) * sinf( longitude );
					normal[2] = cosf( longitude );
				}
			}
		}
		for ( uint32_t triangle = 0u; triangle < (uint32_t)surface.numTriangles; ++triangle ) {
			md3Triangle_t tri; memcpy( &tri, bytes + offset + surface.ofsTriangles
				+ (size_t)triangle * sizeof( tri ), sizeof( tri ) );
			for ( uint32_t corner = 0u; corner < 3u; ++corner ) {
				uint32_t local = LittleLong( tri.indexes[corner] );
				if ( local >= batch->vertexCount ) return qfalse;
				((uint32_t *)out->indices)[indexBase + triangle * 3u + corner]
					= vertexBase + local;
			}
		}
		vertexBase += batch->vertexCount; indexBase += batch->indexCount;
		offset += surface.ofsEnd;
	}
	return ModelFinite( out->positions,
		(size_t)out->frameCount * out->vertexCount * 3u )
		&& ModelFinite( out->normals,
			(size_t)out->frameCount * out->vertexCount * 3u )
		&& ModelFinite( out->texCoords, (size_t)out->vertexCount * 2u );
}

static qboolean GenerateNormals( renderModelSnapshot_t *out ) {
	float *normals;
	if ( !out || !out->positions || !out->indices || !out->normals ) return qfalse;
	normals = (float *)out->normals;
	for ( uint32_t triangle = 0u; triangle + 2u < out->indexCount; triangle += 3u ) {
		const uint32_t ia = out->indices[triangle + 0u];
		const uint32_t ib = out->indices[triangle + 1u];
		const uint32_t ic = out->indices[triangle + 2u];
		const float *a = out->positions + (size_t)ia * 3u;
		const float *b = out->positions + (size_t)ib * 3u;
		const float *c = out->positions + (size_t)ic * 3u;
		const float ab[3] = { b[0] - a[0], b[1] - a[1], b[2] - a[2] };
		const float ac[3] = { c[0] - a[0], c[1] - a[1], c[2] - a[2] };
		const float face[3] = {
			ab[1] * ac[2] - ab[2] * ac[1],
			ab[2] * ac[0] - ab[0] * ac[2],
			ab[0] * ac[1] - ab[1] * ac[0]
		};
		for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
			normals[(size_t)ia * 3u + axis] += face[axis];
			normals[(size_t)ib * 3u + axis] += face[axis];
			normals[(size_t)ic * 3u + axis] += face[axis];
		}
	}
	for ( uint32_t vertex = 0u; vertex < out->vertexCount; ++vertex ) {
		float *normal = normals + (size_t)vertex * 3u;
		const float length = sqrtf( normal[0] * normal[0]
			+ normal[1] * normal[1] + normal[2] * normal[2] );
		if ( length > 0.000001f ) for ( uint32_t axis = 0u; axis < 3u; ++axis )
			normal[axis] /= length;
		else normal[2] = 1.0f;
	}
	return qtrue;
}

#include "render_iqm_pose.inc"

static qboolean DecodeIqm( const void *fileBytes, uint32_t byteCount,
		renderModelSnapshot_t *out ) {
	static const char magic[16] = "INTERQUAKEMODEL";
	const byte *bytes = (const byte *)fileBytes;
	neutralIqmHeader_t header;
	const float *positions = NULL, *normals = NULL, *texCoords = NULL;
	const byte *colors = NULL, *ids = NULL, *weights = NULL;
	if ( byteCount < sizeof( header ) ) return qfalse;
	memcpy( &header, bytes, sizeof( header ) );
	if ( memcmp( header.magic, magic, sizeof( magic ) ) ) return qfalse;
	uint32_t *fields = &header.version;
	for ( size_t i = 0u; i < ( sizeof( header ) - sizeof( header.magic ) )
			/ sizeof( uint32_t ); ++i ) fields[i] = LittleLong( fields[i] );
	if ( header.version != IQM_VERSION || header.filesize > byteCount
			|| !header.numVertexes || header.numVertexes > RENDER_SUBMISSION_MAX_MODEL_VERTICES
			|| !header.numTriangles || header.numTriangles > RENDER_SUBMISSION_MAX_MODEL_INDICES / 3u
			|| !header.numMeshes || header.numMeshes > RENDER_SUBMISSION_MAX_MODEL_BATCHES
			|| !ModelRange( header.filesize, header.ofsVertexArrays,
				header.numVertexArrays, sizeof( neutralIqmVertexArray_t ) )
			|| !ModelRange( header.filesize, header.ofsTriangles,
				header.numTriangles, sizeof( neutralIqmTriangle_t ) )
			|| !ModelRange( header.filesize, header.ofsMeshes,
				header.numMeshes, sizeof( neutralIqmMesh_t ) )
			|| !ModelRange( header.filesize, header.ofsText,
				header.numText, sizeof( char ) ) ) return qfalse;
	for ( uint32_t i = 0u; i < header.numVertexArrays; ++i ) {
		neutralIqmVertexArray_t array;
		memcpy( &array, bytes + header.ofsVertexArrays
			+ (size_t)i * sizeof( array ), sizeof( array ) );
		array.type = LittleLong( array.type ); array.format = LittleLong( array.format );
		array.size = LittleLong( array.size ); array.offset = LittleLong( array.offset );
		if ( array.format == NEUTRAL_IQM_FLOAT && (array.offset & 3u) ) return qfalse;
		if ( array.type == 4 || array.type == 5 ) {
			if ( array.size != 4 || array.format != NEUTRAL_IQM_UBYTE
					|| !ModelRange(header.filesize,array.offset,header.numVertexes,4) ) return qfalse;
			if ( array.type == 4 ) ids = bytes + array.offset;
			else weights = bytes + array.offset;
		}
		if ( array.type == NEUTRAL_IQM_COLOR ) {
			if ( colors || array.format != NEUTRAL_IQM_UBYTE || array.size != 4u
					|| !ModelRange( header.filesize, array.offset,
						header.numVertexes, sizeof( color4ub_t ) ) ) return qfalse;
			colors = bytes + array.offset;
		}
		if ( array.type == NEUTRAL_IQM_POSITION && array.format == NEUTRAL_IQM_FLOAT
				&& array.size == 3u && ModelRange( header.filesize, array.offset,
					header.numVertexes, 3u * sizeof( float ) ) ) positions =
					(const float *)( bytes + array.offset );
		if ( array.type == NEUTRAL_IQM_TEXCOORD && array.format == NEUTRAL_IQM_FLOAT
				&& array.size == 2u && ModelRange( header.filesize, array.offset,
					header.numVertexes, 2u * sizeof( float ) ) ) texCoords =
					(const float *)( bytes + array.offset );
		if ( array.type == NEUTRAL_IQM_NORMAL && array.format == NEUTRAL_IQM_FLOAT
				&& array.size == 3u && ModelRange( header.filesize, array.offset,
					header.numVertexes, 3u * sizeof( float ) ) ) normals =
					(const float *)( bytes + array.offset );
	}
	if ( !positions ) return qfalse;
	if ( colors ) {
		out->colors = (color4ub_t *)malloc( (size_t)header.numVertexes * sizeof( color4ub_t ) );
		if ( !out->colors ) return qfalse;
		memcpy( (void *)out->colors, colors, (size_t)header.numVertexes * sizeof( color4ub_t ) );
	}
	out->format = RENDER_MODEL_IQM; out->frameCount = 1u;
	out->vertexCount = header.numVertexes; out->indexCount = header.numTriangles * 3u;
	out->batchCount = header.numMeshes;
	out->positions = (float *)calloc( (size_t)out->vertexCount * 3u, sizeof( float ) );
	out->normals = (float *)calloc( (size_t)out->vertexCount * 3u, sizeof( float ) );
	out->texCoords = (float *)calloc( (size_t)out->vertexCount * 2u, sizeof( float ) );
	out->indices = (uint32_t *)calloc( out->indexCount, sizeof( uint32_t ) );
	out->batches = (renderModelBatch_t *)calloc( out->batchCount,
		sizeof( renderModelBatch_t ) );
	if ( !out->positions || !out->normals || !out->texCoords
			|| !out->indices || !out->batches ) return qfalse;
	for ( uint32_t vertex = 0u; vertex < out->vertexCount; ++vertex ) {
		for ( uint32_t axis = 0u; axis < 3u; ++axis )
			((float *)out->positions)[vertex * 3u + axis] =
				LittleFloat( positions[vertex * 3u + axis] );
		if ( texCoords ) for ( uint32_t axis = 0u; axis < 2u; ++axis )
			((float *)out->texCoords)[vertex * 2u + axis] =
				LittleFloat( texCoords[vertex * 2u + axis] );
		if ( normals ) for ( uint32_t axis = 0u; axis < 3u; ++axis )
			((float *)out->normals)[vertex * 3u + axis] =
				LittleFloat( normals[vertex * 3u + axis] );
	}
	for ( uint32_t triangle = 0u; triangle < header.numTriangles; ++triangle ) {
		neutralIqmTriangle_t tri; memcpy( &tri, bytes + header.ofsTriangles
			+ (size_t)triangle * sizeof( tri ), sizeof( tri ) );
		for ( uint32_t corner = 0u; corner < 3u; ++corner ) {
			uint32_t index = LittleLong( tri.vertex[corner] );
			if ( index >= out->vertexCount ) return qfalse;
			((uint32_t *)out->indices)[triangle * 3u + corner] = index;
		}
	}
	for ( uint32_t i = 0u; i < out->batchCount; ++i ) {
		neutralIqmMesh_t mesh; renderModelBatch_t *batch =
			(renderModelBatch_t *)&out->batches[i];
		memcpy( &mesh, bytes + header.ofsMeshes + (size_t)i * sizeof( mesh ),
			sizeof( mesh ) );
		if ( !wired_iqm_name(bytes,&header,LittleLong(mesh.name),batch->surfaceName,
				sizeof(batch->surfaceName)) ) return qfalse;
		mesh.material = LittleLong( mesh.material );
		mesh.firstVertex = LittleLong( mesh.firstVertex );
		mesh.numVertexes = LittleLong( mesh.numVertexes );
		mesh.firstTriangle = LittleLong( mesh.firstTriangle );
		mesh.numTriangles = LittleLong( mesh.numTriangles );
		if ( mesh.firstVertex > out->vertexCount
				|| mesh.numVertexes > out->vertexCount - mesh.firstVertex
				|| mesh.firstTriangle > header.numTriangles
				|| mesh.numTriangles > header.numTriangles - mesh.firstTriangle
				|| mesh.material >= header.numText ) return qfalse;
		batch->firstVertex = mesh.firstVertex; batch->vertexCount = mesh.numVertexes;
		batch->firstIndex = mesh.firstTriangle * 3u;
		batch->indexCount = mesh.numTriangles * 3u;
		const char *material = (const char *)( bytes + header.ofsText + mesh.material );
		size_t available = header.numText - mesh.material;
		size_t length = strnlen( material, available );
		if ( length == available || length >= sizeof( batch->materialName ) ) return qfalse;
		memcpy( batch->materialName, material, length + 1u );
		if ( !batch->materialName[0] )
			(void)snprintf( batch->materialName, sizeof( batch->materialName ), "*white" );
	}
	if ( !normals && !GenerateNormals( out ) ) return qfalse;
	if ( !wired_iqm_frames(bytes,&header,ids,weights,out) ) return qfalse;
	return ModelFinite( out->positions, (size_t)out->vertexCount * 3u )
		&& ModelFinite( out->normals, (size_t)out->vertexCount * 3u )
		&& ModelFinite( out->texCoords, (size_t)out->vertexCount * 2u );
}

#include "render_mdl_pose.inc"

qhandle_t RenderSubmission_RegisterModelData( renderSubmissionState_t *state,
		const char *name, const void *bytes, uint32_t byteCount ) {
	renderModelSnapshot_t candidate;
	renderModelRecord_t *record;
	qhandle_t handle;
	uint64_t ownedBytes;
	if ( !state || !state->initialized || !name || !name[0]
			|| strlen( name ) >= MAX_QPATH || !bytes || !byteCount ) return 0;
	for ( uint32_t i = 0u; i < state->modelCount; ++i )
		if ( !strcasecmp( state->models[i].name, name ) )
			return state->models[i].snapshot.handle;
	if ( state->modelCount >= RENDER_SUBMISSION_MAX_MODELS ) return 0;
	memset( &candidate, 0, sizeof( candidate ) );
	if ( byteCount >= 4 && wired_mdl_int(bytes) == MDL_IDENT ) {
		wired_mdl_t *mdl = malloc( sizeof(*mdl) );
		qboolean ok = mdl && wired_mdl_parse( mdl, bytes, byteCount, name )
			&& wired_mdl_snapshot( state, mdl, &candidate );
		free( mdl );
		if ( !ok ) { wired_model_free_snapshot( &candidate ); return 0; }
	} else if ( !DecodeMd3( bytes, byteCount, &candidate )
			&& ( wired_model_free_snapshot( &candidate ),
				memset( &candidate, 0, sizeof( candidate ) ),
				!DecodeIqm( bytes, byteCount, &candidate ) ) ) {
		wired_model_free_snapshot( &candidate ); return 0;
	}
	ownedBytes = SnapshotBytes( &candidate );
	if ( ownedBytes > RENDER_SUBMISSION_MAX_MODEL_BYTES - state->modelBytes ) {
		wired_model_free_snapshot( &candidate ); return 0;
	}
	handle = RegisterModelAsset( state, name );
	if ( !handle ) { wired_model_free_snapshot( &candidate ); return 0; }
	record = &state->models[state->modelCount++]; memset( record, 0, sizeof( *record ) );
	(void)snprintf( record->name, sizeof( record->name ), "%s", name );
	candidate.handle = handle; candidate.generation = state->nextModelGeneration++;
	candidate.ready = qtrue; candidate.digest = SnapshotDigest( name, &candidate );
	record->snapshot = candidate; state->modelBytes += (uint32_t)ownedBytes;
	CacheFileModelBounds( record, bytes, byteCount );
	state->modelDigest = ModelHash( state->modelDigest, &candidate.digest,
		sizeof( candidate.digest ) );
	return handle;
}

/* Bounds queries are not draw submissions. In particular *0 is metadata for
 * the already resident world, never a second copy of all world geometry. */
qhandle_t RenderSubmission_RegisterBspModel( renderSubmissionState_t *state,
		const char *name ) {
	const renderSubmissionWorldSlot_t *slot;
	const dmodel_t *source;
	renderModelRecord_t *record;
	uint32_t index = 0u;
	qhandle_t handle;
	if ( !state || !state->initialized || !name || name[0] != '*'
			|| !name[1] || strlen( name ) >= MAX_QPATH
			|| state->activeWorldIndex < 0 ) return 0;
	slot = &state->worlds[state->activeWorldIndex];
	if ( !slot->loaded || !slot->map || !slot->map->subModels
			|| slot->map->numSubModels <= 0 ) return 0;
	for ( const char *p = name + 1; *p; ++p ) {
		if ( *p < '0' || *p > '9' || index > ( UINT32_MAX - 9u ) / 10u ) return 0;
		index = index * 10u + (uint32_t)( *p - '0' );
	}
	if ( index >= (uint32_t)slot->map->numSubModels ) return 0;
	source = &slot->map->subModels[index];
	if ( !ModelFinite( source->mins, 3u ) || !ModelFinite( source->maxs, 3u ) ) return 0;
	for ( unsigned axis = 0; axis < 3u; ++axis )
		if ( source->mins[axis] > source->maxs[axis] ) return 0;
	for ( uint32_t i = 0u; i < state->modelCount; ++i ) {
		record = &state->models[i];
		if ( record->worldLifecycleGeneration == slot->lifecycleGeneration
				&& record->worldIndex == state->activeWorldIndex
				&& !strcmp( record->name, name ) ) return record->snapshot.handle;
	}
	/* Trigger volumes have bounds and brushes but no draw surfaces. Keep
	 * their model handles for ModelBounds without publishing empty meshes. */
	if ( index && !source->numSurfaces && ( source->numBrushes <= 0
			|| source->firstBrush < 0 || source->numBrushes > slot->map->numBrushes
			|| source->firstBrush > slot->map->numBrushes - source->numBrushes
			|| source->firstSurface < 0 || source->firstSurface > slot->map->numSurfaces ) ) return 0;
	if ( index && source->numSurfaces ) {
		handle = RenderSubmission_RegisterInlineModel( state, name,
			(uint32_t)source->firstSurface, (uint32_t)source->numSurfaces );
		if ( !handle ) return 0;
		record = NULL;
		for ( uint32_t i = 0u; i < state->modelCount; ++i )
			if ( state->models[i].snapshot.handle == handle ) record = &state->models[i];
		if ( !record ) return 0;
	} else {
		if ( state->modelCount >= RENDER_SUBMISSION_MAX_MODELS
				|| state->nextModelGeneration == UINT64_MAX ) return 0;
		handle = RegisterModelAsset( state, name );
		if ( !handle ) return 0;
		record = &state->models[state->modelCount++];
		memset( record, 0, sizeof( *record ) );
		(void)snprintf( record->name, sizeof( record->name ), "%s", name );
		record->snapshot.handle = handle;
		record->snapshot.format = RENDER_MODEL_INLINE_BSP;
		record->snapshot.generation = state->nextModelGeneration++;
		/* No renderable snapshot is published for a bounds-only model. */
		record->snapshot.digest = SnapshotDigest( name, &record->snapshot );
		state->modelDigest = ModelHash( state->modelDigest,
			&record->snapshot.digest, sizeof( uint64_t ) );
	}
	memcpy( record->bounds[0], source->mins, sizeof( vec3_t ) );
	memcpy( record->bounds[1], source->maxs, sizeof( vec3_t ) );
	record->worldIndex = state->activeWorldIndex;
	record->worldLifecycleGeneration = slot->lifecycleGeneration;
	return handle;
}

void RenderSubmission_ModelBounds( const renderSubmissionState_t *state,
		qhandle_t handle, vec3_t mins, vec3_t maxs ) {
	if ( mins ) memset( mins, 0, sizeof( vec3_t ) );
	if ( maxs ) memset( maxs, 0, sizeof( vec3_t ) );
	if ( !state || !state->initialized || !mins || !maxs || handle <= 0 ) return;
	for ( uint32_t i = 0u; i < state->modelCount; ++i ) {
		const renderModelRecord_t *record = &state->models[i];
		if ( record->snapshot.handle != handle ) continue;
		if ( record->worldLifecycleGeneration ) {
			const renderSubmissionWorldSlot_t *slot = &state->worlds[record->worldIndex];
			if ( !slot->loaded || slot->lifecycleGeneration != record->worldLifecycleGeneration ) return;
		}
		memcpy( mins, record->bounds[0], sizeof( vec3_t ) );
		memcpy( maxs, record->bounds[1], sizeof( vec3_t ) );
		return;
	}
}

void RenderSubmission_ReleaseWorldModels( renderSubmissionState_t *state, int worldIndex ) {
	uint32_t kept = 0u;
	if ( !state ) return;
	state->modelDigest = MODEL_FNV_OFFSET;
	for ( uint32_t i = 0u; i < state->modelCount; ++i ) {
		renderModelRecord_t *record = &state->models[i];
		if ( record->worldLifecycleGeneration && record->worldIndex == worldIndex ) {
			state->modelBytes -= (uint32_t)SnapshotBytes( &record->snapshot );
			wired_model_free_snapshot( &record->snapshot );
		} else {
			state->modelDigest = ModelHash( state->modelDigest,
				&record->snapshot.digest, sizeof( uint64_t ) );
			if ( kept != i ) state->models[kept] = *record;
			kept++;
		}
	}
	memset( state->models + kept, 0, (state->modelCount - kept) * sizeof( state->models[0] ) );
	state->modelCount = kept;
}

qhandle_t RenderSubmission_RegisterInlineModel( renderSubmissionState_t *state,
		const char *name, uint32_t firstSurface, uint32_t surfaceCount ) {
	return wired_register_brush_geometry( state, name, NULL, firstSurface, surfaceCount );
}

qhandle_t wired_register_brush_geometry( renderSubmissionState_t *state, const char *name,
		const mapFile_t *prop, uint32_t firstSurface, uint32_t surfaceCount ) {
	/* An inline BSP model (a brush entity: door, plat, train, ...) owns a surface range of the loaded map. Model 0 is the static
	 * world and is the only range lowered into the world snapshot, so the model is lowered here from the map itself, with the
	 * world's per-surface lowering; it keeps only its own vertices, and its surfaces are merged into one batch per material. */
	renderModelSnapshot_t candidate;
	renderModelRecord_t *record;
	const renderSubmissionWorldSlot_t *slot;
	const mapFile_t *bsp;
	renderWorldVertex_t *worldVertices = NULL;
	uint32_t *worldIndices = NULL;
	renderWorldBatch_t *worldBatches = NULL;
	renderModelBatch_t *materials = NULL;
	uint32_t vertexCount = 0u, indexCount = 0u, drawableCount = 0u, materialCount = 0u;
	uint32_t vertexCursor = 0u, indexCursor = 0u, batchCursor = 0u;
	uint64_t ownedBytes;
	qhandle_t handle;
	if ( !state || !state->initialized || !name || !name[0] || ( !prop && name[0] != '*' )
			|| !name[1] || strlen( name ) >= MAX_QPATH || !surfaceCount
			|| state->activeWorldIndex < 0
			|| ( !prop && ( firstSurface > state->worldSurfaceCount
				|| surfaceCount > state->worldSurfaceCount - firstSurface ) )
			|| !state->worldSnapshot.ready ) return 0;
	slot = &state->worlds[state->activeWorldIndex];
	bsp = prop ? prop : slot->map;
	if ( !slot->loaded || !bsp || bsp->numSurfaces <= 0 || firstSurface > (uint32_t)bsp->numSurfaces
			|| surfaceCount > (uint32_t)bsp->numSurfaces - firstSurface ) return 0;
	for ( uint32_t i = 0u; i < state->modelCount; ++i )
		if ( state->models[i].worldLifecycleGeneration == slot->lifecycleGeneration
				&& state->models[i].worldIndex == state->activeWorldIndex
				&& !strcasecmp( state->models[i].name, name ) )
			return state->models[i].snapshot.handle;
	if ( state->modelCount >= RENDER_SUBMISSION_MAX_MODELS ) return 0;
	for ( uint32_t s = firstSurface; s < firstSurface + surfaceCount; ++s ) {
		qboolean skip, patch;
		uint32_t addVertices, addIndices;
		if ( !RenderSubmission_WorldSurfaceSize( bsp, (int)s, &skip, &patch, &addVertices, &addIndices ) ) return 0;
		if ( skip ) continue;
		if ( addVertices > RENDER_SUBMISSION_MAX_MODEL_VERTICES - vertexCount
				|| addIndices > RENDER_SUBMISSION_MAX_MODEL_INDICES - indexCount ) return 0;
		vertexCount += addVertices; indexCount += addIndices; drawableCount++;
	}
	if ( !drawableCount || !vertexCount || !indexCount ) return 0;
	worldVertices = (renderWorldVertex_t *)calloc( vertexCount, sizeof( *worldVertices ) );
	worldIndices = (uint32_t *)calloc( indexCount, sizeof( *worldIndices ) );
	worldBatches = (renderWorldBatch_t *)calloc( drawableCount, sizeof( *worldBatches ) );
	materials = (renderModelBatch_t *)calloc( RENDER_SUBMISSION_MAX_MODEL_BATCHES, sizeof( *materials ) );
	memset( &candidate, 0, sizeof( candidate ) );
	if ( !worldVertices || !worldIndices || !worldBatches || !materials ) goto reject;
	for ( uint32_t s = firstSurface; s < firstSurface + surfaceCount; ++s ) {
		qboolean skip, patch;
		uint32_t addVertices, addIndices;
		(void)RenderSubmission_WorldSurfaceSize( bsp, (int)s, &skip, &patch, &addVertices, &addIndices );
		if ( skip ) continue;
		if ( !RenderSubmission_LowerWorldSurface( state, bsp, (int)s, worldVertices, &vertexCursor,
				worldIndices, &indexCursor, &worldBatches[batchCursor] ) ) goto reject;
		renderModelBatch_t prepared = { 0 };
		prepared.material = worldBatches[batchCursor].baseMaterial;
		if ( state->prepareBrush && bsp->embeddedTextures && !patch &&
		     drawableCount <= RENDER_SUBMISSION_MAX_MODEL_BATCHES ) {
			if ( !prop && state->separateBrushLightmaps )
				prepared.brushLightmap = worldBatches[batchCursor].lightmapMaterial;
			state->prepareBrush( state, bsp, (int)s, worldVertices + vertexCursor - addVertices, &prepared );
		}
		if ( prop && !prepared.material ) goto reject;
		worldBatches[batchCursor++].baseMaterial = prepared.material;
		uint32_t m = 0u;
		while ( m < materialCount && materials[m].material != prepared.material ) m++;
		if ( m == materialCount ) {
			if ( materialCount == RENDER_SUBMISSION_MAX_MODEL_BATCHES ) goto reject;
			materials[materialCount++] = prepared;
		}
	}
	candidate.flushBrush = !prop && bsp->embeddedTextures ? qtrue : qfalse;
	candidate.format = RENDER_MODEL_INLINE_BSP; candidate.frameCount = 1u;
	candidate.vertexCount = vertexCursor; candidate.indexCount = indexCursor;
	candidate.batchCount = materialCount;
	candidate.positions = (float *)calloc( (size_t)candidate.vertexCount * 3u,
		sizeof( float ) );
	candidate.normals = (float *)calloc( (size_t)candidate.vertexCount * 3u,
		sizeof( float ) );
	candidate.texCoords = (float *)calloc( (size_t)candidate.vertexCount * 2u,
		sizeof( float ) );
	for ( uint32_t m = 0; m < materialCount; ++m ) {
		if ( !materials[m].brushLightmap ) continue;
		candidate.lightmapCoords = (float *)calloc( (size_t)candidate.vertexCount * 2u, sizeof( float ) );
		if ( !candidate.lightmapCoords ) goto reject;
		break;
	}
	candidate.colors = (color4ub_t *)calloc( candidate.vertexCount, sizeof( color4ub_t ) );
	candidate.indices = (uint32_t *)calloc( candidate.indexCount, sizeof( uint32_t ) );
	candidate.batches = (renderModelBatch_t *)calloc( candidate.batchCount,
		sizeof( renderModelBatch_t ) );
	if ( !candidate.positions || !candidate.normals || !candidate.texCoords || !candidate.indices
			|| !candidate.batches || !candidate.colors ) goto reject;
	for ( uint32_t vertex = 0u; vertex < candidate.vertexCount; ++vertex ) {
		memcpy( ((color4ub_t *)candidate.colors)[vertex].rgba,
			worldVertices[vertex].color, sizeof( color4ub_t ) );
		memcpy( (float *)candidate.positions + (size_t)vertex * 3u,
			worldVertices[vertex].position, 3u * sizeof( float ) );
		memcpy( (float *)candidate.normals + (size_t)vertex * 3u,
			worldVertices[vertex].normal, 3u * sizeof( float ) );
		if ( candidate.lightmapCoords )
			memcpy( (float *)candidate.lightmapCoords + (size_t)vertex * 2u,
				worldVertices[vertex].lightmapCoord, 2u * sizeof( float ) );
		memcpy( (float *)candidate.texCoords + (size_t)vertex * 2u,
			worldVertices[vertex].texCoord, 2u * sizeof( float ) );
	}
	{
		uint32_t modelIndexCursor = 0u;
		for ( uint32_t m = 0u; m < materialCount; ++m ) {
			renderModelBatch_t *batch = &((renderModelBatch_t *)candidate.batches)[m];
			*batch = materials[m];
			batch->firstVertex = 0u; batch->vertexCount = candidate.vertexCount;
			batch->firstIndex = modelIndexCursor;
			(void)snprintf( batch->materialName, sizeof( batch->materialName ), "*inline" );
			for ( uint32_t i = 0u; i < batchCursor; ++i ) {
				if ( worldBatches[i].baseMaterial != batch->material ) continue;
				memcpy( (uint32_t *)candidate.indices + modelIndexCursor,
					worldIndices + worldBatches[i].firstIndex,
					(size_t)worldBatches[i].indexCount * sizeof( uint32_t ) );
				modelIndexCursor += worldBatches[i].indexCount;
			}
			batch->indexCount = modelIndexCursor - batch->firstIndex;
		}
	}
	free( worldVertices ); free( worldIndices ); free( worldBatches ); free( materials );
	worldVertices = NULL; worldIndices = NULL; worldBatches = NULL; materials = NULL;
	ownedBytes = SnapshotBytes( &candidate );
	if ( ownedBytes > RENDER_SUBMISSION_MAX_MODEL_BYTES - state->modelBytes ) {
		wired_model_free_snapshot( &candidate ); return 0;
	}
	handle = RegisterModelAsset( state, name );
	if ( !handle ) { wired_model_free_snapshot( &candidate ); return 0; }
	record = &state->models[state->modelCount++]; memset( record, 0, sizeof( *record ) );
	(void)snprintf( record->name, sizeof( record->name ), "%s", name );
	candidate.handle = handle; candidate.generation = state->nextModelGeneration++;
	candidate.ready = qtrue; candidate.digest = SnapshotDigest( name, &candidate );
	record->snapshot = candidate; state->modelBytes += (uint32_t)ownedBytes;
	record->worldIndex = state->activeWorldIndex;
	record->worldLifecycleGeneration = state->worlds[state->activeWorldIndex].lifecycleGeneration;
	CacheModelBounds( record );
	state->modelDigest = ModelHash( state->modelDigest, &candidate.digest,
		sizeof( candidate.digest ) );
	return handle;
reject:
	wired_model_free_snapshot( &candidate );
	free( worldVertices ); free( worldIndices ); free( worldBatches ); free( materials );
	return 0;
}

qboolean RenderSubmission_SetModelBatchMaterial( renderSubmissionState_t *state,
		qhandle_t model, uint32_t batchIndex, qhandle_t material ) {
	return wired_model_batch_maps(state,model,batchIndex,material,0,0);
}

qboolean wired_model_batch_maps( renderSubmissionState_t *state, qhandle_t model,
		uint32_t batchIndex, qhandle_t material, qhandle_t normal, qhandle_t orm ) {
	if ( !state || !state->initialized || model <= 0 || material <= 0
			|| state->nextModelGeneration == UINT64_MAX ) return qfalse;
	for ( uint32_t i = 0u; i < state->modelCount; ++i ) {
		renderModelSnapshot_t *snapshot = &state->models[i].snapshot;
		if ( snapshot->handle != model ) continue;
		if ( batchIndex >= snapshot->batchCount ) return qfalse;
		renderModelBatch_t *batch = (renderModelBatch_t *)&snapshot->batches[batchIndex];
		batch->material = material;
		batch->normalMap = normal;
		batch->ormMap = orm;
		snapshot->generation = state->nextModelGeneration++;
		snapshot->digest = SnapshotDigest( state->models[i].name, snapshot );
		state->modelDigest = MODEL_FNV_OFFSET;
		for ( uint32_t j = 0u; j < state->modelCount; ++j )
			state->modelDigest = ModelHash( state->modelDigest,
				&state->models[j].snapshot.digest, sizeof( uint64_t ) );
		return qtrue;
	}
	return qfalse;
}

qboolean RenderSubmission_ModelSnapshot( const renderSubmissionState_t *state,
		qhandle_t handle, renderModelSnapshot_t *outSnapshot ) {
	if ( !state || !state->initialized || handle <= 0 || !outSnapshot ) return qfalse;
	for ( uint32_t i = 0u; i < state->modelCount; ++i ) {
		if ( state->models[i].snapshot.handle != handle ) continue;
		if ( !state->models[i].snapshot.ready ) return qfalse;
		*outSnapshot = state->models[i].snapshot; return qtrue;
	}
	return qfalse;
}

int RenderSubmission_LerpTag( const renderSubmissionState_t *state,
		orientation_t *tag, qhandle_t model, int startFrame, int endFrame,
		float fraction, const char *name ) {
	renderModelSnapshot_t snapshot;
	const renderModelTag_t *start = NULL, *end = NULL;
	if ( tag ) {
		memset( tag, 0, sizeof( *tag ) );
		tag->axis[0][0] = tag->axis[1][1] = tag->axis[2][2] = 1.0f;
	}
	if ( !tag || !name || !name[0] || !isfinite( fraction )
			|| !RenderSubmission_ModelSnapshot( state, model, &snapshot )
			|| !snapshot.tags
			|| !snapshot.tagCount || !snapshot.frameCount ) return 0;
	if ( startFrame < 0 ) startFrame = 0;
	if ( endFrame < 0 ) endFrame = 0;
	if ( (uint32_t)startFrame >= snapshot.frameCount )
		startFrame = (int)snapshot.frameCount - 1;
	if ( (uint32_t)endFrame >= snapshot.frameCount )
		endFrame = (int)snapshot.frameCount - 1;
	for ( uint32_t i = 0u; i < snapshot.tagCount; ++i ) {
		const renderModelTag_t *candidate =
			&snapshot.tags[(size_t)startFrame * snapshot.tagCount + i];
		if ( !strcmp( candidate->name, name ) ) { start = candidate; break; }
	}
	for ( uint32_t i = 0u; i < snapshot.tagCount; ++i ) {
		const renderModelTag_t *candidate =
			&snapshot.tags[(size_t)endFrame * snapshot.tagCount + i];
		if ( !strcmp( candidate->name, name ) ) { end = candidate; break; }
	}
	if ( !start || !end ) return 0;
	for ( uint32_t axis = 0u; axis < 3u; ++axis ) {
		tag->origin[axis] = start->origin[axis] * ( 1.0f - fraction )
			+ end->origin[axis] * fraction;
		for ( uint32_t component = 0u; component < 3u; ++component )
			tag->axis[axis][component] = start->axis[axis][component]
				* ( 1.0f - fraction ) + end->axis[axis][component] * fraction;
		{
			const float length = sqrtf( tag->axis[axis][0] * tag->axis[axis][0]
				+ tag->axis[axis][1] * tag->axis[axis][1]
				+ tag->axis[axis][2] * tag->axis[axis][2] );
			if ( length > 0.000001f )
				for ( uint32_t component = 0u; component < 3u; ++component )
					tag->axis[axis][component] /= length;
		}
	}
	return 1;
}

const renderEntityCommand_t *RenderSubmission_EntityCommands(
		const renderSubmissionState_t *state, uint32_t *outCount ) {
	if ( outCount ) *outCount = 0u;
	if ( !state || !state->initialized
			|| ( !state->frameOpen && !state->frameSealed ) || !outCount
			|| !state->entityCount ) return NULL;
	*outCount = state->entityCount;
	return state->entities;
}

qhandle_t RenderSubmission_EntityBatchMaterial(
		const renderSubmissionState_t *state, const renderEntityCommand_t *command,
		const renderModelBatch_t *batch ) {
	if ( !command || !batch ) return 0;
	if ( command->entity.customShader > 0 ) return command->entity.customShader;
	if ( batch->mdlSkinCount && !command->entity.characterSkin && command->entity.skinNum >= 0 )
		return batch->mdlSkins[command->entity.skinNum % batch->mdlSkinCount];
	if ( state && batch->brushFrameCount ) {
		if ( command->brushAlternate && batch->brushAlternate ) return batch->brushAlternate;
		const unsigned step = batch->brushAlternate ? 200u : 100u;
		return batch->brushFrames[( (uint32_t)state->worldSnapshot.timeMs / step ) % batch->brushFrameCount];
	}
	if ( state && command->entity.characterSkin ) {
		const cmSkin_t *skin = NULL;
		for ( uint32_t i = 0u; i < state->characterSkinCount; ++i )
			if ( state->characterSkins[i].handle == command->entity.characterSkin ) {
				skin = &state->characterSkins[i].skin; break;
			}
		if ( !skin ) return batch->material;
		if ( skin->singlePath )
			return skin->fallbackShader > 0 ? skin->fallbackShader : batch->material;
		const unsigned int hash = Q_HashSurfaceName( batch->surfaceName );
		for ( int i = 0; i < skin->overrideCount && i < CM_MAX_SURFACE_OVERRIDES; ++i )
			if ( skin->overrides[i].surfaceNameHash == hash
					&& !strcmp( skin->overrides[i].surfaceName, batch->surfaceName ) )
				return skin->overrides[i].shader > 0
					? skin->overrides[i].shader : batch->material;
		if ( skin->defaultShader > 0 ) return skin->defaultShader;
	}
	return batch->material;
}

#if FEAT_IQM
int wired_iqm_animations( const renderSubmissionState_t *state, qhandle_t model,
		iqmAnimInfo_t *animations, int count ) {
	renderModelSnapshot_t snapshot;
	if ( !animations || count <= 0 || !RenderSubmission_ModelSnapshot(
			state, model, &snapshot ) || !snapshot.animCount ) return 0;
	if ( (uint32_t)count > snapshot.animCount ) count = (int)snapshot.animCount;
	memcpy( animations, snapshot.animations, count * sizeof(*animations) );
	return count;
}
#endif
