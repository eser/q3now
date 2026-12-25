// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Integrate incident light separately on both sides. A thin surface must
// never send an incoming light through to its opposite hemisphere.
static void wired_model_incident( const wiredLightCache_t *cache, const wiredModelSample_t *sample,
		const float *position, const float *rgb, float range2, float power,
		const float *axis, float sourceArea, unsigned owner, float incident[2][3] )
{
	float d[3];
	VectorSubtract(position,sample->position,d);
	float r2 = DotProduct(d,d), facing = DotProduct(d,sample->normal);
	if ( r2 >= range2 || r2 < 1e-6f || !facing ) return;
	float length = sqrtf(r2), gain = fabsf(facing)/length;
	if ( power > 0 ) {
		// Same finite-radius point falloff as the light page.
		gain *= 8*power*(1.f/(r2+256)-1.f/(range2+256));
	} else {
		// A moving emitter represents six orthogonal faces at one centre.
		float outgoing = axis ? -DotProduct(d,axis) : fabsf(d[0])+fabsf(d[1])+fabsf(d[2]);
		if ( outgoing <= 0 ) return;
		gain *= outgoing/length*(1-r2/range2)/(r2+sourceArea);
	}
	if ( !(gain > 0) ) return;
	int side = facing < 0;
	float normal[3];
	VectorScale(sample->normal,side ? -1.f : 1.f,normal);
	if ( wired_page_blocked(cache,sample->position,normal,d,length,owner) ) return;
	VectorMA(incident[side],gain,rgb,incident[side]);
}

int wired_light_model_patches( const renderSubmissionWorldSlot_t *slot, int depth )
{
	if ( !slot->lightCache || depth < 1 || depth > WIRED_LIGHT_MAX_BOUNCES ) return 0;
	return slot->lightCache->modelPatches[depth-1];
}

// Publish a whole depth together. Until then every source points at the
// previous depth, even when its own sample has already received light.
static int wired_model_publish( wiredLightCache_t *cache, int cursor, int depth )
{
	int start = cursor;
	for ( int i = 0; i < cache->boxCount; ++i ) {
		wiredLightMesh_t *mesh = cache->meshes+i;
		if ( depth == 1 ) VectorClear(mesh->indirect);
		for ( int j = 0; j < mesh->sampleCount; ++j ) {
			wiredModelSample_t *s = mesh->samples+j;
			for ( int side = 0; side < 2; ++side ) {
				s->patch[side] = -1;
				// Equal-area strata give an area mean. The draw shader
				// applies the model albedo, so retain incident light here.
				if ( depth > 1 ) {
					VectorMA(mesh->indirect,1.f/mesh->sampleCount,s->incident[side],mesh->indirect);
					VectorAdd(s->indirect[side],s->incident[side],s->indirect[side]);
				} else {
					VectorClear(s->indirect[side]);
				}
				float flux[3];
				float area = fminf(s->area,4096.f);
				for ( int c = 0; c < 3; ++c )
					flux[c] = s->incident[side][c]*s->rho[c]*area/3.14159265f;
				if ( !(flux[0]+flux[1]+flux[2] > 0) ) continue;
				wiredPageWord_t *p = cache->words+cursor;
				VectorScale(s->normal,side ? -1.f : 1.f,p[1].v);
				VectorMA(s->position,.125f,p[1].v,p[0].v);
				VectorCopy(flux,p[2].v);
				p[0].v[3] = 1024+area;
				// Visibility to the receiver must still test the rest of this mesh.
				p[1].v[3] = p[2].v[3] = 0;
				s->patch[side] = cursor;
				cursor += 3;
			}
			memset(s->incident,0,sizeof(s->incident));
		}
	}
	cache->modelPatches[depth-1] = (cursor-start)/3;
	return cursor;
}

