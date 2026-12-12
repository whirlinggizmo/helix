# B2CustomFilterCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2CustomFilterCallbackFcn.hx`](../src/helix/box2d/B2CustomFilterCallbackFcn.hx), `import helix.box2d.B2CustomFilterCallbackFcn;`

A callback that decides whether two shapes collide. Box2D calls it when two shapes' bounding boxes begin to overlap and one of them has custom filtering enabled in its `B2ShapeDef`. It may also be called for awake dynamic bodies and sensors. Natively it can be called from a worker thread, so it must not modify the world.

- `shapeIdA`: The first shape.
- `shapeIdB`: The second shape.
- `context`: The value the application provided with the callback, returned as it was.
- returns: False to disable the collision between the shapes, true to allow it.

An alias of `(shapeIdA:B2ShapeId, shapeIdB:B2ShapeId, context:Dynamic) -> Bool`.
