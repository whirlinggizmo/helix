# FogMode3d

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/FogMode3d.hx`](../src/helix/render/FogMode3d.hx), `import helix.render.FogMode3d;`

Specifies how fog thickens with distance from the camera.

- `FogMode3d.Linear`: From zero at `Fog3d.near` to all fog at `Fog3d.far`: three.js's Fog.
- `FogMode3d.Exponential`: 1 - e^-(density × distance)²: three.js's FogExp2.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Linear, Exponential): what Std.string, interpolation and trace show.
