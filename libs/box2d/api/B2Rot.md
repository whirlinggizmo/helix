# B2Rot

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Rot.hx`](../src/helix/box2d/B2Rot.hx), `import helix.box2d.B2Rot;`

A 2D rotation stored as its cosine and sine, like a unit complex number. Create one from an angle with `b2MakeRot`.

```haxe
function new(?c:Float = 1., ?s:Float = 0.)
var c:Float
var s:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `c`: Optional. The cosine; 1 when omitted.
  - `s`: Optional. The sine; 0 when omitted. Both omitted, the rotation doesn't turn anything.
- `c`: The cosine of the angle.
- `s`: The sine of the angle.
