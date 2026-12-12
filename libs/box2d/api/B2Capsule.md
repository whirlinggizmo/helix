# B2Capsule

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Capsule.hx`](../src/helix/box2d/B2Capsule.hx), `import helix.box2d.B2Capsule;`

A solid capsule can be viewed as two semicircles connected by a rectangle.

```haxe
function new(?center1:B2Vec2, ?center2:B2Vec2, ?radius:Float = 0.)
var center1:B2Vec2
var center2:B2Vec2
var radius:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `center1`: Optional. Local center of the first semicircle.
  - `center2`: Optional. Local center of the second semicircle.
  - `radius`: Optional. The radius of the semicircles.
- `center1`: Local center of the first semicircle.
- `center2`: Local center of the second semicircle.
- `radius`: The radius of the semicircles.
