# Gyre's blend spaces and animation events

The API M1 of the ARPG suite (ARPG.md) uses from Gyre's animation, agreed and built: a hero that runs one way while it faces another
plays its runs forward, back, left and right blended by the angle between the two (a blend space), and an attack strikes at a moment
of its clip (an animation event). The events are helix-geometry's, on `Animation3d`. The doc comments below are the source's.

What Gyre already has, which M1 uses as it is: `AnimationLayer3d` plays one animation on the whole skeleton or from a bone down, blended
from the pose before it (`play`, `setBone`, `weight`), so an attack plays on the upper body while `base` runs. Facing the cursor is the
game's own code: `SceneLayer3d.pickRay` finds the cursor's place on the ground, and the hero is turned toward it.

## 1. What a game writes

```haxe
// Shared by every model that runs: the runs around the idle, in the hero's own directions (x to its right, y ahead).
var running = new BlendSpace();
running.add("Idle", 0, 0);
running.add("Run", 0, 1);
running.add("Run_Back", 0, -1);
running.add("Run_Left", -1, 0);
running.add("Run_Right", 1, 0);

// Once, on the loaded data the models share: an attack's moment of striking, and footsteps.
var data = clips.resource;
data.findAnimation("Sword_Slash").addEvent(.35, "hit");
data.findAnimation("Run").addEvent(.1, "step");
data.findAnimation("Run").addEvent(.45, "step");

hero.animator.base.playBlendSpace(running);
hero.animator.base.onEvent = (event, animation) -> if (event == "step") footstep.play();
var arms = hero.animator.createAnimationLayer("Abdomen");
arms.onEvent = (event, animation) -> if (event == "hit") strike();

// Each frame: the way the hero moves, in its own directions, and its speed as a fraction of a run.
var forward = moveX * faceX + moveZ * faceZ, right = moveZ * faceX - moveX * faceZ;
hero.animator.base.setBlendPosition(right * speed, forward * speed);

// An attack on the upper body while the legs keep running.
arms.play("Sword_Slash", .1, false);
```

The suite's characters (Ultimate Modular Women) name their clips as Blender exports them, `CharacterArmature|Run`. A model finds an
animation by the part after the last `|` too (section 2), so a game writes `Run`. Their runs last 0.83 to 0.87 seconds and the idle
1.7, so the runs blended play in step at about the same pace, and the idle is slowed or hurried toward their pace as the hero starts or
stops.

## 2. The types

### Gyre's

```haxe
/** Represents animations placed at points of a plane and blended by a position on it, as Godot's 2D blend space: a character's runs
	forward, back, left and right placed around its idle, blended by the direction it moves in relative to where it faces.

	A layer plays it (`AnimationLayer3d.playBlendSpace`) and sets its position (`AnimationLayer3d.setBlendPosition`). One blend space is
	shared by every model that plays it, as it names its animations rather than containing them.

	The points are joined into triangles, and a position is blended from the three animations at the corners of the triangle it is in,
	each weighted by how near the position is to it. A position outside the points is moved to the nearest place on their outline.
	Points that all lie on one line blend the two animations either side of the position, and a single point plays its animation alone.

	Its animations are played in step: each at the same fraction of its own length, moved by its phase (`add`), so two runs' footfalls
	stay together. The blend's length is its animations' lengths averaged by their weights. */
class BlendSpace {
	/** Creates a blend space without any animation. */
	public function new();

	/** Gets the names of the animations placed, in the order they were added. */
	public var animationNames(get, never):ReadOnlyArray<String>;

	/** Places an animation at a point. An animation can be placed at several points.

		@param animationName  The animation's name, as a model finds it (`AnimationLayer3d.play`).
		@param x  The point's place across, such as the hero's right.
		@param y  The point's place along, such as the hero's way ahead.
		@param phase  Optional. Where in its cycle the animation is when the others start theirs, a fraction of its length from 0 to 1:
			0 by default. It lines up animations whose cycles start at different moments: a run that lifts its left foot halfway through
			its cycle, placed at 0.5, lifts it as a run that lifts it at its start does. */
	public function add(animationName:String, x:Float, y:Float, phase:Float = 0):Void;
}
```

`AnimationData` gains a search by name, so events are added to the loaded data's animations:

```haxe
/** Returns the animation of a name. When the animations don't contain that name, it returns the one whose name ends in `|` and that name
	(Blender's `CharacterArmature|Run` is found as `Run`), as long as only one animation's name ends that way. A model locates an
	animation the same way (`AnimationLayer3d.play`).

	@param name  The name.
	@return  The animation, or null when there isn't one. */
public function findAnimation(name:String):Null<Animation3d>;
```

`AnimationLayer3d` gains these:

```haxe
/** Plays a blend space's animations in step from their start, blended from the pose before it as `play` is, at the layer's blend
	position. It loops.

	@param blendSpace  The blend space.
	@param blendSeconds  Optional. The seconds over which the pose before it is blended out. 0.2 by default.
	@return  False when the model doesn't contain one of its animations, or the blend space doesn't have any. In that case the layer is
		unchanged. */
public function playBlendSpace(blendSpace:BlendSpace, blendSeconds:Float = 0.2):Bool;

/** Gets the blend space playing, or null while the layer plays one animation or is stopped. */
public var blendSpace(default, null):Null<BlendSpace>;

/** Sets the position in the blend space the layer plays, which its animations' weights follow at once. It is retained while another
	animation or blend space is played. 0, 0 by default.

	@param x  The position across.
	@param y  The position along. */
public function setBlendPosition(x:Float, y:Float):Void;

/** Gets the position in the blend space across, set by `setBlendPosition`. */
public var blendX(default, null):Float;

/** Gets the position in the blend space along, set by `setBlendPosition`. */
public var blendY(default, null):Float;

/** Gets or sets the function called with an event's name and its animation's name (`Animation3d.name`) when the layer's time passes
	one of the animation's events (`Animation3d.events`), or null. Null by default.

	It is called for the animation the layer plays, and in a blend space for the animation of the greatest weight alone, so the
	events of two runs blended aren't both reported. It is called as the layer advances, after the frame's fixed steps and before it
	is drawn: for each event passed, in their order, an event at the start reported as play starts and each loop's events again. An
	event skipped by setting `time` isn't reported, and neither are those of an animation being blended out. */
public var onEvent:(eventName:String, animationName:String) -> Void;
```

