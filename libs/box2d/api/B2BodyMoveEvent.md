# B2BodyMoveEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2BodyMoveEvent.hx`](../src/helix/box2d/B2BodyMoveEvent.hx), `import helix.box2d.B2BodyMoveEvent;`

Reports a body that moved in the simulation, with its new transform. It is not reported for a body the application moved. It is an efficient way to update the application's own objects, as only the bodies that moved are listed. With sleeping disabled, every dynamic and kinematic body is reported each step.

```haxe
function new()
var userData:Dynamic
var transform:B2WorldTransform
var bodyId:B2BodyId
var fellAsleep:Bool
```

- `new`: Creates one, its fields zero.
- `userData`: The `userData` of the body, returned as set.
- `transform`: The new transform of the body, in the world.
- `bodyId`: The id of the body that moved.
- `fellAsleep`: Whether the body fell asleep in this step. A body that didn't can be treated as awake.
