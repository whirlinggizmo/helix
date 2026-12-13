# Sprite2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Sprite2d.hx`](../src/helix/gyre/Sprite2d.hx), `import helix.gyre.Sprite2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents an image, or a region of one, in a 2D layer: a ship, a tree, a coin.

Its size is in the layer's units, the region's size in pixels unless set, and the node's scale multiplies it. The sprite is placed at its anchor and turns about it. Sprites of one image and one blend, next to each other in the draw order, are drawn in one draw, and a sprite outside the camera's view isn't drawn.

The sprite uses its image's resource while the image is assigned, and the use ends when the sprite is disposed. While its image loads, the sprite isn't drawn. After the image's load failed, the sprite is drawn solid magenta, 32 by 32 units when its size is read from the image, as a `UiImage` is.

```haxe
function new(?imageHandle:ResourceHandle<ImageData>)
var imageHandle(default, set):ResourceHandle<ImageData>
var width(default, set):Float
var height(default, set):Float
var tint:Int
var anchorX(default, set):Float
var anchorY(default, set):Float
var flipX:Bool
var flipY:Bool
var blend:BlendMode
var regionX(get, set):Int
var regionY(get, set):Int
var regionWidth(get, set):Int
var regionHeight(get, set):Int
function setRegion(x:Int, y:Int, width:Int, height:Int):Void
function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void
```

- `new`: Creates a sprite.
  - `imageHandle`: Optional. The image's handle. Without an image, a white rectangle of `width` by `height` is drawn, multiplied by `tint`.
- `imageHandle`: Gets or sets the image, or `ResourceHandle.none` for a white rectangle. The sprite retains it.
- `width`: Gets or sets the drawn width, in the layer's units. 0, the default, is the region's width in pixels. A negative value is clamped to 0.
- `height`: Gets or sets the drawn height, in the layer's units. 0, the default, is the region's height in pixels. A negative value is clamped to 0.
- `tint`: Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default, which draws the image unchanged.
- `anchorX`: Gets or sets the anchor, the point of the sprite placed at the node's position and turned about, from 0 to 1 across its width, clamped. 0.5 by default, the middle. 0 is the left edge.
- `anchorY`: Gets or sets the anchor, the point of the sprite placed at the node's position and turned about, from 0 to 1 down its height, clamped. 0.5 by default, the middle. 0 is the top edge.
- `flipX`: Gets or sets a value indicating whether the image is drawn mirrored left to right, about the sprite's middle. False by default. The anchor isn't mirrored.
- `flipY`: Gets or sets a value indicating whether the image is drawn mirrored top to bottom, about the sprite's middle. False by default. The anchor isn't mirrored.
- `blend`: Gets or sets how the sprite is combined with what's drawn before it. `Alpha` by default.
- `regionX`: Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default.
- `regionY`: Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default.
- `regionWidth`: Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default, and 0 while the image loads.
- `regionHeight`: Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default, and 0 while the image loads.
- `setRegion`: Sets all four values of the region at once, for an image that contains several.
  - `x`: The region's left, in the image's pixels.
  - `y`: The region's top.
  - `width`: The region's width.
  - `height`: The region's height.
- `setCell`: Sets the region of the image drawn to one cell of a grid of equal cells, for a frame of a sprite sheet.
  - `cellIndex`: The cell's index, counted from the top left along each row. A negative index is clamped to 0.
  - `cellWidth`: A cell's width, in the image's pixels.
  - `cellHeight`: A cell's height, in the image's pixels.
