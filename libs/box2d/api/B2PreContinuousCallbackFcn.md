# B2PreContinuousCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2PreContinuousCallbackFcn.hx`](../src/helix/box2d/B2PreContinuousCallbackFcn.hx), `import helix.box2d.B2PreContinuousCallbackFcn;`

A callback that can skip a continuous collision event. Box2D calls it when a time of impact event is computed for a shape that has pre-solve events enabled, on an awake dynamic body. It is not called for sensors. Natively it can be called from a worker thread, so it must not modify the world. Only a point and normal are provided because the contact's manifold may not exist yet or may be stale.

- `shapeIdA`: The first shape.
- `shapeIdB`: The second shape.
- `point`: The point of the event, in world coordinates.
- `normal`: The unit normal of the event.
- `context`: The value the application provided with the callback, returned as it was.
- returns: False to skip the time of impact event, true to retain it.

An alias of `(shapeIdA:B2ShapeId, shapeIdB:B2ShapeId, point:B2Pos, normal:B2Vec2, context:Dynamic) -> Bool`.
