# Application

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Application.hx`](../src/helix/gyre/Application.hx), `import helix.gyre.Application;`
Types of other libraries it names: [`import helix.math.Random;`](../../../libs/math/api/Random.md), [`import helix.services.assets.Assets;`](../../../libs/services/api/Assets.md), [`import helix.services.audio.AudioGroup;`](../../../libs/services/api/AudioGroup.md), [`import helix.services.config.Config;`](../../../libs/services/api/Config.md), [`import helix.services.fonts.FontData;`](../../../libs/services/api/FontData.md), [`import helix.services.input.Actions;`](../../../libs/services/api/Actions.md), [`import helix.services.saves.Saves;`](../../../libs/services/api/Saves.md), [`import helix.services.window.Window;`](../../../libs/services/api/Window.md).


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
var defaultFontHandle(get, set):ResourceHandle<FontData>
var masterAudio(get, never):AudioGroup
var touched(get, never):Bool
var pointer(get, never):Pointer
var actions(get, never):Actions
var window(get, never):Window
var saves(get, never):Saves
var config(get, never):Config
var random(get, never):Random
var fps(get, never):Float
var graphicsSettings(get, never):GraphicsSettings
var performance(get, never):Performance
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
- `defaultFontHandle`: Gets or sets the font of text that isn't assigned one, in labels, buttons and `Text2d`s, or `ResourceHandle.none` for the built-in font, the default. It is set before `run`, for every scene (`app.defaultFontHandle = app.resources.loadFontData("ui.ttf", 20)`), or at any time after. The application retains it. While it loads, that text isn't drawn.
- `masterAudio`: Gets the group that every sound is played in, directly or through another group. Its volume and `muted` apply to every `AudioPlayer`.
- `touched`: Gets a value indicating whether the screen has been touched in this session. Touch controls are displayed once it is true.
- `pointer`: Gets the pointer: the mouse, or the first finger down. It is read in `Scene.update`.
- `actions`: Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and is read by its name (`actions.isPressed("pause")`). The first finger down is the mouse's left button too, so a tap is a click, unless it landed on a button, a slider or a stick. The UI's actions are bound already. "ui-up", "ui-down", "ui-left" and "ui-right" are bound to the arrow keys and a gamepad's directional pad. "ui-press" is bound to Enter, Space and a gamepad's bottom button.
- `window`: Gets the window as the application draws in it: the design size, its fit to the window, and fullscreen (`window.requestFullscreen`). It is the services' `Window`, over the platform's.
- `saves`: Gets the saves, which are retained between sessions: in the browser's storage in a page, and in the user's data directory natively. In an application that reads them, they are loaded before the first scene's `preload` is called, so they are read at once, and written when the application ends. `saves.flush` writes them sooner.
- `config`: Gets the options the application was started with: the command line natively, and the page's query in a page. `--enemies=200` and `?enemies=200` are read alike.
- `random`: Gets the application's random number generator. It is seeded from the option `seed` when that is provided, and from the clock otherwise. The same seed produces the same numbers on every target.
- `fps`: Gets the frames drawn a second, averaged over the last half second.
- `graphicsSettings`: Gets the graphics settings: the resolution, the antialiasing and the shadows' quality that the scenes are drawn with.
- `performance`: Gets what the last frame cost: each part's milliseconds and the counts of what it did, the draws, the bodies, the bones (`Performance`). Its figures are replaced each frame, from the frame after its first read.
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
