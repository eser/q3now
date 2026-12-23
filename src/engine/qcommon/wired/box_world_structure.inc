// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Included by box_world.c. Only evaluate a structure when its support set changes.
enum { WIRED_MEMBER_CAP=32 };
typedef struct {
    Body *member[WIRED_MEMBER_CAP];
    unsigned below[WIRED_MEMBER_CAP],links[WIRED_MEMBER_CAP],ground;
    int count;
} Stack;

static V transform(const Body *a,V local){
    return add(add(mul(a->axis[0],local.x),mul(a->axis[1],local.y)),mul(a->axis[2],local.z));
}
static void dissolve(wired_box_world *w,Body *root){
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || a->parent!=root) continue;
        a->parent=NULL;
        a->spin=root->spin;
        a->v=add(root->v,cross(root->spin,sub(a->p,root->p)));
        a->quiet=0;
    }
    root->group=0;
}
static void detach(wired_box_world *w,Body *a){
    if(a->parent) dissolve(w,a->parent);
    if(a->fixed){
        a->fixed=0;
        a->dirty=1;
        a->timer=0;
        a->awake=1;
    }
}
int wired_box_state(const wired_box_world *w,int handle){
    if(handle<1 || handle>w->count) return -1;
    const Body *a=w->bodies+handle-1;
    if(!a->group) return -1;
    if(a->crushed) return WIRED_BOX_CRUSHED;
    if(a->parent) return WIRED_BOX_COMPOUND;
    if(a->timer>0) return WIRED_BOX_STRESSED;
    return a->fixed ? WIRED_BOX_FIXED : WIRED_BOX_FREE;
}

static void graph(Stack *s,wired_box_world *w,int group){
    *s=(Stack){0};
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->fixed || a->group!=group) continue;
        int j=s->count++;
        while(j && s->member[j-1]->p.y>a->p.y){
            s->member[j]=s->member[j-1];
            j--;
        }
        s->member[j]=a;
    }
    // Process bottom up. A loose course cannot support the next one.
    for(int i=0;i<s->count;i++){
        Body *a=s->member[i];
        if(a->p.y-a->bounds.y<=w->floorY+.05f) s->ground|=1u<<i;
        for(int j=0;j<i;j++){
            Body *b=s->member[j];
            if(!b->fixed) continue;
            V d=sub(add(a->bounds,b->bounds),(V){fabsf(a->p.x-b->p.x),
                a->p.y-b->p.y,fabsf(a->p.z-b->p.z)});
            if(d.x<-.05f || d.y<-.05f || d.z<-.05f) continue;
            s->links[i]|=1u<<j;
            s->links[j]|=1u<<i;
            if(d.x>.05f && d.z>.05f && fabsf(d.y)<.05f) s->below[i]|=1u<<j;
        }
        if(!s->below[i] && !(s->ground&(1u<<i))){
            a->fixed=0;
            a->timer=0;
            a->awake=1;
        }
    }
}
static void loads(Stack *s,int initial){
    for(int i=0;i<s->count;i++) s->member[i]->load=s->member[i]->config.weight;
    for(int i=s->count-1;i>=0;i--){
        Body *a=s->member[i];
        if(!a->fixed) continue;
        unsigned mask=s->below[i];
        int n=0;
        for(unsigned bits=mask;bits;bits&=bits-1) n++;
        for(int j=0;j<i;j++) if(mask&(1u<<j)) s->member[j]->load+=a->load/n;
        if(initial) a->intact=a->load;
        if(a->load<=a->config.capacity || a->load<=a->intact*a->config.overload) a->timer=0;
        else if(a->timer<=0) a->timer=a->config.delay;
    }
}
int wired_box_seal(wired_box_world *w,int group,wired_box_structure config){
    if(group<=0 || config.weight<=0 || config.delay<=0 || config.overload<1 ||
       config.breakSpeed<=0 || config.maxAge<=0 || config.maxAngle<=0) return 0;
    int count=0;
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(a->group==group && (a->awake || a->config.weight || ++count>WIRED_MEMBER_CAP)) return 0;
    }
    if(!count) return 0;
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(a->group!=group) continue;
        a->config=config;
        a->fixed=1;
        a->bounds=(V){radius(a,(V){1,0,0}),radius(a,(V){0,1,0}),radius(a,(V){0,0,1})};
    }
    Stack s;
    graph(&s,w,group);
    loads(&s,1);
    return 1;
}

