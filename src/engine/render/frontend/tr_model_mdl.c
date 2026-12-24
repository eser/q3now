// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
Vulkan adapter for the shared Q1 MDL reader. Keep the legacy MD3 mesh path
and translate one pose at a time without retaining expanded animation streams.

MDL format reference: FTEQW engine/client/modelgen.h (ALIAS_VERSION 6).
===========================================================================
*/

#include <math.h>

#include "../../qcommon/q_shared.h"
#include "../../qcommon/qfiles.h"
#include "tr_public.h"
#include "tr_model_mdl.h"
#include "r_q1_texture.h"
#include "r_log.h"                /* rilog-channel-mechanism Turn B — renderer.assets */

R_LOG_DECLARE_CHANNEL( rch_assets, "renderer.assets" );

/* -------------------------------------------------------------------------
   XyzNormal encoding — matches MD3 spherical convention.
   -------------------------------------------------------------------------*/
static void MDL_EncodeNormal( const float n[3], short *out )
{
    float lng, lat;
    int   ilat, ilng;

    if ( n[0] == 0.0f && n[1] == 0.0f ) {
        ilng = 0;
        ilat = ( n[2] > 0.0f ) ? 0 : 128;
    } else {
        /* atan2f/acosf: float variants avoid double-promotion */
        lng = atan2f( n[1], n[0] ) * ( 255.0f / ( 2.0f * 3.14159265358979323846f ) );
        lat = acosf( n[2] ) * ( 255.0f / ( 2.0f * 3.14159265358979323846f ) );
        ilat = (int)lat  & 0xFF;
        ilng = ( (int)lng + 256 ) & 0xFF;
    }
    *out = (short)( ( ilng << 8 ) | ilat );
}

/* -------------------------------------------------------------------------
   MDL_BuildMD3Buffer
   -------------------------------------------------------------------------*/
