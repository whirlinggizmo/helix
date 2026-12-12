# ColliderShape2d

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/ColliderShape2d.hx`](../src/helix/gyre/ColliderShape2d.hx), `import helix.gyre.ColliderShape2d;`

Specifies the shape of a `Collider2d`, its middle at the collider's node. It is in the node's units, so the node's scale applies.

- `Circle(radius:Float)`: A circle.
  - `radius`: The radius. Under a scale that differs across and down, the larger one applies, and the circle stays a circle.
- `Rectangle(width:Float, height:Float)`: A rectangle.
  - `width`: The width.
  - `height`: The height.
