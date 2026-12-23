// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#import <Metal/Metal.h>
#import <CoreText/CoreText.h>
#include <initializer_list>
#include "../../../../client/wired/cl_picture.h"
#include <cmath>
#include <cstring>
#include "../../../frontend/wired_glb.h"

namespace {
using Mesh = wired_glb_mesh;
struct Model { float xyz[4], size, yaw, roll, cut, flash, bottom, pitch, pivot; };
struct Draw { Mesh mesh; Model model; bool noShadow; };
#include "ral_metal_canvas_art.inc"
struct Scene {
    CanvasArt art;
    bool painted;
    id<MTLCommandQueue> queue;
    id<MTLRenderPipelineState> terrain, object, caster;
    id<MTLDepthStencilState> depth;
    id<MTLTexture> image, samples, z, sun;
    id<MTLBuffer> vertices, indices, palette;
    id<MTLTexture> orm;
    wired_glb *library;
    float view[12];
    Draw draws[512];
    unsigned count, budget;
    ~Scene() {
        wired_glb_free(library);
        [caster release]; [sun release]; [orm release]; [palette release];
        [queue release]; [terrain release]; [object release]; [depth release];
        [image release]; [samples release]; [z release]; [vertices release]; [indices release];
    }
};

bool load(Scene &s, id<MTLDevice> device, const uint8_t *p, unsigned n) {
    wired_glb *g=s.library=wired_glb_load(p,n);
    if (!g) return false;
    s.vertices=[device newBufferWithBytes:g->vertices length:g->vertex_count*sizeof(*g->vertices)
        options:MTLResourceStorageModeShared];
    s.indices=[device newBufferWithBytes:g->indices length:g->index_count*sizeof(*g->indices)
        options:MTLResourceStorageModeShared];
    s.palette=[device newBufferWithLength:g->matrix_count*64 options:MTLResourceStorageModeShared];
    auto desc=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
        width:g->width height:g->height mipmapped:NO];
    desc.usage=MTLTextureUsageShaderRead;
    desc.storageMode=MTLStorageModeShared;
    s.orm=[device newTextureWithDescriptor:desc];
    [s.orm replaceRegion:MTLRegionMake2D(0,0,g->width,g->height) mipmapLevel:0
        withBytes:g->orm bytesPerRow:g->width*4];
    return s.vertices && s.indices && s.palette && s.orm;
}

bool setup(Scene &s,id<MTLDevice> device) {
    const char *shader=
#include "ral_metal_canvas_shader.inc"
    ;
    NSError *error=nil;
    id<MTLLibrary> lib=[[device newLibraryWithSource:[NSString stringWithUTF8String:shader]
        options:nil error:&error] autorelease];
    if (!lib) { NSLog(@"Canvas shader %@",error); return false; }
    auto pipeline=[&](NSString *vs,NSString *fs) {
        auto desc=[[[MTLRenderPipelineDescriptor alloc] init] autorelease];
        desc.vertexFunction=[[lib newFunctionWithName:vs] autorelease];
        desc.fragmentFunction=[[lib newFunctionWithName:fs] autorelease];
        if (![fs isEqualToString:@"shadowDepth"]) {
            desc.colorAttachments[0].pixelFormat=MTLPixelFormatRGBA8Unorm;
            desc.rasterSampleCount=4;
        }
        desc.depthAttachmentPixelFormat=MTLPixelFormatDepth32Float;
        auto result=[device newRenderPipelineStateWithDescriptor:desc error:&error];
        if (!result) NSLog(@"Canvas pipeline %@",error);
        return result;
    };
    s.terrain=pipeline(@"landscape",@"terrain");
    s.object=pipeline(@"objectVertex",@"objectColor");
    auto depth=[[[MTLDepthStencilDescriptor alloc] init] autorelease];
    depth.depthCompareFunction=MTLCompareFunctionLess;
    depth.depthWriteEnabled=YES;
    s.depth=[device newDepthStencilStateWithDescriptor:depth];
    auto texture=[&](MTLPixelFormat format,MTLStorageMode storage) {
        auto t=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:WIRED_SCENE_W
            height:WIRED_SCENE_H mipmapped:NO];
        if (storage==MTLStorageModePrivate) {
            t.textureType=MTLTextureType2DMultisample;
            t.sampleCount=4;
        }
        t.storageMode=storage;
        t.usage=MTLTextureUsageRenderTarget;
        return [device newTextureWithDescriptor:t];
    };
    s.image=texture(MTLPixelFormatRGBA8Unorm,MTLStorageModeShared);
    s.samples=texture(MTLPixelFormatRGBA8Unorm,MTLStorageModePrivate);
    s.z=texture(MTLPixelFormatDepth32Float,MTLStorageModePrivate);
    s.caster=pipeline(@"objectVertex",@"shadowDepth");
    auto map=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth32Float
        width:2048 height:2048 mipmapped:NO];
    map.storageMode=MTLStorageModePrivate;
    map.usage=MTLTextureUsageRenderTarget|MTLTextureUsageShaderRead;
    s.sun=[device newTextureWithDescriptor:map];
    s.queue=[device newCommandQueue];
    return s.queue && s.depth && s.image && s.samples && s.z && s.terrain && s.object && s.caster && s.sun;
}
}

