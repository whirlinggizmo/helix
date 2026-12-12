# helix.gyre

[Back to the library](README.md)

## AnimatedSprite2d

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

## AnimationData

*class* in [`engines/gyre/src/helix/gyre/AnimationData.hx`](../src/helix/gyre/AnimationData.hx), `import helix.gyre.AnimationData;`

Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they are added to it (`Model3d.addAnimations`).

```haxe
var animations(default, null):Array<Animation3d>
```

- `animations`: Gets the animations, in the asset's order. The array is the resource's own.

## AnimationLayer3d

*class* in [`engines/gyre/src/helix/gyre/AnimationLayer3d.hx`](../src/helix/gyre/AnimationLayer3d.hx), `import helix.gyre.AnimationLayer3d;`

Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. A layer follows its model's `Node3d.processMode`: while the scene is paused, the layer of a pausable model is stopped where it is, and its state is still `Playing`. A layer advances while its model is in one of the current scene's layers (`Scene.layers`), by the game's seconds, or by the real seconds when the model's mode is `Always`.

```haxe
var bone(default, null):String
var animationName(default, null):String
var state(default, null):PlayState
var time(default, set):Float
var speed(default, set):Float
var weight(default, set):Float
var onComplete:String -> Void
function play(animationName:String, ?blendSeconds:Float = 0.2, ?loop:Bool = true):Bool
function setBone(bone:String, ?blendSeconds:Float = 0.2):Bool
function pause():Void
function resume():Void
function stop(?blendSeconds:Float = 0.2):Void
```

- `bone`: Gets the name of the bone the layer starts at, or null for a layer that poses every bone, such as `Model3d.base`. It is changed by `setBone`.
- `animationName`: Gets the name of the animation playing, or null when the layer is stopped.
- `state`: Gets the layer's state.
- `time`: Gets or sets the time in the animation, in seconds, from 0 to the animation's length, clamped.
- `speed`: Gets or sets how fast the animation plays. 1 by default. At 0 the animation is stopped where it is. A negative speed is clamped to 0.
- `weight`: Gets or sets how strongly the layer's pose replaces the pose of the layers before it, from 0 to 1, clamped. 1 by default.
- `onComplete`: Gets or sets the function called with the animation's name when an animation that doesn't loop reaches its end, or null. Null by default.
- `play`: Plays an animation from its start, blended from the pose before it.
  - `animationName`: The animation's name, as listed by `Model3d.animationNames`.
  - `blendSeconds`: Optional. The seconds over which the pose before it is blended out. 0.2 by default.
  - `loop`: Optional. Whether the animation loops. True by default.
  - returns: False when the model doesn't contain the animation. In that case the layer is unchanged.

  A play during another play's blend is blended from the pose as blended at that moment, which stands still while it is blended out.
- `setBone`: Changes the bones the layer poses while its animation plays on where it is, so an attack moves from the whole body to the upper body when the character starts to move. The bones it gains or loses are blended in or out.
  - `bone`: The name of the bone the layer starts at, or null for every bone.
  - `blendSeconds`: Optional. The seconds over which the change is blended. 0.2 by default.
  - returns: False when the skeleton doesn't contain the bone. In that case the layer is unchanged.
- `pause`: Pauses the layer where it is: the animation, a blend from the pose before, the layer's blend in or out and a change of its bone stand still until `resume`.
- `resume`: Continues a paused animation.
- `stop`: Stops the animation. The layer is blended out, so that only the layers before it are applied.
  - `blendSeconds`: Optional. The seconds over which the layer is blended out. 0.2 by default.

## Application

*class* in [`engines/gyre/src/helix/gyre/Application.hx`](../src/helix/gyre/Application.hx), `import helix.gyre.Application;`

Represents an application: its window, its loop, its services and the scene being played.

One `Application` is constructed, and `run` is called with its first scene. The loop is owned by the application from then on. Each frame the input is read, `Scene.fixedUpdate` is called once for each fixed step due, `Scene.update` is called once, and the scene is drawn. A frame's time is capped at a quarter of a second, so a backlog of steps isn't executed after a long stall.

An application includes only the parts it uses. A service on `Application` is constructed when it is first read, and a part of `Resources` when its first load is requested, so an application that never loads a model doesn't include the code that reads one.

In a page, the frames are requested from the browser. A phone's browser discards a page's WebGL context in the background. The context is restored when the page is displayed again: every texture, mesh and shader is created again in place, and the nodes are drawn as before.

```haxe
import helix.gyre.Application;

class Main {
	static function main() {
		new Application({title: "Wardens", designWidth: 1280, designHeight: 720}).run(new TitleScene());
	}
}
```

```haxe
function new(options:ApplicationOptions)
var scene(default, null):Scene
var pauseWhenUnfocused:Bool
var failedLoadsDisplayed(get, set):Bool
var assets(get, never):Assets
var resources(default, null):Resources
var masterAudio(get, never):AudioGroup
var touched(get, never):Bool
var pointer(get, never):Pointer
var actions(get, never):Actions
var window(get, never):Window
var saves(get, never):Saves
var config(get, never):Config
var random(get, never):Random
var fps(get, never):Float
function createAudioGroup(?parent:AudioGroup):AudioGroup
function run(first:Scene):Void
function changeScene(next:Scene, ?transition:SceneTransition):Void
function quit():Void
```

- `new`: Opens the window, at the design size natively, and creates the loop. The scenes are played once `run` is called.
  - `options`: The title, the design size and the fixed step.
- `scene`: Gets the current scene, or null before `run` is called.
- `pauseWhenUnfocused`: Gets or sets a value indicating whether the current scene is paused while the window isn't focused (`Scene.pausedNow`). False by default.
- `failedLoadsDisplayed`: Gets or sets a value indicating whether a scene's failed loads are displayed on the screen. False by default: a failed load is logged with the asset's path and the reason. When it is true, the failures of a scene that isn't entered are also listed at the top left of the window, in the built-in font, until the next `changeScene`. The list is included in an application only when the application sets this.
- `assets`: Gets the asset service, by which an asset's bytes are read. Resources are requested from `resources` instead.
- `resources`: Gets the application's resources: the models, images, sounds, fonts and text loaded from its assets.
- `masterAudio`: Gets the group that every sound is played in, directly or through another group. Its volume and `muted` apply to every `AudioPlayer`.
- `touched`: Gets a value indicating whether the screen has been touched in this session. Touch controls are displayed once it is true.
- `pointer`: Gets the pointer: the mouse, or the first finger down. It is read in `Scene.update`.
- `actions`: Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and is read by its name (`actions.isPressed("pause")`). The UI's actions are bound already. "ui-up", "ui-down", "ui-left" and "ui-right" are bound to the arrow keys and a gamepad's directional pad. "ui-press" is bound to Enter, Space and a gamepad's bottom button.
- `window`: Gets the window as the application draws in it: the design size, its fit to the window, and fullscreen (`window.requestFullscreen`). It is the services' `Window`, over the platform's.
- `saves`: Gets the saves, which are retained between sessions: in the browser's storage in a page, and in the user's data directory natively. In an application that reads them, they are loaded before the first scene's `preload` is called, so they are read at once, and written when the application ends. `saves.flush` writes them sooner.
- `config`: Gets the options the application was started with: the command line natively, and the page's query in a page. `--enemies=200` and `?enemies=200` are read alike.
- `random`: Gets the application's random number generator. It is seeded from the option `seed` when that is provided, and from the clock otherwise. The same seed produces the same numbers on every target.
- `fps`: Gets the frames drawn a second, averaged over the last half second.
- `createAudioGroup`: Creates a group of sounds, such as the music or the effects, with its own volume. An `AudioPlayer` is assigned it as its `group`.
  - `parent`: Optional. The group it is under. `masterAudio` by default.
  - returns: The group, at volume 1.
- `run`: Starts the loop with the first scene. In a page, this returns at once and each frame is requested from the browser. Natively, it returns once the application has quit.
  - `first`: The first scene. The resources requested in its `preload` are ready before its `enter` is called.
- `changeScene`: Replaces the current scene at the end of the frame. The next scene's `preload` is called, and the current scene plays on while the resources it requested load. Then the current scene's `exit` is called and its nodes and audio players are disposed, and the next scene's `enter` is called. A resource that both scenes request isn't loaded again.
  - `next`: The scene to play.
  - `transition`: Optional. How the change is displayed. `Cut` by default.

  A `Fade` starts at once: over its first half the view is covered by its color as the current scene plays, and the scene changes once the color covers the view and the next scene's resources are ready, the color retained while they load. Over its second half the color uncovers the next scene. When the next scene's load fails, the color uncovers the current scene. With `failedLoadsDisplayed` set, the failed loads are listed over it until the next `changeScene`.
- `quit`: Ends the application at the end of the frame. The current scene's `exit` is called first.
  _Note that a page can't close its own tab: in a page the loop is stopped and the last frame remains on the canvas._

## ApplicationOptions

*class* in [`engines/gyre/src/helix/gyre/ApplicationOptions.hx`](../src/helix/gyre/ApplicationOptions.hx), `import helix.gyre.ApplicationOptions;`

Represents the settings an `Application` is constructed with.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{title:String, designWidth:Int, designHeight:Int, ?fit:WindowFit, ?fixedStep:Float, ?resizable:Bool, ?vsync:Bool}
```

```haxe
final title:String
final designWidth:Int
final designHeight:Int
final fit:WindowFit = Expand
final fixedStep:Float = 1 / 60
final resizable:Bool = true
final vsync:Bool = true
```

- `title`: The window's title.
- `designWidth`: The design width, in design pixels. UI nodes are laid out in this width, and the 3D view is framed for it.
- `designHeight`: The design height, in design pixels.
- `fit`: How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or height is displayed rather than bordered.
- `fixedStep`: The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times a frame as the frame's time requires.
- `resizable`: Whether the window may be resized. Optional, true by default.
- `vsync`: Whether presenting a frame waits for the display's refresh as the window opens. Optional, true by default. False presents each frame as soon as it is drawn, and the frame may tear. `application.window.vsync` changes it while the application runs. In a page the browser paces the frames, and it is ignored.

## AudioPlayer

*class* in [`engines/gyre/src/helix/gyre/AudioPlayer.hx`](../src/helix/gyre/AudioPlayer.hx), `import helix.gyre.AudioPlayer;`

Represents a sound the application plays: a sound's data or a stream, with its group, volume, pitch, pan and loop.

A player is an object, the application's own, and its sound is a resource, assigned by its handle. A sound whose handle isn't ready when it's played is started once it is ready. Each `play` of a sound's data starts another voice while the ones before it play on, so a shot fired often overlaps itself. A stream has a single voice, and `play` starts it again.

Every sound is played by a player, and a player belongs to the scene whose code creates it: in its `preload`, `enter`, `fixedUpdate`, `update` or `exit`, or in a timer's or a tween's callback. The player is disposed with that scene unless `dispose` is called sooner, as the scene's nodes are. A player doesn't continue into the next scene: each scene plays its own music. The first player, or the first group (`Application.createAudioGroup`), installs the application's audio.

While the scene is paused, the voices of a player whose `processMode` is `Pausable` are stopped where they are and continue once the pause ends, the player's `state` still `Playing`. A `play` while the scene is paused starts once the pause ends. While the window is hidden, every player's voices are stopped in the same way, whatever its `processMode`.

```haxe
import helix.gyre.AudioPlayer;

var shot = new AudioPlayer(resources.loadAudioData("assets/sounds/shot.wav"));
shot.group = effects;
shot.play();

var music = AudioPlayer.fromStream(resources.loadAudioStream("assets/sounds/music.ogg"));
music.processMode = Always;
music.loop = true;
music.volume = 0.5;
music.play();
```

```haxe
function new(?audioDataHandle:ResourceHandle<AudioData>)
static function fromStream(audioStreamHandle:ResourceHandle<AudioStream>):AudioPlayer
var audioDataHandle(default, set):ResourceHandle<AudioData>
var audioStreamHandle(default, set):ResourceHandle<AudioStream>
var group:AudioGroup
var volume(default, set):Float
var pitch(default, set):Float
var pan(default, set):Float
var loop:Bool
var processMode:ProcessMode
var state(default, null):PlayState
function play():Void
function pause():Void
function resume():Void
function stop():Void
function dispose():Void
```

- `new`: Creates a player, `Stopped`, that belongs to the scene whose code runs.
  - `audioDataHandle`: Optional. The handle of the sound's data, from `Resources.loadAudioData` or `Resources.createAudioData`. A player without a sound isn't heard.
  - throws `String`: When a scene's code isn't running.
- `fromStream`: Creates a player of a stream, which is read from its asset as it plays, as music is. The player belongs to the scene whose code runs.
  - `audioStreamHandle`: The stream's handle, from `Resources.loadAudioStream`.
  - returns: The player.
  - throws `String`: When a scene's code isn't running.
- `audioDataHandle`: Gets or sets the handle of the sound's data, `ResourceHandle.none` when the player is created without one. A change applies to the voices started after it.
- `audioStreamHandle`: Gets or sets the handle of the stream played in place of a sound's data, `ResourceHandle.none` for a player of a sound's data. Setting it stops the stream's voice.
- `group`: Gets or sets the group the player's voices are played in, or null for `Application.masterAudio`. Null by default. A change applies to the voices started after it.
- `volume`: Gets or sets the volume of the player's voices, from 0 to 1, clamped. 1 by default. A change is heard at once on the voices playing.
- `pitch`: Gets or sets the pitch of the player's voices, as a factor of the sound's own, from 0.25 to 4, clamped. 1 by default. A change is heard at once on the voices playing.
- `pan`: Gets or sets where the player's voices are heard, from -1 at the left to 1 at the right, clamped. 0 by default. A change is heard at once on the voices playing.
- `loop`: Gets or sets a value indicating whether a voice starts again at its end. False by default. A change applies to the voices started after it.
- `processMode`: Gets or sets the player's process mode: whether its voices stop while the scene is paused. `Pausable` by default. `Always` is set on a player heard while the scene is paused, such as the music. `Inherit` is the scene's own mode, `Pausable`.
- `state`: Gets the player's state. It is `Playing` while one of its voices plays or waits to start, also while the scene's pause stops the voices, and `Complete` once the last has ended. It is `Paused` after `pause` alone.
- `play`: Plays the sound from its start. Another voice is started for a sound's data, and a stream's voice is started again. The voices of a paused player are stopped first. A sound whose handle isn't ready, or a player whose voices the scene's pause stops, starts once the sound is ready and the pause has ended.
- `pause`: Pauses the player's voices where they are. The state is `Paused` until `resume`, `play` or `stop`, and the scene's pause doesn't change it.
- `resume`: Continues the paused voices.
- `stop`: Stops the player's voices.
- `dispose`: Stops the player's voices and releases its use of its sound. The player isn't used after it: a call on a disposed player is refused and logged. A player is disposed with its scene, so this is called only for a player released while the scene plays.

## BatchFloats

*abstract* in [`engines/gyre/src/helix/gyre/BatchFloats.hx`](../src/helix/gyre/BatchFloats.hx), `import helix.gyre.BatchFloats;`

Represents an array of a batch's values in floats, such as `UiImageBatch.positions`, read and written by index.

An application sets the batch's `quadCount`, then reads and writes each quad's values by index, as an `Array<Float>`'s are. The batch notices the writes, and writes its quads to the GPU at its next draw. A `for` loop reads the values of the batch's quads.

The length is the number of values the batch has room for. The length grows with the batch's `quadCount` and shrinks at its `trim`.

```haxe
var length(get, never):Int
function get(index:Int):Float
function set(index:Int, value:Float):Float
function iterator():BatchFloatsIterator
function fill(value:Float):Void
function copyFrom(source:Array<Float>, start:Int, count:Int):Bool
```

- `length`: Gets the number of values: the quads the batch has room for, times the values of a quad.
- `get`: Returns the value at an index.
  - `index`: The value's index, 0 to `length` less one.
  - returns: The value.
- `set`: Sets the value at an index, and marks the array written.
  - `index`: The value's index, 0 to `length` less one.
  - `value`: The value.
  - returns: The value.
- `iterator`: Returns an iterator over the values of the batch's quads, first to last, for a `for` loop.
  - returns: The iterator.

  The values past the batch's `quadCount` are left out. A `for` loop over the array is compiled to a loop over the indices, without an iterator object.
- `fill`: Sets every value of the batch's quads to a value, and marks the array written. The values past the batch's `quadCount` are unchanged.
  - `value`: The value.
- `copyFrom`: Copies values from the start of an array into the array at an index, and marks the array written.
  - `source`: The values to copy.
  - `start`: The index of the first value written, 0 or more.
  - `count`: The number of values copied, 0 or more.
  - returns: False when `start` and `count` reach outside the values of the batch's quads, or when `count` is more than the source's length. In that case the array is unchanged.

## BatchFloatsIterator

*class* in [`engines/gyre/src/helix/gyre/BatchFloatsIterator.hx`](../src/helix/gyre/BatchFloatsIterator.hx), `import helix.gyre.BatchFloatsIterator;`

Represents a `for` loop's place in the values of a `BatchFloats`. A loop over a `BatchFloats` calls the iterator's inlined members, and the compiler retains the iterator's fields in locals.

```haxe
function new(values:Array<Float>, valueCount:Int)
function hasNext():Bool
function next():Float
```

- `new`: Creates an iterator over the first values of an array.
  - `values`: The values.
  - `valueCount`: The number of values read.
- `hasNext`: Returns whether a value remains.
  - returns: True while a value remains.
- `next`: Returns the next value, and moves past the value.
  - returns: The value.

## BatchInts

*abstract* in [`engines/gyre/src/helix/gyre/BatchInts.hx`](../src/helix/gyre/BatchInts.hx), `import helix.gyre.BatchInts;`

Represents an array of a batch's values in integers, such as `UiImageBatch.tints`, read and written by index.

An application sets the batch's `quadCount`, then reads and writes each quad's values by index, as an `Array<Int>`'s are. The batch notices the writes, and writes its quads to the GPU at its next draw. A `for` loop reads the values of the batch's quads.

The length is the number of values the batch has room for. The length grows with the batch's `quadCount` and shrinks at its `trim`.

```haxe
var length(get, never):Int
function get(index:Int):Int
function set(index:Int, value:Int):Int
function iterator():BatchIntsIterator
function fill(value:Int):Void
function copyFrom(source:Array<Int>, start:Int, count:Int):Bool
```

- `length`: Gets the number of values: the quads the batch has room for, times the values of a quad.
- `get`: Returns the value at an index.
  - `index`: The value's index, 0 to `length` less one.
  - returns: The value.
- `set`: Sets the value at an index, and marks the array written.
  - `index`: The value's index, 0 to `length` less one.
  - `value`: The value.
  - returns: The value.
- `iterator`: Returns an iterator over the values of the batch's quads, first to last, for a `for` loop.
  - returns: The iterator.

  The values past the batch's `quadCount` are left out. A `for` loop over the array is compiled to a loop over the indices, without an iterator object.
- `fill`: Sets every value of the batch's quads to a value, and marks the array written. The values past the batch's `quadCount` are unchanged.
  - `value`: The value.
- `copyFrom`: Copies values from the start of an array into the array at an index, and marks the array written.
  - `source`: The values to copy.
  - `start`: The index of the first value written, 0 or more.
  - `count`: The number of values copied, 0 or more.
  - returns: False when `start` and `count` reach outside the values of the batch's quads, or when `count` is more than the source's length. In that case the array is unchanged.

## BatchIntsIterator

*class* in [`engines/gyre/src/helix/gyre/BatchIntsIterator.hx`](../src/helix/gyre/BatchIntsIterator.hx), `import helix.gyre.BatchIntsIterator;`

Represents a `for` loop's place in the values of a `BatchInts`. A loop over a `BatchInts` calls the iterator's inlined members, and the compiler retains the iterator's fields in locals.

```haxe
function new(values:Array<Int>, valueCount:Int)
function hasNext():Bool
function next():Int
```

- `new`: Creates an iterator over the first values of an array.
  - `values`: The values.
  - `valueCount`: The number of values read.
- `hasNext`: Returns whether a value remains.
  - returns: True while a value remains.
- `next`: Returns the next value, and moves past the value.
  - returns: The value.

## BlendMode

*enum* in [`engines/gyre/src/helix/gyre/BlendMode.hx`](../src/helix/gyre/BlendMode.hx), `import helix.gyre.BlendMode;`

Specifies how a surface's color is combined with what's drawn behind it.

- `Opaque`: What's behind the surface is covered. The surface's alpha is ignored.
- `Alpha`: The surface is mixed with what's behind it by its alpha.
- `Add`: The surface's color, scaled by its alpha, is added to what's behind it, so that crossing surfaces glow.

## Body2d

*class* in [`engines/gyre/src/helix/gyre/Body2d.hx`](../src/helix/gyre/Body2d.hx), `import helix.gyre.Body2d;`, extends `Collider2d`

Represents a collider that moves by its velocity, sliding along what is solid: a player, an enemy, a bullet.

It moves in the fixed step, after `Scene.fixedUpdate`, while its scene is entered and not paused (a body that runs `Always` continues), and is drawn between its last two steps. It is stopped by solid colliders and by the tiles of a solid layer (`TileLayer2d.solid`) at any speed. Bodies pass through each other, and touch (`Collider2d.onEnter`).

An application extends it, and adds what is drawn under it:

```haxe
class Player extends Body2d {
	public function new(image:ResourceHandle<ImageData>) {
		super(Rectangle(12, 20));
		add(new Sprite2d(image));
		gravity = 900;
	}

