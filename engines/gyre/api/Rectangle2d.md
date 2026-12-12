# Rectangle2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Rectangle2d.hx`](../src/helix/gyre/Rectangle2d.hx), `import helix.gyre.Rectangle2d;`, extends `Node2d`

Represents a rectangle of a color in a 2D layer, filled or outlined: a wall, a paddle, a health bar's back.

Its size is in the layer's units, and the node's scale multiplies it. The rectangle is placed at its anchor and turns about it. With `outlineWidth` above 0, only its outline is drawn, inside its edges. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a rectangle outside the camera's view isn't drawn.

```haxe
function new(?width:Float = 0, ?height:Float = 0, ?color:Int = 0xffffffff)
var width(default, set):Float
var height(default, set):Float
var color:Int
var outlineWidth(default, set):Float
var anchorX(default, set):Float
var anchorY(default, set):Float
```

- `new`: Creates a rectangle.
  - `width`: Optional. The width, in the layer's units. 0 by default.
  - `height`: Optional. The height, in the layer's units. 0 by default.
  - `color`: Optional. The color, `0xAARRGGBB`. White by default.
- `width`: Gets or sets the width, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `height`: Gets or sets the height, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the rectangle's edges. 0 by default, which fills the rectangle. A negative value is clamped to 0, and an outline at least half as wide as the rectangle's shorter side fills it.
- `anchorX`: Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 across its width, clamped. 0.5 by default, the middle. 0 is the left edge.
- `anchorY`: Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 down its height, clamped. 0.5 by default, the middle. 0 is the top edge.
