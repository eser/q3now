// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2011 Thilo Schulz <thilo@tjps.eu>
// SPDX-FileCopyrightText: 2011 Matthias Bentrup <matthias.bentrup@googlemail.com>
// SPDX-FileCopyrightText: 2011-2019 Zack Middleton <zturtleman@gmail.com>
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "vk_local.h"
#include "../../../../renderer/tr_temporal_iqm_motion.h"
#include "../../../../frontend/r_log.h"  // rilog-channel-mechanism Turn B — renderer.assets

R_LOG_DECLARE_CHANNEL( rch_assets, "renderer.assets" );

#if FEAT_IQM

#define	LL(x) x=LittleLong(x)

// 3x4 identity matrix
static float identityMatrix[12] = {
	1, 0, 0, 0,
	0, 1, 0, 0,
	0, 0, 1, 0
};

static uint32_t s_iqmTemporalModelGeneration;

_Static_assert( sizeof( iqmTransform_t ) == sizeof( temporalIqmTransform_t ),
	"IQM temporal transform size parity" );
_Static_assert( offsetof( iqmTransform_t, translate )
	== offsetof( temporalIqmTransform_t, translate ), "IQM translate parity" );
_Static_assert( offsetof( iqmTransform_t, rotate )
	== offsetof( temporalIqmTransform_t, rotate ), "IQM rotate parity" );
_Static_assert( offsetof( iqmTransform_t, scale )
	== offsetof( temporalIqmTransform_t, scale ), "IQM scale parity" );
_Static_assert( IQM_UBYTE == TEMPORAL_IQM_SCALAR_UBYTE,
	"IQM UBYTE scalar parity" );
_Static_assert( IQM_INT == TEMPORAL_IQM_SCALAR_INT,
	"IQM INT scalar parity" );
_Static_assert( IQM_FLOAT == TEMPORAL_IQM_SCALAR_FLOAT,
	"IQM FLOAT scalar parity" );

static qboolean IQM_CheckRange( iqmHeader_t *header, uint32_t offset,
				uint32_t count, size_t size ) {
	// return true if the range specified by offset, count and size
	// doesn't fit into the file
	return count == 0 || offset == 0 ||
		(uint64_t)offset + (uint64_t)count * size > header->filesize;
}

static qboolean IQM_Finite( const float *values, size_t count ) {
	if ( !values ) return qfalse;
	for ( size_t i = 0; i < count; ++i ) if ( !isfinite( values[i] ) ) return qfalse;
	return qtrue;
}

static uint64_t IQM_DigestBytes( uint64_t hash, const void *data, size_t size ) {
	const byte *bytes = (const byte *)data;
	for ( size_t i = 0; i < size; ++i ) {
		hash ^= bytes[i];
		hash *= UINT64_C(1099511628211);
	}
	return hash;
}

static qboolean IQM_TemporalPaletteValid( const iqmData_t *data ) {
	if ( !data || data->num_frames <= 0 || data->num_joints <= 0
			|| data->num_joints > (int)TEMPORAL_IQM_MAX_JOINTS
			|| data->num_poses != data->num_joints
			|| data->num_frames > INT_MAX / data->num_poses
			|| !IQM_Finite( data->bindJoints, (size_t)data->num_joints * 12u )
			|| !IQM_Finite( data->invBindJoints,
				(size_t)data->num_joints * 12u ) ) return qfalse;
	for ( int i = 0; i < data->num_joints; ++i ) {
		if ( data->jointParents[i] < -1 || data->jointParents[i] >= i ) return qfalse;
	}
	for ( int i = 0; i < data->num_frames * data->num_poses; ++i ) {
		const iqmTransform_t *pose = &data->poses[i];
		if ( !IQM_Finite( pose->translate, 3 ) || !IQM_Finite( pose->rotate, 4 )
				|| !IQM_Finite( pose->scale, 3 ) ) return qfalse;
	}
	return qtrue;
}

static qboolean IQM_TemporalH5Valid( const iqmData_t *data ) {
	if ( !IQM_TemporalPaletteValid( data ) || data->num_vertexes <= 0
			|| data->num_triangles <= 0 || data->num_surfaces <= 0
			|| !IQM_Finite( data->positions, (size_t)data->num_vertexes * 3u )
			|| !IQM_Finite( data->normals, (size_t)data->num_vertexes * 3u )
			|| !IQM_Finite( data->texcoords, (size_t)data->num_vertexes * 2u )
			|| ( data->tangents && !IQM_Finite( data->tangents,
				(size_t)data->num_vertexes * 4u ) ) || !data->influences
			|| !data->influenceBlendIndexes ) return qfalse;
	for ( int i = 0; i < data->num_surfaces; ++i ) {
		const srfIQModel_t *surface = &data->surfaces[i];
		uint32_t firstVertex = (uint32_t)surface->first_vertex;
		uint32_t vertexEnd = firstVertex + (uint32_t)surface->num_vertexes;
		if ( surface->first_vertex < 0 || surface->num_vertexes <= 0
				|| surface->first_triangle < 0 || surface->num_triangles <= 0
				|| vertexEnd < firstVertex
				|| vertexEnd > (uint32_t)data->num_vertexes
				|| (uint32_t)surface->first_triangle
					+ (uint32_t)surface->num_triangles
					> (uint32_t)data->num_triangles ) return qfalse;
		for ( int j = 0; j < surface->num_triangles * 3; ++j ) {
			int index = data->triangles[surface->first_triangle * 3 + j];
			if ( index < surface->first_vertex || (uint32_t)index >= vertexEnd )
				return qfalse;
		}
		for ( int j = 0; j < surface->num_vertexes; ++j ) {
			int influence = data->influences[surface->first_vertex + j];
			if ( influence < surface->first_influence
					|| influence >= surface->first_influence
						+ surface->num_influences ) return qfalse;
		}
	}
	return qtrue;
}

static uint64_t IQM_TemporalContentDigest( const iqmData_t *data ) {
	uint64_t hash = UINT64_C(1469598103934665603);
	const uint32_t counts[] = {
		(uint32_t)data->num_frames, (uint32_t)data->num_joints,
		(uint32_t)data->num_poses, (uint32_t)data->num_surfaces,
		(uint32_t)data->num_vertexes, (uint32_t)data->num_triangles
	};
	hash = IQM_DigestBytes( hash, counts, sizeof( counts ) );
	hash = IQM_DigestBytes( hash, data->jointParents,
		(size_t)data->num_joints * sizeof( data->jointParents[0] ) );
	hash = IQM_DigestBytes( hash, data->bindJoints,
		(size_t)data->num_joints * 12u * sizeof( float ) );
	hash = IQM_DigestBytes( hash, data->invBindJoints,
		(size_t)data->num_joints * 12u * sizeof( float ) );
	for ( int i = 0; i < data->num_frames * data->num_poses; ++i ) {
		hash = IQM_DigestBytes( hash, data->poses[i].translate,
			sizeof( data->poses[i].translate ) );
		hash = IQM_DigestBytes( hash, data->poses[i].rotate,
			sizeof( data->poses[i].rotate ) );
		hash = IQM_DigestBytes( hash, data->poses[i].scale,
			sizeof( data->poses[i].scale ) );
	}
	for ( int i = 0; i < data->num_surfaces; ++i ) {
		const uint32_t range[] = {
			(uint32_t)data->surfaces[i].first_vertex,
			(uint32_t)data->surfaces[i].num_vertexes,
			(uint32_t)data->surfaces[i].first_triangle,
			(uint32_t)data->surfaces[i].num_triangles
		};
		hash = IQM_DigestBytes( hash, range, sizeof( range ) );
	}
	hash = IQM_DigestBytes( hash, data->positions,
		(size_t)data->num_vertexes * 3u * sizeof( float ) );
	hash = IQM_DigestBytes( hash, data->normals,
		(size_t)data->num_vertexes * 3u * sizeof( float ) );
	hash = IQM_DigestBytes( hash, data->texcoords,
		(size_t)data->num_vertexes * 2u * sizeof( float ) );
	if ( data->tangents ) hash = IQM_DigestBytes( hash, data->tangents,
		(size_t)data->num_vertexes * 4u * sizeof( float ) );
	hash = IQM_DigestBytes( hash, data->triangles,
		(size_t)data->num_triangles * 3u * sizeof( data->triangles[0] ) );
	hash = IQM_DigestBytes( hash, data->influences,
		(size_t)data->num_vertexes * sizeof( data->influences[0] ) );
	hash = IQM_DigestBytes( hash, data->influenceBlendIndexes,
		(size_t)data->num_influences * 4u );
	if ( data->blendWeightsType == IQM_FLOAT )
		hash = IQM_DigestBytes( hash, data->influenceBlendWeights.f,
			(size_t)data->num_influences * 4u * sizeof( float ) );
	else hash = IQM_DigestBytes( hash, data->influenceBlendWeights.b,
		(size_t)data->num_influences * 4u );
	return hash ? hash : 1u;
}
// "multiply" 3x4 matrices, these are assumed to be the top 3 rows
// of a 4x4 matrix with the last row = (0 0 0 1)
static void Matrix34Multiply( const float *a, const float *b, float *out ) {
	out[ 0] = a[0] * b[0] + a[1] * b[4] + a[ 2] * b[ 8];
	out[ 1] = a[0] * b[1] + a[1] * b[5] + a[ 2] * b[ 9];
	out[ 2] = a[0] * b[2] + a[1] * b[6] + a[ 2] * b[10];
	out[ 3] = a[0] * b[3] + a[1] * b[7] + a[ 2] * b[11] + a[ 3];
	out[ 4] = a[4] * b[0] + a[5] * b[4] + a[ 6] * b[ 8];
	out[ 5] = a[4] * b[1] + a[5] * b[5] + a[ 6] * b[ 9];
	out[ 6] = a[4] * b[2] + a[5] * b[6] + a[ 6] * b[10];
	out[ 7] = a[4] * b[3] + a[5] * b[7] + a[ 6] * b[11] + a[ 7];
	out[ 8] = a[8] * b[0] + a[9] * b[4] + a[10] * b[ 8];
	out[ 9] = a[8] * b[1] + a[9] * b[5] + a[10] * b[ 9];
	out[10] = a[8] * b[2] + a[9] * b[6] + a[10] * b[10];
	out[11] = a[8] * b[3] + a[9] * b[7] + a[10] * b[11] + a[11];
}
static void JointToMatrix( const quat_t rot, const vec3_t scale, const vec3_t trans,
			   float *mat ) {
	float xx = 2.0f * rot[0] * rot[0];
	float yy = 2.0f * rot[1] * rot[1];
	float zz = 2.0f * rot[2] * rot[2];
	float xy = 2.0f * rot[0] * rot[1];
	float xz = 2.0f * rot[0] * rot[2];
	float yz = 2.0f * rot[1] * rot[2];
	float wx = 2.0f * rot[3] * rot[0];
	float wy = 2.0f * rot[3] * rot[1];
	float wz = 2.0f * rot[3] * rot[2];

	mat[ 0] = scale[0] * (1.0f - (yy + zz));
	mat[ 1] = scale[0] * (xy - wz);
	mat[ 2] = scale[0] * (xz + wy);
	mat[ 3] = trans[0];
	mat[ 4] = scale[1] * (xy + wz);
	mat[ 5] = scale[1] * (1.0f - (xx + zz));
	mat[ 6] = scale[1] * (yz - wx);
	mat[ 7] = trans[1];
	mat[ 8] = scale[2] * (xz - wy);
	mat[ 9] = scale[2] * (yz + wx);
	mat[10] = scale[2] * (1.0f - (xx + yy));
	mat[11] = trans[2];
}
static void Matrix34Invert( const float *inMat, float *outMat ) {
	vec3_t trans;
	float invSqrLen, *v;

	outMat[ 0] = inMat[ 0]; outMat[ 1] = inMat[ 4]; outMat[ 2] = inMat[ 8];
	outMat[ 4] = inMat[ 1]; outMat[ 5] = inMat[ 5]; outMat[ 6] = inMat[ 9];
	outMat[ 8] = inMat[ 2]; outMat[ 9] = inMat[ 6]; outMat[10] = inMat[10];

	v = outMat + 0; invSqrLen = 1.0f / DotProduct(v, v); VectorScale(v, invSqrLen, v);
	v = outMat + 4; invSqrLen = 1.0f / DotProduct(v, v); VectorScale(v, invSqrLen, v);
	v = outMat + 8; invSqrLen = 1.0f / DotProduct(v, v); VectorScale(v, invSqrLen, v);

	trans[0] = inMat[ 3];
	trans[1] = inMat[ 7];
	trans[2] = inMat[11];

	outMat[ 3] = -DotProduct(outMat + 0, trans);
	outMat[ 7] = -DotProduct(outMat + 4, trans);
	outMat[11] = -DotProduct(outMat + 8, trans);
}
static void QuatSlerp(const quat_t from, const quat_t _to, float fraction, quat_t out) {
	float angle, cosAngle, sinAngle, backlerp, lerp;
	quat_t to;

	// cos() of angle
	cosAngle = from[0] * _to[0] + from[1] * _to[1] + from[2] * _to[2] + from[3] * _to[3];

	// negative handling is needed for taking shortest path (required for model joints)
	if ( cosAngle < 0.0f ) {
		cosAngle = -cosAngle;
		to[0] = - _to[0];
		to[1] = - _to[1];
		to[2] = - _to[2];
		to[3] = - _to[3];
	} else {
		QuatCopy( _to, to );
	}

	if ( cosAngle < 0.999999f ) {
		// spherical lerp (slerp)
		angle = acosf( cosAngle );
		sinAngle = sinf( angle );
		backlerp = sinf( ( 1.0f - fraction ) * angle ) / sinAngle;
		lerp = sinf( fraction * angle ) / sinAngle;
	} else {
		// linear lerp
		backlerp = 1.0f - fraction;
		lerp = fraction;
	}

	out[0] = from[0] * backlerp + to[0] * lerp;
	out[1] = from[1] * backlerp + to[1] * lerp;
	out[2] = from[2] * backlerp + to[2] * lerp;
	out[3] = from[3] * backlerp + to[3] * lerp;
}


