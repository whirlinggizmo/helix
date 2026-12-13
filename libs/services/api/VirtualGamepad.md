# VirtualGamepad

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualGamepad.hx`](../src/helix/services/input/VirtualGamepad.hx), `import helix.services.input.VirtualGamepad;`, implements `IGamepads`, `IPollable`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../geometry/api/Aabb2d.md), [`import helix.platform.GamepadAxis;`](../../platform/api/GamepadAxis.md), [`import helix.platform.GamepadButton;`](../../platform/api/GamepadButton.md), [`import helix.platform.IGamepads;`](../../platform/api/IGamepads.md), [`import helix.platform.IWindow;`](../../platform/api/IWindow.md).


Provides an on-screen gamepad worked by the fingers, read as a gamepad in a slot.

The application constructs one over its `Touch`, `IWindow` and `IGamepads`, and passes the virtual gamepad to `Gamepads` in place of the `IGamepads`. The application calls `poll` once a frame, after `Touch.poll` and before `Gamepads.poll`. The virtual gamepad's sticks read through `Gamepads.getAxis` and its buttons through `Gamepads.isButtonDown`, `isButtonPressed` and `isButtonReleased`, and both through `Actions`, as any gamepad's do.

The first touch in the window plugs the virtual gamepad in, as does a press of the left mouse button with touch emulation (`Touch.emulated`). A virtual gamepad with a tilt stick is plugged in while the tilt stick reads the tilt. A physical gamepad plugged into the virtual gamepad's slot replaces the virtual gamepad. Physical gamepads occupy the slots from 0, whatever slot the virtual gamepad is in. The next touch after the physical gamepad is unplugged plugs the virtual gamepad in again. `GamepadConnected` and `GamepadDisconnected` originate from physical gamepads alone.

Positions and sizes are framebuffer pixels, as `Touch` reports them. `Touch` lists every finger, a finger holding a stick or a button included. Drawing is the engine's: each button and each `Fixed` stick while `visible` is true, each other stick while `held`, and each stick's hint while `hintVisible` is true. A tilt stick (`VirtualStick.tilt`) isn't drawn, and doesn't have a hint.

```haxe
var virtualGamepad = new VirtualGamepad(touch, window, gamepadsAdapter, 0);
var gamepads = new Gamepads(events, virtualGamepad);
// each frame:
events.poll();
touch.poll();
virtualGamepad.poll();
gamepads.poll();
var moveX = gamepads.getAxis(0, LeftX);
```

```haxe
function new(touch:Touch, window:IWindow, gamepads:IGamepads, slot:Int, ?options:VirtualGamepadOptions)
function configure(?options:VirtualGamepadOptions):Void
function capturesFinger(id:Int):Bool
var enabled(default, set):Bool
var pluggedIn(get, never):Bool
var physicalConnected(get, never):Bool
var visible(get, never):Bool
var hintVisible(get, never):Bool
var left(default, null):VirtualStick
var right(default, null):VirtualStick
var tilt:Null<Tilt>
var buttons(default, null):Array<VirtualButton>
var blockedBounds:Array<Aabb2d>
function poll():Void
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Creates the virtual gamepad, enabled and not plugged in.
  - `touch`: The fingers, polled before this each frame.
  - `window`: The window, whose pixel ratio sets a stick's default radius.
  - `gamepads`: The gamepads it stands in front of. They stay the application's to dispose.
  - `slot`: The slot it's plugged into, 0 to 3.
  - `options`: Optional. Its sticks and buttons. Two floating sticks, on the window's left and right halves, and without buttons, when omitted.
- `configure`: Applies options, as the constructor does. Each stick and the buttons retain the fingers they captured.
  - `options`: Optional. Its sticks and buttons. Two floating sticks, on the window's left and right halves, and without buttons, when omitted.
- `capturesFinger`: Returns whether a stick or the buttons captured a finger, including a finger that lifted this frame. An engine that converts fingers to a mouse omits these.
  - `id`: The finger, as `Touch` identifies it.
  - returns: True for a captured finger.
- `enabled`: Gets or sets whether it's enabled. Disabled, the virtual gamepad is unplugged, its sticks are released and its buttons are up. Defaults to true.
- `pluggedIn`: Gets a value indicating whether it's plugged in: enabled, touched or with a tilt stick reading the tilt, and its slot free of physical gamepads. While a physical gamepad is in its slot, the virtual gamepad's sticks ignore touches.
- `physicalConnected`: Gets a value indicating whether a physical gamepad is in the virtual gamepad's slot.
- `visible`: Gets a value indicating whether an engine draws the buttons and the `Fixed` sticks: enabled, its slot free of physical gamepads, and on a device with touch (`Touch.available`) or with touch emulation (`Touch.emulated`).
- `hintVisible`: Gets a value indicating whether an engine draws a hint at the base of each stick read by fingers that isn't `held`: enabled, untouched, its slot free of physical gamepads, and on a device with touch (`Touch.available`) or with touch emulation (`Touch.emulated`). The first touch ends every stick's hint.
- `left`: Gets the left stick, read as `LeftX` and `LeftY`.
- `right`: Gets the right stick, read as `RightX` and `RightY`.
- `tilt`: Gets or sets the tilt a tilt stick reads (`VirtualStick.tilt`), polled by the application before the virtual gamepad. While the tilt is null, a tilt stick reads 0.
- `buttons`: Gets the buttons, as the options set them.
- `blockedBounds`: Gets or sets bounds where a landing finger stays free, even within a stick's touch zone, such as a GUI button's bounds. The blocked bounds follow changes to these bounds' fields. A finger holding a stick retains the stick when the finger moves into a blocked bound.
- `poll`: Reads the fingers `Touch` read this frame, and moves each stick and button. Call it once a frame, after `Touch.poll`.
- `isConnected`: Returns whether a gamepad is in a slot. The virtual gamepad's slot is true while the virtual gamepad is plugged in or a physical gamepad is there. See `physicalConnected` for distinguishing them.
  - `slot`: The slot, 0 to 3.
  - returns: True when one is there.
- `getName`: Returns the name of the gamepad in a slot. The virtual gamepad's name is "Virtual gamepad".
  - `slot`: The slot, 0 to 3.
  - returns: The name, or "" for an empty slot.
- `isButtonDown`: Returns whether a gamepad's button is down. While the virtual gamepad is plugged in, its slot's buttons are the virtual buttons.
  - `slot`: The slot, 0 to 3.
  - `button`: The button.
  - returns: True while it's down.
- `getAxis`: Returns a gamepad's axis. While the virtual gamepad is plugged in, its slot's sticks are the virtual sticks, and its triggers are 0.
  - `slot`: The slot, 0 to 3.
  - `axis`: The axis.
  - returns: -1 to 1 for a stick, right and down positive. 0 to 1 for a trigger.
- `setVibration`: Shakes a physical gamepad. The virtual gamepad stays still.
  - `slot`: The slot, 0 to 3.
  - `low`: The low-frequency motor, 0 to 1.
  - `high`: The high-frequency motor, 0 to 1.
  - `seconds`: How long.
  - returns: False for the virtual gamepad or an empty slot.
- `addMappings`: Adds mappings for the physical gamepads, in SDL's controller database format.
  - `mappings`: The mappings.
  - returns: How many were added.
- `dispose`: Releases its sticks and buttons. The gamepads it stands in front of stay the application's.
