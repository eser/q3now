// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "render_q1_miptex.h"
#include "maps/map_format_registry.h"

#include <stdio.h>
#include <string.h>
#include <strings.h>

/* Canonical Quake palette - 768 bytes verbatim from id1/pak0.pak gfx/palette.lmp. Indices 224-255 are the fullbright range (lava and
 * fire glow); index 255 is also the transparent pixel of `{` cut-out textures. */
const byte render_q1_palette[768] = {
#include "render_q1_palette.inc"
};

#define Q1_LUMP_COUNT 15u
#define Q1_LUMP_TEXTURES 2u
#define Q1_MIPTEX_NAME 16u

static uint32_t ReadU32( const byte *p ) {
	return (uint32_t)p[0] | ( (uint32_t)p[1] << 8 ) | ( (uint32_t)p[2] << 16 ) | ( (uint32_t)p[3] << 24 );
}

qboolean RenderQ1Miptex_IsReference( const char *name ) {
	return name && strchr( name, RENDER_Q1_MIPTEX_REFERENCE_SEPARATOR ) ? qtrue : qfalse;
}

/* BSP29 ("version 29") and BSP2 ("BSP2" / "2PSB") share the 15-lump directory; the texture lump is lump 2 in both. */
static qboolean TextureLump( const byte *bsp, size_t length, const byte **outLump, uint32_t *outLength ) {
	uint32_t offset, size;
	if ( !bsp || length < 4u + Q1_LUMP_COUNT * 8u ) return qfalse;
	if ( ReadU32( bsp ) != 29u && memcmp( bsp, "BSP2", 4 ) && memcmp( bsp, "2PSB", 4 ) ) return qfalse;
	offset = ReadU32( bsp + 4u + Q1_LUMP_TEXTURES * 8u );
	size = ReadU32( bsp + 4u + Q1_LUMP_TEXTURES * 8u + 4u );
	if ( offset > length || size > length - offset || size < 4u ) return qfalse;
	*outLump = bsp + offset; *outLength = size;
	return qtrue;
}

/* Quake 1 miptex extents are multiples of 16 in practice, not powers of two (e1m5's carch03 is 256x192). */
static qboolean ValidExtent( uint32_t v ) {
	return v >= 1u && v <= 4096u;
}

static qboolean FindInLump( const byte *lump, uint32_t lumpLength, const char *member,
		const byte **outPixels, uint32_t *outWidth, uint32_t *outHeight ) {
	uint32_t count;
	if ( !lump || lumpLength < 4u || !member || !member[0] || !outPixels || !outWidth || !outHeight )
		return qfalse;
	count = ReadU32( lump );
	if ( count > 4096u || 4u + (uint64_t)count * 4u > lumpLength ) return qfalse;
	for ( uint32_t i = 0u; i < count; ++i ) {
		const uint32_t offset = ReadU32( lump + 4u + i * 4u );
		char name[Q1_MIPTEX_NAME + 1u];
		uint32_t width, height, pixels;
		if ( offset == UINT32_MAX || (uint64_t)offset + Q1_MIPTEX_NAME + 24u > lumpLength ) continue;   /* -1: missing texture */
		memcpy( name, lump + offset, Q1_MIPTEX_NAME ); name[Q1_MIPTEX_NAME] = '\0';
		if ( strcasecmp( name, member ) ) continue;
		width = ReadU32( lump + offset + Q1_MIPTEX_NAME );
		height = ReadU32( lump + offset + Q1_MIPTEX_NAME + 4u );
		pixels = ReadU32( lump + offset + Q1_MIPTEX_NAME + 8u );
		if ( !ValidExtent( width ) || !ValidExtent( height ) || !pixels
				|| (uint64_t)offset + pixels + (uint64_t)width * height > lumpLength ) return qfalse;
		*outPixels = lump + offset + pixels; *outWidth = width; *outHeight = height;
		return qtrue;
	}
	return qfalse;
}

qboolean RenderQ1Miptex_Find( const byte *bsp, size_t bspLength, const char *member,
		const byte **outPixels, uint32_t *outWidth, uint32_t *outHeight ) {
	const byte *lump;
	uint32_t lumpLength;
	return TextureLump( bsp, bspLength, &lump, &lumpLength )
		&& FindInLump( lump, lumpLength, member, outPixels, outWidth, outHeight );
}