static vec_t QuatNormalize2( const quat_t v, quat_t out) {
	float	length;

	length = v[0]*v[0] + v[1]*v[1] + v[2]*v[2] + v[3]*v[3];

	if (length) {
		/* writing it this way allows gcc to recognize that rsqrt can be used with -ffast-math */
		const float ilength = 1.0f / sqrtf( length );
		/* sqrt(length) = length * (1 / sqrt(length)) */
		length *= ilength;
		out[0] = v[0]*ilength;
		out[1] = v[1]*ilength;
		out[2] = v[2]*ilength;
		out[3] = v[3]*ilength;
	} else {
		out[0] = out[1] = out[2] = 0;
		out[3] = -1;
	}

	return length;
}

/*
=================
R_LoadIQM

Load an IQM model and compute the joint matrices for every frame.
=================
*/
qboolean R_LoadIQM( model_t *mod, void *buffer, int filesize, const char *mod_name ) {
	iqmHeader_t		*header;
	iqmVertexArray_t	*vertexarray;
	iqmTriangle_t		*triangle;
	iqmMesh_t		*mesh;
	iqmJoint_t		*joint;
	iqmPose_t		*pose;
	iqmBounds_t		*bounds;
	unsigned short		*framedata;
	char			*str;
	int			i, j, k;
	iqmTransform_t		*transform;
	float			*mat, *matInv;
	size_t			size, joint_names, anim_names;
	byte			*dataPtr;
	iqmAnim_t		*anim;
	iqmData_t		*iqmData;
	srfIQModel_t		*surface;
	char			meshName[MAX_QPATH];
	int				vertexArrayFormat[IQM_COLOR+1];
	int				allocateInfluences;
	byte *blendIndexes;
	union {
		byte *b;
		float *f;
	} blendWeights;

	if( filesize < sizeof(iqmHeader_t) ) {
		return qfalse;
	}

	header = (iqmHeader_t *)buffer;
	if ( strncmp( header->magic, IQM_MAGIC, sizeof(header->magic) ) != 0 ) {
		return qfalse;
	}

	LL( header->version );
	if( header->version != IQM_VERSION ) {
		R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s is a unsupported IQM version (%d), only version %d is supported.\n",
				mod_name, header->version, IQM_VERSION);
		return qfalse;
	}

	LL( header->filesize );
	if( header->filesize > filesize || header->filesize > 16<<20 ) {
		return qfalse;
	}

	LL( header->flags );
	LL( header->num_text );
	LL( header->ofs_text );
	LL( header->num_meshes );
	LL( header->ofs_meshes );
	LL( header->num_vertexarrays );
	LL( header->num_vertexes );
	LL( header->ofs_vertexarrays );
	LL( header->num_triangles );
	LL( header->ofs_triangles );
	LL( header->ofs_adjacency );
	LL( header->num_joints );
	LL( header->ofs_joints );
	LL( header->num_poses );
	LL( header->ofs_poses );
	LL( header->num_anims );
	LL( header->ofs_anims );
	LL( header->num_frames );
	LL( header->num_framechannels );
	LL( header->ofs_frames );
	LL( header->ofs_bounds );
	LL( header->num_comment );
	LL( header->ofs_comment );
	LL( header->num_extensions );
	LL( header->ofs_extensions );
	if ( ( header->num_vertexarrays && ( header->ofs_vertexarrays & 3u ) )
			|| ( header->num_triangles && ( header->ofs_triangles & 3u ) )
			|| ( header->num_meshes && ( header->ofs_meshes & 3u ) )
			|| ( header->num_joints && ( header->ofs_joints & 3u ) )
			|| ( header->num_poses && ( header->ofs_poses & 3u ) )
			|| ( header->num_anims && ( header->ofs_anims & 3u ) )
			|| ( header->ofs_bounds && ( header->ofs_bounds & 3u ) )
			|| ( header->num_framechannels && ( header->ofs_frames & 1u ) ) )
		return qfalse;

	// check ioq3 joint limit
	if ( header->num_joints > IQM_MAX_JOINTS ) {
		R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s has more than %d joints (%d).\n",
				mod_name, IQM_MAX_JOINTS, header->num_joints);
		return qfalse;
	}

	// check text offset
	if ( header->num_meshes || header->num_joints ) {
		if (IQM_CheckRange(header, header->ofs_text, header->num_text, 1))
			return qfalse;
	}

	for ( i = 0; i < ARRAY_LEN( vertexArrayFormat ); i++ ) {
		vertexArrayFormat[i] = -1;
	}

	blendIndexes = NULL;
	blendWeights.b = NULL;

	allocateInfluences = 0;

	if ( header->num_meshes )
	{
		// check and swap vertex arrays
		if( IQM_CheckRange( header, header->ofs_vertexarrays,
				    header->num_vertexarrays,
				    sizeof(iqmVertexArray_t) ) ) {
			return qfalse;
		}
		vertexarray = (iqmVertexArray_t *)((byte *)header + header->ofs_vertexarrays);
		for( i = 0; i < header->num_vertexarrays; i++, vertexarray++ ) {
			int	n, *intPtr;

			if( vertexarray->size <= 0 || vertexarray->size > 4 ) {
				return qfalse;
			}

			switch( vertexarray->format ) {
			case IQM_BYTE:
			case IQM_UBYTE:
				// 1 byte, no swapping necessary
				if( IQM_CheckRange( header, vertexarray->offset,
						    header->num_vertexes, vertexarray->size * sizeof(byte) ) ) {
					return qfalse;
				}
				break;
			case IQM_INT:
			case IQM_UINT:
			case IQM_FLOAT:
				// 4-byte swap
				if( ( vertexarray->offset & 3u )
						|| IQM_CheckRange( header, vertexarray->offset,
						    header->num_vertexes, vertexarray->size * sizeof(int) ) ) {
					return qfalse;
				}
				// total number of values
				n = header->num_vertexes * vertexarray->size;
				intPtr = (int *)((byte *)header + vertexarray->offset);
				for( j = 0; j < n; j++, intPtr++ ) {
					LL( *intPtr );
				}
				break;
			default:
				// not supported
				return qfalse;
				break;
			}

			if( vertexarray->type < ARRAY_LEN( vertexArrayFormat ) ) {
				vertexArrayFormat[vertexarray->type] = vertexarray->format;
			}

			switch( vertexarray->type ) {
			case IQM_POSITION:
			case IQM_NORMAL:
				if( vertexarray->format != IQM_FLOAT ||
				    vertexarray->size != 3 ) {
					return qfalse;
				}
				break;
			case IQM_TANGENT:
				if( vertexarray->format != IQM_FLOAT ||
				    vertexarray->size != 4 ) {
					return qfalse;
				}
				break;
			case IQM_TEXCOORD:
				if( vertexarray->format != IQM_FLOAT ||
				    vertexarray->size != 2 ) {
					return qfalse;
				}
				break;
			case IQM_BLENDINDEXES:
				if( (vertexarray->format != IQM_INT &&
					 vertexarray->format != IQM_UBYTE) ||
					vertexarray->size != 4 ) {
					return qfalse;
				}
				blendIndexes = (byte*)header + vertexarray->offset;
				break;
			case IQM_BLENDWEIGHTS:
				if( (vertexarray->format != IQM_FLOAT &&
					 vertexarray->format != IQM_UBYTE) ||
				    vertexarray->size != 4 ) {
					return qfalse;
				}
				if( vertexarray->format == IQM_FLOAT ) {
					blendWeights.f = (float*)( (byte*)header + vertexarray->offset );
				} else {
					blendWeights.b = (byte*)header + vertexarray->offset;
				}
				break;
			case IQM_COLOR:
				if( vertexarray->format != IQM_UBYTE ||
				    vertexarray->size != 4 ) {
					return qfalse;
				}
				break;
			}
			if ( vertexarray->format == IQM_FLOAT
					&& ( vertexarray->type == IQM_POSITION
						|| vertexarray->type == IQM_NORMAL
						|| vertexarray->type == IQM_TANGENT
						|| vertexarray->type == IQM_TEXCOORD )
					&& !IQM_Finite( (const float *)((const byte *)header
						+ vertexarray->offset), (size_t)n ) ) return qfalse;
		}

		// check for required vertex arrays
		if( vertexArrayFormat[IQM_POSITION] == -1 || vertexArrayFormat[IQM_NORMAL] == -1 || vertexArrayFormat[IQM_TEXCOORD] == -1 ) {
			R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s is missing IQM_POSITION, IQM_NORMAL, and/or IQM_TEXCOORD array.\n", mod_name );
			return qfalse;
		}

		if( header->num_joints ) {
			if( vertexArrayFormat[IQM_BLENDINDEXES] == -1 || vertexArrayFormat[IQM_BLENDWEIGHTS] == -1 ) {
				R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s is missing IQM_BLENDINDEXES and/or IQM_BLENDWEIGHTS array.\n", mod_name );
				return qfalse;
			}
			for ( i = 0; i < (int)header->num_vertexes; ++i ) {
				byte decodedIndices[4];
				float decodedWeights[4];
				if ( !R_TemporalIqmDecodeInfluence(
						(uint32_t)vertexArrayFormat[IQM_BLENDINDEXES], blendIndexes,
						(uint32_t)vertexArrayFormat[IQM_BLENDWEIGHTS], blendWeights.b,
						(uint32_t)i, header->num_joints, decodedIndices,
						decodedWeights ) ) {
					R_LOG( rch_assets, SEV_WARN,
						"R_LoadIQM: %s has invalid GPU skinning influence %d.\n",
						mod_name, i );
					return qfalse;
				}
			}
		} else {
			// ignore blend arrays if present
			vertexArrayFormat[IQM_BLENDINDEXES] = -1;
			vertexArrayFormat[IQM_BLENDWEIGHTS] = -1;
		}

		// renderervk uses tangents for normal mapping when available
		// (leave vertexArrayFormat[IQM_TANGENT] as-is so tangent data loads)

		// check and swap triangles
		if( IQM_CheckRange( header, header->ofs_triangles,
				    header->num_triangles, sizeof(iqmTriangle_t) ) ) {
			return qfalse;
		}
		triangle = (iqmTriangle_t *)((byte *)header + header->ofs_triangles);
		for( i = 0; i < header->num_triangles; i++, triangle++ ) {
			LL( triangle->vertex[0] );
			LL( triangle->vertex[1] );
			LL( triangle->vertex[2] );

			if( triangle->vertex[0] >= header->num_vertexes ||
			    triangle->vertex[1] >= header->num_vertexes ||
			    triangle->vertex[2] >= header->num_vertexes ) {
				return qfalse;
			}
		}

		// check and swap meshes
		if( IQM_CheckRange( header, header->ofs_meshes,
				    header->num_meshes, sizeof(iqmMesh_t) ) ) {
			return qfalse;
		}
		mesh = (iqmMesh_t *)((byte *)header + header->ofs_meshes);
		for( i = 0; i < header->num_meshes; i++, mesh++) {
			LL( mesh->name );
			LL( mesh->material );
			LL( mesh->first_vertex );
			LL( mesh->num_vertexes );
			LL( mesh->first_triangle );
			LL( mesh->num_triangles );

			if ( mesh->name < header->num_text ) {
				Q_strncpyz( meshName, (char*)header + header->ofs_text + mesh->name, sizeof (meshName) );
			} else {
				meshName[0] = '\0';
			}

			// check IQM limits
			if ( mesh->num_vertexes >= IQM_MAX_VERTEXES ) {
				R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s has more than %i verts on %s (%i).\n",
					  mod_name, IQM_MAX_VERTEXES - 1, meshName[0] ? meshName : "a surface",
					  mesh->num_vertexes );
				return qfalse;
			}
			if ( mesh->num_triangles >= IQM_MAX_INDEXES / 3 ) {
				R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s has more than %i triangles on %s (%i).\n",
					  mod_name, ( IQM_MAX_INDEXES / 3 ) - 1, meshName[0] ? meshName : "a surface",
					  mesh->num_triangles );
				return qfalse;
			}

			if( mesh->first_vertex >= header->num_vertexes ||
			    mesh->first_triangle >= header->num_triangles ||
			    mesh->num_vertexes > header->num_vertexes - mesh->first_vertex ||
			    mesh->num_triangles > header->num_triangles - mesh->first_triangle ||
			    mesh->name >= header->num_text ||
			    mesh->material >= header->num_text ) {
				return qfalse;
			}

			// find number of unique blend influences per mesh
			if( header->num_joints ) {
				for( j = 0; j < mesh->num_vertexes; j++ ) {
					int vtx = mesh->first_vertex + j;
					byte vtxIndices[4];
					float vtxWeights[4];
					if ( !R_TemporalIqmDecodeInfluence(
							(uint32_t)vertexArrayFormat[IQM_BLENDINDEXES], blendIndexes,
							(uint32_t)vertexArrayFormat[IQM_BLENDWEIGHTS], blendWeights.b,
							(uint32_t)vtx, header->num_joints, vtxIndices,
							vtxWeights ) ) return qfalse;

					for( k = 0; k < j; k++ ) {
						int influence = mesh->first_vertex + k;
						byte priorIndices[4];
						float priorWeights[4];
						if ( !R_TemporalIqmDecodeInfluence(
								(uint32_t)vertexArrayFormat[IQM_BLENDINDEXES], blendIndexes,
								(uint32_t)vertexArrayFormat[IQM_BLENDWEIGHTS], blendWeights.b,
								(uint32_t)influence, header->num_joints, priorIndices,
								priorWeights ) ) return qfalse;
						if ( memcmp( priorIndices, vtxIndices, sizeof( vtxIndices ) ) == 0
								&& memcmp( priorWeights, vtxWeights,
									sizeof( vtxWeights ) ) == 0 ) break;
					}

					if ( k == j ) {
						allocateInfluences++;
					}
				}
			}
		}
	}

	if( header->num_poses != header->num_joints && header->num_poses != 0 ) {
		R_LOG( rch_assets, SEV_WARN, "R_LoadIQM: %s has %d poses and %d joints, must have the same number or 0 poses\n",
			  mod_name, header->num_poses, header->num_joints );
		return qfalse;
	}

	// check and swap animations
	anim_names = 0;
	if ( header->num_anims )
	{
		if( IQM_CheckRange( header, header->ofs_anims,
				    header->num_anims, sizeof(iqmAnim_t) ) ) {
			return qfalse;
		}
		anim = (iqmAnim_t *)((byte *)header + header->ofs_anims);
		for( i = 0; i < header->num_anims; i++, anim++ ) {
			LL( anim->name );
			LL( anim->first_frame );
			LL( anim->num_frames );
			anim->framerate = LittleFloat( anim->framerate );
			LL( anim->flags );

			if( anim->name >= header->num_text || !isfinite( anim->framerate )
					|| anim->framerate < 0.0f ) {
				return qfalse;
			}
			if( anim->first_frame + anim->num_frames > header->num_frames ) {
				return qfalse;
			}
			anim_names += strlen( (char *)header + header->ofs_text +
						   anim->name ) + 1;
		}
	}

	joint_names = 0;

	if ( header->num_joints )
	{
		// check and swap joints
		if( IQM_CheckRange( header, header->ofs_joints,
					header->num_joints, sizeof(iqmJoint_t) ) ) {
			return qfalse;
		}
		joint = (iqmJoint_t *)((byte *)header + header->ofs_joints);
		for( i = 0; i < header->num_joints; i++, joint++ ) {
			LL( joint->name );
			LL( joint->parent );
			joint->translate[0] = LittleFloat( joint->translate[0] );
			joint->translate[1] = LittleFloat( joint->translate[1] );
			joint->translate[2] = LittleFloat( joint->translate[2] );
			joint->rotate[0] = LittleFloat( joint->rotate[0] );
			joint->rotate[1] = LittleFloat( joint->rotate[1] );
			joint->rotate[2] = LittleFloat( joint->rotate[2] );
			joint->rotate[3] = LittleFloat( joint->rotate[3] );
			joint->scale[0] = LittleFloat( joint->scale[0] );
			joint->scale[1] = LittleFloat( joint->scale[1] );
			joint->scale[2] = LittleFloat( joint->scale[2] );

			if( joint->parent < -1 || joint->parent >= i
				|| joint->name >= header->num_text
				|| !IQM_Finite( joint->translate, 3 )
				|| !IQM_Finite( joint->rotate, 4 )
				|| !IQM_Finite( joint->scale, 3 )
				|| joint->scale[0] == 0.0f || joint->scale[1] == 0.0f
				|| joint->scale[2] == 0.0f ) {
				return qfalse;
			}
			joint_names += strlen( (char *)header + header->ofs_text +
						   joint->name ) + 1;
		}
		joint_names = PAD(joint_names, sizeof(uintptr_t));
	}

	if ( header->num_poses )
	{
		// check and swap poses
		if( IQM_CheckRange( header, header->ofs_poses,
					header->num_poses, sizeof(iqmPose_t) ) ) {
			return qfalse;
		}
		pose = (iqmPose_t *)((byte *)header + header->ofs_poses);
		uint64_t channelCount = 0u;
		for( i = 0; i < header->num_poses; i++, pose++ ) {
			LL( pose->parent );
			LL( pose->mask );
			pose->channeloffset[0] = LittleFloat( pose->channeloffset[0] );
			pose->channeloffset[1] = LittleFloat( pose->channeloffset[1] );
			pose->channeloffset[2] = LittleFloat( pose->channeloffset[2] );
			pose->channeloffset[3] = LittleFloat( pose->channeloffset[3] );
			pose->channeloffset[4] = LittleFloat( pose->channeloffset[4] );
			pose->channeloffset[5] = LittleFloat( pose->channeloffset[5] );
			pose->channeloffset[6] = LittleFloat( pose->channeloffset[6] );
			pose->channeloffset[7] = LittleFloat( pose->channeloffset[7] );
			pose->channeloffset[8] = LittleFloat( pose->channeloffset[8] );
			pose->channeloffset[9] = LittleFloat( pose->channeloffset[9] );
			pose->channelscale[0] = LittleFloat( pose->channelscale[0] );
			pose->channelscale[1] = LittleFloat( pose->channelscale[1] );
			pose->channelscale[2] = LittleFloat( pose->channelscale[2] );
			pose->channelscale[3] = LittleFloat( pose->channelscale[3] );
			pose->channelscale[4] = LittleFloat( pose->channelscale[4] );
			pose->channelscale[5] = LittleFloat( pose->channelscale[5] );
			pose->channelscale[6] = LittleFloat( pose->channelscale[6] );
			pose->channelscale[7] = LittleFloat( pose->channelscale[7] );
			pose->channelscale[8] = LittleFloat( pose->channelscale[8] );
			pose->channelscale[9] = LittleFloat( pose->channelscale[9] );
			if ( pose->parent != ((iqmJoint_t *)((byte *)header
					+ header->ofs_joints))[i].parent || ( pose->mask & ~0x3ffu )
					|| !IQM_Finite( pose->channeloffset, 10 )
					|| !IQM_Finite( pose->channelscale, 10 ) ) return qfalse;
			for ( j = 0; j < 10; ++j )
				if ( pose->mask & ( 1u << j ) ) ++channelCount;
		}
		if ( channelCount != header->num_framechannels
				|| (uint64_t)header->num_frames * header->num_framechannels
					> UINT32_MAX
				|| IQM_CheckRange( header, header->ofs_frames,
					(uint32_t)((uint64_t)header->num_frames
						* header->num_framechannels), sizeof( unsigned short ) ) )
			return qfalse;
		{
			const unsigned short *channel = (const unsigned short *)(
				(const byte *)header + header->ofs_frames );
			for ( uint32_t frameIndex = 0; frameIndex < header->num_frames;
					++frameIndex ) {
				pose = (iqmPose_t *)((byte *)header + header->ofs_poses);
				for ( uint32_t poseIndex = 0; poseIndex < header->num_poses;
						++poseIndex, ++pose ) {
					float decoded[10];
					for ( uint32_t component = 0; component < 10; ++component ) {
						float value = pose->channeloffset[component];
						if ( pose->mask & ( 1u << component ) )
							value += (float)*channel++ * pose->channelscale[component];
						if ( !isfinite( value ) ) return qfalse;
						decoded[component] = value;
					}
					{
						float quaternionLength = decoded[3] * decoded[3]
							+ decoded[4] * decoded[4] + decoded[5] * decoded[5]
							+ decoded[6] * decoded[6];
						if ( !isfinite( quaternionLength ) ) return qfalse;
					}
				}
			}
		}
	} else if ( header->num_framechannels ) {
		return qfalse;
	}

	if (header->ofs_bounds)
	{
		// check and swap model bounds
		if(IQM_CheckRange(header, header->ofs_bounds,
				  header->num_frames, sizeof(*bounds)))
		{
			return qfalse;
		}
		bounds = (iqmBounds_t *) ((byte *) header + header->ofs_bounds);
		for(i = 0; i < header->num_frames; i++)
		{
			bounds->bbmin[0] = LittleFloat( bounds->bbmin[0] );
			bounds->bbmin[1] = LittleFloat( bounds->bbmin[1] );
			bounds->bbmin[2] = LittleFloat( bounds->bbmin[2] );
			bounds->bbmax[0] = LittleFloat( bounds->bbmax[0] );
			bounds->bbmax[1] = LittleFloat( bounds->bbmax[1] );
			bounds->bbmax[2] = LittleFloat( bounds->bbmax[2] );
			if ( !IQM_Finite( bounds->bbmin, 3 )
					|| !IQM_Finite( bounds->bbmax, 3 ) ) return qfalse;

			bounds++;
		}
	}

	// allocate the model and copy the data
	size = sizeof(iqmData_t);
	if( header->num_meshes ) {
		size += header->num_meshes * sizeof( srfIQModel_t ); // surfaces
		size += header->num_triangles * 3 * sizeof(int);	// triangles
		size += header->num_vertexes * 3 * sizeof(float);	// positions
		size += header->num_vertexes * 2 * sizeof(float);	// texcoords
		size += header->num_vertexes * 3 * sizeof(float);	// normals

		if ( vertexArrayFormat[IQM_TANGENT] != -1 ) {
			size += header->num_vertexes * 4 * sizeof(float);	// tangents
		}

		if ( vertexArrayFormat[IQM_COLOR] != -1 ) {
			size += header->num_vertexes * 4 * sizeof(byte);	// colors
		}

		if ( allocateInfluences ) {
			size += header->num_vertexes * sizeof(int);			// influences
			size += allocateInfluences * 4 * sizeof(byte);		// influenceBlendIndexes

			if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_UBYTE ) {
				size += allocateInfluences * 4 * sizeof(byte);	// influenceBlendWeights
			} else if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_FLOAT ) {
				size += allocateInfluences * 4 * sizeof(float);	// influenceBlendWeights
			}
		}
	}
	if( header->num_joints ) {
		size += joint_names;								// joint names
		size += header->num_joints * sizeof(int);			// joint parents
		size += header->num_joints * 12 * sizeof(float);	// bind joint matricies
		size += header->num_joints * 12 * sizeof(float);	// inverse bind joint matricies
	}
	if( header->num_poses ) {
		size += header->num_poses * header->num_frames * sizeof(iqmTransform_t); // pose transforms
	}
	if( header->ofs_bounds ) {
		size += header->num_frames * 6 * sizeof(float);		// model bounds
	} else if( header->num_meshes && header->num_frames == 0 ) {
		size += 6 * sizeof(float);							// model bounds
	}
	if ( allocateInfluences ) {
		size += allocateInfluences * 12 * sizeof(float);	// influenceVtxMat
		size += allocateInfluences * 9 * sizeof(float);		// influenceNrmMat
	}
	if( header->num_anims ) {
		size += anim_names;					// anim names
		size += header->num_anims * sizeof(int);		// animFirstFrames
		size += header->num_anims * sizeof(int);		// animNumFrames
		size += header->num_anims * sizeof(float);		// animFramerates
		size += header->num_anims * sizeof(int);		// animFlags
	}

	mod->type = MOD_IQM;
	iqmData = (iqmData_t *)ri.RegistrationAlloc( size );
	mod->modelData = iqmData;

	// fill header
	iqmData->num_vertexes = ( header->num_meshes > 0 ) ? header->num_vertexes : 0;
	iqmData->num_triangles = ( header->num_meshes > 0 ) ? header->num_triangles : 0;
	iqmData->num_frames   = header->num_frames;
	iqmData->num_surfaces = header->num_meshes;
	iqmData->num_joints   = header->num_joints;
	iqmData->num_poses    = header->num_poses;
	iqmData->blendWeightsType = vertexArrayFormat[IQM_BLENDWEIGHTS];
	iqmData->num_influences = allocateInfluences;

	dataPtr = (byte*)iqmData + sizeof(iqmData_t);
	if( header->num_meshes ) {
		iqmData->surfaces = (struct srfIQModel_s*)dataPtr;
		dataPtr += header->num_meshes * sizeof( srfIQModel_t );

		iqmData->triangles = (int*)dataPtr;
		dataPtr += header->num_triangles * 3 * sizeof(int);		// triangles

		iqmData->positions = (float*)dataPtr;
		dataPtr += header->num_vertexes * 3 * sizeof(float);	// positions

		iqmData->texcoords = (float*)dataPtr;
		dataPtr += header->num_vertexes * 2 * sizeof(float);	// texcoords

		iqmData->normals = (float*)dataPtr;
		dataPtr += header->num_vertexes * 3 * sizeof(float);	// normals

		if ( vertexArrayFormat[IQM_TANGENT] != -1 ) {
			iqmData->tangents = (float*)dataPtr;
			dataPtr += header->num_vertexes * 4 * sizeof(float);	// tangents
		}

		if ( vertexArrayFormat[IQM_COLOR] != -1 ) {
			iqmData->colors = (byte*)dataPtr;
			dataPtr += header->num_vertexes * 4 * sizeof(byte);		// colors
		}

		if ( allocateInfluences ) {
			iqmData->influences = (int*)dataPtr;
			dataPtr += header->num_vertexes * sizeof(int);			// influences

			iqmData->influenceBlendIndexes = (byte*)dataPtr;
			dataPtr += allocateInfluences * 4 * sizeof(byte);		// influenceBlendIndexes

			if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_UBYTE ) {
				iqmData->influenceBlendWeights.b = (byte*)dataPtr;
				dataPtr += allocateInfluences * 4 * sizeof(byte);	// influenceBlendWeights
			} else if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_FLOAT ) {
				iqmData->influenceBlendWeights.f = (float*)dataPtr;
				dataPtr += allocateInfluences * 4 * sizeof(float);	// influenceBlendWeights
			}
		}
	}
	if( header->num_joints ) {
		iqmData->jointNames = (char*)dataPtr;
		dataPtr += joint_names;								// joint names

		iqmData->jointParents = (int*)dataPtr;
		dataPtr += header->num_joints * sizeof(int);		// joint parents

		iqmData->bindJoints = (float*)dataPtr;
		dataPtr += header->num_joints * 12 * sizeof(float);		// bind joint matricies

		iqmData->invBindJoints = (float*)dataPtr;
		dataPtr += header->num_joints * 12 * sizeof(float);		// inverse bind joint matricies
	}
	if( header->num_poses ) {
		iqmData->poses = (iqmTransform_t*)dataPtr;
		dataPtr += header->num_poses * header->num_frames * sizeof(iqmTransform_t); // pose transforms
	}
	if( header->ofs_bounds ) {
		iqmData->bounds = (float*)dataPtr;
		dataPtr += header->num_frames * 6 * sizeof(float);	// model bounds
	} else if( header->num_meshes && header->num_frames == 0 ) {
		iqmData->bounds = (float*)dataPtr;
		dataPtr += 6 * sizeof(float);						// model bounds
	}
	if ( allocateInfluences ) {
		iqmData->influenceVtxMat = (float*)dataPtr;
		dataPtr += allocateInfluences * 12 * sizeof(float);	// influenceVtxMat
		iqmData->influenceNrmMat = (float*)dataPtr;
		dataPtr += allocateInfluences * 9 * sizeof(float);	// influenceNrmMat
	}

	// store embedded animation data
	if( header->num_anims ) {
		iqmData->num_anims = header->num_anims;

		iqmData->animNames = (char*)dataPtr;
		dataPtr += anim_names;

		iqmData->animFirstFrames = (int*)dataPtr;
		dataPtr += header->num_anims * sizeof(int);

		iqmData->animNumFrames = (int*)dataPtr;
		dataPtr += header->num_anims * sizeof(int);

		iqmData->animFramerates = (float*)dataPtr;
		dataPtr += header->num_anims * sizeof(float);

		iqmData->animFlags = (int*)dataPtr;
		dataPtr += header->num_anims * sizeof(int);

		// copy animation data from header
		anim = (iqmAnim_t *)((byte *)header + header->ofs_anims);
		{
			char *namePtr = iqmData->animNames;
			for( i = 0; i < header->num_anims; i++, anim++ ) {
				const char *animName = (char *)header + header->ofs_text + anim->name;
				size_t nameLen = strlen( animName ) + 1;
				memcpy( namePtr, animName, nameLen );
				namePtr += nameLen;

				iqmData->animFirstFrames[i] = anim->first_frame;
				iqmData->animNumFrames[i] = anim->num_frames;
				iqmData->animFramerates[i] = anim->framerate;
				iqmData->animFlags[i] = anim->flags;
			}
		}
	}

	if( header->num_meshes )
	{
		// register shaders
		// overwrite the material offset with the shader index
		mesh = (iqmMesh_t *)((byte *)header + header->ofs_meshes);
		surface = iqmData->surfaces;
		str = (char *)header + header->ofs_text;
		for( i = 0; i < header->num_meshes; i++, mesh++, surface++ ) {
			surface->surfaceType = SF_IQM;
			Q_strncpyz(surface->name, str + mesh->name, sizeof (surface->name));
			Q_strlwr(surface->name); // lowercase the surface name so skin compares are faster
			surface->shader = R_FindShader( str + mesh->material, LIGHTMAP_NONE, qtrue );
			if( surface->shader->defaultShader )
				surface->shader = tr.defaultShader;
			surface->data = iqmData;
			surface->first_vertex = mesh->first_vertex;
			surface->num_vertexes = mesh->num_vertexes;
			surface->first_triangle = mesh->first_triangle;
			surface->num_triangles = mesh->num_triangles;
		}

		// copy triangles
		triangle = (iqmTriangle_t *)((byte *)header + header->ofs_triangles);
		for( i = 0; i < header->num_triangles; i++, triangle++ ) {
			iqmData->triangles[3*i+0] = triangle->vertex[0];
			iqmData->triangles[3*i+1] = triangle->vertex[1];
			iqmData->triangles[3*i+2] = triangle->vertex[2];
		}

		// copy vertexarrays and indexes
		vertexarray = (iqmVertexArray_t *)((byte *)header + header->ofs_vertexarrays);
		for( i = 0; i < header->num_vertexarrays; i++, vertexarray++ ) {
			int	n;

			// skip disabled arrays
			if( vertexarray->type < ARRAY_LEN( vertexArrayFormat )
			    && vertexArrayFormat[vertexarray->type] == -1 )
				continue;

			// total number of values
			n = header->num_vertexes * vertexarray->size;

			switch( vertexarray->type ) {
			case IQM_POSITION:
				memcpy( iqmData->positions,
					    (byte *)header + vertexarray->offset,
					    n * sizeof(float) );
				break;
			case IQM_NORMAL:
				memcpy( iqmData->normals,
					    (byte *)header + vertexarray->offset,
					    n * sizeof(float) );
				break;
			case IQM_TANGENT:
				memcpy( iqmData->tangents,
					    (byte *)header + vertexarray->offset,
					    n * sizeof(float) );
				break;
			case IQM_TEXCOORD:
				memcpy( iqmData->texcoords,
					    (byte *)header + vertexarray->offset,
					    n * sizeof(float) );
				break;
			case IQM_BLENDINDEXES:
			case IQM_BLENDWEIGHTS:
				break;
			case IQM_COLOR:
				memcpy( iqmData->colors,
					    (byte *)header + vertexarray->offset,
					    n * sizeof(byte) );
				break;
			}
		}

		// find unique blend influences per mesh
		if( allocateInfluences ) {
			int vtx, influence, totalInfluences = 0;

			surface = iqmData->surfaces;
			for( i = 0; i < header->num_meshes; i++, surface++ ) {
				surface->first_influence = totalInfluences;
				surface->num_influences = 0;

				for( j = 0; j < surface->num_vertexes; j++ ) {
					vtx = surface->first_vertex + j;
					byte decodedIndices[4] = { 0, 0, 0, 0 };
					float decodedWeights[4] = { 0, 0, 0, 0 };
					// The same immutable raw tuple was exhaustively validated before
					// model publication; this pass only authors its canonical copy.
					(void)R_TemporalIqmDecodeInfluence(
							(uint32_t)vertexArrayFormat[IQM_BLENDINDEXES], blendIndexes,
							(uint32_t)vertexArrayFormat[IQM_BLENDWEIGHTS], blendWeights.b,
							(uint32_t)vtx, header->num_joints, decodedIndices,
							decodedWeights );

					for( k = 0; k < surface->num_influences; k++ ) {
						influence = surface->first_influence + k;

						if( memcmp( &iqmData->influenceBlendIndexes[4*influence],
								decodedIndices, sizeof( decodedIndices ) ) != 0 ) {
							continue;
						}

						if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_FLOAT ) {
							if ( iqmData->influenceBlendWeights.f[4*influence+0] == decodedWeights[0] &&
							     iqmData->influenceBlendWeights.f[4*influence+1] == decodedWeights[1] &&
							     iqmData->influenceBlendWeights.f[4*influence+2] == decodedWeights[2] &&
							     iqmData->influenceBlendWeights.f[4*influence+3] == decodedWeights[3] ) {
								break;
							}
						} else {
							if ( *(int*)&iqmData->influenceBlendWeights.b[4*influence] == *(int*)&blendWeights.b[4*vtx] ) {
								break;
							}
						}
					}

					iqmData->influences[vtx] = surface->first_influence + k;

					if( k == surface->num_influences ) {
						influence = surface->first_influence + k;

						memcpy( &iqmData->influenceBlendIndexes[4*influence],
							decodedIndices, sizeof( decodedIndices ) );

						if( vertexArrayFormat[IQM_BLENDWEIGHTS] == IQM_FLOAT ) {
							iqmData->influenceBlendWeights.f[4*influence+0] = blendWeights.f[4*vtx+0];
							iqmData->influenceBlendWeights.f[4*influence+1] = blendWeights.f[4*vtx+1];
							iqmData->influenceBlendWeights.f[4*influence+2] = blendWeights.f[4*vtx+2];
							iqmData->influenceBlendWeights.f[4*influence+3] = blendWeights.f[4*vtx+3];
						} else {
							iqmData->influenceBlendWeights.b[4*influence+0] = blendWeights.b[4*vtx+0];
							iqmData->influenceBlendWeights.b[4*influence+1] = blendWeights.b[4*vtx+1];
							iqmData->influenceBlendWeights.b[4*influence+2] = blendWeights.b[4*vtx+2];
							iqmData->influenceBlendWeights.b[4*influence+3] = blendWeights.b[4*vtx+3];
						}

						totalInfluences++;
						surface->num_influences++;
					}
				}
			}
		}
	}

	if( header->num_joints )
	{
		// copy joint names
		str = iqmData->jointNames;
		joint = (iqmJoint_t *)((byte *)header + header->ofs_joints);
		for( i = 0; i < header->num_joints; i++, joint++ ) {
			char *name = (char *)header + header->ofs_text +
				joint->name;
			int len = strlen( name ) + 1;
			memcpy( str, name, len );
			str += len;
		}

		// copy joint parents
		joint = (iqmJoint_t *)((byte *)header + header->ofs_joints);
		for( i = 0; i < header->num_joints; i++, joint++ ) {
			iqmData->jointParents[i] = joint->parent;
		}

		// calculate bind joint matrices and their inverses
		mat = iqmData->bindJoints;
		matInv = iqmData->invBindJoints;
		joint = (iqmJoint_t *)((byte *)header + header->ofs_joints);
		for( i = 0; i < header->num_joints; i++, joint++ ) {
			float baseFrame[12], invBaseFrame[12];

			QuatNormalize2( joint->rotate, joint->rotate );

			JointToMatrix( joint->rotate, joint->scale, joint->translate, baseFrame );
			Matrix34Invert( baseFrame, invBaseFrame );

			if ( joint->parent >= 0 )
			{
				Matrix34Multiply( iqmData->bindJoints + 12 * joint->parent, baseFrame, mat );
				mat += 12;
				Matrix34Multiply( invBaseFrame, iqmData->invBindJoints + 12 * joint->parent, matInv );
				matInv += 12;
			}
			else
			{
				memcpy( mat, baseFrame,    sizeof(baseFrame)    );
				mat += 12;
				memcpy( matInv, invBaseFrame, sizeof(invBaseFrame) );
				matInv += 12;
			}
		}
	}

	if( header->num_poses )
	{
		// calculate pose transforms
		transform = iqmData->poses;
		framedata = (unsigned short *)((byte *)header + header->ofs_frames);
		for( i = 0; i < header->num_frames; i++ ) {
			pose = (iqmPose_t *)((byte *)header + header->ofs_poses);
			for( j = 0; j < header->num_poses; j++, pose++, transform++ ) {
				vec3_t	translate;
				quat_t	rotate;
				vec3_t	scale;

				translate[0] = pose->channeloffset[0];
				if( pose->mask & 0x001)
					translate[0] += *framedata++ * pose->channelscale[0];
				translate[1] = pose->channeloffset[1];
				if( pose->mask & 0x002)
					translate[1] += *framedata++ * pose->channelscale[1];
				translate[2] = pose->channeloffset[2];
				if( pose->mask & 0x004)
					translate[2] += *framedata++ * pose->channelscale[2];

				rotate[0] = pose->channeloffset[3];
				if( pose->mask & 0x008)
					rotate[0] += *framedata++ * pose->channelscale[3];
				rotate[1] = pose->channeloffset[4];
				if( pose->mask & 0x010)
					rotate[1] += *framedata++ * pose->channelscale[4];
				rotate[2] = pose->channeloffset[5];
				if( pose->mask & 0x020)
					rotate[2] += *framedata++ * pose->channelscale[5];
				rotate[3] = pose->channeloffset[6];
				if( pose->mask & 0x040)
					rotate[3] += *framedata++ * pose->channelscale[6];

				scale[0] = pose->channeloffset[7];
				if( pose->mask & 0x080)
					scale[0] += *framedata++ * pose->channelscale[7];
				scale[1] = pose->channeloffset[8];
				if( pose->mask & 0x100)
					scale[1] += *framedata++ * pose->channelscale[8];
				scale[2] = pose->channeloffset[9];
				if( pose->mask & 0x200)
					scale[2] += *framedata++ * pose->channelscale[9];

				VectorCopy( translate, transform->translate );
				QuatNormalize2( rotate, transform->rotate );
				VectorCopy( scale, transform->scale );
			}
		}
	}

	// copy model bounds
	if(header->ofs_bounds)
	{
		mat = iqmData->bounds;
		bounds = (iqmBounds_t *) ((byte *) header + header->ofs_bounds);
		for(i = 0; i < header->num_frames; i++)
		{
			mat[0] = bounds->bbmin[0];
			mat[1] = bounds->bbmin[1];
			mat[2] = bounds->bbmin[2];
			mat[3] = bounds->bbmax[0];
			mat[4] = bounds->bbmax[1];
			mat[5] = bounds->bbmax[2];

			mat += 6;
			bounds++;
		}
	}
	else if( header->num_meshes && header->num_frames == 0 )
	{
		mat = iqmData->bounds;

		ClearBounds( &iqmData->bounds[0], &iqmData->bounds[3] );
		for ( i = 0 ; i < header->num_vertexes ; i++ ) {
			AddPointToBounds( &iqmData->positions[i*3], &iqmData->bounds[0], &iqmData->bounds[3] );
		}
	}

