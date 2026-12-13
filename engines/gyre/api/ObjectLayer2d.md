# ObjectLayer2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ObjectLayer2d.hx`](../src/helix/gyre/ObjectLayer2d.hx), `import helix.gyre.ObjectLayer2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.formats.tiled.TiledLayer;`](../../../libs/formats/api/TiledLayer.md), [`import helix.formats.tiled.TiledObject;`](../../../libs/formats/api/TiledObject.md).


Represents an object layer of a `TileMap2d`: the layer's objects, read as data, and its tile objects drawn.

An object's place, size and points are in the node's local units, the map's pixels, as `TiledObject` has them. What an object stands for is the application's: a spawn point, a trigger area, a path, read by name (`findObject`) or from `objects`. A visible tile object is drawn as a tile, placed by its tileset's object alignment, `width` by `height`, turned by its rotation and flipped; the layer's objects are drawn by their y, or in their order when the layer's draw order is `index`. The other shapes aren't drawn.

```haxe
final tiledLayer:TiledLayer
var objects(get, never):haxe.ds.ReadOnlyArray<TiledObject>
var tint:Int
final parallaxX:Float
final parallaxY:Float
function findObject(name:String):Null<TiledObject>
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `objects`: Gets the layer's objects, in the map's order.
- `tint`: Gets or sets the color the layer's tile objects are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.
- `findObject`: Returns the first object of a name.
  - `name`: The object's name.
  - returns: The object, or null when there isn't one.
