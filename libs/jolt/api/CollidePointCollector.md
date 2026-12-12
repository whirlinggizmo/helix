# CollidePointCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollidePointCollector.hx`](../src/helix/jolt/CollidePointCollector.hx), `import helix.jolt.CollidePointCollector;`

Represents what collects the bodies a point is inside, passed to `NarrowPhaseQuery.CollidePoint`. Created as one of the collectors below it, and reused from one query to the next.

```haxe
function Reset():Void
```

- `Reset`: Empties the collector for another query. A query doesn't empty the collector itself.
