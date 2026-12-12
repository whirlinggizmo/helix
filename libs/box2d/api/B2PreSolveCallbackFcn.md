# B2PreSolveCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2PreSolveCallbackFcn.hx`](../src/helix/box2d/B2PreSolveCallbackFcn.hx), `import helix.box2d.B2PreSolveCallbackFcn;`

A callback that inspects a contact manifold before it proceeds to the solver. Box2D calls it after a contact's manifold is updated, for a shape that has pre-solve events enabled, on an awake dynamic body. It is not called for sensors. Natively it can be called from a worker thread, so it must not modify the world. It may change the manifold, such as its normal, and setting the manifold's `pointCount` to 0 disables the collision. The manifold's impulses are not reliable here.

- `shapeIdA`: The first shape.
- `shapeIdB`: The second shape.
- `manifold`: The contact manifold, which the callback may modify.
- `context`: The value the application provided with the callback, returned as it was.

An alias of `(shapeIdA:B2ShapeId, shapeIdB:B2ShapeId, manifold:B2Manifold, context:Dynamic) -> Void`.
