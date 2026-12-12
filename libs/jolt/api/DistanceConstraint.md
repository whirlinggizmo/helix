# DistanceConstraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/DistanceConstraint.hx`](../src/helix/jolt/DistanceConstraint.hx), `import helix.jolt.DistanceConstraint;`, extends `TwoBodyConstraint`

Represents a distance constraint, created by `DistanceConstraintSettings`.

```haxe
function SetDistance(inMinDistance:Float, inMaxDistance:Float):Void
function GetMinDistance():Float
function GetMaxDistance():Float
```

- `SetDistance`: Sets the range of distances.
  - `inMinDistance`: The shortest distance, in meters.
  - `inMaxDistance`: The longest distance, in meters.
- `GetMinDistance`: Returns the shortest distance.
  - returns: The distance, in meters.
- `GetMaxDistance`: Returns the longest distance.
  - returns: The distance, in meters.
