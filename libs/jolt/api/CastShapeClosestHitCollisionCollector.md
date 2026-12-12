# CastShapeClosestHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastShapeClosestHitCollisionCollector.hx`](../src/helix/jolt/CastShapeClosestHitCollisionCollector.hx), `import helix.jolt.CastShapeClosestHitCollisionCollector;`, extends `CastShapeCollector`

Represents a collector of the hit nearest the cast's start.

```haxe
function new()
var mHit(default, null):ShapeCastResult
function HadHit():Bool
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHit`: Gets the hit, read when `HadHit` is true.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHit` contains a hit.