qboolean MDL_BuildMD3Buffer( const void *buffer, int filesize,
                              const char *modName,
                              void **outBuf, int *outSize )
{
    *outBuf = NULL;
    *outSize = 0;
    if ( filesize <= 0 ) return qfalse;
    wired_mdl_t *m = ri.Malloc( sizeof(*m) );
    if ( !m ) return qfalse;
    if ( !wired_mdl_parse( m, buffer, filesize, modName ) ) {
        ri.Free( m );
        return qfalse;
    }
    int i, f;
    int numValidSkins = m->skins, totalFrames = m->frames;
    int expandedCount = m->vertices, numtris = m->triangles;
    {
        int   headerSz  = (int)sizeof( md3Header_t );
        int   framesSz  = (int)sizeof( md3Frame_t ) * totalFrames;
        int   surfHdrSz = (int)sizeof( md3Surface_t );
        int   shadersSz = (int)sizeof( md3Shader_t )    * numValidSkins;
        int   trisSz    = (int)sizeof( md3Triangle_t )  * numtris;
        int   stSz      = (int)sizeof( md3St_t )        * expandedCount;
        int   xyzSz     = (int)sizeof( md3XyzNormal_t ) * expandedCount * totalFrames;
        int   surfSz    = surfHdrSz + shadersSz + trisSz + stSz + xyzSz;
        int   totalSz   = headerSz + framesSz + surfSz;
        int   surfOfs   = headerSz + framesSz;

        byte           *blob;
        md3Header_t    *hdr;
        md3Frame_t     *mframe;
        md3Surface_t   *msurf;
        md3Shader_t    *mshader;
        md3Triangle_t  *mtri;
        md3St_t        *mst;
        md3XyzNormal_t *mxyz;

        blob = (byte *)ri.Malloc( totalSz );
        if ( !blob ) {
            ri.Free( m );
            R_LOG( rch_assets, SEV_WARN, "%s: out of memory for %s\n", __func__, modName );
            return qfalse;
        }
        memset( blob, 0, totalSz );

        /* -- Header -- */
        hdr = (md3Header_t *)blob;
        if ( m->packingScale == 2 ) hdr->flags = LittleLong( WIRED_MDL_HALF_SCALE );
        hdr->ident       = LittleLong( MD3_IDENT );
        hdr->version     = LittleLong( MD3_VERSION );
        Q_strncpyz( hdr->name, modName, sizeof( hdr->name ) );
        hdr->numFrames   = LittleLong( totalFrames );
        hdr->numTags     = LittleLong( 0 );
        hdr->numSurfaces = LittleLong( 1 );
        hdr->numSkins    = LittleLong( 0 );
        hdr->ofsFrames   = LittleLong( headerSz );
        hdr->ofsTags     = LittleLong( headerSz + framesSz );
        hdr->ofsSurfaces = LittleLong( surfOfs );
        hdr->ofsEnd      = LittleLong( totalSz );

        /* -- Frames -- */
        mframe = (md3Frame_t *)( blob + headerSz );
        for ( f = 0; f < totalFrames; f++, mframe++ ) {
            float lo[3] = {1024,1024,1024}, hi[3] = {-1024,-1024,-1024};
            for ( i = 0; i < expandedCount; i++ ) {
                for ( int a = 0; a < 3; a++ ) {
                    float x = wired_mdl_position( m, f, i, a );
                    if ( x < lo[a] ) lo[a] = x;
                    if ( x > hi[a] ) hi[a] = x;
                }
            }
            float cx, cy, cz, dx, dy, dz, r;
            mframe->bounds[0][0] = LittleFloat( lo[0] );
            mframe->bounds[0][1] = LittleFloat( lo[1] );
            mframe->bounds[0][2] = LittleFloat( lo[2] );
            mframe->bounds[1][0] = LittleFloat( hi[0] );
            mframe->bounds[1][1] = LittleFloat( hi[1] );
            mframe->bounds[1][2] = LittleFloat( hi[2] );
            cx = 0.5f * ( lo[0] + hi[0] );
            cy = 0.5f * ( lo[1] + hi[1] );
            cz = 0.5f * ( lo[2] + hi[2] );
            mframe->localOrigin[0] = LittleFloat( cx );
            mframe->localOrigin[1] = LittleFloat( cy );
            mframe->localOrigin[2] = LittleFloat( cz );
            dx = hi[0] - cx;
            dy = hi[1] - cy;
            dz = hi[2] - cz;
            r  = (float)sqrt( (double)( dx*dx + dy*dy + dz*dz ) );
            mframe->radius = LittleFloat( r );
            /* Carry the Q1 frame name so cgame can derive animation ranges by
               prefix-grouping (mirrors the IQM named-animation query). */
            Q_strncpyz( mframe->name, m->name[f], sizeof( mframe->name ) );
        }

        /* -- Surface header -- */
        msurf = (md3Surface_t *)( blob + surfOfs );
        /* ident: MD3 file format uses the same "IDP3" tag as the main header */
        msurf->ident        = LittleLong( MD3_IDENT );
        Q_strncpyz( msurf->name, "mdl_surface", sizeof( msurf->name ) );
        msurf->numFrames    = LittleLong( totalFrames );
        msurf->numShaders   = LittleLong( numValidSkins );
        msurf->numVerts     = LittleLong( expandedCount );
        msurf->numTriangles = LittleLong( numtris );
        msurf->ofsShaders    = LittleLong( surfHdrSz );
        msurf->ofsTriangles  = LittleLong( surfHdrSz + shadersSz );
        msurf->ofsSt         = LittleLong( surfHdrSz + shadersSz + trisSz );
        msurf->ofsXyzNormals = LittleLong( surfHdrSz + shadersSz + trisSz + stSz );
        msurf->ofsEnd        = LittleLong( surfSz );

        /* -- Shaders -- */
        mshader = (md3Shader_t *)( blob + surfOfs + surfHdrSz );
        for ( i = 0; i < numValidSkins; i++, mshader++ ) {
            R_Q1_ExpandAndUploadSkin( m->skinName[i], m->skin[i], m->width, m->height,
                                      Q1_IMGF_MIPMAP | Q1_IMGF_PICMIP );
            Q_strncpyz( mshader->name, m->skinName[i], sizeof( mshader->name ) );
            mshader->shaderIndex = LittleLong( 0 );
        }

        /* -- Triangles -- */
        mtri = (md3Triangle_t *)( blob + surfOfs + surfHdrSz + shadersSz );
        for ( i = 0; i < numtris; i++, mtri++ ) {
            mtri->indexes[0] = LittleLong( (unsigned)m->indices[3*i+0] );
            mtri->indexes[1] = LittleLong( (unsigned)m->indices[3*i+1] );
            mtri->indexes[2] = LittleLong( (unsigned)m->indices[3*i+2] );
        }

        /* -- ST coords -- */
        mst = (md3St_t *)( blob + surfOfs + surfHdrSz + shadersSz + trisSz );
        for ( i = 0; i < expandedCount; i++, mst++ ) {
            mst->st[0] = LittleFloat( m->uv[i][0] );
            mst->st[1] = LittleFloat( m->uv[i][1] );
        }

        /* -- XyzNormals: frame-major order [frame0_v0, frame0_v1, ..., frame1_v0, ...] -- */
        mxyz = (md3XyzNormal_t *)( blob + surfOfs + surfHdrSz + shadersSz + trisSz + stSz );
        for ( f = 0; f < totalFrames; f++ ) {
            for ( i = 0; i < expandedCount; i++, mxyz++ ) {
                float x = wired_mdl_position( m, f, i, 0 );
                float y = wired_mdl_position( m, f, i, 1 );
                float z = wired_mdl_position( m, f, i, 2 );
                mxyz->xyz[0] = LittleShort( (short)( x / (m->packingScale * (float)MD3_XYZ_SCALE) ) );
                mxyz->xyz[1] = LittleShort( (short)( y / (m->packingScale * (float)MD3_XYZ_SCALE) ) );
                mxyz->xyz[2] = LittleShort( (short)( z / (m->packingScale * (float)MD3_XYZ_SCALE) ) );
                MDL_EncodeNormal( bytedirs[m->pose[f][m->source[i]].lightnormalindex], &mxyz->normal );
                mxyz->normal = LittleShort( mxyz->normal );
            }
        }

        *outBuf  = blob;
        *outSize = totalSz;
    }

    ri.Free( m );
    return qtrue;
}

#define MDL_ANIM_IMPL 1
#include "tr_model_mdl_anim.h"
