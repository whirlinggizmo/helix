# VirtualStick

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualStick.hx`](../src/helix/services/input/VirtualStick.hx), `import helix.services.input.VirtualStick;`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../geometry/api/Aabb2d.md), [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Represents one stick of a `VirtualGamepad`: its settings, and the finger it captured.

A stick captures a finger landing in its touch zone, even while it has captured another, and releases the earlier finger. A finger the other stick captured stays with the other stick. Where the two zones overlap, the stick that is not currently capturing a finger captures the landing finger, or the left stick when both are free. When the finger a stick captured lifts, the stick captures a finger still down in its zone, without moving the knob. Fingers the buttons (`VirtualButton`) captured stay with the buttons.

The stick releases its finger when the window changes size, when the stick is disabled, and when a physical gamepad replaces the virtual gamepad. The next finger landing in its zone is captured again. Positions and sizes are framebuffer pixels.

A stick with `tilt` reads the tilt in place of a finger, and doesn't capture a finger.

```haxe
var enabled(default, set):Bool
var touchZone:Null<Aabb2d>
var tilt(default, set):Bool
var basePlacement:VirtualStickBase
var fixedBasePosition:Null<Vector2>
var radius:Float
var deadZone(default, set):Float
var held(get, never):Bool
var finger(default, null):Int
var x(default, null):Float
var y(default, null):Float
var baseX(default, null):Float
var baseY(default, null):Float
var knobX(default, null):Float
var knobY(default, null):Float
```

- `enabled`: Gets or sets whether it's enabled. Disabled, the stick reads 0, ignores fingers and releases the finger it captured.
- `touchZone`: Gets or sets where the stick captures a landing finger. The zone follows changes to these bounds' fields. Null for its default: the window's left or right half with both sticks enabled and read by fingers, and the whole window with one, following the window's size.
- `tilt`: Gets or sets whether the stick reads the virtual gamepad's tilt (`VirtualGamepad.tilt`) in place of a finger: `Tilt.getAxis(X)` as x and `Tilt.getAxis(Y)` as y, past the stick's dead zone. A tilt stick ignores fingers. Defaults to false.
- `basePlacement`: Gets or sets where the base is placed.
- `fixedBasePosition`: Gets or sets where the base stays with `Fixed` placement. The base follows changes to this vector's fields. Null for the touch zone's center.
- `radius`: Gets or sets how far the knob travels for a full push, in framebuffer pixels.
- `deadZone`: Gets or sets how far the knob moves before the stick reads, as a share of the radius, 0 to 1. A push past the dead zone reads from 0. Clamped to that range. `Gamepads.deadZone` applies after it.
- `held`: Gets a value indicating whether it has captured a finger.
- `finger`: Gets the id of the finger holding it, as `Touch` identifies the finger. -1 while not `held`.
- `x`: Gets where it's pushed across, -1 (left) to 1 (right), within a circle of radius 1. 0 while a stick read by fingers isn't `held`.
- `y`: Gets where it's pushed up and down, -1 (up) to 1 (down), within a circle of radius 1. 0 while a stick read by fingers isn't `held`.
- `baseX`: Gets the base's distance from the window's left edge. While not `held`, and for a tilt stick, the base is at the stick's home: the fixed base, or centered one and a half radii in from the touch zone's bottom outer corner.
- `baseY`: Gets the base's distance from the window's top edge.
- `knobX`: Gets the knob's distance from the window's left edge. The knob is at the finger's position, constrained within the radius, and for a tilt stick at the base moved by `x` and `y` times the radius. While a stick read by fingers isn't `held`, the knob is at the base.
- `knobY`: Gets the knob's distance from the window's top edge.
