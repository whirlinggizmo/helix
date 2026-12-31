# UiNode

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiNode.hx`](../src/helix/gyre/UiNode.hx), `import helix.gyre.UiNode;`, extends `Node`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../../libs/geometry/api/Aabb2d.md).


Represents a rectangle in a scene's UI, placed relative to a point of its parent, and the UI nodes under it.

The root's rectangle is the visible part of the design size, so a node anchored to a corner remains at that corner of the window. Sizes and offsets are in design pixels, and are scaled to the window with the design size. Children are drawn after their parent, in the order they were added, unless `zIndex` orders them. A node that isn't visible doesn't receive input.

```haxe
function new()
var anchor:UiAnchor
var stretch:UiStretch
var x:Float
var y:Float
var width:Float
var height:Float
var opacity(default, set):Float
var zIndex(default, set):Int
var parent(default, null):UiNode
var children(default, null):Array<UiNode>
var hovered(get, never):Bool
function setRectangle(x:Float, y:Float, width:Float, height:Float):Void
function computeRectangle(?out:Aabb2d):Aabb2d
function add(child:T):T
function remove(child:UiNode):Void
```

- `new`: Creates an empty node: anchored `TopLeft`, at an offset of 0, 0, with a size of 0 by 0.
- `anchor`: Gets or sets which point of the node is placed at the same point of its parent. `TopLeft` by default.
- `stretch`: Gets or sets which of the node's sizes follow its parent's, so a shade, a bar or a touch area spans the window. `None` by default. A stretched size is set each frame, and its offset is the margin on each side.
- `x`: Gets or sets the node's offset from its anchor, in design pixels, positive to the right.
- `y`: Gets or sets the node's offset from its anchor, in design pixels, positive downward.
- `width`: Gets or sets the node's width, in design pixels. It is set each frame while `stretch` spans the width.
- `height`: Gets or sets the node's height, in design pixels. It is set each frame while `stretch` spans the height.
- `opacity`: Gets or sets how opaque the node and the nodes under it are, from 0 to 1, clamped. 1 by default.
- `zIndex`: Gets or sets the node's z index, which is added to its parent's. 0 by default.
  A node is drawn over every node of the scene's UI whose sum is smaller, whatever their places in the tree, and nodes with equal sums are drawn in the tree's order. Where buttons and sliders overlap, a pointer presses the one drawn last.
- `parent`: Gets the node's parent, or null when the node isn't in a tree.
- `children`: Gets the nodes under this one, in the order they are drawn. The array is the node's own. It is changed only through `add` and `remove`.
- `hovered`: Gets a value indicating whether a pointer or a finger is over the node this frame.
- `setRectangle`: Sets the node's offset from its anchor and its size at once.
  - `x`: The offset to the right, in design pixels.
  - `y`: The offset downward, in design pixels.
  - `width`: The width, in design pixels.
  - `height`: The height, in design pixels.
- `computeRectangle`: Computes the node's rectangle on the screen, after its anchor and the anchors of its parents are applied.
  - `out`: Optional. The rectangle written to. Created when omitted.
  - returns: The rectangle, in design pixels from the design size's top left.
- `add`: Adds a node under this one. A node that already has a parent is removed from that parent first.
  - `child`: The node to add.
  - returns: The child.
- `remove`: Removes a node from under this one. A node that isn't a child is ignored.
  - `child`: The node to remove. It isn't disposed.
