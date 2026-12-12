# CastRayClosestHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastRayClosestHitCollisionCollector.hx`](../src/helix/jolt/CastRayClosestHitCollisionCollector.hx), `import helix.jolt.CastRayClosestHitCollisionCollector;`, extends `CastRayCollector`

Represents a collector of the hit nearest the ray's origin.

```haxe
function new()
var mHit(default, null):RayCastResult
function HadHit():Bool
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHit`: Gets the hit, read when `HadHit` is true.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHit` contains a hit.
