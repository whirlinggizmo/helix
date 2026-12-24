# ParticleEmitter3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ParticleEmitter3d.hx`](../src/helix/gyre/ParticleEmitter3d.hx), `import helix.gyre.ParticleEmitter3d;`, extends `Node3d`

Represents many small particles moved by the engine: sparks, dust, smoke.

One emitter is created for a kind of effect and burst wherever the effect happens, so 50 death bursts are one emitter and one draw. Particles are moved in the world, not with the emitter. An emitter follows its `Node3d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

Each particle is a soft round dot facing the camera. Its place, its velocity, its lifetime and its color at birth are fixed when it is emitted, and `size`, `endScale`, `gravity` and `endColor` apply to every particle alive. The particles of one emitter aren't sorted among themselves. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again.

```haxe
function new(capacity:Int)
var capacity(default, null):Int
var particleCount(default, null):Int
var state(default, null):PlayState
var rate(default, set):Float
var minLifetime(default, set):Float
var maxLifetime(default, set):Float
var minSpeed:Float
var maxSpeed:Float
var spread(default, set):Float
var gravity:Float
var size(default, set):Float
var endScale(default, set):Float
var color:Int
var endColor:Int
var blend:BlendMode
function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void
function play():Void
function pause():Void
function resume():Void
function stop():Void
```

- `new`: Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward at 1 to 2 world units a second.
  - `capacity`: The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one emitted past the capacity.

  Each emitter's random numbers are seeded by the count of emitters created before it, so an application emits the same particles on every target and in every run.
- `capacity`: Gets the maximum count of particles alive at once.
- `particleCount`: Gets the count of particles alive.
- `state`: Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `rate`. A burst is emitted in every state.
- `rate`: Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are emitted by `burst` alone.
  The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter leaves a trail.
- `minLifetime`: Gets or sets the least a particle lasts, in seconds, 0 or more, clamped. 1 by default. Each particle lasts a time between the least and the most, as they are set when it is emitted.
- `maxLifetime`: Gets or sets the most a particle lasts, in seconds, 0 or more, clamped. 1 by default. A maximum under `minLifetime` is read as `minLifetime`.
- `minSpeed`: Gets or sets the minimum speed a particle starts at, in world units a second. 1 by default.
- `maxSpeed`: Gets or sets the maximum speed a particle starts at, in world units a second. 2 by default. A maximum under `minSpeed` is read as `minSpeed`.
- `spread`: Gets or sets the width of the cone that particles start in, in radians around the emitter's up direction, from 0 to π, clamped. π/4 by default. At π, particles are emitted in every direction.
- `gravity`: Gets or sets the acceleration on y, in world units a second squared. 0 by default. At -9.8, particles fall as they would on Earth, where a world unit is a meter.
- `size`: Gets or sets a particle's size, in world units, 0 or more, clamped. 0.1 by default.
- `endScale`: Gets or sets a particle's size at the end of its life, as a share of `size`, 0 or more, clamped. 1 by default, so it doesn't change. At 0 it shrinks away. A particle's size changes evenly over its lifetime.
- `color`: Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default.
- `endColor`: Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's lifetime. A transparent white by default, so particles fade out.
- `blend`: Gets or sets how particles are combined with what's behind them. `Add` by default, so that crossing particles glow.
  Particles blended by `Alpha` are drawn with the surfaces blended by alpha, back to front by the middle of the emitter's particles. `Opaque` particles are squares of their color, drawn before the blended surfaces.
- `burst`: Emits particles at once, at a point in the world, in every state. An emitter of bursts alone has a `rate` of 0.
  - `count`: The count of particles to emit. A count past `capacity` emits `capacity` particles.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `color`: Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst.

  The particles start in the cone around the emitter's up direction, as the rate's particles do.
- `play`: Starts emitting at `rate`. The particles alive continue.
- `pause`: Pauses the particles where they are.
- `resume`: Continues a paused emitter.
- `stop`: Stops emitting and removes the particles alive. A burst after it is emitted and moves.
