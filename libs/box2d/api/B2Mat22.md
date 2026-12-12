# B2Mat22

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Mat22.hx`](../src/helix/box2d/B2Mat22.hx), `import helix.box2d.B2Mat22;`

A 2-by-2 matrix stored as two column vectors.

```haxe
function new(?cx:B2Vec2, ?cy:B2Vec2)
var cx:B2Vec2
var cy:B2Vec2
```

- `new`: Creates one, as C's initializer lists its fields.
  - `cx`: Optional. The first column. A zero vector when omitted.
  - `cy`: Optional. The second column. A zero vector when omitted.
- `cx`: The first column.
- `cy`: The second column.
