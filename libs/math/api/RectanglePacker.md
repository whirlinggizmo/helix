# RectanglePacker

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/RectanglePacker.hx`](../src/helix/math/RectanglePacker.hx), `import helix.math.RectanglePacker;`

Provides packing rectangles into an area, as stb_rect_pack 1.01 does (public domain, Sean Barrett), which raylib packs its font atlases with: a skyline, each rectangle placed as low as it fits and then as far left, the tallest first.

```haxe
static function pack(width:Int, height:Int, sizes:Array<Int>, ?out:Array<Int>):Array<Int>
```

- `pack`: Places rectangles in an area.
  - `width`: The area's width.
  - `height`: The area's height.
  - `sizes`: Each rectangle's width and height, flat: width, height, width, height.
  - `out`: Optional. The array written to, apart from sizes. It is emptied first. Created when omitted.
  - returns: Each rectangle's place, flat, in the same order: x, y, and 1 when it was placed or 0 when it didn't fit. A rectangle without width or height is placed at 0, 0.