// Signed distance to the closest edge of the convex hull of the feet.
// Coordinates are relative to the centre of mass for numerical stability.
static float turn(V a,V b,V c){ return (b.x-a.x)*(c.z-a.z)-(b.z-a.z)*(c.x-a.x); }
static float footing(Stack *s,unsigned island,V center){
    V points[4*WIRED_MEMBER_CAP],hull[8*WIRED_MEMBER_CAP];
    int n=0;
    for(int i=0;i<s->count;i++) if(island&s->ground&(1u<<i)){
        Body *a=s->member[i];
        for(int k=0;k<4;k++){
            V p=sub(a->p,center);
            p.x+=(k&1 ? 1 : -1)*a->bounds.x;
            p.z+=(k&2 ? 1 : -1)*a->bounds.z;
            int j=n++;
            while(j && (points[j-1].x>p.x || (points[j-1].x==p.x && points[j-1].z>p.z))){
                points[j]=points[j-1];
                j--;
            }
            points[j]=p;
        }
    }
    if(!n) return -1;
    int m=0;
    for(int pass=0;pass<2;pass++){
        int start=m;
        for(int i=0;i<n;i++){
            V p=points[pass ? n-1-i : i];
            while(m>=start+2 && turn(hull[m-2],hull[m-1],p)<=0) m--;
            hull[m++]=p;
        }
        m--;
    }
    float inside=1e30f;
    for(int i=0;i<m;i++){
        V a=hull[i],b=hull[(i+1)%m];
        inside=fminf(inside,turn(a,b,(V){0})/hypotf(b.x-a.x,b.z-a.z));
    }
    return inside;
}
static void topple(wired_box_world *w,Stack *s,unsigned island,V gap){
    int count=0;
    V center={0};
    for(int i=0;i<s->count;i++) if(island&(1u<<i)){
        center=add(center,s->member[i]->p);
        count++;
    }
    center=mul(center,1.f/count);
    wired_box_structure config=s->member[0]->config;
    float inside=footing(s,island,center);
    if(inside>=config.margin) return;
    Body *root=NULL;
    for(int i=0;i<WIRED_BOX_CAP/2;i++) if(!w->clusters[i].group){ root=w->clusters+i; break; }
    if(!root) return;
    *root=(Body){.p=center,.group=s->member[0]->group,.invMass=1.f/count,
        .axis={{1,0,0},{0,1,0},{0,0,1}},.awake=1,.config=config};
    V spin=cross((V){0,1,0},sub(gap,center));
    if(dot(spin,spin)>.0001f && (island&s->ground)){
        // Start about the foot, not a stationary centre. Inside the safety
        // margin the centre must still rise a little before gravity takes over.
        float h=fmaxf(1,center.y-w->floorY);
        float rise=hypotf(h,fmaxf(0,inside))-h;
        float speed=config.nudge+sqrtf(2*w->gravity*rise)/h;
        root->spin=mul(unit(spin),speed);
        root->v=cross(root->spin,(V){0,h,0});
    }
    for(int i=0;i<s->count;i++) if(island&(1u<<i)){
        Body *a=s->member[i];
        a->timer=0;
        a->fixed=0;
        a->awake=1;
        a->parent=root;
        a->local=sub(a->p,center);
        memcpy(a->localAxis,a->axis,sizeof a->axis);
        // Parallel-axis contribution about the three initial world axes.
        for(int j=0;j<3;j++){
            V r=cross(a->local,root->axis[j]);
            float u=radius(a,root->axis[(j+1)%3]),v=radius(a,root->axis[(j+2)%3]);
            root->invI[j]+=dot(r,r)+(u*u+v*v)/3;
        }
    }
    for(int j=0;j<3;j++) root->invI[j]=1/root->invI[j];
}
static void rebuild(wired_box_world *w,Body *gap){
    Stack s;
    graph(&s,w,gap->group);
    unsigned remaining=0;
    for(int i=0;i<s.count;i++) if(s.member[i]->fixed) remaining|=1u<<i;
    while(remaining){
        unsigned island=remaining&-remaining,prev;
        do {
            prev=island;
            for(int i=0;i<s.count;i++) if(island&(1u<<i)) island|=s.links[i]&remaining;
        } while(prev!=island);
        remaining&=~island;
        topple(w,&s,island,gap->p);
    }
    loads(&s,0);
}
static void supports(wired_box_world *w,float dt){
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group) continue;
        if(a->fixed && a->impact>a->config.breakSpeed) detach(w,a);
        a->impact=0;
    }
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || !a->dirty) continue;
        a->dirty=0;
        rebuild(w,a);
    }
    for(int i=0;i<w->count;i++){
        Body *a=w->bodies+i;
        if(!a->group || !a->fixed || !a->timer) continue;
        a->timer-=dt;
        if(a->timer>1e-6f) continue;
        // Every failure redistributes weight before the next due support is checked.
        a->timer=0;
        a->fixed=0;
        a->crushed=1;
        rebuild(w,a);
    }
}
