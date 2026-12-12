# CollidePointAllHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollidePointAllHitCollisionCollector.hx`](../src/helix/jolt/CollidePointAllHitCollisionCollector.hx), `import helix.jolt.CollidePointAllHitCollisionCollector;`, extends `CollidePointCollector`

Represents a collector of every one of the bodies a point is inside, unordered until `Sort` is called.

```haxe
function new()
var mHits(default, null):Array<CollidePointResult>
function HadHit():Bool
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHits`: Gets the hits. Their objects are reused by the next query after `Reset`.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHits` contains a hit.
