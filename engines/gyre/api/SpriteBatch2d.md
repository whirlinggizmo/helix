# SpriteBatch2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SpriteBatch2d.hx`](../src/helix/gyre/SpriteBatch2d.hx), `import helix.gyre.SpriteBatch2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents many quads of one image drawn as one node of a 2D layer, for more quads than a sprite each can draw: bullets, sparks, a crowd, a field of tiles.

The quads are in local units: each is placed by the node's world transform, interpolated between fixed steps as any node's, drawn through the layer's camera, and multiplied by the node's opacity and its parents'. The quads are drawn in their own order at the node's place in the layer's order, between the nodes before and after it. `sortChildrenByY` sorts the batch by the node's own `y`, and `zIndex` draws it as any node's.

An application sets `quadCount`, then reads and writes each quad's values by index in the batch's arrays: `positions`, and `sizes`, `rotations`, `regions` and `tints` when the quads differ in them. The batch notices the writes. `swapQuads`, `copyQuad` and `removeQuad` move a quad's values in every array at once.

The quads are written to the GPU at a draw after an array was written, or after `quadCount`, `imageHandle` or the opacity the batch is drawn at changed. Between those, the quads are drawn from a copy on the GPU, and moving or turning the node, its parents or the camera doesn't write them again. Quads written at consecutive draws are uploaded at each, and are copied once more at the first draw after the writes stop.

The batch is drawn whole whenever it is visible and has quads: it isn't culled to the camera's view, and the GPU discards the quads outside the view. `computeBounds` reads every quad.

The batch uses its image's resource while the image is assigned, and the use ends when the batch is disposed. While its image loads, the batch isn't drawn. After the image's load failed, every quad is drawn solid magenta, and the image's size is 32 by 32 units, which a quad without a size or a region is drawn at, as a `Sprite2d` is.

```haxe
var tiles = world.root.add(new SpriteBatch2d(resources.loadImageData("tiles.png")));
tiles.quadCount = 100;
var positions = tiles.positions, regions = tiles.regions;
for (i in 0...100) {
	positions[i * 2] = (i % 10) * 32;
	positions[i * 2 + 1] = Std.int(i / 10) * 32;
	regions[i * 4 + 2] = regions[i * 4 + 3] = 32;
}
```

```haxe
function new(imageHandle:ResourceHandle<ImageData>)
var imageHandle(default, set):ResourceHandle<ImageData>
var quadCount(default, set):Int
var positions(default, null):BatchFloats
var sizes(get, never):BatchFloats
var rotations(get, never):BatchFloats
var regions(get, never):BatchInts
var tints(get, never):BatchInts
var anchorX:Float
var anchorY:Float
var blend(default, set):BlendMode
function swapQuads(firstIndex:Int, secondIndex:Int):Bool
function copyQuad(fromIndex:Int, toIndex:Int):Bool
function removeQuad(quadIndex:Int):Bool
function trim():Void
```

- `new`: Creates a batch without quads.
  - `imageHandle`: The image every quad draws a region of.
- `imageHandle`: Gets or sets the image every quad draws a region of. With `ResourceHandle.none` the batch isn't drawn.
- `quadCount`: Gets or sets how many quads are drawn, 0 or more. 0 by default.
  Raising the count adds quads at their defaults: at 0, 0, the size of their region, the whole image, unturned and white. Lowering it drops the quads past it. The arrays grow by doubling and don't shrink until `trim` is called, so setting the count each frame doesn't allocate once the arrays are large enough. An array read before the count grows remains the batch's array.
- `positions`: Gets the quads' positions in local units, two values a quad: x, then y. Each quad's anchor is placed at its position. Quad `i`'s x is at index `i * 2`. Written in place. 0, 0 by default.
- `sizes`: Gets the quads' sizes in local units, two values a quad: the width, then the height. Written in place. 0 by default.
  A width or height of 0 is the region's width or height in pixels. A negative width or height mirrors the quad about its anchor. Before the first read of `sizes`, every quad is the size of its region.
- `rotations`: Gets the quads' turns about their anchors in radians, one value a quad, clockwise on the screen, within the node's turn. Written in place. 0 by default.
  Before the first read of `rotations`, every quad is unturned.
- `regions`: Gets the regions of the image the quads draw, in the image's pixels, four values a quad: the left, the top, the width and the height. Written in place. 0 by default.
  Each value is clamped to 0 to 65535. A region of 0 width or 0 height is the whole image. Before the first read of `regions`, every quad draws the whole image.
- `tints`: Gets the tints, the colors the quads' images are multiplied by, `0xAARRGGBB`, one value a quad. Written in place. White by default.
  Before the first read of `tints`, every quad is white.
- `anchorX`: Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's width from its left. 0.5 by default, the middle. The quad turns about the anchor.
- `anchorY`: Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's height from its top. 0.5 by default, the middle. The quad turns about the anchor.
- `blend`: Gets or sets how every quad is combined with what's drawn before it. `Alpha` by default.
  The batch's quads are drawn in draws of their own, after the sprites before the batch, in any blend.
- `swapQuads`: Exchanges two quads' values in every array, and marks the arrays written.
  - `firstIndex`: The index of one quad, 0 to `quadCount` less one.
  - `secondIndex`: The index of the other quad, 0 to `quadCount` less one.
  - returns: False when an index is outside the quads, or the batch is disposed. In that case the batch is unchanged.
- `copyQuad`: Copies one quad's values over another quad's in every array, and marks the arrays written.
  - `fromIndex`: The index of the quad copied, 0 to `quadCount` less one.
  - `toIndex`: The index of the quad written, 0 to `quadCount` less one.
  - returns: False when an index is outside the quads, or the batch is disposed. In that case the batch is unchanged.
- `removeQuad`: Removes a quad: the last quad's values replace the quad's values in every array, and `quadCount` is lowered by one.
  - `quadIndex`: The index of the quad removed, 0 to `quadCount` less one.
  - returns: False when the index is outside the quads, or the batch is disposed. In that case the batch is unchanged.

  _Note that the last quad moves to the removed quad's index, so the order of the quads changes._
- `trim`: Shrinks the arrays to `quadCount` quads, releasing the memory a larger count used. An array read before remains the batch's array, its values retained.
