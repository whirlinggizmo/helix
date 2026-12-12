# ConvexShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ConvexShape.hx`](../src/helix/jolt/ConvexShape.hx), `import helix.jolt.ConvexShape;`, extends `Shape`

Represents a convex shape: a box, sphere, capsule, cylinder or hull. Its mass originates from its volume and its density: at the default density of 1000 kilograms a cubic meter, a box of 1 meter weighs 1000 kilograms.

```haxe
function GetDensity():Float
function SetDensity(inDensity:Float):Void
```

- `GetDensity`: Returns the shape's density.
  - returns: The density, in kilograms a cubic meter.
- `SetDensity`: Sets the shape's density, for bodies created from the shape after.
  - `inDensity`: The density, in kilograms a cubic meter. Defaults to 1000.
