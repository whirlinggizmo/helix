# B2ManifoldPoint

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ManifoldPoint.hx`](../src/helix/box2d/B2ManifoldPoint.hx), `import helix.box2d.B2ManifoldPoint;`

One contact point of a manifold. Box2D populates it.

```haxe
function new()
var anchorA:B2Vec2
var anchorB:B2Vec2
var separation:Float
var normalImpulse:Float
var tangentImpulse:Float
var totalNormalImpulse:Float
var normalVelocity:Float
var baseSeparation:Float
var id:Int
var persisted:Bool
```

- `new`: Creates one, its fields zero.
- `anchorA`: The contact point relative to body A's center of mass, in world orientation. Add it to `b2Body_GetWorldCenter` of body A to obtain the world point.
- `anchorB`: The contact point relative to body B's center of mass, in world orientation.
- `separation`: The separation of the contact point, in length units. Negative when the shapes penetrate.
- `normalImpulse`: The impulse along the manifold normal.
- `tangentImpulse`: The friction impulse.
- `totalNormalImpulse`: The whole normal impulse applied across sub-steps and restitution. A positive value marks a speculative point that was involved in the step.
- `normalVelocity`: The relative velocity along the normal before the solve. Negative when the shapes approach. It is reliable only when hit events are enabled.
- `baseSeparation`: The separation Box2D retains to recycle the contact, in length units.
- `id`: Identifies the contact point between the two shapes.
- `persisted`: Whether the contact point existed in the previous step.