static int wired_model_returns( wiredLightCache_t *cache, int cursor )
{
	memset(cache->modelPatches,0,sizeof(cache->modelPatches));
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		for ( int j = 0; j < mesh->sampleCount; ++j ) {
			wiredModelSample_t *s = mesh->samples+j;
			if ( !(s->rho[0]+s->rho[1]+s->rho[2] > 0) ) continue;
			float (*incident)[3] = s->incident;
			for ( int k = 0; k < cache->count; ++k ) {
				const wiredStaticLight_t *l = cache->lights+k;
				if ( l->power > 0 )
					wired_model_incident(cache,s,l->pos,l->color,1024*l->power,l->power,NULL,0,0,incident);
			}
			for ( int k = cache->bounceStart; k < cache->emitterEnd; k += 3 ) {
				const wiredPageWord_t *p = cache->words+k;
				wired_model_incident(cache,s,p[0].v,p[2].v,p[1].v[3],0,p[1].v,p[0].v[3],0,incident);
			}
			for ( int k = 0; k < cache->moverCount; ++k ) {
				const wiredMovingLight_t *m = cache->movers+k;
				if ( m->owner == mesh->owner ) continue;
				wired_model_incident(cache,s,m->position,m->flux,m->range*m->range,0,NULL,1024+m->area,m->owner,incident);
			}
		}
	}
	return wired_model_publish(cache,cursor,1);
}

// Pick the brightest uncovered footprint first. Nearby samples with
// similar normals compete, while opposite sides can occupy separate taps.
static void wired_model_gi_packet( const wiredLightMesh_t *mesh, const refEntity_t *entity,
		float mix, wiredModelGi_t *out )
{
	*out = (wiredModelGi_t){0};
	float shift[3];
	VectorSubtract(entity->origin,mesh->pose.origin,shift);
	for ( int k = 0; k < WIRED_MODEL_GI_TAPS; ++k ) {
		float best = 0;
		wiredModelGiTap_t *tap = out->taps+k;
		for ( int i = 0; i < mesh->sampleCount; ++i ) {
			const wiredModelSample_t *s = mesh->samples+i;
			float position[3];
			VectorAdd(s->position,shift,position);
			for ( int side = 0; side < 2; ++side ) {
				const float *rgb = s->indirect[side];
				float score = rgb[0]+rgb[1]+rgb[2], normal[3];
				if ( !(score > best) ) continue;
				VectorScale(s->normal,side ? -1.f : 1.f,normal);
				float coverage = 0;
				for ( int j = 0; j < k; ++j ) {
					const wiredModelGiTap_t *prev = out->taps+j;
					float delta[3];
					VectorSubtract(position,prev->anchor,delta);
					float facing = DotProduct(normal,prev->normal);
					float overlap = facing/(1+DotProduct(delta,delta)*prev->anchor[3]);
					coverage = fmaxf(coverage,overlap);
				}
				score *= 1-coverage;
				if ( coverage > .9999f || !(score > best) ) continue;
				best = score;
				VectorCopy(position,tap->anchor);
				tap->anchor[3] = 1.f/fmaxf(16.f,s->area);
				VectorCopy(normal,tap->normal);
				VectorScale(rgb,mix,tap->irradiance);
			}
		}
		if ( !best ) break;
	}
}

// Apply the exchanged light once to each submitted model, including
// frames between GI ticks. Baked probes and their directional terms stay intact.
static void wired_model_lighting( renderSubmissionState_t *state, const wiredLightCache_t *cache, float mix )
{
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		unsigned index = mesh->owner-1;
		if ( index >= state->entityCount || !(DotProduct(mesh->indirect,mesh->indirect) > 0) ) continue;
		renderEntityCommand_t *cmd = state->entities+index;
		if ( cmd->modelBounceApplied || cmd->entity.reType != RT_MODEL ||
			cmd->entity.hModel != mesh->pose.handle ) continue;
		if ( !state->lightCacheModelPixelGI || state->lightCacheModelPixelGI->integer ) {
			wired_model_gi_packet(mesh,&cmd->entity,mix,&cmd->modelGi);
			for ( size_t at = 0; at < sizeof(cmd->modelGi); at += sizeof(uint64_t) ) {
				uint64_t word;
				memcpy(&word,(const byte *)&cmd->modelGi+at,sizeof(word));
				state->sceneDigest = HashU64(state->sceneDigest,word);
			}
			cmd->modelBounceApplied = qtrue;
			continue;
		}
		if ( !cmd->hasLocalIrradiance ) wired_sample_model_lighting(state,index,1,1);
		if ( !cmd->hasLocalIrradiance ) continue;
		ralIrradianceEntitySampleReceipt_t *r = &cmd->localIrradiance;
		for ( int c = 0; c < 3; ++c ) {
			float delta = fminf(1,mix*mesh->indirect[c]);
			if ( !(delta > 0) ) continue;
			if ( cmd->legacyLightGrid ) {
				float base = r->blendedCoefficientsQ16[0][c]/(float)RAL_LIGHT_Q16_ONE;
				float linear = base <= .04045f ? base/12.92f : powf((base+.055f)/1.055f,2.4f);
				linear = fminf(1,linear+delta);
				delta = (linear <= .0031308f ? 12.92f*linear : 1.055f*powf(linear,1/2.4f)-.055f)-base;
			}
			int add = (int)lrintf(delta*RAL_LIGHT_Q16_ONE);
			if ( add <= 0 || r->blendedCoefficientsQ16[0][c] > INT32_MAX-add ||
				r->diffuseIrradianceQ16[c] > INT32_MAX-add ) continue;
			r->blendedCoefficientsQ16[0][c] += add;
			r->diffuseIrradianceQ16[c] += add;
		}
		r->coefficientHash = Ral_IrradianceCoefficientHash(r->blendedCoefficientsQ16);
		state->sceneDigest = HashU64(state->sceneDigest,r->coefficientHash);
		cmd->modelBounceApplied = qtrue;
	}
}

