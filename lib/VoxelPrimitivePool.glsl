#ifndef LIB_VOXEL_PRIMITIVE_POOL_GLSL
#define LIB_VOXEL_PRIMITIVE_POOL_GLSL

// ---- Track 2: Non-Cube Compact Primitive Pool (48 bytes/prim) ----
struct ScenePrim {
    uvec4 geo;       // Packed p0, e1 and e2.xy.
    uvec4 traversal; // Packed e2.z, next, group link, group bounds or entity patch.
    uvec4 material;  // Packed UVs followed by tint, emission and flags.
};

// Keep traversal records contiguous so VGR can fetch geometry before reading material data.
struct ScenePrimGeometry {
    uvec4 geo;
    uvec4 traversal;
};

layout(std430, binding = 1) REFLECTION_GEOMETRY_ACCESS buffer PrimPoolBuffer {
    uint primCount;
    uint entityPrimCount;
    uint pad1;
    uint pad2;
    ScenePrimGeometry geometry[PRIM_END];
    uvec4 materials[];
} primPool;

uint primitiveCapacity() {
    return min(uint(primPool.materials.length()), PRIM_END);
}

ScenePrim readScenePrimitive(uint index) {
    ScenePrimGeometry geometry = primPool.geometry[index];
    return ScenePrim(geometry.geo, geometry.traversal, primPool.materials[index]);
}

#ifndef LUMI_READONLY_REFLECTION_GEOMETRY
void writeScenePrimitive(uint index, ScenePrim primitive) {
    primPool.geometry[index] = ScenePrimGeometry(primitive.geo, primitive.traversal);
    primPool.materials[index] = primitive.material;
}
#endif

#endif
