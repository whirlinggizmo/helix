# Polygon2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Polygon2d.hx`](../src/helix/gyre/Polygon2d.hx), `import helix.gyre.Polygon2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents a polygon of a color in a 2D layer, filled or outlined: a hill, a ship's hull, a room's floor.

The points are in local units, placed by the node's world transform, in either order around the polygon, and the polygon may be concave. It is filled by triangles, divided again only after its points change. Its edges are expected not to cross, and a polygon whose edges cross is filled with gaps or overlaps. With `outlineWidth` above 0, only its outline is drawn, inside its edges, its corners joined as a closed `Line2d`'s are. Shapes next to each other in the draw order, and the sprites without an image among them, are drawn in one draw, and a polygon outside the camera's view isn't drawn.

```haxe
var hill = world.root.add(new Polygon2d([new Vector2(0, 100), new Vector2(60, 20), new Vector2(140, 60), new Vector2(200, 100)]));
hill.color = 0xff2a9d8f;
```

```haxe
function new(?points:Array<Vector2>)
var points(default, set):Array<Vector2>
var color:Int
var outlineWidth(default, set):Float
```

- `new`: Creates a polygon.
  - `points`: Optional. The points, in local units. The polygon retains the array, and an empty one is created when omitted.
- `points`: Gets or sets the points around the polygon, in local units, in either order. Null is replaced by an empty array.
  The array is read at each frame: a point moved in place (`polygon.points[0].set(x, y)`), added (`push`) or removed is drawn at its new place from the next frame, without allocating once the polygon's triangles have room for its points. A point equal to the one before it is skipped, and a polygon of fewer than three distinct points isn't drawn.
- `color`: Gets or sets the color, `0xAARRGGBB`. White by default.
- `outlineWidth`: Gets or sets the width of the outline, in the layer's units, drawn inside the polygon's edges. 0 by default, which fills the polygon. A negative value is clamped to 0.
