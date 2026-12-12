# B2Transform

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Transform.hx`](../src/helix/box2d/B2Transform.hx), `import helix.box2d.B2Transform;`

A 2D rigid transform, a rotation and a translation.

```haxe
function new(?p:B2Vec2, ?q:B2Rot)
var p:B2Vec2
var q:B2Rot
```

- `new`: Creates one, as C's initializer lists its fields.
  - `p`: Optional. The translation. A zero vector when omitted.
  - `q`: Optional. The rotation. When omitted, the rotation that doesn't turn anything (`b2Rot_identity`).
- `p`: The translation, in length units.
- `q`: The rotation.