	// Called from the scene's update, where a key pressed is read once. A jump is allowed a tenth of a second after
	// walking off a ledge.
	public function control(actions:Actions) {
		velocity.x = actions.getAxis("left", "right") * 120;
		if (airTime < .1 && actions.isPressed("jump"))
			velocity.y = -320;
	}
}
```

The shape stays upright, whatever the turn of the node and of those above it. Its size is scaled as they are. A body placed inside a solid is moved out of it the shortest way, at most to the next solid. The application may place it elsewhere at any time. A body isn't added under another body.

With `gravity`, a body walks: it stands still on a slope up to `maxSlope`, retains its speed along one, and follows the ground down one instead of leaving it. A steeper slope is a wall that it slides down. Without gravity it slides along every surface alike, as for a view from above.

```haxe
function new(shape:ColliderShape2d)
var velocity(default, null):Vector2
var gravity:Float
var maxFallSpeed:Float
var pushable:Bool
var maxSlope(default, set):Float
var grounded(default, null):Bool
var blockedX(default, null):Int
var blockedY(default, null):Int
var airTime(get, never):Float
```

- `new`: Creates a body at rest.
  - `shape`: The shape, upright.
- `velocity`: Gets the velocity, in the layer's units a second, set in place (`body.velocity.x = 120`). The part of it against a surface that the body meets is removed from it. One that isn't a number is set to 0.
- `gravity`: Gets or sets how much the velocity grows downward, in units a second each second. 0 by default, for a view from above. Below 0 it grows upward.
- `maxFallSpeed`: Gets or sets the most the velocity is downward, in units a second. Unlimited by default.
- `pushable`: Gets or sets a value indicating whether the bodies it overlaps push it aside, as a crowd spreads. False by default: they pass through it. Two such bodies push each other by half, and one that isn't pushable isn't moved. A body with gravity is pushed across only.
- `maxSlope`: Gets or sets the steepest ground the body walks on, in radians: π/4, 45 degrees, by default. A surface is ground when it faces up within this angle, a slope exactly this steep included.
  Clamped to 0 to π/2: at 0 only flat ground is ground, and at π/2 a wall is ground too. A value that isn't a number is set to 0.

  Whether a `Collider2d.oneWay` stops the body is the collider's own rule, 45 degrees, whatever this angle.
- `grounded`: Gets a value indicating whether the body stands on ground, as its last step ended: a surface that faces up within `maxSlope`. It is false while the body moves upward by its own velocity.
- `blockedX`: Gets the side on which the last step met a wall: -1 on the left, 1 on the right, and 0 without one.
- `blockedY`: Gets whether the last step met a ceiling, -1, or ground, 1. 0 without either.
- `airTime`: Gets the seconds since the body walked off the ground, 0 while it is grounded: `airTime < 0.1` allows a jump a tenth of a second after walking off a ledge.
  A jump, `velocity.y` set up (below 0), sets it to infinity from that moment until the body is grounded again, whether the body jumped from the ground or after walking off it. So a second jump in the air isn't allowed, past the top of the jump too. Rising on a moving platform, and walking up or down a slope, isn't a jump.

  It is counted in the fixed steps. Infinite until the body is first grounded.

## Body3d

*class* in [`engines/gyre/src/helix/gyre/Body3d.hx`](../src/helix/gyre/Body3d.hx), `import helix.gyre.Body3d;`, extends `Collider3d`

Represents a collider that moves by its velocity, sliding along what is solid: a player, an enemy, a ball.

It moves in the fixed step, after `Scene.fixedUpdate`, while its scene is entered and not paused (a body that runs `Always` continues), and is drawn between its last two steps. It is stopped by solid colliders at any speed. Bodies pass through each other, and touch (`Collider3d.onEnter`).

An application extends it, and adds what is drawn under it:

```haxe
class Player extends Body3d {
	public function new(robot:ResourceHandle<ModelData>) {
		super(Capsule(0.4, 1.8));
		add(new Model3d(robot)).transform.position.y = -0.9;
		gravity = 20;
		stepHeight = 0.3;
	}

	// Called from the scene's update, where a key pressed is read once. A jump is allowed a tenth of a second after
	// walking off a ledge.
	public function control(actions:Actions) {
		velocity.x = actions.getAxis("left", "right") * 5;
		velocity.z = actions.getAxis("forward", "back") * 5;
		if (airTime < .1 && actions.isPressed("jump"))
			velocity.y = 8;
	}
}
```

The shape stays upright, whatever the turn of the node and of those above it: a box's sides along the layer's axes, and a capsule along its y. Its size is scaled as they are. A body placed inside a solid is moved out of it the shortest way, at most to the next solid. The application may place it elsewhere at any time. A body isn't added under another body. A body standing on a moving solid is moved with it, and isn't turned with it.

With `gravity`, a body walks: it stands still on a slope up to `maxSlope`, retains its speed along one, and follows the ground down one instead of leaving it. A steeper slope is a wall that it slides down. A step up to `stepHeight` is climbed. Without gravity it slides along every surface alike, as in space or under water.

```haxe
function new(shape:ColliderShape3d)
var velocity(default, null):Vector3
var gravity:Float
var maxFallSpeed:Float
var pushable:Bool
var maxSlope(default, set):Float
var stepHeight(default, set):Float
var grounded(default, null):Bool
var blockedX(default, null):Int
var blockedY(default, null):Int
var blockedZ(default, null):Int
var airTime(get, never):Float
```

- `new`: Creates a body at rest.
  - `shape`: The shape, upright.
- `velocity`: Gets the velocity, in the layer's units a second, set in place (`body.velocity.x = 5`). The part of it against a surface that the body meets is removed from it. One that isn't a number is set to 0.
- `gravity`: Gets or sets how much the velocity grows downward, along -y, in units a second each second. 0 by default, as in space. Below 0 it grows upward.
- `maxFallSpeed`: Gets or sets the most the velocity is downward, in units a second. Unlimited by default.
- `pushable`: Gets or sets a value indicating whether the bodies it overlaps push it aside, as a crowd spreads. False by default: they pass through it. Two such bodies push each other by half, and one that isn't pushable isn't moved. A body with gravity is pushed across only, along x and z.
- `maxSlope`: Gets or sets the steepest ground the body walks on, in radians: π/4, 45 degrees, by default. A surface is ground when it faces up within this angle, a slope exactly this steep included.
  Clamped to 0 to π/2: at 0 only flat ground is ground, and at π/2 a wall is ground too. A value that isn't a number is set to 0.

  Whether a `Collider3d.oneWay` stops the body is the collider's own rule, 45 degrees, whatever this angle.
- `stepHeight`: Gets or sets the highest step the body climbs as it walks, in the layer's units: 0 by default, so it doesn't climb any. A body with gravity that walks into a wall whose top is at most this far above its bottom, with ground on top, is placed on that ground and continues. Walking off ground onto ground at most this far below, it is placed on that ground, grounded, as it follows a slope down. A slope too steep to walk up isn't climbed by steps. Any shape climbs, a sphere and a capsule as a box: their round bottoms climb only a little by themselves. A value below 0 or not a number is set to 0.
- `grounded`: Gets a value indicating whether the body stands on ground, as its last step ended: a surface that faces up within `maxSlope`. It is false while the body moves upward by its own velocity.
- `blockedX`: Gets the side across x on which the last step met a wall: -1 toward -x, 1 toward +x, and 0 without one. A wall turned between x and z counts on both.
- `blockedY`: Gets whether the last step met a ceiling, 1, or ground, -1. 0 without either.
- `blockedZ`: Gets the side across z on which the last step met a wall: -1 toward -z, 1 toward +z, and 0 without one.
- `airTime`: Gets the seconds since the body walked off the ground, 0 while it is grounded: `airTime < 0.1` allows a jump a tenth of a second after walking off a ledge.
  A jump, `velocity.y` set up (above 0), sets it to infinity from that moment until the body is grounded again, whether the body jumped from the ground or after walking off it. So a second jump in the air isn't allowed, past the top of the jump too. Rising on a moving platform, and walking up or down a slope or a step, isn't a jump.

  It is counted in the fixed steps. Infinite until the body is first grounded.

## Camera2d

*class* in [`engines/gyre/src/helix/gyre/Camera2d.hx`](../src/helix/gyre/Camera2d.hx), `import helix.gyre.Camera2d;`, extends `Node2d`

Represents the view a 2D layer's nodes are drawn through. A layer has one, `Layer2d.camera`.

The camera's position is the middle of the view, in the layer's units, and its rotation turns the view: the layer is drawn turned the other way. Its scale is ignored, and `zoom` sizes what it displays. The view is the window's visible area, so a larger window displays more of the layer at the same zoom.

A new layer's camera is placed so the layer's origin is the window's top left corner: its position is half the visible area's size, and a node at 100, 80 is drawn where a `UiImage` at 100, 80 is. A camera whose position the application doesn't change follows the window's size, so the origin remains at the top left corner after a resize. Once the application moves the camera, or calls `follow` or `fit`, the camera stays where it is set.

```haxe
function new()
var zoom(default, set):Float
var target(default, null):Node2d
var followOffset(default, null):Vector2
var followSmoothing(default, set):Float
function follow(target:Node2d, offsetX:Float, offsetY:Float):Void
function setDeadZone(width:Float, height:Float):Void
function setBounds(left:Float, top:Float, right:Float, bottom:Float):Void
function clearBounds():Void
function fit(left:Float, top:Float, width:Float, height:Float):Void
function shake(amount:Float):Void
function isInView(x:Float, y:Float, ?margin:Float = 0):Bool
```

- `new`: Creates a camera at the origin, at a zoom of 1. A layer's camera is created with the layer.
- `zoom`: Gets or sets how many design pixels one unit is drawn as, from 0.01 to 100, clamped. 1 by default. 2 draws everything twice as large, about the view's middle.
- `target`: Gets the node followed, or null when the camera isn't following one.
- `followOffset`: Gets the offset of the view's middle from the node followed, in the layer's units. It is read and set in place (`camera.followOffset.set(0, -40)`).
- `followSmoothing`: Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the camera is moved at once. A negative value is clamped to 0.
- `follow`: Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, so a node moved in fixed steps is followed without a judder.
  - `target`: The node to follow, or null to stop following.
  - `offsetX`: The view's middle's offset from the node on x, in the layer's units.
  - `offsetY`: The offset on y.

  The camera is moved after the fixed steps and before `update`, so `isInView` and `Layer2d.computeWindowPoint` in `update` read the camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn, once a frame.

  The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow. The dead zone (`setDeadZone`) and the bounds (`setBounds`) apply to the follow.
- `setDeadZone`: Sets the dead zone: the camera doesn't move while its target stays within this box around the view's middle, and moves to place the target at its edge once the target leaves it. A box of 0 by 0, the default, places the target at the view's middle.
  - `width`: The box's width, in the layer's units. A negative value is clamped to 0.
  - `height`: The box's height, in the layer's units.
- `setBounds`: Sets the bounds the view stays inside, for a map's edges. The view's middle is moved as little as confines the view to them, whether the camera follows a node or the application places it. A view wider or taller than the bounds is centred on them on that axis. The view's turn is ignored: the view's box at the camera's zoom is confined to them.
  - `left`: The bounds' left, in the layer's units.
  - `top`: The bounds' top.
  - `right`: The bounds' right. A value less than `left` is read as `left`.
  - `bottom`: The bounds' bottom. A value less than `top` is read as `top`.
- `clearBounds`: Removes the bounds `setBounds` set. The view then moves anywhere.
- `fit`: Displays a box of the layer whole and in the view's middle, whatever the window's shape. It sets the camera's position to the box's middle and `zoom` to the largest at which the box fits the window's visible area, so the window's longer side displays more of the layer.
  - `left`: The box's left, in the layer's units.
  - `top`: The box's top.
  - `width`: The box's width. A box of 0 or less across or down leaves the zoom unchanged.
  - `height`: The box's height.

  The visible area is read now. After the window is resized (`Window.resized`), the box is shown whole again by calling this again. The camera of a layer that isn't in an entered scene's fits the box into a view of 1 by 1 design pixels.
- `shake`: Shakes the view, as a hit or an explosion does. The shake adds to one in progress, up to 1, and fades by itself over a second at 1. At 1 the view's middle is moved up to 16 design pixels each way each frame, and the moves shrink with the square of what remains. The moves are drawn alone: the camera's position is unchanged.
  - `amount`: How much to shake, from 0 to 1, clamped.

  The moves are random numbers of the camera's own, from a seed fixed for every camera, so a replay shakes the same way. The shake fades by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`.
- `isInView`: Returns whether a point in the layer is in the camera's view, as drawn this frame.
  - `x`: The point's x, in the layer's units.
  - `y`: The point's y.
  - `margin`: Optional. A point this far outside the view is still counted as in view, in the layer's units. 0 by default.
  - returns: True when the point is drawn within the window's visible area, grown by the margin.

## Camera3d

*class* in [`engines/gyre/src/helix/gyre/Camera3d.hx`](../src/helix/gyre/Camera3d.hx), `import helix.gyre.Camera3d;`, extends `Node3d`

Represents the point of view a 3D layer's nodes are drawn from. A layer has one, `Layer3d.camera`.

The view's aspect follows the window. The vertical field of view is retained when the window is resized, so the same height of the world is framed at every size.

```haxe
function new()
var fieldOfView(default, set):Float
var near:Float
var far:Float
var target(default, null):Node3d
var followOffset(default, null):Vector3
var followSmoothing(default, set):Float
function follow(target:Node3d, offsetX:Float, offsetY:Float, offsetZ:Float):Void
function isInView(x:Float, y:Float, z:Float, ?margin:Float = 0):Bool
function computeRay(x:Float, y:Float, ?out:Ray3d):Ray3d
function project(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
```

- `fieldOfView`: Gets or sets the vertical field of view, in radians, from 0.01 to 3, clamped. π/4 by default.
- `near`: Gets or sets the nearest distance drawn, in world units. 0.1 by default.
- `far`: Gets or sets the farthest distance drawn, in world units. 1000 by default.
- `target`: Gets the node followed, or null when the camera isn't following one.
- `followOffset`: Gets the camera's offset from the node followed, in world units. It is read and set in place (`camera.followOffset.set(0, 11.5, 8)`).
- `followSmoothing`: Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the camera is moved at once. A negative value is clamped to 0.
- `follow`: Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, and rotated to face the node. The drawn position is used, so a node moved in fixed steps is followed without a judder.
  - `target`: The node to follow, or null to stop following.
  - `offsetX`: The camera's offset from the node on x, in world units.
  - `offsetY`: The offset on y.
  - `offsetZ`: The offset on z.

  The camera is moved after the fixed steps and before `update`, so `project`, `computeRay` and `isInView` in `update` read the camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn, once a frame.

  The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow.
- `isInView`: Returns whether a point in the world is in the camera's view.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `margin`: Optional. A point this far outside the view is still counted as in view, in world units. 0 by default.
- `computeRay`: Computes the ray from the camera through a point of the design size, for picking.
  - `x`: The point's x, in design pixels.
  - `y`: The point's y, in design pixels.
  - `out`: Optional. The ray written to. Created when omitted.
  - returns: The ray.
- `project`: Computes where a point in the world is drawn, in design pixels, so that a UI node can be placed over it.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector written to. Created when omitted. Its z is the depth, which is below 0 or above 1 when the point is outside the view.
  - returns: The point.

## Circle2d

*class* in [`engines/gyre/src/helix/gyre/Circle2d.hx`](../src/helix/gyre/Circle2d.hx), `import helix.gyre.Circle2d;`, extends `Node2d`

Represents a circle of a color in a 2D layer, filled or outlined: a ball, a coin, a range shown around a tower.

Its radius is in the layer's units, and the node's scale multiplies it: a scale that differs across and down draws an ellipse. The circle is placed at its middle. With `outlineWidth` above 0, only its outline is drawn, inside its radius. Its edge is drawn as straight segments, as many as retain the edge within a quarter of a design pixel of the circle as drawn under the camera's zoom, from 16 to 256. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a circle outside the camera's view isn't drawn.

```haxe
function new(?radius:Float = 0, ?color:Int = 0xffffffff)
var radius(default, set):Float
var color:Int
var outlineWidth(default, set):Float
```

- `new`: Creates a circle.
  - `radius`: Optional. The radius, in the layer's units. 0 by default.
  - `color`: Optional. The color, `0xAARRGGBB`. White by default.
- `radius`: Gets or sets the radius, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the circle's radius. 0 by default, which fills the circle. A negative value is clamped to 0, and an outline at least as wide as the radius fills the circle.

## Collider2d

*class* in [`engines/gyre/src/helix/gyre/Collider2d.hx`](../src/helix/gyre/Collider2d.hx), `import helix.gyre.Collider2d;`, extends `Node2d`

Represents a shape in a 2D layer that stops bodies (`Body2d`), or a trigger that they pass through.

It isn't drawn: a sprite or a shape is added under it or beside it. Its shape's middle is at its node, and it moves, turns and is scaled with the node. It may be a child of any node, such as a moving one. A body doesn't meet a collider above it or under it in the tree.