void *wired_scene_create(const void *bytes, unsigned length) {
    @autoreleasepool {
        auto device=[MTLCreateSystemDefaultDevice() autorelease];
        if (!device || !device.hasUnifiedMemory) return nullptr;
        Scene *s=new Scene{};
        if (load(*s,device,(const uint8_t *)bytes,length) && setup(*s,device)) return s;
        delete s;
        return nullptr;
    }
}
int wired_scene_art(void *scene,const void *bytes,unsigned size) {
    Scene &s=*(Scene *)scene;
    s.painted=s.art.load((const unsigned char *)bytes,size);
    return s.painted;
}
void wired_scene_paint(void *scene,wired_picture_t *picture) {
    @autoreleasepool {
        Scene &s=*(Scene *)scene;
        if (s.painted) s.art.paint(picture);
    }
}
void wired_scene_destroy(void *scene) { delete (Scene *)scene; }
void wired_scene_begin(void *scene,const float *view) {
    Scene &s=*(Scene *)scene;
    memcpy(s.view,view,sizeof(s.view));
    s.count=s.budget=0;
}
int wired_scene_model(void *scene,const char *name,const float *p) {
    Scene &s=*(Scene *)scene;
    if (s.count>=512) return 0;
    for (unsigned i=0;i<s.library->mesh_count;++i) {
        if (strcmp(s.library->meshes[i].name,name)) continue;
        s.budget+=s.library->meshes[i].count;
        if (s.budget>3000000) return 0;
        s.draws[s.count++]={s.library->meshes[i],{{p[0],p[1],p[2],0},p[3],p[4],p[5],p[6],p[7],p[8],p[9],p[11]},p[10]!=0};
        return 1;
    }
    return 0;
}

int wired_scene_render(void *scene,unsigned char *rgba) {
    @autoreleasepool {
        Scene &s=*(Scene *)scene;
        // The worker waits for completion before reusing its private palette.
        if (!wired_glb_sample(s.library,s.view[0])) return 0;
        memcpy(s.palette.contents,s.library->palette,s.library->matrix_count*64);
        auto pass=[MTLRenderPassDescriptor renderPassDescriptor];
        pass.colorAttachments[0].texture=s.samples;
        pass.colorAttachments[0].resolveTexture=s.image;
        pass.colorAttachments[0].loadAction=MTLLoadActionClear;
        pass.colorAttachments[0].storeAction=MTLStoreActionMultisampleResolve;
        pass.depthAttachment.texture=s.z;
        pass.depthAttachment.loadAction=MTLLoadActionClear;
        pass.depthAttachment.clearDepth=1;
        auto cmd=[s.queue commandBuffer];
        auto light=[MTLRenderPassDescriptor renderPassDescriptor];
        light.depthAttachment.texture=s.sun;
        light.depthAttachment.loadAction=MTLLoadActionClear;
        light.depthAttachment.storeAction=MTLStoreActionStore;
        light.depthAttachment.clearDepth=1;
        for (int stage=0;stage<2;stage++) {
            unsigned shadow=stage==0;
            auto enc=[cmd renderCommandEncoderWithDescriptor:(shadow ? light : pass)];
            if (!enc) return 0;
            [enc setDepthStencilState:s.depth];
            if (!shadow) {
                [enc setFragmentTexture:s.sun atIndex:1];
                [enc setFragmentTexture:s.orm atIndex:0];
                [enc setRenderPipelineState:s.terrain];
                [enc setVertexBytes:s.view length:sizeof(s.view) atIndex:0];
                [enc setFragmentBytes:s.view length:sizeof(s.view) atIndex:0];
                [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3+180*64*12];
            }
            [enc setRenderPipelineState:(shadow ? s.caster : s.object)];
            [enc setVertexBuffer:s.vertices offset:0 atIndex:0];
            [enc setVertexBuffer:s.palette offset:0 atIndex:3];
            [enc setVertexBytes:s.view length:sizeof(s.view) atIndex:4];
            [enc setVertexBytes:&shadow length:4 atIndex:2];
            for (unsigned i=0;i<s.count;i++) {
                const auto &d=s.draws[i];
                if (shadow && d.noShadow) continue;
                [enc setVertexBytes:&d.model length:sizeof(Model) atIndex:1];
                [enc setFragmentBytes:&d.model length:sizeof(Model) atIndex:1];
                [enc drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:d.mesh.count
                    indexType:MTLIndexTypeUInt32 indexBuffer:s.indices indexBufferOffset:4*d.mesh.first];
            }
            [enc endEncoding];
        }
        [cmd commit];
        [cmd waitUntilCompleted];
        if (cmd.status!=MTLCommandBufferStatusCompleted) return 0;
        [s.image getBytes:rgba bytesPerRow:WIRED_SCENE_W*4
            fromRegion:MTLRegionMake2D(0,0,WIRED_SCENE_W,WIRED_SCENE_H) mipmapLevel:0];
        return 1;
    }
}
