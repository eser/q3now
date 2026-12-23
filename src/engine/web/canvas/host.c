// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// A single packaged app, with no console, script upload or network library.
#include <emscripten.h>
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>
#include "../../client/wired/cl_canvas_fx.inc"
#include "../../client/wired/cl_canvas_physics.inc"

static lua_State *vm;
static int boxes, instances, views;

EM_JS(void, wired_emit, (int kind, const char *name, const float *values), {
    Module['submit'](kind, name ? UTF8ToString(name) : null, HEAPF32, values >>> 2);
});

static int wired_draw(lua_State *L) {
    const char *label = lua_type(L,4)==LUA_TSTRING ? lua_tostring(L,4) : NULL;
    if (++boxes>4096 || (label && lua_rawlen(L,4)>256)) return luaL_error(L,"draw budget");
    float args[5] = {luaL_checknumber(L,1),luaL_checknumber(L,2),luaL_checknumber(L,3),
                     label ? 0 : luaL_checknumber(L,4),luaL_checknumber(L,5)};
    wired_emit(0,label,args);
    return 0;
}

static int wired_3d(lua_State *L) {
    int mesh = lua_toboolean(L,lua_upvalueindex(1));
    if (mesh ? (!views || ++instances>512) : ++views>1) return luaL_error(L,"scene budget");
    float args[12]={0};
    int n=lua_gettop(L);
    int count=mesh ? (n<10 ? 9 : n>13 ? 12 : n-1) : (n>8 ? 12 : 8);
    for (int i=0;i<count;i++) {
        args[i]=luaL_checknumber(L,1+mesh+i);
        if (!(args[i]>=-8192 && args[i]<=8192)) return luaL_error(L,"scene coordinate");
    }
    wired_emit(1+mesh,mesh ? luaL_checkstring(L,1) : NULL,args);
    return 0;
}

static void wired_limit(lua_State *L, lua_Debug *debug) {
    (void)debug;
    luaL_error(L,"frame instruction limit exceeded");
}

static const char *wired_call(const char *key,const char *args) {
    lua_settop(vm,0);
    lua_getglobal(vm,"commands");
    lua_getfield(vm,-1,key);
    lua_pushstring(vm,args);
    lua_sethook(vm,wired_limit,LUA_MASKCOUNT,100000);
    int result=lua_pcall(vm,1,1,0);
    const char *value=lua_tostring(vm,-1);
    if (result) {
        fprintf(stderr,"%s\n",value);
        return "!error";
    }
    return value ? value : "";
}

EMSCRIPTEN_KEEPALIVE int wired_boot(const char *save) {
    vm=luaL_newstate();
    if (!vm) return 0;
    const luaL_Reg libs[]={{"_G",luaopen_base},{"math",luaopen_math},
        {"string",luaopen_string},{"table",luaopen_table},{NULL,NULL}};
    for (const luaL_Reg *lib=libs;lib->name;lib++) {
        luaL_requiref(vm,lib->name,lib->func,1);
        lua_pop(vm,1);
    }
    const char *restricted[]={"load","dofile","loadfile","collectgarbage",NULL};
    for (int i=0;restricted[i];i++) { lua_pushnil(vm); lua_setglobal(vm,restricted[i]); }
    lua_pushboolean(vm,1);
    lua_setglobal(vm,"browser");
    lua_newtable(vm);
    lua_setglobal(vm,"commands");
    lua_register(vm,"draw",wired_draw);
    wired_canvas_bind_physics(vm);
    if (!wired_canvas_bind_fx(vm)) return 0;
    for (int i=0;i<2;i++) {
        lua_pushboolean(vm,i);
        lua_pushcclosure(vm,wired_3d,1);
        lua_setglobal(vm,i?"mesh":"world");
    }
    lua_sethook(vm,wired_limit,LUA_MASKCOUNT,100000);
    if (luaL_loadfilex(vm,"/main.lua","t") || lua_pcall(vm,0,0,0)) {
        fprintf(stderr,"%s\n",lua_tostring(vm,-1));
        return 0;
    }
    return wired_call("load",save)[0]!='!';
}

EMSCRIPTEN_KEEPALIVE const char *wired_tick(const char *args) {
    boxes=instances=views=0;
    return wired_call("frame",args);
}
