// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Each Lua VM owns its event queue and finite ring of screen-space particles.
#include "../../render/frontend/render_effect_runtime.h"
#include <math.h>
#include <string.h>

typedef struct {
    float start, life, x, y, vx, vy, size;
    unsigned kind;
} wired_canvas_particle;

typedef struct {
    wiredFxRegistry_t registry;
    wiredFxRuntime_t runtime;
    wired_canvas_particle pool[384];
    unsigned next, serial;
} wired_canvas_effects;

static wiredFxDispatchResult_t wired_canvas_emit(const wiredFxProfile_t *profile,
    const wiredFxAction_t *action,const wiredFxEvent_t *event,uint32_t index,
    uint32_t cycle,float time,void *user) {
    wired_canvas_effects *fx=user;
    unsigned kind=action->payload.particle.particleClass;
    (void)profile; (void)index; (void)cycle;
    for (unsigned i=0;i<action->payload.particle.maxParticles;i++) {
        wired_canvas_particle *p=&fx->pool[fx->next++%384];
        float angle=i*2.39996f+event->seed%31+0.87f*kind;
        float u=((event->seed+17*i)%29)/29.f;
        float size=event->sizeScale;
        float speed=(.25f+u)*size*(kind==3 ? 119 : 27);
        *p=(wired_canvas_particle){time,action->duration*(.68f+.32f*u),
            event->origin[0]+cosf(angle)*size*(4+8*u),event->origin[1]+sinf(angle)*size*(2+6*u),
            cosf(angle)*speed,sinf(angle)*speed-size*(kind==3?52:31),size*(.7f+.5f*u),kind};
    }
    return WIRED_FX_DISPATCH_EXECUTED;
}

// fx(seconds, profile, x, y, scale) submits. fx(seconds) paints active particles.
static int wired_canvas_fx(lua_State *L) {
    wired_canvas_effects *fx=lua_touserdata(L,lua_upvalueindex(1));
    float time=luaL_checknumber(L,1);
    if (!(time>=0 && time<1e7f)) return luaL_error(L,"effect time");
    if (lua_gettop(L)>1) {
        wiredFxEvent_t e={0};
        e.schemaVersion=WIRED_FX_EVENT_SCHEMA_VERSION;
        int id=luaL_checkinteger(L,2);
        if (id<1 || id>4) return luaL_error(L,"effect profile");
        e.profile=id;
        e.eventId=e.seed=++fx->serial;
        e.startTimeSeconds=time;
        e.origin[0]=luaL_checknumber(L,3);
        e.origin[1]=luaL_checknumber(L,4);
        e.sizeScale=luaL_checknumber(L,5);
        if (!(fabsf(e.origin[0])<4096 && fabsf(e.origin[1])<4096 && e.sizeScale>0 && e.sizeScale<=4))
            return luaL_error(L,"effect bounds");
        e.intensity=1;
        e.axis[0]=e.axis[4]=e.axis[8]=1;
        for (int i=0;i<4;i++) e.color[i]=1;
        WiredFx_SubmitEvent(&fx->runtime,&fx->registry,&e);
        return 0;
    }
    const float eye[3]={0};
    WiredFx_Service(&fx->runtime,&fx->registry,time,eye,wired_canvas_emit,fx);
    for (int j=0;j<384;j++) {
        wired_canvas_particle *p=&fx->pool[(fx->next+j)%384];
        float age=time-p->start;
        if (age<0 || age>=p->life) continue;
        float u=age/p->life, radius=p->size*(5+13*u);
        float x=p->x+p->vx*age, y=p->y+p->vy*age;
        unsigned color=0x9c9385;
        float opacity=.54f*(1-u*u);
        if (p->kind==2) {
            color=u<.19f?0xffb22a:u<.54f?0xdf4d12:0x732d1b;
            opacity=.94f*(1-u*u);
            radius*=1.32f;
        } else if (p->kind==3) {
            color=0xffdb69; y+=140*age*age; radius=1.4f*p->size; opacity=1-u;
        } else if (p->kind==4) color=0x39373c;
        else if (p->kind==5) color=0xccffff;
        char token[16];
        snprintf(token,sizeof token,"~%06x%02x",color,(unsigned)(255*opacity));
        lua_getglobal(L,"draw");
        lua_pushnumber(L,x); lua_pushnumber(L,y); lua_pushnumber(L,radius);
        lua_pushstring(L,token); lua_pushinteger(L,0);
        lua_call(L,5,0);
    }
    return 0;
}

static int wired_canvas_bind_fx(lua_State *L) {
    wired_canvas_effects *fx=lua_newuserdata(L,sizeof(*fx));
    memset(fx,0,sizeof(*fx));
    WiredFx_InitRegistry(&fx->registry);
    WiredFx_InitRuntime(&fx->runtime);
    // Dust, blast, muzzle, spray. Each layer is a scheduled particle action.
    static const unsigned layers[4][3]={{1,3,0},{2,3,4},{2,1,0},{5,0,0}};
    static const float duration[]={0,.74f,.29f,.57f,1.1f,.44f};
    for (unsigned i=0;i<4;i++) {
        wiredFxProfile_t p={0};
        p.schemaVersion=WIRED_FX_PROFILE_SCHEMA_VERSION;
        p.maxInstances=64;
        p.duration=1.4f; p.lodFar=8192; p.boundsRadius=128;
        for (unsigned k=0;k<3 && layers[i][k];k++) {
            unsigned kind=layers[i][k];
            wiredFxAction_t *a=&p.actions[p.actionCount++];
            a->type=WIRED_FX_ACTION_PARTICLE;
            a->actionId=k+1; a->parentAction=a->fireAction=WIRED_FX_NO_ACTION;
            a->originType=WIRED_FX_ORIGIN_START; a->rotationType=WIRED_FX_ROTATION_START_AXIS;
            a->delay[0]=a->delay[1]=kind==4?.12f:0;
            a->duration=duration[kind]; a->lodFar=p.lodFar; a->boundsRadius=128;
            a->payload.particle.particleClass=kind;
            a->maxInstances=a->payload.particle.maxParticles=kind==3?16:9;
        }
        p.maxActiveActions=p.actionCount;
        if (!WiredFx_RegisterProfile(&fx->registry,i+1,&p)) { lua_pop(L,1); return 0; }
    }
    lua_pushcclosure(L,wired_canvas_fx,1);
    lua_setglobal(L,"fx");
    return 1;
}
