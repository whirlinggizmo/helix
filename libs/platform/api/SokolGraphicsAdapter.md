# SokolGraphicsAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/graphics/sokol/SokolGraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/sokol/SokolGraphicsAdapter.hx), `import helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on sokol_gfx, natively, drawing with GL 4.1 in the window's context.

Programs originate from a `ShaderSource`'s GLSL 410, each uniform block a uniform of its struct type there, whose members the adapter sets by their types from the reflection (sokol_gfx's own uniform layout can't contain a struct's padding).

```haxe
function new()
function createShader(source:ShaderSource):Int
function dispose():Void
```

- `new`: Creates the adapter, setting up sokol_gfx in the window's GL context, which must already exist.
