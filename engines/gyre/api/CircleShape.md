# CircleShape

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/CircleShape.hx`](../src/helix/gyre/CircleShape.hx), `import helix.gyre.CircleShape;`, extends `ColliderShape2d`

Represents a circle, the shape of a `Collider2d` or a `Body2d`.

```haxe
var coin = world.root.add(new Collider2d(new CircleShape(8)));
```

Under a scale that differs across and down, the larger one applies, and the circle stays a circle.

```haxe
function new(radius:Float)
var radius(default, set):Float
```

- `new`: Creates a circle.
  - `radius`: The radius.
- `radius`: Gets or sets the radius. The colliders using the shape follow a change.
