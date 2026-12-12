# CollideShapeCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeCollector.hx`](../src/helix/jolt/CollideShapeCollector.hx), `import helix.jolt.CollideShapeCollector;`

Represents what collects the bodies a shape overlaps, passed to `NarrowPhaseQuery.CollideShape`. Created as one of the collectors below it, and reused from one query to the next.

```haxe
function Reset():Void
```

- `Reset`: Empties the collector for another query. A query doesn't empty the collector itself.
