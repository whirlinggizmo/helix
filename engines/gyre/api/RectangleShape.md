# RectangleShape

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/RectangleShape.hx`](../src/helix/gyre/RectangleShape.hx), `import helix.gyre.RectangleShape;`, extends `ColliderShape2d`

Represents a rectangle, the shape of a `Collider2d` or a `Body2d`.

```haxe
var floor = world.root.add(new Collider2d(new RectangleShape(400, 20)));
```

A collider's rectangle turns with its node. A body's stays upright.

```haxe
function new(width:Float, height:Float)
var width(default, set):Float
var height(default, set):Float
```

- `new`: Creates a rectangle.
  - `width`: The width.
  - `height`: The height.
- `width`: Gets or sets the width. The colliders using the shape follow a change.
- `height`: Gets or sets the height. The colliders using the shape follow a change.
