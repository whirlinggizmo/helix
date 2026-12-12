# BroadPhaseLayerInterfaceTable

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BroadPhaseLayerInterfaceTable.hx`](../src/helix/jolt/BroadPhaseLayerInterfaceTable.hx), `import helix.jolt.BroadPhaseLayerInterfaceTable;`, extends `BroadPhaseLayerInterface`

Represents a map from object layers to broad phase layers, set in a table.

```haxe
var broadPhaseLayers = new BroadPhaseLayerInterfaceTable(2, 2);
broadPhaseLayers.MapObjectToBroadPhaseLayer(LAYER_NON_MOVING, new BroadPhaseLayer(0));
broadPhaseLayers.MapObjectToBroadPhaseLayer(LAYER_MOVING, new BroadPhaseLayer(1));
```

```haxe
function new(inNumObjectLayers:Int, inNumBroadPhaseLayers:Int)
function MapObjectToBroadPhaseLayer(inObjectLayer:Int, inBroadPhaseLayer:BroadPhaseLayer):Void
```

- `new`: Creates a map with every object layer in broad phase layer 0.
  - `inNumObjectLayers`: The number of object layers.
  - `inNumBroadPhaseLayers`: The number of broad phase layers.
- `MapObjectToBroadPhaseLayer`: Places an object layer in a broad phase layer.
  - `inObjectLayer`: The object layer.
  - `inBroadPhaseLayer`: The broad phase layer.
