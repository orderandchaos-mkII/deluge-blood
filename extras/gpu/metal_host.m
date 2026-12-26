// Native Apple Silicon Metal compute verification harness for Deluge's
// Blood-emitted MSL shaders (`classify_leaf` and `raymarch_preview`).
// Build & run on macOS:
//   clang -fobjc-arc -framework Metal -framework Foundation extras/gpu/metal_host.m -o .work/metal_host
//   .work/metal_host .work/deluge_preview.metal
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>

typedef struct {
    uint32_t nx, ny, nz, plane;
    float x0, y0, z0, dx, iso, pad0, pad1, pad2;
} GpuVolumeHeader;

typedef struct {
    float ior, roughness, pad0, pad1;
    float ext_r, ext_g, ext_b, pad2;
    float ret_r, ret_g, ret_b, pad3;
} GpuLiquid;

typedef struct {
    float eye_x, eye_y, eye_z, focal;
    float fwd_x, fwd_y, fwd_z;
    uint32_t width;
    float right_x, right_y, right_z;
    uint32_t height;
    float up_x, up_y, up_z, pad0;
} GpuCamera;

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "usage: %s <deluge_preview.metal>\n", argv[0]);
            return 2;
        }
        id<MTLDevice> dev = MTLCreateSystemDefaultDevice();
        if (!dev) {
            fprintf(stderr, "No Metal GPU device available.\n");
            return 1;
        }
        NSError *err = nil;
        NSString *path = [NSString stringWithUTF8String:argv[1]];
        NSString *src = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&err];
        if (!src) {
            fprintf(stderr, "Failed to read MSL file: %s\n", err.localizedDescription.UTF8String);
            return 1;
        }
        id<MTLLibrary> lib = [dev newLibraryWithSource:src options:nil error:&err];
        if (!lib) {
            fprintf(stderr, "Metal shader compilation failed:\n%s\n", err.localizedDescription.UTF8String);
            return 1;
        }
        id<MTLFunction> fn_cls = [lib newFunctionWithName:@"classify_leaf"];
        id<MTLFunction> fn_ray = [lib newFunctionWithName:@"raymarch_preview"];
        if (!fn_cls || !fn_ray) {
            fprintf(stderr, "Missing classify_leaf or raymarch_preview kernel.\n");
            return 1;
        }
        id<MTLComputePipelineState> p_cls = [dev newComputePipelineStateWithFunction:fn_cls error:&err];
        id<MTLComputePipelineState> p_ray = [dev newComputePipelineStateWithFunction:fn_ray error:&err];
        if (!p_cls || !p_ray) {
            fprintf(stderr, "Pipeline creation failed: %s\n", err.localizedDescription.UTF8String);
            return 1;
        }

        const uint32_t N = 24;
        GpuVolumeHeader vol = {N, N, N, N * N, -0.3f, 0.0f, 0.0f, 0.025f, 0.5f, 0, 0, 0};
        GpuLiquid liq = {1.333f, 0.03f, 0, 0, 1.4f, 0.3f, 0.15f, 0, 0.01f, 0.05f, 0.06f, 0};
        GpuCamera cam = {0.0f, -0.45f, 0.35f, 96.0f, 0.0f, 0.96f, -0.28f, 64, 1.0f, 0.0f, 0.0f, 48, 0.0f, 0.28f, 0.96f, 0};

        id<MTLBuffer> b_vol = [dev newBufferWithBytes:&vol length:sizeof(vol) options:MTLResourceStorageModeShared];
        id<MTLBuffer> b_liq = [dev newBufferWithBytes:&liq length:sizeof(liq) options:MTLResourceStorageModeShared];
        id<MTLBuffer> b_cam = [dev newBufferWithBytes:&cam length:sizeof(cam) options:MTLResourceStorageModeShared];
        id<MTLBuffer> b_den = [dev newBufferWithLength:(size_t)N * N * N * sizeof(float) options:MTLResourceStorageModeShared];
        float *den = (float *)b_den.contents;
        for (uint32_t k = 0; k < N; ++k) {
            float z = vol.z0 + k * vol.dx;
            for (uint32_t j = 0; j < N; ++j) {
                float y = vol.y0 + j * vol.dx;
                for (uint32_t i = 0; i < N; ++i) {
                    float x = vol.x0 + i * vol.dx;
                    float dx = x, dy = y - 0.3f, dz = z - 0.25f;
                    float r = sqrtf(dx * dx + dy * dy + dz * dz);
                    den[i + j * N + k * N * N] = r < 0.16f ? 1.0f : 0.0f;
                }
            }
        }
        uint32_t lcnt = ((N + 2) / 4) * ((N + 2) / 4) * ((N + 2) / 4);
        id<MTLBuffer> b_leaf = [dev newBufferWithLength:(size_t)lcnt * sizeof(uint32_t) options:MTLResourceStorageModeShared];
        memset(b_leaf.contents, 0, (size_t)lcnt * sizeof(uint32_t));
        id<MTLBuffer> b_rgba = [dev newBufferWithLength:(size_t)cam.width * cam.height * sizeof(uint32_t) options:MTLResourceStorageModeShared];

        id<MTLCommandQueue> q = [dev newCommandQueue];
        id<MTLCommandBuffer> cb = [q commandBuffer];
        id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];

        [enc setComputePipelineState:p_cls];
        [enc setBuffer:b_vol offset:0 atIndex:0];
        [enc setBuffer:b_den offset:0 atIndex:1];
        [enc setBuffer:b_leaf offset:0 atIndex:2];
        [enc dispatchThreads:MTLSizeMake(N, N, N) threadsPerThreadgroup:MTLSizeMake(4, 4, 4)];

        [enc setComputePipelineState:p_ray];
        [enc setBuffer:b_vol offset:0 atIndex:0];
        [enc setBuffer:b_liq offset:0 atIndex:1];
        [enc setBuffer:b_cam offset:0 atIndex:2];
        [enc setBuffer:b_den offset:0 atIndex:3];
        [enc setBuffer:b_rgba offset:0 atIndex:4];
        [enc dispatchThreads:MTLSizeMake(cam.width, cam.height, 1) threadsPerThreadgroup:MTLSizeMake(8, 8, 1)];

        [enc endEncoding];
        [cb commit];
        [cb waitUntilCompleted];
        if (cb.status != MTLCommandBufferStatusCompleted) {
            fprintf(stderr, "Metal command buffer failed.\n");
            return 1;
        }
        uint32_t *leaf = (uint32_t *)b_leaf.contents;
        uint32_t active = 0;
        for (uint32_t i = 0; i < lcnt; ++i) active += leaf[i] ? 1 : 0;
        uint32_t *px = (uint32_t *)b_rgba.contents;
        uint32_t non_sky = 0;
        uint32_t corner = px[0];
        for (uint32_t i = 0; i < cam.width * cam.height; ++i) {
            if (px[i] != corner) non_sky++;
        }
        printf("Metal GPU OK (%s): active_leaves=%u/%u varied_pixels=%u/%u\n",
               dev.name.UTF8String, active, lcnt, non_sky, cam.width * cam.height);
        return (active > 0 && non_sky > 50) ? 0 : 1;
    }
}
