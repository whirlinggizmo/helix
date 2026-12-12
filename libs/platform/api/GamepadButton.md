# GamepadButton

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/GamepadButton.hx`](../src/helix/platform/GamepadButton.hx), `import helix.platform.GamepadButton;`

Specifies a gamepad's button by its place on an Xbox-style gamepad, numbered as the W3C standard gamepad numbers them.

The triggers are both buttons and axes. As buttons, they are pressed when pulled past half way, or by a digital trigger.

Values: `South`, `East`, `West`, `North`, `LeftBumper`, `RightBumper`, `LeftTrigger`, `RightTrigger`, `Back`, `Start`, `LeftStick`, `RightStick`, `Up`, `Down`, `Left`, `Right`, `Guide`.

```haxe
static inline var COUNT:Int
static final all(default, null):Array<GamepadButton>
function toString():String
```

- `COUNT`: One past the largest value, for arrays indexed by button.
- `all`: Every button.
- `toString`: Returns the value's name as written (South, East): what Std.string, interpolation and trace show.
