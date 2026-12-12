# CastShapeCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastShapeCollector.hx`](../src/helix/jolt/CastShapeCollector.hx), `import helix.jolt.CastShapeCollector;`

Represents what collects a shape cast's hits, passed to `NarrowPhaseQuery.CastShape`. Created as one of the collectors below it, and reused from one query to the next.

```haxe
function Reset():Void
```

- `Reset`: Empties the collector for another query. A query doesn't empty the collector itself.
