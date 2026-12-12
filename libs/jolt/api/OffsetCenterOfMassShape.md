# OffsetCenterOfMassShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/OffsetCenterOfMassShape.hx`](../src/helix/jolt/OffsetCenterOfMassShape.hx), `import helix.jolt.OffsetCenterOfMassShape;`, extends `Shape`

Represents another shape with its center of mass moved: a car's, low, so it doesn't roll.

```haxe
function new(inShape:Shape, inOffset:Vec3)
```

- `new`: Creates the shape, referencing the shape it changes.
  - `inShape`: The shape.
  - `inOffset`: How far the center of mass moves, in meters.