typedef struct {
	wiredModelSample_t *target;
	float weight;
	int side;
} wiredModelTransfer_t;

// Rank finite-area form factors before tracing visibility. Only other
// entities are eligible, but both endpoint meshes still participate in
// occlusion so a folded limb can block the segment.
static void wired_model_scatter( wiredLightCache_t *cache, const wiredLightMesh_t *source,
		const wiredPageWord_t *p )
{
	wiredModelTransfer_t best[WIRED_LIGHT_GATHER_LIMIT];
	int count = 0;
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		if ( mesh == source || !mesh->sampleCount ) continue;
		const float *center = cache->boxes[i].center.v;
		float delta[3], reach = 256.f+sqrtf(center[3]);
		VectorSubtract(center,p->v,delta);
		if ( DotProduct(delta,delta) >= reach*reach ) continue;
		for ( int j = 0; j < mesh->sampleCount; ++j ) {
			wiredModelSample_t *s = mesh->samples+j;
			VectorSubtract(s->position,p->v,delta);
			float r2 = DotProduct(delta,delta);
			float outgoing = DotProduct(delta,p[1].v);
			if ( r2 >= 256.f*256.f || r2 < 1e-6f || outgoing <= 0 ) continue;
			float incoming = -DotProduct(delta,s->normal);
			float area = fminf(s->area,4096.f);
			float weight = outgoing*fabsf(incoming)/r2*(1-r2/(256.f*256.f))*
				area/(3.14159265f*(r2+p[0].v[3]));
			if ( !(weight > 0) || !(DotProduct(s->rho,p[2].v) > 0) ) continue;
			if ( count == cache->gatherLimit && weight <= best[count-1].weight ) continue;
			if ( count < cache->gatherLimit ) ++count;
			int k = count-1;
			while ( k && weight > best[k-1].weight ) {
				best[k] = best[k-1];
				--k;
			}
			best[k] = (wiredModelTransfer_t){s,weight,incoming < 0};
		}
	}
	// Clamp the sum of the outgoing fractions before visibility. Blocking
	// a path must never redirect its energy to another receiver.
	float sum = 0;
	for ( int i = 0; i < count; ++i ) sum += best[i].weight;
	for ( int i = 0; i < count; ++i ) {
		wiredModelSample_t *s = best[i].target;
		int side = best[i].side;
		float normal[3], d[3];
		VectorScale(s->normal,side ? -1.f : 1.f,normal);
		VectorSubtract(p->v,s->position,d);
		if ( wired_page_blocked(cache,s->position,normal,d,sqrtf(DotProduct(d,d)),0) ) continue;
		float irradiance = best[i].weight/fmaxf(1,sum)*3.14159265f/fminf(s->area,4096.f);
		VectorMA(s->incident[side],irradiance,p[2].v,s->incident[side]);
	}
}

static int wired_model_exchange( wiredLightCache_t *cache, int cursor, int depth )
{
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		for ( int j = 0; j < mesh->sampleCount; ++j ) {
			for ( int side = 0; side < 2; ++side ) {
				int offset = mesh->samples[j].patch[side];
				if ( offset >= 0 ) wired_model_scatter(cache,mesh,cache->words+offset);
			}
		}
	}
	return wired_model_publish(cache,cursor,depth);
}
