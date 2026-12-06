# Lumi-FX

Shared shader core for [**Lumithos**](https://github.com/LycanW/Lumithos-shader) (hybrid path-traced) and [**Luminuet**](https://github.com/LycanW/Luminuet-shader) (high-speed raster + voxel global reflections) Minecraft Iris shader packs.

## Ecosystem
- [**Lumithos**](https://github.com/LycanW/Lumithos-shader) — real-time hybrid path-tracing shader pack.
- [**Luminuet**](https://github.com/LycanW/Luminuet-shader) — high-frame-rate raster + Voxel Global Reflections (VGR) shader pack.
- [**Lumi-FX**](https://github.com/LycanW/Lumi-FX) — shared voxel scene capture, atmosphere, volumetric clouds, water optics, LabPBR materials, FSR 3.1 TAAU, and camera pipeline.

## Mounting & Host Contract
Mount this repository as a Git submodule at `shaders/fx/` in a host shader pack:

```bash
git submodule add https://github.com/LycanW/Lumi-FX.git shaders/fx
```

The host shader pack must provide:
- `/lib/Config.glsl` — feature flags, buffer format directives, and tuning constants
- `/lib/Resources.glsl` — standard Iris uniforms, samplers, G-Buffer packing, coordinate helpers, and voxel scene resources
- `/lib/ShadowVertex.glsl` — host shadow vertex inputs for terrain capture
- `/lib/SceneVoxelization.glsl` — includes the FX voxel writer after any host emitter declarations

Hosts define `VOXEL_SCENE_ACTIVE` when terrain capture is needed and `VOXEL_EMITTER_LIST` when they also maintain the PT emitter list. Hosts still own buffer allocation and pass scheduling.

Internal FX includes use `/fx/...` paths. The host's dimension-entry generator selects host passes over same-named FX passes when writing the Iris entry points.

## License
Licensed under the [GNU General Public License v3.0](LICENSE).
