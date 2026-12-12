# AnimatedSprite2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimatedSprite2d.hx`](../src/helix/gyre/AnimatedSprite2d.hx), `import helix.gyre.AnimatedSprite2d;`, extends `Sprite2d`

Represents a sprite that plays the clips of a sprite sheet (`SpriteSheet`): a character's run, a coin's spin, an explosion.

While the sprite has a sheet, its `imageHandle` is the sheet's image and its region is the cell of the frame shown, both set by the sprite. Before a clip is played, and after `stop`, the cell shown last is drawn, the sheet's first cell at the start. Without a size, the sprite is drawn at the cell's size in pixels. A trimmed frame of Aseprite's is drawn at its place in its untrimmed source, the source sized by `width` and `height` and placed at the anchor.

A clip advances once a frame, after the fixed steps and before `update`, by the frame's seconds times `speed`, so `update` reads the frame drawn. Each frame is shown for its own time. The sprite follows its `Node2d.processMode`: while the scene is paused, a pausable sprite stands still where it is. A sprite advances while it is in one of the current scene's layers, whether or not it is visible.

The sprite uses its sheet's resource while the sheet is assigned, and the use ends when the sprite is disposed. While the sheet or its image loads, the sprite isn't drawn and a clip played waits, starting from its first frame once the sheet is ready. After the sheet's load failed, the sprite is drawn solid magenta, 32 by 32 units without a size, as a `Sprite2d` of a failed image is. A sheet loaded again after its file changed, or another sheet assigned, continues the clip playing at its frame. A clip the sheet doesn't contain stops the sprite, and the clip's name is logged.

```haxe
var hero = world.root.add(new AnimatedSprite2d(resources.loadSpriteSheet("hero.json")));
hero.play("run");
```

```haxe
function new(?sheetHandle:ResourceHandle<SpriteSheet>)
var sheetHandle(default, set):ResourceHandle<SpriteSheet>
var speed(default, set):Float
var clip(default, null):String
var frame(default, null):Int
var finished(default, null):Bool
function play(clip:String, ?loop:Bool = true):Void
function stop():Void
```

- `new`: Creates a sprite that doesn't play a clip.
  - `sheetHandle`: Optional. The sheet's handle, from `Resources.createSpriteSheet` or `Resources.loadSpriteSheet`. Without a sheet, the sprite is drawn as a `Sprite2d` is.
- `sheetHandle`: Gets or sets the sheet whose clips are played, or `ResourceHandle.none`. The sprite retains it. Assigning another sheet continues the clip playing in the new sheet, at its frame. Assigning `ResourceHandle.none` stops the clip, and the sprite retains the image and the region it drew.
- `speed`: Gets or sets how fast the clips play. 1 by default. 2 plays them twice as fast, and at 0 the clip stands still. A negative speed is clamped to 0.
- `clip`: Gets the name of the clip playing or finished, or an empty string after `stop` and before the first `play`.
- `frame`: Gets the frame of the clip shown, from 0 to the clip's frame count less one (`SpriteSheet.getFrameCount`). 0 without a clip.
- `finished`: Gets a value indicating whether the clip, played once, has shown its last frame for that frame's time. The last frame remains drawn. False while a clip plays, and false for a clip that loops.
- `play`: Plays a clip of the sheet from its first frame. A play of the clip playing continues it where it is, so `play` is called each frame a state lasts. A play of a finished clip starts it again.
  - `clip`: The clip's name, as `SpriteSheet.clipNames` lists it.
  - `loop`: Optional. Whether the clip starts again after its last frame. True by default. Played once, the clip stops at its last frame and `finished` is set.

  A clip the sheet doesn't contain is refused and logged, and the sprite is unchanged. While the sheet loads, the clip is played from its first frame once the sheet is ready.
- `stop`: Stops the clip. The sprite draws the cell it drew, `clip` is an empty string and `frame` is 0.
