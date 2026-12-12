# DistanceField2d

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/DistanceField2d.hx`](../src/helix/math/DistanceField2d.hx), `import helix.math.DistanceField2d;`

Provides the distance transform of a grid: for each cell, the squared distance to the nearest cell that is 0, by Felzenszwalb and Huttenlocher's method, in time proportional to the cells. Two transforms, one from inside a shape and one from outside it, produce a signed distance field.

```haxe
static function transform(grid:Array<Float>, width:Int, height:Int):Void
```

- `transform`: Transforms a grid in place: each cell becomes its squared distance, in cells, to the nearest cell that was 0.
  - `grid`: The cells, row by row, `width * height` of them.
  - `width`: The cells in a row.
  - `height`: The rows.

  Cells start at 0 where distances are measured from, and large (1e20) everywhere else.
