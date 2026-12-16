# BlendSpace

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/BlendSpace.hx`](../src/helix/gyre/BlendSpace.hx), `import helix.gyre.BlendSpace;`

Represents animations placed at points of a plane and blended by a position on it, as Godot's 2D blend space: a character's runs forward, back, left and right placed around its idle, blended by the direction it moves in relative to where it faces.

A layer plays it (`AnimationLayer3d.playBlendSpace`) and sets its position (`AnimationLayer3d.setBlendPosition`). One blend space is shared by every model that plays it, as it names its animations rather than containing them.

The points are joined into triangles, and a position is blended from the three animations at the corners of the triangle it is in, each weighted by how near the position is to it. A position outside the points is moved to the nearest place on their outline. Points that all lie on one line blend the two animations either side of the position, and a single point plays its animation alone.

Its animations are played in step: each at the same fraction of its own length, moved by its phase (`add`), so two runs' footfalls stay together. The blend's length is its animations' lengths averaged by their weights.

```haxe
var running = new BlendSpace();
running.add("Idle", 0, 0);
running.add("Run", 0, 1);
running.add("Run_Back", 0, -1);
running.add("Run_Left", -1, 0);
running.add("Run_Right", 1, 0);
hero.base.playBlendSpace(running);
hero.base.setBlendPosition(right * speed, forward * speed);
```

```haxe
function new()
var animationNames(get, never):haxe.ds.ReadOnlyArray<String>
function add(animationName:String, x:Float, y:Float, ?phase:Float = 0):Void
```

- `new`: Creates a blend space without any animation.
- `animationNames`: Gets the names of the animations placed, in the order they were added.
- `add`: Places an animation at a point. An animation can be placed at several points.
  - `animationName`: The animation's name, as a layer plays it (`AnimationLayer3d.play`).
  - `x`: The point's place across, such as the hero's right.
  - `y`: The point's place along, such as the hero's way ahead.
  - `phase`: Optional. Where in its cycle the animation is when the others start theirs, a fraction of its length from 0 to 1: 0 by default. It lines up animations whose cycles start at different moments: a run that lifts its left foot halfway through its cycle, placed at 0.5, lifts it as a run that lifts it at its start does.
