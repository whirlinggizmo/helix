# Sdl3WindowAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapterOptions.hx`](../src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapterOptions.hx), `import helix.platform.adapters.window.sdl3.Sdl3WindowAdapterOptions;`

Represents how `Sdl3WindowAdapter` opens its window.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{graphics:Sdl3WindowGraphics, ?msaaSampleCount:Int, ?vsync:Bool, ?transparent:Bool}
```

```haxe
final graphics:Sdl3WindowGraphics
final msaaSampleCount:Int = 1
final vsync:Bool = true
final transparent:Bool = false
```

- `graphics`: Gets the graphics adapter that draws in the window.
- `msaaSampleCount`: Gets the number of multisampling samples a pixel requests; 1 disables multisampling, the default. The GPU may use fewer.
- `vsync`: Gets whether presenting a frame waits for the display's refresh as the window opens: true, the default. False presents each frame as soon as it is drawn, and the frame may tear. GL's swap interval and SDL_GPU's present mode are set for it at their creation. `IWindow.vsync` changes it while the application runs.
- `transparent`: Gets whether the window is see-through where the drawn alpha is below 1, the desktop under it visible where the window system allows it; false by default, the window opaque.
