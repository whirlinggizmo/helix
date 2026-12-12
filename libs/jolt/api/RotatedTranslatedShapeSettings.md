# RotatedTranslatedShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/RotatedTranslatedShapeSettings.hx`](../src/helix/jolt/RotatedTranslatedShapeSettings.hx), `import helix.jolt.RotatedTranslatedShapeSettings;`, extends `ShapeSettings`

Represents what a moved and turned shape is built from: another shape, away from its body's origin.

```haxe
function new(inPosition:Vec3, inRotation:Quat, inShape:Shape)
var mPosition:Vec3
var mRotation:Quat
```

- `new`: Creates the settings.
  - `inPosition`: Where the shape is, from the body's origin, in meters.
  - `inRotation`: How the shape is turned.
  - `inShape`: The shape.
- `mPosition`: Gets or sets where the shape is, from the body's origin, in meters.
- `mRotation`: Gets or sets how the shape is turned.