A solid collider that the application moves also moves the bodies standing on it, and pushes the bodies it moves into. One moved far in one step pushes every body on its way. To place it elsewhere at once, set `enabled` to false for a step.

```haxe
var floor = world.root.add(new Collider2d(Rectangle(400, 20)));
floor.transform.position.set(200, 290);

var coin = world.root.add(new Collider2d(Circle(8)));
coin.solid = false;
coin.onEnter = other -> if (other == player) coin.dispose();
```

A collider whose shape doesn't have a size, or whose place isn't a number, isn't tested. Whether it is drawn doesn't matter (`Node.visible`).

```haxe
function new(shape:ColliderShape2d)
var shape:ColliderShape2d
var solid:Bool
var oneWay:Bool
var enabled:Bool
var group:Int
var mask:Int
var onEnter:Null<Collider2d -> Void>
var onExit:Null<Collider2d -> Void>
```

- `new`: Creates a collider.
  - `shape`: The shape.
- `shape`: Gets or sets the shape.
- `solid`: Gets or sets a value indicating whether bodies are stopped by the collider. True by default. When it is false the collider is a trigger, which bodies pass through. Bodies don't stop each other: on a `Body2d` it only states whether `Layer2d.castRay` meets it.
- `oneWay`: Gets or sets a value indicating whether bodies are stopped only when landing on it from above. False by default.
  Above is the layer's, whatever the collider's turn: a body is stopped by a surface that faces up within 45 degrees, whatever the body's `Body2d.maxSlope`. It passes through from any other side, and is stopped once it is wholly above. A `Layer2d.castRay` meets it alike.
- `enabled`: Gets or sets a value indicating whether the collider is tested. True by default. A body set false doesn't move.
- `group`: Gets or sets the bits of the groups that the collider belongs to. 1 by default.
- `mask`: Gets or sets the bits of the groups that the collider meets. -1, every group, by default. Two colliders meet when each one's mask includes the other's group. A solid tile is of group 1, and meets every group.
- `onEnter`: Gets or sets the function called in the fixed step in which another collider begins touching this one, or null.
  Touches are between a body and another collider: a solid, a trigger or a body. Two colliders that aren't bodies don't touch, and a tile doesn't either. A body touches a solid that it rests against, and a trigger or a body that it overlaps. A body that passes through a thin one in a step has touched it.

  It is called after every body has moved, and may dispose of, move or disable any collider, add others, or change the scene. Each of the two colliders' is called, unless that one is disposed.
- `onExit`: Gets or sets the function called in the fixed step in which another collider stops touching this one, or null.
  A collider that is disposed, removed from the layer or disabled stops its touches: it is called in the next step, unless this collider is the one disposed. It isn't called as a scene ends.

## Collider3d

*class* in [`engines/gyre/src/helix/gyre/Collider3d.hx`](../src/helix/gyre/Collider3d.hx), `import helix.gyre.Collider3d;`, extends `Node3d`

Represents a shape in a 3D layer that stops bodies (`Body3d`), or a trigger that they pass through.

It isn't drawn: a model is added under it or beside it. Its shape's middle is at its node, and it moves, turns and is scaled with the node: a box is turned, and a capsule tilted, as the node is. It may be a child of any node, such as a moving one or one following a bone (`Model3d.createBoneColliders`). A body doesn't meet a collider above it or under it in the tree.

A solid collider that the application moves also moves the bodies standing on it, and pushes the bodies it moves into. One moved far in one step pushes every body on its way. To place it elsewhere at once, set `enabled` to false for a step.

```haxe
var floor = world.root.add(new Collider3d(Box(40, 1, 40)));
floor.transform.position.set(0, -0.5, 0);

var coin = world.root.add(new Collider3d(Sphere(0.5)));
coin.solid = false;
coin.onEnter = other -> if (other == player) coin.dispose();
```

A collider whose shape doesn't have a size, or whose place isn't a number, isn't tested. Whether it is drawn doesn't matter (`Node.visible`).

```haxe
function new(shape:ColliderShape3d)
var shape:ColliderShape3d
var solid:Bool
var oneWay:Bool
var enabled:Bool
var group:Int
var mask:Int
var onEnter:Null<Collider3d -> Void>
var onExit:Null<Collider3d -> Void>
```

- `new`: Creates a collider.
  - `shape`: The shape.
- `shape`: Gets or sets the shape.
- `solid`: Gets or sets a value indicating whether bodies are stopped by the collider. True by default. When it is false the collider is a trigger, which bodies pass through. Bodies don't stop each other: on a `Body3d` it only states whether `Layer3d.castRay` meets it.
- `oneWay`: Gets or sets a value indicating whether bodies are stopped only when landing on it from above. False by default.
  Above is the layer's +y, whatever the collider's turn: a body is stopped by a surface that faces up within 45 degrees, whatever the body's `Body3d.maxSlope`. It passes through from any other side, and is stopped once it is wholly above. A `Layer3d.castRay` meets it alike.
- `enabled`: Gets or sets a value indicating whether the collider is tested. True by default. A body set false doesn't move.
- `group`: Gets or sets the bits of the groups that the collider belongs to. 1 by default.
- `mask`: Gets or sets the bits of the groups that the collider meets. -1, every group, by default. Two colliders meet when each one's mask includes the other's group.
- `onEnter`: Gets or sets the function called in the fixed step in which another collider begins touching this one, or null.
  Touches are between a body and another collider: a solid, a trigger or a body. Two colliders that aren't bodies don't touch. A body touches a solid that it rests against or that moves into it, and a trigger or a body that it overlaps. A body that passes through a thin one in a step has touched it.

  It is called after every body has moved, and may dispose of, move or disable any collider, add others, or change the scene. Each of the two colliders' is called, unless that one is disposed.
- `onExit`: Gets or sets the function called in the fixed step in which another collider stops touching this one, or null.
  A collider that is disposed, removed from the layer or disabled stops its touches: it is called in the next step, unless this collider is the one disposed. It isn't called as a scene ends.

## ColliderHit2d

*class* in [`engines/gyre/src/helix/gyre/ColliderHit2d.hx`](../src/helix/gyre/ColliderHit2d.hx), `import helix.gyre.ColliderHit2d;`

Represents where a ray meets something solid (`Layer2d.castRay`): a collider or a tile, the place, the surface's normal there and how far along the ray.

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

## ColliderHit3d

*class* in [`engines/gyre/src/helix/gyre/ColliderHit3d.hx`](../src/helix/gyre/ColliderHit3d.hx), `import helix.gyre.ColliderHit3d;`

Represents where a ray meets a solid collider (`Layer3d.castRay`): the collider, the place, the surface's normal there and how far along the ray.

```haxe
function new()
var collider:Null<Collider3d>
final point:Vector3
final normal:Vector3
var distance:Float
```

- `new`: Creates a hit at the origin.
- `collider`: Gets or sets the collider met.
- `point`: Gets the place, in world units, set in place.
- `normal`: Gets the surface's normal at the place, which points out of the surface and has a length of 1, set in place. A floor's is 0, 1, 0.
- `distance`: Gets or sets the distance from the ray's origin, in world units.

## ColliderShape2d

*enum* in [`engines/gyre/src/helix/gyre/ColliderShape2d.hx`](../src/helix/gyre/ColliderShape2d.hx), `import helix.gyre.ColliderShape2d;`

Specifies the shape of a `Collider2d`, its middle at the collider's node. It is in the node's units, so the node's scale applies.

- `Circle(radius:Float)`: A circle.
  - `radius`: The radius. Under a scale that differs across and down, the larger one applies, and the circle stays a circle.
- `Rectangle(width:Float, height:Float)`: A rectangle.
  - `width`: The width.
  - `height`: The height.

## ColliderShape3d

*enum* in [`engines/gyre/src/helix/gyre/ColliderShape3d.hx`](../src/helix/gyre/ColliderShape3d.hx), `import helix.gyre.ColliderShape3d;`

Specifies the shape of a `Collider3d`, its middle at the collider's node. It is in the node's units, so the node's scale applies.

- `Sphere(radius:Float)`: A sphere.
  - `radius`: The radius. Under a scale that differs between the node's axes, the largest one applies, and the sphere stays a sphere.
- `Box(width:Float, height:Float, depth:Float)`: A box.
  - `width`: The width, along the node's x.
  - `height`: The height, along the node's y.
  - `depth`: The depth, along the node's z.
- `Capsule(radius:Float, height:Float)`: A capsule: a cylinder with a half sphere at each end, upright along the node's y.
  - `radius`: The radius. Under a scale that differs between the node's x and z, the larger one applies.
  - `height`: The height from end to end, the half spheres included, scaled by the node's y. A height below twice the radius is a sphere.

## DirectionalLight3d

*class* in [`engines/gyre/src/helix/gyre/DirectionalLight3d.hx`](../src/helix/gyre/DirectionalLight3d.hx), `import helix.gyre.DirectionalLight3d;`, extends `Light3d`

Represents a light from far away in one direction, such as the sun.

Its direction is the node's forward direction, which is set with `transform.lookAt`. A directional light reaches every draw, and each draw is lit by the 8 lights reaching it most.

In a layer without any visible light, surfaces are lit by a default sun, white from above and behind the camera, and a dim gray ambient, so a model isn't drawn black and its faces turned away from the sun are dark but readable. A layer with a light of its own, `HemisphereLight` included, is lit by its own lights alone, and a layer is darkened by a light at an intensity of 0.

With `castsShadows`, shadows are cast in a square around the camera's target, `shadowDistance` wide, at the cost of one depth pass.

```haxe
function new()
var shadowDistance(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, pointing down.
- `shadowDistance`: Gets or sets the width of the square around the camera's target in which shadows are cast, in world units, 0.01 or more, clamped. 30 by default. The camera's target is the node it follows, or the point half the width ahead of a camera that isn't following one. A shorter width draws sharper shadows.

## HemisphereLight

*class* in [`engines/gyre/src/helix/gyre/HemisphereLight.hx`](../src/helix/gyre/HemisphereLight.hx), `import helix.gyre.HemisphereLight;`, extends `Node3d`

Represents a soft light from all around: a sky color from above and a ground color from below, blended by a surface's normal.

Its position and rotation are ignored. Every hemisphere light in a layer is summed into every lit draw of the layer, in addition to the 8 lights that reach each draw most. A hemisphere light that isn't visible, or is under a node that isn't, isn't summed.

A layer without any visible light is lit by a default sun and a dim gray ambient (`DirectionalLight3d`), which a hemisphere light replaces: a layer lit by a hemisphere light alone isn't lit by the default sun.

```haxe
function new()
var skyColor:Int
var groundColor:Int
var intensity(default, set):Float
```

- `new`: Creates a light at an intensity of 0.3, its sky color a pale blue and its ground color a dark brown.
- `skyColor`: Gets or sets the color from above, `0xAARRGGBB`. Its alpha is ignored.
- `groundColor`: Gets or sets the color from below, `0xAARRGGBB`. Its alpha is ignored.
- `intensity`: Gets or sets the light's intensity, 0 or more, clamped. 0.3 by default.

## ImageLayer2d

*class* in [`engines/gyre/src/helix/gyre/ImageLayer2d.hx`](../src/helix/gyre/ImageLayer2d.hx), `import helix.gyre.ImageLayer2d;`, extends `Node2d`

Represents an image layer of a `TileMap2d`: one image, its top left corner at the node's origin, at its size in pixels, repeated across the view when the layer repeats it (`repeatX`, `repeatY`).

The image is the map's data's, decoded with it, and isn't drawn while it is missing. An image that failed to load is drawn magenta.

```haxe
final tiledLayer:TiledLayer
final imageHandle:ResourceHandle<ImageData>
var tint:Int
final parallaxX:Float
final parallaxY:Float
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `imageHandle`: Gets the layer's image, decoded with the map's data: `ResourceHandle.none` for a layer without an image, or an image that failed to load. The map's data retains it.
- `tint`: Gets or sets the color the image is multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.

## Layer

*class* in [`engines/gyre/src/helix/gyre/Layer.hx`](../src/helix/gyre/Layer.hx), `import helix.gyre.Layer;`

Represents one tree of a scene and the camera it is drawn through. A scene's layers are drawn first to last, and the UI is drawn over them all.

A layer is created as its kind, `Layer3d` or `Layer2d`, and added to a scene with `Scene.addLayer`. A later layer is drawn over an earlier one: a 3D layer clears the depth before it is drawn, and a 2D layer doesn't test or write the depth. A layer in a scene is disposed with the scene's nodes, and a layer removed with `Scene.removeLayer` isn't disposed.

```haxe
var name:String
var visible:Bool
var processMode:ProcessMode
```

- `name`: Gets or sets the layer's name. Empty by default.
- `visible`: Gets or sets a value indicating whether the layer is drawn. True by default. The nodes of a layer that isn't visible aren't walked or drawn, and their animations and particles continue.
- `processMode`: Gets or sets the layer's process mode: whether the animations and particles of the layer's nodes, and its 2D camera's follow and shake, stop while the scene is paused, as a node's `processMode` does for the nodes under it. `Inherit` by default, which runs as `Pausable`.
  The layer's `root` and the nodes under it at `Inherit` run as the layer does. `Always` is set on a layer that runs while the scene is paused, such as a pause menu's 3D preview.

## Layer2d

*class* in [`engines/gyre/src/helix/gyre/Layer2d.hx`](../src/helix/gyre/Layer2d.hx), `import helix.gyre.Layer2d;`, extends `Layer`

Represents a layer of 2D nodes: a tree and the camera it is drawn through.

The layer's unit is one design pixel at a zoom of 1, `x` grows to the right and `y` downward, as in the UI, and a turn is in radians, clockwise on the screen. The camera's position is the middle of the view, and a new layer's camera displays the layer's origin at the window's top left corner, so a sprite at 100, 80 is drawn where a `UiImage` at 100, 80 is.

A 2D layer is drawn at its place in the scene's layers: over the layers before it and under those after it, and under the UI. Its nodes are drawn in the tree's order (`Node2d.sortChildrenByY`, `Node2d.zIndex`), without the depth: a 2D layer doesn't test or write the depth, and a 3D layer after it clears the depth as it does after any layer.

```haxe
class Level extends Scene {
	final world = new Layer2d();

	override function enter() {
		addLayer(world);
		var ship = world.root.add(new Sprite2d(application.resources.loadImageData("ship.png")));
		world.camera.follow(ship, 0, 0);
	}
}
```

```haxe
function new()
var root(default, null):Node2d
var camera(default, null):Camera2d
function computeWorldPoint(x:Float, y:Float, ?out:Vector2):Vector2
function computeWindowPoint(x:Float, y:Float, ?out:Vector2):Vector2
function pick(x:Float, y:Float):Node2d
function findColliders(x:Float, y:Float, radius:Float, ?mask:Int = -1, ?out:Array<Collider2d>):Array<Collider2d>
function castRay(fromX:Float, fromY:Float, toX:Float, toY:Float, ?mask:Int = -1, ?out:ColliderHit2d):Null<ColliderHit2d>
```

- `new`: Creates a layer with an empty tree and its camera.
- `root`: Gets the root of the layer's 2D nodes. A node is drawn while it is under the root and visible.
- `camera`: Gets the camera the layer's nodes are drawn through. It is a child of `root`. Its position is half the window's visible area until the application moves it, so the layer's origin is the window's top left corner.
- `computeWorldPoint`: Converts a place in the window's design pixels into the layer's units, through the layer's camera as drawn this frame: where a click or a tap lands in the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The place, in the layer's units.
- `computeWindowPoint`: Converts a place in the layer's units into the window's design pixels, as the camera draws it this frame: where a UI node is placed over a node of the layer.
  - `x`: The place's x, in the layer's units.
  - `y`: The place's y.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The place, in design pixels, as `Window.toDesignX` returns them. A UI node at the top left of the scene's UI is at `Window.visibleX` and `Window.visibleY` in these pixels.