#ifdef USE_VULKAN
	iqmData->temporalStructuralValidated = IQM_TemporalPaletteValid( iqmData );
	if ( iqmData->temporalStructuralValidated && IQM_TemporalH5Valid( iqmData )
			&& s_iqmTemporalModelGeneration < UINT32_MAX - 1u ) {
		iqmData->temporalContentDigest = IQM_TemporalContentDigest( iqmData );
		iqmData->temporalModelAllocationGeneration =
			++s_iqmTemporalModelGeneration;
		iqmData->temporalTopologyGeneration = (uint32_t)(
			iqmData->temporalContentDigest
			^ ( iqmData->temporalContentDigest >> 32 ) );
		if ( !iqmData->temporalTopologyGeneration )
			iqmData->temporalTopologyGeneration = 1u;
	}
	// ── GPU skinning VBO creation ────────────────────────────────────
	// Build an interleaved vertex buffer for GPU skinning:
	//   position (vec3, 12B) + normal (vec3, 12B) + texcoord (vec2, 8B)
	//   + tangent (vec4, 16B) + bone_weights (vec4, 16B) + bone_indices (byte4, 4B)
	//   = 68 bytes per vertex
	iqmData->vk_gpu_skinning = qfalse;
	iqmData->ral_vertex_buffer = NULL;
	iqmData->ral_index_buffer = NULL;
	iqmData->temporalH5Eligible = qfalse;
	VK_TemporalIqmGeometryInit( &iqmData->temporalGeometry );

	if ( header->num_meshes && header->num_joints && blendIndexes && vk.iqmGpu.available ) {
		int numVerts = header->num_vertexes;
		int numTris = header->num_triangles;
		int vertStride = 68;
		int vertBufSize = numVerts * vertStride;
		int idxBufSize = numTris * 3 * sizeof( uint32_t );
		byte *vertBuf, *idxBuf;
		uint32_t *idxPtr;

		vertBuf = ri.Malloc( vertBufSize );
		idxBuf = ri.Malloc( idxBufSize );

		// build interleaved vertex data
		for ( i = 0; i < numVerts; i++ ) {
			byte *dst = vertBuf + i * vertStride;
			float *fDst = (float *)dst;
			int influence = iqmData->influences[i];
			const byte *decodedIndices =
				&iqmData->influenceBlendIndexes[4 * influence];
			float decodedWeights[4];
			if ( iqmData->blendWeightsType == IQM_FLOAT )
				memcpy( decodedWeights,
					&iqmData->influenceBlendWeights.f[4 * influence],
					sizeof( decodedWeights ) );
			else for ( j = 0; j < 4; ++j )
				decodedWeights[j] = (float)iqmData->influenceBlendWeights.b[
					4 * influence + j] / 255.0f;

			// position (3 floats, 12 bytes at offset 0)
			fDst[0] = iqmData->positions[i*3+0];
			fDst[1] = iqmData->positions[i*3+1];
			fDst[2] = iqmData->positions[i*3+2];

			// normal (3 floats, 12 bytes at offset 12)
			fDst[3] = iqmData->normals[i*3+0];
			fDst[4] = iqmData->normals[i*3+1];
			fDst[5] = iqmData->normals[i*3+2];

			// texcoord (2 floats, 8 bytes at offset 24)
			fDst[6] = iqmData->texcoords[i*2+0];
			fDst[7] = iqmData->texcoords[i*2+1];

			// tangent (4 floats, 16 bytes at offset 32)
			if ( iqmData->tangents ) {
				fDst[8]  = iqmData->tangents[i*4+0];
				fDst[9]  = iqmData->tangents[i*4+1];
				fDst[10] = iqmData->tangents[i*4+2];
				fDst[11] = iqmData->tangents[i*4+3];
			} else {
				// no tangent data — store a default tangent (1,0,0,1)
				fDst[8]  = 1.0f;
				fDst[9]  = 0.0f;
				fDst[10] = 0.0f;
				fDst[11] = 1.0f;
			}

			// bone weights (4 floats, 16 bytes at offset 48)
			fDst[12] = decodedWeights[0]; fDst[13] = decodedWeights[1];
			fDst[14] = decodedWeights[2]; fDst[15] = decodedWeights[3];

			// bone indices (4 bytes at offset 64)
			// blendIndexes can be IQM_INT (4 bytes each) or IQM_UBYTE (1 byte each)
			memcpy( dst + 64, decodedIndices, 4u );
		}

		// build index buffer (absolute vertex indices)
		idxPtr = (uint32_t *)idxBuf;
		for ( i = 0; i < numTris * 3; i++ ) {
			idxPtr[i] = (uint32_t)iqmData->triangles[i];
		}

		// upload to portable device-local buffers
		if ( vk_create_iqm_vbo(
			&iqmData->ral_vertex_buffer, &iqmData->ral_index_buffer,
			vertBuf, vertBufSize,
			idxBuf, idxBufSize ) ) {
			iqmData->vk_total_vertexes = numVerts;
			iqmData->vk_total_indexes = numTris * 3;
			iqmData->ral_vertex_bytes = (uint64_t)vertBufSize;
			iqmData->ral_index_bytes = (uint64_t)idxBufSize;
			iqmData->vk_gpu_skinning =
				iqmData->temporalStructuralValidated == qtrue ? qtrue : qfalse;
			if ( !iqmData->vk_gpu_skinning ) {
				vk_destroy_iqm_vbo( &iqmData->ral_vertex_buffer,
					&iqmData->ral_index_buffer );
				iqmData->ral_vertex_bytes = iqmData->ral_index_bytes = 0u;
			} else if ( iqmData->temporalContentDigest
					&& iqmData->temporalModelAllocationGeneration ) {
				iqmData->temporalGeometryGeneration =
					iqmData->temporalModelAllocationGeneration;
				iqmData->temporalH5Eligible = qtrue;
				R_LOG( rch_assets, SEV_DEBUG,
					"IQM GPU skinning VBO: %d verts, %d tris (%s)\n",
					numVerts, numTris, mod_name );
			} else {
				R_LOG( rch_assets, SEV_WARN,
					"IQM H5 eligibility rejected; ordinary GPU skinning retained: %s\n",
					mod_name );
			}
		}

		ri.Free( vertBuf );
		ri.Free( idxBuf );
	}
