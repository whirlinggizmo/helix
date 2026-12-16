# ColliderHit2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ColliderHit2d.hx`](../src/helix/gyre/ColliderHit2d.hx), `import helix.gyre.ColliderHit2d;`

Represents where a ray meets something solid (`SceneLayer2d.castRay`): a collider or a tile, the place, the surface's normal there and how far along the ray.

```haxe
function new()
var collider:Null<Collider2d>
var tileLayer:Null<TileLayer2d>
var column:Int
var row:Int
var x:Float
var y:Float
var normalX:Float
var normalY:Float
var distance:Float
```

- `new`: Creates a hit at the origin.
- `collider`: Gets or sets the collider, or null for a tile.
- `tileLayer`: Gets or sets the tile's layer, or null for a collider.
- `column`: Gets or sets the tile's column in its layer, as `TileLayer2d.getCell` accepts it. 0 for a collider.
- `row`: Gets or sets the tile's row in its layer. 0 for a collider.
- `x`: Gets or sets the place's x, in the layer's units.
- `y`: Gets or sets the place's y, in the layer's units.
- `normalX`: Gets or sets the x of the surface's normal, which points out of the surface and has a length of 1.
- `normalY`: Gets or sets the y of the surface's normal. -1 is a floor's.
- `distance`: Gets or sets the distance from the ray's start, in the layer's units.
