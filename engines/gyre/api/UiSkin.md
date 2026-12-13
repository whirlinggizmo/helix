# UiSkin

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiSkin.hx`](../src/helix/gyre/UiSkin.hx), `import helix.gyre.UiSkin;`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents a nine-slice image that a panel or a button is drawn with. Its corners are drawn at their size, its edges are stretched along their length, and its middle is stretched both ways.

A button's skin contains its four states stacked from the top, each `cellHeight` pixels tall: normal, focused, pressed and disabled.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{imageHandle:ResourceHandle<ImageData>, left:Int, top:Int, right:Int, bottom:Int, ?cellHeight:Int, ?cellPaddings:Array<Int>}
```

```haxe
final imageHandle:ResourceHandle<ImageData>
final left:Int
final top:Int
final right:Int
final bottom:Int
final cellHeight:Int = 0
final cellPaddings:Array<Int> = null
```

- `imageHandle`: The image.
- `left`: The width of the left edge that isn't stretched, in the image's pixels.
- `top`: The height of the top edge that isn't stretched, in the image's pixels.
- `right`: The width of the right edge that isn't stretched, in the image's pixels.
- `bottom`: The height of the bottom edge that isn't stretched, in the image's pixels.
- `cellHeight`: The height of one state's cell, in the image's pixels, for a button's skin. Optional. 0 by default, which is the image's height, and the one cell is used for every state.
- `cellPaddings`: The count of transparent rows at the bottom of each state's cell, which aren't drawn, in the states' order. A pressed state drawn 4 rows shorter than its cell is `[0, 0, 4, 0]`. Optional. Null by default, which is 0 for every state.