#endif // USE_VULKAN

	return qtrue;
}

/*
=============
R_CullIQM
=============
*/
static int R_CullIQM( const iqmData_t *data, const trRefEntity_t *ent, vec3_t outBounds[2], qboolean *hasBounds ) {
	vec3_t		bounds[2];
	vec_t		*oldBounds, *newBounds;

	*hasBounds = qfalse;
	if (!data->bounds) {
		tr.pc.c_box_cull_md3_clip++;
		return CULL_CLIP;
	}

	// compute bounds pointers
	oldBounds = data->bounds + 6*ent->e.oldframe;
	newBounds = data->bounds + 6*ent->e.frame;

	// calculate a bounding box in the current coordinate system
	for (int i = 0 ; i < 3 ; i++) {
		bounds[0][i] = oldBounds[i] < newBounds[i] ? oldBounds[i] : newBounds[i];
		bounds[1][i] = oldBounds[i+3] > newBounds[i+3] ? oldBounds[i+3] : newBounds[i+3];
	}
	VectorCopy( bounds[0], outBounds[0] );
	VectorCopy( bounds[1], outBounds[1] );
	*hasBounds = qtrue;

	switch ( R_CullLocalBox( bounds ) )
	{
	case CULL_IN:
		tr.pc.c_box_cull_md3_in++;
		return CULL_IN;
	case CULL_CLIP:
		tr.pc.c_box_cull_md3_clip++;
		return CULL_CLIP;
	case CULL_OUT:
	default:
		tr.pc.c_box_cull_md3_out++;
		return CULL_OUT;
	}
}

