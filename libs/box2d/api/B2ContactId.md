# B2ContactId

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactId.hx`](../src/helix/box2d/B2ContactId.hx), `import helix.box2d.B2ContactId;`

References a contact. An application treats it as an opaque handle: it retains it, passes it back to Box2D and compares ids with `B2_ID_EQUALS`, never `==`. Its fields are Box2D's own and an application doesn't read or set them. A new one is the null id until Box2D populates it.

```haxe
function new()
var index1:Int
var world0:Int
var padding:Int
var generation:Int
```

- `new`: Creates one, its fields zero.
- `index1`: Box2D's index of the object plus one. Opaque to an application.
- `world0`: Box2D's index of the world the object belongs to. Opaque to an application.
- `padding`: Box2D's padding field. Opaque to an application.
- `generation`: Box2D's reuse counter that distinguishes objects sharing an index. Opaque to an application.