- `pick`: Returns the topmost node drawn at a place in the window's design pixels, where a click or a tap lands on the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - returns: The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the layer isn't drawn: outside an entered scene, or not visible.

  The nodes are tested in the order the layer draws them (the tree's order, `Node2d.sortChildrenByY` and `Node2d.zIndex`), each where it is drawn this frame, as `Node2d.computeDrawnPosition` places it, through the camera as drawn: its follow, zoom, turn and shake. A sprite is hit within its quad, an animated sprite within its frame's quad, a sprite batch within any of its quads, a rectangle, a circle and a polygon within their edges, a line within its segments and joints, and a text within its box. An outlined shape is hit on its outline alone. In `Scene.fixedUpdate`, a node moved by the step is hit at its new place.

  A node isn't hit while the node or a node above it isn't visible, is drawn at an opacity of 0, or has `Node2d.pickable` false. A sprite or a batch whose image loads, or a text whose font loads, isn't hit, and one whose load failed is hit where its magenta is drawn. The pixels of an image and the alpha of a color aren't read.

  _Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to the first._
- `findColliders`: Returns the colliders that a circle reaches: solids, triggers and bodies, in any order. A layer's tiles aren't colliders.
  - `x`: The circle's middle's x, in the layer's units.
  - `y`: The circle's middle's y.
  - `radius`: The circle's radius. 0 is a point.
  - `mask`: Optional. The bits of the groups to return (`Collider2d.group`). Every group by default.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.

  The colliders' places are read before the first call in each `Scene.fixedUpdate` and each `Scene.update`, and after a collider is created. One moved between two calls in the same step is found at its new place in the next. `castRay` reads them alike.
- `castRay`: Returns the first solid that a ray meets between two places: a solid collider, a body, or a tile of a solid layer (`TileLayer2d.solid`), which is of group 1. It passes through a trigger.
  - `fromX`: The x the ray starts at, in the layer's units.
  - `fromY`: The y the ray starts at.
  - `toX`: The x it ends at.
  - `toY`: The y it ends at.
  - `mask`: Optional. The bits of the groups to meet (`Collider2d.group`). Every group by default.
  - `out`: Optional. The hit written to. Created when omitted.
  - returns: The hit, or null when the ray doesn't meet anything. In that case the out is unchanged.

  What the ray starts inside isn't met, so a body doesn't meet itself from its middle. A collider that is `Collider2d.oneWay` is met from above alone. Where two are met at once, the one returned is either.

## Layer3d

*class* in [`engines/gyre/src/helix/gyre/Layer3d.hx`](../src/helix/gyre/Layer3d.hx), `import helix.gyre.Layer3d;`, extends `Layer`

Represents a layer of 3D nodes: a tree and the camera it is drawn from.

The layer's lights light its own nodes alone, and its shadows are cast by its own nodes. The depth is cleared before the layer is drawn, so its nodes are drawn over the layers before it.

```haxe
class PlayScene extends Scene {
	final world = new Layer3d();

	override function enter() {
		addLayer(world);
		var barrel = world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
		world.camera.follow(barrel, 0, 4, 8);
	}
}
```

```haxe
function new()
var root(default, null):Node3d
var camera(default, null):Camera3d
function pick(x:Float, y:Float, ?out:RayHit3d):Null<Node3d>
function pickRay(ray:Ray3d, ?out:RayHit3d):Null<Node3d>
function findColliders(x:Float, y:Float, z:Float, radius:Float, ?mask:Int = -1, ?out:Array<Collider3d>):Array<Collider3d>
function castRay(ray:Ray3d, maxDistance:Float, ?mask:Int = -1, ?out:ColliderHit3d):Null<ColliderHit3d>
```

- `new`: Creates a layer with an empty tree and its camera.
- `root`: Gets the root of the layer's 3D nodes. A node is drawn while it is under the root and visible.
- `camera`: Gets the camera the layer's nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the origin, facing down the -z axis.
- `pick`: Returns the nearest model or sprite drawn at a place in the window's design pixels, where a click or a tap lands on the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - `out`: Optional. The hit written to, unchanged when there isn't one: its point and its distance from the camera, in world units, and the normal of the triangle or the sprite, toward the camera.
  - returns: The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the layer isn't drawn: outside an entered scene, or not visible.

  Each node is tested where it is drawn this frame, through the camera as drawn, between its `near` and `far` distances. A model is hit on its triangles, but not on the sides that face away from the camera, as they aren't drawn. An animated model is hit in the pose last drawn, as the animations are advanced after `Scene.update`. A sprite is hit within its rectangle. Particles and lights aren't hit. Of two nodes at the same distance, the later in the tree's order is returned.

  A node isn't hit while the node or a node above it isn't visible, or has `Node3d.pickable` false. A model or a sprite whose resources load isn't hit, and one whose image failed is hit where its magenta is drawn. The pixels of an image and the alpha of a color aren't read, so a transparent surface is hit. A vertex a surface shader moves is hit where it is before its `vertex` function.

  _Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to the first._
- `pickRay`: Returns the nearest model or sprite a ray hits, for a line of sight or a shot. See `pick` for the node at a place in the window.
  - `ray`: The ray, in world units. Its direction may be of any length but 0.
  - `out`: Optional. The hit written to, unchanged when there isn't one: its point in world units, its distance in the direction's lengths (world units for a direction of length 1), and the normal of the triangle or the sprite, toward the ray's origin.
  - returns: The node, or null when the ray doesn't hit one, or when the layer isn't drawn: outside an entered scene, or not visible.

  The nodes are tested as `pick` tests them, from the ray's origin on, in the camera's view or outside it. A sprite is placed facing the layer's camera, and is hit from both sides.

  With a direction from one place to another, not normalized, a hit at a distance below 1 is between the two.
- `findColliders`: Returns the colliders that a sphere reaches: solid ones, triggers and bodies. A model isn't met, only the colliders following its bones (`Model3d.createBoneColliders`).
  - `x`: The sphere's middle's x, in world units.
  - `y`: The sphere's middle's y.
  - `z`: The sphere's middle's z.
  - `radius`: The sphere's radius. 0 is a point.
  - `mask`: Optional. The bits of the groups to return (`Collider3d.group`). Every group by default.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.

  The colliders are read where they are now, as the scene's code placed them since the last step, and those it created. `castRay` reads them alike.
- `castRay`: Returns the first solid collider that a ray meets: a solid collider or a body. It passes through a trigger.
  - `ray`: The ray, in world units. Its direction may be of any length but 0.
  - `maxDistance`: How far along the ray it is tested, in world units.
  - `mask`: Optional. The bits of the groups to meet (`Collider3d.group`). Every group by default.
  - `out`: Optional. The hit written to. Created when omitted.
  - returns: The hit, or null when the ray doesn't meet anything within the distance. In that case the out is unchanged.

  It meets the colliders' shapes, as bodies do, not what is drawn: `pickRay` meets the models' triangles and the sprites instead, whether or not they have colliders. A model is met by `castRay` only through its colliders, such as those following its bones.

  What the ray starts inside isn't met, so a body doesn't meet itself from its middle. A collider that is `Collider3d.oneWay` is met from above alone. Where two are met at once, the one returned is either.

## Light3d

*class* in [`engines/gyre/src/helix/gyre/Light3d.hx`](../src/helix/gyre/Light3d.hx), `import helix.gyre.Light3d;`, extends `Node3d`

Represents a light placed in a layer: a `DirectionalLight3d`, a `PointLight3d` or a `SpotLight3d`. It lights the layer's nodes alone, and each draw is lit by the 8 lights of its layer reaching it most. A `HemisphereLight` isn't one of them: it is summed into every lit draw beside them.

A light that isn't visible, or is under a node that isn't, doesn't light anything. A light moved in fixed steps lights from its place drawn between its last two steps.

4 lights of any kind cast shadows in a layer at most, the first 4 in the layer's tree order with `castsShadows` set. A fifth light with `castsShadows` set is logged once and drawn without shadows. The layers of a scene share 24 shadow maps, a point light's six and another light's one, and a light whose maps don't fit after the earlier layers' is logged once and drawn without shadows.

```haxe
var color:Int
var intensity(default, set):Float
var castsShadows(default, set):Bool
```

- `color`: Gets or sets the light's color, `0xAARRGGBB`. White by default. Its alpha is ignored.
- `intensity`: Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light is drawn at its own color: under a point or spot light, 1 world unit away, and within a spot light's inner cone.
- `castsShadows`: Gets or sets a value indicating whether shadows are cast by the light. False by default. Each kind states where its shadows are cast and what they cost.
  The shadows are cast by the models' opaque surfaces and fall on the lit surfaces, blended ones included. A surface blended by `Alpha` or `Add`, and a `Sprite3d`, doesn't cast.

## Line2d

*class* in [`engines/gyre/src/helix/gyre/Line2d.hx`](../src/helix/gyre/Line2d.hx), `import helix.gyre.Line2d;`, extends `Node2d`

Represents a line of a color through points in a 2D layer: a path, a laser, a rope, a graph.

The points are in local units, placed by the node's world transform, and the width is in the layer's units, which the node's scale multiplies. Each segment is drawn `width` wide about its points, and two segments meet at a sharp corner, the outer edges extended to where they cross, unless the corner would reach more than four times half the width from its point: then the corner is cut flat. The ends are cut square at the first and the last points. A point equal to the one before it is skipped. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a line outside the camera's view isn't drawn.

```haxe
var path = world.root.add(new Line2d([new Vector2(0, 0), new Vector2(100, 40), new Vector2(200, 0)]));
path.width = 4;
path.points[1].set(100, 60);
```

```haxe
function new(?points:Array<Vector2>)
var points(default, set):Array<Vector2>
var width(default, set):Float
var color:Int
var closed:Bool
```

- `new`: Creates a line.
  - `points`: Optional. The points, in local units. The line retains the array, and an empty one is created when omitted.
- `points`: Gets or sets the points the line passes through, in local units, first to last. Null is replaced by an empty array.
  The array is read at each frame: a point moved in place (`line.points[0].set(x, y)`), added (`push`) or removed is drawn at its new place from the next frame, without allocating. A line of fewer than two distinct points isn't drawn.
- `width`: Gets or sets the width, in the layer's units. 1 by default. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `closed`: Gets or sets a value indicating whether the line returns from its last point to its first, its every corner joined. False by default. A closed line of fewer than three distinct points is drawn open.

## Material3d

*class* in [`engines/gyre/src/helix/gyre/Material3d.hx`](../src/helix/gyre/Material3d.hx), `import helix.gyre.Material3d;`

Represents how a surface is shaded: its color, its metallic and rough values, its texture, or a surface shader the application provides.

A material is a resource. It is created through `Resources.createMaterial3d` and referred to by a `ResourceHandle<Material3d>`, and its values are set through the handle's resource. The scene whose code creates it retains it, and so does each model, part or sprite it's assigned to. It is released with its last use, and its uses of its texture and its shader end then. A model file's materials are resources too, shared by every model created with that file's data.

A material is shared by every model it's assigned to, and a change applies to all of them. A value for one model alone is set on that model (`Model3d.setFloat`), and a material changed for some models alone is a copy (`Resources.cloneMaterial3d`). A file's material is shaded by a surface shader through a copy too (`resources.cloneMaterial3d(part.materialHandle, flashHandle)`).

A surface shader is a GLSL file with one function, `void surface(inout Surface s)`. It is called after the material's own values are read and before the lights are applied, so the surface is still lit, skinned and instanced as with the engine's shader. The function changes the fields of `s`:

- `vec3 albedo` and `float alpha`: the base color and its opacity, in linear light.
- `vec3 normal`: the normal in world space, normalized.
- `float metallic` and `float roughness`, each from 0 to 1.
- `vec3 emissive`: the light the surface emits, in linear light, added after the lights.

These are provided to read: `s.worldPosition`, `s.modelPosition` (in model space before the skinning and `vertex`, so a pattern laid by it stays on the surface), `s.uv`, `s.cameraPosition` and `gyre_time()`, the seconds played, which stop while the scene is paused. An optional `void vertex(inout vec3 position, inout vec3 normal)` in the same file changes each vertex in model space, after the skinning and before the instance's transform. The file's own uniforms are declared loose (`uniform float flash;`), each a `float`, a `vec3` or a `vec4`, and set with `setFloat`, `setVector` and `setColor`. A uniform that isn't set is 0. The material's texture is read through `albedo` and `alpha`: the file doesn't declare a texture of its own. A `discard` in `surface` cuts the surface's shadow too. Under `lit` false, the surface is drawn at `albedo` plus `emissive`.

```glsl
uniform float flash;

void surface(inout Surface s) {
	s.emissive += vec3(flash);
}
```

```haxe
import helix.gyre.Material3d;

var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
var flashing = resources.createMaterial3d(flashHandle);
flashing.resource.setFloat("flash", 1);
```

```haxe
static macro function compileSurface(path:String):haxe.macro.Expr.ExprOf<Shader>
var shaderHandle(default, null):ResourceHandle<Shader>
var color:Int
var textureHandle(default, set):ResourceHandle<ImageData>
var metallic(default, set):Float
var roughness(default, set):Float
var emissive:Int
var lit:Bool
var blend(default, set):BlendMode
function setFloat(name:String, value:Float):Void
function getFloat(name:String):Float
function setVector(name:String, x:Float, y:Float, z:Float):Void
function getVector(name:String, ?out:Vector3):Vector3
function setColor(name:String, color:Int):Void
function getColor(name:String):Int
```

- `compileSurface`: Compiles a surface shader while the application builds. A shader that fails to compile fails the build, naming its file and line. In development, the shader is compiled again in place when its file changes.
  - `path`: The shader's file, relative to the build file.
  - returns: The shader, for `Resources.createShader`.
- `shaderHandle`: Gets the surface shader's handle, or `ResourceHandle.none` when the material is shaded by its values alone. The material retains it.
- `color`: Gets or sets the base color, `0xAARRGGBB` in sRGB, which is multiplied with the texture's in linear light. White by default. A file's linear base color factor is encoded to sRGB here.
  The alpha is multiplied with the texture's, the vertices' and the model's `tint`. The product is the surface's opacity under `blend` `Alpha` and `Add`, and is ignored under `Opaque`.
- `textureHandle`: Gets or sets the base color's texture, or `ResourceHandle.none` when there isn't one, which is the default. The material retains it. While the texture loads, the surfaces using the material aren't drawn. After the texture's load failed, those surfaces are drawn solid magenta.
- `metallic`: Gets or sets how metallic the surface is, from 0 to 1, clamped. 0 by default.
- `roughness`: Gets or sets how rough the surface is, from 0 (a mirror) to 1, clamped. 1 by default.
- `emissive`: Gets or sets the color the surface emits regardless of the lights, `0xAARRGGBB` in sRGB. Black by default. Added to a lit surface's light, and ignored when `lit` is false.
- `lit`: Gets or sets a value indicating whether the surface is lit by the scene's lights. True by default. When false, the surface is drawn at its color times its texture, without the lights or the tone mapping.
- `blend`: Gets or sets how the surface is combined with what's behind it. `Opaque` by default.
  An `Alpha` or `Add` surface is drawn after the opaque ones, depth tested against them without writing the depth. `Alpha` surfaces are drawn back to front with the sprites, each by the middle of its box, so the halves of two crossing surfaces aren't sorted against each other. `Add` surfaces are drawn last. Models of one mesh and one material next to each other in that order are one instanced draw.
- `setFloat`: Sets a float uniform of the material's shader. A uniform the shader doesn't declare is ignored.
  - `name`: The uniform's name in the shader.
  - `value`: The value.
- `getFloat`: Returns a float uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - returns: The value, or 0 for a uniform that wasn't set.
- `setVector`: Sets a vec3 uniform of the material's shader.
  - `name`: The uniform's name in the shader.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component.
- `getVector`: Returns a vec3 uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The vector, which is zero for a uniform that wasn't set.
- `setColor`: Sets a vec4 uniform of the material's shader from a color, which is converted to linear light.
  - `name`: The uniform's name in the shader.
  - `color`: The color, `0xAARRGGBB`.
- `getColor`: Returns a color uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - returns: The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set.

## MeshPart3d

*class* in [`engines/gyre/src/helix/gyre/MeshPart3d.hx`](../src/helix/gyre/MeshPart3d.hx), `import helix.gyre.MeshPart3d;`

Represents one part of a `Model3d`: a mesh drawn with a material.

```haxe
var meshHandle(default, set):ResourceHandle<Mesh3d>
var materialHandle(default, set):ResourceHandle<Material3d>
var visible:Bool
```

- `meshHandle`: Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. The part retains it.
- `materialHandle`: Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's data, until another material is assigned to this part (`Resources.cloneMaterial3d` for a copy). When the file changes in development, the part is assigned its mesh's material in the changed file, unless another material was assigned to it. The part retains it.
- `visible`: Gets or sets a value indicating whether the part is drawn. True by default.

## Model3d

*class* in [`engines/gyre/src/helix/gyre/Model3d.hx`](../src/helix/gyre/Model3d.hx), `import helix.gyre.Model3d;`, extends `Node3d`

Represents a model placed in a layer: its parts, each a mesh drawn with a material, lit by the layer's lights, and the pose of its skeleton when it has one.

A model is an object, the application's own. A glTF file is an asset, and the meshes, materials, textures, skeleton and animations read from it are resources, shared by every model created with that file's data (`Resources.loadModelData`). The file is read once. A part's mesh or material is replaced on one model without a change to the others.

Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

A skinned model is posed by animations, played by its layers (`base`, `createLayer`). The animations in its own data are played by name, and those of another file are added (`addAnimations`). A character built from several files, each a model of the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it. A weapon file of that skeleton, its mesh placed under the hand's bone, is bound in the same way.

A skinned model is drawn in its file's bind pose until one of its skeleton's members is first read, which includes the skinning in the application. A mesh its file places under a bone is drawn at that bone from the frame its file has been read for the bone, a frame or two after the skeleton is first read.

```haxe
import helix.gyre.Model3d;

var warden = root.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Head.glb")));
var body = warden.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Body.glb")));
body.bindSkeleton(warden);
var sword = warden.add(new Model3d(resources.loadModelData("assets/characters/Sword.glb")));
sword.bindSkeleton(warden);
warden.addAnimations(resources.loadAnimationData("assets/characters/Animations.glb"));
warden.base.play("CharacterArmature|Run");
warden.createLayer("Abdomen").play("CharacterArmature|Sword_Slash", 0.2, false);
```

```haxe
function new(?modelDataHandle:ResourceHandle<ModelData>)
static function fromMesh(meshHandle:ResourceHandle<Mesh3d>, ?materialHandle:ResourceHandle<Material3d>):Model3d
var modelDataHandle(default, set):ResourceHandle<ModelData>
var parts(get, never):Array<MeshPart3d>
var tint:Int
var materialHandle(default, set):ResourceHandle<Material3d>
var base(get, never):AnimationLayer3d
var layers(get, never):Array<AnimationLayer3d>
var animationNames(get, never):Array<String>
function addAnimations(animationDataHandle:ResourceHandle<AnimationData>):Void
function createLayer(?bone:String):AnimationLayer3d
function bindSkeleton(owner:Model3d):Bool
function createBoneNode(bone:String):Node3d
function createBoneColliders(?minSize:Float = 0):Array<Collider3d>
var posedInSteps(default, set):Bool
function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4
function setFloat(name:String, value:Float):Void
function getFloat(name:String):Float
function setVector(name:String, x:Float, y:Float, z:Float):Void
function getVector(name:String, ?out:Vector3):Vector3
function setColor(name:String, color:Int):Void
function getColor(name:String):Int
```

- `new`: Creates a model.
  - `modelDataHandle`: Optional. The handle of the model's data, from `Resources.loadModelData`. A model without one doesn't have parts.
- `fromMesh`: Creates a model with one part: a mesh the application generated, drawn with a material. The part retains each.
  - `meshHandle`: The mesh's handle, from `Resources.createMesh3d`, such as `resources.createMesh3d(Mesh3d.fromPlane(40, 40, 1, 1))`.
  - `materialHandle`: Optional. The material's handle, from `Resources.createMaterial3d`. When omitted, a material is created with `createMaterial3d`'s defaults, used by this model alone and released with it.
  - returns: The model.
- `modelDataHandle`: Gets or sets the data the model is created from, or `ResourceHandle.none`. When it is set, the parts are created again, and a material or a mesh replaced on a part is discarded. Data of the same skeleton, matched by bone name, retains the layers, their animations playing where they are, the animations added, and the models bound to this one, so an outfit's part is swapped without a jump. Data of another skeleton discards them. A model bound to another (`bindSkeleton`) remains bound when its own handle is set to data of the same skeleton. The parts exist as soon as the handle is assigned when its data is ready, and once it is ready otherwise.
- `parts`: Gets the model's parts, one for each mesh. The array is the model's own. It is empty until the model's data is ready.
- `tint`: Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are drawn as authored. The alpha is multiplied with the opacity of a material whose `blend` is `Alpha` or `Add`.
- `materialHandle`: Gets or sets a material used for every part in place of the part's own, or `ResourceHandle.none` for each part's own, which is the default. The model retains it.
- `base`: Gets the layer posing the whole skeleton, or null when the model doesn't have a skeleton or its data isn't ready.
- `layers`: Gets the layers created by `createLayer`, in the order they are applied, after `base`. The array is the model's own. It is changed only through `createLayer`.
- `animationNames`: Gets the names of the animations that may be played: those of the model's data, then those added. The array is the model's own. It is changed only by `modelDataHandle` and `addAnimations`.
- `addAnimations`: Adds an asset's animations to those this model may play. An animation added earlier under the same name is replaced. They are added once the resource is ready, and added again when it is replaced.
  - `animationDataHandle`: The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to this model's.
- `createLayer`: Creates a layer posing one bone and the bones under it, or every bone, over the layers before it. With a layer created for "Abdomen", an attack is played on the upper body while the legs are posed by `base`.
  - `bone`: Optional. The name of the bone the layer starts at, or null for every bone. Null by default.
  - returns: The layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone or the model's data isn't ready.
- `bindSkeleton`: Binds this model to another model's skeleton, so this model is drawn in the other's pose, matched by bone name: a skinned mesh by its skin, and a mesh its file places under a bone, such as a sword in a hand, by that bone. The model's own layers are then ignored. A model bound to itself, or with `null`, is posed by its own layers again, as is a model whose owner is disposed.
  - `owner`: The model whose pose is followed, or null.
  - returns: False when this model doesn't have a skin or a mesh under a bone, the owner's skeleton doesn't contain a bone its skins require, or either model's data isn't ready. In that case the model is unchanged.
- `createBoneNode`: Creates a node that follows a bone, for a node of the application's own in a hand, such as a light. Nodes added under it follow the bone through every animation. A weapon file of the same skeleton is bound with `bindSkeleton` instead.
  - `bone`: The bone's name.
  - returns: The node, a child of the model named for the bone, or null when the skeleton doesn't contain the bone or the model's data isn't ready.
- `createBoneColliders`: Creates a collider for each bone that moves vertices, a box fitted to the vertices it moves the most, in the bone's own axes, on a node that follows the bone (`createBoneNode`): a robot's arm, a character's shin. They follow the model's pose, so a punch pushes the bodies in its way. Set `posedInSteps` so the pose they follow is the fixed step's.
  - `minSize`: Optional. The least size of each box's sides, in the model's units: 0 by default. A side whose vertices lie in one plane is a hundredth of the box's largest side at least.
  - returns: The colliders, each named for its bone and a child of the bone's node, in the bones' order; empty when the model's data isn't ready or doesn't have a skin.

  Each is a `Collider3d` as any other, of group 1 and solid: it stops and pushes bodies, and moves those standing on it. For hit boxes that bodies pass through, set `solid` to false on each, and its group (`Collider3d.group`) to distinguish them. A body that the model is under doesn't meet them, so a character's own colliders don't stop it. Its triangles aren't met, only the boxes.
- `posedInSteps`: Gets or sets a value indicating whether the model's animations advance and pose it in each fixed step, before the bodies move that step, rather than once a frame after `Scene.update`. False by default.
  Set it for a model whose bones are followed by colliders (`createBoneColliders`, `createBoneNode`), so the bodies meet them where the pose is in that step, and the result doesn't depend on the frame rate. At several steps a frame it is posed at each; at a frame without a step it isn't posed. It is drawn between its last two steps' poses, each bone's place blended, as a node moved in the fixed steps is. The nodes following its bones are placed at each step, and drawn between their last two steps too. `computeBoneWorld` returns the last step's place in `fixedUpdate` and `update`. While the scene is paused it advances only when its mode is `Always`, on the real clock's steps, as a body does. A model bound to another's skeleton (`bindSkeleton`) follows that one's pose.
- `computeBoneWorld`: Computes a bone's world transform in the current pose, as a matrix.
  - `bone`: The bone's name.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged.
- `setFloat`: Sets a float uniform of this model's surface shaders for this model alone, over its materials' value of that name. Models with the same mesh and material are drawn as one instanced draw, and a model with values of its own is drawn in a draw of its own. A uniform a shader doesn't declare is ignored.
  - `name`: The uniform's name in the shader.
  - `value`: The value.
- `getFloat`: Returns a float uniform set on this model.
  - `name`: The uniform's name in the shader.
  - returns: The value, or 0 for a uniform that wasn't set on this model.
- `setVector`: Sets a vec3 uniform of this model's surface shaders for this model alone, over its materials' value of that name.
  - `name`: The uniform's name in the shader.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component.
- `getVector`: Returns a vec3 uniform set on this model.
  - `name`: The uniform's name in the shader.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The vector, which is zero for a uniform that wasn't set on this model.
- `setColor`: Sets a vec4 uniform of this model's surface shaders from a color for this model alone, over its materials' value of that name. The color is converted to linear light.
  - `name`: The uniform's name in the shader.
  - `color`: The color, `0xAARRGGBB`.
- `getColor`: Returns a color uniform set on this model.
  - `name`: The uniform's name in the shader.
  - returns: The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set on this model.

## Node

*class* in [`engines/gyre/src/helix/gyre/Node.hx`](../src/helix/gyre/Node.hx), `import helix.gyre.Node;`

Represents what every node shares, in a 3D tree (`Node3d`), a 2D tree (`Node2d`) or in the UI (`UiNode`): a name, a flag, a parent and children.

A node doesn't have a transform. `Node3d`, `Node2d` and `UiNode` each add their own, and each accepts children of its own kind only. A node is the application's own object: it isn't shared, and it is released with `dispose`. The resources it uses, such as a mesh or an image, are shared. Every flag on a node applies to the node and to every node under it.

```haxe
var name:String
var visible:Bool
function dispose():Void
```

- `name`: Gets or sets the node's name, which is matched by `findChild` and `findChildren`. Empty by default.
- `visible`: Gets or sets a value indicating whether the node and the nodes under it are drawn. True by default. Their animation and particles continue while they aren't drawn.
- `dispose`: Removes the node from its parent and releases it and every node under it. The resources they used are released once another object doesn't use them. A disposed node can't be used again: a call on one is refused and logged. A node in a scene is disposed with the scene, so this is called only for a node removed while the scene plays.

## Node2d

*class* in [`engines/gyre/src/helix/gyre/Node2d.hx`](../src/helix/gyre/Node2d.hx), `import helix.gyre.Node2d;`, extends `Node`

Represents a place in a 2D layer's tree: a transform relative to its parent, and the 2D nodes under it.

A node is drawn while it is under a layer's `root` (`Layer2d.root`) and visible. Its world transform is its own transform applied after its parent's world transform. A layer's units are design pixels at a zoom of 1, `x` grows to the right and `y` downward, and a turn is in radians, clockwise on the screen.

A node is drawn before its children, and the children in their order, so a later node is drawn over an earlier one. `sortChildrenByY` draws a node's children from the smallest `y` to the largest, and `zIndex` draws a node over the nodes of the layer with a smaller sum.

A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any frame rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and `computeDrawnPosition` where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is drawn at its new place without passing through the places between.

```haxe
function new()
var transform(default, null):Transform2d
var processMode:ProcessMode
var opacity(default, set):Float
var sortChildrenByY(default, set):Bool
var zIndex(default, set):Int
var pickable:Bool
var parent(default, null):Node2d
var children(default, null):Array<Node2d>
function add(child:T):T
function remove(child:Node2d):Void
function findChild(name:String):Node2d
function findChildren(name:String, ?out:Array<Node2d>):Array<Node2d>
function resetInterpolation():Void
function computeWorld(?out:Matrix3):Matrix3
function computeWorldPosition(?out:Vector2):Vector2
function computeDrawnPosition(?out:Vector2):Vector2
function computeBounds(?out:Aabb2d):Aabb2d
```

- `new`: Creates an empty node at the origin, with an identity transform.
- `transform`: Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place (`node.transform.position.set(100, 80)`).
- `processMode`: Gets or sets the node's process mode: whether the node and the nodes under it stop while the scene is paused. `Inherit` by default.
  A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`Layer.processMode`). A camera's follow and shake read it. `Always` is set on a node that runs while the scene is paused.
