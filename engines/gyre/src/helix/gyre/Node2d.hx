package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Walk2d;
import helix.math.Matrix3;
import helix.math.Transform2d;
import helix.math.Vector2;

/** Represents a place in a 2D layer's tree: a transform relative to its parent, and the 2D nodes under it.

	A node is drawn while it is under a layer's `root` (`SceneLayer2d.root`) and visible. Its world transform is its own transform applied after
	its parent's world transform. A layer's units are design pixels at a zoom of 1, `x` grows to the right and `y` downward, and a turn is
	in radians, clockwise on the screen.

	A node is drawn before its children, and the children in their order, so a later node is drawn over an earlier one. `sortChildrenByY`
	draws a node's children from the smallest `y` to the largest, and `zIndex` draws a node over the nodes of the layer with a smaller sum.

	A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any frame
	rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and
	`computeDrawnPosition` where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is drawn at its
	new place without passing through the places between. */
class Node2d extends Node {
	/** Creates an empty node at the origin, with an identity transform. */
	public function new() {
		super();
	}

	/** Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place
		(`node.transform.position.set(100, 80)`). */
	public var transform(default, null):Transform2d = new Transform2d();

	/** Gets or sets the node's process mode: whether the node and the nodes under it stop while the scene is paused. `Inherit` by
		default.

		A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`SceneLayer.processMode`). A camera's follow
		and shake read it. `Always` is set on a node that runs while the scene is paused. */
	public var processMode:ProcessMode = Inherit;

	/** Gets or sets the node's opacity, from 0 to 1, clamped. 1 by default. It multiplies the alpha of the node and of every node under
		it, so a parent at 0.5 draws its children at half their own opacity. */
	public var opacity(default, set):Float = 1;

	/** Gets or sets a value indicating whether the node's children are drawn from the smallest `y` to the largest, instead of in their
		order, for a view from above. False by default. Children at the same `y` are drawn in their order. The `y` read is each child's
		position as drawn this frame, in the node's units. */
	public var sortChildrenByY(default, set):Bool = false;

	/** Gets or sets the node's z index, which is added to its parent's. 0 by default.

		A node is drawn over every node of the layer whose sum is smaller, whatever their places in the tree, and nodes with equal sums
		are drawn in the tree's order. A layer whose nodes all leave it at 0 is drawn in the tree's order without being sorted. */
	public var zIndex(default, set):Int = 0;

	/** Gets or sets a value indicating whether `SceneLayer2d.pick` can return the node and the nodes under it. True by default. A node set
		false and the nodes under it are drawn, and the node drawn under them at a place is returned instead. */
	public var pickable:Bool = true;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	public var parent(default, null):Node2d = null;

	/** Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add`
		and `remove`. */
	public var children(default, null):Array<Node2d> = [];

	/** Adds a node under this one. A node that already has a parent is removed from that parent first.

		@param child  The node to add.
		@return  The child, so that a node is created, added and assigned in one line. */
	public function add<T:Node2d>(child:T):T {
		if (refused("add") || child.refused("add"))
			return child;
		if ((child : Node2d) == this || child.isAbove(this))
			throw 'a node can\'t be added under itself';
		if (child.parent != null)
			child.parent.remove(child);
		child.parent = this;
		children.push(child);
		child.snapped = true;
		child.placed = false;
		return child;
	}

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed, and may be added again. */
	public function remove(child:Node2d):Void {
		if (refused("remove"))
			return;
		if (child == null || child.parent != this)
			return;
		children.remove(child);
		child.parent = null;
	}

	/** Returns the first node under this one that has the provided name. The children are searched before their own children.

		@param name  The name to locate.
		@return  The node, or null when there isn't one. */
	public function findChild(name:String):Node2d {
		if (refused("findChild"))
			return null;
		for (child in children)
			if (child.name == name)
				return child;
		for (child in children) {
			var found = child.findChild(name);
			if (found != null)
				return found;
		}
		return null;
	}

