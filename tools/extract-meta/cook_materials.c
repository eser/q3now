// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Offline adapter for the same VFS, image loaders and material compiler as
// projectCookMaterials. No graphics context, game VM or server is needed.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "q_shared.h"
#include "qcommon.h"
#include "maps/map_format_registry.h"
#include "render_material_project_cook.h"

void Tool_Init( int argc, char **argv );
void Tool_Shutdown( void );
void CL_LoadJPG( const char *, unsigned char **, int *, int * );

refimport_t ri;
static renderMaterialScriptCatalog_t catalog;

static void *Allocate( size_t bytes ) { return Z_Malloc( bytes ); }

static void QDECL LogMessage( log_severity_t severity, const char *fmt, ... ) {
	va_list args;
	(void)severity;
	va_start( args, fmt );
	vfprintf( stderr, fmt, args );
	va_end( args );
}

static char lastProbe[MAX_QPATH];

static qboolean Resolve( const char *name, char *path, size_t capacity,
		uint64_t *source, uint64_t *size, unsigned *generation ) {
	fsResolvedResource_t file;
	if ( !path || !FS_ResolveResource( name, &file )
			|| strlen( file.canonicalPath ) >= capacity ) {
		Q_strncpyz( lastProbe, name, sizeof( lastProbe ) );
		return qfalse;
	}
	Q_strncpyz( path, file.canonicalPath, capacity );
	if ( source ) *source = file.sourceId;
	if ( size ) *size = file.size;
	if ( generation ) *generation = file.fsGeneration;
	return qtrue;
}

static qboolean CookMap( const char *root, const char *path ) {
	mapFile_t *map = NULL;
	renderMaterialProjectCookReceipt_t receipt;
	renderMaterialProjectCookDiagnostic_t diagnostic = { 0 };
	fprintf( stderr, "cook-materials: %s\n", path );
	lastProbe[0] = 0;
	if ( !Map_Load( path, &map, MAP_LOAD_FLAG_RENDER_ONLY ) || !map ) return qfalse;
	const uint32_t generation = (uint32_t)map->checksum;
	qboolean ok = RenderMaterialProjectCook_Execute( &catalog, map, &ri, root,
		generation ? generation : 1u, &receipt, &diagnostic )
		&& RenderMaterialProjectCook_ReceiptValid( &receipt );
	if ( !ok ) {
		if ( lastProbe[0] ) fprintf( stderr, "Last failed image probe: %s\n", lastProbe );
		const char *shader = diagnostic.shaderIndex < (uint32_t)map->numShaders
			? map->shaders[diagnostic.shaderIndex].shader : "<none>";
		fprintf( stderr, "cook-materials: rejected %s shader=%s reason=%u dependency=%u source=%u cook=%u\n",
			path, shader, (unsigned)diagnostic.reason, diagnostic.dependencyIndex,
			(unsigned)diagnostic.source.reason, (unsigned)diagnostic.cook.reason );
	}
	Map_Free( map );
	return ok;
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		fprintf( stderr, "usage: cook-materials <output directory> maps/<name>.bsp ...\n" );
		return 2;
	}
	Tool_Init( argc, argv );
	ri.Malloc = Allocate;
	ri.Free = Z_Free;
	ri.Log = LogMessage;
	ri.Terminate = Com_Terminate;
	ri.FS_ReadFile = FS_ReadFile;
	ri.FS_FreeFile = FS_FreeFile;
	ri.FS_ListFiles = FS_ListFiles;
	ri.FS_FreeFileList = FS_FreeFileList;
	ri.FS_ResolveResource = Resolve;
	ri.CL_LoadJPG = CL_LoadJPG;
	qboolean ok = RenderMaterialScript_Load( &catalog, &ri );
	if ( !ok ) fprintf( stderr, "cook-materials: failed to load shader scripts\n" );
	for ( int i = 2; ok && i < argc; ++i ) ok = CookMap( argv[1], argv[i] );
	Tool_Shutdown();
	return ok ? 0 : 1;
}
