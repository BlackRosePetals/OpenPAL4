# Android PTank device compatibility

An Android report identifies `HBP-AL00` with Vulkan renderer `Maleoon 910`
and a native crash in `libbishenggpucompiler_v200.so` compiling the instanced
particle pipeline. For Android only, that exact renderer and either
`HBP-AL00` or `HUAWEI HBP-AL00` model disable `SupportsParticleInstances()`.
The existing particle draw preparation expands the same sprites into ordinary
triangle vertices. Other Android models, renderer strings and non-Android
platforms retain instancing. The model property is read once per process and
the per-renderer decision is cached. A missing property does not match.

`game/tests/vulkan/effect_draw_test.cpp` checks the pure matching policy,
including near matches and other platforms. Its existing GPU readback compares
expanded and instanced rendering; run it on a suitable desktop Vulkan test
device. Neither contract substitutes for testing the reported device and
driver. The workaround changes submission path, not requested particle count,
materials or quality; visual and performance effects still require device
validation.
