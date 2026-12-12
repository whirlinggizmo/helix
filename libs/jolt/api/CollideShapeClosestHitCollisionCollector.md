# CollideShapeClosestHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeClosestHitCollisionCollector.hx`](../src/helix/jolt/CollideShapeClosestHitCollisionCollector.hx), `import helix.jolt.CollideShapeClosestHitCollisionCollector;`, extends `CollideShapeCollector`

Represents a collector of the hit of deepest penetration.

```haxe
function new()
var mHit(default, null):CollideShapeResult
function HadHit():Bool
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHit`: Gets the hit, read when `HadHit` is true.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHit` contains a hit.
