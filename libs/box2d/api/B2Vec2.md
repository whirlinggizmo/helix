# B2Vec2

[Back to the library](README.md)

*abstract* in [`libs/box2d/src/helix/box2d/B2Vec2.hx`](../src/helix/box2d/B2Vec2.hx), `import helix.box2d.B2Vec2;`

Represents Box2D's `b2Vec2`: a point, a direction, a velocity or a size. Wraps helix-math's `Vector2`, whose fields and methods it also has, and is passed as a `Vector2` without a copy.

Box2D reads each component as a 32-bit float, so a value set here is rounded to the nearest 32-bit float as Box2D reads it.

_Note that a `B2Vec2` is assigned by reference, where C copies a `b2Vec2`. A function returning one accepts an optional `out` that receives the result, and creates a new `B2Vec2` when `out` is omitted._