- `opacity`: Gets or sets the node's opacity, from 0 to 1, clamped. 1 by default. It multiplies the alpha of the node and of every node under it, so a parent at 0.5 draws its children at half their own opacity.
- `sortChildrenByY`: Gets or sets a value indicating whether the node's children are drawn from the smallest `y` to the largest, instead of in their order, for a view from above. False by default. Children at the same `y` are drawn in their order. The `y` read is each child's position as drawn this frame, in the node's units.
- `zIndex`: Gets or sets the node's z index, which is added to its parent's. 0 by default.
  A node is drawn over every node of the layer whose sum is smaller, whatever their places in the tree, and nodes with equal sums are drawn in the tree's order. A layer whose nodes all leave it at 0 is drawn in the tree's order without being sorted.
- `pickable`: Gets or sets a value indicating whether `Layer2d.pick` can return the node and the nodes under it. True by default. A node set false and the nodes under it are drawn, and the node drawn under them at a place is returned instead.
- `parent`: Gets the node's parent, or null when the node isn't in a tree.
- `children`: Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add` and `remove`.
- `add`: Adds a node under this one. A node that already has a parent is removed from that parent first.
  - `child`: The node to add.
  - returns: The child, so that a node is created, added and assigned in one line.
- `remove`: Removes a node from under this one. A node that isn't a child is ignored.
  - `child`: The node to remove. It isn't disposed, and may be added again.
- `findChild`: Returns the first node under this one that has the provided name. The children are searched before their own children.
  - `name`: The name to locate.
  - returns: The node, or null when there isn't one.
- `findChildren`: Returns every node under this one that has the provided name, at any depth.
  - `name`: The name to locate.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.
- `resetInterpolation`: Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too.
- `computeWorld`: Computes the node's world transform as a matrix, from the layer's units to the node's.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix.

  It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.
- `computeWorldPosition`: Computes the node's position in the layer, as the simulation sets it. See `computeDrawnPosition` for reading where the node is drawn this frame.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in the layer's units.

  The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.
- `computeDrawnPosition`: Computes where the node is drawn this frame, in the layer. See `computeWorldPosition` for reading the position the simulation sets.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in the layer's units.

  A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world position. Code in `update` that places something on the drawn node reads it: a UI marker, an effect.
- `computeBounds`: Computes the box in the layer that contains everything drawn by the node and the visible nodes under it: each sprite's quad, each shape and each text's box.
  - `out`: Optional. The box written to. Created when omitted.
  - returns: The box, in the layer's units, or null when they don't draw anything. In that case the out is unchanged.

  The box is computed from the transforms as they are set, not as they are drawn between two fixed steps. A turned quad's box contains its four corners.

## Node3d

*class* in [`engines/gyre/src/helix/gyre/Node3d.hx`](../src/helix/gyre/Node3d.hx), `import helix.gyre.Node3d;`, extends `Node`

Represents a place in a scene's 3D tree: a transform relative to its parent, and the 3D nodes under it.

A node is drawn while it is under a layer's `root` (`Layer3d.root`) and visible. Its world transform is its own transform applied after its parent's world transform.

A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any frame rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and the `computeDrawn` ones where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is drawn at its new place without passing through the places between.

```haxe
function new()
var transform(default, null):Transform3d
function resetInterpolation():Void
var processMode:ProcessMode
var pickable:Bool
var parent(default, null):Node3d
var children(default, null):Array<Node3d>
function add(child:T):T
function remove(child:Node3d):Void
function findChild(name:String):Node3d
function findChildren(name:String, ?out:Array<Node3d>):Array<Node3d>
function computeWorld(?out:Matrix4):Matrix4
function computeWorldPosition(?out:Vector3):Vector3
function computeDrawnPosition(?out:Vector3):Vector3
function computeWorldDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function computeDrawnDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function computeBounds(?out:Aabb3d):Aabb3d
```

- `new`: Creates an empty node at the origin, with an identity transform.
- `transform`: Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place (`node.transform.position.set(0, 1, 0)`).
- `resetInterpolation`: Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too.
- `processMode`: Gets or sets the node's process mode: whether the animations and particles of the node and the nodes under it stop while the scene is paused. `Inherit` by default.
  A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`Layer.processMode`), so a tree left at `Inherit` stops as a whole. `Always` is set on a node that runs while the scene is paused, such as a pause menu's 3D preview.
- `pickable`: Gets or sets a value indicating whether `Layer3d.pick` and `Layer3d.pickRay` can return the node and the nodes under it. True by default. A node set false and the nodes under it are drawn, and the nearest node behind them is returned instead.
- `parent`: Gets the node's parent, or null when the node isn't in a tree.
- `children`: Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add` and `remove`.
- `add`: Adds a node under this one. A node that already has a parent is removed from that parent first.
  - `child`: The node to add.
  - returns: The child, so that a node is created, added and assigned in one line.
- `remove`: Removes a node from under this one. A node that isn't a child is ignored.
  - `child`: The node to remove. It isn't disposed, and may be added again.
- `findChild`: Returns the first node under this one that has the provided name. The children are searched before their own children.
  - `name`: The name to locate.
  - returns: The node, or null when there isn't one.
- `findChildren`: Returns every node under this one that has the provided name, at any depth.
  - `name`: The name to locate.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.
- `computeWorld`: Computes the node's world transform as a matrix.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix.

  It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.
- `computeWorldPosition`: Computes the node's position in the world, as the simulation sets it. See `computeDrawnPosition` for reading where the node is drawn this frame.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in world units.

  The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.
- `computeDrawnPosition`: Computes where the node is drawn this frame, in the world. See `computeWorldPosition` for reading the position the simulation sets.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in world units.

  A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world position. Code in `update` that places something on the drawn node reads it: a camera, a UI marker, an effect.

  The steps are recorded from the first call, so until the next step the drawn position is the world position.
- `computeWorldDirection`: Computes a direction in the node's local space as a direction in the world, as the simulation sets the transforms. See `computeDrawnDirection` for reading the direction as drawn this frame.
  - `x`: The direction's x, in the node's local space.
  - `y`: The direction's y.
  - `z`: The direction's z.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The direction, of length 1, or 0 for a direction of length 0.

  The direction is rotated and scaled by the node's and its parents' transforms, then normalized. `(0, 0, -1)` is the node's forward. Simulation code reads it.
- `computeDrawnDirection`: Computes a direction in the node's local space as a direction in the world, as the node is drawn this frame. See `computeWorldDirection` for reading the direction the simulation sets.
  - `x`: The direction's x, in the node's local space.
  - `y`: The direction's y.
  - `z`: The direction's z.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The direction, of length 1, or 0 for a direction of length 0.

  A node turned in fixed steps, or a node under one, is drawn between its last two steps. Code in `update` that aims something along the drawn node reads it: a camera, an effect.
- `computeBounds`: Computes the box in the world that contains everything drawn by the node and the nodes under it.
  - `out`: Optional. The box written to. Created when omitted.
  - returns: The box, or null when they don't draw anything. In that case the out is unchanged.

  It is computed from the transforms as they are set, not as they are drawn between two fixed steps. A sprite's box is the one around the sphere the sprite reaches in any facing.

## ObjectLayer2d

*class* in [`engines/gyre/src/helix/gyre/ObjectLayer2d.hx`](../src/helix/gyre/ObjectLayer2d.hx), `import helix.gyre.ObjectLayer2d;`, extends `Node2d`

Represents an object layer of a `TileMap2d`: the layer's objects, read as data, and its tile objects drawn.

An object's place, size and points are in the node's local units, the map's pixels, as `TiledObject` has them. What an object stands for is the application's: a spawn point, a trigger area, a path, read by name (`findObject`) or from `objects`. A visible tile object is drawn as a tile, placed by its tileset's object alignment, `width` by `height`, turned by its rotation and flipped; the layer's objects are drawn by their y, or in their order when the layer's draw order is `index`. The other shapes aren't drawn.

```haxe
final tiledLayer:TiledLayer
var objects(get, never):haxe.ds.ReadOnlyArray<TiledObject>
var tint:Int
final parallaxX:Float
final parallaxY:Float
function findObject(name:String):Null<TiledObject>
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `objects`: Gets the layer's objects, in the map's order.
- `tint`: Gets or sets the color the layer's tile objects are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.
- `findObject`: Returns the first object of a name.
  - `name`: The object's name.
  - returns: The object, or null when there isn't one.

## ParticleEmitter2d

*class* in [`engines/gyre/src/helix/gyre/ParticleEmitter2d.hx`](../src/helix/gyre/ParticleEmitter2d.hx), `import helix.gyre.ParticleEmitter2d;`, extends `Node2d`

Represents many small particles moved by the engine in a 2D layer: sparks, dust, smoke.

One emitter is created for a kind of effect and burst wherever the effect happens, so 50 hits' sparks are one emitter. Particles are moved in the layer, not with the emitter: a particle emitted before the emitter moves or turns stays on its own path. An emitter follows its `Node2d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

Each particle is a soft round dot, or the emitter's image, `size` units wide and unturned in the layer. Its place, its velocity, its lifetime and its color at birth are fixed when it is emitted, and `size`, `gravity` and `endColor` apply to every particle alive. The particles are drawn at the emitter's place in the layer's order, the oldest first, and multiplied by the emitter's opacity and its parents'. Particles of an image next to sprites of that image and blend in the draw order are drawn in one draw with them. A particle outside the camera's view isn't drawn. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again. `Layer2d.pick` doesn't return an emitter.

The emitter uses its image's resource while the image is assigned, and the use ends when the emitter is disposed. While its image loads, the particles move and aren't drawn. After the image's load failed, each particle is a magenta square.

```haxe
function new(capacity:Int, ?imageHandle:ResourceHandle<ImageData>)
var capacity(default, null):Int
var particleCount(default, null):Int
var state(default, null):PlayState
var rate(default, set):Float
var lifetime(default, set):Float
var minSpeed:Float
var maxSpeed:Float
var spread(default, set):Float
var gravity:Float
var size(default, set):Float
var color:Int
var endColor:Int
var blend:BlendMode
var imageHandle(default, set):ResourceHandle<ImageData>
function burst(count:Int, x:Float, y:Float, ?color:Int):Void
function play():Void
function pause():Void
function resume():Void
function stop():Void
```

- `new`: Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward on the screen at 50 to 100 units a second.
  - `capacity`: The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one emitted past the capacity.
  - `imageHandle`: Optional. The image each particle draws. Without an image, each particle is a soft round dot.

  Each 2D emitter's random numbers are seeded by the count of 2D emitters created before it, so an application emits the same particles on every target and in every run.
- `capacity`: Gets the maximum count of particles alive at once.
- `particleCount`: Gets the count of particles alive.
- `state`: Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `rate`. A burst is emitted in every state.
- `rate`: Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are emitted by `burst` alone.
  The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter leaves a trail.
- `lifetime`: Gets or sets how long a particle lasts, in seconds, 0 or more, clamped. 1 by default. A particle lasts the lifetime set when it was emitted.
- `minSpeed`: Gets or sets the minimum speed a particle starts at, in the layer's units a second. 50 by default. Unchanged by the node's scale.
- `maxSpeed`: Gets or sets the maximum speed a particle starts at, in the layer's units a second. 100 by default. A maximum under `minSpeed` is read as `minSpeed`.
- `spread`: Gets or sets the angle particles start within on either side of the emitter's up direction, in radians, from 0 to π, clamped. π/4 by default. At π, particles are emitted in every direction.
  The up direction is the node's local -y axis through its world transform: upward on the screen for an unturned emitter, turned with the node and its parents, and mirrored by a negative scale on y.
- `gravity`: Gets or sets the acceleration on the layer's y, in units a second squared, downward when positive. 0 by default. At 980, particles fall as they would on Earth, where 100 units are a meter.
- `size`: Gets or sets a particle's width, in the layer's units, 0 or more, clamped. 6 by default. Unchanged by the node's scale, and multiplied by the camera's zoom as drawn.
  A particle of an image is as high as the image's proportions retain; a soft round dot is as high as it is wide.
- `color`: Gets or sets a particle's color when emitted, `0xAARRGGBB`, which its image is multiplied by. White by default.
- `endColor`: Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's lifetime. A transparent white by default, so particles fade out.
- `blend`: Gets or sets how particles are combined with what's drawn before them. `Add` by default, so that crossing particles glow. `Opaque` particles are squares of their color, or of their image's colors without its alpha.
- `imageHandle`: Gets or sets the image each particle draws, whole, or `ResourceHandle.none` for a soft round dot. The emitter retains it.
- `burst`: Emits particles at once, at a point in the layer, in every state. An emitter of bursts alone has a `rate` of 0.
  - `count`: The count of particles to emit. A count past `capacity` emits `capacity` particles.
  - `x`: The point's x, in the layer's units.
  - `y`: The point's y, in the layer's units.
  - `color`: Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst.

  The particles start within `spread` of the emitter's up direction as its transform sets it, as the rate's particles do.
- `play`: Starts emitting at `rate`. The particles alive continue.
- `pause`: Pauses the particles where they are.
- `resume`: Continues a paused emitter.
- `stop`: Stops emitting and removes the particles alive. A burst after the stop is emitted and moves.

## ParticleEmitter3d

