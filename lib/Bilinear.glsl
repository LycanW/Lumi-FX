#ifndef LIB_BILINEAR_GLSL
#define LIB_BILINEAR_GLSL

// Corner order: (0,0), (1,0), (0,1), (1,1).
ivec2 bilinearCorner(int index) {
    return ivec2(index & 1, index >> 1);
}

// Sparse filters evaluate only accepted corners. Keep the fade before the y weight.
float bilinearTapWeight(vec2 f, ivec2 corner, float fade) {
    vec2 axis = mix(1.0 - f, f, vec2(corner));
    return fade * axis.x * axis.y;
}

vec4 bilinearWeights(vec2 f) {
    return vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y),
                (1.0 - f.x) * f.y, f.x * f.y);
}

// Clamp in tile space before adding the atlas offset.
void fetchBilinearCorners(sampler2D tex, ivec2 base, ivec2 origin, ivec2 size,
                          out vec4 t00, out vec4 t10, out vec4 t01, out vec4 t11) {
    ivec2 last = size - 1;
    t00 = texelFetch(tex, origin + clamp(base + bilinearCorner(0), ivec2(0), last), 0);
    t10 = texelFetch(tex, origin + clamp(base + bilinearCorner(1), ivec2(0), last), 0);
    t01 = texelFetch(tex, origin + clamp(base + bilinearCorner(2), ivec2(0), last), 0);
    t11 = texelFetch(tex, origin + clamp(base + bilinearCorner(3), ivec2(0), last), 0);
}

// Integer positions are texel centres.
vec4 sampleBilinearRect(sampler2D tex, vec2 pos, ivec2 origin, ivec2 size) {
    ivec2 base = ivec2(floor(pos));
    vec2 f = pos - vec2(base);
    vec4 t00, t10, t01, t11;
    fetchBilinearCorners(tex, base, origin, size, t00, t10, t01, t11);
    return mix(mix(t00, t10, f.x), mix(t01, t11, f.x), f.y);
}

#endif
