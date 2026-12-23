// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "box_world.h"
#include <math.h>
#include <string.h>

enum { WIRED_BOX_CAP=1024, WIRED_CONTACT_CAP=4096 };
typedef wired_box_vec V;
typedef struct Body Body;
struct Body {
    V p,v,spin,axis[3],bounds;
    float h[3],invI[3];
    int group,awake,quiet;
    float invMass;
    Body *parent;
    V local,localAxis[3];
    V reference,up;
    float distance2,cosTilt,lowerLimit;
    wired_box_structure config;
    float intact,load,timer,age,impact;
    int fixed,dirty,crushed;
};
typedef struct {
    Body *a,*b;
    V ra,rb,n,friction;
    float bias,mass,normal;
} Contact;
struct wired_box_world {
    Body bodies[WIRED_BOX_CAP];
    Body clusters[WIRED_BOX_CAP/2];
    Contact contacts[WIRED_CONTACT_CAP];
    struct { int id; V position; float age; } crossings[WIRED_BOX_CAP];
    int count,used,read,events;
    float floorY,gravity,remaining;
};

static V add(V a,V b){ return (V){a.x+b.x,a.y+b.y,a.z+b.z}; }
static V sub(V a,V b){ return (V){a.x-b.x,a.y-b.y,a.z-b.z}; }
static V mul(V a,float k){ return (V){a.x*k,a.y*k,a.z*k}; }
static float dot(V a,V b){ return a.x*b.x+a.y*b.y+a.z*b.z; }
static V cross(V a,V b){ return (V){a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x}; }
static V unit(V a){ return mul(a,1/sqrtf(dot(a,a))); }
static V limit(V v,float max){
    return dot(v,v)>max*max ? mul(unit(v),max) : v;
}
static V inertia(const Body *a,V v){
    V r={0};
    for(int i=0;i<3;i++) r=add(r,mul(a->axis[i],dot(v,a->axis[i])*a->invI[i]));
    return r;
}
static void push(Body *a,V r,V j){
    if(a->fixed) return;
    a->v=add(a->v,mul(j,a->invMass));
    a->spin=add(a->spin,inertia(a,cross(r,j)));
}
static void wake(wired_box_world *w,int group){
    for(int i=0;i<w->count;i++) if(w->bodies[i].group==group && !w->bodies[i].fixed && !w->bodies[i].crushed){
        w->bodies[i].awake=1;
        w->bodies[i].quiet=0;
    }
}
size_t wired_box_bytes(void){ return sizeof(wired_box_world); }
void wired_box_reset(wired_box_world *w,float floorY,float gravity){
    memset(w->clusters,0,sizeof w->clusters);
    w->count=w->used=w->read=w->events=0;
    w->remaining=0;
    w->floorY=floorY;
    w->gravity=gravity;
}
int wired_box_add(wired_box_world *w,int group,V center,V half,float yaw){
    int i=0;
    while(i<w->count && w->bodies[i].group) i++;
    if(i==WIRED_BOX_CAP || group<=0 || !(half.x>0 && half.y>0 && half.z>0)) return 0;
    if(i==w->count) w->count++;
    float c=cosf(yaw),s=sinf(yaw);
    Body *a=w->bodies+i;
    *a=(Body){.group=group,.invMass=1,.p=center,.h={half.x,half.y,half.z},
        .axis={{c,0,s},{0,1,0},{-s,0,c}}};
    for(int k=0;k<3;k++){
        float x=a->h[(k+1)%3],y=a->h[(k+2)%3];
        a->invI[k]=3/(x*x+y*y);
    }
    return i+1;
}
void wired_box_remove(wired_box_world *w,int group){
    for(int i=0;i<w->count;i++) if(w->bodies[i].group==group) w->bodies[i].group=0;
    for(int i=0;i<WIRED_BOX_CAP/2;i++) if(w->clusters[i].group==group) w->clusters[i].group=0;
    while(w->count && !w->bodies[w->count-1].group) w->count--;
}
static void detach(wired_box_world *w,Body *a);
void wired_box_impulse(wired_box_world *w,int handle,V point,V impulse){
    if(handle<1 || handle>w->count) return;
    Body *a=w->bodies+handle-1;
    if(!a->group || a->crushed) return;
    detach(w,a);
    wake(w,a->group);
    push(a,sub(point,a->p),impulse);
}
int wired_box_pose(const wired_box_world *w,int handle,V *center,V *angles){
    if(handle<1 || handle>w->count) return 0;
    const Body *a=w->bodies+handle-1;
    if(!a->group) return 0;
    *center=a->p;
    // Canvas applies pitch, then yaw (positive X towards Z), then roll.
    V x=a->axis[0],y=a->axis[1],z=a->axis[2];
    float c=sqrtf(x.x*x.x+x.y*x.y);
    *angles=(V){c<.00001f ? 0 : atan2f(y.z,z.z),atan2f(x.z,c),
                c<.00001f ? atan2f(-y.x,y.y) : atan2f(x.y,x.x)};
    return 1;
}