	/** Returns every node under this one that has the provided name, at any depth.

		@param name  The name to locate.
		@param out  Optional. The array written to. It is emptied first. Created when omitted.
		@return  The array, empty when there aren't any. */
	public function findChildren(name:String, ?out:Array<Node2d>):Array<Node2d> {
		if (out == null)
			out = [];
		else
			out.resize(0);
		if (!refused("findChildren"))
			collect(name, out);
		return out;
	}

	/** Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed
		elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too. */
	public function resetInterpolation():Void {
		if (!refused("resetInterpolation"))
			snapped = true;
	}

	/** Computes the node's world transform as a matrix, from the layer's units to the node's.

		It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.

		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix. */
	public function computeWorld(?out:Matrix3):Matrix3 {
		out = transform.toMatrix(out);
		var above = parent;
		if (above != null) {
			if (aboveWorld == null)
				aboveWorld = new Matrix3();
			while (above != null) {
				Matrix3.compose(out, above.transform.toMatrix(aboveWorld), out);
				above = above.parent;
			}
		}
		return out;
	}

	/** Computes the node's position in the layer, as the simulation sets it. See `computeDrawnPosition` for reading where the node is
		drawn this frame.

		The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in the layer's units. */
	public function computeWorldPosition(?out:Vector2):Vector2 {
		var position = transform.position;
		out = out == null ? new Vector2(position.x, position.y) : out.set(position.x, position.y);
		var above = parent;
		while (above != null) {
			above.transform.transformPoint(out.x, out.y, out);
			above = above.parent;
		}
		return out;
	}

	/** Computes where the node is drawn this frame, in the layer. See `computeWorldPosition` for reading the position the simulation
		sets.

		A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world
		position. Code in `update` that places something on the drawn node reads it: a UI marker, an effect.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in the layer's units. */
	public function computeDrawnPosition(?out:Vector2):Vector2 {
		var world = Walk2d.drawnWorld(this, Walk2d.fraction, scratchWorld());
		return out == null ? new Vector2(world.tx, world.ty) : out.set(world.tx, world.ty);
	}

	/** Computes the box in the layer that contains everything drawn by the node and the visible nodes under it: each sprite's quad,
		each shape and each text's box.

		The box is computed from the transforms as they are set, not as they are drawn between two fixed steps. A turned quad's box
		contains its four corners.

		@param out  Optional. The box written to. Created when omitted.
		@return  The box, in the layer's units, or null when they don't draw anything. In that case the out is unchanged. */
	public function computeBounds(?out:Aabb2d):Aabb2d {
		if (boundsScratch == null) {
			boundsScratch = new Aabb2d();
			boundsWorld = new Matrix3();
		}
		var box = boundsScratch.makeEmpty();
		if (!visible || !addBounds(computeWorld(boundsWorld), box, 0))
			return null;
		return out == null ? new Aabb2d().copyFrom(box) : out.copyFrom(box);
	}

	override function disposeTree():Void {
		if (parent != null)
			parent.remove(this);
		for (child in children.copy()) {
			child.parent = null;
			child.dispose();
		}
		children.resize(0);
	}

	// The matrix a parent's transform is written to as computeWorld composes it, shared.
	static var aboveWorld:Null<Matrix3> = null;
	// The world matrix computeDrawnPosition is written to, shared.
	static var sharedWorld:Null<Matrix3> = null;

	static function scratchWorld():Matrix3 {
		if (sharedWorld == null)
			sharedWorld = new Matrix3();
		return sharedWorld;
	}

	// The box computeBounds grows, and the matrix of the node it starts at, shared.
	static var boundsScratch:Null<Aabb2d> = null;
	static var boundsWorld:Null<Matrix3> = null;

	// The world matrix of a child at each depth below the node computeBounds starts at, shared, created as a depth is first reached,
	// so computeBounds with an out doesn't allocate.
	static final levelWorlds:Array<Matrix3> = [];

	// Whether the node is drawn at its transform as it is, without interpolating from its last step: set as it is added to a tree and
	// by resetInterpolation, cleared once its steps are recorded or the walk places it.
	@:allow(helix.gyre)
	var snapped = true;

