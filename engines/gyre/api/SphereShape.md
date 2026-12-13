# SphereShape

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SphereShape.hx`](../src/helix/gyre/SphereShape.hx), `import helix.gyre.SphereShape;`, extends `BodyShape3d`

Represents a sphere, the shape of a `Collider3d` or a `Body3d`.

```haxe
var coin = world.root.add(new Collider3d(new SphereShape(0.5)));
```

Under a scale that differs between the node's axes, the largest one applies, and the sphere stays a sphere.

```haxe
function new(radius:Float)
var radius(default, set):Float
```

- `new`: Creates a sphere.
  - `radius`: The radius.
- `radius`: Gets or sets the radius. The colliders using the shape follow a change.
