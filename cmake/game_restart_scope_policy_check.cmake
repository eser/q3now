# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Wired Engine contributors
if(NOT DEFINED ROOT)
	message(FATAL_ERROR "ROOT is required")
endif()

file(READ "${ROOT}/src/engine/qcommon/common.c" COMMON)
file(READ "${ROOT}/src/engine/qcommon/wired/core/vfs/files.c" VFS)
file(READ "${ROOT}/src/engine/server/sv_init.c" SERVER_INIT)
file(READ "${ROOT}/src/engine/client/wired/ui/cl_wired_clay.c" WIRED_CLAY)
file(GLOB CLIENT_SOURCES "${ROOT}/src/engine/client/*.c")
set(CLIENT "")
foreach(SOURCE IN LISTS CLIENT_SOURCES)
	file(READ "${SOURCE}" BODY)
	string(APPEND CLIENT "${BODY}")
endforeach()

foreach(NEEDLE IN ITEMS
	"FS_SetPureChecksumFeed( sv.checksumFeed )")
	string(FIND "${SERVER_INIT}" "${NEEDLE}" POS)
	if(POS EQUAL -1)
		message(FATAL_ERROR "map transition VFS generation invariant lost: ${NEEDLE}")
	endif()
endforeach()
string(FIND "${SERVER_INIT}" "FS_Restart( sv.checksumFeed )" MAP_FS_RESTART)
if(NOT MAP_FS_RESTART EQUAL -1)
	message(FATAL_ERROR "map transition must not retire App/connection VFS scopes")
endif()
string(FIND "${WIRED_CLAY}" "if ( re.DrawMenuBackdrop )" OPTIONAL_BACKDROP_GUARD)
if(OPTIONAL_BACKDROP_GUARD EQUAL -1)
	message(FATAL_ERROR
		"map-transition loading UI must not call an optional renderer export through NULL")
endif()
file(READ "${ROOT}/src/engine/client/wired/ui/cl_wired_ui.c" UI)

file(READ "${ROOT}/src/engine/client/wired/ui/cl_wired_feeders.c" FEEDERS)
file(READ "${ROOT}/src/engine/client/wired/cl_app_manager.inc" MANAGER)
set(SOURCES "${UI}${FEEDERS}${VFS}${COMMON}${CLIENT}")
foreach(NEEDLE IN ITEMS "Com_GameRestart(" "fs_gamedirvar" "FS_GetModList" "$modlist" "description.txt" "WiredScript_RunMod"
	"FEEDER_MODS" "\"game_restart\"" "\"app_game\"")
	string(FIND "${SOURCES}" "${NEEDLE}" POS)
	if(NOT POS EQUAL -1)
		message(FATAL_ERROR "Legacy directory switching returned: ${NEEDLE}")
	endif()
endforeach()

foreach(NEEDLE IN ITEMS "wired_definitions( wired_picker_add )" "wired_definitions( wired_list_definition )"
	"app_open %s")
	string(FIND "${MANAGER}" "${NEEDLE}" POS)
	if(POS EQUAL -1)
		message(FATAL_ERROR "Shell must use the application manager: ${NEEDLE}")
	endif()
endforeach()

message(STATUS "Application selection and connection scope policy passed")
