# CastRayAnyHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastRayAnyHitCollisionCollector.hx`](../src/helix/jolt/CastRayAnyHitCollisionCollector.hx), `import helix.jolt.CastRayAnyHitCollisionCollector;`, extends `CastRayCollector`

Represents a collector of the first of a ray cast's hits found, which ends the query: the fastest answer to whether there is one.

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
