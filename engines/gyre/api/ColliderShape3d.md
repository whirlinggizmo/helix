# ColliderShape3d

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/ColliderShape3d.hx`](../src/helix/gyre/ColliderShape3d.hx), `import helix.gyre.ColliderShape3d;`

Specifies the shape of a `Collider3d`, its middle at the collider's node. It is in the node's units, so the node's scale applies.

- `Sphere(radius:Float)`: A sphere.
  - `radius`: The radius. Under a scale that differs between the node's axes, the largest one applies, and the sphere stays a sphere.
- `Box(width:Float, height:Float, depth:Float)`: A box.
  - `width`: The width, along the node's x.
  - `height`: The height, along the node's y.
  - `depth`: The depth, along the node's z.
- `Capsule(radius:Float, height:Float)`: A capsule: a cylinder with a half sphere at each end, upright along the node's y.
  - `radius`: The radius. Under a scale that differs between the node's x and z, the larger one applies.
  - `height`: The height from end to end, the half spheres included, scaled by the node's y. A height below twice the radius is a sphere.
