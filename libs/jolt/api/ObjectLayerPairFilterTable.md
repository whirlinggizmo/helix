# ObjectLayerPairFilterTable

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ObjectLayerPairFilterTable.hx`](../src/helix/jolt/ObjectLayerPairFilterTable.hx), `import helix.jolt.ObjectLayerPairFilterTable;`, extends `ObjectLayerPairFilter`

Represents which object layers collide, set in a table.

```haxe
var objectFilter = new ObjectLayerPairFilterTable(2);
objectFilter.EnableCollision(LAYER_NON_MOVING, LAYER_MOVING);
objectFilter.EnableCollision(LAYER_MOVING, LAYER_MOVING);
```

```haxe
function new(inNumObjectLayers:Int)
function GetNumObjectLayers():Int
function EnableCollision(inLayer1:Int, inLayer2:Int):Void
function DisableCollision(inLayer1:Int, inLayer2:Int):Void
```

- `new`: Creates a table where layers don't collide.
  - `inNumObjectLayers`: The number of object layers.
- `GetNumObjectLayers`: Returns the number of object layers.
  - returns: The count.
- `EnableCollision`: Sets two object layers to collide, each with the other.
  - `inLayer1`: One layer.
  - `inLayer2`: The other layer, or the same one.
- `DisableCollision`: Sets two object layers to pass through each other.
  - `inLayer1`: One layer.
  - `inLayer2`: The other layer, or the same one.
