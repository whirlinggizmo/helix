# ApplicationOptions

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ApplicationOptions.hx`](../src/helix/gyre/ApplicationOptions.hx), `import helix.gyre.ApplicationOptions;`
Types of other libraries it names: [`import helix.services.window.WindowFit;`](../../../libs/services/api/WindowFit.md).


Represents the settings an `Application` is constructed with.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{title:String, designWidth:Int, designHeight:Int, ?fit:WindowFit, ?fixedStep:Float, ?maxStepsPerFrame:Int, ?resizable:Bool, ?vsync:Bool, ?maxPixelRatio:Float}
```

```haxe
final title:String
final designWidth:Int
final designHeight:Int
final fit:WindowFit = Expand
final fixedStep:Float = 1 / 60
final maxStepsPerFrame:Int = 8
final resizable:Bool = true
final vsync:Bool = true
final maxPixelRatio:Float = 1
```

- `title`: The window's title.
- `designWidth`: The design width, in design pixels. UI nodes are laid out in this width, and the 3D view is framed for it.
- `designHeight`: The design height, in design pixels.
- `fit`: How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or height is displayed rather than bordered.
- `fixedStep`: The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times a frame as the frame's time requires.
- `maxStepsPerFrame`: The most fixed steps a frame executes, 1 or more. Optional, 8 by default, as Godot's. A frame slower than that many steps discards the rest of its time, so the game runs slower rather than each frame executing more steps and running slower still.
- `resizable`: Whether the window may be resized. Optional, true by default.
- `vsync`: Whether presenting a frame waits for the display's refresh as the window opens. Optional, true by default. False presents each frame as soon as it is drawn, and the frame may tear. `application.window.vsync` changes it while the application runs. In a page the browser paces the frames, and it is ignored.
- `maxPixelRatio`: The most pixels a page draws for a CSS pixel, along each axis. Optional, 1 by default. A page draws at the screen's pixel ratio (`application.window.pixelRatio`), up to this limit, and the browser scales the picture to the screen. With 2, a phone whose ratio is 3 draws text and UI sharply, and 4 times the pixels it draws with 1. `GraphicsSettings.resolutionScale` scales the 3D scene alone. Natively it is ignored, as the system sets a window's pixels.
