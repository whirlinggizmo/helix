# ObjectVsBroadPhaseLayerFilterTable

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ObjectVsBroadPhaseLayerFilterTable.hx`](../src/helix/jolt/ObjectVsBroadPhaseLayerFilterTable.hx), `import helix.jolt.ObjectVsBroadPhaseLayerFilterTable;`, extends `ObjectVsBroadPhaseLayerFilter`

Represents which broad phase layers each object layer meets, worked out from the object layers that collide and the broad phase layer each is in.

```haxe
function new(inBroadPhaseLayerInterface:BroadPhaseLayerInterfaceTable, inNumBroadPhaseLayers:Int, inObjectLayerPairFilter:ObjectLayerPairFilterTable, inNumObjectLayers:Int)
```

- `new`: Creates the filter.
  - `inBroadPhaseLayerInterface`: The map from object layers to broad phase layers.
  - `inNumBroadPhaseLayers`: The number of broad phase layers.
  - `inObjectLayerPairFilter`: The object layers that collide.
  - `inNumObjectLayers`: The number of object layers.
