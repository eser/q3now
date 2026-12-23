// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "../../qcommon/wired/box_world.h"

static float wired_box_number(lua_State *L,int i) {
    double v=luaL_checknumber(L,i);
    if (!(v>=-32768 && v<=32768)) luaL_error(L,"box coordinate");
    return (float)v;
}
static wired_box_vec wired_box_arg(lua_State *L,int i) {
    return (wired_box_vec){wired_box_number(L,i),wired_box_number(L,i+1),wired_box_number(L,i+2)};
}
static int wired_canvas_physics(lua_State *L) {
    wired_box_world *w=lua_touserdata(L,lua_upvalueindex(1));
    const char *op=luaL_checkstring(L,1);
    if (!strcmp(op,"reset")) {
        wired_box_reset(w,wired_box_number(L,2),wired_box_number(L,3));
    } else if (!strcmp(op,"add")) {
        wired_box_vec h=wired_box_arg(L,6);
        if (h.x<1 || h.y<1 || h.z<1) return luaL_error(L,"box extent");
        int id=wired_box_add(w,(int)wired_box_number(L,2),wired_box_arg(L,3),h,wired_box_number(L,9));
        if (!id) return luaL_error(L,"invalid group or box limit");
        lua_pushinteger(L,id);
        return 1;
    } else if (!strcmp(op,"structure")) {
        wired_box_structure config={
            wired_box_number(L,3), wired_box_number(L,4), wired_box_number(L,5),
            wired_box_number(L,6), wired_box_number(L,7), wired_box_number(L,8),
            wired_box_number(L,9), wired_box_number(L,10), wired_box_number(L,11),
            wired_box_number(L,12)
        };
        if (!wired_box_seal(w,(int)wired_box_number(L,2),config))
            return luaL_error(L,"invalid box structure");
    } else if (!strcmp(op,"state")) {
        lua_pushinteger(L,wired_box_state(w,(int)wired_box_number(L,2)));
        return 1;
    } else if (!strcmp(op,"remove")) {
        wired_box_remove(w,(int)wired_box_number(L,2));
    } else if (!strcmp(op,"watch")) {
        wired_box_watch(w,(int)wired_box_number(L,2),wired_box_number(L,3),
                        wired_box_number(L,4),wired_box_number(L,5));
    } else if (!strcmp(op,"crossing")) {
        wired_box_vec p;
        float age;
        int id=wired_box_crossing(w,&p,&age);
        if (!id) return 0;
        lua_pushinteger(L,id);
        lua_pushnumber(L,p.x);
        lua_pushnumber(L,p.y);
        lua_pushnumber(L,p.z);
        lua_pushnumber(L,age);
        return 5;
    } else if (!strcmp(op,"step")) {
        wired_box_step(w,wired_box_number(L,2));
    } else if (!strcmp(op,"impulse")) {
        wired_box_impulse(w,(int)wired_box_number(L,2),wired_box_arg(L,3),wired_box_arg(L,6));
    } else if (!strcmp(op,"pose")) {
        wired_box_vec p,r;
        if (!wired_box_pose(w,(int)wired_box_number(L,2),&p,&r)) return 0;
        lua_pushnumber(L,p.x);
        lua_pushnumber(L,p.y);
        lua_pushnumber(L,p.z);
        lua_pushnumber(L,r.y);
        lua_pushnumber(L,r.z);
        lua_pushnumber(L,r.x);
        return 6;
    } else return luaL_error(L,"unknown box operation");
    return 0;
}
static void wired_canvas_bind_physics(lua_State *L) {
    wired_box_reset(lua_newuserdata(L,wired_box_bytes()),0,0);
    lua_pushcclosure(L,wired_canvas_physics,1);
    lua_setglobal(L,"physics");
}
