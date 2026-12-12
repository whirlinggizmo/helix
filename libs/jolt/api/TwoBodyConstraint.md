# TwoBodyConstraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/TwoBodyConstraint.hx`](../src/helix/jolt/TwoBodyConstraint.hx), `import helix.jolt.TwoBodyConstraint;`, extends `Constraint`

Represents a constraint between two bodies. `BodyInterface.CreateConstraint` returns the kind its settings create.

```haxe
function GetBody1():BodyID
function GetBody2():BodyID
```

- `GetBody1`: Returns the first body.
  - returns: The body's id.
- `GetBody2`: Returns the second body.
  - returns: The body's id.
