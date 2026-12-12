# AnimationTrack3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/AnimationTrack3d.hx`](../src/helix/geometry/AnimationTrack3d.hx), `import helix.geometry.AnimationTrack3d;`

Represents one track of an animation: keys moving one part of one bone's transform.

```haxe
function new(boneIndex:Int, property:AnimationProperty3d, interpolation:KeyInterpolation, times:Array<Float>, values:Array<Float>)
final boneIndex:Int
final property:AnimationProperty3d
final interpolation:KeyInterpolation
final times:Array<Float>
final values:Array<Float>
```

- `new`: Creates a track.
  - `boneIndex`: The index of the bone it moves.
  - `property`: The part it moves.
  - `interpolation`: How it proceeds between keys.
  - `times`: The keys' times, rising.
  - `values`: The keys' values.
- `boneIndex`: Gets the index of the bone it moves in the skeleton's `bones`.
- `property`: Gets the part it moves.
- `interpolation`: Gets how it proceeds between keys.
- `times`: Gets the keys' times, in seconds, rising.
- `values`: Gets the keys' values: three numbers a key for a translation or scale, four (x, y, z, w) for a rotation; for `CubicSpline`, each key's in-tangent, value and out-tangent, one after another.
