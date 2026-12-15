// Bits 0..2 are scene flags. Empty cells pack inclusive xyz min/max
// in bits 3..14. Bit 15 selects brick units instead of voxel units.
// A zero box at the origin is equivalent to a single voxel step.
ivec3 voxelNodeExit(ivec3 cell, ivec3 stepPos, uint descriptor) {
    if (descriptor < 256u) return cell + stepPos;
    ivec3 endpoint = ivec3((uvec3(descriptor) >> uvec3(ivec3(3, 5, 7) + stepPos * 6)) & 3u);
    int scale = int(descriptor >> 15u) * 2;
    return (cell & ~((4 << scale) - 1)) + ((endpoint + stepPos) << scale);
}

ivec3 voxelInsideNode(ivec3 cell, ivec3 stepPos, ivec3 nodeExit, vec3 pos) {
    ivec3 inside = nodeExit - stepPos;
    return clamp(ivec3(floor(pos)), min(cell, inside), max(cell, inside));
}
