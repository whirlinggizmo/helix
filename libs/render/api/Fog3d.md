# Fog3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Fog3d.hx`](../src/helix/render/Fog3d.hx), `import helix.render.Fog3d;`

Represents fog: what is drawn fades toward a color with its distance from the camera.

A `Batch3d` draws through its `fog`, read at each `begin`; a material opts out with `Material3d.fog`, the batch draws with `Batch3d.fogged`. The background isn't fogged.

```haxe
var mist = new Fog3d(0xffa0b0c0);
mist.near = 10;
mist.far = 60;
batch.fog = mist;
```

```haxe
function new(color:Int)
var color:Int
var mode:FogMode3d
var near:Float
var far:Float
var density(default, set):Float
```

- `new`: Creates linear fog of a color.
  - `color`: The color, as 0xAARRGGBB; its alpha is ignored.
- `color`: Gets or sets the color it fades to.
- `mode`: Gets or sets how it thickens: Linear until set.
- `near`: Gets or sets where linear fog starts, in world units from the camera: 1 until set.
- `far`: Gets or sets where linear fog is whole, in world units from the camera: 1000 until set.
- `density`: Gets or sets how thick exponential fog is, per world unit: 0.00025 until set, as three.js's FogExp2. Below 0 is clamped to 0.
