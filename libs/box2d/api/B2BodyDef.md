# B2BodyDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2BodyDef.hx`](../src/helix/box2d/B2BodyDef.hx), `import helix.box2d.B2BodyDef;`

Everything required to create a body with `b2CreateBody`. The definition can be reused for more bodies. Shapes are added to a body after it's created.

```haxe
function new()
var type:B2BodyType
var position:B2Pos
var rotation:B2Rot
var linearVelocity:B2Vec2
var angularVelocity:Float
var linearDamping:Float
var angularDamping:Float
var gravityScale:Float
var sleepThreshold:Float
var safetyFactor:Float
var name:String
var userData:Dynamic
var motionLocks:B2MotionLocks
var enableSleep:Bool
var isAwake:Bool
var isBullet:Bool
var isEnabled:Bool
var allowFastRotation:Bool
var enableContactRecycling:Bool
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultBodyDef()` returns. The structs it contains are created with it.
- `type`: How the body moves: static, kinematic or dynamic. Defaults to `b2_staticBody`.
- `position`: The body's starting position in the world, in length units. Create the body here, since creating it at the origin and moving it afterward nearly doubles the cost. Defaults to the origin.
- `rotation`: The body's starting rotation. Create one from an angle with `b2MakeRot`. Defaults to the rotation that doesn't turn anything.
- `linearVelocity`: The starting velocity of the body's origin, in meters per second. Defaults to zero.
- `angularVelocity`: The starting angular velocity, in radians per second. Defaults to 0.
- `linearDamping`: Slows the body's linear velocity over time. 0 or more. A large value causes the effect to depend on the time step, and any damping causes objects to move as if floating. Defaults to 0.
- `angularDamping`: Slows the body's angular velocity over time. 0 or more. A large value causes the effect to depend on the time step. Defaults to 0.
- `gravityScale`: Scales the gravity applied to this body. Non-dimensional. Defaults to 1.
- `sleepThreshold`: The speed below which the body may fall asleep, in meters per second. Defaults to 0.05 meters per second.
- `safetyFactor`: How far the body may move in one step, as a fraction of the distance that risks tunneling, before it receives continuous collision. Non-dimensional, recommended 0.01 to 0.5. Defaults to 0.5, for high performance with low tunneling risk.
- `name`: An optional name for debugging, up to `B2_NAME_LENGTH` characters. Defaults to null.
- `userData`: Any Haxe value the application stores with the body, returned as set. Defaults to null.
- `motionLocks`: The movement the body is locked out of. A locked direction may be solved more softly. Defaults to unlocked in every direction.
- `enableSleep`: Whether the body may fall asleep. Set it to false for a body that must never sleep. Defaults to true.
- `isAwake`: Whether the body starts awake. Defaults to true.
- `isBullet`: Whether this dynamic body is a fast object that receives continuous collision against dynamic and kinematic bodies, but not against other bullets. Use it sparingly, as it doesn't guarantee a hit when both bodies are fast. Defaults to false.
- `isEnabled`: Whether the body is enabled. A disabled body doesn't move or collide. Defaults to true.
- `allowFastRotation`: Whether the body may exceed the rotation speed limit. Use it only for round objects such as wheels. Defaults to false.
- `enableContactRecycling`: Whether the body's contacts are recycled between steps. Recycling improves performance but may cause ghost collisions, so disable it for characters. Defaults to true.
