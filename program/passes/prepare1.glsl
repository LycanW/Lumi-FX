#define STAGE_SUPER_WRITE
#include "/lib/Resources.glsl"
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
const ivec3 workGroups = ivec3(10, 6, 10);
#include "/fx/lib/VoxelOccupancy.glsl"
shared uint bits[2];
shared uint hasTerrain;
shared uint reuse;
void main() {
    uint i = gl_LocalInvocationIndex;
    if (i < 2u) bits[i] = 0u;
    if (i == 0u) {
        hasTerrain = 0u;
    }
    barrier();
    ivec3 b = ivec3(gl_GlobalInvocationID);
    bool filled = texelFetch(brickOccTex, b, 0).r != 0u;
    if (filled) atomicOr(hasTerrain, 1u);
#ifdef ENTITY_REFLECTIONS_ENABLED
    uint index = entityNodeIndex(b, BRICK_RES_XZ);
    filled = filled || (ENTITY_BRICK_BITS(index >> 5u) & (1u << (index & 31u))) != 0u;
#endif
    if (filled) atomicOr(bits[i >> 5u], 1u << (i & 31u));
    barrier();
    uvec2 occ = uvec2(bits[0], bits[1]);
    uvec3 g = gl_WorkGroupID;
    uint row = g.x + 10u * (g.y + 6u * g.z);
    bool mixed = any(notEqual(occ, uvec2(0))) && any(notEqual(occ, uvec2(~0u)));
    if (i == 0u) {
        imageStore(superOccImg, ivec3(g), uvec4(hasTerrain));
        uvec4 prev = headers[row];
        reuse = uint(prev.z == 0x41414446u && all(equal(prev.xy, occ)) && frameCounter != 0);
        headers[row] = uvec4(occ, 0x41414446u, reuse + 2u * uint(mixed));
    }
    barrier();
    if (!mixed) return;
    if (reuse != 0u) return;
    if (!filled) {
        uint addr = uint(b.x + 40 * (b.z + 40 * b.y));
        uint box = expandBox(ivec3(gl_LocalInvocationID), occ);
        boxes[addr] = box;
    }
}
