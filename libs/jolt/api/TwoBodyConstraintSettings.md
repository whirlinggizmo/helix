# TwoBodyConstraintSettings<T>

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/TwoBodyConstraintSettings.hx`](../src/helix/jolt/TwoBodyConstraintSettings.hx), `import helix.jolt.TwoBodyConstraintSettings;`, extends `ConstraintSettings`

Represents what a constraint between two bodies is created from, passed to `BodyInterface.CreateConstraint`, which returns the constraint as `T`.

```haxe
var mSpace:EConstraintSpace
```

- `mSpace`: Gets or sets the space the points and axes are in. Defaults to `EConstraintSpace_WorldSpace`.
