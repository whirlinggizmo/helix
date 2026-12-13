# Animation3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Animation3d.hx`](../src/helix/geometry/Animation3d.hx), `import helix.geometry.Animation3d;`
Types of other libraries it names: [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents an animation of a skeleton: tracks moving its bones over time.

```haxe
function new(name:String, tracks:Array<AnimationTrack3d>)
final name:String
final tracks:Array<AnimationTrack3d>
var duration(get, never):Float
function computePose(skeleton:Skeleton3d, time:Float, ?out:Array<Transform3d>):Array<Transform3d>
```

- `new`: Creates an animation.
  - `name`: Its name.
  - `tracks`: Its tracks.
- `name`: Gets its name: empty when it doesn't have one.
- `tracks`: Gets its tracks.
- `duration`: Gets how long it lasts, in seconds: the latest key of all its tracks; 0 without keys.
- `computePose`: Returns a skeleton's pose at a time: its rest pose, with each track's part of its bone's transform at that time; a bone that isn't moved by any track retains its rest. Before a track's first key it retains the first; after its last, the last, so playing it over and over is the caller's (the time modulo `duration`).
  - `skeleton`: The skeleton.
  - `time`: The time, in seconds.
  - `out`: Optional. Set to the pose, its transforms reused, grown or shrunk to fit.
  - returns: Each bone's transform relative to its parent.
