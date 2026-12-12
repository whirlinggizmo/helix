# CastRayAllHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastRayAllHitCollisionCollector.hx`](../src/helix/jolt/CastRayAllHitCollisionCollector.hx), `import helix.jolt.CastRayAllHitCollisionCollector;`, extends `CastRayCollector`

Represents a collector of every one of a ray cast's hits, unordered until `Sort` is called.

```haxe
function new()
var mHits(default, null):Array<RayCastResult>
function HadHit():Bool
function Sort():Void
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHits`: Gets the hits. Their objects are reused by the next query after `Reset`.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHits` contains a hit.
- `Sort`: Sorts the hits, nearest first.
