# B2SensorEvents

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SensorEvents.hx`](../src/helix/box2d/B2SensorEvents.hx), `import helix.box2d.B2SensorEvents;`

Represents the sensor events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body or a shape can invalidate them.

```haxe
function new()
var beginEvents:Array<B2SensorBeginTouchEvent>
var endEvents:Array<B2SensorEndTouchEvent>
var beginCount:Int
var endCount:Int
```

- `new`: Creates one, its fields zero.
- `beginEvents`: The sensor begin touch events, from index 0 up to `beginCount`. The array may be longer when it is reused.
- `endEvents`: The sensor end touch events, from index 0 up to `endCount`. The array may be longer when it is reused.
- `beginCount`: The number of sensor begin touch events.
- `endCount`: The number of sensor end touch events.
