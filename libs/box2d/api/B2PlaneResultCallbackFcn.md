# B2PlaneResultCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2PlaneResultCallbackFcn.hx`](../src/helix/box2d/B2PlaneResultCallbackFcn.hx), `import helix.box2d.B2PlaneResultCallbackFcn;`

A callback for `b2World_CollideMover`. Box2D calls it for each collision plane it detects between the mover and a shape.

- `shapeId`: The shape the mover collides with.
- `plane`: The collision plane and point, relative to the query's origin. Box2D reuses it after the callback returns, so an application copies what it retains.
- `context`: The value the application provided to `b2World_CollideMover`, returned as it was.
- returns: True to go on gathering planes, false to stop.

An alias of `(shapeId:B2ShapeId, plane:B2PlaneResult, context:Dynamic) -> Bool`.
