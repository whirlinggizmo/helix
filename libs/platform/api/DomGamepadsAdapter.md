# DomGamepadsAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapter.hx`](../src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapter.hx), `import helix.platform.adapters.gamepads.dom.DomGamepadsAdapter;`, implements `IGamepads`

Provides `IGamepads` in a browser page, read at each `IEvents.poll` in the W3C standard layout.

A page detects a gamepad only after a button press on it. The Gamepad API doesn't have button events, so a change between two polls is one.

```haxe
function new(options:DomGamepadsAdapterOptions)
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Starts reading the gamepads at each poll.
  - `options`: The events adapter whose poll reads them.
