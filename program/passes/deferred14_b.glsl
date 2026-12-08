#define SCREEN_CLOUD_TILES_WRITE
#include "/fx/lib/Clouds.glsl"
#include "/fx/lib/ScreenCloudTiles.glsl"
layout(local_size_x = 8, local_size_y = 8) in;
#if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
#include "/fx/lib/NubisGroup.glsl"
#endif
void main() {
    #if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
    uint job = gl_WorkGroupID.y;
    // Reject truncated rows before they overwrite part of a previously valid page.
    if (gl_NumWorkGroups.x != cloudSitesPerPage || gl_WorkGroupID.z != 0u ||
        job >= min(cloudTiles.command.y, uint(cloudPageCount))) return;
    uint page = cloudTiles.words[cloudJobSlot(job)];
    if (page >= uint(cloudPageCount)) return;
    uint site = gl_WorkGroupID.x;
    ivec2 local = ivec2(site % uint(cloudStoredSide), site / uint(cloudStoredSide));
    ivec2 p = cloudPageSide * ivec2(page % uint(cloudPageGrid.x), page / uint(cloudPageGrid.x)) + local - cloudBorder;
    p = ivec2((p.x + cloudChartSize.x) % cloudChartSize.x, clamp(p.y, 0, cloudChartSize.y-1));
    vec2 uv = (vec2(p) + vec2(0.5, 0.0)) / vec2(cloudChartSize.x, cloudChartSize.y - 1);
    vec3 ray = cloudDomeUVToDir(uv);
    float distance;
    vec4 cloud = nubisGroupTrace(ray, nubisViewSteps, stbn2D(p, 0, 3u).x, distance);
    if (gl_LocalInvocationIndex == 0u) {
        uint i = cloudFieldWord(page, local);
        cloudTiles.words[i] = packHalf2x16(cloud.rg);
        cloudTiles.words[i + 1u] = packHalf2x16(cloud.ba);
        cloudTiles.words[i + 2u] = floatBitsToUint(distance);
        // A complete dispatch row covers every site. Consumers run after the
        // dispatch barrier, not while other sites in this row are still writing.
        if (site == cloudSitesPerPage - 1u) cloudTiles.words[cloudCaptureSlot(page)] = uint(frameCounter) + 1u;
    }
    #endif
}
