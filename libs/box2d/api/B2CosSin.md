# B2CosSin

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2CosSin.hx`](../src/helix/box2d/B2CosSin.hx), `import helix.box2d.B2CosSin;`

A cosine and sine pair. Box2D computes it with its own implementation, designed to return the same result on every platform.

```haxe
function new(?cosine:Float = 0., ?sine:Float = 0.)
var cosine:Float
var sine:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `cosine`: Optional. The cosine. Zero when omitted.
  - `sine`: Optional. The sine. Zero when omitted.
- `cosine`: The cosine.
- `sine`: The sine.
