#define STAGE_VOXEL_GRID_WRITE
#include "/lib/Resources.glsl"

layout(local_size_x = 8, local_size_y = 4, local_size_z = 4) in;
const ivec3 workGroups = ivec3(20, 24, 40);

uint emptyCellShift(bool superOccupied, bool brickOccupied) { return !superOccupied ? 4u : !brickOccupied ? 2u : 0u; }

#include "/fx/lib/VoxelOccupancy.glsl"

void main() {
    ivec3 v = ivec3(gl_GlobalInvocationID);
    uint terrain = imageLoad(voxelGridImg, v).r & CELL_TERRAIN;
    bool superFilled = texelFetch(superOccTex, v >> 4, 0).r != 0u;
    bool brickFilled = texelFetch(brickOccTex, v >> 2, 0).r != 0u;
    uint terrainShift = emptyCellShift(superFilled, brickFilled);
    uint sceneShift = terrainShift;

    bool entity = false;
#ifdef ENTITY_REFLECTIONS_ENABLED
    uint superIndex = entityNodeIndex(v >> 4, SUPER_RES_XZ);
    uint brickIndex = entityNodeIndex(v >> 2, BRICK_RES_XZ);
    bool superEntity = (ENTITY_SUPER_BITS(superIndex >> 5u) & (1u << (superIndex & 31u))) != 0u;
    bool brickEntity = (ENTITY_BRICK_BITS(brickIndex >> 5u) & (1u << (brickIndex & 31u))) != 0u;
    sceneShift = emptyCellShift(superFilled || superEntity, brickFilled || brickEntity);
    entity = brickEntity && ENTITY_HEAD(voxelLinearIndex(v)) != PRIM_END;
#endif
    bool present = terrain != 0u || entity;
    if (sceneShift == 4u) {
        imageStore(voxelGridImg, v, uvec4(0xfe00u));
        return;
    }
    if (sceneShift == 2u) {
        ivec3 b = v >> 2;
        uint box = boxes[b.x + 40 * (b.z + 40 * b.y)];
        imageStore(voxelGridImg, v, uvec4(32768u | (box << 3u)));
        return;
    }
    if (!present) {
        ivec3 b = v >> 2;
        uvec3 state = prevMask[b.x + 40 * (b.z + 40 * b.y)].xyz;
        uint unchanged = state.z;
        uvec2 mask = state.xy;
        // Empty voxels are not cleared in begin. A matching occupancy mask
        // implies exactly the same clipped box, independent of camera pose.
        if (unchanged == 0u || all(equal(mask, uvec2(0u)))) {
            uint localBox = expandBox(v & 3, mask);
            imageStore(voxelGridImg, v, uvec4(localBox << 3u));
        }
        return;
    }
    uint slot = voxelLinearIndex(v);
    bool solid = terrain != 0u && hasOpaqueCubeFaces(readSurface(slot));
    uint cell = terrain | (solid ? CELL_OPAQUE_CUBE : 0u) | (entity ? CELL_ENTITY : 0u);
    imageStore(voxelGridImg, v, uvec4(cell | (terrainShift << 2u) | (sceneShift << 5u)));
}