	// The node's transform before and after the last fixed step, 5 values each (position, rotation and scale), recorded by the steps'
	// records (SceneLayer.recordLayers); null until the first record.
	@:allow(helix.gyre)
	var steps:Null<Array<Float>> = null;

	// The walk's world matrix of the node as drawn, the 5 values it was computed from, and whether it is current: cleared as the node is
	// added to a tree or skipped while it isn't visible. Null and false until the walk places the node.
	@:allow(helix.gyre)
	var drawnWorld:Null<Matrix3> = null;
	@:allow(helix.gyre)
	var drawnValues:Null<Array<Float>> = null;
	@:allow(helix.gyre)
	var placed = false;

	// The opacity the node is drawn at this frame, its own multiplied by its parents', and its z index's sum with its parents': set by the
	// walk.
	@:allow(helix.gyre)
	var drawnOpacity = 1.;
	@:allow(helix.gyre)
	var drawnZ = 0;

	// The children's indices in the order they are drawn this frame, by their drawn y, for a node whose sortChildrenByY is set; null
	// until its first sort.
	@:allow(helix.gyre)
	var childOrder:Null<Array<Int>> = null;

	// Whether the node draws quads the walk collects: a sprite, a sprite batch, a shape or a text. Set by the kind's constructor.
	@:allow(helix.gyre)
	var drawsQuad = false;

	// The layer whose root the node is, set by the layer; null for any other node.
	@:allow(helix.gyre)
	var rootOf:Null<SceneLayer> = null;

	// The node's quads written into the quad batch, through the camera's view the walk computed: each kind that draws writes its own.

	@:allow(helix.gyre)
	function drawQuads(renderer:Renderer):Void {}

	// Whether a place in the node's local units is within what the node draws: each kind that draws tests its own. Called by
	// `SceneLayer2d.pick` alone, so an application without picking doesn't link the kinds' tests.

	@:allow(helix.gyre)
	function hits(x:Float, y:Float):Bool
		return false;

	// Grows a box in the layer by what the node and the visible nodes under it draw, the node's world matrix provided, the node depth
	// levels below the one computeBounds starts at. Returns whether they draw anything. A kind that draws adds its own bounds.
	function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = false;
		for (child in children) {
			if (!child.visible)
				continue;
			if (depth >= levelWorlds.length)
				levelWorlds.push(new Matrix3());
			var childWorld = levelWorlds[depth];
			if (child.addBounds(Matrix3.compose(child.transform.toMatrix(childWorld), world, childWorld), box, depth + 1))
				drawn = true;
		}
		return drawn;
	}

	// The mode the node runs in, `Pausable` or `Always`: its own, or the first one above it that isn't `Inherit`, or at the top of its
	// tree its layer's when that isn't `Inherit`, or `Pausable`.

	@:allow(helix.gyre)
	function effectiveProcessMode():ProcessMode {
		var node = this;
		while (true) {
			if (node.processMode != Inherit)
				return node.processMode;
			if (node.parent == null)
				break;
			node = node.parent;
		}
		var layer = node.rootOf;
		return layer != null && layer.processMode != Inherit ? layer.processMode : Pausable;
	}

	// Whether this node is above another, at any depth.
	function isAbove(node:Node2d):Bool {
		var above = node.parent;
		while (above != null) {
			if (above == this)
				return true;
			above = above.parent;
		}
		return false;
	}

	// Adds the nodes under this one that have the name, depth first.
	function collect(name:String, out:Array<Node2d>):Void
		for (child in children) {
			if (child.name == name)
				out.push(child);
			child.collect(name, out);
		}

	function set_opacity(value:Float):Float
		return opacity = value > 0 ? (value < 1 ? value : 1) : 0;

	// The first sortChildrenByY set links the sort by y.
	function set_sortChildrenByY(value:Bool):Bool {
		if (value)
			helix.gyre.renderer.YOrder2d.install();
		return sortChildrenByY = value;
	}

	// The first zIndex set links the sort by z.
	function set_zIndex(value:Int):Int {
		helix.gyre.renderer.ZOrder2d.install();
		return zIndex = value;
	}
}
