# ToneMapping

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/ToneMapping.hx`](../src/helix/render/ToneMapping.hx), `import helix.render.ToneMapping;`

Specifies how linear light, which can exceed 1, is mapped into the 0 to 1 an sRGB target stores, after the exposure.

`Renderer.toneMapping` stores the one in use: `Batch3d`'s lit shaders apply it to color drawn straight into an sRGB target, and `PostProcess.draw` when it resolves a linear frame. The curves are three.js's, by the same names.

- `ToneMapping.None`: Not exposed or mapped: clamped to 1.
- `ToneMapping.Linear`: Exposed, then clamped to 1.
- `ToneMapping.Reinhard`: Reinhard's curve: x / (1 + x).
- `ToneMapping.Cineon`: The Cineon film curve, as three.js has it.
- `ToneMapping.Aces`: ACES's filmic fit: more contrast, highlights desaturated.
- `ToneMapping.AgX`: AgX: highlights rolled toward white without shifting their hue.
- `ToneMapping.Neutral`: Khronos PBR Neutral: colors unchanged up to near 1, highlights rolled off.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, Linear): what Std.string, interpolation and trace show.
