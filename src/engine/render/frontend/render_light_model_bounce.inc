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

static int wired_model_returns( wiredLightCache_t *cache, int cursor )
{
	int start = cursor;
	for ( int i = 0; i < cache->boxCount; ++i ) {
		const wiredLightMesh_t *mesh = cache->meshes+i;
		for ( int j = 0; j < mesh->sampleCount; ++j ) {
			const wiredModelSample_t *s = mesh->samples+j;
			if ( !(s->rho[0]+s->rho[1]+s->rho[2] > 0) ) continue;
			float incident[2][3] = {{0}};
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
			for ( int side = 0; side < 2; ++side ) {
				float flux[3];
				float area = fminf(s->area,4096.f);
				for ( int c = 0; c < 3; ++c )
					flux[c] = incident[side][c]*s->rho[c]*area/3.14159265f;
				if ( !(flux[0]+flux[1]+flux[2] > 0) ) continue;
				wiredPageWord_t *p = cache->words+cursor;
				VectorScale(s->normal,side ? -1.f : 1.f,p[1].v);
				VectorMA(s->position,.125f,p[1].v,p[0].v);
				VectorCopy(flux,p[2].v);
				p[0].v[3] = 1024+area;
				// Visibility to the receiver must still test the rest of this mesh.
				p[1].v[3] = p[2].v[3] = 0;
				cursor += 3;
			}
		}
	}
	cache->modelPatches = (cursor-start)/3;
	return cursor;
}
