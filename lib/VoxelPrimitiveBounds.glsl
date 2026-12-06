#ifndef LIB_VOXEL_PRIMITIVE_BOUNDS_GLSL
#define LIB_VOXEL_PRIMITIVE_BOUNDS_GLSL

#include "/fx/lib/SceneGeo.glsl"

void buildVoxelPrimitiveBounds(ivec3 voxel) {
    if (!cellHasTerrain(texelFetch(voxelGridTex, voxel, 0).r)) return;

    uint next = surfacePool.surfaces[voxelLinearIndex(voxel)].primHead & PRIM_END;
    for (int rank = 0; rank < TERRAIN_TRACE_MAX_PRIMITIVES && next != PRIM_END; rank += TERRAIN_TRACE_GROUP_SIZE) {
        uint first = next;
        vec3 low = vec3(4.0);
        vec3 high = vec3(-4.0);
        for (int member = 0; member < TERRAIN_TRACE_GROUP_SIZE; ++member) {
            if (next == PRIM_END) return;
            vec3 p, e1, e2;
            uint current = next;
            unpackScenePrimGeo(current, p, e1, e2, next);
            low = min(low, min(p, min(p + e1, p + e2)));
            high = max(high, max(p, max(p + e1, p + e2)));
        }
        if (any(lessThan(low, vec3(-2.0))) || any(greaterThan(high, vec3(2.0)))) continue;
        // Store outward-rounded bounds and the link beyond this group in the existing terrain metadata.
        uvec3 lo = uvec3(floor((low + 2.0) * 31.0));
        uvec3 hi = uvec3(ceil((high + 2.0) * 31.0));
        uint upper = ((hi.y >> 4u) | (hi.z << 3u)) << 21u;
        primPool.prims[first].meta.z = 0x80000000u | upper | next;
        primPool.prims[first].meta.w = lo.x | (lo.y << 7u) | (lo.z << 14u) | (hi.x << 21u) | (hi.y << 28u);
    }
}

#endif