static float effective(const Body *a,V r,V n){
    if(a->fixed) return 0;
    V torque=cross(r,n);
    return a->invMass+dot(torque,inertia(a,torque));
}
static void contact(wired_box_world *w,Body *a,Body *b,V p,V n,float depth){
    if(w->used>=WIRED_CONTACT_CAP || depth<-.025f) return;
    if(a->parent) a=a->parent;
    if(b && b->parent) b=b->parent;
    if(a==b || (a->fixed && (!b || b->fixed))) return;
    if(!a->fixed && !a->awake) wake(w,a->group);
    if(b && !b->fixed && !b->awake) wake(w,b->group);
    Contact *c=w->contacts+w->used++;
    *c=(Contact){.a=a,.b=b,.ra=sub(p,a->p),.n=n,.bias=fminf(65,20*fmaxf(0,depth-.07f))};
    if(b) c->rb=sub(p,b->p);
    V dv=add(a->v,cross(a->spin,c->ra));
    if(b) dv=sub(dv,add(b->v,cross(b->spin,c->rb)));
    float speed=-dot(dv,n);
    a->impact=fmaxf(a->impact,speed);
    if(b) b->impact=fmaxf(b->impact,speed);
    c->mass=1/(effective(a,c->ra,n)+(b ? effective(b,c->rb,n) : 0));
}
static V relative(Contact *c){
    V v=add(c->a->v,cross(c->a->spin,c->ra));
    return c->b ? sub(v,add(c->b->v,cross(c->b->spin,c->rb))) : v;
}
static void apply(Contact *c,V j){
    push(c->a,c->ra,j);
    if(c->b) push(c->b,c->rb,mul(j,-1));
}
static void solve(Contact *c){
    float old=c->normal;
    c->normal=fmaxf(0,old+(c->bias-dot(relative(c),c->n))*c->mass);
    apply(c,mul(c->n,c->normal-old));
    V v=relative(c),t=sub(v,mul(c->n,dot(v,c->n)));
    if(dot(t,t)<.000001f) return;
    V dir=unit(t);
    float k=effective(c->a,c->ra,dir)+(c->b ? effective(c->b,c->rb,dir) : 0);
    V f=limit(sub(c->friction,mul(t,1/k)),.64f*c->normal);
    apply(c,sub(f,c->friction));
    c->friction=f;
}
static float radius(const Body *a,V n){
    float r=0;
    for(int i=0;i<3;i++) r+=a->h[i]*fabsf(dot(n,a->axis[i]));
    return r;
}
static V extent(const Body *a,int i){ return mul(a->axis[i],a->h[i]); }
static V support(const Body *a,V n,int skip){
    V p=a->p;
    for(int i=0;i<3;i++) if(i!=skip)
        p=add(p,mul(extent(a,i),dot(n,a->axis[i])>0 ? 1 : -1));
    return p;
}
// Clip the incident face to the four side planes of the reference face.
// Crossed beams can have a contact patch without sharing a single vertex.
static void face(wired_box_world *w,Body *a,Body *b,V n,int ref){
    int k=0;
    for(int i=1;i<3;i++) if(fabsf(dot(n,b->axis[i]))>fabsf(dot(n,b->axis[k]))) k=i;
    V center=add(b->p,mul(extent(b,k),dot(n,b->axis[k])>0 ? 1 : -1));
    V u=extent(b,(k+1)%3),v=extent(b,(k+2)%3);
    V poly[2][12]={{add(add(center,u),v),add(sub(center,u),v),
                    sub(sub(center,u),v),sub(add(center,u),v)}};
    int count=4;
    for(int i=0;i<4 && count;i++){
        int j=(ref+1+i/2)%3;
        V axis=mul(a->axis[j],i%2 ? -1 : 1);
        V *in=poly[i%2],*out=poly[1-i%2];
        int next=0;
        V prev=in[count-1];
        float d=a->h[j]-dot(sub(prev,a->p),axis);
        for(int l=0;l<count;l++){
            V p=in[l];
            float e=a->h[j]-dot(sub(p,a->p),axis);
            if((d<0)!=(e<0)) out[next++]=add(prev,mul(sub(p,prev),d/(d-e)));
            if(e>=0) out[next++]=p;
            prev=p;
            d=e;
        }
        count=next;
    }
    for(int i=0;i<count;i++){
        V p=poly[0][i];
        contact(w,a,b,p,n,a->h[ref]+dot(sub(p,a->p),n));
    }
}
static void collide(wired_box_world *w,Body *a,Body *b){
    V d=sub(a->p,b->p),r=add(a->bounds,b->bounds);
    if(fabsf(d.x)>r.x+.025f || fabsf(d.y)>r.y+.025f || fabsf(d.z)>r.z+.025f) return;
    V n={0};
    float best=1e30f;
    int axis=0;
    for(int i=0;i<15;i++){
        V t=i<3 ? a->axis[i] : i<6 ? b->axis[i-3] : cross(a->axis[i/3-2],b->axis[i%3]);
        if(dot(t,t)<.00001f) continue;
        if(i>=6) t=unit(t);
        float dist=dot(d,t),depth=radius(a,t)+radius(b,t)-fabsf(dist);
        if(depth<-.025f) return;
        if(depth+(i>=6 ? .05f : 0)<best){
            best=depth;
            n=dist<0 ? mul(t,-1) : t;
            axis=i;
        }
    }
    if(axis<3) face(w,a,b,n,axis);
    else if(axis<6) face(w,b,a,mul(n,-1),axis-3);
    else {
        // Closest points of the two supporting edges.
        int i=axis/3-2,j=axis%3;
        V p=support(a,mul(n,-1),i),q=support(b,n,j),u=a->axis[i],v=b->axis[j];
        float c=dot(u,v),x=dot(sub(q,p),u),y=dot(sub(q,p),v);
        float s=fminf(a->h[i],fmaxf(-a->h[i],(x-c*y)/(1-c*c)));
        float t=fminf(b->h[j],fmaxf(-b->h[j],s*c-y));
        contact(w,a,b,mul(add(add(p,mul(u,s)),add(q,mul(v,t))),.5f),n,best);
    }
}
#include "box_world_structure.inc"

