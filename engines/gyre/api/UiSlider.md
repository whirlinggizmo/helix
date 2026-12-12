# UiSlider

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiSlider.hx`](../src/helix/gyre/UiSlider.hx), `import helix.gyre.UiSlider;`, extends `UiNode`

Represents a value chosen by dragging a handle along a track, or by "ui-left" and "ui-right" while the slider has the focus.

The track spans the slider's rectangle, and the handle is half as wide as the slider is tall. A press on the track moves the handle there, and dragging moves it with the pointer.

```haxe
function new(min:Float, max:Float, ?step:Float)
var value(default, set):Float
var min(default, null):Float
var max(default, null):Float
var enabled:Bool
var trackSkin(default, set):UiSkin
var handleSkin(default, set):UiSkin
var onChange:Float -> Void
```

- `new`: Creates a slider at its minimum value.
  - `min`: The minimum value.
  - `max`: The maximum value.
  - `step`: Optional. The amount the value is moved by "ui-left" and "ui-right". A tenth of the range by default.
- `value`: Gets or sets the value, from `min` to `max`, clamped.
- `min`: Gets the minimum value.
- `max`: Gets the maximum value.
- `enabled`: Gets or sets a value indicating whether the slider can be moved. True by default. A slider that can't be moved is drawn greyed and is skipped by the focus.
- `trackSkin`: Gets or sets the track's skin, or null for a flat track.
- `handleSkin`: Gets or sets the handle's skin, or null for a flat handle.
- `onChange`: Gets or sets the function called with the value when the value is changed by the player, or null. It isn't called when `value` is assigned.
