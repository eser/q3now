// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

struct View {
    time:f32, offset:f32, night:f32, coast:f32,
    wakeX:f32, wakeZ:f32, diameter:f32, speed:f32, lamp:vec4f, crop:f32
}
struct Model { origin:vec3f, size:f32, yaw:f32, roll:f32, cut:f32, flash:f32, bottom:f32, pitch:f32, noShadow:f32, pivot:f32 }
@group(0) @binding(0) var<uniform> v:View;
@group(0) @binding(1) var<storage,read> models:array<Model>;

@group(0) @binding(2) var<storage,read> palette:array<mat4x4f>;
@group(0) @binding(3) var atlas:texture_2d<f32>;
@group(0) @binding(4) var atlasSampler:sampler;

fn hash(p:vec2f)->f32 {
    var q=fract(p.xyx*vec3f(.1031,.103,.0973));
    q+=vec3f(dot(q,q.yzx+vec3f(33.33)));
    return fract((q.x+q.y)*q.z);
}
fn noise(p:vec2f)->f32 {
    let i=floor(p);
    var f=fract(p);
    f=f*f*(vec2f(3)-2.*f);
    return mix(mix(hash(i),hash(i+vec2f(1,0)),f.x),
               mix(hash(i+vec2f(0,1)),hash(i+vec2f(1)),f.x),f.y);
}
fn shore(px:f32)->f32 {
    let x=px+v.offset;
    return v.coast+20*sin(.013*x)+11*sin(.029*x+.5)+6*sin(.055*x);
}
fn project(p:vec3f)->vec4f {
    let d=1280.-.216*p.y-.976*p.z;
    if(v.coast>=0.) {
        return vec4f(810.*p.x*v.crop/640.,(810.*(.976*p.y-.216*p.z)-111.*d)/360.,d-50.,d);
    }
    return vec4f(1100.*p.x*v.crop/640.,1100.*(.976*p.y-.216*p.z)/360.,d-50.,d);
}
fn grade(c:vec3f)->vec3f {
    return mix(c,c*vec3f(.37,.54,.81)+vec3f(.04,.035,.12),v.night);
}
// Project along the light onto the water plane. Height orders casters
// on each ray. Four world units correspond to one Wired CSM gap unit.
@group(0) @binding(5) var sunDepth:texture_depth_2d;
fn lightDir()->vec3f {
    return normalize(mix(vec3f(.48,.82,-.65),vec3f(-.52,.98,-.65),v.night));
}
fn lightClip(p:vec3f)->vec4f {
    let l=lightDir();
    let q=p.xz-p.y*l.xz/l.y;
    return vec4f(q.x/1320.,-(q.y+230.)/1300.,.55-p.y/32768.,1);
}
fn visibility(p:vec3f)->f32 {
    let c=lightClip(p);
    if(any(abs(c.xy)>.99*vec2f(1))) { return 1.; }
    let xy=(c.xy*vec2f(.5,-.5)+vec2f(.5))*vec2f(textureDimensions(sunDepth)) - vec2f(.5);
    let i=vec2i(xy);
    var d00=textureLoad(sunDepth,i,0);
    var d10=textureLoad(sunDepth,i+vec2i(1,0),0);
    var d01=textureLoad(sunDepth,i+vec2i(0,1),0);
    var d11=textureLoad(sunDepth,i+vec2i(1),0);
    var world=1.;
    var z=c.z;
    var bias=1.3/32768.;
    var x=fract(xy.x);
    var y=fract(xy.y);
    return saturate((wired_csm_pcf(&world,&d00,&d10,&d01,&d11,&x,&y,&z,&bias)-.48)/.52);
}
fn lampLight(p:vec3f,n:vec3f)->vec3f {
    let delta=v.lamp.xyz-p;
    let r=max(1.,v.diameter*.46);
    let d=dot(delta,delta);
    let falloff=saturate(1.-d/(r*r));
    let diffuse=saturate(dot(n,delta)*inverseSqrt(max(d,.001)));
    return vec3f(1.,.52,.13)*(v.lamp.w*diffuse*falloff*falloff);
}
struct Surface { @builtin(position) position:vec4f, @location(0) point:vec3f, @location(1) kind:f32 }
@vertex fn landscape(@builtin(vertex_index) index:u32)->Surface {
    if(index<3u) {
        let st=vec2f(f32((index<<1u)&2u),f32(index&2u));
        return Surface(vec4f(st*2.-vec2f(1),.99999,1),vec3f(.5+(st.x-.5)/v.crop,st.y,0.),-1);
    }
    let id=index-3u;
    var cell=id/6u;
    let land=cell>=11520u;
    cell%=11520u;
    let k=id%6u;
    let x=(f32(cell%180u)+select(0.,1.,k==1u||k==2u||k==4u)-90.)*31.-(v.offset%31.);
    let j=f32(cell/180u)+select(0.,1.,k==2u||k==4u||k==5u);
    let z=select(900.-j*80.-max(j-51.,0.)*860.,shore(x)+16.-j*22.,land);
    var h=1.6*sin((x+v.offset)*.038+z*.067+v.time*2.)+.9*sin(z*.13-v.time*2.);
    if(land) {
        h=25.*smoothstep(.65,4.5,j)-5.*(1.-smoothstep(0.,.75,j))
            +smoothstep(40.,57.,j)*noise(vec2f((x+v.offset)*.008,z*.007))*64.;
    }
    let p=vec3f(x*(1.+max(-z-1800.,0.)*.00035),h,z);
    return Surface(project(p),p,select(0.,1.,land));
}
@fragment fn terrain(in:Surface)->@location(0) vec4f {
    let t=v.time;
    let light=lightDir();
    if(in.kind<-.5) {
        let uv=in.point.xy;
        var c=mix(vec3f( .83,.95,.99),vec3f(.51,.72,.91),smoothstep(.54,1.,uv.y));
        // A row of three-lobed clouds above the vanishing point.
        let lane=uv.x*7.+.016*t;
        let cell=floor(lane);
        let seed=hash(vec2f(cell,2.));
        let puff=vec2f((fract(lane)-.5)*.254,uv.y-.645-.06*seed);
        let d0=length(puff*vec2f(.76,1.))-.037;
        let d1=length((puff+vec2f(.046,.012))*vec2f(.7,1.))-.023;
        let d2=length((puff-vec2f(.049,-.014))*vec2f(.74,1.))-.026;
        let clouds=1.-smoothstep(-.001,.001,min(d0,min(d1,d2)));
        let cloud=mix(vec3f(.77,.85,.94),vec3f(1.),smoothstep(-.018,.018,puff.y));
        c=mix(c,cloud,clouds);
        let sun=length((uv-vec2f(.5+.5*light.x/light.y,.858))*vec2f(1.78,1));
        let dusk=mix(vec3f(.18,.24,.48),vec3f(.023,.052,.19),smoothstep(.77,1.,uv.y));
        let grid=uv*vec2f(138,78);
        let star=hash(floor(grid));
        let stars=smoothstep(.972,1.,star)*(1.-smoothstep(.035,.16,length(fract(grid)-vec2f(.5))));
        let veil=smoothstep(.78,1.3,clouds);
        let moon=dusk+vec3f(.066,.098,.15)*veil+vec3f(.11,.21,.32)*exp(-sun*14.)
            +vec3f(stars*(1.-veil)*(.72+.24*sin(t*2.+star*319.)));
        c=mix(c+vec3f(.48,.25,.065)*exp(-sun*11.),moon,v.night);
        let disc=mix(vec3f(1.,.99,.84),vec3f(.79,.93,1.),v.night);
        return vec4f(mix(c,disc,1.-smoothstep(.041,.043,sun+.009*v.night)),1);
    }
    let p=in.point.xz+vec2f(v.offset,0);
    let edge=in.point.z-shore(in.point.x);
    var c:vec3f;
    let lit=visibility(in.point);
    if(in.kind>.5) {
        let grain=noise(p*.34)*.06+noise(p*.046)*.057;
        c=mix(vec3f(.82,.58,.35),vec3f(1.,.913,.687),smoothstep(3.,24.,in.point.y));
        c+=vec3f(grain-.048-.19*smoothstep(19.,80.,in.point.y));
        c+=vec3f(.04*sin(p.y*.3+noise(p*.021)*9.)*(1.-smoothstep(1.,18.,in.point.y)));
    } else {
        let n=noise(p*vec2f(.036,.092)+vec2f(.27*t,t*.7));
        let a=noise(p*vec2f(.013,.04)-vec2f(.34*t,.46*t));
        let b=noise(p*vec2f(.084,.25)+vec2f(.5*t,-t*.67));
        let d=edge+16.*(a-.5)+7.*sin(.015*p.x+t*2.)+5.*n;
        c=mix(vec3f(.27,.81,.74),vec3f(.125,.44,.66),smoothstep(10.,490.,edge+60.*a));
        c+=vec3f(.012,.019,.025)*(n+a-1.);
        c+=vec3f(.12,.23,.24)*smoothstep(1.39,1.67,n+a)*.49;
        var foam=1.-smoothstep(2.,16.,d-6.*b);
        foam+=.74*(1.-smoothstep(0.,3.,abs(d-23.-5.*b)))*smoothstep(.2,.6,n);
        if(v.diameter>0.) {
            let delta=(in.point.xz-vec2f(v.wakeX,v.wakeZ))/v.diameter;
            let r=length(delta*vec2f(1,2.5))-.43;
            c*=.58+.42*smoothstep(.0,.26,r);
            foam+=smoothstep(.28,.72,n)*(1.-smoothstep(.025,.12,abs(r+.06*b)));
            let trail=abs(delta.y)-.155+.18*delta.x;
            foam+=v.speed*(1.-smoothstep(.04,.14,abs(trail+.15*(a-.5))))*
                smoothstep(-2.1,-.3,delta.x)*(1.-smoothstep(-.3,.37,delta.x))*n;
        }
        let wave=normalize(vec3f((n-b)*.55,1.,(a-b)*.68));
        let eye=normalize(vec3f(0.,276.48,1249.28)-in.point);
        let spec=lit*pow(saturate(dot(wave,normalize(eye+light))),115.);
        c+=vec3f(1.,.88,.59)*spec*.21;
        let phase=fract(p.y*.037+sin(p.x*.045+t)*.123+t*.18);
        let swell=smoothstep(.60,.82,a)*(1.-smoothstep(.015,.074,abs(phase-.5)));
        c+=vec3f(.31,.27,.23)*swell;
        c=mix(c,vec3f(.94,1.,.96),saturate(foam));
        c=mix(c,vec3f(.51,.72,.83),smoothstep(900.,4700.,-p.y));
    }
    c*=mix(vec3f(.57,.66,.79),vec3f(1.),lit);
    return vec4f(grade(c)+.36*lampLight(in.point,vec3f(0,1,0)),1);
}
struct ObjectOut {
    @builtin(position) position:vec4f, @location(0) point:vec3f,
    @location(1) color:vec3f, @location(2) info:vec4f, @location(3) uv:vec2f
}
fn rotate(p:vec2f,a:f32)->vec2f {
    return vec2f(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));
}
@vertex fn objectVertex(@location(0) pos:vec3f,@location(1) rgb:vec4f,
                        @location(2) uv:vec2f,@location(3) joints:vec4u,@location(4) weights:vec4f,
                        @builtin(instance_index) id:u32)->ObjectOut {
    let m=models[id%512u];
    var local=pos;
    if (joints.x!=0u) {
        local=vec3f(0);
        for (var k=0u;k<4u;k++) {
            local+=(palette[joints[k]]*vec4f(pos,1)).xyz*weights[k];
        }
    }
    local=vec3f(local.x,rotate(vec2f(local.y-m.pivot,local.z),m.pitch));
    let xz=rotate(local.xz,m.yaw);
    var p=vec3f(rotate(vec2f(xz.x,local.y),m.roll),xz.y)*m.size+m.origin;
    let clip=select(project(p),lightClip(p),id>=512u);
    return ObjectOut(clip,p,rgb.rgb,vec4f(min(m.cut-pos.y,pos.y-m.bottom),m.flash,0.,pos.y),uv);
}
@fragment fn shadowDepth(in:ObjectOut) {
    if(in.info.x<0.) { discard; }
}
@fragment fn objectColor(in:ObjectOut)->@location(0) vec4f {
    let normal=normalize(cross(dpdy(in.point),dpdx(in.point)));
    if(in.info.x<0.) { discard; }
    var orm=textureSampleLevel(atlas,atlasSampler,in.uv,0.).rgb;
    var eye=normalize(vec3f(0.,276.48,1249.28)-in.point);
    var sun=lightDir();
    var n=normal;
    var base=in.color;
    let direct=wired_iqm_brdf(&n,&eye,&sun,&base,&orm)*saturate(dot(n,sun));
    let lit=visibility(in.point+normal*1.25);
    let sky=mix(vec3f(.45,.29,.19),vec3f(.67,.78,.87),normal.y*.5+.5);
    let horizon=smoothstep(-.22,.42,reflect(-eye,normal).y);
    let env=mix(vec3f(.12,.25,.28),vec3f(.91,.88,.76),horizon);
    let fresnel=pow(1.-saturate(dot(normal,eye)),5.);
    let f0=mix(vec3f(.04),in.color,orm.b);
    let reflection=env*mix(f0,vec3f(1.),fresnel)*(1.-.83*orm.g);
    let ambient=orm.r*(in.color*sky*(1.-orm.b)+reflection);
    let radiance=ambient+direct*vec3f(1.12,.96,.69)*lit;
    var c=pow(max(radiance,vec3f(.0001)),vec3f(.4545));
    c*=.74+.26*smoothstep(0.,.2,in.info.w);
    c=mix(c,vec3f(.6,.8,.92),.43*smoothstep(700.,1950.,-in.point.z));
    return vec4f(grade(c)+lampLight(in.point,normal)*sqrt(base)+in.info.y*vec3f(1,.49,.09),1);
}
