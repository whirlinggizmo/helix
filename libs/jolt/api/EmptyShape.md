# EmptyShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/EmptyShape.hx`](../src/helix/jolt/EmptyShape.hx), `import helix.jolt.EmptyShape;`, extends `Shape`

Represents an empty shape: a body that doesn't collide with anything, such as one a constraint attaches others to.

```haxe
function new(?inCenterOfMass:Vec3)
```

- `new`: Creates the shape.
  - `inCenterOfMass`: Optional. The center of mass; defaults to (0, 0, 0).
