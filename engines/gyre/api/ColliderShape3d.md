# ColliderShape3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ColliderShape3d.hx`](../src/helix/gyre/ColliderShape3d.hx), `import helix.gyre.ColliderShape3d;`

Represents the geometry of a `Collider3d`, its middle at the collider's node: `SphereShape`, `BoxShape`, `CapsuleShape3d` or `MeshShape3d`. A `Body3d` accepts a `BodyShape3d`, which a mesh isn't.

A shape is the geometry alone. A collider places it in the layer, with the rules of what it stops. One shape may be shared by many colliders, as a mesh is by many models, and a change of its size moves each of them. It is in the node's units, so the node's scale applies.
