# Trail3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Trail3d.hx`](../src/helix/gyre/Trail3d.hx), `import helix.gyre.Trail3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents a ribbon left behind by a moving edge, which fades out: a sword's swing, a claw's scratch.

```haxe
var trail = model.createBoneNode("hand_r").add(new Trail3d(new Vector3(0, .1, .1), new Vector3(0, .24, .7)));
trail.emitting = false;

// As a swing starts, and as it ends:
trail.emitting = true;
trail.emitting = false;
```

The edge is the line between two points that move with the node. The ribbon stays in the world where the edge passed, drawn from both sides and without the lights. It curves smoothly between frames, so a fast swing doesn't have corners. It follows its `Node3d.processMode`: while the scene is paused, a pausable trail stops as it is.

```haxe
function new(base:Vector3, tip:Vector3)
var emitting(default, set):Bool
var lifetime(default, set):Float
var color:Int
var endColor:Int
var blend:BlendMode
function clear():Void
```

- `new`: Creates a trail, emitting.
  - `base`: One end of the edge, in the node's space: a blade's end at the hand. It is copied.
  - `tip`: The other end: the blade's point. It is copied.
- `emitting`: Gets or sets a value indicating whether the edge leaves a ribbon as it moves. True by default. Once false, what it has left still fades out. Set to true again, it starts a new ribbon, which isn't joined to the last.
- `lifetime`: Gets or sets the seconds each part of the ribbon lasts, 0 or more, clamped. 0.2 by default.
- `color`: Gets or sets the ribbon's color at the edge, `0xAARRGGBB`. White by default.
- `endColor`: Gets or sets the ribbon's color where it is oldest, `0xAARRGGBB`. The color is blended toward it along the ribbon. A transparent white by default, so the ribbon fades out.
- `blend`: Gets or sets how the ribbon is combined with what's behind it. `Add` by default, so that it glows.
- `clear`: Removes the ribbon at once, such as when what it follows is moved elsewhere without passing between.
