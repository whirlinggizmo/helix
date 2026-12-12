# B2DistanceOutput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2DistanceOutput.hx`](../src/helix/box2d/B2DistanceOutput.hx), `import helix.box2d.B2DistanceOutput;`

The output of `b2ComputeShapeDistance`. Box2D populates it.

```haxe
function new()
var pointA:B2Vec2
var pointB:B2Vec2
var normal:B2Vec2
var distance:Float
var iterations:Int
var simplexCount:Int
```

- `new`: Creates one, its fields zero.
- `pointA`: Closest point on shapeA, in shape A's frame.
- `pointB`: Closest point on shapeB, in shape A's frame.
- `normal`: A to B normal in shape A's frame. Invalid if distance is zero.
- `distance`: The final distance, zero if overlapped.
- `iterations`: Number of GJK iterations used.
- `simplexCount`: The number of simplexes stored in the simplex array.
