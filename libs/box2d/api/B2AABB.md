# B2AABB

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2AABB.hx`](../src/helix/box2d/B2AABB.hx), `import helix.box2d.B2AABB;`

An axis-aligned bounding box, in world units (meters by default).

```haxe
function new(?lowerBound:B2Vec2, ?upperBound:B2Vec2)
var lowerBound:B2Vec2
var upperBound:B2Vec2
```

- `new`: Creates one, as C's initializer lists its fields.
  - `lowerBound`: Optional. The lower corner. A zero vector when omitted.
  - `upperBound`: Optional. The upper corner. A zero vector when omitted.
- `lowerBound`: The corner with the smallest x and y.
- `upperBound`: The corner with the largest x and y.
