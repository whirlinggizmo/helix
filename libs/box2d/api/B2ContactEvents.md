# B2ContactEvents

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ContactEvents.hx`](../src/helix/box2d/B2ContactEvents.hx), `import helix.box2d.B2ContactEvents;`

Represents the contact events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body or a shape can invalidate them.

```haxe
function new()
var beginEvents:Array<B2ContactBeginTouchEvent>
var endEvents:Array<B2ContactEndTouchEvent>
var hitEvents:Array<B2ContactHitEvent>
var beginCount:Int
var endCount:Int
var hitCount:Int
```

- `new`: Creates one, its fields zero.
- `beginEvents`: The begin touch events, from index 0 up to `beginCount`. The array may be longer when it is reused.
- `endEvents`: The end touch events, from index 0 up to `endCount`. The array may be longer when it is reused.
- `hitEvents`: The hit events, from index 0 up to `hitCount`. The array may be longer when it is reused.
- `beginCount`: The number of begin touch events.
- `endCount`: The number of end touch events.
- `hitCount`: The number of hit events.
