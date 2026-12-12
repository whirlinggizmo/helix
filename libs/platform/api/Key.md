# Key

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Key.hx`](../src/helix/platform/Key.hx), `import helix.platform.Key;`

Specifies a physical key by its place on a US layout, numbered as GLFW numbers them.

Each events adapter maps its platform's codes to these. Left and right Shift, Control, Alt and Super are one key each.

Values: `Space`, `Apostrophe`, `Comma`, `Minus`, `Period`, `Slash`, `Digit0`, `Digit1`, `Digit2`, `Digit3`, `Digit4`, `Digit5`, `Digit6`, `Digit7`, `Digit8`, `Digit9`, `Semicolon`, `Equal`, `A`, `B`, `C`, `D`, `E`, `F`, `G`, `H`, `I`, `J`, `K`, `L`, `M`, `N`, `O`, `P`, `Q`, `R`, `S`, `T`, `U`, `V`, `W`, `X`, `Y`, `Z`, `LeftBracket`, `Backslash`, `RightBracket`, `Grave`, `Escape`, `Enter`, `Tab`, `Backspace`, `Insert`, `Delete`, `Right`, `Left`, `Down`, `Up`, `PageUp`, `PageDown`, `Home`, `End`, `F1`, `F2`, `F3`, `F4`, `F5`, `F6`, `F7`, `F8`, `F9`, `F10`, `F11`, `F12`, `World1`, `World2`, `CapsLock`, `ScrollLock`, `NumLock`, `PrintScreen`, `Pause`, `F13`, `F14`, `F15`, `F16`, `F17`, `F18`, `F19`, `F20`, `F21`, `F22`, `F23`, `F24`, `F25`, `Keypad0`, `Keypad1`, `Keypad2`, `Keypad3`, `Keypad4`, `Keypad5`, `Keypad6`, `Keypad7`, `Keypad8`, `Keypad9`, `KeypadDecimal`, `KeypadDivide`, `KeypadMultiply`, `KeypadSubtract`, `KeypadAdd`, `KeypadEnter`, `KeypadEqual`, `Shift`, `Control`, `Alt`, `Super`, `Menu`.

```haxe
static inline var COUNT:Int
static final all(default, null):Array<Key>
static function named(name:String):Key
static function getName(key:Key):String
function toString():String
```

- `COUNT`: One past the largest value, for arrays indexed by key.
- `all`: Every key, in order of value.
- `named`: Returns the key a name spells, ignoring case.
  - `name`: The key's name.
  - returns: The key.
  - throws `String`: When the name doesn't match any key.

  The name is a key's own spelling or a digit, such as "A", "space", "KeypadEnter" or "0".
- `getName`: Returns a key's name, as `named` reads it.
  - `key`: The key.
  - returns: The key's name.

  The name is the key's own spelling, such as "Space", "PageUp" or "KeypadEnter", or a digit key's digit, such as "0".
- `toString`: Returns the value's name as written (Space, Apostrophe): what Std.string, interpolation and trace show.
