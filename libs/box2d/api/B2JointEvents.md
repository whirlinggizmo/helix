# B2JointEvents

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2JointEvents.hx`](../src/helix/box2d/B2JointEvents.hx), `import helix.box2d.B2JointEvents;`

Represents the joint events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a joint invalidates them.

```haxe
function new()
var jointEvents:Array<B2JointEvent>
var count:Int
```

- `new`: Creates one, its fields zero.
- `jointEvents`: The joint events, from index 0 up to `count`. The array may be longer when it is reused.
- `count`: The number of joint events.
