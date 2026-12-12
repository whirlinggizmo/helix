# CollidePointAnyHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollidePointAnyHitCollisionCollector.hx`](../src/helix/jolt/CollidePointAnyHitCollisionCollector.hx), `import helix.jolt.CollidePointAnyHitCollisionCollector;`, extends `CollidePointCollector`

Represents a collector of the first of the bodies a point is inside found, which ends the query: the fastest answer to whether there is one.

```haxe
function new()
var mHit(default, null):CollidePointResult
function HadHit():Bool
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHit`: Gets the hit, read when `HadHit` is true.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHit` contains a hit.
