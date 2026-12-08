
#include "/fx/lib/Clouds.glsl"

layout(local_size_x = 8, local_size_y = 8) in;

#if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
uniform sampler2D scratchTex;
layout(rgba16f) uniform image2D colorimg0;
layout(rgba16f) uniform writeonly image2D colorimg5;
#include "/fx/lib/ScreenCloud.glsl"

vec4 sampleCloudRadiance(ivec2 px, vec2 offset, bool historyReusable) {
    vec2 local;
    uint page = cloudPage(cloudChartPoint(screenCloudRay(px)), local);
    int last = cloudCaptureFrame(page);
    if (last != frameCounter) {
        if (!historyReusable || !cloudCaptureValid(last)) return nubisClear;
        local += offset;
    }
    return cloudFieldSample(page, local);
}
#endif

void main() {
    #if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
    ivec2 px = ivec2(gl_GlobalInvocationID.xy);
    ivec2 res = ivec2(screenSize());
    if (any(greaterThanEqual(px, res))) return;

    vec4 request = texelFetch(scratchTex, px + ivec2(res.x, 0), 0);
    uint route = uint(request.x);
    if (route == cloudNoSample) return;
    compositeScreenCloud(px, sampleCloudRadiance(px, request.yz, request.w > 0.5), route == cloudOverSky);
    #endif
}
