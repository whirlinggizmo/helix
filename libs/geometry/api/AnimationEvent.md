# AnimationEvent

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/AnimationEvent.hx`](../src/helix/geometry/AnimationEvent.hx), `import helix.geometry.AnimationEvent;`

Represents a named moment of an animation: an attack's moment of striking, a footstep. A player of the animation reports it as its time passes it.

```haxe
function new(time:Float, name:String)
final time:Float
final name:String
```

- `new`: Creates an event.
  - `time`: The moment, in seconds from the animation's start.
  - `name`: Its name.
- `time`: Gets the moment, in seconds from the animation's start.
- `name`: Gets its name.
