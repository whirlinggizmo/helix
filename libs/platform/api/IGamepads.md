# IGamepads

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IGamepads.hx`](../src/helix/platform/IGamepads.hx), `import helix.platform.IGamepads;`

Defines the gamepads, in slots 0 to 3: `GamepadConnected`, `GamepadDisconnected`, `GamepadButtonDown` and `GamepadButtonUp` in `IEvents.events` while it exists, and each gamepad's state as of the last `IEvents.poll`.

Its adapter is constructed over the events adapter, whose `poll` delivers its events and reads the gamepads. Natively, a button pressed and released between two polls arrives as both events. A page reads its gamepads only at each poll, so it detects a press only if the button is down then.

```haxe
var stick = gamepads.getAxis(0, LeftX);
```

```haxe
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `isConnected`: Returns whether a gamepad is in a slot.
  - `slot`: The slot, 0 to 3.
  - returns: True when one is connected there.
- `getName`: Returns the name of the gamepad in a slot.
  - `slot`: The slot, 0 to 3.
  - returns: The name, or "" when the slot is empty.
- `isButtonDown`: Returns whether a gamepad's button is down.
  - `slot`: The slot, 0 to 3.
  - `button`: The button.
  - returns: True when it is down; false for an empty slot.
- `getAxis`: Returns a gamepad's axis.
  - `slot`: The slot, 0 to 3.
  - `axis`: The axis.
  - returns: The axis's value. A stick runs from -1 to 1, with down and right positive. A trigger runs from 0 to 1. An empty slot returns 0.
- `setVibration`: Shakes a gamepad: its low-frequency (heavy) and high-frequency (light) motors for a while, replacing any shaking in progress.
  - `slot`: The slot, 0 to 3.
  - `low`: The heavy motor's strength, 0 to 1.
  - `high`: The light motor's strength, 0 to 1.
  - `seconds`: How long; 0 stops it.
  - returns: Whether the gamepad shakes: false for an empty slot or a gamepad without motors, and in a browser without vibration (Firefox).
- `addMappings`: Adds mappings that specify how gamepads the system doesn't recognize lay out their buttons and axes, in SDL's controller database format (one per line, as `gamecontrollerdb.txt` has them).
  - `mappings`: The mappings.
  - returns: How many were added or updated; 0 in a page, whose browser maps gamepads itself.
- `dispose`: Stops reading the gamepads and releases them.