qboolean wired_q1_pixels( const mapFile_t *map, const char *member,
		const byte **pixels, uint32_t *width, uint32_t *height ) {
	return map && map->embeddedTexturesLength > 0
		&& FindInLump( map->embeddedTextures, (uint32_t)map->embeddedTexturesLength,
			member, pixels, width, height );
}

qboolean RenderQ1Miptex_HasPixels( const mapFile_t *map, const char *member ) {
	const byte *pixels;
	uint32_t width, height;
	return wired_q1_pixels( map, member, &pixels, &width, &height );
}

void RenderQ1Miptex_ExpandRgba8( const char *member, const byte *indexed, uint32_t pixelCount, byte *outRgba ) {
	const qboolean cutout = member && member[0] == '{' ? qtrue : qfalse;
	for ( uint32_t i = 0u; i < pixelCount; ++i ) {
		const byte index = indexed[i];
		byte *out = outRgba + i * 4u;
		if ( cutout && index == 255u ) { out[0] = out[1] = out[2] = out[3] = 0u; continue; }
		out[0] = render_q1_palette[index * 3u]; out[1] = render_q1_palette[index * 3u + 1u];
		out[2] = render_q1_palette[index * 3u + 2u]; out[3] = 255u;
	}
}

qboolean RenderQ1Miptex_DecodeImage( const refimport_t *imports, const char *name, byte **outPixels,
		uint32_t *outWidth, uint32_t *outHeight, char outResolved[MAX_QPATH] ) {
	char container[MAX_QPATH];
	const char *member;
	void *file = NULL;
	const byte *indexed;
	uint32_t width, height;
	int length;
	byte *rgba;
	if ( !imports || !imports->FS_ReadFile || !imports->FS_FreeFile || !imports->Malloc || !name
			|| !outPixels || !outWidth || !outHeight || strlen( name ) >= MAX_QPATH ) return qfalse;
	member = strchr( name, RENDER_Q1_MIPTEX_REFERENCE_SEPARATOR );
	if ( !member || member == name || !member[1] || (size_t)( member - name ) >= sizeof( container ) ) return qfalse;
	memcpy( container, name, (size_t)( member - name ) ); container[member - name] = '\0';
	member++;
	length = imports->FS_ReadFile( container, &file );
	if ( length <= 0 || !file ) return qfalse;
	if ( !RenderQ1Miptex_Find( (const byte *)file, (size_t)length, member, &indexed, &width, &height ) ) {
		imports->FS_FreeFile( file ); return qfalse;
	}
	rgba = (byte *)imports->Malloc( (size_t)width * height * 4u );
	if ( !rgba ) { imports->FS_FreeFile( file ); return qfalse; }
	RenderQ1Miptex_ExpandRgba8( member, indexed, width * height, rgba );
	imports->FS_FreeFile( file );
	*outPixels = rgba; *outWidth = width; *outHeight = height;
	if ( outResolved ) (void)snprintf( outResolved, MAX_QPATH, "%s", name );
	return qtrue;
}

qboolean RenderQ1Miptex_MaterialImage( const mapFile_t *map, const char *materialName, char outImage[MAX_QPATH] ) {
	const byte *lump;
	uint32_t count;
	if ( !map || !map->embeddedTextures || map->embeddedTexturesLength < 4 || !materialName || !materialName[0]
			|| !outImage || strlen( materialName ) > Q1_MIPTEX_NAME
			|| strlen( map->name ) + 1u + strlen( materialName ) >= MAX_QPATH ) return qfalse;
	lump = map->embeddedTextures;
	count = ReadU32( lump );
	if ( count > 4096u || 4u + (uint64_t)count * 4u > (uint64_t)map->embeddedTexturesLength ) return qfalse;
	for ( uint32_t i = 0u; i < count; ++i ) {
		const uint32_t offset = ReadU32( lump + 4u + i * 4u );
		char name[Q1_MIPTEX_NAME + 1u];
		if ( offset == UINT32_MAX || (uint64_t)offset + Q1_MIPTEX_NAME > (uint64_t)map->embeddedTexturesLength ) continue;
		memcpy( name, lump + offset, Q1_MIPTEX_NAME ); name[Q1_MIPTEX_NAME] = '\0';
		if ( strcasecmp( name, materialName ) ) continue;
		const size_t mapLength = strlen( map->name );
		memcpy( outImage, map->name, mapLength );
		outImage[mapLength] = RENDER_Q1_MIPTEX_REFERENCE_SEPARATOR;
		memcpy( outImage + mapLength + 1u, name, strlen( name ) + 1u );
		return qtrue;
	}
	return qfalse;
}
