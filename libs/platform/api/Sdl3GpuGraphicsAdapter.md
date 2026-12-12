# Sdl3GpuGraphicsAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/graphics/sdl3gpu/Sdl3GpuGraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/sdl3gpu/Sdl3GpuGraphicsAdapter.hx), `import helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on SDL_GPU, natively: Vulkan, Direct3D 12 or Metal.

SDL selects the graphics API for the system; the environment variable SDL_GPU_DRIVER chooses another. Programs originate from a `ShaderSource`'s SDL_GPU stages (`ShaderSource.sdlGpu`).

```haxe
function new()
function createShader(source:ShaderSource):Int
function dispose():Void
```

- `new`: Creates the GPU device and claims the window, which must already exist.
  - throws `String`: SDL cannot create the device or claim the window.
