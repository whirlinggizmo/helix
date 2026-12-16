# SceneLayer2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SceneLayer2d.hx`](../src/helix/gyre/SceneLayer2d.hx), `import helix.gyre.SceneLayer2d;`, extends `SceneLayer`
Types of other libraries it names: [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents a layer of 2D nodes: a tree and the camera it is drawn through.

The layer's unit is one design pixel at a zoom of 1, `x` grows to the right and `y` downward, as in the UI, and a turn is in radians, clockwise on the screen. The camera's position is the middle of the view, and a new layer's camera displays the layer's origin at the window's top left corner, so a sprite at 100, 80 is drawn where a `UiImage` at 100, 80 is.

A 2D layer is drawn at its place in the scene's layers: over the layers before it and under those after it, and under the UI. Its nodes are drawn in the tree's order (`Node2d.sortChildrenByY`, `Node2d.zIndex`), without the depth: a 2D layer doesn't test or write the depth, and a 3D layer after it clears the depth as it does after any layer.

```haxe
class Level extends Scene {
	final world = new SceneLayer2d();

	override function enter() {
		addSceneLayer(world);
		var ship = world.root.add(new Sprite2d(application.resources.loadImageData("ship.png")));
		world.camera.follow(ship, 0, 0);
	}
}
```

```haxe
function new()
var root(default, null):Node2d
var camera(default, null):Camera2d
function computeWorldPoint(x:Float, y:Float, ?out:Vector2):Vector2
function computeWindowPoint(x:Float, y:Float, ?out:Vector2):Vector2
function pick(x:Float, y:Float):Node2d
function findColliders(x:Float, y:Float, radius:Float, ?mask:Int = -1, ?out:Array<Collider2d>):Array<Collider2d>
function castRay(fromX:Float, fromY:Float, toX:Float, toY:Float, ?mask:Int = -1, ?out:ColliderHit2d):Null<ColliderHit2d>
```

- `new`: Creates a layer with an empty tree and its camera.
- `root`: Gets the root of the layer's 2D nodes. A node is drawn while it is under the root and visible.
- `camera`: Gets the camera the layer's nodes are drawn through. It is a child of `root`. Its position is half the window's visible area until the application moves it, so the layer's origin is the window's top left corner.
- `computeWorldPoint`: Converts a place in the window's design pixels into the layer's units, through the layer's camera as drawn this frame: where a click or a tap lands in the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The place, in the layer's units.
- `computeWindowPoint`: Converts a place in the layer's units into the window's design pixels, as the camera draws it this frame: where a UI node is placed over a node of the layer.
  - `x`: The place's x, in the layer's units.
  - `y`: The place's y.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The place, in design pixels, as `Window.toDesignX` returns them. A UI node at the top left of the scene's UI is at `Window.visibleX` and `Window.visibleY` in these pixels.
- `pick`: Returns the topmost node drawn at a place in the window's design pixels, where a click or a tap lands on the layer.
  - `x`: The place's x, in design pixels, as `Window.toDesignX` returns it.
  - `y`: The place's y, in design pixels.
  - returns: The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the layer isn't drawn: outside an entered scene, or not visible.

  The nodes are tested in the order the layer draws them (the tree's order, `Node2d.sortChildrenByY` and `Node2d.zIndex`), each where it is drawn this frame, as `Node2d.computeDrawnPosition` places it, through the camera as drawn: its follow, zoom, turn and shake. A sprite is hit within its quad, an animated sprite within its frame's quad, a sprite batch within any of its quads, a rectangle, a circle and a polygon within their edges, a line within its segments and joints, and a text within its box. An outlined shape is hit on its outline alone. In `Scene.fixedUpdate`, a node moved by the step is hit at its new place.

  A node isn't hit while the node or a node above it isn't visible, is drawn at an opacity of 0, or has `Node2d.pickable` false. A sprite or a batch whose image loads, or a text whose font loads, isn't hit, and one whose load failed is hit where its magenta is drawn. The pixels of an image and the alpha of a color aren't read.

  _Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to the first._
- `findColliders`: Returns the colliders that a circle reaches: solids, triggers and bodies, in any order. A layer's tiles aren't colliders.
  - `x`: The circle's middle's x, in the layer's units.
  - `y`: The circle's middle's y.
  - `radius`: The circle's radius. 0 is a point.
  - `mask`: Optional. The bits of the groups to return (`Collider2d.group`). Every group by default.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.

  The colliders' places are read before the first call in each `Scene.fixedUpdate` and each `Scene.update`, and after a collider is created. One moved between two calls in the same step is found at its new place in the next. `castRay` reads them alike.
- `castRay`: Returns the first solid that a ray meets between two places: a solid collider, a body, or a tile of a solid layer (`TileLayer2d.solid`), which is of group 1. It passes through a trigger.
  - `fromX`: The x the ray starts at, in the layer's units.
  - `fromY`: The y the ray starts at.
  - `toX`: The x it ends at.
  - `toY`: The y it ends at.
  - `mask`: Optional. The bits of the groups to meet (`Collider2d.group`). Every group by default.
  - `out`: Optional. The hit written to. Created when omitted.
  - returns: The hit, or null when the ray doesn't meet anything. In that case the out is unchanged.

  What the ray starts inside isn't met, so a body doesn't meet itself from its middle. A collider that is `Collider2d.oneWay` is met from above alone. Where two are met at once, the one returned is either.
