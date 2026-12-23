// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#pragma once

#include "q_shared.h"
#include "qcommon.h"

// Private scopes and offline tools evaluate data without any engine bindings.
qboolean wired_read_isolated_aliases( fsMountScopeId_t scope, wired_fs_alias_pair_t *pairs, size_t *count );
// A NULL state requests the same isolated reader for the global catalog.
qboolean wired_install_file_aliases( lua_State *L );
