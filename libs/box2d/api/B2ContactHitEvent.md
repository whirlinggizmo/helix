# B2ContactHitEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactHitEvent.hx`](../src/helix/box2d/B2ContactHitEvent.hx), `import helix.box2d.B2ContactHitEvent;`

Reports two shapes that collided faster than the world's hit event threshold. It may be reported for a speculative contact that has a confirmed impulse.

```haxe
function new()
var shapeIdA:B2ShapeId
var shapeIdB:B2ShapeId
var contactId:B2ContactId
var point:B2Pos
var normal:B2Vec2
var approachSpeed:Float
```

- `new`: Creates one, its fields zero.
- `shapeIdA`: The id of the first shape.
- `shapeIdB`: The id of the second shape.
- `contactId`: The id of the contact. The contact may have been destroyed, so check it with `b2Contact_IsValid`.
- `point`: The point where the shapes hit, midway between the two surfaces. It may be a speculative point where the shapes weren't touching at the start of the step. It is rebuilt after the step, so when both bodies move it may trail the impact by up to one step of motion.
- `normal`: The unit normal, pointing from shape A to shape B.
- `approachSpeed`: The speed at which the shapes approach, always positive, usually in meters per second.
