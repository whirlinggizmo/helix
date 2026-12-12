# CollideShapeAllHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeAllHitCollisionCollector.hx`](../src/helix/jolt/CollideShapeAllHitCollisionCollector.hx), `import helix.jolt.CollideShapeAllHitCollisionCollector;`, extends `CollideShapeCollector`

Represents a collector of every one of the bodies a shape overlaps, unordered until `Sort` is called.

```haxe
function new()
var mHits(default, null):Array<CollideShapeResult>
function HadHit():Bool
function Sort():Void
function Reset():Void
```

- `new`: Creates an empty collector.
- `mHits`: Gets the hits. Their objects are reused by the next query after `Reset`.
- `HadHit`: Returns whether the query hit anything.
  - returns: True when `mHits` contains a hit.
- `Sort`: Sorts the hits, nearest first.
