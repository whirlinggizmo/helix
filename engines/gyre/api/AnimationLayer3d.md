# AnimationLayer3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimationLayer3d.hx`](../src/helix/gyre/AnimationLayer3d.hx), `import helix.gyre.AnimationLayer3d;`

Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. A layer follows its model's `Node3d.processMode`: while the scene is paused, the layer of a pausable model is stopped where it is, and its state is still `Playing`. A layer advances while its model is in one of the current scene's layers (`Scene.layers`), by the game's seconds, or by the real seconds when the model's mode is `Always`.

```haxe
var bone(default, null):String
var animationName(default, null):String
var state(default, null):PlayState
var time(default, set):Float
var speed(default, set):Float
var weight(default, set):Float
var onComplete:String -> Void
function play(animationName:String, ?blendSeconds:Float = 0.2, ?loop:Bool = true):Bool
function setBone(bone:String, ?blendSeconds:Float = 0.2):Bool
function pause():Void
function resume():Void
function stop(?blendSeconds:Float = 0.2):Void
```

- `bone`: Gets the name of the bone the layer starts at, or null for a layer that poses every bone, such as `Model3d.base`. It is changed by `setBone`.
- `animationName`: Gets the name of the animation playing, or null when the layer is stopped.
- `state`: Gets the layer's state.
- `time`: Gets or sets the time in the animation, in seconds, from 0 to the animation's length, clamped.
- `speed`: Gets or sets how fast the animation plays. 1 by default. At 0 the animation is stopped where it is. A negative speed is clamped to 0.
- `weight`: Gets or sets how strongly the layer's pose replaces the pose of the layers before it, from 0 to 1, clamped. 1 by default.
- `onComplete`: Gets or sets the function called with the animation's name when an animation that doesn't loop reaches its end, or null. Null by default.
- `play`: Plays an animation from its start, blended from the pose before it.
  - `animationName`: The animation's name, as listed by `Model3d.animationNames`.
  - `blendSeconds`: Optional. The seconds over which the pose before it is blended out. 0.2 by default.
  - `loop`: Optional. Whether the animation loops. True by default.
  - returns: False when the model doesn't contain the animation. In that case the layer is unchanged.

  A play during another play's blend is blended from the pose as blended at that moment, which stands still while it is blended out.
- `setBone`: Changes the bones the layer poses while its animation plays on where it is, so an attack moves from the whole body to the upper body when the character starts to move. The bones it gains or loses are blended in or out.
  - `bone`: The name of the bone the layer starts at, or null for every bone.
  - `blendSeconds`: Optional. The seconds over which the change is blended. 0.2 by default.
  - returns: False when the skeleton doesn't contain the bone. In that case the layer is unchanged.
- `pause`: Pauses the layer where it is: the animation, a blend from the pose before, the layer's blend in or out and a change of its bone stand still until `resume`.
- `resume`: Continues a paused animation.
- `stop`: Stops the animation. The layer is blended out, so that only the layers before it are applied.
  - `blendSeconds`: Optional. The seconds over which the layer is blended out. 0.2 by default.
