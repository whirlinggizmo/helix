# B2ShapeProxy

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ShapeProxy.hx`](../src/helix/box2d/B2ShapeProxy.hx), `import helix.box2d.B2ShapeProxy;`

A convex cloud of points, with a radius, that stands for a shape in the distance, cast and time of impact functions.

```haxe
function new()
var points:Array<B2Vec2>
var count:Int
var radius:Float
```

- `new`: Creates one, its fields zero.
- `points`: The points, from index 0 up to `count`.
- `count`: The number of points. Must be greater than 0.
- `radius`: The radius around the points, in length units. May be 0.
