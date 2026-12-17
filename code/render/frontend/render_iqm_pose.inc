// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Store frame-major bone transforms. Skin only the poses used by a draw.
typedef struct { uint32_t name; int32_t parent; float trs[10]; } wired_iqm_joint_t;
typedef struct { int32_t parent; uint32_t mask; float offset[10], scale[10]; } wired_iqm_pose_t;

static wired_iqm_matrix_t wired_iqm_mul( wired_iqm_matrix_t a, wired_iqm_matrix_t b ) {
	wired_iqm_matrix_t result;
	for ( int i = 0; i < 3; ++i )
		for ( int j = 0; j < 4; ++j )
			result.m[i][j] = a.m[i][0]*b.m[0][j] + a.m[i][1]*b.m[1][j]
				+ a.m[i][2]*b.m[2][j] + (j == 3 ? a.m[i][3] : 0);
	return result;
}

static qboolean wired_iqm_trs( const float *v, wired_iqm_matrix_t *out ) {
	float x = v[3], y = v[4], z = v[5], w = v[6];
	float len = x*x + y*y + z*z + w*w;
	if ( !ModelFinite( v, 10 ) || !isfinite(len) || len < 1e-12f ) return qfalse;
	float k = 2.0f / len;
	wired_iqm_matrix_t r = {{ {1-k*(y*y+z*z), k*(x*y-z*w), k*(x*z+y*w), v[0]},
		{k*(x*y+z*w), 1-k*(x*x+z*z), k*(y*z-x*w), v[1]},
		{k*(x*z-y*w), k*(y*z+x*w), 1-k*(x*x+y*y), v[2]} }};
	for ( int i = 0; i < 3; ++i )
		for ( int j = 0; j < 3; ++j ) r.m[i][j] *= v[7+j];
	*out = r;
	return qtrue;
}

static qboolean wired_iqm_name( const byte *bytes, const neutralIqmHeader_t *h,
		uint32_t index, char *dest, size_t capacity ) {
	if ( index >= h->numText ) return qfalse;
	const char *name = (const char *)bytes + h->ofsText + index;
	size_t len = strnlen( name, h->numText - index );
	if ( len >= capacity || len == h->numText - index ) return qfalse;
	memcpy( dest, name, len + 1 );
	return qtrue;
}

