# B2Polygon

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Polygon.hx`](../src/helix/box2d/B2Polygon.hx), `import helix.box2d.B2Polygon;`

A solid convex polygon with at most `B2_MAX_POLYGON_VERTICES` vertices, optionally rounded by a radius.

```haxe
function new()
var vertices:Array<B2Vec2>
var normals:Array<B2Vec2>
var centroid:B2Vec2
var radius:Float
var count:Int
```

- `new`: Creates one, its fields zero.
- `vertices`: The vertices, from index 0 up to `count`.
- `normals`: The outward unit normals of the sides, from index 0 up to `count`. Side `i` extends from vertex `i` to the next.
- `centroid`: The centroid of the polygon.
- `radius`: The radius that rounds the corners, in length units. 0 for sharp corners.
- `count`: The number of vertices.
