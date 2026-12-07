#ifndef LIB_MIRROR_SKY_GLSL
#define LIB_MIRROR_SKY_GLSL

#include "/fx/lib/Atmosphere.glsl"
#if defined(VOLUMETRIC_CLOUDS) && CLOUD_MODE == 1 && DEBUG_VIEW == 0
#include "/fx/lib/NubisDomain.glsl"
#include "/fx/lib/ScreenCloudTiles.glsl"
#endif

// Unified sky + volumetric cloud lookup with a single evalSkyAtmosphere call site:
// when useMirrorCache is true, samples the 1536x512 paged angular cloud cache when
// resident, falling back seamlessly to the 128x64 cloud dome elsewhere.
vec3 evalMirrorSkyEx(vec3 dir, bool useMirrorCache, bool includeDisc) {
    vec3 d = normalize(dir);
    vec3 sky = evalSkyAtmosphere(d, includeDisc);
    #if defined(VOLUMETRIC_CLOUDS) && !defined(STAGE_CLOUD_SKY_WRITE) && !defined(STAGE_CLOUD_NOISE_WRITE)
        bool fullSphere = cloudDomeIncludesLowerHemisphere();
        if (fullSphere || d.y > -0.02) {
            vec2 uv = cloudDomeDirToUV(d, fullSphere);
            vec4 cl;
            bool sampledTile = false;
            #if CLOUD_MODE == 1 && DEBUG_VIEW == 0
                if (useMirrorCache) {
                    vec2 chart = vec2(fract(uv.x) * float(cloudChartSize.x) - 0.5, uv.y * float(cloudChartSize.y - 1));
                    vec2 local;
                    uint page = cloudPage(chart, local);
                    int last = int(cloudTiles.words[cloudCaptureSlot(page)]) - 1;
                    int cut = nubisFrames[frameCounter % cloudFrames].viewport.w;
                    if (last >= cut && last <= frameCounter && frameCounter - last <= cloudUpdatePeriod) {
                        local = clamp(local, vec2(0.0), vec2(cloudStoredSide - 1));
                        ivec2 p = ivec2(local), next = min(p + 1, ivec2(cloudStoredSide - 1));
                        vec2 f = fract(local);
                        vec4 a = mix(cloudFieldFetch(page, p), cloudFieldFetch(page, ivec2(next.x, p.y)), f.x);
                        vec4 b = mix(cloudFieldFetch(page, ivec2(p.x, next.y)), cloudFieldFetch(page, next), f.x);
                        cl = mix(a, b, f.y);
                        sampledTile = true;
                    }
                }
            #endif
            if (!sampledTile) {
                const vec2 cRes = vec2(CLOUD_SKY_RES);
                vec2 cuv = (clamp(uv, vec2(0.0), vec2(1.0)) * (cRes - 1.0) + 0.5) / cRes;
                cl = textureLod(colortex10, cuv, 0.0);
            }
            sky = max(sky * saturate(cl.a) + max(cl.rgb, vec3(0.0)), vec3(0.0));
        }
    #endif
    return sky;
}

// High-resolution sky + volumetric cloud lookup for smooth mirrors and water:
// samples the 1536x512 paged angular cloud cache when resident, falling back
// seamlessly to the 128x64 cloud dome only for uncached directions or CLOUD_MODE == 0.
vec3 evalMirrorSky(vec3 dir, bool includeDisc) {
    return evalMirrorSkyEx(dir, true, includeDisc);
}

#endif
