# Gamepads

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Gamepads.hx`](../src/helix/services/input/Gamepads.hx), `import helix.services.input.Gamepads;`, implements `IActionDevice`, `IPollable`
Types of other libraries it names: [`import helix.platform.GamepadAxis;`](../../platform/api/GamepadAxis.md), [`import helix.platform.GamepadButton;`](../../platform/api/GamepadButton.md), [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.IGamepads;`](../../platform/api/IGamepads.md).


Provides the gamepads as state, in slots 0 to 3: which buttons are down, or were pressed or released this frame, and where each stick and trigger is, past a dead zone.

The application constructs one over its `IEvents` and its `IGamepads`, and calls `poll` once a frame, as `Keyboard` is. A gamepad's axes are read once a poll, so they remain unchanged for the frame. A button's state is read each poll too: a button a `VirtualGamepad` presses is pressed and released as a physical one is. A gamepad that disconnects releases its buttons.

```haxe
var gamepads = new Gamepads(events, gamepadsAdapter);
// each frame:
gamepads.poll();
if (gamepads.isButtonPressed(0, South)) jump();
var x = gamepads.getAxis(0, LeftX);
```

```haxe
function new(events:IEvents, gamepads:IGamepads)
function poll():Void
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function isButtonPressed(slot:Int, button:GamepadButton):Bool
function isButtonReleased(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
var deadZone(default, set):Float
```

- `new`: Creates the gamepads over the platform's events and gamepads, with every button up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `gamepads`: The platform's gamepads, whose buttons those events report and whose sticks and triggers are read.
- `poll`: Reads the events the last `IEvents.poll` delivered, and every gamepad's axes and buttons. Call it once a frame.
- `isConnected`: Returns whether a gamepad is in a slot.
  - `slot`: The slot, 0 to 3.
  - returns: True when one is connected there.
- `getName`: Returns a gamepad's name, as its maker names it.
  - `slot`: The slot, 0 to 3.
  - returns: The name, or "" for an empty slot.
- `isButtonDown`: Returns whether a button is down.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True from the frame it was pressed until the frame it was released. False for an empty slot.
- `isButtonPressed`: Returns whether a button was pressed this frame.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True for that frame alone.
- `isButtonReleased`: Returns whether a button was released this frame.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True for that frame alone.
- `getAxis`: Returns where a stick's axis or a trigger is, past the dead zone.
  - `slot`: The gamepad's slot, 0 to 3.
  - `axis`: The stick's axis or the trigger.
  - returns: A stick's axis -1 to 1, right and down positive; a trigger 0 to 1. 0 inside `deadZone`, and beyond it scaled so it still reaches 1. 0 for an empty slot or one past 3.

  A stick's dead zone is a circle, so a diagonal push isn't cut off where one axis alone would be.
- `deadZone`: Gets or sets how far a stick or trigger moves before it counts, 0 to 1. Clamped to that range. Defaults to 0.2.
  The default is large enough that a worn stick resting off center stays inside it. A dead zone past 0.95 acts as 0.95, so the stick retains some travel.
