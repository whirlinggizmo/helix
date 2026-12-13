# CapsuleShape3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/CapsuleShape3d.hx`](../src/helix/gyre/CapsuleShape3d.hx), `import helix.gyre.CapsuleShape3d;`, extends `BodyShape3d`

Represents a capsule, the shape of a `Collider3d` or a `Body3d`: a cylinder with a half sphere at each end, upright along the node's y.

```haxe
var player = world.root.add(new Body3d(new CapsuleShape3d(0.4, 1.8)));
```

A collider's capsule tilts with its node. A body's stays upright.

```haxe
function new(radius:Float, height:Float)
var radius(default, set):Float
var height(default, set):Float
```

- `new`: Creates a capsule.
  - `radius`: The radius. Under a scale that differs between the node's x and z, the larger one applies.
  - `height`: The height from end to end, the half spheres included, scaled by the node's y. A height below twice the radius is a sphere.
- `radius`: Gets or sets the radius. The colliders using the shape follow a change.
- `height`: Gets or sets the height from end to end, the half spheres included. The colliders using the shape follow a change.
