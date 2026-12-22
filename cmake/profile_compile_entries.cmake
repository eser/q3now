# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

# STRING(JSON) reparses its whole input for each lookup. Split CMake's
# formatted array at record boundaries and verify cardinality before
# reading individual objects. Strings cannot contain raw newlines.
FUNCTION(wired_profile_compile_entries path result)
	FILE(READ "${path}" contents)
	STRING(JSON count LENGTH "${contents}")
	STRING(JSON entries GET "${contents}")
	STRING(REGEX REPLACE "^\\[|\\]$" "" entries "${entries}")
	STRING(REPLACE ";" "\\;" entries "${entries}")
	STRING(REGEX REPLACE "},\n[ \t]*\\{" "};{" entries "${entries}")
	LIST(LENGTH entries actual)
	IF(NOT actual EQUAL count OR NOT count)
		MESSAGE(FATAL_ERROR "Invalid compilation database in ${path}")
	ENDIF()
	SET(${result} "${entries}" PARENT_SCOPE)
ENDFUNCTION()
