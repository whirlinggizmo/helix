# Pointer

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Pointer.hx`](../src/helix/gyre/Pointer.hx), `import helix.gyre.Pointer;`

Provides the pointer (`Application.pointer`): the mouse, or the first finger down, as one place and one press.

A press is the mouse's left button's or a finger's, and ends with one release. While it lasts, the other fingers and the mouse are ignored, and one of them still down after it is ignored until it is pressed again. A finger that a `UiStick` claims as it lands isn't the pointer until it lifts, so another finger can be while the first steers. A press also ends when the window loses focus or is hidden, and when the system cancels a touch.

The pointer is read in `Scene.update`. `pressed` and `released` are true for one frame, as `Actions.isPressed` is, so `Scene.fixedUpdate` misses one in a frame without a step and reads it again at each step of a frame with several.

```haxe
override function update(delta:Float) {
	var pointer = application.pointer;
	if (pointer.pressed && !pointer.overUi)
		selected = world.pick(pointer.x, pointer.y);
}
```

```haxe
var x(default, null):Float
var y(default, null):Float
var present(default, null):Bool
var down(default, null):Bool
var pressed(default, null):Bool
var released(default, null):Bool
var overUi(get, never):Bool
```

- `x`: Gets the pointer's x, in design pixels, the place passed to `SceneLayer2d.pick`. A lifted finger's last place remains.
- `y`: Gets the pointer's y, in design pixels.
- `present`: Gets a value indicating whether the mouse is over the window, or a finger is down or lifted this frame.
- `down`: Gets a value indicating whether the mouse's left button or the finger is down.
- `pressed`: Gets a value indicating whether the pointer was pressed this frame. A press and a release inside one frame set both.
- `released`: Gets a value indicating whether the pointer was released this frame.
- `overUi`: Gets a value indicating whether the pointer is over a visible panel, button or slider, or drags a control. A game ignores its presses then.
  A stick, a label, an image or a bar doesn't count. A press or a release on a control counts for its whole frame, also after the control's `onPress` hides it.
