# GamepadAxis

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/GamepadAxis.hx`](../src/helix/platform/GamepadAxis.hx), `import helix.platform.GamepadAxis;`

Specifies a gamepad's axis.

Sticks run from -1 to 1, down and right positive; triggers from 0 to 1.

Values: `LeftX`, `LeftY`, `RightX`, `RightY`, `LeftTrigger`, `RightTrigger`.

```haxe
static inline var COUNT:Int
static final all(default, null):Array<GamepadAxis>
function toString():String
```

- `COUNT`: One past the largest value, for arrays indexed by axis.
- `all`: Every axis.
- `toString`: Returns the value's name as written (LeftX, LeftY): what Std.string, interpolation and trace show.
