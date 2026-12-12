# Node

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Node.hx`](../src/helix/gyre/Node.hx), `import helix.gyre.Node;`

Represents what every node shares, in a 3D tree (`Node3d`), a 2D tree (`Node2d`) or in the UI (`UiNode`): a name, a flag, a parent and children.

A node doesn't have a transform. `Node3d`, `Node2d` and `UiNode` each add their own, and each accepts children of its own kind only. A node is the application's own object: it isn't shared, and it is released with `dispose`. The resources it uses, such as a mesh or an image, are shared. Every flag on a node applies to the node and to every node under it.

```haxe
var name:String
var visible:Bool
function dispose():Void
```

- `name`: Gets or sets the node's name, which is matched by `findChild` and `findChildren`. Empty by default.
- `visible`: Gets or sets a value indicating whether the node and the nodes under it are drawn. True by default. Their animation and particles continue while they aren't drawn.
- `dispose`: Removes the node from its parent and releases it and every node under it. The resources they used are released once another object doesn't use them. A disposed node can't be used again: a call on one is refused and logged. A node in a scene is disposed with the scene, so this is called only for a node removed while the scene plays.
