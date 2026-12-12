# Sdl3GamepadsAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapter.hx`](../src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapter.hx), `import helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapter;`, implements `IGamepads`

Provides `IGamepads` on SDL3, natively, through SDL's controller database, in the W3C standard layout.

SDL's gamepad subsystem starts with it and stops at `dispose`. Gamepads are read whether the window has the keyboard or not.

```haxe
function new(options:Sdl3GamepadsAdapterOptions)
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Starts SDL's gamepads.
  - `options`: The events adapter its events are delivered by.
