# B2CastResultCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2CastResultCallbackFcn.hx`](../src/helix/box2d/B2CastResultCallbackFcn.hx), `import helix.box2d.B2CastResultCallbackFcn;`

A callback for ray and shape casts. Box2D calls it for each shape the cast detects. The return value controls how the cast proceeds: -1 ignores this shape and continues, 0 terminates the cast, the fraction clips the ray to that point (use it to locate the closest hit), and 1 continues without clipping. A shape cast that starts overlapping a shape reports a fraction of 0 and a zero normal.

- `shapeId`: The shape hit by the cast.
- `point`: The point where the cast first meets the shape, in world coordinates.
- `normal`: The unit normal of the shape at that point. Zero for a shape cast that starts overlapping.
- `fraction`: How far along the cast the hit is, from 0 to 1. Zero for a shape cast that starts overlapping.
- `context`: The value the application provided to the cast call, returned as it was.
- returns: -1 to ignore the shape, 0 to stop, the fraction to clip the ray, or 1 to continue.

An alias of `(shapeId:B2ShapeId, point:B2Pos, normal:B2Vec2, fraction:Float, context:Dynamic) -> Float`.
