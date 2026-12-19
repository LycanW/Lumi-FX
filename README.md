# Lumi-FX

Shared shader core for [**Lumithos**](https://github.com/LycanW/Lumithos-shader) (hybrid path-traced) and [**Luminuet**](https://github.com/LycanW/Luminuet-shader) (high-speed raster + voxel global reflections) Minecraft Iris shader packs.

## Ecosystem
- [**Lumithos**](https://github.com/LycanW/Lumithos-shader) — real-time hybrid path-tracing shader pack.
- [**Luminuet**](https://github.com/LycanW/Luminuet-shader) — high-frame-rate raster + Voxel Global Reflections (VGR) shader pack.
- [**Lumi-FX**](https://github.com/LycanW/Lumi-FX) — shared voxel scene capture, atmosphere, volumetric clouds, water optics, LabPBR materials, FSR 3.1 TAAU, and camera pipeline.

## Standalone math

Include `/fx/lib/Math.glsl` for scalar and vector helpers, interpolation, bilinear weights, and orthonormal bases. It depends only on GLSL built-ins. Keep all inputs explicit so the same file works outside Iris.

- `saturate` clamps a float or floating-point vector to [0, 1]. `minOf` and `maxOf` reduce a `vec2`, `vec3`, or `vec4` to a scalar.
- `inverseLerp(a, b, x)` returns the fraction along an interval. `remap(vec2(a, b), vec2(c, d), x)` maps that fraction into another interval. Both allow reversed ranges and extrapolation. The source endpoints must differ.
- `rotate2D(v, angle)` takes radians. A positive quarter turn maps +X to +Y.
- Use GLSL `smoothstep(0.0, 1.0, f)` for a clamped cubic fade. `quinticFade(f)` evaluates the fifth-degree polynomial on a fractional `vec2` without clamping.
- Use `bilinearWeights(f)` for all four corners, `bilinearTapWeight(f, corner)` for one corner, or `bilinearAxisWeights(f, corner)` for the two factors. Callers apply their own edge fade.

`/fx/lib/Bilinear.glsl` supplies `bilinearCorner(i)` in weight order, texture reads and atlas bounds. `/fx/lib/Common.glsl` supplies `luma(rgb)` with Rec. 709 weights. Both files include the math helpers.

## Integration

Lumithos and Luminuet each track a copy of the FX source in `shaders/fx/`. Each pack can use its own revision. A regular clone or an extracted source ZIP includes the matching files.

To integrate FX in another pack, copy `lib/`, `program/`, `textures/`, `.gitattributes` and `LICENSE` into `shaders/fx/`. Preserve the directory structure so shader includes and texture paths resolve.

The host shader pack must provide:
- `/lib/Config.glsl` — feature flags, buffer format directives, and tuning constants
- `/lib/Resources.glsl` — standard Iris uniforms, samplers, G-Buffer packing, coordinate helpers, and voxel scene resources
- `/lib/ShadowVertex.glsl` — host shadow vertex inputs for terrain capture
- `/lib/SceneVoxelization.glsl` — includes the FX voxel writer after any host emitter declarations

Hosts define `VOXEL_SCENE_ACTIVE` when terrain capture is needed and `VOXEL_EMITTER_LIST` when they also maintain the PT emitter list. With `VOXEL_EMITTER_LIST` enabled, the host supplies `EMISSIVE_VOXEL_FLAG` and `registerEmissiveVoxel(uint slot, ivec3 voxel)` before including the writer. Hosts own buffer allocation and pass scheduling.

Include `/fx/lib/SurfaceLighting.glsl` for `secondaryHitLighting`. Geometry-only callers can include `/fx/lib/VoxelTraceHit.glsl` directly.

Both packs instantiate `lib/VoxelRayTraversal.glsl` for voxel reflections. The host supplies the function name through `VOXEL_TRACE_FUNCTION` and, when terrain group culling is enabled, its cell bounds through `VOXEL_TRACE_CELL_BOUNDS(cell, slot)`. The FX traversal handles voxel stepping, cube and triangle hits, cutouts, and transmission.

`lib/VoxelTraceHit.glsl` resolves the winning material and shades the hit with the direct and bounce lighting supplied by the host. Both terrain water fragment passes use `lib/TranslucentVoxelTrace.glsl` to resolve shading data from a 24-byte full-precision hit record. They define `LUMI_READONLY_REFLECTION_GEOMETRY` before including host resources. `lib/VoxelSceneAccess.glsl` supplies the access qualifier for both hosts' geometry buffers.

`lib/WaterSurface.glsl` supplies wave sampling, boundary optics, and sky reflections to both packs. `lib/AirSideWaterSurface.glsl` shades above-water surfaces using the host's `traceAirSideWaterReflection` function. The host selects the SSR and voxel fallback order and returns incoming radiance plus the unresolved fraction of the ray. Overworld sky visibility fades in from 0.70 to 0.98 surface skylight. Only the unresolved fraction retains the underlying water colour. For optically thick water, the host supplies local light through `waterLocalLighting` using Luminuet's LPV or Lumithos's radiance cache.

Luminuet also passes a `lib/VoxelReflectionRecord.glsl` record from opaque traversal to a later shading pass. Lumithos uses `VOXEL_TRACE_KEEP_HIT_SAMPLE` in its opaque path to reuse the material sample in the same pass.

Both packs use `lib/ScreenReflectionTrace.glsl` for projected ray traversal and depth, plane, and normal validation. Current-frame passes use the Hi-Z depth pyramid. Passes that validate the sampled opaque hit against the previous frame define `LUMI_SSR_SAMPLE_DEPTH` around the include. The host selects the color source and the order in which SSR and voxel reflections are tried.

Internal FX includes use `/fx/...` paths. The host's dimension-entry generator selects host passes over same-named FX passes when writing the Iris entry points.

## License
Licensed under the [GNU General Public License v3.0](LICENSE).
