# ShapeCastResult

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ShapeCastResult.hx`](../src/helix/jolt/ShapeCastResult.hx), `import helix.jolt.ShapeCastResult;`, extends `CollideShapeResult`

Represents a shape cast's hit: where the swept shape first touches a body.

```haxe
function new()
var mFraction:Float
var mIsBackFaceHit:Bool
```

- `new`: Creates an empty result.
- `mFraction`: Gets or sets how far along the cast the hit is, 0 to 1.
- `mIsBackFaceHit`: Gets or sets a value indicating whether a face was hit from behind.
