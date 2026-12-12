# TextureRegion2d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/TextureRegion2d.hx`](../src/helix/render/TextureRegion2d.hx), `import helix.render.TextureRegion2d;`

Represents a rectangle of a texture drawn as a sprite: a frame of a sprite sheet, an image on an atlas, or the whole texture, with the point it is placed and turned by.

It is a plain value, created once and drawn often (`Batch2d.drawSprite`, `Batch3d.drawBillboard`); it stores the texture without owning it. Its origin is the point `drawSprite` places at the provided position and turns about when the call doesn't provide one: its top left when omitted, as a texture is placed by `drawTexture`, so a sheet's frames of one character, which share their feet's place, receive it once.

```haxe
var walk = TextureRegion2d.split(sheet, 32, 48, 0, 0, 6, 16, 46); // six frames, placed by their feet
var coin = TextureRegion2d.fromTexture(coinTexture, 8, 8); // the whole texture, turned about its middle
batch.drawSprite(walk[frame], x, y);
batch.drawSprite(coin, coinX, coinY, spin);
```

```haxe
function new(texture:Texture2d, regionX:Float, regionY:Float, regionWidth:Float, regionHeight:Float, ?originX:Float = 0., ?originY:Float = 0.)
static function split(texture:Texture2d, frameWidth:Float, frameHeight:Float, ?margin:Float = 0., ?spacing:Float = 0., ?frameCount:Int, ?originX:Float = 0., ?originY:Float = 0.):Array<TextureRegion2d>
static function fromTexture(texture:Texture2d, ?originX:Float = 0., ?originY:Float = 0.):TextureRegion2d
final texture:Texture2d
final regionX:Float
final regionY:Float
final regionWidth:Float
final regionHeight:Float
final originX:Float
final originY:Float
```

- `new`: Creates a region of a texture.
  - `texture`: The texture.
  - `regionX`: The left edge, in texels from the texture's left.
  - `regionY`: The top edge, in texels from the texture's top.
  - `regionWidth`: The width, in texels.
  - `regionHeight`: The height, in texels.
  - `originX`: Optional. The origin across, in texels from the region's left; defaults to 0. Half the width centers it.
  - `originY`: Optional. The origin down, in texels from the region's top; defaults to 0.
- `split`: Returns the frames of a sprite sheet laid out in a grid: row by row, left to right, top to bottom.
  - `texture`: The sheet.
  - `frameWidth`: Each frame's width, in texels.
  - `frameHeight`: Each frame's height, in texels.
  - `margin`: Optional. The texels around the grid, at the sheet's edges; defaults to 0.
  - `spacing`: Optional. The texels between two frames; defaults to 0.
  - `frameCount`: Optional. How many frames there are, for a last row not full; every whole frame that fits when omitted.
  - `originX`: Optional. Each frame's origin across, in texels from its left; defaults to 0.
  - `originY`: Optional. Each frame's origin down, in texels from its top; defaults to 0.
  - returns: The frames' regions.
  - throws `String`: A frame size of 0 or less.
- `fromTexture`: Returns a region of a whole texture, placed and turned by a point of it.
  - `texture`: The texture.
  - `originX`: Optional. The origin across, in texels from the texture's left; defaults to 0. Half its width centers it.
  - `originY`: Optional. The origin down, in texels from the texture's top; defaults to 0.
  - returns: The region.
- `texture`: Gets the texture.
- `regionX`: Gets the region's left edge, in texels from the texture's left.
- `regionY`: Gets the region's top edge, in texels from the texture's top.
- `regionWidth`: Gets the region's width, in texels.
- `regionHeight`: Gets the region's height, in texels.
- `originX`: Gets the point it is placed and turned by when a draw doesn't provide one, across, in texels from the region's left: 0 when omitted.
- `originY`: Gets the point it is placed and turned by when a draw doesn't provide one, down, in texels from the region's top: 0 when omitted.
