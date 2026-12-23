// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "ral_metal_taa.h"
#include "ral_metal_ui_metallib.h"
#include <cstdio>
#include <cstring>

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "FAIL %d: %s\n", __LINE__, #x); return 1; } } while (0)

static id<MTLTexture> wired_test_texture(id<MTLDevice> device, MTLPixelFormat format) {
    auto d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:17 height:9 mipmapped:NO];
    d.storageMode = MTLStorageModePrivate;
    d.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
    return [device newTextureWithDescriptor:d];
}

int main() {
    @autoreleasepool {
        auto device = MTLCreateSystemDefaultDevice();
        CHECK(device);
        auto queue = [device newCommandQueue];
        auto data = dispatch_data_create(ral_metal_ui_metallib, ral_metal_ui_metallib_size,
            dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{});
        auto library = [device newLibraryWithData:data error:nullptr];
        dispatch_release(data);
        auto taa = RalMetal_TaaCreate(device, library);
        CHECK(taa);
        auto scene = wired_test_texture(device, MTLPixelFormatRGBA16Float);
        auto depth = wired_test_texture(device, MTLPixelFormatDepth32Float);
        auto pixels = [device newBufferWithLength:256 * 9 options:MTLResourceStorageModeShared];
        auto otherDepth = wired_test_texture(device, MTLPixelFormatDepth32Float);
        CHECK(scene && depth && otherDepth && pixels);
        CHECK(!RalMetal_TaaEffectMask(taa, scene, nil, false));
        CHECK(!RalMetal_TaaEffectMask(taa, scene, scene, false));
        ralMetalTaaFrame_t frame = {};
        frame.width = 17;
        frame.height = 9;
        frame.currentView[4] = frame.currentView[9] = frame.currentView[14] = 1;
        frame.currentView[16] = frame.currentView[17] = frame.currentView[18] = 1;
        memcpy(frame.previousView, frame.currentView, sizeof(frame.currentView));
        id<MTLTexture> masks[2] = {};
        // Cross the compact/full boundary with both SDR and HDR values.
        // Exercise partial edge tiles, history rejection and the flash mask.
        for (unsigned i = 0; i < 8; ++i) {
            const bool hdr = i >= 4;
            const bool wide = i % 2;
            auto mask = RalMetal_TaaEffectMask(taa, scene, depth, wide);
            CHECK(mask && mask.pixelFormat == (wide ? MTLPixelFormatRGBA16Float : MTLPixelFormatR16Float));
            CHECK(!masks[wide] || masks[wide] == mask);
            masks[wide] = mask;
            auto cmd = [queue commandBuffer];
            auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
            pass.colorAttachments[0].texture = scene;
            pass.colorAttachments[0].loadAction = MTLLoadActionClear;
            pass.colorAttachments[0].clearColor = hdr ? MTLClearColorMake(4, 2, 1.0 / 256, 1)
                                                       : MTLClearColorMake(0.5, 0.25, 0.125, 1);
            pass.colorAttachments[0].storeAction = MTLStoreActionStore;
            pass.depthAttachment.texture = depth;
            pass.depthAttachment.loadAction = MTLLoadActionClear;
            pass.depthAttachment.storeAction = MTLStoreActionStore;
            pass.depthAttachment.clearDepth = 0.5;
            [[cmd renderCommandEncoderWithDescriptor:pass] endEncoding];
            pass.depthAttachment.texture = nil;
            pass.colorAttachments[0].texture = mask;
            pass.colorAttachments[0].clearColor = MTLClearColorMake(i == 6 ? 0 : 1, 0, 0, wide ? 0 : 1);
            [[cmd renderCommandEncoderWithDescriptor:pass] endEncoding];
            frame.historyValid = i % 4 != 0;
            frame.flashMask = i == 7 ? 0x80808000u : 0u;
            frame.readIndex = i % 2;
            frame.writeIndex = 1 - frame.readIndex;
            // An identical descriptor cannot substitute for the resource in the argument buffer.
            CHECK(!RalMetal_TaaEncode(taa, cmd, scene, otherDepth, mask, &frame));
            auto out = RalMetal_TaaEncode(taa, cmd, scene, depth, mask, &frame);
            CHECK(out && out != scene && (out.usage & MTLTextureUsageRenderTarget));
            auto blit = [cmd blitCommandEncoder];
            [blit copyFromTexture:out sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0,0,0)
                sourceSize:MTLSizeMake(17,9,1) toBuffer:pixels destinationOffset:0
                destinationBytesPerRow:256 destinationBytesPerImage:256*9];
            [blit endEncoding];
            [cmd commit];
            [cmd waitUntilCompleted];
            CHECK(cmd.status == MTLCommandBufferStatusCompleted);
            for (unsigned y = 0; y < 9; ++y) for (unsigned x = 0; x < 17; ++x) {
                const auto rgb = (const uint16_t *)pixels.contents + 128*y + 4*x;
                if (hdr) {
                    CHECK(rgb[0] == 0x4400 && rgb[1] == 0x4000 && rgb[2] == 0x1c00);
                } else {
                    CHECK(rgb[0] == 0x3800 && rgb[1] == 0x3400 && rgb[2] == 0x3000);
                }
            }
        }
        CHECK(RalMetal_TaaEffectMask(taa, scene, otherDepth, false));
        RalMetal_TaaDestroy(taa);
        [otherDepth release];
        [pixels release]; [depth release]; [scene release]; [library release]; [queue release]; [device release];
    }
    return 0;
}
