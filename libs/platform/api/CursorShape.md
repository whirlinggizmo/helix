# CursorShape

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/CursorShape.hx`](../src/helix/platform/CursorShape.hx), `import helix.platform.CursorShape;`

Specifies the cursor's shape over the canvas or window (`IMouse.cursorShape`): the system's own cursor of each kind.

Values: `Arrow`, `Text`, `Crosshair`, `Pointer`, `ResizeHorizontal`, `ResizeVertical`, `ResizeDiagonalDown`, `ResizeDiagonalUp`, `Move`, `NotAllowed`, `Wait`, `Progress`.

```haxe
static final all(default, null):Array<CursorShape>
function toString():String
```

- `all`: Every shape.
- `toString`: Returns the value's name as written (Arrow, Text): what Std.string, interpolation and trace show.