static void integrate(Body *a,float dt){
    a->v=limit(mul(a->v,.998f),960);
    a->spin=limit(mul(a->spin,.994f),24);
    a->p=add(a->p,mul(a->v,dt));
    V rot=mul(a->spin,dt);
    for(int j=0;j<2;j++) a->axis[j]=add(a->axis[j],cross(rot,a->axis[j]));
    a->axis[0]=unit(a->axis[0]);
    a->axis[2]=unit(cross(a->axis[0],a->axis[1]));
    a->axis[1]=cross(a->axis[2],a->axis[0]);
}

static void tick(wired_box_world *w,float dt){
    supports(w,dt);
    for(int i=0;i<WIRED_BOX_CAP/2;i++){
        Body *root=w->clusters+i;
        if(!root->group) continue;
        root->impact=0;
        root->v.y-=dt*w->gravity;
    }
    w->used=0;
    int active=0;
    for(int i=0;i<w->count;i++) active+=w->bodies[i].group && w->bodies[i].awake;
    if(!active) return;
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || a->crushed) continue;
        a->bounds=(V){radius(a,(V){1,0,0}),radius(a,(V){0,1,0}),radius(a,(V){0,0,1})};
        if(!a->awake) continue;
        if(!a->parent) a->v.y-=dt*w->gravity;
        if(a->p.y-a->bounds.y>w->floorY+.025f) continue;
        for(int k=0;k<8;k++){
            V p=a->p;
            for(int j=0;j<3;j++) p=add(p,mul(extent(a,j),k&(1<<j) ? 1 : -1));
            contact(w,a,NULL,p,(V){0,1,0},w->floorY-p.y);
        }
    }
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group) continue;
        for(int j=i+1;j<w->count;j++){
            Body *b=w->bodies+j;
            if(a->crushed || b->crushed || (a->parent && a->parent==b->parent)) continue;
            if(b->group && (a->awake || b->awake)) collide(w,a,b);
        }
    }
    for(int k=0;k<9;k++) for(int i=0;i<w->used;i++) solve(&w->contacts[i]);
    for(int i=0;i<WIRED_BOX_CAP/2;i++){
        Body *root=w->clusters+i;
        if(root->group) integrate(root,dt);
    }
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || !a->awake) continue;
        if(a->parent){
            Body *root=a->parent;
            a->p=add(root->p,transform(root,a->local));
            for(int j=0;j<3;j++) a->axis[j]=transform(root,a->localAxis[j]);
            continue;
        }
        integrate(a,dt);
        if(dot(a->v,a->v)<2.25f && dot(a->spin,a->spin)<.0036f) a->quiet++;
        else a->quiet=0;
    }
    for(int i=0;i<WIRED_BOX_CAP/2;i++){
        Body *root=w->clusters+i;
        if(!root->group) continue;
        root->age+=dt;
        wired_box_structure c=root->config;
        float trace=root->axis[0].x+root->axis[1].y+root->axis[2].z;
        if(root->age>=c.maxAge || trace<=1+2*cosf(c.maxAngle) ||
           (root->age>=c.minAge && root->impact>=c.breakSpeed)) dissolve(w,root);
    }
    // A resting support must stay live until the group above it has settled.
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || !a->awake || a->quiet<60) continue;
        int j=0;
        for(;j<w->count;j++)
            if(w->bodies[j].group==a->group && w->bodies[j].awake && w->bodies[j].quiet<60) break;
        if(j<w->count) continue;
        for(j=0;j<w->count;j++){
            Body *b=w->bodies+j;
            if(b->group!=a->group || !b->awake) continue;
            b->awake=0;
            b->v=b->spin=(V){0};
        }
    }
}
void wired_box_watch(wired_box_world *w,int handle,float distance,float tiltRadians,float floorY){
    if(handle<1 || handle>w->count || distance<=0) return;
    Body *a=w->bodies+handle-1;
    a->reference=a->p;
    a->up=a->axis[1];
    a->distance2=distance*distance;
    a->cosTilt=cosf(tiltRadians);
    a->lowerLimit=floorY;
}
int wired_box_crossing(wired_box_world *w,V *position,float *age){
    if(w->read==w->events) return 0;
    int i=w->read++;
    *position=w->crossings[i].position;
    *age=w->crossings[i].age;
    return w->crossings[i].id;
}
static void sample_motion(wired_box_world *w){
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || !a->distance2) continue;
        V d=sub(a->p,a->reference);
        if(!a->crushed && a->p.y>=a->lowerLimit && dot(d,d)<=a->distance2 &&
           dot(a->axis[1],a->up)>=a->cosTilt) continue;
        // One event per handle at most, even if the box bounces back.
        int n=w->events++;
        w->crossings[n].id=i+1;
        w->crossings[n].position=a->p;
        w->crossings[n].age=fmaxf(0,w->remaining);
        a->distance2=0;
    }
}
void wired_box_step(wired_box_world *w,float seconds){
    w->read=w->events=0;
    const float dt=1.f/120;
    w->remaining+=fminf(.1f,fmaxf(0,seconds));
    while(w->remaining>=dt-1e-7f){
        tick(w,dt);
        w->remaining-=dt;
        sample_motion(w);
    }
}
