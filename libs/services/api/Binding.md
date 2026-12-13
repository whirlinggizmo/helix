# Binding

[Back to the library](README.md)

*enum* in [`libs/services/src/helix/services/input/Binding.hx`](../src/helix/services/input/Binding.hx), `import helix.services.input.Binding;`
Types of other libraries it names: [`import helix.platform.GamepadAxis;`](../../platform/api/GamepadAxis.md), [`import helix.platform.GamepadButton;`](../../platform/api/GamepadButton.md), [`import helix.platform.Key;`](../../platform/api/Key.md), [`import helix.platform.MouseButton;`](../../platform/api/MouseButton.md).


Specifies what an action is bound to (`Actions.bind`).

- `Keyboard(key:Key)`: A key.
- `Mouse(button:MouseButton)`: A mouse button.
- `Gamepad(slot:Int, button:GamepadButton)`: A gamepad's button, by the gamepad's slot, 0 to 3.
- `Axis(slot:Int, axis:GamepadAxis, direction:AxisDirection)`: One side of a gamepad's stick axis or trigger, by the gamepad's slot, 0 to 3.
  The binding is down while the axis is past the dead zone on that side, and its value is how far past.
- `Tilt(axis:TiltAxis, direction:AxisDirection)`: One side of the device's tilt (`Tilt.getAxis`): down while it's tilted that way, its value how far.
