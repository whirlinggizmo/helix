# B2ContactBeginTouchEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactBeginTouchEvent.hx`](../src/helix/box2d/B2ContactBeginTouchEvent.hx), `import helix.box2d.B2ContactBeginTouchEvent;`

Reports that two shapes began touching.

```haxe
function new()
var shapeIdA:B2ShapeId
var shapeIdB:B2ShapeId
var contactId:B2ContactId
```

- `new`: Creates one, its fields zero.
- `shapeIdA`: The id of the first shape.
- `shapeIdB`: The id of the second shape.
- `contactId`: The id of the contact. It is transient, as Box2D may destroy the contact when the world is modified or stepped. Check it with `b2Contact_IsValid` before use.
