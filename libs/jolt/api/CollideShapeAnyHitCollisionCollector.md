# CollideShapeAnyHitCollisionCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeAnyHitCollisionCollector.hx`](../src/helix/jolt/CollideShapeAnyHitCollisionCollector.hx), `import helix.jolt.CollideShapeAnyHitCollisionCollector;`, extends `CollideShapeCollector`

Represents a collector of the first of the bodies a shape overlaps found, which ends the query: the fastest answer to whether there is one.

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
