# SdlGpuStages

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/SdlGpuStages.hx`](../src/helix/platform/SdlGpuStages.hx), `import helix.platform.SdlGpuStages;`

Represents a program in SDL_GPU's dialects, laid out as SDL_GPU binds them.

- `spirv:ShaderStages`: SPIR-V for Vulkan, each stage base64-encoded.
- `msl:ShaderStages`: MSL for Metal, entry points main0.
- `hlsl:ShaderStages`: HLSL for Direct3D 12, shader model 5.1, entry points main.
