# Animation3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Animation3d.hx`](../src/helix/geometry/Animation3d.hx), `import helix.geometry.Animation3d;`
Types of other libraries it names: [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents an animation of a skeleton: tracks moving its bones over time.

```haxe
function new(name:String, tracks:Array<AnimationTrack3d>, ?events:Array<AnimationEvent>)
final name:String
final tracks:Array<AnimationTrack3d>
var duration(get, never):Float
final events:Array<AnimationEvent>
function addEvent(time:Float, name:String):Void
function removeEvents(?name:String):Void
function computePose(skeleton:Skeleton3d, time:Float, ?out:Array<Transform3d>):Array<Transform3d>
```

- `new`: Creates an animation.
  - `name`: Its name.
  - `tracks`: Its tracks.
  - `events`: Optional. Its events, in the order of their times, retained rather than copied, so an animation created from another for another skeleton shares the other's. Empty by default.
- `name`: Gets its name: empty when it doesn't have one.
- `tracks`: Gets its tracks.
- `duration`: Gets how long it lasts, in seconds: the latest key of all its tracks; 0 without keys.
- `events`: Gets its events, in the order of their times, events of the same time in the order they were added. It is changed through `addEvent` and `removeEvents`, and shared with the animations created from it (`new`'s `events`).
- `addEvent`: Adds an event, after the events of earlier or the same times. An event after `duration` is never passed.
  - `time`: The moment, in seconds from the animation's start.
  - `name`: Its name.
- `removeEvents`: Removes its events of a name, or every event.
  - `name`: Optional. The events' name, or null for every event. Null by default.
- `computePose`: Returns a skeleton's pose at a time: its rest pose, with each track's part of its bone's transform at that time; a bone that isn't moved by any track retains its rest. Before a track's first key it retains the first; after its last, the last, so playing it over and over is the caller's (the time modulo `duration`).
  - `skeleton`: The skeleton.
  - `time`: The time, in seconds.
  - `out`: Optional. Set to the pose, its transforms reused, grown or shrunk to fit.
  - returns: Each bone's transform relative to its parent.
