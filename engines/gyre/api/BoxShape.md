# BoxShape

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/BoxShape.hx`](../src/helix/gyre/BoxShape.hx), `import helix.gyre.BoxShape;`, extends `BodyShape3d`

Represents a box, the shape of a `Collider3d` or a `Body3d`.

```haxe
var floor = world.root.add(new Collider3d(new BoxShape(40, 1, 40)));
```

A collider's box turns with its node. A body's stays upright, each side scaled by its own axis.

```haxe
function new(width:Float, height:Float, depth:Float)
var width(default, set):Float
var height(default, set):Float
var depth(default, set):Float
```

- `new`: Creates a box.
  - `width`: The width, along the node's x.
  - `height`: The height, along the node's y.
  - `depth`: The depth, along the node's z.
- `width`: Gets or sets the width, along the node's x. The colliders using the shape follow a change.
- `height`: Gets or sets the height, along the node's y. The colliders using the shape follow a change.
- `depth`: Gets or sets the depth, along the node's z. The colliders using the shape follow a change.
