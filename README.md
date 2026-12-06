# Lumi-FX

Shared shader core for the **Lumithos** (path-traced) and **Luminuet** (pure-raster) Minecraft Iris shaderpacks.

## Mounting & Host Contract
Mount this repository as a Git submodule at `shaders/fx/` in a host shaderpack.

The host shaderpack must provide:
- `/lib/Config.glsl` — feature flags, buffer format directives, and tuning constants
- `/lib/Resources.glsl` — standard Iris uniforms, samplers, G-Buffer packing, and coordinate helpers

All internal includes inside `Lumi-FX` use `/fx/...` paths so Iris resolves them directly with zero copy step.
Host packs may override any pass in `shaders/fx/program/passes/` by placing a same-named file in `shaders/program/passes/`.
