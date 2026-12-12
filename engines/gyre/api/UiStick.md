# UiStick

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiStick.hx`](../src/helix/gyre/UiStick.hx), `import helix.gyre.UiStick;`, extends `UiNode`

Represents an on-screen stick for touch. The stick is displayed where a finger lands on the node's rectangle, away from any button. Four actions are set by how far the finger is moved from there, as a gamepad's stick sets them.

When the finger is lifted, the stick is hidden and the actions are released. The actions are the ones bound to the keys and the gamepad's stick (`actions.computeVector("left", "right", "up", "down")`), so the application reads touch, keys and a gamepad the same way. A finger the stick claims isn't `Application.pointer`, so another finger taps the world meanwhile.

```haxe
function new(left:String, right:String, up:String, down:String)
var radius:Float
```

- `new`: Creates a stick that sets four actions.
  - `left`: The action set by moving left.
  - `right`: The action set by moving right.
  - `up`: The action set by moving up.
  - `down`: The action set by moving down.
- `radius`: Gets or sets the distance the finger is moved to push the stick fully, in design pixels. 60 by default.
