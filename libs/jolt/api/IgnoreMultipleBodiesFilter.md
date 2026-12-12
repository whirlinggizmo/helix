# IgnoreMultipleBodiesFilter

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/IgnoreMultipleBodiesFilter.hx`](../src/helix/jolt/IgnoreMultipleBodiesFilter.hx), `import helix.jolt.IgnoreMultipleBodiesFilter;`, extends `BodyFilter`

Represents every body but a list of them.

```haxe
function new()
function IgnoreBody(inBodyID:BodyID):Void
function Clear():Void
```

- `new`: Creates a filter that doesn't skip any body.
- `IgnoreBody`: Skips a body.
  - `inBodyID`: The body.
- `Clear`: Removes every body from the list, so the filter doesn't skip any body.
