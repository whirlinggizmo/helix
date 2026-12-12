# B2BodyEvents

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2BodyEvents.hx`](../src/helix/box2d/B2BodyEvents.hx), `import helix.box2d.B2BodyEvents;`

Represents the body events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body invalidates them.

```haxe
function new()
var moveEvents:Array<B2BodyMoveEvent>
var moveCount:Int
```

- `new`: Creates one, its fields zero.
- `moveEvents`: The move events, from index 0 up to `moveCount`. The array may be longer when it is reused.
- `moveCount`: The number of move events.