/*
=================
R_ComputeIQMFogNum

=================
*/
static int R_ComputeIQMFogNum( const iqmData_t *data, const trRefEntity_t *ent ) {
	int			i, j;
	const fog_t			*fog;
	const vec_t		*bounds;
	const vec_t		defaultBounds[6] = { -8, -8, -8, 8, 8, 8 };
	vec3_t			diag, center;
	vec3_t			localOrigin;
	vec_t			radius;

	if ( tr.refdef.rdflags & RDF_NOWORLDMODEL ) {
		return 0;
	}

	// FIXME: non-normalized axis issues
	if (data->bounds) {
		bounds = data->bounds + 6*ent->e.frame;
	} else {
		bounds = defaultBounds;
	}
	VectorSubtract( bounds+3, bounds, diag );
	VectorMA( bounds, 0.5f, diag, center );
	VectorAdd( ent->e.origin, center, localOrigin );
	radius = 0.5f * VectorLength( diag );

	for ( i = 1 ; i < tr.world->numfogs ; i++ ) {
		fog = &tr.world->fogs[i];
		for ( j = 0 ; j < 3 ; j++ ) {
			if ( localOrigin[j] - radius >= fog->bounds[1][j] ) {
				break;
			}
			if ( localOrigin[j] + radius <= fog->bounds[0][j] ) {
				break;
			}
		}
		if ( j == 3 ) {
			return i;
		}
	}

	return 0;
}

