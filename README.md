# Lumi-FX

Shared shader core for [**Lumithos**](https://github.com/LycanW/Lumithos-shader) (hybrid path-traced) and [**Luminuet**](https://github.com/LycanW/Luminuet-shader) (high-speed raster + voxel global reflections) Minecraft Iris shader packs.

## Ecosystem
- [**Lumithos**](https://github.com/LycanW/Lumithos-shader) — real-time hybrid path-tracing shader pack.
- [**Luminuet**](https://github.com/LycanW/Luminuet-shader) — high-frame-rate raster + Voxel Global Reflections (VGR) shader pack.
- [**Lumi-FX**](https://github.com/LycanW/Lumi-FX) — shared atmosphere, volumetric clouds, water optics, LabPBR materials, FSR 3.1 TAAU, and camera pipeline.

## Mounting & Host Contract
Mount this repository as a Git submodule at `shaders/fx/` in a host shader pack:

```bash
git submodule add https://github.com/LycanW/Lumi-FX.git shaders/fx
```

The host shader pack must provide:
- `/lib/Config.glsl` — feature flags, buffer format directives, and tuning constants
- `/lib/Resources.glsl` — standard Iris uniforms, samplers, G-Buffer packing, and coordinate helpers

All internal includes inside `Lumi-FX` use `/fx/...` paths so Iris resolves them directly with zero copy step.
Host packs may override any pass in `shaders/fx/program/passes/` by placing a same-named file in `shaders/program/passes/`.

## License
Licensed under the [GNU General Public License v3.0](LICENSE).
