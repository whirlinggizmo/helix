# IgnoreSingleBodyFilter

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/IgnoreSingleBodyFilter.hx`](../src/helix/jolt/IgnoreSingleBodyFilter.hx), `import helix.jolt.IgnoreSingleBodyFilter;`, extends `BodyFilter`

Represents every body but one: a ray cast from a body that skips the body casting it.

```haxe
function new(inBodyID:BodyID)
```

- `new`: Creates the filter.
  - `inBodyID`: The body skipped.
