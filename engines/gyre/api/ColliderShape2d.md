# ColliderShape2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ColliderShape2d.hx`](../src/helix/gyre/ColliderShape2d.hx), `import helix.gyre.ColliderShape2d;`

Represents the geometry of a `Collider2d` or a `Body2d`, its middle at the collider's node: `CircleShape` or `RectangleShape`.

A shape is the geometry alone. A collider places it in the layer, with the rules of what it stops. One shape may be shared by many colliders, as a mesh is by many models, and a change of its size moves each of them. It is in the node's units, so the node's scale applies.
