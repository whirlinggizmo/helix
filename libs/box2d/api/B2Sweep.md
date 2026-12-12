# B2Sweep

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Sweep.hx`](../src/helix/box2d/B2Sweep.hx), `import helix.box2d.B2Sweep;`

Describes the motion of a body or shape for a time of impact computation. The body moves linearly from its starting to its ending center of mass and rotation.

```haxe
function new()
var localCenter:B2Vec2
var c1:B2Vec2
var c2:B2Vec2
var q1:B2Rot
var q2:B2Rot
```

- `new`: Creates one, its fields zero.
- `localCenter`: The center of mass in the body's frame.
- `c1`: The center of mass in the world at the start.
- `c2`: The center of mass in the world at the end.
- `q1`: The rotation in the world at the start.
- `q2`: The rotation in the world at the end.
