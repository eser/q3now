# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Wired Engine contributors

if(NOT DEFINED ROOT)
	message(FATAL_ERROR "ROOT is required")
endif()

file(READ "${ROOT}/src/engine/server/sv_init.c" SOURCE)

# Scope each check to its own function. Both paths release the same CM.
function(check_teardown signature)
	string(FIND "${SOURCE}" "${signature}" start)
	if(start EQUAL -1)
		message(FATAL_ERROR "Missing ${signature}")
	endif()
	string(SUBSTRING "${SOURCE}" ${start} -1 body)
	string(FIND "${body}" "\n}" end)
	string(SUBSTRING "${body}" 0 ${end} body)
	set(previous -1)
	foreach(call IN LISTS ARGN)
		string(FIND "${body}" "${call}" pos)
		if(pos LESS_EQUAL previous)
			message(FATAL_ERROR "${signature} missing or out-of-order call to ${call}")
		endif()
		set(previous ${pos})
	endforeach()
endfunction()

check_teardown("void SV_SpawnServer_Tick( void ) {"
	"Nav_UnloadMap()" "SV_ShutdownGameLevel()" "CL_ShutdownLevel()"
	"CM_ClearMap()" "Level_Reset( &svs.memory )")
check_teardown("void SV_Shutdown( const char *finalmsg ) {"
	"CM_BindWorld( NULL )" "Nav_Shutdown()" "SV_ShutdownGameProgs()" "UserVM_Shutdown()"
	"CM_ClearMap()" "wired_cm_set_server_allocator( NULL, NULL )"
	"AppMemory_Destroy( &svs.memory )")

file(READ "${ROOT}/src/engine/qcommon/nav/nav_impl.cpp" SOURCE)
check_teardown("static void Nav_JoinBake( void )\n{"
	"navBake.cancelled.store( true" "Sys_JoinThread( navBake.thread )"
	"Nav_Geom_HeapFree( &navBake.geom )" "navBake.state = NAV_BAKE_IDLE")
check_teardown("static void wired_bake_collision( cmWorld_t *owner )"
	"CM_BindWorld( owner )" "Nav_OMC_BuildWaterEdge(" "CM_BindWorld( previous )")
check_teardown("static qboolean Nav_SpawnBake( void )"
	"navBake.cancelled.store( false" "Sys_CreateThread( Nav_BakeWorker, wired_cm_server_world() )")
message(STATUS "nav map teardown source policy: PASS")
