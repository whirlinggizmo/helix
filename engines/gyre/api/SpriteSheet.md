# SpriteSheet

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SpriteSheet.hx`](../src/helix/gyre/SpriteSheet.hx), `import helix.gyre.SpriteSheet;`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents a sprite sheet: an image, the cells cut from it, and the clips that show its cells in turn, played by `AnimatedSprite2d`.

A sheet is a resource. `Resources.createSpriteSheet` cuts equal cells from an image, counted from the top left along each row, and its clips are added with `addClip`. `Resources.loadSpriteSheet` reads a sheet exported by Aseprite: its frames are the cells, in the file's order, and its tags are the clips.

A clip is a list of frames, each a cell shown for a number of seconds. The sheet retains its image, and the image's use ends when the sheet is released.

```haxe
var imageHandle(default, null):ResourceHandle<ImageData>
var cellCount(get, never):Int
var clipNames(default, null):Array<String>
function hasClip(name:String):Bool
function getFrameCount(name:String):Int
function addClip(name:String, cellIndices:Array<Int>, ?framesPerSecond:Float = 10):Void
```

- `imageHandle`: Gets the image the cells are cut from.
- `cellCount`: Gets the count of cells. A sheet of equal cells counts the whole cells across and down its image, 0 while the image loads or after the image's load failed.
- `clipNames`: Gets the clips' names, in the order they were added. The array is the sheet's own.
- `hasClip`: Returns whether the sheet contains a clip.
  - `name`: The clip's name.
  - returns: True when the sheet contains the clip.
- `getFrameCount`: Returns the count of a clip's frames.
  - `name`: The clip's name.
  - returns: The count, or 0 when the sheet doesn't contain the clip.
- `addClip`: Adds a clip of the sheet's cells, each frame shown for the same time.
  - `name`: The clip's name, which `AnimatedSprite2d.play` accepts.
  - `cellIndices`: The cells shown, in order. The array is copied.
  - `framesPerSecond`: Optional. How many frames are shown a second. 10 by default.
  - throws `String`: A sheet read from a file, an empty name, a name the sheet already contains, an empty list of cells, a negative cell, a cell past the image's last, or a rate that isn't more than 0.

  A cell is counted from the top left along each row. A cell past the image's last is refused once the image is ready, and a cell added while the image loads that turns out to be past it isn't drawn.

  ```haxe
  var sheet = resources.createSpriteSheet(resources.loadImageData("hero.png"), 32, 32);
  sheet.resource.addClip("run", [8, 9, 10, 11], 12);
  ```
