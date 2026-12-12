# CastRayCollector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CastRayCollector.hx`](../src/helix/jolt/CastRayCollector.hx), `import helix.jolt.CastRayCollector;`

Represents what collects a ray cast's hits, passed to `NarrowPhaseQuery.CastRay`. Created as one of the collectors below it, and reused from one query to the next.

```haxe
function Reset():Void
```

- `Reset`: Empties the collector for another query. A query doesn't empty the collector itself.
