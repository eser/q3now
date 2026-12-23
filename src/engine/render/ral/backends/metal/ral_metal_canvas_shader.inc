// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

R"MSL(
#include <metal_stdlib>
using namespace metal;
)MSL"
#include "ral_metal_canvas_brdf.inc"
R"MSL(
struct View { float time, offset, night, coast, wakeX, wakeZ, diameter, speed; float4 lamp; };
struct Model { float3 origin; float size, yaw, roll, cut, flash, bottom, pitch, pivot; };
struct Vertex { packed_float3 p; uchar4 color; packed_float2 uv; uchar4 joints, weights; };
struct Varying { float4 position [[position]]; float3 point, color; float height; float2 uv; };

float hash(float2 p) {
    float3 q = fract(float3(p.xyx)*float3(.1031,.103,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise(float2 p) {
    float2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+float2(1,0)),f.x),
               mix(hash(i+float2(0,1)),hash(i+1),f.x),f.y);
}
float shore(float x, View v) {
    x += v.offset;
    return v.coast+20*sin(.013*x)+11*sin(.029*x+.5)+6*sin(.055*x);
}
float4 project(float3 p,View v) {
    float d=1280.-.216*p.y-.976*p.z;
    if(v.coast>=0.) {
        return float4(810.*p.x/640.,(810.*(.976*p.y-.216*p.z)-111.*d)/360.,d-50.,d);
    }
    return float4(1100.*p.x/640.,1100.*(.976*p.y-.216*p.z)/360.,d-50.,d);
}
float3 grade(float3 c, View v) {
    return mix(c,c*float3(.37,.54,.81)+float3(.04,.035,.12),v.night);
}
// Project along the light onto the water plane. Height orders casters
// on each ray. Four world units correspond to one Wired CSM gap unit.
float3 lightDir(View v) {
    return normalize(mix(float3(.48,.82,-.65),float3(-.52,.98,-.65),v.night));
}
float4 lightClip(float3 p, View v) {
    float3 l=lightDir(v);
    float2 q=p.xz-p.y*l.xz/l.y;
    return float4(q.x/1320.,-(q.y+230.)/1300.,.55-p.y/32768.,1);
}
float visibility(float3 p,View v,depth2d<float,access::read> map) {
    float4 c=lightClip(p,v);
    if(any(abs(c.xy)>.99)) return 1.;
    float2 xy=(c.xy*float2(.5,-.5)+.5)*float(map.get_width())-.5;
    uint2 i=uint2(xy);
    float f=wired_csm_pcf(1.,map.read(i),map.read(i+uint2(1,0)),map.read(i+uint2(0,1)),
                          map.read(i+uint2(1)),fract(xy.x),fract(xy.y),c.z,1.3/32768.);
    return saturate((f-.48)/.52);
}
float3 lampLight(float3 p,float3 n, View v) {
    float3 delta=v.lamp.xyz-p;
    float r=max(1.,v.diameter*.46);
    float d=dot(delta,delta);
    float falloff=saturate(1.-d/(r*r));
    float diffuse=saturate(dot(n,delta)*rsqrt(max(d,.001)));
    return float3(1.,.52,.13)*(v.lamp.w*diffuse*falloff*falloff);
}
vertex Varying landscape(uint id [[vertex_id]],constant View &v [[buffer(0)]]) {
    // A sky triangle, then a shared grid for the sea and the raised bank.
    if(id<3) {
        float2 st=float2((id<<1)&2,id&2);
        return {float4(st*2.-1.,.99999,1),float3(st,0),float3(0),-1,float2(0)};
    }
    id-=3;
    const uint nx=180, nz=64;
    uint cell=id/6;
    bool land=cell>=nx*nz;
    cell%=nx*nz;
    uint k=id%6;
    float x=(float(cell%nx)+float(k==1||k==2||k==4)-nx*.5)*31.-fmod(v.offset,31.f);
    float j=float(cell/nx)+float(k==2||k==4||k==5);
    float z=land ? shore(x,v)+16.-j*22. : 900.-j*80.-max(j-51.,0.)*860.;
    float h=land ? 25.*smoothstep(.65,4.5,j)-5.*(1.-smoothstep(0.,.75,j))
                    +smoothstep(40.,57.,j)*noise(float2((x+v.offset)*.008,z*.007))*64.
                 : 1.6*sin((x+v.offset)*.038+z*.067+v.time*2.)+.9*sin(z*.13-v.time*2.);
    float3 p=float3(x*(1.+max(-z-1800.,0.)*.00035),h,z);
    return {project(p,v),p,float3(0),land ? 1.f : 0.f,float2(0)};
}
fragment float4 terrain(Varying in [[stage_in]], constant View &v [[buffer(0)]],
                        depth2d<float,access::read> map [[texture(1)]]) {
    auto t=v.time;
    auto light=lightDir(v);
    if(in.height<-.5) {
        float2 uv=in.point.xy;
        float3 c=mix(float3( .83,.95,.99),float3(.51,.72,.91),smoothstep(.54,1.,uv.y));
        // A row of three-lobed clouds above the vanishing point.
        auto lane=uv.x*7.+.016*t;
        auto cell=floor(lane);
        auto seed=hash(float2(cell,2.));
        auto puff=float2((fract(lane)-.5)*.254,uv.y-.645-.06*seed);
        auto d0=length(puff*float2(.76,1.))-.037;
        auto d1=length((puff+float2(.046,.012))*float2(.7,1.))-.023;
        auto d2=length((puff-float2(.049,-.014))*float2(.74,1.))-.026;
        auto clouds=1.-smoothstep(-.001,.001,min(d0,min(d1,d2)));
        auto cloud=mix(float3(.77,.85,.94),float3(1.),smoothstep(-.018,.018,puff.y));
        c=mix(c,cloud,clouds);
        float sun=length((uv-float2(.5+.5*light.x/light.y,.858))*float2(1.78,1));
        auto dusk=mix(float3(.18,.24,.48),float3(.023,.052,.19),smoothstep(.77,1.,uv.y));
        auto grid=uv*float2(138,78);
        auto star=hash(floor(grid));
        auto stars=smoothstep(.972,1.,star)*(1.-smoothstep(.035,.16,length(fract(grid)-float2(.5))));
        auto veil=smoothstep(.78,1.3,clouds);
        auto moon=dusk+float3(.066,.098,.15)*veil+float3(.11,.21,.32)*exp(-sun*14.)
            +float3(stars*(1.-veil)*(.72+.24*sin(t*2.+star*319.)));
        c=mix(c+float3(.48,.25,.065)*exp(-sun*11.),moon,v.night);
        auto disc=mix(float3(1.,.99,.84),float3(.79,.93,1.),v.night);
        return float4(mix(c,disc,1.-smoothstep(.041,.043,sun+.009*v.night)),1);
    }
    float2 p=in.point.xz+float2(v.offset,0);
    float edge=in.point.z-shore(in.point.x,v);
    float3 c;
    auto lit=visibility(in.point,v,map);
    if(in.height>.5) {
        float grain=noise(p*.34)*.06+noise(p*.046)*.057;
        c=mix(float3(.82,.58,.35),float3(1.,.913,.687),smoothstep(3.,24.,in.point.y));
        c+=grain-.048;
        c-=.19*smoothstep(19.,80.,in.point.y);
        c+=.04*sin(p.y*.3+noise(p*.021)*9.)*(1.-smoothstep(1.,18.,in.point.y));
    } else {
        float n=noise(p*float2(.036,.092)+float2(.27*t,t*.7));
        float a=noise(p*float2(.013,.04)-float2(.34*t,.46*t));
        float b=noise(p*float2(.084,.25)+float2(.5*t,-t*.67));
        float d=edge+16.*(a-.5)+7.*sin(.015*p.x+t*2.)+5.*n;
        c=mix(float3(.27,.81,.74),float3(.125,.44,.66),smoothstep(10.,490.,edge+60.*a));
        c+=float3(.012,.019,.025)*(n+a-1.);
        c+=float3(.12,.23,.24)*smoothstep(1.39,1.67,n+a)*.49;
        float foam=1.-smoothstep(2.,16.,d-6.*b);
        foam+=.74*(1.-smoothstep(0.,3.,abs(d-23.-5.*b)))*smoothstep(.2,.6,n);
        if(v.diameter>0.) {
            float2 delta=(in.point.xz-float2(v.wakeX,v.wakeZ))/v.diameter;
            float r=length(delta*float2(1,2.5))-.43;
            c*=.58+.42*smoothstep(.0,.26,r);
            foam+=smoothstep(.28,.72,n)*(1.-smoothstep(.025,.12,abs(r+.06*b)));
            float trail=abs(delta.y)-.155+.18*delta.x;
            foam+=v.speed*(1.-smoothstep(.04,.14,abs(trail+.15*(a-.5))))*
                smoothstep(-2.1,-.3,delta.x)*(1.-smoothstep(-.3,.37,delta.x))*n;
        }
        auto wave=normalize(float3((n-b)*.55,1.,(a-b)*.68));
        auto eye=normalize(float3(0.,276.48,1249.28)-in.point);
        auto spec=lit*pow(saturate(dot(wave,normalize(eye+light))),115.);
        c+=float3(1.,.88,.59)*spec*.21;
        float phase=fract(p.y*.037+sin(p.x*.045+t)*.123+t*.18);
        float swell=smoothstep(.60,.82,a)*(1.-smoothstep(.015,.074,abs(phase-.5)));
        c+=float3(.31,.27,.23)*swell;
        c=mix(c,float3(.94,1.,.96),saturate(foam));
        c=mix(c,float3(.51,.72,.83),smoothstep(900.,4700.,-p.y));
    }
    c*=mix(float3(.57,.66,.79),float3(1.),lit);
    return float4(grade(c,v)+.36*lampLight(in.point,float3(0,1,0),v),1);
}
vertex Varying objectVertex(uint id [[vertex_id]], device const Vertex *vertices [[buffer(0)]],
                            constant Model &m [[buffer(1)]], constant uint &shadow [[buffer(2)]],
                            device const float4x4 *palette [[buffer(3)]], constant View &v [[buffer(4)]]) {
    Vertex vert=vertices[id];
    float3 p=float3(vert.p);
    float height=p.y;
    if (vert.joints.x!=0) {
        float4 bind=float4(p,1);
        p=float3(0);
        for (uint k=0;k<4;k++)
            p+=(palette[vert.joints[k]]*bind).xyz*(float(vert.weights[k])/255.);
    }
    p.y-=m.pivot;
    p.yz=float2(p.y*cos(m.pitch)-p.z*sin(m.pitch),p.y*sin(m.pitch)+p.z*cos(m.pitch));
    p.xz=float2(p.x*cos(m.yaw)-p.z*sin(m.yaw),p.x*sin(m.yaw)+p.z*cos(m.yaw));
    p.xy=float2(p.x*cos(m.roll)-p.y*sin(m.roll),p.x*sin(m.roll)+p.y*cos(m.roll));
    p=p*m.size+m.origin;
    return {shadow ? lightClip(p,v) : project(p,v), p, float3(vert.color.rgb)/255.,height,float2(vert.uv)};
}
fragment void shadowDepth(Varying in [[stage_in]],constant Model &m [[buffer(1)]]) {
    if(in.height>m.cut || in.height<m.bottom) discard_fragment();
}
fragment float4 objectColor(Varying in [[stage_in]],constant View &v [[buffer(0)]],
                            constant Model &m [[buffer(1)]],depth2d<float,access::read> map [[texture(1)]],
                            texture2d<float> atlas [[texture(0)]]) {
    if(in.height>m.cut || in.height<m.bottom) discard_fragment();
    float3 normal=normalize(cross(dfdy(in.point),dfdx(in.point)));
    constexpr sampler atlasSampler(coord::normalized, address::clamp_to_edge, filter::nearest);
    float3 orm=atlas.sample(atlasSampler,in.uv,level(0.)).rgb;
    float3 eye=normalize(float3(0.,276.48,1249.28)-in.point);
    float3 sun=lightDir(v);
    float3 direct=wired_iqm_brdf(normal,eye,sun,in.color,orm)*saturate(dot(normal,sun));
    auto lit=visibility(in.point+normal*1.25,v,map);
    auto sky=mix(float3(.45,.29,.19),float3(.67,.78,.87),normal.y*.5+.5);
    auto horizon=smoothstep(-.22,.42,reflect(-eye,normal).y);
    auto env=mix(float3(.12,.25,.28),float3(.91,.88,.76),horizon);
    auto fresnel=pow(1.-saturate(dot(normal,eye)),5.);
    auto f0=mix(float3(.04),in.color,orm.b);
    auto reflection=env*mix(f0,float3(1.),fresnel)*(1.-.83*orm.g);
    auto ambient=orm.r*(in.color*sky*(1.-orm.b)+reflection);
    auto radiance=ambient+direct*float3(1.12,.96,.69)*lit;
    float3 c=pow(max(radiance,float3(.0001)),float3(.4545));
    c*=.74+.26*smoothstep(0.,.2,in.height);
    c=mix(c,float3(.6,.8,.92),.43*smoothstep(700.,1950.,-in.point.z));
    return float4(grade(c,v)+lampLight(in.point,normal,v)*sqrt(in.color)+m.flash*float3(1,.49,.09),1);
}
)MSL"
