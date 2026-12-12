# CastShapeAnyHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastShapeAnyHitCollisionCollector.hx`](../src/helix/jolt/CastShapeAnyHitCollisionCollector.hx), `import helix.jolt.CastShapeAnyHitCollisionCollector;`, extends `CastShapeCollector`

Represents a collector of the first of a shape cast's hits found, which ends the query: the fastest answer to whether there is one.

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
