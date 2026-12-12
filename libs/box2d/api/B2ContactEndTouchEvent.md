# B2ContactEndTouchEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactEndTouchEvent.hx`](../src/helix/box2d/B2ContactEndTouchEvent.hx), `import helix.box2d.B2ContactEndTouchEvent;`

Reports that two shapes stopped touching. It is also reported when a contact created before the last step is destroyed by an action such as setting a body's transform, destroying a body or shape, or changing a filter or a body type.

```haxe
function new()
var shapeIdA:B2ShapeId
var shapeIdB:B2ShapeId
var contactId:B2ContactId
```

- `new`: Creates one, its fields zero.
- `shapeIdA`: The id of the first shape. The shape may have been destroyed, so check it with `b2Shape_IsValid`.
- `shapeIdB`: The id of the second shape. The shape may have been destroyed, so check it with `b2Shape_IsValid`.
- `contactId`: The id of the contact. The contact may have been destroyed, so check it with `b2Contact_IsValid`.
