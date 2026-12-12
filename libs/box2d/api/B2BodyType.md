# B2BodyType

[Back to the library](README.md)

*abstract* in [`libs/box2d/src/helix/box2d/B2BodyType.hx`](../src/helix/box2d/B2BodyType.hx), `import helix.box2d.B2BodyType;`

The body simulation type.

- `B2BodyType.b2_staticBody`: Zero mass, zero velocity, may be manually moved.
- `B2BodyType.b2_kinematicBody`: Zero mass, velocity set by user, moved by solver.
- `B2BodyType.b2_dynamicBody`: Positive mass, velocity determined by forces, moved by solver.
- `B2BodyType.b2_bodyTypeCount`: Number of body types.
