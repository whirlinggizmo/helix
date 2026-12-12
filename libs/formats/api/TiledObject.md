# TiledObject

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledObject.hx`](../src/helix/formats/tiled/TiledObject.hx), `import helix.formats.tiled.TiledObject;`

Represents an object of a Tiled object layer, or of a tile's collision shapes: its shape, place, size, rotation and properties, in the map's pixels.

What an object stands for is the application's own: a spawn point, a trigger area, a path, a tile placed freely, read from its name, `className` and `properties`. `x` and `y` are in the pixels of the layer's or the tile's own units, without the layer's offset, and the shape is turned by `rotation` about them.

```haxe
final id:Int
final name:String
final className:String
final kind:TiledObjectKind
final x:Float
final y:Float
final width:Float
final height:Float
final rotation:Float
final visible:Bool
final globalId:Int
final points:haxe.ds.ReadOnlyArray<Float>
final templatePath:String
final properties:TiledProperties
final text:String
final fontFamily:String
final pixelSize:Int
final wrap:Bool
final color:Int
final bold:Bool
final italic:Bool
final underline:Bool
final strikeOut:Bool
final kerning:Bool
final horizontalAlignment:String
final verticalAlignment:String
```

- `id`: Gets the object's id, unique in its map; 0 when the file doesn't write one.
- `name`: Gets the object's name: empty when it doesn't have one.
- `className`: Gets the object's class (Tiled's `class`, or its `type` before Tiled 1.9): empty when it doesn't have one.
- `kind`: Gets the object's shape.
- `x`: Gets the object's x, in pixels: a point's, a polygon's origin, or a rectangle's left edge.
- `y`: Gets the object's y, in pixels, growing downward: a point's, a polygon's origin, or a rectangle's top edge (a tile's bottom edge in an orthogonal map).
- `width`: Gets the object's width, in pixels: 0 for a point, a polygon and a polyline.
- `height`: Gets the object's height, in pixels: 0 for a point, a polygon and a polyline.
- `rotation`: Gets the object's rotation about `x` and `y`, in radians, clockwise on the screen.
- `visible`: Gets a value indicating whether the object is shown.
- `globalId`: Gets a tile object's global tile id, its flip bits included (`TiledMap.ID_MASK`); 0 for another shape.
- `points`: Gets a polygon's or a polyline's points relative to `x` and `y`, x and y for each, in pixels; empty for another shape.
- `templatePath`: Gets the path of the template the object is an instance of (a `.tj` or `.tx` file), resolved against the directory of the file the object is in; empty when it isn't one.
  _Note that a template's fields aren't merged into the object: the object's fields are those its own file writes._
- `properties`: Gets the object's custom properties.
- `text`: Gets a text object's text: empty for another shape.
- `fontFamily`: Gets a text object's font family; "sans-serif" by default.
- `pixelSize`: Gets a text object's font size, in pixels; 16 by default.
- `wrap`: Gets a value indicating whether a text object's lines wrap at its width.
- `color`: Gets a text object's color, 0xAARRGGBB; opaque black by default.
- `bold`: Gets a value indicating whether a text object's font is bold.
- `italic`: Gets a value indicating whether a text object's font is italic.
- `underline`: Gets a value indicating whether a text object is underlined.
- `strikeOut`: Gets a value indicating whether a text object is struck out.
- `kerning`: Gets a value indicating whether a text object's glyphs are kerned; true by default.
- `horizontalAlignment`: Gets a text object's alignment across its width, as Tiled writes it: `left`, `center`, `right` or `justify`.
- `verticalAlignment`: Gets a text object's alignment down its height, as Tiled writes it: `top`, `center` or `bottom`.