*class* in [`engines/gyre/src/helix/gyre/ParticleEmitter3d.hx`](../src/helix/gyre/ParticleEmitter3d.hx), `import helix.gyre.ParticleEmitter3d;`, extends `Node3d`

Represents many small particles moved by the engine: sparks, dust, smoke.

One emitter is created for a kind of effect and burst wherever the effect happens, so 50 death bursts are one emitter and one draw. Particles are moved in the world, not with the emitter. An emitter follows its `Node3d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

Each particle is a soft round dot facing the camera. Its place, its velocity, its lifetime and its color at birth are fixed when it is emitted, and `size`, `gravity` and `endColor` apply to every particle alive. The particles of one emitter aren't sorted among themselves. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again.

```haxe
function new(capacity:Int)
var capacity(default, null):Int
var particleCount(default, null):Int
var state(default, null):PlayState
var rate(default, set):Float
var lifetime(default, set):Float
var minSpeed:Float
var maxSpeed:Float
var spread(default, set):Float
var gravity:Float
var size(default, set):Float
var color:Int
var endColor:Int
var blend:BlendMode
function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void
function play():Void
function pause():Void
function resume():Void
function stop():Void
```

- `new`: Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward at 1 to 2 world units a second.
  - `capacity`: The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one emitted past the capacity.

  Each emitter's random numbers are seeded by the count of emitters created before it, so an application emits the same particles on every target and in every run.
- `capacity`: Gets the maximum count of particles alive at once.
- `particleCount`: Gets the count of particles alive.
- `state`: Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `rate`. A burst is emitted in every state.
- `rate`: Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are emitted by `burst` alone.
  The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter leaves a trail.
- `lifetime`: Gets or sets how long a particle lasts, in seconds, 0 or more, clamped. 1 by default. A particle lasts the lifetime set when it was emitted.
- `minSpeed`: Gets or sets the minimum speed a particle starts at, in world units a second. 1 by default.
- `maxSpeed`: Gets or sets the maximum speed a particle starts at, in world units a second. 2 by default. A maximum under `minSpeed` is read as `minSpeed`.
- `spread`: Gets or sets the width of the cone that particles start in, in radians around the emitter's up direction, from 0 to π, clamped. π/4 by default. At π, particles are emitted in every direction.
- `gravity`: Gets or sets the acceleration on y, in world units a second squared. 0 by default. At -9.8, particles fall as they would on Earth, where a world unit is a meter.
- `size`: Gets or sets a particle's size, in world units, 0 or more, clamped. 0.1 by default.
- `color`: Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default.
- `endColor`: Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's lifetime. A transparent white by default, so particles fade out.
- `blend`: Gets or sets how particles are combined with what's behind them. `Add` by default, so that crossing particles glow.
  Particles blended by `Alpha` are drawn with the surfaces blended by alpha, back to front by the middle of the emitter's particles. `Opaque` particles are squares of their color, drawn before the blended surfaces.
- `burst`: Emits particles at once, at a point in the world, in every state. An emitter of bursts alone has a `rate` of 0.
  - `count`: The count of particles to emit. A count past `capacity` emits `capacity` particles.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `color`: Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst.

  The particles start in the cone around the emitter's up direction, as the rate's particles do.
- `play`: Starts emitting at `rate`. The particles alive continue.
- `pause`: Pauses the particles where they are.
- `resume`: Continues a paused emitter.
- `stop`: Stops emitting and removes the particles alive. A burst after it is emitted and moves.

## PlayState

*enum* in [`engines/gyre/src/helix/gyre/PlayState.hx`](../src/helix/gyre/PlayState.hx), `import helix.gyre.PlayState;`

Specifies the state of something that plays over time: an animation layer, a particle emitter, an audio player.

- `Stopped`: It hasn't been started, or it was stopped.
- `Playing`: It is playing.
- `Paused`: It was paused by its own `pause`, and remains where it was. The scene's pause doesn't change the state, and it remains `Paused` after the scene's pause ends.
- `Complete`: Its end was reached and it isn't looping.

## PointLight3d

*class* in [`engines/gyre/src/helix/gyre/PointLight3d.hx`](../src/helix/gyre/PointLight3d.hx), `import helix.gyre.PointLight3d;`, extends `Light3d`

Represents a light shining every way from one place, such as a lamp or a torch.

Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity) and by the falloff at the bounds' nearest point. A short `range` on each of many lamps lights each draw by the lamps near it.

With `castsShadows`, shadows are cast every way out to `range`, rendered as six faces, at about six times a directional light's cost.

```haxe
function new()
var range(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, reaching 10 world units.
- `range`: Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the range isn't lit by the light.

## Pointer

*class* in [`engines/gyre/src/helix/gyre/Pointer.hx`](../src/helix/gyre/Pointer.hx), `import helix.gyre.Pointer;`

Provides the pointer (`Application.pointer`): the mouse, or the first finger down, as one place and one press.

A press is the mouse's left button's or a finger's, and ends with one release. While it lasts, the other fingers and the mouse are ignored, and one of them still down after it is ignored until it is pressed again. A finger that a `UiStick` claims as it lands isn't the pointer until it lifts, so another finger can be while the first steers. A press also ends when the window loses focus or is hidden, and when the system cancels a touch.

The pointer is read in `Scene.update`. `pressed` and `released` are true for one frame, as `Actions.isPressed` is, so `Scene.fixedUpdate` misses one in a frame without a step and reads it again at each step of a frame with several.

```haxe
override function update(delta:Float) {
	var pointer = application.pointer;
	if (pointer.pressed && !pointer.overUi)
		selected = world.pick(pointer.x, pointer.y);
}
```

```haxe
var x(default, null):Float
var y(default, null):Float
var present(default, null):Bool
var down(default, null):Bool
var pressed(default, null):Bool
var released(default, null):Bool
var overUi(get, never):Bool
```

- `x`: Gets the pointer's x, in design pixels, the place passed to `Layer2d.pick`. A lifted finger's last place remains.
- `y`: Gets the pointer's y, in design pixels.
- `present`: Gets a value indicating whether the mouse is over the window, or a finger is down or lifted this frame.
- `down`: Gets a value indicating whether the mouse's left button or the finger is down.
- `pressed`: Gets a value indicating whether the pointer was pressed this frame. A press and a release inside one frame set both.
- `released`: Gets a value indicating whether the pointer was released this frame.
- `overUi`: Gets a value indicating whether the pointer is over a visible panel, button or slider, or drags a control. A game ignores its presses then.
  A stick, a label, an image or a bar doesn't count. A press or a release on a control counts for its whole frame, also after the control's `onPress` hides it.

## Polygon2d

*class* in [`engines/gyre/src/helix/gyre/Polygon2d.hx`](../src/helix/gyre/Polygon2d.hx), `import helix.gyre.Polygon2d;`, extends `Node2d`

Represents a polygon of a color in a 2D layer, filled or outlined: a hill, a ship's hull, a room's floor.

The points are in local units, placed by the node's world transform, in either order around the polygon, and the polygon may be concave. It is filled by triangles, divided again only after its points change. Its edges are expected not to cross, and a polygon whose edges cross is filled with gaps or overlaps. With `outlineWidth` above 0, only its outline is drawn, inside its edges, its corners joined as a closed `Line2d`'s are. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a polygon outside the camera's view isn't drawn.

```haxe
var hill = world.root.add(new Polygon2d([new Vector2(0, 100), new Vector2(60, 20), new Vector2(140, 60), new Vector2(200, 100)]));
hill.color = 0xff2a9d8f;
```

```haxe
function new(?points:Array<Vector2>)
var points(default, set):Array<Vector2>
var color:Int
var outlineWidth(default, set):Float
```

- `new`: Creates a polygon.
  - `points`: Optional. The points, in local units. The polygon retains the array, and an empty one is created when omitted.
- `points`: Gets or sets the points around the polygon, in local units, in either order. Null is replaced by an empty array.
  The array is read at each frame: a point moved in place (`polygon.points[0].set(x, y)`), added (`push`) or removed is drawn at its new place from the next frame, without allocating once the polygon's triangles have room for its points. A point equal to the one before it is skipped, and a polygon of fewer than three distinct points isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the polygon's edges. 0 by default, which fills the polygon. A negative value is clamped to 0.

## ProcessMode

*enum* in [`engines/gyre/src/helix/gyre/ProcessMode.hx`](../src/helix/gyre/ProcessMode.hx), `import helix.gyre.ProcessMode;`

Specifies whether a node or an audio player runs while its scene is paused (`Scene.paused`).

- `Inherit`: It runs as its parent does. A node at the top of a tree, such as a scene's `root`, and an audio player run as `Pausable`.
- `Pausable`: It stops while the scene is paused, where it is, and continues from there once the pause ends.
- `Always`: It runs whether the scene is paused or not, such as a pause menu's 3D preview or its music.

## Rectangle2d

*class* in [`engines/gyre/src/helix/gyre/Rectangle2d.hx`](../src/helix/gyre/Rectangle2d.hx), `import helix.gyre.Rectangle2d;`, extends `Node2d`

Represents a rectangle of a color in a 2D layer, filled or outlined: a wall, a paddle, a health bar's back.

Its size is in the layer's units, and the node's scale multiplies it. The rectangle is placed at its anchor and turns about it. With `outlineWidth` above 0, only its outline is drawn, inside its edges. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a rectangle outside the camera's view isn't drawn.

```haxe
function new(?width:Float = 0, ?height:Float = 0, ?color:Int = 0xffffffff)
var width(default, set):Float
var height(default, set):Float
var color:Int
var outlineWidth(default, set):Float
var anchorX(default, set):Float
var anchorY(default, set):Float
```

- `new`: Creates a rectangle.
  - `width`: Optional. The width, in the layer's units. 0 by default.
  - `height`: Optional. The height, in the layer's units. 0 by default.
  - `color`: Optional. The color, `0xAARRGGBB`. White by default.
- `width`: Gets or sets the width, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `height`: Gets or sets the height, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the rectangle's edges. 0 by default, which fills the rectangle. A negative value is clamped to 0, and an outline at least half as wide as the rectangle's shorter side fills it.
- `anchorX`: Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 across its width, clamped. 0.5 by default, the middle. 0 is the left edge.
- `anchorY`: Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 down its height, clamped. 0.5 by default, the middle. 0 is the top edge.

## ResourceHandle<T>

*abstract* in [`engines/gyre/src/helix/gyre/ResourceHandle.hx`](../src/helix/gyre/ResourceHandle.hx), `import helix.gyre.ResourceHandle;`

Represents a resource retained by `Resources`: an image, a sound, a font, a model's data, a mesh, a text, a sprite sheet, a surface shader or a material, loaded from an asset or created in code. A handle is an integer, typed by the resource it refers to (`ResourceHandle<ImageData>`). The scene whose code requests or creates a resource retains it, and so does each object assigned the handle. The resource is released with its last use.

A handle is valid as soon as it is returned, and remains the same while its resource changes: it doesn't refer to any data while the asset loads, then to the loaded data, then to the data loaded again when the asset changes in development. An application works with handles. A node, a material or a skin is assigned one (`imageHandle`, `fontHandle`, `modelDataHandle`), draws what it refers to now, and has the properties an application reads. A handle of a resource that was released isn't valid, and reading its properties is refused with an exception. `ResourceHandle.none` doesn't refer to any resource, and is a property's value without one. A handle isn't null: null assigned or passed where a handle is expected is refused as the application builds, on every target.

```haxe
import helix.gyre.ResourceHandle;

var heroHandle:ResourceHandle<ImageData> = resources.loadImageData("assets/hero.png");
var sprite = root.add(new Sprite3d(heroHandle));
```

```haxe
static inline var none:ResourceHandle<Void>
var ready(get, never):Bool
var failed(get, never):Bool
var resource(get, never):Null<T>
```

- `none`: The handle that doesn't refer to any resource. It isn't ready, it hasn't failed, and its resource is null. It is assigned to a handle of any type (`sprite.imageHandle = ResourceHandle.none`).
- `ready`: Gets a value indicating whether the resource is ready: its asset is loaded, or it was created in code. False while the asset loads, and after its load has failed. A resource requested during `Scene.preload` is ready in `enter`.
- `failed`: Gets a value indicating whether the resource's asset failed to load. The failure is logged with the asset's path and the reason.
- `resource`: Gets the resource itself, or null while its asset loads and after its load has failed. It is seldom required: the objects have the properties an application reads. It is read for the data alone, such as a mesh's vertices for a collision shape, and to set a material's values (`materialHandle.resource.color = 0xFFFF0000`).

## Resources

*class* in [`engines/gyre/src/helix/gyre/Resources.hx`](../src/helix/gyre/Resources.hx), `import helix.gyre.Resources;`

Provides an application's resources: those loaded from its assets (a model's data, animations, images, sounds, fonts, text and sprite sheets), and those created in code (meshes, images, sounds, sprite sheets, surface shaders and materials).

An asset is a file the application ships. A resource is reusable data, loaded or created in code, shared through a handle and counted by its users. An object, such as a node or an audio player, is the application's own, and uses resources. A glTF file is an asset, the meshes, textures and materials read from it are resources, and each `Model3d` placed in a scene is an object.

Each kind of resource is read by its own load call, and the code that reads a kind is included in an application only when it calls that kind's load: `loadModelData` alone includes the glTF and OBJ readers, `loadFontData` alone the font rasterizer, `loadSpriteSheet` alone Aseprite's reader, and `loadTileMapData` alone Tiled's.

Each resource is retained here and referred to by a `ResourceHandle`, returned at once by a request. A node, a material or a skin is assigned the handle, and doesn't draw the resource until the resource is ready. A model's meshes and an image aren't drawn while they load. An image whose load failed is drawn solid magenta, so the failure stands out. An application works with handles, and the objects have the properties it reads. A resource requested during `Scene.preload` is ready before that scene's `enter` is called.

There is one resource for each path. A second request for the same path returns the same handle, and the file isn't loaded again. A resource created in code is retained in the same way, without a path (`createMesh3d`, `createImageData`, `createAudioData`, `createShader`, `createMaterial3d`, `cloneMaterial3d`, `createSpriteSheet`). Every resource is counted alike. The scene whose code requests or creates it retains it, and so does each object it is assigned to: a model, a part, a sprite, a UI node, an audio player, a material using a texture or a shader, or a sprite sheet using its image. It is released with its last use, and its copy on the GPU with it. A material's own uses of its texture and its shader end when it is released. A request or a creation is the current scene's, wherever it is issued: in `preload`, `enter` or `update`. A resource requested or created before the first scene's `preload` is retained while the application runs. On a scene change, the next scene's requests are issued before the current scene's uses end, so a resource both scenes request isn't loaded again. A scene's use of a resource created in code ends early with `release`. A resource is replaced on an object by assigning another handle (`model.parts[0].meshHandle = other`).

A failed load is logged with the asset's path and the reason, and the handle doesn't refer to any data.

