# ApplicationOptions

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ApplicationOptions.hx`](../src/helix/gyre/ApplicationOptions.hx), `import helix.gyre.ApplicationOptions;`
Types of other libraries it names: [`import helix.services.window.WindowFit;`](../../../libs/services/api/WindowFit.md).


Represents the settings an `Application` is constructed with.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{title:String, designWidth:Int, designHeight:Int, ?fit:WindowFit, ?fixedStep:Float, ?maxStepsPerFrame:Int, ?resizable:Bool, ?vsync:Bool, ?msaaSampleCount:Int}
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
final msaaSampleCount:Int = 1
```

- `title`: The window's title.
- `designWidth`: The design width, in design pixels. UI nodes are laid out in this width, and the 3D view is framed for it.
- `designHeight`: The design height, in design pixels.
- `fit`: How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or height is displayed rather than bordered.
- `fixedStep`: The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times a frame as the frame's time requires.
- `maxStepsPerFrame`: The most fixed steps a frame executes, 1 or more. Optional, 8 by default, as Godot's. A frame slower than that many steps discards the rest of its time, so the game runs slower rather than each frame executing more steps and running slower still.
- `resizable`: Whether the window may be resized. Optional, true by default.
- `vsync`: Whether presenting a frame waits for the display's refresh as the window opens. Optional, true by default. False presents each frame as soon as it is drawn, and the frame may tear. `application.window.vsync` changes it while the application runs. In a page the browser paces the frames, and it is ignored.
- `msaaSampleCount`: The number of samples a pixel of the screen is drawn with, for antialiasing. Optional, 1 by default: without antialiasing. The platform may grant fewer (`Application.msaaSampleCount`). In a page, a number over 1 turns the browser's antialiasing on, and the browser chooses the number, nearly always 4.
