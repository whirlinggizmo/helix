# ParticleEmitter2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ParticleEmitter2d.hx`](../src/helix/gyre/ParticleEmitter2d.hx), `import helix.gyre.ParticleEmitter2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents many small particles moved by the engine in a 2D layer: sparks, dust, smoke.

One emitter is created for a kind of effect and burst wherever the effect happens, so 50 hits' sparks are one emitter. Particles are moved in the layer, not with the emitter: a particle emitted before the emitter moves or turns stays on its own path. An emitter follows its `Node2d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

Each particle is a soft round dot, or the emitter's image, `size` units wide and unturned in the layer. Its place, its velocity, its lifetime and its color at birth are fixed when it is emitted, and `size`, `endScale`, `gravity` and `endColor` apply to every particle alive. The particles are drawn at the emitter's place in the layer's order, the oldest first, and multiplied by the emitter's opacity and its parents'. Particles of an image next to sprites of that image and blend in the draw order are drawn in one draw with them. A particle outside the camera's view isn't drawn. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again. `SceneLayer2d.pick` doesn't return an emitter.

The emitter uses its image's resource while the image is assigned, and the use ends when the emitter is disposed. While its image loads, the particles move and aren't drawn. After the image's load failed, each particle is a magenta square.

```haxe
function new(capacity:Int, ?imageHandle:ResourceHandle<ImageData>)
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
var size(default, set):Float
var endScale(default, set):Float
var color:Int
var endColor:Int
var blend:BlendMode
var imageHandle(default, set):ResourceHandle<ImageData>
function burst(count:Int, x:Float, y:Float, ?color:Int):Void
function play():Void
function pause():Void
function resume():Void
function stop():Void
```

- `new`: Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward on the screen at 50 to 100 units a second.
  - `capacity`: The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one emitted past the capacity.
  - `imageHandle`: Optional. The image each particle draws. Without an image, each particle is a soft round dot.

  Each 2D emitter's random numbers are seeded by the count of 2D emitters created before it, so an application emits the same particles on every target and in every run.
- `capacity`: Gets the maximum count of particles alive at once.
- `particleCount`: Gets the count of particles alive.
- `state`: Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `particlesPerSecond`. A burst is emitted in every state.
- `particlesPerSecond`: Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are emitted by `burst` alone.
  The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter leaves a trail.
- `minLifetime`: Gets or sets the least a particle lasts, in seconds, 0 or more, clamped. 1 by default. Each particle lasts a time between the least and the most, as they are set when it is emitted.
- `maxLifetime`: Gets or sets the most a particle lasts, in seconds, 0 or more, clamped. 1 by default. A maximum under `minLifetime` is read as `minLifetime`.
- `minSpeed`: Gets or sets the minimum speed a particle starts at, in the layer's units a second. 50 by default. Unchanged by the node's scale.
- `maxSpeed`: Gets or sets the maximum speed a particle starts at, in the layer's units a second. 100 by default. A maximum under `minSpeed` is read as `minSpeed`.
- `spread`: Gets or sets the angle particles start within on either side of the emitter's up direction, in radians, from 0 to π, clamped. π/4 by default. At π, particles are emitted in every direction.
  The up direction is the node's local -y axis through its world transform: upward on the screen for an unturned emitter, turned with the node and its parents, and mirrored by a negative scale on y.
- `gravity`: Gets or sets the acceleration on the layer's y, in units a second squared, downward when positive. 0 by default. At 980, particles fall as they would on Earth, where 100 units are a meter.
- `size`: Gets or sets a particle's width, in the layer's units, 0 or more, clamped. 6 by default. Unchanged by the node's scale, and multiplied by the camera's zoom as drawn.
  A particle of an image is as high as the image's proportions retain; a soft round dot is as high as it is wide.
- `endScale`: Gets or sets a particle's size at the end of its life, as a share of `size`, 0 or more, clamped. 1 by default, so it doesn't change. At 0 it shrinks away. A particle's size changes evenly over its lifetime.
- `color`: Gets or sets a particle's color when emitted, `0xAARRGGBB`, which its image is multiplied by. White by default.
- `endColor`: Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's lifetime. A transparent white by default, so particles fade out.
- `blend`: Gets or sets how particles are combined with what's drawn before them. `Add` by default, so that crossing particles glow. `Opaque` particles are squares of their color, or of their image's colors without its alpha.
- `imageHandle`: Gets or sets the image each particle draws, whole, or `ResourceHandle.none` for a soft round dot. The emitter retains it.
- `burst`: Emits particles at once, at a point in the layer, in every state. An emitter of bursts alone has a `particlesPerSecond` of 0.
  - `count`: The count of particles to emit. A count past `capacity` emits `capacity` particles.
  - `x`: The point's x, in the layer's units.
  - `y`: The point's y, in the layer's units.
  - `color`: Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst.

  The particles start within `spread` of the emitter's up direction as its transform sets it, as those emitted while playing do.
- `play`: Starts emitting at `particlesPerSecond`. The particles alive continue.
- `pause`: Pauses the particles where they are.
- `resume`: Continues a paused emitter.
- `stop`: Stops emitting and removes the particles alive. A burst after the stop is emitted and moves.
