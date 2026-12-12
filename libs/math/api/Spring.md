# Spring

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Spring.hx`](../src/helix/math/Spring.hx), `import helix.math.Spring;`

Represents a value that follows a target as a damped spring does: the value speeds up, slows as it nears the target, and stops at the target without moving past (Unity's SmoothDamp).

```haxe
var zoom = new Spring(1);
zoom.update(target, .25, dt);
camera.zoom = zoom.value;
```

```haxe
function new(?value:Float = 0.)
var value:Float
var velocity:Float
function update(target:Float, time:Float, dt:Float):Float
```

- `new`: Creates a spring at rest.
  - `value`: Optional. The value the spring starts at; defaults to 0.
- `value`: Gets or sets the value.
- `velocity`: Gets or sets how fast the value is changing, per second.
- `update`: Moves the value toward a target over a time step, the same at any frame rate.
  - `target`: The target.
  - `time`: About how long the value requires to reach the target, in seconds: the value closes 3/5 of the gap in that time from rest, and 9/10 in twice that time. 0 or less places the value at the target.
  - `dt`: The time step, in seconds.
  - returns: The value.

  With a time step of 0 or less, the value and the velocity remain unchanged. A value that would pass the target stops at the target.
