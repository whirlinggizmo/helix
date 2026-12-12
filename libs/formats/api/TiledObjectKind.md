# TiledObjectKind

[Back to the library](README.md)

*enum* in [`libs/formats/src/helix/formats/tiled/TiledObjectKind.hx`](../src/helix/formats/tiled/TiledObjectKind.hx), `import helix.formats.tiled.TiledObjectKind;`

Specifies the shape of a Tiled object, as Tiled's tools place it.

- `Rectangle`: A rectangle, `x` and `y` its top left corner before its rotation.
- `Ellipse`: An ellipse within the rectangle at `x` and `y` of `width` by `height`.
- `Point`: A point at `x` and `y`, without a size.
- `Polygon`: A closed polygon through `points`, relative to `x` and `y`.
- `Polyline`: An open line through `points`, relative to `x` and `y`.
- `Text`: A text in the rectangle at `x` and `y` of `width` by `height` (`TiledObject.text`).
- `Tile`: A tile (`TiledObject.globalId`) drawn in the rectangle of `width` by `height`, placed by its tileset's object alignment: in an orthogonal map, `x` and `y` are its bottom left corner.
