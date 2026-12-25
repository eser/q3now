// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Wired Engine contributors

#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
#include "../src/engine/render/ral/core/ral_gtao.h"

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "FAIL %d: %s\n", __LINE__, #x); return 1; } } while (0)

struct DenoisePush { float width, height, nearZ, farZ; };
static_assert(sizeof(DenoisePush) == 16, "canonical denoise push ABI");

// Independent scalar oracle: 3x3 bilateral upsample, including replicated
// edges. Run the real translated shader at partial and full workgroup extents.
int main(int argc, const char **argv) {
 @autoreleasepool {
	CHECK(argc == 2);
	id<MTLDevice> device = MTLCreateSystemDefaultDevice();
	CHECK(device != nil);
	NSError *error = nil;
	NSString *source = [NSString stringWithContentsOfFile:[NSString stringWithUTF8String:argv[1]]
		encoding:NSUTF8StringEncoding error:&error];
	CHECK(source != nil);
	id<MTLLibrary> library = [device newLibraryWithSource:source options:nil error:&error];
	if (!library) fprintf(stderr, "%s\n", [[error description] UTF8String]);
	CHECK(library != nil);
	id<MTLFunction> function = [library newFunctionWithName:@"main0"];
	CHECK(function != nil);
	id<MTLComputePipelineState> pipeline = [device newComputePipelineStateWithFunction:function error:&error];
	CHECK(pipeline != nil);
	id<MTLCommandQueue> queue = [device newCommandQueue];
	CHECK(queue != nil);
	MTLSamplerDescriptor *sd = [[MTLSamplerDescriptor alloc] init];
	// Match vk_create_gtao_resources: production samples depth linearly.
	sd.minFilter = sd.magFilter = MTLSamplerMinMagFilterLinear;
	sd.sAddressMode = sd.tAddressMode = MTLSamplerAddressModeClampToEdge;
	sd.supportArgumentBuffers = YES;
	id<MTLSamplerState> sampler = [device newSamplerStateWithDescriptor:sd];
	CHECK(sampler != nil);
    // Both translated kernels use the same four Metal argument slots.
    auto dispatch = [&](int w, int h, int inW, int inH, int outW, int outH,
                        const std::vector<float>& depth, const std::vector<_Float16>& ao,
                        std::vector<_Float16>& output, const auto& push) -> int {
        auto texture = [&](MTLPixelFormat format, int width, int height) {
			MTLTextureDescriptor *desc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format
				width:width height:height mipmapped:NO];
			desc.storageMode = MTLStorageModeShared;
			desc.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
			return [device newTextureWithDescriptor:desc];
		};
		id<MTLTexture> input = texture(MTLPixelFormatRG16Float,inW,inH);
		id<MTLTexture> result = texture(MTLPixelFormatRG16Float,outW,outH);
		id<MTLTexture> z = texture(MTLPixelFormatR32Float,w,h);
		CHECK(input && result && z);
		const MTLRegion outRegion = MTLRegionMake2D(0,0,outW,outH);
        const MTLRegion region = MTLRegionMake2D(0,0,w,h);
		[input replaceRegion:MTLRegionMake2D(0,0,inW,inH) mipmapLevel:0 withBytes:ao.data() bytesPerRow:inW*2*sizeof(_Float16)];
		[result replaceRegion:outRegion mipmapLevel:0 withBytes:output.data() bytesPerRow:outW*2*sizeof(_Float16)];
		[z replaceRegion:region mipmapLevel:0 withBytes:depth.data() bytesPerRow:w*sizeof(float)];
		id<MTLArgumentEncoder> args = [function newArgumentEncoderWithBufferIndex:0];
		CHECK(args != nil);
		id<MTLBuffer> bindings = [device newBufferWithLength:args.encodedLength options:MTLResourceStorageModeShared];
		CHECK(bindings != nil);
		[args setArgumentBuffer:bindings offset:0];
		[args setTexture:z atIndex:0];
		[args setSamplerState:sampler atIndex:1];
		[args setTexture:input atIndex:2];
		[args setTexture:result atIndex:3];

		id<MTLCommandBuffer> command = [queue commandBuffer];
		id<MTLComputeCommandEncoder> encoder = [command computeCommandEncoder];
		CHECK(command && encoder);
		[encoder setComputePipelineState:pipeline];
		[encoder setBuffer:bindings offset:0 atIndex:0];
		[encoder setBytes:&push length:sizeof(push) atIndex:1];
		[encoder useResource:input usage:MTLResourceUsageRead];
		[encoder useResource:z usage:MTLResourceUsageRead];
		[encoder useResource:result usage:MTLResourceUsageWrite];
		const int groupX = sizeof(push)==sizeof(DenoisePush) ? 16 : 8;
        [encoder dispatchThreadgroups:MTLSizeMake((outW+groupX-1)/groupX, (outH+7)/8, 1)
			threadsPerThreadgroup:MTLSizeMake(groupX,8,1)];
		[encoder endEncoding];
		[command commit];
		[command waitUntilCompleted];
		CHECK(command.status == MTLCommandBufferStatusCompleted);
		[result getBytes:output.data() bytesPerRow:outW*2*sizeof(_Float16) fromRegion:outRegion mipmapLevel:0];
        return 0;
    };
	unsigned checked = 0;
	double worst = 0.0;
	const int extents[][2] = {{1,1}, {7,5}, {8,8}, {9,9}, {17,13}, {63,35}};
	for (const auto &extent : extents) for (int scenario = 0; scenario < 4; ++scenario) {
		const int w = extent[0], h = extent[1];
		const int hw=(w+1)/2, hh=(h+1)/2;
		std::vector<_Float16> ao(hw*hh*2), output(w*h*2, (_Float16)NAN);
		std::vector<float> depth(w*h);
		for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) {
			const int i = y*w+x;

			depth[i] = scenario == 0 ? 0.5f : scenario == 1 ? (x < w/2 ? 0.05f : 0.8f)
				: scenario == 2 ? ((i*31)%101)/100.0f : 0.0f;
		}
		auto linear = [&](int i) { return 4.0*4096.0/(4.0 + depth[i]*(4096.0-4.0)); };
        for (int i=0; i<hw*hh; ++i) {
            ao[2*i] = (_Float16)(((i*37 + scenario*11) % 257) / 256.0f);
            ao[2*i+1] = (_Float16)linear(2*(i/hw)*w + 2*(i%hw));
        }
        DenoisePush push = {(float)w, (float)h, 4.0f, 4096.0f};
        CHECK(dispatch(w,h,hw,hh,w,h,depth,ao,output,push)==0);
		for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) {
            const double center = linear(y*w+x);
            double sum=0, weightSum=0;
            for (int j=y/2-1;j<=y/2+1;++j) for (int i=x/2-1;i<=x/2+1;++i) {
                const int k=2*(std::clamp(j,0,hh-1)*hw + std::clamp(i,0,hw-1));
                const double dx=2*i-x, dy=2*j-y;
                if (std::abs(dx)>2 || std::abs(dy)>2) continue;
                const double dz=((float)ao[k+1]-center)/(0.05*center);
                const double weight=std::exp(-0.18*(dx*dx+dy*dy)-dz*dz);
                sum+=(float)ao[k]*weight;
                weightSum+=weight;
            }
            const double actual=(float)output[2*(y*w+x)], expected=weightSum>1e-5?sum/weightSum:1.;
            CHECK(std::abs((float)output[2*(y*w+x)+1]-center) <= 0.001*center);
            CHECK(std::isfinite(actual));
			worst = std::max(worst, std::abs(actual-expected));
			// R16F quantization over [0,1] plus shader arithmetic rounding.
			if (std::abs(actual-expected) > 0.0006)
				fprintf(stderr, "%dx%d case%d (%d,%d) actual=%g expected=%g\n",w,h,scenario,x,y,actual,expected);
			CHECK(std::abs(actual-expected) <= 0.0006);
			++checked;
		}
	}
	printf("canonical AO denoise GPU: 24 cases, %u pixels, worst error %.8f PASS\n", checked, worst);

    // Exercise the actual depth pyramid dispatch on partial tiles. The last
    // odd column and row replicate the edge. History can be reused only on
    // matching surfaces and never on a cold start.
    NSString *dir = [[NSString stringWithUTF8String:argv[1]] stringByDeletingLastPathComponent];
    source = [NSString stringWithContentsOfFile:[dir stringByAppendingPathComponent:@"gtao_comp_spv.msl"]
        encoding:NSUTF8StringEncoding error:&error];
    CHECK(source != nil);
    library = [device newLibraryWithSource:source options:nil error:&error];
    CHECK(library != nil);
    function = [library newFunctionWithName:@"main0"];
    CHECK(function != nil);
    pipeline = [device newComputePipelineStateWithFunction:function error:&error];
    CHECK(pipeline != nil);
    const float axes[3][3]={{1,0,0},{0,1,0},{0,0,1}};
    const float origin[3]={0,0,0};
    for (int scenario=0; scenario<6; ++scenario) {
        const int phase = scenario==0 ? 0 : 1+(scenario%2);
        constexpr int w=19,h=9,hw=(w+1)/2,hh=(h+1)/2;
        std::vector<_Float16> ao(w*h*2), output(hw*hh*2, (_Float16)NAN);
        std::vector<float> depth(w*h);
        for (int i=0;i<w*h;++i) {
            const float z=i%w<9?8.f:32.f;
            depth[i]=(4096.f*4.f/z-4.f)/(4096.f-4.f);
            ao[i*2]=float(i%w)/32.f;
            ao[i*2+1]=i/w<4?z:z+5;
        }
        wired_gtao_camera_t camera={};
        wired_gtao_motion(&camera,origin,axes,1,1);
        const auto priorCamera = camera;
        CHECK(wired_gtao_prepare_mode(&priorCamera,&camera)==2);
        auto zoom = camera;
        zoom.scale[1] += 0.001f;
        CHECK(wired_gtao_prepare_mode(&priorCamera,&zoom)==1);
        // Shift the near plane by one pixel in either direction. The far
        // plane shifts only one quarter of a pixel. Also test a camera cut.
        const float shift = scenario==2 ? 1.f : scenario==3 ? -1.f : scenario==4 ? 12.f : 0.f;
        const float eye[3]={0,-shift*16.f/w,0};
        struct {
            float width, height, projection[2], nearZ, farZ, radius;
            int slices, steps;
            float intensity, phase;
            int prepare;
            float contact[8];
            wired_gtao_motion_t motion;
        } push = {w,h,{2,-2},4,4096,12,4,4,1,(float)phase,scenario==5 ? 2 : 1,{},
                  wired_gtao_motion(&camera,eye,axes,1,1)};
        CHECK(wired_gtao_prepare_mode(&priorCamera,&camera)==(shift ? 1 : 2));
        static_assert(sizeof(push)==128);
        CHECK(dispatch(w,h,w,h,hw,hh,depth,ao,output,push)==0);
        for(int y=0;y<hh;++y) for(int x=0;x<hw;++x) {
            const int i=(y*hw+x)*2;
            CHECK(std::abs(float(output[i])-(x<4?8.f:32.f))<0.02f);
            const int prior = 2*x+(x<=4 ? int(shift) : 0);
            const bool valid = phase && y<2 && scenario!=4 && prior>=0 && (x>4 || prior<9);
            CHECK(float(output[i+1])==(valid?float(prior)/32.f:-1.f));
        }
    }
    printf("GTAO depth reduction, motion reprojection, cuts and disocclusion PASS\n");
 }
	return 0;
}
