# EnvironmentMap3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/EnvironmentMap3d.hx`](../src/helix/render/EnvironmentMap3d.hx), `import helix.render.EnvironmentMap3d;`

Represents an environment map on the GPU: the irradiance, prefiltered cube and background cube a finished `EnvironmentBake3d` produced.

`Renderer.createEnvironmentMap` creates one; an `Environment3d` lights by it (`setMap`) and displays it behind everything (`setBackground`, `Batch3d.drawBackground`), and a `Material3d` may name one of its own. The application frees it with `dispose`.

```haxe
final irradiance:Array<Float>
function dispose():Void
```

- `irradiance`: Gets the irradiance: 9 spherical-harmonic coefficients, red, green and blue each (27 floats), over π, in linear light.
- `dispose`: Frees its cubes on the GPU, after the frame being recorded when it contains a draw with them. A second call doesn't do anything.
