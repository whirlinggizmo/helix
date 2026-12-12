# PlaneShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/PlaneShape.hx`](../src/helix/jolt/PlaneShape.hx), `import helix.jolt.PlaneShape;`, extends `Shape`

Represents a plane, solid below it, for the ground of a static body.

```haxe
function new(inPlane:Plane, ?inHalfExtent:Float = 1000.)
```

- `new`: Creates the shape.
  - `inPlane`: The plane.
  - `inHalfExtent`: Optional. Half the size of the square of the plane used for the broad phase, in meters; defaults to 1000.
