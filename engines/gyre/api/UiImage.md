# UiImage

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiImage.hx`](../src/helix/gyre/UiImage.hx), `import helix.gyre.UiImage;`, extends `UiNode`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents an image, or a region of one, stretched to the node's size: an icon, a portrait.

The node uses its image's resource while the image is assigned, and the use ends when the node is disposed. While its image loads, the node isn't drawn. After the image's load failed, the node's rectangle is drawn solid magenta, and a node whose size is set from the image is 32 by 32 design pixels, as `UiImageBatch`'s quads are.

```haxe
function new(imageHandle:ResourceHandle<ImageData>)
var imageHandle(default, set):ResourceHandle<ImageData>
var tint:Int
var regionX(get, set):Int
var regionY(get, set):Int
var regionWidth(get, set):Int
var regionHeight(get, set):Int
function setRegion(x:Int, y:Int, width:Int, height:Int):Void
function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void
```

- `new`: Creates a node drawing an image at the image's size. An image that isn't ready yet sets the node's size once it is ready, unless the size was set before then. An image whose load failed sets the node's size to 32 by 32 design pixels, unless the size was set before then, and an image ready later, reloaded or assigned, sets the image's size.
  - `imageHandle`: The image's handle.
- `imageHandle`: Gets or sets the image.
- `tint`: Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default.
- `regionX`: Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default.
- `regionY`: Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default.
- `regionWidth`: Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default.
- `regionHeight`: Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default.
- `setRegion`: Sets all four values of the region at once. The node's size remains unchanged.
  - `x`: The region's left, in the image's pixels.
  - `y`: The region's top.
  - `width`: The region's width.
  - `height`: The region's height.
- `setCell`: Sets the region of the image drawn to one cell of a grid of equal cells, for an icon in an atlas. The node's size remains unchanged.
  - `cellIndex`: The cell's index, counted from the top left along each row.
  - `cellWidth`: A cell's width, in the image's pixels.
  - `cellHeight`: A cell's height, in the image's pixels.