/*
=================
R_AddIQMSurfaces

Add all surfaces of this model
=================
*/
void R_AddIQMSurfaces( trRefEntity_t *ent ) {
	iqmData_t		*data;
	srfIQModel_t		*surface;
	int			i, j;
	qboolean		personalModel;
	int			cull;
	int			fogNum;
	shader_t		*shader;
	const skin_t			*skin;
	vec3_t			cullBounds[2];
	qboolean		hasBounds;
#ifdef USE_PMLIGHT
	dlight_t		*dlights[ ARRAY_LEN( backEndData->dlights ) ];
	int				numDlights = 0, n;
#endif

	data = tr.currentModel->modelData;
	surface = data->surfaces;

	// don't add third_person objects if not in a portal
	personalModel = (ent->e.renderfx & RF_THIRD_PERSON) && (tr.viewParms.portalView == PV_NONE);

	if ( ent->e.renderfx & RF_WRAP_FRAMES ) {
		ent->e.frame %= data->num_frames;
		ent->e.oldframe %= data->num_frames;
	}

	//
	// Validate the frames so there is no chance of a crash.
	// This will write directly into the entity structure, so
	// when the surfaces are rendered, they don't need to be
	// range checked again.
	//
	if ( (ent->e.frame >= data->num_frames)
	     || (ent->e.frame < 0)
	     || (ent->e.oldframe >= data->num_frames)
	     || (ent->e.oldframe < 0) ) {
		R_LOG( rch_assets, SEV_DEBUG, "R_AddIQMSurfaces: no such frame %d to %d for '%s'\n",
			   ent->e.oldframe, ent->e.frame,
			   tr.currentModel->name );
		ent->e.frame = 0;
		ent->e.oldframe = 0;
	}

	//
	// cull the entire model if merged bounding box of both frames
	// is outside the view frustum.
	//
	cull = R_CullIQM ( data, ent, cullBounds, &hasBounds );
	if ( cull == CULL_OUT ) {
		return;
	}

	//
	// set up lighting now that we know we aren't culled
	//
	// retired stencil/projection no longer force personal-model
	// lighting via the old `r_shadows > 1` term.
	if ( !personalModel ) {
		R_SetupEntityLighting( &tr.refdef, ent );
	}

#ifdef USE_PMLIGHT
	// GPU skinning evaluates direct lights in the material pass. Only CPU
	// tessellation needs the additive lists and Forward+ union.
	if ( !(data->vk_gpu_skinning && data->num_poses > 0) && r_dynamiclight->integer
			&& ( !personalModel || tr.viewParms.portalView != PV_NONE ) ) {
		R_TransformDlights( tr.viewParms.num_dlights, tr.viewParms.dlights, &tr.or );
		for ( n = 0; n < tr.viewParms.num_dlights; n++ ) {
			dlight_t *dl = &tr.viewParms.dlights[ n ];
			if ( !hasBounds || !R_LightCullBounds( dl, cullBounds[0], cullBounds[1] ) )
				dlights[ numDlights++ ] = dl;
		}
	}
#endif

	//
	// see if we are in a fog volume
	//
	fogNum = R_ComputeIQMFogNum( data, ent );

	for ( i = 0 ; i < data->num_surfaces ; i++ ) {
		if ( (ent->e.renderfx & WIRED_RF_IQM_SURFACE) && ent->e.skinNum != i ) {
			surface++;
			continue;
		}
		const cmSkin_t *atlas = ent->e.characterSkin && ri.GetCharacterSkin
			? ri.GetCharacterSkin( ent->e.characterSkin ) : NULL;
		if(ent->e.customShader)
			shader = R_GetShaderByHandle( ent->e.customShader );
		else if ( atlas && atlas->singlePath && atlas->fallbackShader )
			shader = R_GetShaderByHandle( atlas->fallbackShader );
		else if(ent->e.customSkin > 0 && ent->e.customSkin < tr.numSkins)
		{
			skin = R_GetSkinByHandle(ent->e.customSkin);
			shader = tr.defaultShader;

			for(j = 0; j < skin->numSurfaces; j++)
			{
				if (!strcmp(skin->surfaces[j].name, surface->name))
				{
					shader = skin->surfaces[j].shader;
					break;
				}
			}
		} else {
			shader = surface->shader;
		}

		// legacy stencil-volume + planar-projection model
		// shadows RETIRED (unified r_shadows 2/3 = cast/all = CSM directional shadow).

		if ( !personalModel ) {
			R_AddDrawSurf( (void *)surface, shader, fogNum, 0 );
			tr.needScreenMap |= shader->hasScreenMap;
		}

#ifdef USE_PMLIGHT
		if ( numDlights && shader->lightingStage >= 0 ) {
			for ( n = 0; n < numDlights; n++ ) {
				tr.light = dlights[ n ];
				R_AddLitSurf( (void *)surface, shader, fogNum );
			}
		}
#endif

		surface++;
	}
}