static qboolean wired_iqm_frames( const byte *bytes, const neutralIqmHeader_t *h,
		const byte *ids, const byte *weights, renderModelSnapshot_t *out ) {
	enum { maxBones = 128 };
	wired_iqm_matrix_t inverse[maxBones], world[maxBones];
	wired_iqm_pose_t poses[maxBones];
	uint32_t channels = 0;
	const uint32_t bones = h->numJoints, frames = h->numFrames;
	if ( !frames && !h->numAnims && !bones ) return qtrue;
	if ( !bones || bones > maxBones || frames > RENDER_SUBMISSION_MAX_MODEL_FRAMES
			|| (frames && (h->numPoses != bones || !ids || !weights))
			|| h->numAnims > MAX_IQM_ANIMS || h->numFrameChannels > bones * 10
			|| !ModelRange( h->filesize, h->ofsJoints, bones, sizeof(wired_iqm_joint_t) )
			|| !ModelRange( h->filesize, h->ofsPoses, h->numPoses, sizeof(*poses) )
			|| !ModelRange( h->filesize, h->ofsAnims, h->numAnims, 20 )
			|| !ModelRange( h->filesize, h->ofsFrames, frames*h->numFrameChannels, 2 ) )
		return qfalse;
	out->animCount = h->numAnims;
	if ( out->animCount ) {
		out->animations = calloc( out->animCount, sizeof(*out->animations) );
		if ( !out->animations ) return qfalse;
	}
	for ( uint32_t i = 0; i < h->numAnims; ++i ) {
		uint32_t a[5];
		memcpy( a, bytes + h->ofsAnims + i*20, 20 );
		iqmAnimInfo_t *anim = &out->animations[i];
		for ( int j = 0; j < 5; ++j ) a[j] = LittleLong(a[j]);
		memcpy( &anim->framerate, &a[3], sizeof(float) );
		if ( !wired_iqm_name(bytes,h,a[0],anim->name,sizeof(anim->name))
				|| a[1] >= frames || !a[2] || a[2] > frames-a[1]
				|| !isfinite(anim->framerate) || anim->framerate < 0 ) return qfalse;
		anim->first_frame = a[1];
		anim->num_frames = a[2];
		anim->flags = a[4];
	}
	out->tagCount = bones;
	out->frameCount = frames ? frames : 1;
	wired_iqm_matrix_t *palette = NULL;
	if ( frames ) {
		palette = calloc( (size_t)frames*bones, sizeof(*palette) );
		out->palette = palette;
		if ( !palette ) return qfalse;
	}
	if ( SnapshotBytes(out) > RENDER_SUBMISSION_MAX_MODEL_BYTES ) return qfalse;
	renderModelTag_t *tags = calloc( (size_t)bones*out->frameCount, sizeof(*tags) );
	out->tags = tags;
	if ( !tags ) return qfalse;
	for ( uint32_t i = 0; i < bones; ++i ) {
		wired_iqm_joint_t j;
		wired_iqm_matrix_t local, inv;
		memcpy( &j, bytes+h->ofsJoints+i*sizeof(j), sizeof(j) );
		j.parent = LittleLong(j.parent);
		for ( int k = 0; k < 10; ++k ) j.trs[k] = LittleFloat(j.trs[k]);
		if ( j.parent < -1 || j.parent >= (int)i || !wired_iqm_trs(j.trs,&local)
				|| !wired_iqm_name(bytes,h,LittleLong(j.name),tags[i].name,sizeof(tags[i].name)) )
			return qfalse;
		for ( int k = 0; k < 3; ++k ) {
			float s = j.trs[7+k];
			if ( fabsf(s) < 1e-8f ) return qfalse;
			for ( int d = 0; d < 3; ++d ) inv.m[k][d] = local.m[d][k] / (s*s);
			inv.m[k][3] = -DotProduct(inv.m[k],j.trs);
		}
		inverse[i] = j.parent < 0 ? inv : wired_iqm_mul(inv,inverse[j.parent]);
		wired_iqm_pose_t *p = &poses[i];
		if ( !frames ) {
			memset(p,0,sizeof(*p));
			p->parent = j.parent;
			memcpy(p->offset,j.trs,sizeof(j.trs));
			continue;
		}
		memcpy(p,bytes+h->ofsPoses+i*sizeof(*p),sizeof(*p));
		p->parent = LittleLong(p->parent);
		p->mask = LittleLong(p->mask);
		if ( p->parent != j.parent || p->mask > 1023 ) return qfalse;
		for ( int k = 0; k < 10; ++k ) {
			p->offset[k] = LittleFloat(p->offset[k]);
			p->scale[k] = LittleFloat(p->scale[k]);
			channels += (p->mask >> k)&1;
		}
	}
	if ( channels != h->numFrameChannels ) return qfalse;
	if ( frames ) {
		wired_iqm_weights_t *influences = calloc( out->vertexCount, sizeof(*influences) );
		out->influences = influences;
		if ( !influences ) return qfalse;
		for ( uint32_t v = 0; v < out->vertexCount; ++v ) {
			int count = 0;
			for ( int k = 0; k < 4; ++k ) {
				if ( !weights[4*v+k] ) continue;
				if ( ids[4*v+k] >= bones ) return qfalse;
				influences[v].ids[count] = ids[4*v+k];
				influences[v].weights[count++] = weights[4*v+k];
			}
			if ( !count ) return qfalse;
		}
	}
	uint32_t cursor = h->ofsFrames;
	for ( uint32_t f = 0; f < out->frameCount; ++f ) {
		for ( uint32_t i = 0; i < bones; ++i ) {
			wired_iqm_pose_t *p = &poses[i];
			float v[10];
			for ( int k = 0; k < 10; ++k ) {
				v[k] = p->offset[k];
				if ( p->mask & (1u<<k) ) {
					v[k] += (bytes[cursor] + 256u*bytes[cursor+1])*p->scale[k];
					cursor += 2;
				}
			}
			if ( !wired_iqm_trs(v,&world[i]) ) return qfalse;
			if ( p->parent >= 0 ) world[i] = wired_iqm_mul(world[p->parent],world[i]);
			if ( frames ) {
				wired_iqm_matrix_t *skin = &palette[f*bones+i];
				*skin = wired_iqm_mul(world[i],inverse[i]);
				for ( int k = 0; k < 3; ++k )
					if ( !ModelFinite(skin->m[k],4) ) return qfalse;
			}
			renderModelTag_t *tag = &tags[f*bones+i];
			if ( f ) memcpy(tag->name,tags[i].name,sizeof(tag->name));
			for ( int k = 0; k < 3; ++k ) {
				if ( !ModelFinite(world[i].m[k],4) ) return qfalse;
				tag->origin[k] = world[i].m[k][3];
				for ( int d = 0; d < 3; ++d ) tag->axis[d][k] = world[i].m[k][d];
			}
		}
	}
	return qtrue;
}
