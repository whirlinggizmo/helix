# Circle2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Circle2d.hx`](../src/helix/gyre/Circle2d.hx), `import helix.gyre.Circle2d;`, extends `Node2d`

Represents a circle of a color in a 2D layer, filled or outlined: a ball, a coin, a range shown around a tower.

Its radius is in the layer's units, and the node's scale multiplies it: a scale that differs across and down draws an ellipse. The circle is placed at its middle. With `outlineWidth` above 0, only its outline is drawn, inside its radius. Its edge is drawn as straight segments, as many as retain the edge within a quarter of a design pixel of the circle as drawn under the camera's zoom, from 16 to 256. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a circle outside the camera's view isn't drawn.

```haxe
function new(?radius:Float = 0, ?color:Int = 0xffffffff)
var radius(default, set):Float
var color:Int
var outlineWidth(default, set):Float
```

- `new`: Creates a circle.
  - `radius`: Optional. The radius, in the layer's units. 0 by default.
  - `color`: Optional. The color, `0xAARRGGBB`. White by default.
- `radius`: Gets or sets the radius, in the layer's units. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the circle's radius. 0 by default, which fills the circle. A negative value is clamped to 0, and an outline at least as wide as the radius fills the circle.