static void ComputePoseMats( iqmData_t *data, int frame, int oldframe,
			      float backlerp, float *poseMats ) {
	iqmTransform_t relativeJoints[IQM_MAX_JOINTS];
	iqmTransform_t *relativeJoint;
	const iqmTransform_t *pose;
	const iqmTransform_t *oldpose;
	const int *jointParent;
	const float *invBindMat;
	float *poseMat, lerp;
	int i;

	relativeJoint = relativeJoints;

	// copy or lerp animation frame pose
	if ( oldframe == frame ) {
		pose = &data->poses[frame * data->num_poses];
		for ( i = 0; i < data->num_poses; i++, pose++, relativeJoint++ ) {
			VectorCopy( pose->translate, relativeJoint->translate );
			QuatCopy( pose->rotate, relativeJoint->rotate );
			VectorCopy( pose->scale, relativeJoint->scale );
		}
	} else {
		lerp = 1.0f - backlerp;
		pose = &data->poses[frame * data->num_poses];
		oldpose = &data->poses[oldframe * data->num_poses];
		for ( i = 0; i < data->num_poses; i++, oldpose++, pose++, relativeJoint++ ) {
			relativeJoint->translate[0] = oldpose->translate[0] * backlerp + pose->translate[0] * lerp;
			relativeJoint->translate[1] = oldpose->translate[1] * backlerp + pose->translate[1] * lerp;
			relativeJoint->translate[2] = oldpose->translate[2] * backlerp + pose->translate[2] * lerp;

			relativeJoint->scale[0] = oldpose->scale[0] * backlerp + pose->scale[0] * lerp;
			relativeJoint->scale[1] = oldpose->scale[1] * backlerp + pose->scale[1] * lerp;
			relativeJoint->scale[2] = oldpose->scale[2] * backlerp + pose->scale[2] * lerp;

			QuatSlerp( oldpose->rotate, pose->rotate, lerp, relativeJoint->rotate );
		}
	}

	// multiply by inverse of bind pose and parent 'pose mat' (bind pose transform matrix)
	relativeJoint = relativeJoints;
	jointParent = data->jointParents;
	invBindMat = data->invBindJoints;
	poseMat = poseMats;
	for ( i = 0; i < data->num_poses; i++, relativeJoint++, jointParent++, invBindMat += 12, poseMat += 12 ) {
		float mat1[12], mat2[12];

		JointToMatrix( relativeJoint->rotate, relativeJoint->scale, relativeJoint->translate, mat1 );

		if ( *jointParent >= 0 ) {
			Matrix34Multiply( &data->bindJoints[(*jointParent)*12], mat1, mat2 );
			Matrix34Multiply( mat2, invBindMat, mat1 );
			Matrix34Multiply( &poseMats[(*jointParent)*12], mat1, poseMat );
		} else {
			Matrix34Multiply( mat1, invBindMat, poseMat );
		}
	}
}

#ifdef USE_VULKAN
qboolean R_IqmTemporalModelView( const iqmData_t *data,
		temporalIqmModelView_t *out ) {
	temporalIqmModelView_t candidate;
	if ( !data || !out || data->temporalStructuralValidated != qtrue )
		return qfalse;
	memset( &candidate, 0, sizeof( candidate ) );
	candidate.modelDataToken = (uintptr_t)data;
	candidate.contentDigest = data->temporalContentDigest;
	candidate.topologyGeneration = data->temporalTopologyGeneration;
	candidate.modelAllocationGeneration = data->temporalModelAllocationGeneration;
	candidate.numFrames = (uint32_t)data->num_frames;
	candidate.numJoints = (uint32_t)data->num_joints;
	candidate.numPoses = (uint32_t)data->num_poses;
	candidate.jointParents = (const int32_t *)data->jointParents;
	candidate.bindJoints = data->bindJoints;
	candidate.inverseBindJoints = data->invBindJoints;
	candidate.poses = (const temporalIqmTransform_t *)data->poses;
	candidate.validated = qtrue;
	*out = candidate;
	return qtrue;
}

image_t *R_IqmOrdinaryImageForShader( const shader_t *shader ) {
	if ( shader && shader->stages[0]
			&& shader->stages[0]->bundle[0].image[0] )
		return shader->stages[0]->bundle[0].image[0];
	if ( tr.defaultShader->stages[0]
			&& tr.defaultShader->stages[0]->bundle[0].image[0] )
		return tr.defaultShader->stages[0]->bundle[0].image[0];
	return tr.whiteImage;
}
#endif

static void ComputeJointMats( iqmData_t *data, int frame, int oldframe,
			      float backlerp, float *mat ) {
	float	*mat1;

	if ( data->num_poses == 0 ) {
		memcpy( mat, data->bindJoints, data->num_joints * 12 * sizeof(float) );
		return;
	}

	ComputePoseMats( data, frame, oldframe, backlerp, mat );

	for( int i = 0; i < data->num_joints; i++ ) {
		float outmat[12];
		mat1 = mat + 12 * i;

		memcpy(outmat, mat1, sizeof(outmat));

		Matrix34Multiply( outmat, data->bindJoints + 12*i, mat1 );
	}
}


