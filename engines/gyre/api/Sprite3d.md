# Sprite3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Sprite3d.hx`](../src/helix/gyre/Sprite3d.hx), `import helix.gyre.Sprite3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents a flat image in the world that always faces the camera: a health bar over a head, a marker.

Its size is in world units and isn't changed by the camera's distance. The node's scale multiplies it. Sprites are drawn after the opaque models, back to front with the surfaces blended by alpha, depth tested against the models without writing the depth. Sprites of one image next to each other in that order are drawn as one batch.

```haxe
function new(?imageHandle:ResourceHandle<ImageData>, ?width:Float = 1, ?height:Float = 1)
var imageHandle(default, set):ResourceHandle<ImageData>
var materialHandle(default, set):ResourceHandle<Material3d>
var width:Float
var height:Float
var tint:Int
var anchorX(default, set):Float
var anchorY(default, set):Float
var regionX:Int
var regionY:Int
var regionWidth(get, set):Int
var regionHeight(get, set):Int
function setRegion(x:Int, y:Int, width:Int, height:Int):Void
```

- `new`: Creates a sprite.
  - `imageHandle`: Optional. The image's handle. A white square is drawn when omitted, which suits a bar drawn in a single color.
  - `width`: Optional. The width, in world units. 1 by default.
  - `height`: Optional. The height, in world units. 1 by default.
- `imageHandle`: Gets or sets the image, or `ResourceHandle.none` for a white square. The sprite retains it. While the image loads, the sprite isn't drawn. After the image's load failed, the sprite is drawn solid magenta at its `width` and `height`, which aren't read from the image.
- `materialHandle`: Gets or sets the material the sprite is drawn with, or `ResourceHandle.none` for the engine's own, which is the default: the image unlit, multiplied by `tint`. A material shades the sprite by its values or its surface shader, as a model's surface facing the camera, and its texture, when it has one, is drawn whole in place of the image and its region. The sprite is drawn in the material's `blend`: `Opaque` with the opaque models, writing the depth, `Alpha` back to front, and `Add` with the added surfaces. The sprite retains it.
- `width`: Gets or sets the width, in world units.
- `height`: Gets or sets the height, in world units.
- `tint`: Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default.
- `anchorX`: Gets or sets the anchor, the point of the sprite placed at the node's position, from 0 to 1 across its width, clamped. 0.5 by default. A bar that shrinks from its right has an anchor of 0.
- `anchorY`: Gets or sets the anchor, the point of the sprite placed at the node's position, from 0 to 1 up its height, clamped. 0.5 by default.
- `regionX`: Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default.
- `regionY`: Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default.
- `regionWidth`: Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default.
- `regionHeight`: Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default.
- `setRegion`: Sets all four values of the region at once, for an image that contains several.
  - `x`: The region's left, in the image's pixels.
  - `y`: The region's top.
  - `width`: The region's width.
  - `height`: The region's height.
