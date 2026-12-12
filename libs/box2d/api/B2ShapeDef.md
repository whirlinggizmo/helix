# B2ShapeDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ShapeDef.hx`](../src/helix/box2d/B2ShapeDef.hx), `import helix.box2d.B2ShapeDef;`

Everything required to create a shape on a body, such as with `b2CreateCircleShape`. The definition can be reused for more shapes.

```haxe
function new()
var userData:Dynamic
var material:B2SurfaceMaterial
var density:Float
var filter:B2Filter
var enableCustomFiltering:Bool
var isSensor:Bool
var enableSensorEvents:Bool
var enableContactEvents:Bool
var enableHitEvents:Bool
var enablePreSolveEvents:Bool
var invokeContactCreation:Bool
var updateBodyMass:Bool
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultShapeDef()` returns. The structs it contains are created with it.
- `userData`: Any Haxe value the application stores with the shape, returned as set. Defaults to null.
- `material`: The surface material of the shape. Defaults to a friction of 0.6 and zero for the rest.
- `density`: The density of the shape's interior, usually in kilograms per square meter. Defaults to 1.
- `filter`: Which shapes this shape collides with, and which queries detect it. Defaults to category 1, colliding with all categories, in group 0.
- `enableCustomFiltering`: Whether the world's custom filter callback is queried about contacts of this shape. One of the two shapes involved requires it. See `b2World_SetCustomFilterCallback`. Defaults to false.
- `isSensor`: Whether the shape is a sensor. A sensor reports overlaps and never causes a collision response. A fast sensor may miss overlaps, so use a ray or shape cast for those. A sensor with density still adds to the body's mass. Defaults to false.
  _Note that a sensor reports events only when `enableSensorEvents` is true on it and on the shape it overlaps._
- `enableSensorEvents`: Whether sensor events are reported for this shape, whether it is a sensor or not. Both shapes involved require it. Defaults to false, even for sensors.
- `enableContactEvents`: Whether begin and end touch events are reported for this shape. Only applies to kinematic and dynamic bodies, and is ignored for sensors. One of the two shapes involved requires it. Defaults to false.
- `enableHitEvents`: Whether hit events are reported for this shape. Only applies to kinematic and dynamic bodies, and is ignored for sensors. One of the two shapes involved requires it. Defaults to false.
- `enablePreSolveEvents`: Whether the world's pre-solve callback is called for contacts of this shape. Only applies to dynamic bodies, and is ignored for sensors. It is expensive. Defaults to false.
- `invokeContactCreation`: Whether the new shape looks for collisions at the next step. Setting it to false speeds up creating many static shapes. Ignored for dynamic and kinematic shapes, which always look. Defaults to true.
- `updateBodyMass`: Whether the body's mass is recomputed when the shape is created. When false, call `b2Body_UpdateMassFromShapes` or `b2Body_SetMassData` before stepping the world. Defaults to true.