/*
=================
RB_AddIQMSurfaces

Compute vertices for this model surface
=================
*/
void RB_IQMSurfaceAnim( const surfaceType_t *surface ) {
	srfIQModel_t	*surf = (srfIQModel_t *)surface;
	iqmData_t	*data = surf->data;
	float		poseMats[IQM_MAX_JOINTS * 12];
	float		*influenceVtxMat = data->influenceVtxMat;
	float		*influenceNrmMat = data->influenceNrmMat;
	int		i;

	float		*xyz;
	float		*normal;
	float		*texCoords;
	byte		*color;
	vec4_t		*outXYZ;
	vec4_t		*outNormal;
	float		*outTexCoord;
	color4ub_t	*outColor;

	int	frame = data->num_frames ? backEnd.currentEntity->e.frame % data->num_frames : 0;
	int	oldframe = data->num_frames ? backEnd.currentEntity->e.oldframe % data->num_frames : 0;
	float	backlerp = backEnd.currentEntity->e.backlerp;

	int		*tri;
	glIndex_t	*ptr;
	glIndex_t	base;

#ifdef USE_VULKAN
	// ── GPU skinning path ────────────────────────────────────────────
	// If GPU skinning is available for this model, compute bone matrices
	// on CPU, upload to UBO, and issue a GPU draw call. Skip the CPU
	// tessellation path entirely.
	if ( data->vk_gpu_skinning && data->num_poses > 0 ) {
		float boneMatsGpu[IQM_MAX_JOINTS * 12];
		float mvp[16];
		qboolean temporalExactDrawn;
		temporalIqmModelView_t temporalModel;
		int normalizedFrame, normalizedOldFrame;
		float normalizedBacklerp;
		image_t *ordinaryImage;

		// Ordinary and temporal IQM use the exact same loader-authoritative
		// palette and canonical Vulkan raster transform.
		if ( !R_TemporalMotionBuildCanonicalMvp( backEnd.or.modelMatrix,
				backEnd.viewParms.projectionMatrix, mvp )
				|| !R_IqmTemporalModelView( data, &temporalModel )
				|| !R_TemporalIqmNormalizeFrameTuple( temporalModel.numFrames,
					backEnd.currentEntity->e.frame,
					backEnd.currentEntity->e.oldframe, backlerp,
					&normalizedFrame, &normalizedOldFrame,
					&normalizedBacklerp )
				|| !R_TemporalIqmBuildPaletteTuple( &temporalModel,
					normalizedFrame, normalizedOldFrame, normalizedBacklerp,
					(float (*)[4])boneMatsGpu ) ) {
			vk_temporal_iqm_reject_current_draw();
			return;
		}

		// Resolve through the same helper the active temporal pre-scan uses.
		// This preserves the ordinary fallback order while making material
		// identity a single exact seam.
		ordinaryImage = R_IqmOrdinaryImageForShader( tess.shader );
		if ( !ordinaryImage ) {
			// Drawn by neither path, and the temporal pre-scan did not take it as a candidate: nothing to reject.
			return;
		}

		// The exact path intercepts before ordinary UBO/ring/pipeline state is
		// touched. A pre-emission rejection falls back to the unchanged ordinary
		// draw; a completed exact segment returns true and is never replayed.
		// Keep the rig's normal and ORM maps under a character albedo override.
		const shader_t *material = backEnd.currentEntity->e.characterSkin
			&& !backEnd.currentEntity->e.customShader ? surf->shader : tess.shader;
		const shaderStage_t *stage = material ? material->stages[0] : NULL;
		image_t *normalMap = stage ? stage->bundle[2].image[0] : NULL;
		image_t *ormMap = stage ? stage->bundle[3].image[0] : NULL;
		temporalExactDrawn = qfalse;
		if ( !ormMap && !(backEnd.currentEntity->e.renderfx & WIRED_RF_IQM_TINT) ) {
			temporalExactDrawn = vk_temporal_iqm_draw_exact( data, surf,
				ordinaryImage, (const float (*)[4])boneMatsGpu, mvp );
		}
		if ( !temporalExactDrawn ) {
			vk_draw_iqm_gpu(
				data->ral_vertex_buffer,
				data->ral_index_buffer,
				surf->first_triangle * 3,
				surf->num_triangles * 3,
				boneMatsGpu,
				data->num_poses,
				ordinaryImage->ralDescriptor,
				normalMap ? normalMap->ralDescriptor : NULL,
				ormMap ? ormMap->ralDescriptor : NULL,
				mvp, data->bounds ? data->bounds + 6 * normalizedFrame : NULL );
		}

		// Shadow caster capture. This GPU-skin path returns before tess.xyz is
		// touched, so the deformed-mesh snapshot (vk_shadow_capture_mesh) never
		// sees it — without this, GPU-skinned IQM models (players) cast no shadow.
		// Hand the static VBO/IBO + draw range, the bone matrices just computed
		// (same pose as the draw above — no recompute), and this entity's
		// model->world to the shadow pass; it skins the caster next frame via the
		// skinned shadow VS. Skipped internally when shadow mapping is off / the
		// entity is a viewmodel / depth-hacked / RF_NOSHADOW.
		vk_shadow_capture_iqm(
			data->ral_vertex_buffer,
			data->ral_index_buffer,
			surf->first_triangle * 3,
			surf->num_triangles * 3,
			boneMatsGpu,
			data->num_poses,
			data->bounds ? data->bounds + 6 * frame : NULL );

		return; // skip CPU tessellation
	}
#endif // USE_VULKAN

	RB_CHECKOVERFLOW( surf->num_vertexes, surf->num_triangles * 3 );

	xyz = &data->positions[surf->first_vertex * 3];
	normal = &data->normals[surf->first_vertex * 3];
	texCoords = &data->texcoords[surf->first_vertex * 2];

	if ( data->colors ) {
		color = &data->colors[surf->first_vertex * 4];
	} else {
		color = NULL;
	}

	outXYZ = &tess.xyz[tess.numVertexes];
	outNormal = &tess.normal[tess.numVertexes];
	outTexCoord = &tess.texCoords[0][tess.numVertexes][0];
	outColor = &tess.vertexColors[tess.numVertexes];

	if ( data->num_poses > 0 ) {
		// compute interpolated joint matrices
		ComputePoseMats( data, frame, oldframe, backlerp, poseMats );

		// compute vertex blend influence matricies
		for( i = 0; i < surf->num_influences; i++ ) {
			int influence = surf->first_influence + i;
			float *vtxMat = &influenceVtxMat[12*i];
			float *nrmMat = &influenceNrmMat[9*i];
			int	j;
			float	blendWeights[4];

			if ( data->blendWeightsType == IQM_FLOAT ) {
				blendWeights[0] = data->influenceBlendWeights.f[4*influence + 0];
				blendWeights[1] = data->influenceBlendWeights.f[4*influence + 1];
				blendWeights[2] = data->influenceBlendWeights.f[4*influence + 2];
				blendWeights[3] = data->influenceBlendWeights.f[4*influence + 3];
			} else {
				blendWeights[0] = (float)data->influenceBlendWeights.b[4*influence + 0] / 255.0f;
				blendWeights[1] = (float)data->influenceBlendWeights.b[4*influence + 1] / 255.0f;
				blendWeights[2] = (float)data->influenceBlendWeights.b[4*influence + 2] / 255.0f;
				blendWeights[3] = (float)data->influenceBlendWeights.b[4*influence + 3] / 255.0f;
			}

			if ( blendWeights[0] <= 0.0f ) {
				// no blend joint, use identity matrix.
				vtxMat[0] = identityMatrix[0];
				vtxMat[1] = identityMatrix[1];
				vtxMat[2] = identityMatrix[2];
				vtxMat[3] = identityMatrix[3];
				vtxMat[4] = identityMatrix[4];
				vtxMat[5] = identityMatrix[5];
				vtxMat[6] = identityMatrix[6];
				vtxMat[7] = identityMatrix[7];
				vtxMat[8] = identityMatrix[8];
				vtxMat[9] = identityMatrix[9];
				vtxMat[10] = identityMatrix[10];
				vtxMat[11] = identityMatrix[11];
			} else {
				// compute the vertex matrix by blending the up to
				// four blend weights
				vtxMat[0] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 0];
				vtxMat[1] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 1];
				vtxMat[2] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 2];
				vtxMat[3] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 3];
				vtxMat[4] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 4];
				vtxMat[5] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 5];
				vtxMat[6] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 6];
				vtxMat[7] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 7];
				vtxMat[8] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 8];
				vtxMat[9] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 9];
				vtxMat[10] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 10];
				vtxMat[11] = blendWeights[0] * poseMats[12 * data->influenceBlendIndexes[4*influence + 0] + 11];

				for ( j = 1; j < ARRAY_LEN( blendWeights ); j++ ) {
					if ( blendWeights[j] <= 0.0f ) {
						break;
					}

					vtxMat[0] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 0];
					vtxMat[1] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 1];
					vtxMat[2] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 2];
					vtxMat[3] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 3];
					vtxMat[4] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 4];
					vtxMat[5] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 5];
					vtxMat[6] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 6];
					vtxMat[7] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 7];
					vtxMat[8] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 8];
					vtxMat[9] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 9];
					vtxMat[10] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 10];
					vtxMat[11] += blendWeights[j] * poseMats[12 * data->influenceBlendIndexes[4*influence + j] + 11];
				}
			}

			// compute the normal matrix as transpose of the adjoint
			// of the vertex matrix
			nrmMat[ 0] = vtxMat[ 5]*vtxMat[10] - vtxMat[ 6]*vtxMat[ 9];
			nrmMat[ 1] = vtxMat[ 6]*vtxMat[ 8] - vtxMat[ 4]*vtxMat[10];
			nrmMat[ 2] = vtxMat[ 4]*vtxMat[ 9] - vtxMat[ 5]*vtxMat[ 8];
			nrmMat[ 3] = vtxMat[ 2]*vtxMat[ 9] - vtxMat[ 1]*vtxMat[10];
			nrmMat[ 4] = vtxMat[ 0]*vtxMat[10] - vtxMat[ 2]*vtxMat[ 8];
			nrmMat[ 5] = vtxMat[ 1]*vtxMat[ 8] - vtxMat[ 0]*vtxMat[ 9];
			nrmMat[ 6] = vtxMat[ 1]*vtxMat[ 6] - vtxMat[ 2]*vtxMat[ 5];
			nrmMat[ 7] = vtxMat[ 2]*vtxMat[ 4] - vtxMat[ 0]*vtxMat[ 6];
			nrmMat[ 8] = vtxMat[ 0]*vtxMat[ 5] - vtxMat[ 1]*vtxMat[ 4];
		}

		// transform vertexes and fill other data
		for( i = 0; i < surf->num_vertexes;
		     i++, xyz+=3, normal+=3, texCoords+=2,
		     outXYZ++, outNormal++, outTexCoord+=2 ) {
			int influence = data->influences[surf->first_vertex + i] - surf->first_influence;
			float *vtxMat = &influenceVtxMat[12*influence];
			float *nrmMat = &influenceNrmMat[9*influence];

			outTexCoord[0] = texCoords[0];
			outTexCoord[1] = texCoords[1];

			(*outXYZ)[0] =
				vtxMat[ 0] * xyz[0] +
				vtxMat[ 1] * xyz[1] +
				vtxMat[ 2] * xyz[2] +
				vtxMat[ 3];
			(*outXYZ)[1] =
				vtxMat[ 4] * xyz[0] +
				vtxMat[ 5] * xyz[1] +
				vtxMat[ 6] * xyz[2] +
				vtxMat[ 7];
			(*outXYZ)[2] =
				vtxMat[ 8] * xyz[0] +
				vtxMat[ 9] * xyz[1] +
				vtxMat[10] * xyz[2] +
				vtxMat[11];

			(*outNormal)[0] =
				nrmMat[ 0] * normal[0] +
				nrmMat[ 1] * normal[1] +
				nrmMat[ 2] * normal[2];
			(*outNormal)[1] =
				nrmMat[ 3] * normal[0] +
				nrmMat[ 4] * normal[1] +
				nrmMat[ 5] * normal[2];
			(*outNormal)[2] =
				nrmMat[ 6] * normal[0] +
				nrmMat[ 7] * normal[1] +
				nrmMat[ 8] * normal[2];
		}
	} else {
		// copy vertexes and fill other data
		for( i = 0; i < surf->num_vertexes;
			i++, xyz+=3, normal+=3, texCoords+=2,
			outXYZ++, outNormal++, outTexCoord+=2 ) {
			outTexCoord[0] = texCoords[0];
			outTexCoord[1] = texCoords[1];

			(*outXYZ)[0] = xyz[0];
			(*outXYZ)[1] = xyz[1];
			(*outXYZ)[2] = xyz[2];

			(*outNormal)[0] = normal[0];
			(*outNormal)[1] = normal[1];
			(*outNormal)[2] = normal[2];
		}
	}

	if ( color ) {
		memcpy( outColor, color, surf->num_vertexes * sizeof( outColor[0] ) );
	} else {
		memset( outColor, 0, surf->num_vertexes * sizeof( outColor[0] ) );
	}

	tri = data->triangles + 3 * surf->first_triangle;
	ptr = &tess.indexes[tess.numIndexes];
	base = tess.numVertexes;

	for( i = 0; i < surf->num_triangles; i++ ) {
		*ptr++ = base + (*tri++ - surf->first_vertex);
		*ptr++ = base + (*tri++ - surf->first_vertex);
		*ptr++ = base + (*tri++ - surf->first_vertex);
	}

	tess.numIndexes += 3 * surf->num_triangles;
	tess.numVertexes += surf->num_vertexes;

#if FEAT_SHADOW_MAPPING
	// Snapshot this CPU-skinned IQM surface for next
	// frame's shadow pass. (The GPU-skinning branch above returns before tess.xyz
	// is touched, so it never reaches here — that path is handled separately.) No-op if
	// the entity isn't an opaque caster / shadow mapping off.
	vk_shadow_capture_mesh( tess.numVertexes - surf->num_vertexes, surf->num_vertexes,
	                        tess.numIndexes - 3 * surf->num_triangles, 3 * surf->num_triangles );
#endif
}

int R_IQMLerpTag( orientation_t *tag, iqmData_t *data,
		  int startFrame, int endFrame,
		  float frac, const char *tagName ) {
	float	jointMats[IQM_MAX_JOINTS * 12];
	int	joint;
	char	*names = data->jointNames;

	// get joint number by reading the joint names
	for( joint = 0; joint < data->num_joints; joint++ ) {
		if( !strcmp( tagName, names ) )
			break;
		names += strlen( names ) + 1;
	}
	if( joint >= data->num_joints ) {
		AxisClear( tag->axis );
		VectorClear( tag->origin );
		return qfalse;
	}

	ComputeJointMats( data, startFrame, endFrame, frac, jointMats );

	tag->axis[0][0] = jointMats[12 * joint + 0];
	tag->axis[1][0] = jointMats[12 * joint + 1];
	tag->axis[2][0] = jointMats[12 * joint + 2];
	tag->origin[0] = jointMats[12 * joint + 3];
	tag->axis[0][1] = jointMats[12 * joint + 4];
	tag->axis[1][1] = jointMats[12 * joint + 5];
	tag->axis[2][1] = jointMats[12 * joint + 6];
	tag->origin[1] = jointMats[12 * joint + 7];
	tag->axis[0][2] = jointMats[12 * joint + 8];
	tag->axis[1][2] = jointMats[12 * joint + 9];
	tag->axis[2][2] = jointMats[12 * joint + 10];
	tag->origin[2] = jointMats[12 * joint + 11];

	return qtrue;
}

#endif // FEAT_IQM
