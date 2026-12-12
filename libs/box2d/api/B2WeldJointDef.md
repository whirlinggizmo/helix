# B2WeldJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2WeldJointDef.hx`](../src/helix/box2d/B2WeldJointDef.hx), `import helix.box2d.B2WeldJointDef;`

Connects two bodies together rigidly, or with some flex when the stiffness is set.

```haxe
function new()
var base:B2JointDef
var linearHertz:Float
var angularHertz:Float
var linearDampingRatio:Float
var angularDampingRatio:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultWeldJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `linearHertz`: The linear stiffness, in cycles per second. 0 is the maximum stiffness. Defaults to 0.
- `angularHertz`: The angular stiffness, in cycles per second. 0 is the maximum stiffness. Defaults to 0.
- `linearDampingRatio`: The linear damping ratio, non-dimensional. 1 is critical damping. Defaults to 0.
- `angularDampingRatio`: The angular damping ratio, non-dimensional. 1 is critical damping. Defaults to 0.
