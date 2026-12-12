# B2Version

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Version.hx`](../src/helix/box2d/B2Version.hx), `import helix.box2d.B2Version;`

Version numbering scheme.

```haxe
function new(?major:Int = 0, ?minor:Int = 0, ?revision:Int = 0)
var major:Int
var minor:Int
var revision:Int
```

- `new`: Creates one, as C's initializer lists its fields.
  - `major`: Optional. Significant changes.
  - `minor`: Optional. Incremental changes.
  - `revision`: Optional. Bug fixes.
- `major`: Significant changes.
- `minor`: Incremental changes.
- `revision`: Bug fixes.
