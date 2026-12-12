# CompoundShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CompoundShapeSettings.hx`](../src/helix/jolt/CompoundShapeSettings.hx), `import helix.jolt.CompoundShapeSettings;`, extends `ShapeSettings`

Represents what a compound shape is built from: shapes combined, each moved and turned.

```haxe
function AddShape(inPosition:Vec3, inRotation:Quat, inShape:Shape, ?inUserData:Int = 0):Void
```

- `AddShape`: Adds a shape.
  - `inPosition`: Where the part is, from the compound's origin, in meters.
  - `inRotation`: How the part is turned.
  - `inShape`: The part.
  - `inUserData`: Optional. A number the part stores for the application; defaults to 0.
