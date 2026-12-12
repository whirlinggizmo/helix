# B2JointEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2JointEvent.hx`](../src/helix/box2d/B2JointEvent.hx), `import helix.box2d.B2JointEvent;`

Reports an awake joint whose force or torque exceeds its threshold. The force and torque themselves are not reported.

```haxe
function new()
var jointId:B2JointId
var userData:Dynamic
```

- `new`: Creates one, its fields zero.
- `jointId`: The id of the joint.
- `userData`: The `userData` of the joint, returned as set.