`animationName` and `time`, while a blend space plays: `animationName` is the name of the animation of the greatest weight, and
`time` is the seconds into the blend's length, from 0 to it.

`play`'s and `BlendSpace.add`'s animation name, and `AnimationLibrary.animationNames`: a model finds an animation by its name, and an
animation whose name contains `|` by the part after the last `|` too, when no other animation of the model has that part as its name
or its part. `animationNames` lists the names as the data has them. `play`'s doc comment gains:

```haxe
	@param animationName  The animation's name, as listed by `AnimationLibrary.animationNames`, or the part after its last `|` (Blender writes
		`CharacterArmature|Run` for an armature's action), when no other animation has that part.
```

### helix-geometry's

`Animation3d` gains its events, and a type for one:

```haxe
/** Represents a named moment of an animation: an attack's moment of striking, a footstep. A player of the animation reports it as
	its time passes it. */
class AnimationEvent {
	/** Gets the moment, in seconds from the animation's start. */
	public final time:Float;

	/** Gets its name. */
	public final name:String;

	/** Creates an event.

		@param time  The moment, in seconds from the animation's start.
		@param name  Its name. */
	public function new(time:Float, name:String);
}
```

```haxe
// Animation3d's additions.

/** Gets its events, in the order of their times; events of the same time in the order they were added. It is changed through
	`addEvent` and `removeEvents`, and shared with the animations created from it (`new`'s `events`). */
public final events:Array<AnimationEvent>;

/** Creates an animation.

	@param name  Its name.
	@param tracks  Its tracks.
	@param events  Optional. Its events, in the order of their times, retained rather than copied, so an animation made from another
		for another skeleton shares the other's. Empty by default. */
public function new(name:String, tracks:Array<AnimationTrack3d>, ?events:Array<AnimationEvent>);

/** Adds an event, after the events of earlier or the same times. An event after `duration` is never passed.

	@param time  The moment, in seconds from the animation's start.
	@param name  Its name. */
public function addEvent(time:Float, name:String):Void;

/** Removes its events of a name, or every event.

	@param name  Optional. The events' name, or null for every event. Null by default. */
public function removeEvents(?name:String):Void;
```

Gyre's animations from another file (`AnimationLibrary.addAnimations`) are rebuilt for the model's bones, and pass the original's `events`, so an
event added to the data before or after is reported on every model.

### Bones turned over the pose

```haxe
// Animator3d's.

/** Turns a bone, and the bones under it, over the pose of the animation layers, such as a spine toward an aim. The turn stays until it
	is set again, and is applied to each new pose, so it doesn't add up from frame to frame. Several bones' turns add up down the skeleton.

	@param bone  The bone's name.
	@param rotation  The turn, copied, about the model's own axes rather than the bone's, or null to remove it.
	@return  False when the skeleton doesn't contain the bone or the model's data isn't ready. */
public function setBoneTurn(bone:String, rotation:Null<Quaternion>):Bool;
```

## 3. Choices made

- **A bone's turn is about the model's axes,** so a game turns a hip or a spine about the vertical without the bone's own axes, which
  differ from skeleton to skeleton. A character that runs one way and faces another plays its run ahead or behind, its lowest
  spine joint's parent turned toward the travel and its spine turned back (an orientation warp): the angle, its easing and the bones'
  shares are the game's.

- **A blend space is shared, its position is the layer's.** 600 monsters playing one locomotion share its points and triangles; each
  layer holds only its own position and phase. Godot's blend space is shared the same way and its position is a parameter of each tree.
- **Its animations play in step.** Without it, runs of different lengths drift apart and the feet slide (Unity's and Godot's default).
- **A phase lines up clips that start on different feet,** as Unity's Cycle Offset does: in step without one, a blend of a run that
  starts on its left foot and one that starts on its right crosses the legs. Clips aligned in the art need none. Unreal's sync
  markers (a named foot-down in each clip, lined up by the blend) need no measured figure, and can come when a game has characters
  whose clips aren't measured.
- **Events are the animation's,** as Unity's clip events and Godot's method tracks are: every model playing a clip shares its
  `Animation3d`, so they cost a crowd nothing. A game adds them once to the loaded data. glTF doesn't carry events, so they are added
  in code; an animation's glTF extras could carry them later, written from Blender.
- **The weightiest animation's events alone, in a blend space.** Unity reports every clip's events with its weight; one footstep at a
  time is what a game wants, and it's simpler.
- **The position isn't smoothed.** A game smooths it as it smooths the hero's turn; a damping option can come later.
- **Not in this proposal:** a 1D blend space (a 2D one on a line serves it), a state machine and root motion (M2's, a proposal of their
  own), and blend spaces inside blend spaces.

## 4. Agreed

The name `BlendSpace`; `onEvent` given the event's name and the animation's; an animation found by the part after its last `|`; the
events on helix-geometry's `Animation3d`.
