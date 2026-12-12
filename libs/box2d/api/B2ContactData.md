# B2ContactData

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactData.hx`](../src/helix/box2d/B2ContactData.hx), `import helix.box2d.B2ContactData;`

The data of a contact between two shapes. By convention the manifold normal points from shape A to shape B. Box2D populates it, as `b2Shape_GetContactData` and `b2Body_GetContactData` return it.

```haxe
function new()
var contactId:B2ContactId
var shapeIdA:B2ShapeId
var shapeIdB:B2ShapeId
var manifold:B2Manifold
```

- `new`: Creates one, its fields zero.
- `contactId`: The id of the contact. The application may retain it to follow a contact across steps, but it can become orphaned, so check it with `b2Contact_IsValid` before use.
- `shapeIdA`: The id of the first shape.
- `shapeIdB`: The id of the second shape.
- `manifold`: A copy of the contact's manifold.
