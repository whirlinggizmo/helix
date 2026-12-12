# B2FilterJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2FilterJointDef.hx`](../src/helix/box2d/B2FilterJointDef.hx), `import helix.box2d.B2FilterJointDef;`

Stops two specific bodies from colliding with each other.

```haxe
function new()
var base:B2JointDef
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultFilterJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
