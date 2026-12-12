# B2OverlapResultCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2OverlapResultCallbackFcn.hx`](../src/helix/box2d/B2OverlapResultCallbackFcn.hx), `import helix.box2d.B2OverlapResultCallbackFcn;`

A callback for overlap queries. Box2D calls it for each shape the query detects.

- `shapeId`: The shape detected.
- `context`: The value the application provided to the query call, returned as it was.
- returns: True to continue the query, false to stop it.

An alias of `(shapeId:B2ShapeId, context:Dynamic) -> Bool`.
