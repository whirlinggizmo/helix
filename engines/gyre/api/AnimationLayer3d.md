# AnimationLayer3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimationLayer3d.hx`](../src/helix/gyre/AnimationLayer3d.hx), `import helix.gyre.AnimationLayer3d;`

Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. A layer follows its model's `Node3d.processMode`: while the scene is paused, the layer of a pausable model is stopped where it is, and its state is still `Playing`. A layer advances while its model is in one of the current scene's layers (`Scene.sceneLayers`), by the game's seconds, or by the real seconds when the model's mode is `Always`.

```haxe
var bone(default, null):String
var animationName(default, null):String
var state(default, null):PlayState
var time(default, set):Float
var duration(default, null):Float
var speed(default, set):Float
var weight(default, set):Float
var onComplete:String -> Void
var onEvent(default, set):(eventName:String, animationName:String) -> Void
var blendSpace(default, null):Null<BlendSpace>
var blendX(default, null):Float
var blendY(default, null):Float
function play(animationName:String, ?blendSeconds:Float = 0.2, ?loop:Bool = true):Bool
function playBlendSpace(blendSpace:BlendSpace, ?blendSeconds:Float = 0.2):Bool
function setBlendPosition(x:Float, y:Float):Void
function setBone(bone:String, ?blendSeconds:Float = 0.2):Bool
function pause():Void
function resume():Void
function stop(?blendSeconds:Float = 0.2):Void
```

- `bone`: Gets the name of the bone the layer starts at, or null for a layer that poses every bone, such as `Animator3d.base`. It is changed by `setBone`.
- `animationName`: Gets the name of the animation playing, or null when the layer is stopped. While a blend space plays, the name the blend space assigns the animation of the greatest weight.
- `state`: Gets the layer's state.
- `time`: Gets or sets the time in the animation, in seconds, from 0 to its `duration`. A time past either end is wrapped around in an animation that loops, and clamped in one that doesn't. While a blend space plays, the seconds into the blend's length.
- `duration`: Gets the length of the animation playing, or of the last one played, in seconds, 0 before the first. While a blend space plays, its animations' lengths averaged by their weights.
- `speed`: Gets or sets how fast the animation plays. 1 by default. At 0 the animation is stopped where it is. A negative speed is clamped to 0.
- `weight`: Gets or sets how strongly the layer's pose replaces the pose of the layers before it, from 0 to 1, clamped. 1 by default.
- `onComplete`: Gets or sets the function called with the animation's name when an animation that doesn't loop reaches its end, or null. Null by default.
- `onEvent`: Gets or sets the function called with an event's name and its animation's name (`Animation3d.name`) when the layer's time passes one of the animation's events (`Animation3d.events`), or null. Null by default.
  It is called for the animation the layer plays, and in a blend space for the animation of the greatest weight alone, so the events of two runs blended aren't both reported. It is called as the layer advances, after the frame's fixed steps and before it is drawn: for each event passed, in their order, an event at the start reported as play starts, each loop's events again, and an event at a loop's end as the loop ends. An event skipped by setting `time` isn't reported, and the events of an animation being blended out aren't either.
- `blendSpace`: Gets the blend space playing, or null while the layer plays one animation or is stopped.
- `blendX`: Gets the position in the blend space across, set by `setBlendPosition`.
- `blendY`: Gets the position in the blend space along, set by `setBlendPosition`.
- `play`: Plays an animation from its start, blended from the pose before it.
  - `animationName`: The animation's name, as listed by `AnimationLibrary.animationNames`, or the part after its last `|` (Blender writes `CharacterArmature|Run` for an armature's action) when exactly one animation's name ends so and the model doesn't contain an animation of that name.
  - `blendSeconds`: Optional. The seconds over which the pose before it is blended out. 0.2 by default.
  - `loop`: Optional. Whether the animation loops. True by default.
  - returns: False when the model doesn't contain the animation. In that case the layer is unchanged.

  A play during another play's blend is blended from the pose as blended at that moment, which stands still while it is blended out.
- `playBlendSpace`: Plays a blend space's animations in step from their start, blended from the pose before it as `play` is, at the layer's blend position. It loops.
  - `blendSpace`: The blend space.
  - `blendSeconds`: Optional. The seconds over which the pose before it is blended out. 0.2 by default.
  - returns: False when the model doesn't contain one of its animations, or the blend space doesn't have any. In that case the layer is unchanged.
- `setBlendPosition`: Sets the position in the blend space the layer plays, which its animations' weights follow at once. It is retained while another animation or blend space is played. 0, 0 by default.
  - `x`: The position across.
  - `y`: The position along.
- `setBone`: Changes the bones the layer poses while its animation plays on where it is, so an attack moves from the whole body to the upper body when the character starts to move. The bones it gains or loses are blended in or out.
  - `bone`: The name of the bone the layer starts at, or null for every bone.
  - `blendSeconds`: Optional. The seconds over which the change is blended. 0.2 by default.
  - returns: False when the skeleton doesn't contain the bone. In that case the layer is unchanged.
- `pause`: Pauses the layer where it is: the animation, a blend from the pose before, the layer's blend in or out and a change of its bone stand still until `resume`.
- `resume`: Continues a paused animation.
- `stop`: Stops the animation. The layer is blended out, so that only the layers before it are applied.
  - `blendSeconds`: Optional. The seconds over which the layer is blended out. 0.2 by default.
