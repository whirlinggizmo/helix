# Line2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Line2d.hx`](../src/helix/gyre/Line2d.hx), `import helix.gyre.Line2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents a line of a color through points in a 2D layer: a path, a laser, a rope, a graph.

The points are in local units, placed by the node's world transform, and the width is in the layer's units, which the node's scale multiplies. Each segment is drawn `width` wide about its points, and two segments meet at a sharp corner, the outer edges extended to where they cross, unless the corner would reach more than four times half the width from its point: then the corner is cut flat. The ends are cut square at the first and the last points. A point equal to the one before it is skipped. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a line outside the camera's view isn't drawn.

```haxe
var path = world.root.add(new Line2d([new Vector2(0, 0), new Vector2(100, 40), new Vector2(200, 0)]));
path.width = 4;
path.points[1].set(100, 60);
```

```haxe
function new(?points:Array<Vector2>)
var points(default, set):Array<Vector2>
var width(default, set):Float
var color:Int
var closed:Bool
```

- `new`: Creates a line.
  - `points`: Optional. The points, in local units. The line retains the array, and an empty one is created when omitted.
- `points`: Gets or sets the points the line passes through, in local units, first to last. Null is replaced by an empty array.
  The array is read at each frame: a point moved in place (`line.points[0].set(x, y)`), added (`push`) or removed is drawn at its new place from the next frame, without allocating. A line of fewer than two distinct points isn't drawn.
- `width`: Gets or sets the width, in the layer's units. 1 by default. A negative value is clamped to 0, which isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `closed`: Gets or sets a value indicating whether the line returns from its last point to its first, its every corner joined. False by default. A closed line of fewer than three distinct points is drawn open.
