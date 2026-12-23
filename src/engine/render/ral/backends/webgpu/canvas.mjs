// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// A wasm32 view of wired_glb.h. The private module owns the source, decoded
// geometry and animation tracks. Only the palette changes between frames.
export function readLibrary(bytes, wasm) {
    if (bytes.byteLength>16777216) throw Error("GLB boyutu sınırı aşıldı.");
    const src=wasm._malloc(bytes.byteLength);
    if (!src) throw Error("GLB belleği ayrılamadı.");
    wasm.HEAPU8.set(new Uint8Array(bytes),src);
    const ptr=wasm._wired_glb_load(src,bytes.byteLength);
    wasm._free(src);
    if (!ptr) throw Error("Geçersiz veya desteklenmeyen GLB.");
    const [nm,nv,ni,nj,width,height,table,v,i,texture,bones]=wasm.HEAPU32.subarray(ptr/4,ptr/4+11);
    const meshes=new Map();
    for (let j=0;j<nm;j++) {
        const row=table+j*104;
        const [first,count]=wasm.HEAPU32.subarray(row/4+24,row/4+26);
        meshes.set(wasm.UTF8ToString(row,96),{first,count});
    }
    return {
        meshes,width,height,
        vertices:wasm.HEAPU8.subarray(v,v+nv*32),
        indices:wasm.HEAPU32.subarray(i/4,i/4+ni),
        orm:wasm.HEAPU8.subarray(texture,texture+width*height*4),
        palette:wasm.HEAPF32.subarray(bones/4,bones/4+nj*16),
        sample(seconds) {
            if (!wasm._wired_glb_sample(ptr,seconds)) throw Error("Geçersiz iskelet pozu.");
        },
        dispose() { wasm._wired_glb_free(ptr); }
    };
}

