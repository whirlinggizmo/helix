# B2WorldId

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2WorldId.hx`](../src/helix/box2d/B2WorldId.hx), `import helix.box2d.B2WorldId;`

References a world. An application treats it as an opaque handle: it retains it and passes it back to Box2D. A new one is the null id until Box2D populates it.

Two world ids are compared by `index1` and `generation` together, as in Box2D's C, never with `==`, which compares references. `B2_ID_EQUALS` accepts the other ids alone, since a world id doesn't have `world0`. The fields are Box2D's own, and an application doesn't set them.

```haxe
function new()
var index1:Int
var generation:Int
```

- `new`: Creates one, its fields zero.
- `index1`: Box2D's index of the world plus one. Opaque to an application.
- `generation`: Box2D's reuse counter that distinguishes objects sharing an index. Opaque to an application.
