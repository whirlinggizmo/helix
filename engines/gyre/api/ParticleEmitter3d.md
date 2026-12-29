# ParticleEmitter3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ParticleEmitter3d.hx`](../src/helix/gyre/ParticleEmitter3d.hx), `import helix.gyre.ParticleEmitter3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents many small particles moved by the engine: sparks, dust, smoke.

One emitter is created for a kind of effect and burst wherever the effect happens, so 50 death bursts are one emitter and one draw. Particles are moved in the world, not with the emitter. An emitter follows its `Node3d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

Each particle is a soft round dot facing the camera, or a picture of `imageHandle`. Its place, its velocity, its lifetime, its color at birth and what is drawn at random for it are fixed when it is emitted, and the other values, as `size`, `gravity` and `endColor`, apply to every particle alive. The particles of one emitter aren't sorted among themselves. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again.

```haxe
function new(capacity:Int)
var capacity(default, null):Int
var particleCount(default, null):Int
var state(default, null):PlayState
var particlesPerSecond(default, set):Float
var minLifetime(default, set):Float
var maxLifetime(default, set):Float
var minSpeed:Float
var maxSpeed:Float
var spread(default, set):Float
var gravity:Float
var drag(default, set):Float
var size(default, set):Float
var endScale(default, set):Float
var sizeVariation(default, set):Float
var angleVariation(default, set):Float
var stretchSeconds(default, set):Float
var color:Int
var endColor:Int
var fadeIn(default, set):Float
var imageHandle(default, set):ResourceHandle<ImageData>
var columnCount(default, set):Int
var rowCount(default, set):Int
var firstFrame(default, set):Int
var frameCount(default, set):Null<Int>
var frameOrder:ParticleFrameOrder
var lit(default, set):Bool
var blend:BlendMode
function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void
function advance(seconds:Float):Void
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
- `state`: Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `particlesPerSecond`. A burst is emitted in every state.
- `particlesPerSecond`: Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are emitted by `burst` alone.
  The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter leaves a trail.
- `minLifetime`: Gets or sets the least a particle lasts, in seconds, 0 or more, clamped. 1 by default. Each particle lasts a time between the least and the most, as they are set when it is emitted.
- `maxLifetime`: Gets or sets the most a particle lasts, in seconds, 0 or more, clamped. 1 by default. A maximum under `minLifetime` is read as `minLifetime`.
- `minSpeed`: Gets or sets the minimum speed a particle starts at, in world units a second. 1 by default.
- `maxSpeed`: Gets or sets the maximum speed a particle starts at, in world units a second. 2 by default. A maximum under `minSpeed` is read as `minSpeed`.
- `spread`: Gets or sets the width of the cone that particles start in, in radians around the emitter's up direction, from 0 to π, clamped. π/4 by default. At π, particles are emitted in every direction.
- `gravity`: Gets or sets the acceleration on y, in world units a second squared. 0 by default. At -9.8, particles fall as they would on Earth, where a world unit is a meter.
- `drag`: Gets or sets how much the air slows a particle, 0 or more, clamped. 0 by default, so it doesn't slow. After a second at 1, a particle has about a third of its speed left, and at 2 about a seventh.
- `size`: Gets or sets a particle's size, in world units, 0 or more, clamped. 0.1 by default. It is a picture's width, whose height follows its proportions.
- `endScale`: Gets or sets a particle's size at the end of its life, as a share of `size`, 0 or more, clamped. 1 by default, so it doesn't change. At 0 it shrinks away. A particle's size changes evenly over its lifetime.
- `sizeVariation`: Gets or sets how much the particles' sizes differ, as a share of `size`, from 0 to 1, clamped. 0 by default. At 0.5, a particle is between a half and one and a half times `size`.
- `angleVariation`: Gets or sets how far a particle's picture is turned at random, in radians to either side of upright, from 0 to π, clamped. 0 by default. Ignored while `stretchSeconds` is more than 0.
- `stretchSeconds`: Gets or sets how much of its motion a particle is stretched along, in seconds, 0 or more, clamped. 0 by default. At more than 0, a picture's top points the way the particle moves on the screen, and it is longer by the way it moves in that time.
- `color`: Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default.
- `endColor`: Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's lifetime. A transparent white by default, so particles fade out.
- `fadeIn`: Gets or sets the share of its life a particle fades in over, from 0 to 1, clamped. 0 by default, so it starts at its whole color. Its color is blended toward `endColor` over the rest of its life.
- `imageHandle`: Gets or sets the image the particles' pictures are in, or `ResourceHandle.none` for a soft round dot, which is the default. The emitter retains it. The particles aren't drawn while it loads, and are magenta squares after its load failed.
- `columnCount`: Gets or sets how many pictures of one size the image has across, 1 or more, clamped. 1 by default.
- `rowCount`: Gets or sets how many pictures of one size the image has down, 1 or more, clamped. 1 by default.
- `firstFrame`: Gets or sets the first of the pictures the particles have, counted from 0 at the top left along each row. 0 by default. Clamped to the image's pictures. An image that packs several effects is used by an emitter for each, with a range of its own.
- `frameCount`: Gets or sets how many pictures the particles have, from `firstFrame` on, 1 or more, clamped to the rest of the image's. Null, the default, is all the rest.
- `frameOrder`: Gets or sets which of the range's pictures a particle has. `OverLifetime` by default.
- `lit`: Gets or sets a value indicating whether the particles are lit by the scene's lights. False by default, so a particle is drawn at its own color. When true, its color is multiplied by the light at its middle, as a puff has it: the whole of the hemisphere lights, and half of what each other light adds to a surface facing it. It is never brighter than its own color, and shadows don't fall on it.
- `blend`: Gets or sets how particles are combined with what's behind them. `Add` by default, so that crossing particles glow.
  Particles blended by `Alpha` are drawn with the surfaces blended by alpha, back to front by the middle of the emitter's particles. `Opaque` particles are squares of their color, drawn before the blended surfaces.
- `burst`: Emits particles at once, at a point in the world, in every state. An emitter of bursts alone has a `particlesPerSecond` of 0.
  - `count`: The count of particles to emit. A count past `capacity` emits `capacity` particles.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `color`: Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst.

  The particles start in the cone around the emitter's up direction, as those emitted while playing do.
- `advance`: Moves the emitter and its particles on at once, as if a time had passed with the emitter where it is: smoke has risen as a scene starts. Paused, it isn't moved on.
  - `seconds`: The time, in seconds. Ignored when it isn't more than 0.
- `play`: Starts emitting at `particlesPerSecond`. The particles alive continue.
- `pause`: Pauses the particles where they are.
- `resume`: Continues a paused emitter.
- `stop`: Stops emitting and removes the particles alive. A burst after it is emitted and moves.