export async function createScene(canvas,report) {
    const adapter=await navigator.gpu?.requestAdapter();
    if (!adapter) throw Error("WebGPU açılamadı. HTTPS veya localhost üzerinden WebGPU destekleyen bir tarayıcı kullanın.");
    const device=await adapter.requestDevice();
    device.lost.then(info=>report(Error("WebGPU bağlantısı kesildi. "+info.message)));
    device.addEventListener("uncapturederror",e=>report(e.error));
    const context=canvas.getContext("webgpu"), format=navigator.gpu.getPreferredCanvasFormat();
    context.configure({device,format,alphaMode:"opaque"});
    const {default:boot}=await import("./glb.mjs");
    const wasm=await boot();
    const [library,source]=await Promise.all(["scene.glb","canvas.wgsl"].map(async file=>{
        const response=await fetch(new URL(file,import.meta.url));
        if (!response.ok) throw Error(file+" yüklenemedi.");
        return file.endsWith(".glb") ? readLibrary(await response.arrayBuffer(),wasm) : response.text();
    }));
    function buffer(usage,size,data) {
        const b=device.createBuffer({usage:usage|GPUBufferUsage.COPY_DST,size});
        if (data) device.queue.writeBuffer(b,0,data);
        return b;
    }
    const vertices=buffer(GPUBufferUsage.VERTEX,library.vertices.byteLength,library.vertices);
    const indices=buffer(GPUBufferUsage.INDEX,library.indices.byteLength,library.indices);
    const view=buffer(GPUBufferUsage.UNIFORM,64), instances=buffer(GPUBufferUsage.STORAGE,512*48);
    const palette=buffer(GPUBufferUsage.STORAGE,library.palette.byteLength);
    const size=[library.width,library.height];
    const orm=device.createTexture({size,format:"rgba8unorm",
        usage:GPUTextureUsage.TEXTURE_BINDING|GPUTextureUsage.COPY_DST});
    device.queue.writeTexture({texture:orm},library.orm,{bytesPerRow:4*library.width},size);
    const sun=device.createTexture({size:[2048,2048],format:"depth32float",
        usage:GPUTextureUsage.RENDER_ATTACHMENT|GPUTextureUsage.TEXTURE_BINDING}).createView();
    const bindings=[
        {binding:0,visibility:GPUShaderStage.VERTEX|GPUShaderStage.FRAGMENT,buffer:{}},
        {binding:1,visibility:GPUShaderStage.VERTEX,buffer:{type:"read-only-storage"}},
        {binding:2,visibility:GPUShaderStage.VERTEX,buffer:{type:"read-only-storage"}},
        {binding:3,visibility:GPUShaderStage.FRAGMENT,texture:{}},
        {binding:4,visibility:GPUShaderStage.FRAGMENT,sampler:{}},
        {binding:5,visibility:GPUShaderStage.FRAGMENT,texture:{sampleType:"depth"}}
    ];
    const resources=[
        {binding:0,resource:{buffer:view}}, {binding:1,resource:{buffer:instances}},
        {binding:2,resource:{buffer:palette}}, {binding:3,resource:orm.createView()},
        {binding:4,resource:device.createSampler()}, {binding:5,resource:sun}
    ];
    const layout=device.createBindGroupLayout({entries:bindings});
    const group=device.createBindGroup({layout,entries:resources});
    const lightLayout=device.createBindGroupLayout({entries:bindings.slice(0,3)});
    const lightGroup=device.createBindGroup({layout:lightLayout,entries:resources.slice(0,3)});
    const module=device.createShaderModule({code:source});
    const diagnostics=await module.getCompilationInfo();
    for (const msg of diagnostics.messages) {
        if (msg.type==="error") throw Error("WGSL "+msg.lineNum+" "+msg.message);
    }
    const pipeline=(vs,fs,buffers=[],shadow=false)=>device.createRenderPipelineAsync({
        layout:device.createPipelineLayout({bindGroupLayouts:[shadow?lightLayout:layout]}),
        vertex:{module,entryPoint:vs,buffers},fragment:{module,entryPoint:fs,targets:shadow?[]:[{format}]},
        depthStencil:{format:shadow?"depth32float":"depth24plus",depthCompare:"less",depthWriteEnabled:true},
        multisample:{count:shadow?1:4}
    });
    const terrain=await pipeline("landscape","terrain");
    const geometry=[{arrayStride:32,attributes:[
        {shaderLocation:0,offset:0,format:"float32x3"},{shaderLocation:1,offset:12,format:"unorm8x4"},
        {shaderLocation:2,offset:16,format:"float32x2"},{shaderLocation:3,offset:24,format:"uint8x4"},
        {shaderLocation:4,offset:28,format:"unorm8x4"}
    ]}];
    const object=await pipeline("objectVertex","objectColor",geometry);
    const caster=await pipeline("objectVertex","shadowDepth",geometry,true);
    const attachment=format=>device.createTexture({format,size:[canvas.width,canvas.height],
        sampleCount:4,usage:GPUTextureUsage.RENDER_ATTACHMENT});
    let color,depth;
    const camera=new Float32Array(16);
    function resize() {
        color?.destroy();
        depth?.destroy();
        color=attachment(format);
        depth=attachment("depth24plus");
        camera[12]=1280*canvas.height/(720*canvas.width);
    }
    resize();
    const params=new Float32Array(512*12), draws=[];
    let budget;
    return {
        resize,
        begin(v) {
            draws.length=0;
            budget=0;
            library.sample(v[0]);
            device.queue.writeBuffer(palette,0,library.palette);
            camera.set(v);
            device.queue.writeBuffer(view,0,camera);
        },
        mesh(name,v) {
            const m=library.meshes.get(name);
            if (!m || draws.length>=512 || (budget+=m.count)>3000000) throw Error("Model çizilemedi. "+name);
            if (v.length<12) params.fill(0,12*draws.length+9,12*draws.length+12);
            params.set(v,12*draws.length);
            draws.push(m);
        },
        render() {
            device.queue.writeBuffer(instances,0,params,0,12*draws.length);
            const encoder=device.createCommandEncoder();
            function models(pass,pipeline,offset) {
                pass.setPipeline(pipeline);
                pass.setVertexBuffer(0,vertices);
                pass.setIndexBuffer(indices,"uint32");
                draws.forEach((m,i)=>{
                    if (!offset || !params[12*i+10]) pass.drawIndexed(m.count,1,m.first,0,i+offset);
                });
                pass.end();
            }
            const light=encoder.beginRenderPass({colorAttachments:[],
                depthStencilAttachment:{view:sun,depthClearValue:1,depthLoadOp:"clear",depthStoreOp:"store"}
            });
            light.setBindGroup(0,lightGroup);
            models(light,caster,512);
            const pass=encoder.beginRenderPass({
                colorAttachments:[{view:color.createView(),resolveTarget:context.getCurrentTexture().createView(),
                    loadOp:"clear",storeOp:"discard"}],
                depthStencilAttachment:{view:depth.createView(),depthClearValue:1,depthLoadOp:"clear",depthStoreOp:"discard"}
            });
            pass.setBindGroup(0,group);
            pass.setPipeline(terrain);
            pass.draw(3+180*64*12);
            models(pass,object,0);
            device.queue.submit([encoder.finish()]);
        }
    };
}
