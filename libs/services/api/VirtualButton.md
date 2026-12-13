# VirtualButton

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualButton.hx`](../src/helix/services/input/VirtualButton.hx), `import helix.services.input.VirtualButton;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../math/api/Vector2.md), [`import helix.platform.GamepadButton;`](../../platform/api/GamepadButton.md).


Represents one on-screen button of a `VirtualGamepad`, read as a gamepad button.

The buttons capture a finger landing on one of them, even within a stick's touch zone, until the finger lifts. A button is down while a finger the buttons captured is within its circle, including a finger that slid there from another button. Positions and sizes are framebuffer pixels.

```haxe
var enabled:Bool
var button:GamepadButton
var position:Null<Vector2>
var radius:Float
var down(default, null):Bool
var centerX(default, null):Float
var centerY(default, null):Float
var placed(default, null):Bool
```

- `enabled`: Gets or sets whether it's enabled. Disabled, the button is up and ignores fingers.
- `button`: Gets or sets the gamepad button it's read as.
- `position`: Gets or sets its center. The center follows changes to this vector's fields. Null for its place in a diamond of the four face buttons (`South`, `East`, `West` and `North`) at the window's bottom-right corner, following the window's size: the diamond's center three and a half radii in from the corner, each face button 1.6 radii from that center. Another button without a position is up and ignores fingers.
- `radius`: Gets or sets its radius, the reach of a finger landing on it, in framebuffer pixels.
- `down`: Gets a value indicating whether a finger the buttons captured is within its circle.
- `centerX`: Gets its center's distance from the window's left edge, this frame: its position, or its place in the diamond.
- `centerY`: Gets its center's distance from the window's top edge, this frame.
- `placed`: Gets a value indicating whether it has a center this frame: a position, or a place in the diamond.
