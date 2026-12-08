#ifndef LIB_SCREEN_CLOUD_TILES_GLSL
#define LIB_SCREEN_CLOUD_TILES_GLSL
#if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
#include "/fx/lib/NubisDomain.glsl"

const ivec2 cloudChartSize = ivec2(1536, 512);
const int cloudPageSide = 16, cloudBorder = 2;
const int cloudStoredSide = cloudPageSide + 2 * cloudBorder;
const uint cloudSitesPerPage = uint(cloudStoredSide * cloudStoredSide);
const ivec2 cloudPageGrid = cloudChartSize / cloudPageSide;
const int cloudPageCount = cloudPageGrid.x * cloudPageGrid.y;

// Requests use atomicMax, so a refresh must outrank reuse for the same page.
const uint cloudRequestReuse = 1u;
const uint cloudRequestRefresh = 2u;

#ifdef SCREEN_CLOUD_TILES_WRITE
layout(std430, binding = 6) buffer ScreenCloudTiles {
#else
layout(std430, binding = 6) readonly buffer ScreenCloudTiles {
#endif
    uvec4 command;
    uint words[]; // Request flags, capture frames, update list, then packed radiance/T and distance.
} cloudTiles;

// Each page contains its interpolation footprint, captured from a single origin.
uint cloudPage(vec2 chart, out vec2 local) {
    vec2 xy = vec2(mod(chart.x + 0.5, float(cloudChartSize.x)), clamp(chart.y + 0.5, 0.0, float(cloudChartSize.y) - 0.5));
    ivec2 tile = ivec2(xy) / cloudPageSide;
    local = xy - vec2(tile * cloudPageSide) + float(cloudBorder) - 0.5;
    return uint(tile.x + tile.y * cloudPageGrid.x);
}
uint cloudCaptureSlot(uint page) { return uint(cloudPageCount) + page; }
uint cloudJobSlot(uint job) { return 2u * uint(cloudPageCount) + job; }

// A zero stamp denotes an unwritten or invalidated page.
int cloudCaptureFrame(uint page) { return int(cloudTiles.words[cloudCaptureSlot(page)]) - 1; }
bool cloudCaptureValid(int capture) {
    int cut = nubisFrames[frameCounter % cloudFrames].viewport.w;
    return capture >= max(cut, 0) && capture <= frameCounter && frameCounter - capture <= cloudUpdatePeriod;
}

uint cloudFieldWord(uint page, ivec2 p) {
    return 3u * uint(cloudPageCount) + 3u * (page * cloudSitesPerPage + uint(p.x + p.y * cloudStoredSide));
}
vec4 cloudFieldFetch(uint page, ivec2 p) {
    uint i = cloudFieldWord(page, p);
    return vec4(unpackHalf2x16(cloudTiles.words[i]), unpackHalf2x16(cloudTiles.words[i + 1u]));
}
vec4 cloudFieldSample(uint page, vec2 local) {
    // The history offset is stored in FP16, so clamp it back to the page footprint.
    local = clamp(local, vec2(0.0), vec2(cloudStoredSide - 1));
    ivec2 p = ivec2(local), next = min(p + 1, ivec2(cloudStoredSide - 1));
    vec2 f = fract(local);
    vec4 a = mix(cloudFieldFetch(page, p), cloudFieldFetch(page, ivec2(next.x, p.y)), f.x);
    vec4 b = mix(cloudFieldFetch(page, ivec2(p.x, next.y)), cloudFieldFetch(page, next), f.x);
    return mix(a, b, f.y);
}
vec2 cloudOpacityDepth(uint page, ivec2 p) {
    uint i = cloudFieldWord(page, p);
    float opacity = 1.0 - unpackHalf2x16(cloudTiles.words[i + 1u]).y;
    return vec2(opacity, opacity * uintBitsToFloat(cloudTiles.words[i + 2u]));
}
#endif
#endif
