# B2SensorEndTouchEvent

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SensorEndTouchEvent.hx`](../src/helix/box2d/B2SensorEndTouchEvent.hx), `import helix.box2d.B2SensorEndTouchEvent;`

Reports that a shape stopped overlapping a sensor shape. It is also reported when something other than movement ends the overlap: setting a body's transform, destroying a body or shape, or changing a filter. It is reported too when the sensor is destroyed, so check the ids with `b2Shape_IsValid`.

```haxe
function new()
var sensorShapeId:B2ShapeId
var visitorShapeId:B2ShapeId
```

- `new`: Creates one, its fields zero.
- `sensorShapeId`: The id of the sensor shape. The shape may have been destroyed, so check it with `b2Shape_IsValid`.
- `visitorShapeId`: The id of the shape that stopped overlapping the sensor shape. The shape may have been destroyed, so check it with `b2Shape_IsValid`.
