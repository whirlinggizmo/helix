# B2FrictionCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2FrictionCallbackFcn.hx`](../src/helix/box2d/B2FrictionCallbackFcn.hx), `import helix.box2d.B2FrictionCallbackFcn;`

A callback that mixes the friction of two touching shapes into one coefficient. Box2D calls it for each contact when it is set on the world, instead of its own mixing. It doesn't have a context value because Box2D may call it from a worker thread. It must not modify Box2D's state or the application's.

- `frictionA`: The friction coefficient of the first shape.
- `userMaterialIdA`: The user material id of the first shape's material.
- `frictionB`: The friction coefficient of the second shape.
- `userMaterialIdB`: The user material id of the second shape's material.
- returns: The mixed friction coefficient the contact uses.

An alias of `(frictionA:Float, userMaterialIdA:haxe.Int64, frictionB:Float, userMaterialIdB:haxe.Int64) -> Float`.
