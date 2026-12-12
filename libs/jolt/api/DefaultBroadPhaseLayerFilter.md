# DefaultBroadPhaseLayerFilter

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/DefaultBroadPhaseLayerFilter.hx`](../src/helix/jolt/DefaultBroadPhaseLayerFilter.hx), `import helix.jolt.DefaultBroadPhaseLayerFilter;`, extends `BroadPhaseLayerFilter`

Represents the broad phase layers an object layer meets: a query testing what a body of that layer would collide with.

```haxe
function new(inObjectVsBroadPhaseLayerFilter:ObjectVsBroadPhaseLayerFilter, inObjectLayer:Int)
```

- `new`: Creates the filter.
  - `inObjectVsBroadPhaseLayerFilter`: The filter from the settings (`JoltInterface.GetObjectVsBroadPhaseLayerFilter`).
  - `inObjectLayer`: The object layer.
