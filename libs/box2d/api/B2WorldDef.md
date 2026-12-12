# B2WorldDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2WorldDef.hx`](../src/helix/box2d/B2WorldDef.hx), `import helix.box2d.B2WorldDef;`

Everything required to create a world with `b2CreateWorld`.

```haxe
function new()
var gravity:B2Vec2
var restitutionThreshold:Float
var restitutionIterations:Int
var enableRestitutionPropagation:Bool
var hitEventThreshold:Float
var contactHertz:Float
var contactDampingRatio:Float
var contactSpeed:Float
var maximumLinearSpeed:Float
var frictionCallback:B2FrictionCallbackFcn
var restitutionCallback:B2RestitutionCallbackFcn
var enableSleep:Bool
var enableContinuous:Bool
var workerCount:Int
var userData:Dynamic
var capacity:B2Capacity
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultWorldDef()` returns. The structs it contains are created with it.
- `gravity`: The gravity, in meters per second squared. Box2D doesn't have an up direction. Defaults to (0, -10).
- `restitutionThreshold`: The approach speed, in meters per second, above which collisions bounce. Defaults to 1 meter per second.
- `restitutionIterations`: The number of iterations of the restitution solver. More iterations can mean less box spinning. Defaults to 2.
- `enableRestitutionPropagation`: Whether the restitution solver propagates through whole contact chains. Experimental and expensive. Defaults to false.
- `hitEventThreshold`: The approach speed, in meters per second, above which a hit event is reported. Defaults to 1 meter per second.
- `contactHertz`: The contact stiffness, in cycles per second. Raising it recovers from overlap faster but may add jitter. Defaults to 30.
- `contactDampingRatio`: The contact damping ratio, non-dimensional. Lowering it recovers from overlap faster, with a more energetic result. Defaults to 10.
- `contactSpeed`: The most speed, in meters per second, at which overlap is resolved. It caps the recovery speed only, which the hertz and damping ratio also set. Defaults to 3 meters per second.
- `maximumLinearSpeed`: The most speed a body may have, in meters per second. Defaults to 400 meters per second.
- `frictionCallback`: An optional function that mixes the friction of two touching shapes. Defaults to null, which mixes as the square root of the two coefficients multiplied.
- `restitutionCallback`: An optional function that mixes the restitution of two touching shapes. Defaults to null, which mixes as the larger of the two coefficients.
- `enableSleep`: Whether bodies may fall asleep, which improves performance. Defaults to true.
- `enableContinuous`: Whether continuous collision is used to stop fast bodies from tunneling. Defaults to true.
- `workerCount`: The number of workers for multithreading. Natively, a count above 1 uses Box2D's own threads, and 0 or 1 uses one thread. The count is limited to Box2D's maximum number of workers. Defaults to 0.
  _Note that in a page the module uses one worker, whatever the count._
- `userData`: Any Haxe value the application stores with the world, returned as set. Defaults to null.
- `capacity`: Expected counts that allow Box2D to reserve memory when the world is created. Defaults to zero for all of them, which doesn't reserve any memory.
