// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include <stdio.h>
#include <string.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include "../src/engine/client/wired/cl_canvas_physics.inc"

int main(void) {
    lua_State *L=luaL_newstate();
    luaL_openlibs(L);
    wired_canvas_bind_physics(L);
    int err = luaL_dofile(L, "tests/box_world.lua");
    if (err) fprintf(stderr, "%s\n", lua_tostring(L, -1));
    lua_close(L);
    return err;
}
