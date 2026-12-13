# VirtualButtonOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualButtonOptions.hx`](../src/helix/services/input/VirtualButtonOptions.hx), `import helix.services.input.VirtualButtonOptions;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../math/api/Vector2.md), [`import helix.platform.GamepadButton;`](../../platform/api/GamepadButton.md).


Represents how one button of a `VirtualGamepad` starts. Positions and sizes are framebuffer pixels.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{button:GamepadButton, ?position:Vector2, ?enabled:Bool, ?radius:Float}
```

```haxe
final button:GamepadButton
final position:Null<Vector2>
final enabled:Null<Bool>
final radius:Null<Float>
```

- `button`: Gets the gamepad button it's read as.
- `position`: Gets its center. Defaults to its place in the diamond of the face buttons (`VirtualButton.position`).
- `enabled`: Gets a value indicating whether it's enabled. Defaults to true.
- `radius`: Gets its radius. Defaults to 40 times the window's pixel ratio.