A changed asset is loaded again once the assets are notified of the change (`Assets.notifyChanged`, which a page's development build calls), and its handle refers to the new data from the start of the next frame, so every object that uses it displays the new contents. The old data is retained when the new fails to load. A failed asset that is changed and then loads becomes ready. Only the requested file is watched: a change of a file that a glTF, OBJ or BMFont file names, such as its buffer, a texture or a page, isn't detected. A tile map is the exception: its tilesets' files and its images are watched with it. A stream isn't loaded again.

```haxe
var pendingCount(default, null):Int
function loadModelData(path:String):ResourceHandle<ModelData>
function loadAnimationData(path:String):ResourceHandle<AnimationData>
function loadAudioData(path:String):ResourceHandle<AudioData>
function loadAudioStream(path:String):ResourceHandle<AudioStream>
function loadImageData(path:String):ResourceHandle<ImageData>
function loadFontData(path:String, size:Int):ResourceHandle<FontData>
function loadBmFontData(path:String):ResourceHandle<FontData>
function loadTextData(path:String):ResourceHandle<TextData>
function loadSpriteSheet(path:String):ResourceHandle<SpriteSheet>
function createSpriteSheet(imageHandle:ResourceHandle<ImageData>, cellWidth:Int, cellHeight:Int):ResourceHandle<SpriteSheet>
function createMesh3d(mesh:Mesh3d):ResourceHandle<Mesh3d>
function createImageData(image:ImageData):ResourceHandle<ImageData>
function createAudioData(samples:haxe.io.Bytes, channelCount:Int):ResourceHandle<AudioData>
function createShader(shader:Shader):ResourceHandle<Shader>
function createMaterial3d(?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d>
function cloneMaterial3d(materialHandle:ResourceHandle<Material3d>, ?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d>
function release(handle:ResourceHandle<T>):Void
function loadTileMapData(path:String):ResourceHandle<TileMapData>
```

- `pendingCount`: Gets the count of resources requested that aren't ready yet and haven't failed.
- `loadModelData`: Requests a model's data from a glTF (`.gltf` or `.glb`) or OBJ (`.obj`) asset: its meshes, textures, skeleton and animations, shared by every `Model3d` created with it.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The model's data's handle.
  - throws `String`: Another extension.
- `loadAnimationData`: Requests the animations of a glTF asset (`.gltf` or `.glb`), to be played by a model created from another asset (`Model3d.addAnimations`).
  - `path`: The asset's path, relative to the application's directory.
  - returns: The animations.
  - throws `String`: Another extension.
- `loadAudioData`: Requests a sound from a WAV, Ogg Vorbis, MP3 or FLAC asset, decoded whole.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The sound's data.
- `loadAudioStream`: Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream of its own.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The stream.
- `loadImageData`: Requests an image from a PNG, JPEG, BMP, TGA or GIF asset (its first frame), uploaded as a texture.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The image.
- `loadFontData`: Requests a font from a TrueType or OpenType asset, rasterized at a size as the application runs. There is one resource for each path and size. The first call includes the platform's font rasterizer in the application. A font baked ahead (`loadBmFontData`) doesn't.
  - `path`: The asset's path, relative to the application's directory.
  - `size`: The font's size, in design pixels.
  - returns: The font.

  The glyphs rasterized are printable ASCII (U+0020 to U+007E) and Latin-1's (U+00A0 to U+00FF).
- `loadBmFontData`: Requests a font baked ahead into a BMFont: its `.fnt` in the text format, and its pages, PNG images the `.fnt` names beside it. The glyphs are read as they were baked, so the application doesn't include a font rasterizer. A TrueType or OpenType font is baked so as the application builds, by `helix.services.tools.FontBaker.bake`.
  - `path`: The `.fnt` asset's path, relative to the application's directory.
  - returns: The font.

  The font's size is the `.fnt`'s line height, and its ascent the `.fnt`'s base. A page that is gray and opaque everywhere is read as coverage, white with the gray as alpha. A `.fnt` with a distance field of type sdf and range 4 (as `BmFontFile` reads one) is read as signed distances (`FontKind.Distance`). Another distance field (psdf, msdf, mtsdf, or another range) fails to load, its type or range logged. Only the `.fnt` is watched: a changed page isn't detected.
- `loadTextData`: Requests the text of an asset, read as UTF-8.
  - `path`: The asset's path, relative to the application's directory.
  - returns: The text resource.

  A byte-order mark at the start is skipped. An asset that isn't UTF-8 text fails to load, the first byte that isn't logged.
- `loadSpriteSheet`: Requests a sprite sheet exported by Aseprite: its JSON (`.json`, in the hash form or the array form) and the image its `meta.image` names, beside it. Each frame is a cell, in the file's order, shown for its `duration`. Each tag is a clip of its frames, in its direction: `forward`, `reverse`, `pingpong` (forward then back, its ends shown once) or `pingpong_reverse`. A second tag of a name is skipped, and a file without tags has one clip, `default`, of every frame. A trimmed frame is drawn at its place in its untrimmed source. A tag's `repeat`, its layers and its slices are ignored.
  - `path`: The JSON asset's path, relative to the application's directory.
  - returns: The sheet's handle, for `AnimatedSprite2d`.
  - throws `String`: Another extension.

  The sheet is ready once its image is: the image is decoded with it, and isn't shared with a `loadImageData` of the same path. A file that isn't Aseprite's sheet, a rotated frame, a direction of another name, a frame outside its image, or an image that fails to load fails the sheet, the reason logged. Only the JSON is watched: a changed image is read again with the JSON once the JSON changes.
- `createSpriteSheet`: Creates a sprite sheet of equal cells cut from an image, counted from the top left along each row, and retains it as a resource. Its clips are added in code (`SpriteSheet.addClip`). The sheet is ready at once, and retains its image, which may still load. Each call creates another sheet.
  - `imageHandle`: The image's handle.
  - `cellWidth`: A cell's width, in the image's pixels.
  - `cellHeight`: A cell's height, in the image's pixels.
  - returns: The sheet's handle, for `AnimatedSprite2d`.
  - throws `String`: `ResourceHandle.none`, a released image's handle, or a cell less than a pixel across.
- `createMesh3d`: Retains a mesh created in code, such as `Mesh3d.fromSphere(0.1, 8, 6)`, as a resource, so it and its copy on the GPU are counted and released as a loaded one is. One mesh used by many nodes is retained once: a second call with the same mesh returns the same handle.
  - `mesh`: The mesh.
  - returns: The mesh's handle.
- `createImageData`: Retains an image created in code as a resource, so it is drawn by a sprite, a UI image or a material, and it and its copy on the GPU are counted and released as a loaded one is. A second call with the same image returns the same handle.
  - `image`: The image.
  - returns: The image's handle.
- `createAudioData`: Creates a sound from samples and retains it as a resource, stored whole as a loaded sound is. Each call creates another sound. Once the sound is released, its memory is released.
  - `samples`: 32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo. The samples are copied, and a partial frame at the end is ignored.
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - returns: The sound's handle.
  - throws `String`: When channelCount isn't 1 or 2, or the samples don't contain a whole frame.
- `createShader`: Retains a surface shader as a resource, so materials share it and its programs on the GPU are counted and released as a loaded resource is. A second call with the same shader returns the same handle. In development, the shader is replaced in place when its file changes, and its handle remains the same.
  - `shader`: The shader, from `Material3d.compileSurface`.
  - returns: The shader's handle, for `createMaterial3d` and `cloneMaterial3d`.
  - throws `String`: A shader that isn't from `Material3d.compileSurface`.

  ```haxe
  var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
  ```
- `createMaterial3d`: Creates a material: white, rough and not metallic, opaque, and lit. Its values are set through its handle's resource, which is ready at once (`materialHandle.resource.color = 0xFFFF0000`). The material retains its shader and its texture.
  - `shaderHandle`: Optional. A surface shader's handle, from `createShader`. When omitted, the material is shaded by its values alone.
  - returns: The material's handle, for `Model3d.materialHandle`, `MeshPart3d.materialHandle`, `Sprite3d.materialHandle` and `Model3d.fromMesh`.
  - throws `String`: A handle that isn't a shader's from `createShader`, or a released shader's handle.
- `cloneMaterial3d`: Creates a copy of a material: its shader, its values and its textures, those read from a model's file included. A change to one isn't applied to the other, so a file's material is changed for one model through a copy assigned to its parts.
  - `materialHandle`: The material copied, from `createMaterial3d`, `cloneMaterial3d` or a model's part (`MeshPart3d.materialHandle`).
  - `shaderHandle`: Optional. A surface shader's handle, from `createShader`, which shades the copy in place of the material's own. Every value and texture is copied, so a file's material is flashed or tinted by a shader and retains its maps.
  - returns: The copy's handle.
  - throws `String`: `ResourceHandle.none`, a released material's handle, or a shader's handle that isn't from `createShader`.
- `release`: Ends the use of a resource created in code by the scenes whose code created it, before those scenes end, for an application that creates resources over a long scene. For a resource created before the first scene's `preload`, the application's use ends. The resource is released at once, unless an object retains it, and its handle isn't valid after that. A loaded resource is released by its scenes, and doesn't require it.
  - `handle`: The resource's handle, from a `create` or `clone` call.
  - throws `String`: A handle of a loaded resource, a handle whose scene's use has ended already, `ResourceHandle.none`, or a released resource's handle.
- `loadTileMapData`: Requests a map created in Tiled, saved as JSON (`.tmj`, or `.json`): its tilesets in `.tsj` files of their own beside it, and the images its tilesets, tiles and image layers name, decoded, for `TileMap2d`. A tileset that can't be read fails the map, logged. An image that can't be read or decoded is logged, and its tiles are drawn magenta.
  - `path`: The map's path, relative to the application's directory.
  - returns: The map's data's handle, for `TileMap2d`.
  - throws `String`: Another extension.

  The map's file, its tilesets' files and its images are watched: a change of any of them loads the map again with every file it names, and each `TileMap2d` of the map creates its layers again from the new data, the cells set by the application discarded.

## Scene

*class* in [`engines/gyre/src/helix/gyre/Scene.hx`](../src/helix/gyre/Scene.hx), `import helix.gyre.Scene;`

Represents one part of an application, such as a game's title, its play or its game over, with the nodes it displays and the code that controls it.

This class is extended, and the methods a scene requires are overridden. Resources are requested in `preload`, and each is ready when `enter` is called. The application's state is retained in the scene's own fields, not in its nodes. The nodes are only what is drawn.

A scene's nodes are in its layers, each a tree and the camera it is drawn through, a `Layer3d` or a `Layer2d`, and in its `ui`. A scene without a layer draws its background and its UI.

```haxe
import helix.gyre.Layer3d;
import helix.gyre.Model3d;
import helix.gyre.Resources;
import helix.gyre.Scene;

class PlayScene extends Scene {
	final world = new Layer3d();

	override function preload(resources:Resources) {
		resources.loadModelData("assets/models/barrel.glb");
	}

	override function enter() {
		addLayer(world);
		world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
	}
}
```

```haxe
function new()
var application(default, null):Application
var layers(default, null):Array<Layer>
var ui(default, null):UiNode
var background:Int
var paused:Bool
var pausedNow(get, never):Bool
var time(default, null):Time
var tweens(default, null):Tweens
var uiTweens(default, null):Tweens
function addLayer(layer:T):T
function removeLayer(layer:Layer):Void
function preload(resources:Resources):Void
function enter():Void
function fixedUpdate(step:Float):Void
function update(delta:Float):Void
function exit():Void
```

- `new`: Creates a scene. Its nodes are created in `enter`, once the application and the scene's resources are available.
- `application`: Gets the application playing this scene, or null before the scene is entered.
- `layers`: Gets the scene's layers, drawn first to last. The UI is drawn over them. The array is the scene's own. It is changed only through `addLayer` and `removeLayer`.
- `ui`: Gets the root of the scene's UI, which is drawn over the layers and laid out in the design size.
- `background`: Gets or sets the color the view is cleared to before the layers are drawn, `0xAARRGGBB`. Dark grey by default.
- `paused`: Gets or sets a value indicating whether the scene is paused, which is how a game is paused as a whole. False by default, and set to false when the scene is entered.
  While the scene is paused, frames are still drawn and `update` is still called with a delta of 0, so a pause menu's input is read. The fixed steps aren't executed. The scene's timers and `tweens` stop, and so do the animations and particles of each node that runs as `Pausable` (`Node3d.processMode`, `Layer.processMode`), and the voices of each `AudioPlayer` whose `processMode` is `Pausable`. Each stops where it is and continues from there once the pause ends. The time that passes while paused is discarded, not executed later. The UI, `uiTweens`, and the nodes, layers and players whose `processMode` is `Always` continue.

  A thing's own `pause` is its own state (`PlayState.Paused`), which the scene's pause doesn't change.
- `pausedNow`: Gets a value indicating whether the scene is paused now, for any reason. The reasons are: `paused` is true, the window is hidden (a page's tab or a phone's application in the background), or the window isn't focused while `Application.pauseWhenUnfocused` is set. Each reason pauses the scene as `paused` does, and the value of `paused` is unchanged. While the window is hidden, the voices of every `AudioPlayer` are stopped too, whatever its `processMode`.
- `time`: Gets the scene's timers (`time.after(0.8, strike)`, `time.every(30, raiseCap)`). They are read on the game's clock, the seconds played, so they stop while the scene is paused, and they are cancelled when the scene is exited.
- `tweens`: Gets the scene's tweens. They are advanced by the seconds played, so they stop while the scene is paused, and they are disposed when the scene is exited.
- `uiTweens`: Gets the UI's tweens. They are advanced by the real seconds, so they continue while the scene is paused, as the UI does, such as a card sliding in on a pause menu, and they are disposed when the scene is exited.
- `addLayer`: Adds a layer above the scene's others, and returns it. A layer already in a scene is removed from that scene first, so a layer added again to its own scene is moved above the others.
  - `layer`: The layer to add.
  - returns: The layer, so that a layer is created, added and assigned in one line.
- `removeLayer`: Removes a layer from the scene. A layer that isn't the scene's is ignored.
  - `layer`: The layer to remove. The layer and its nodes aren't disposed, and the layer may be added again.
- `preload`: Requests the resources the scene requires before it is entered. Called before `enter`. Each resource requested here is ready when `enter` is called. A failed load prevents the scene from being entered, and the asset's path and the reason are logged, and also displayed on the screen when `Application.failedLoadsDisplayed` is set. Empty by default.
  - `resources`: The application's resources, which are also available later as `application.resources`.
- `enter`: Creates the scene's nodes and initializes its state. Called once the resources requested in `preload` are ready. Empty by default.
- `fixedUpdate`: Advances the scene's simulation by one fixed step. Called once for each step due, which may be zero or several times a frame. Not called while the scene is paused. Empty by default.
  - `step`: The step's length in seconds, `ApplicationOptions.fixedStep`.
- `update`: Advances what isn't simulated by fixed steps: input that opens menus, the camera, the UI. Called once a frame, also while the scene is paused. Empty by default.
  - `delta`: The seconds played since the last frame, 0 while the scene is paused.
- `exit`: Releases what the scene created outside its nodes. Called when the scene is replaced or the application quits, before the scene's nodes are disposed. Empty by default.

## SceneTransition

*enum* in [`engines/gyre/src/helix/gyre/SceneTransition.hx`](../src/helix/gyre/SceneTransition.hx), `import helix.gyre.SceneTransition;`

Specifies how a change of scene is displayed.

- `Cut`: The next scene is displayed at once.
- `Fade(seconds:Float, color:Int)`: The view is faded to a color and back.
  - `seconds`: The length of the whole transition: half fading out, half fading in.
  - `color`: The color faded through, `0xAARRGGBB`.

## SpotLight3d

*class* in [`engines/gyre/src/helix/gyre/SpotLight3d.hx`](../src/helix/gyre/SpotLight3d.hx), `import helix.gyre.SpotLight3d;`, extends `Light3d`

Represents a light shining in a cone from one place, such as a flashlight or a stage light.

Its position is the node's, and its direction is the node's forward direction, which is set with `transform.lookAt`. The cone is full within `innerAngle` and fades to zero at `outerAngle`. The light dims with the square of the distance and fades to zero at its `range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity), by the falloff at the bounds' nearest point, and by the cone.

With `castsShadows`, shadows are cast within the cone out to `range`, at the cost of one depth pass.

```haxe
function new()
var range(default, set):Float
var innerAngle(default, set):Float
var outerAngle(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, reaching 10 world units, pointing down, its cone full to π/6 and fading out at π/4.
- `range`: Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the range isn't lit by the light.
- `innerAngle`: Gets or sets the angle from the cone's middle within which the light is full, in radians, from 0 to `outerAngle`, clamped. π/6 by default.
- `outerAngle`: Gets or sets the angle from the cone's middle at which the light fades to zero, in radians, from 0 to just under π/2, clamped. π/4 by default.

## Sprite2d

*class* in [`engines/gyre/src/helix/gyre/Sprite2d.hx`](../src/helix/gyre/Sprite2d.hx), `import helix.gyre.Sprite2d;`, extends `Node2d`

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

## Sprite3d

*class* in [`engines/gyre/src/helix/gyre/Sprite3d.hx`](../src/helix/gyre/Sprite3d.hx), `import helix.gyre.Sprite3d;`, extends `Node3d`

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

## SpriteBatch2d

*class* in [`engines/gyre/src/helix/gyre/SpriteBatch2d.hx`](../src/helix/gyre/SpriteBatch2d.hx), `import helix.gyre.SpriteBatch2d;`, extends `Node2d`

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

## SpriteSheet

*class* in [`engines/gyre/src/helix/gyre/SpriteSheet.hx`](../src/helix/gyre/SpriteSheet.hx), `import helix.gyre.SpriteSheet;`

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

## Text2d

*class* in [`engines/gyre/src/helix/gyre/Text2d.hx`](../src/helix/gyre/Text2d.hx), `import helix.gyre.Text2d;`, extends `Node2d`

Represents one or more lines of text in a 2D layer: a name over a character, a damage number, a sign.

The text is laid out in a box, as a `UiLabel` is: lines are broken at line breaks and, with a wrap width, wrapped between words, a word wider than the wrap width broken between its characters, and each line placed across the box by `alignment`. A character the font lacks is drawn as its `?`. The box is placed at its anchor and turns about it, its sizes in the layer's units, which the node's scale multiplies. The text is laid out again only when its text, its font, its size or its wrap width changes, and not when it moves.

The glyphs are drawn from the font's atlas, scaled by `size`, the node's scale and the camera's zoom. The built-in font's pixels stay sharp squares at any scale, a distance-field font's edges stay sharp at any scale, and a coverage font is sharpest drawn at the size it was created at. Texts of one font next to each other in the draw order are drawn in one draw, and a text outside the camera's view isn't drawn.

The text uses its font's resource while the font is assigned, and the use ends when the text is disposed. While its font loads, the text isn't drawn and its size is 0. After the font's load failed, the text is drawn in the built-in font in magenta.

```haxe
function new(text:String, ?fontHandle:ResourceHandle<FontData>)
var text(default, set):String
var fontHandle(default, set):ResourceHandle<FontData>
var size(default, set):Float
var color:Int
var wrapWidth(default, set):Float
var alignment(default, set):Float
var anchorX(default, set):Float
var anchorY(default, set):Float
var width(get, never):Float
var height(get, never):Float
```

- `new`: Creates a text.
  - `text`: The text.
  - `fontHandle`: Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. A built-in font, 20 units high, is used when omitted.
- `text`: Gets or sets the text. A new line is started at each line break. Null is replaced by an empty string.
- `fontHandle`: Gets or sets the font, or `ResourceHandle.none` for the built-in font. The text retains it.
- `size`: Gets or sets the height of a line from the font's ascent to its descent, in the layer's units. 0 by default, which draws the font at the size it was created at, and the built-in font 20 units high. A negative value is clamped to 0.
- `color`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `wrapWidth`: Gets or sets the width that text is wrapped at, in the layer's units. 0 by default. At 0, text isn't wrapped. A negative value is clamped to 0.
- `alignment`: Gets or sets where each line is placed across the box's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the right. 0 by default.
- `anchorX`: Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 across its width, clamped. 0.5 by default, the middle. 0 is the left edge.
- `anchorY`: Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 down its height, clamped. 0.5 by default, the middle. 0 is the top edge.
- `width`: Gets the width of the text's box, in the layer's units: the wrap width when it is set, the widest line's otherwise. 0 while the font loads.
- `height`: Gets the height of the text's box, in the layer's units: from the first line's top to the last line's bottom. 0 while the font loads.

## TextData

*class* in [`engines/gyre/src/helix/gyre/TextData.hx`](../src/helix/gyre/TextData.hx), `import helix.gyre.TextData;`

Represents a text resource: the text of a file, requested from `Resources.loadTextData`.

```haxe
var text(default, null):String
```

- `text`: Gets the file's text, read as UTF-8.

## TileLayer2d

*class* in [`engines/gyre/src/helix/gyre/TileLayer2d.hx`](../src/helix/gyre/TileLayer2d.hx), `import helix.gyre.TileLayer2d;`, extends `Node2d`

Represents a tile layer of a `TileMap2d`: a grid of cells, each a global tile id with its flip bits, drawn from the map's tilesets.

A cell is `TileMap2d.tileWidth` by `tileHeight` of the node's local units, the map's pixels, from the map's top left corner; an infinite map's layer starts at `firstColumn` and `firstRow`, which may be negative. A tile is drawn from its cell's bottom left corner at its own size, moved by its tileset's offset, flipped as its id's bits state (`TiledMap.FLIPPED_HORIZONTALLY`, `FLIPPED_VERTICALLY`, `FLIPPED_DIAGONALLY`), its pixels sampled nearest. An animated tile displays its frames on the scene's clock, the real one under `Always`, every cell of it in step. A tile whose image failed to load is drawn magenta.

The layer's cells are its own copy of the map's: `setCell` changes this layer alone, and is drawn at the next frame. Only the cells in the camera's view are written each frame, so a large map costs the cells its view displays. The tiles of one image in a layer are one draw, unless the map's tiles reach out of their cells, when they are drawn in the map's render order and a draw ends where the image changes.

```haxe
final tiledLayer:TiledLayer
var tint:Int
final parallaxX:Float
final parallaxY:Float
final firstColumn:Int
final firstRow:Int
final columnCount:Int
final rowCount:Int
var solid(default, set):Bool
function getCell(column:Int, row:Int):Int
function setCell(column:Int, row:Int, globalId:Int):Bool
function getTile(column:Int, row:Int):Null<TiledTile>
function getColumnAt(x:Float):Int
function getRowAt(y:Float):Int
function computeCellCenter(column:Int, row:Int, ?out:Vector2):Vector2
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `tint`: Gets or sets the color the layer's tiles are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'. 1 moves with the map, 0 stays in place in the view. The layer is moved by the camera's distance from the map's parallax origin (`TiledMap.parallaxOriginX`) times 1 less this.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.
- `firstColumn`: Gets the layer's first column: negative or past 0 in an infinite map.
- `firstRow`: Gets the layer's first row.
- `columnCount`: Gets the count of the layer's columns.
- `rowCount`: Gets the count of the layer's rows.
- `solid`: Gets or sets a value indicating whether the layer's tiles stop bodies (`Body2d`). False by default.
  A tile is solid where the rectangles of its collision shapes are, drawn in Tiled's collision editor, and follow its flips. A tile without one is solid in its whole cell. The collision shapes that aren't rectangles are ignored, logged once for a map. A cell set by `setCell` changes at the next step.

  The tiles are those of an orthogonal map. They are solid where the layer's node is: its place, turn and scale apply, and its parallax doesn't, so a solid layer's is 1. They stay solid while the layer isn't visible. A tile meets the bodies whose `Collider2d.mask` includes group 1.

  A layer that the application moves, itself or with its map or a node above, moves the bodies standing on its tiles and pushes the bodies it moves into, as a moved `Collider2d` does. A body stops moving with it once `setCell` empties the cell it stands on. To place the layer elsewhere at once, set `solid` to false for a step.

  A map loaded again has the same layers solid. Its layers are other nodes, created at the map's place: the bodies on the old layers aren't moved by the change.
- `getCell`: Returns a cell's global tile id, its flip bits included (`TiledMap.ID_MASK`).
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - returns: The global id, or 0 for an empty cell or a place outside the layer.
- `setCell`: Sets a cell's global tile id, its flip bits included, drawn at the next frame. 0 empties the cell.
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - `globalId`: The global id: a tileset's `firstGlobalId` plus the tile's id, and the flip bits (`TiledMap.FLIPPED_HORIZONTALLY`).
  - returns: False when the place is outside the layer or the id isn't a tile of the map's tilesets.
- `getTile`: Returns a cell's tile as its tileset lists it, with its class, properties, animation and collision shapes.
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - returns: The tile, or null for an empty cell, a place outside the layer, or a tile its tileset doesn't list.
- `getColumnAt`: Returns the column containing a place in the node's local units, the map's pixels. A place outside the layer returns a column outside it.
  - `x`: The place's x, in the node's local units.
  - returns: The column.
- `getRowAt`: Returns the row containing a place in the node's local units, the map's pixels. A place outside the layer returns a row outside it.
  - `y`: The place's y, in the node's local units, growing downward.
  - returns: The row.
- `computeCellCenter`: Computes the middle of a cell in the node's local units, the map's pixels.
  - `column`: The cell's column.
  - `row`: The cell's row.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The cell's middle.

## TileMap2d

*class* in [`engines/gyre/src/helix/gyre/TileMap2d.hx`](../src/helix/gyre/TileMap2d.hx), `import helix.gyre.TileMap2d;`, extends `Node2d`

Represents a map created in Tiled in a 2D layer: a child node for each of the map's layers, in their order, a tile layer's cells read and set, and an object layer's objects read.

Each of the map's layers is a child of its kind: a `TileLayer2d`, an `ObjectLayer2d`, an `ImageLayer2d`, or a `Node2d` for a group, its own layers under it, each named as the map names it (`findTileLayer`, `findObjectLayer`, `findImageLayer`). A layer's offset is its node's position, its opacity and visibility the node's, and its tint and parallax its node's own, multiplied by its groups'. The map's pixels are the node's local units: a cell is `tileWidth` by `tileHeight` of them, from the map's top left corner.

The map's layers are created when its data is ready, at the first frame drawn or the first member read after, and nodes the application adds under the map follow them. A map loaded again creates its layers again: the cells set are discarded, and the layers' nodes are other nodes. While the data loads, and after its load failed, the map doesn't have layers. Only an orthogonal map's tiles are drawn: an isometric, staggered or hexagonal map's layers are created and read, its image layers drawn, and its tiles not, logged.

```haxe
var map = world.root.add(new TileMap2d(resources.loadTileMapData("maps/level1.tmj")));
var walls = map.findTileLayer("walls");
if (walls.getCell(walls.getColumnAt(x), walls.getRowAt(y)) != 0) blocked = true;
```

```haxe
function new(?dataHandle:ResourceHandle<TileMapData>)
var dataHandle(default, set):ResourceHandle<TileMapData>
var tileWidth(get, never):Int
var tileHeight(get, never):Int
var layers(get, never):haxe.ds.ReadOnlyArray<Node2d>
function findTileLayer(name:String):Null<TileLayer2d>
function findObjectLayer(name:String):Null<ObjectLayer2d>
function findImageLayer(name:String):Null<ImageLayer2d>
```

- `new`: Creates a map.
  - `dataHandle`: Optional. The map's data, from `Resources.loadTileMapData`.
- `dataHandle`: Gets or sets the map's data, from `Resources.loadTileMapData`. The map retains it. Another data creates the map's layers again.
- `tileWidth`: Gets a cell's width, in the map's pixels: 0 until the data is ready.
- `tileHeight`: Gets a cell's height, in the map's pixels: 0 until the data is ready.
- `layers`: Gets the map's layers' nodes at the top, in the map's order: a group's own layers are its node's children. Empty until the data is ready.
- `findTileLayer`: Returns the first tile layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.
- `findObjectLayer`: Returns the first object layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.
- `findImageLayer`: Returns the first image layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.

## UiAnchor

*enum* in [`engines/gyre/src/helix/gyre/UiAnchor.hx`](../src/helix/gyre/UiAnchor.hx), `import helix.gyre.UiAnchor;`

Specifies which point of a UI node is placed at the same point of its parent.

A node anchored `TopRight` with an x of -16 and a y of 16 has its top right corner 16 design pixels in from its parent's top right corner, and remains there when the window is resized.

- `TopLeft`
- `Top`
- `TopRight`
- `Left`
- `Center`
- `Right`
- `BottomLeft`
- `Bottom`
- `BottomRight`

## UiBar

*class* in [`engines/gyre/src/helix/gyre/UiBar.hx`](../src/helix/gyre/UiBar.hx), `import helix.gyre.UiBar;`, extends `UiNode`

Represents a bar filled from its left to a fraction of its width: experience, health, loading.

```haxe
function new()
var value(default, set):Float
var color:Int
var backgroundColor:Int
```

- `new`: Creates an empty bar.
- `value`: Gets or sets how full the bar is, from 0 to 1, clamped. 0 by default.
- `color`: Gets or sets the filled part's color, `0xAARRGGBB`. White by default.
- `backgroundColor`: Gets or sets the empty part's color, `0xAARRGGBB`. A transparent black by default.

## UiButton

*class* in [`engines/gyre/src/helix/gyre/UiButton.hx`](../src/helix/gyre/UiButton.hx), `import helix.gyre.UiButton;`, extends `UiNode`

Represents a button, which is pressed by a click, by a tap, or by the UI's actions while it has the focus.

Nodes added under a button (an icon, more labels) are drawn on it and are pressed with it, so a card is a button. The focus is moved among the visible, enabled, focusable buttons and sliders by the "ui-up", "ui-down", "ui-left" and "ui-right" actions, to the nearest one in that direction. The focused button is pressed by "ui-press".

```haxe
function new(text:String, ?skin:UiSkin, ?fontHandle:ResourceHandle<FontData>)
var text(get, set):String
var textColor:Int
var skin(default, set):UiSkin
var enabled:Bool
var onPress:() -> Void
var action(default, set):String
var focusable:Bool
var focused(get, never):Bool
function focus():Void
```

- `new`: Creates a button.
  - `text`: The text drawn centered on the button. Empty for a button that displays only the nodes under it.
  - `skin`: Optional. The skin, with its four states. A flat grey rectangle is drawn when omitted.
  - `fontHandle`: Optional. The handle of the text's font. The built-in font is used when omitted.
- `text`: Gets or sets the text drawn centered on the button.
- `textColor`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `skin`: Gets or sets the skin, or null for a flat grey rectangle.
- `enabled`: Gets or sets a value indicating whether the button can be pressed. True by default. A button that can't be pressed is drawn in its disabled state and is skipped by the focus.
- `onPress`: Gets or sets the function called when the button is pressed, or null. It is called during the frame's input, before `Scene.update`.
- `action`: Gets or sets the name of an action that is down while the button is held, or null. Null by default. A touch button with an action behaves as a key bound to that action. A finger on the button isn't read as a touch of the play area.
- `focusable`: Gets or sets a value indicating whether the focus reaches the button. True by default. A touch button over play, such as a pause button with an `action`, is set to false, so the UI's actions don't focus and press it during play.
- `focused`: Gets a value indicating whether the button has the focus.
- `focus`: Moves the focus to this button.

## UiImage

*class* in [`engines/gyre/src/helix/gyre/UiImage.hx`](../src/helix/gyre/UiImage.hx), `import helix.gyre.UiImage;`, extends `UiNode`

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

## UiImageBatch

*class* in [`engines/gyre/src/helix/gyre/UiImageBatch.hx`](../src/helix/gyre/UiImageBatch.hx), `import helix.gyre.UiImageBatch;`, extends `UiNode`

Represents many quads of one image drawn together, for more quads than a node each can draw: bullets, sparks, a crowd.

The batch is placed, anchored, shown and parented as any UI node, and its quads are drawn at the node's place in the UI's order, in their own order. A quad is placed in design pixels from the node's top left, and isn't clipped to the node's rectangle. `hovered` reads the node's rectangle, not the quads, and the quads don't receive input.

An application sets `quadCount`, then reads and writes each quad's values by index in the batch's arrays: `positions`, and `sizes`, `rotations`, `regions` and `tints` when the quads differ in them. The batch notices the writes. `swapQuads`, `copyQuad` and `removeQuad` move a quad's values in every array at once.

The quads are written to the GPU at a draw after an array was written, or after `quadCount`, `imageHandle` or the opacity the batch is drawn at changed. Between those, the quads are drawn from a copy on the GPU, and moving the node or its parents doesn't write them again. Quads written at consecutive draws are uploaded at each, and are copied once more at the first draw after the writes stop.

The batch uses its image's resource while the image is assigned, and the use ends when the batch is disposed. While its image loads, the batch isn't drawn. After the image's load failed, every quad is drawn solid magenta, and the image's size is 32 by 32 design pixels, which a quad without a size or a region is drawn at, as a `UiImage` without a size is.

```haxe
var sparks = ui.add(new UiImageBatch(resources.loadImageData("spark.png")));
sparks.quadCount = 100;
var positions = sparks.positions;
for (i in 0...100) {
	positions[i * 2] = i * 8;
	positions[i * 2 + 1] = 40;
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
- `positions`: Gets the quads' positions in design pixels from the node's top left, two values a quad: x, then y. Each quad's anchor is placed at its position. Quad `i`'s x is at index `i * 2`. Written in place. 0, 0 by default.
- `sizes`: Gets the quads' sizes in design pixels, two values a quad: the width, then the height. Written in place. 0 by default.
  A width or height of 0 is the region's width or height. A negative width or height mirrors the quad about its anchor. Before the first read of `sizes`, every quad is the size of its region.
- `rotations`: Gets the quads' turns about their anchors in radians, one value a quad, clockwise on the screen. Written in place. 0 by default.
  Before the first read of `rotations`, every quad is unturned.
- `regions`: Gets the regions of the image the quads draw, in the image's pixels, four values a quad: the left, the top, the width and the height. Written in place. 0 by default.
  Each value is clamped to 0 to 65535. A region of 0 width or 0 height is the whole image. Before the first read of `regions`, every quad draws the whole image.
- `tints`: Gets the tints, the colors the quads' images are multiplied by, `0xAARRGGBB`, one value a quad. Written in place. White by default.
  Before the first read of `tints`, every quad is white.
- `anchorX`: Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's width from its left. 0.5 by default, the middle. The quad turns about the anchor.
- `anchorY`: Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's height from its top. 0.5 by default, the middle. The quad turns about the anchor.
- `blend`: Gets or sets how every quad is combined with what's drawn behind it. `Alpha` by default.
  The batch's quads are drawn in draws of their own, after the UI nodes before the batch, in any blend.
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

## UiLabel

*class* in [`engines/gyre/src/helix/gyre/UiLabel.hx`](../src/helix/gyre/UiLabel.hx), `import helix.gyre.UiLabel;`, extends `UiNode`

Represents one or more lines of text. Its size follows its text, unless `wrapWidth` is set.

The text is laid out again only when its text, its font or its wrap width changes. Lines are broken at line breaks and, with a wrap width, wrapped between words, and a word wider than the wrap width is broken between its characters. A character the font lacks is drawn as its `?`. The label uses its font's resource while the font is assigned. While its font loads, the label isn't drawn. After the font's load failed, the label is drawn in the built-in font in magenta, so the failure stands out.

```haxe
function new(text:String, ?fontHandle:ResourceHandle<FontData>)
var text(get, set):String
var fontHandle(get, set):ResourceHandle<FontData>
var color:Int
var wrapWidth(get, set):Float
var alignment(default, set):Float
```

- `new`: Creates a label.
  - `text`: The text.
  - `fontHandle`: Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. A built-in font at 20 design pixels is used when omitted.
- `text`: Gets or sets the text. A new line is started at each line break.
- `fontHandle`: Gets or sets the font.
- `color`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `wrapWidth`: Gets or sets the width that text is wrapped at, in design pixels. 0 by default. At 0, text isn't wrapped.
- `alignment`: Gets or sets where each line is placed across the label's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the right. 0 by default.

## UiNode

*class* in [`engines/gyre/src/helix/gyre/UiNode.hx`](../src/helix/gyre/UiNode.hx), `import helix.gyre.UiNode;`, extends `Node`

Represents a rectangle in a scene's UI, placed relative to a point of its parent, and the UI nodes under it.

The root's rectangle is the visible part of the design size, so a node anchored to a corner remains at that corner of the window. Sizes and offsets are in design pixels, and are scaled to the window with the design size. Children are drawn after their parent, in the order they were added. A node that isn't visible doesn't receive input.

```haxe
function new()
var anchor:UiAnchor
var stretch:UiStretch
var x:Float
var y:Float
var width:Float
var height:Float
var opacity(default, set):Float
var parent(default, null):UiNode
var children(default, null):Array<UiNode>
var hovered(get, never):Bool
function setRectangle(x:Float, y:Float, width:Float, height:Float):Void
function computeRectangle(?out:Aabb2d):Aabb2d
function add(child:T):T
function remove(child:UiNode):Void
```

- `new`: Creates an empty node: anchored `TopLeft`, at an offset of 0, 0, with a size of 0 by 0.
- `anchor`: Gets or sets which point of the node is placed at the same point of its parent. `TopLeft` by default.
- `stretch`: Gets or sets which of the node's sizes follow its parent's, so a shade, a bar or a touch area spans the window. `None` by default. A stretched size is set each frame, and its offset is the margin on each side.
- `x`: Gets or sets the node's offset from its anchor, in design pixels, positive to the right.
- `y`: Gets or sets the node's offset from its anchor, in design pixels, positive downward.
- `width`: Gets or sets the node's width, in design pixels. It is set each frame while `stretch` spans the width.
- `height`: Gets or sets the node's height, in design pixels. It is set each frame while `stretch` spans the height.
- `opacity`: Gets or sets how opaque the node and the nodes under it are, from 0 to 1, clamped. 1 by default.
- `parent`: Gets the node's parent, or null when the node isn't in a tree.
- `children`: Gets the nodes under this one, in the order they are drawn. The array is the node's own. It is changed only through `add` and `remove`.
- `hovered`: Gets a value indicating whether a pointer or a finger is over the node this frame.
- `setRectangle`: Sets the node's offset from its anchor and its size at once.
  - `x`: The offset to the right, in design pixels.
  - `y`: The offset downward, in design pixels.
  - `width`: The width, in design pixels.
  - `height`: The height, in design pixels.
- `computeRectangle`: Computes the node's rectangle on the screen, after its anchor and the anchors of its parents are applied.
  - `out`: Optional. The rectangle written to. Created when omitted.
  - returns: The rectangle, in design pixels from the design size's top left.
- `add`: Adds a node under this one. A node that already has a parent is removed from that parent first.
  - `child`: The node to add.
  - returns: The child.
- `remove`: Removes a node from under this one. A node that isn't a child is ignored.
  - `child`: The node to remove. It isn't disposed.

## UiPanel

*class* in [`engines/gyre/src/helix/gyre/UiPanel.hx`](../src/helix/gyre/UiPanel.hx), `import helix.gyre.UiPanel;`, extends `UiNode`

Represents a rectangle drawn with a nine-slice skin, or filled with a color: a menu's background, a card.

```haxe
function new(?skin:UiSkin)
var skin(default, set):UiSkin
var color:Int
```

- `new`: Creates a panel.
  - `skin`: Optional. The skin. The panel is filled with `color` when omitted.
- `skin`: Gets or sets the skin, or null to fill the panel with `color`. A skin with states is drawn in its first.
- `color`: Gets or sets the color that the skin is multiplied by, or that the panel is filled with, `0xAARRGGBB`. White by default.

## UiSkin

*class* in [`engines/gyre/src/helix/gyre/UiSkin.hx`](../src/helix/gyre/UiSkin.hx), `import helix.gyre.UiSkin;`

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

## UiSlider

*class* in [`engines/gyre/src/helix/gyre/UiSlider.hx`](../src/helix/gyre/UiSlider.hx), `import helix.gyre.UiSlider;`, extends `UiNode`

Represents a value chosen by dragging a handle along a track, or by "ui-left" and "ui-right" while the slider has the focus.

The track spans the slider's rectangle, and the handle is half as wide as the slider is tall. A press on the track moves the handle there, and dragging moves it with the pointer.

```haxe
function new(min:Float, max:Float, ?step:Float)
var value(default, set):Float
var min(default, null):Float
var max(default, null):Float
var enabled:Bool
var trackSkin(default, set):UiSkin
var handleSkin(default, set):UiSkin
var onChange:Float -> Void
```

- `new`: Creates a slider at its minimum value.
  - `min`: The minimum value.
  - `max`: The maximum value.
  - `step`: Optional. The amount the value is moved by "ui-left" and "ui-right". A tenth of the range by default.
- `value`: Gets or sets the value, from `min` to `max`, clamped.
- `min`: Gets the minimum value.
- `max`: Gets the maximum value.
- `enabled`: Gets or sets a value indicating whether the slider can be moved. True by default. A slider that can't be moved is drawn greyed and is skipped by the focus.
- `trackSkin`: Gets or sets the track's skin, or null for a flat track.
- `handleSkin`: Gets or sets the handle's skin, or null for a flat handle.
- `onChange`: Gets or sets the function called with the value when the value is changed by the player, or null. It isn't called when `value` is assigned.

## UiStick

*class* in [`engines/gyre/src/helix/gyre/UiStick.hx`](../src/helix/gyre/UiStick.hx), `import helix.gyre.UiStick;`, extends `UiNode`

Represents an on-screen stick for touch. The stick is displayed where a finger lands on the node's rectangle, away from any button. Four actions are set by how far the finger is moved from there, as a gamepad's stick sets them.

When the finger is lifted, the stick is hidden and the actions are released. The actions are the ones bound to the keys and the gamepad's stick (`actions.computeVector("left", "right", "up", "down")`), so the application reads touch, keys and a gamepad the same way. A finger the stick claims isn't `Application.pointer`, so another finger taps the world meanwhile.

```haxe
function new(left:String, right:String, up:String, down:String)
var radius:Float
```

- `new`: Creates a stick that sets four actions.
  - `left`: The action set by moving left.
  - `right`: The action set by moving right.
  - `up`: The action set by moving up.
  - `down`: The action set by moving down.
- `radius`: Gets or sets the distance the finger is moved to push the stick fully, in design pixels. 60 by default.

## UiStretch

*enum* in [`engines/gyre/src/helix/gyre/UiStretch.hx`](../src/helix/gyre/UiStretch.hx), `import helix.gyre.UiStretch;`

Specifies which of a UI node's sizes follow its parent's (`UiNode.stretch`).

- `None`: The node's width and height are its own.
- `Width`: The width spans the parent's, less `x` on each side.
- `Height`: The height spans the parent's, less `y` on each side.
- `Both`: Both, as `Width` and `Height` do.
