# ScaledShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ScaledShape.hx`](../src/helix/jolt/ScaledShape.hx), `import helix.jolt.ScaledShape;`, extends `Shape`

Represents another shape scaled.

```haxe
function new(inShape:Shape, inScale:Vec3)
function GetScale(?out:Vec3):Vec3
```

- `new`: Creates a scaled shape, referencing the shape it scales.
  - `inShape`: The shape.
  - `inScale`: The scale along each axis. A sphere or capsule scales by the same amount along every axis.
- `GetScale`: Returns the scale.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The scale along each axis.
