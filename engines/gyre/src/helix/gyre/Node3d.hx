package helix.gyre;

import helix.geometry.Aabb3d;
import helix.gyre.renderer.SceneWalk;
import helix.math.Matrix4;
import helix.math.Transform3d;
import helix.math.Vector3;

/** Represents a place in a scene's 3D tree: a transform relative to its parent, and the 3D nodes under it.

	A node is drawn while it is under a layer's `root` (`SceneLayer3d.root`) and visible. Its world transform is its own transform applied after its parent's
	world transform.

	A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any
	frame rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and
	the `computeDrawn` ones where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is
	drawn at its new place without passing through the places between. */
class Node3d extends Node {
	/** Creates an empty node at the origin, with an identity transform. */
	public function new() {
		super();
	}

	/** Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place
		(`node.transform.position.set(0, 1, 0)`). */
	public var transform(default, null):Transform3d = new Transform3d();

	/** Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed
		elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too. */
	public function resetInterpolation():Void {
		if (!refused("resetInterpolation"))
			snapped = true;
	}

	/** Gets or sets the node's process mode: whether the animations and particles of the node and the nodes under it stop while the
		scene is paused. `Inherit` by default.

		A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`SceneLayer.processMode`), so a tree left at
		`Inherit` stops as a whole. `Always` is set on a node that runs while the scene is paused, such as a pause menu's 3D preview. */
	public var processMode:ProcessMode = Inherit;

	/** Gets or sets a value indicating whether `SceneLayer3d.pick` and `SceneLayer3d.pickRay` can return the node and the nodes under it. True by
		default. A node set false and the nodes under it are drawn, and the nearest node behind them is returned instead. */
	public var pickable:Bool = true;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	public var parent(default, null):Node3d = null;

	/** Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add`
		and `remove`. */
	public var children(default, null):Array<Node3d> = [];

	/** Adds a node under this one. A node that already has a parent is removed from that parent first.

		@param child  The node to add.
		@return  The child, so that a node is created, added and assigned in one line. */
	public function add<T:Node3d>(child:T):T {
		if (refused("add") || child.refused("add"))
			return child;
		if ((child : Node3d) == this || child.isAbove(this))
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
	public function remove(child:Node3d):Void {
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
	public function findChild(name:String):Node3d {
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
	public function findChildren(name:String, ?out:Array<Node3d>):Array<Node3d> {
		if (out == null)
			out = [];
		else
			out.resize(0);
		if (!refused("findChildren"))
			collect(name, out);
		return out;
	}

	/** Computes the node's world transform as a matrix.

		It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.

		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix. */
	public function computeWorld(?out:Matrix4):Matrix4 {
		out = transform.toMatrix(out);
		var above = parent;
		if (above != null) {
			if (aboveWorld == null)
				aboveWorld = new Matrix4();
			while (above != null) {
				Matrix4.compose(out, above.transform.toMatrix(aboveWorld), out);
				above = above.parent;
			}
		}
		return out;
	}

	/** Computes the node's position in the world, as the simulation sets it. See `computeDrawnPosition` for reading where the node is
		drawn this frame.

		The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in world units. */
	public function computeWorldPosition(?out:Vector3):Vector3 {
		var position = transform.position;
		out = out == null ? new Vector3(position.x, position.y, position.z) : out.set(position.x, position.y, position.z);
		var above = parent;
		while (above != null) {
			above.transform.transformPoint(out.x, out.y, out.z, out);
			above = above.parent;
		}
		return out;
	}

	/** Computes where the node is drawn this frame, in the world. See `computeWorldPosition` for reading the position the simulation
		sets.

		A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world
		position. Code in `update` that places something on the drawn node reads it: a camera, a UI marker, an effect.

		The steps are recorded from the first call, so until the next step the drawn position is the world position.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in world units. */
	public function computeDrawnPosition(?out:Vector3):Vector3 {
		SceneWalk.install();
		var world = SceneWalk.drawnWorld(this, SceneWalk.fraction, scratchWorld());
		return out == null ? new Vector3(world.m12, world.m13, world.m14) : out.set(world.m12, world.m13, world.m14);
	}

	/** Computes a direction in the node's local space as a direction in the world, as the simulation sets the transforms. See
		`computeDrawnDirection` for reading the direction as drawn this frame.

		The direction is rotated and scaled by the node's and its parents' transforms, then normalized. `(0, 0, -1)` is the node's
		forward. Simulation code reads it.

		@param x  The direction's x, in the node's local space.
		@param y  The direction's y.
		@param z  The direction's z.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The direction, of length 1, or 0 for a direction of length 0. */
	public function computeWorldDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3 {
		var direction = computeWorld(scratchWorld()).transformDirection(x, y, z, out);
		return direction.normalize(direction);
	}

	/** Computes a direction in the node's local space as a direction in the world, as the node is drawn this frame. See
		`computeWorldDirection` for reading the direction the simulation sets.

		A node turned in fixed steps, or a node under one, is drawn between its last two steps. Code in `update` that aims something
		along the drawn node reads it: a camera, an effect.

		@param x  The direction's x, in the node's local space.
		@param y  The direction's y.
		@param z  The direction's z.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The direction, of length 1, or 0 for a direction of length 0. */
	public function computeDrawnDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3 {
		SceneWalk.install();
		var direction = SceneWalk.drawnWorld(this, SceneWalk.fraction, scratchWorld()).transformDirection(x, y, z, out);
		return direction.normalize(direction);
	}

	/** Computes the box in the world that contains everything drawn by the node and the nodes under it.

		It is computed from the transforms as they are set, not as they are drawn between two fixed steps. A sprite's box is the one
		around the sphere the sprite reaches in any facing.

		@param out  Optional. The box written to. Created when omitted.
		@return  The box, or null when they don't draw anything. In that case the out is unchanged. */
	public function computeBounds(?out:Aabb3d):Aabb3d {
		if (boundsScratch == null) {
			boundsScratch = new Aabb3d();
			boundsWorld = new Matrix4();
		}
		var box = boundsScratch.makeEmpty();
		if (!visible || !addBounds(computeWorld(boundsWorld), box, 0))
			return null;
		return out == null ? new Aabb3d().copyFrom(box) : out.copyFrom(box);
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

	// The matrix a parent's transform is written to as computeWorld composes it, and the box computeBounds grows, shared.
	static var aboveWorld:Null<Matrix4> = null;
	// The world matrix the computations of a position or a direction are written to, shared.
	static var sharedWorld:Null<Matrix4> = null;

	static function scratchWorld():Matrix4 {
		if (sharedWorld == null)
			sharedWorld = new Matrix4();
		return sharedWorld;
	}

	static var boundsScratch:Null<Aabb3d> = null;
	static var boundsWorld:Null<Matrix4> = null;

	// Whether the node is drawn at its transform as it is, without interpolating from its last step: set as it is added to a tree and
	// by resetInterpolation, cleared once its steps are recorded, before or after a step, or the walk places it. A node whose steps aren't recorded
	// is drawn as it is too. The fields below don't have initial values, so an application that doesn't read a drawn place doesn't
	// set them as each node is created.
	@:allow(helix.gyre)
	var snapped:Bool;

	// The node's transform before and after the last fixed step, 10 values each (position, rotation and scale), recorded by the walk's
	// steps (SceneLayer.recordLayers) once a node's drawn place is read; null until then.
	@:allow(helix.gyre)
	var steps:Null<Array<Float>>;

	// The walk's world matrix of the node as drawn, the 10 values it was computed from, and whether it is current: cleared as the node is
	// added to a tree or skipped while it isn't visible. Null and false until the walk places the node.
	@:allow(helix.gyre)
	var drawnWorld:Null<Matrix4>;
	@:allow(helix.gyre)
	var drawnValues:Null<Array<Float>>;
	@:allow(helix.gyre)
	var placed:Bool;

	// Whether the node draws parts the walk collects: a model. Set by the kind's constructor.
	@:allow(helix.gyre)
	var drawsMeshes:Bool;

	// Whether the node is a sprite the walk collects. Set by the kind's constructor. It doesn't have an initial value, as lightKind.
	@:allow(helix.gyre)
	var drawsSprite:Bool;

	// Whether the node is a particle emitter the walk collects. Set by the kind's constructor. It doesn't have an initial value, as
	// lightKind.
	@:allow(helix.gyre)
	var drawsEmitter:Bool;

	// Whether the node is a trail the walk collects. Set by the kind's constructor. It doesn't have an initial value, as lightKind.
	@:allow(helix.gyre)
	var drawsTrail:Bool;

	// Whether the node is a decal the walk collects. Set by the kind's constructor. It doesn't have an initial value, as lightKind.
	@:allow(helix.gyre)
	var drawsDecal:Bool;

	// The kind of light the node is, which the walk collects: 1 directional, 2 point, 3 spot, 4 hemisphere (SceneLights' kinds), and
	// not a light otherwise. Set by the kind's constructor. Read as more than 0, as it doesn't have an initial value.
	@:allow(helix.gyre)
	var lightKind:Int;

	// Tests the node at its drawn world matrix against the ray Pick3d tests. A model and a sprite override it. Called by
	// Pick3d alone, so an application without picking doesn't link it.

	@:allow(helix.gyre)
	function testRay(world:Matrix4):Void {}

	// Grows a box in the world by what the node and the visible nodes under it draw, the node's world matrix provided, the node depth
	// levels below the one computeBounds starts at. Returns whether they draw anything. A kind that draws adds its own bounds.
	function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		var drawn = false;
		for (child in children) {
			if (!child.visible)
				continue;
			if (depth >= levelWorlds.length)
				levelWorlds.push(new Matrix4());
			var childWorld = levelWorlds[depth];
			if (child.addBounds(Matrix4.compose(child.transform.toMatrix(childWorld), world, childWorld), box, depth + 1))
				drawn = true;
		}
		return drawn;
	}

	// The world matrix of a child at each depth below the node computeBounds starts at, shared, created as a depth is first reached,
	// so computeBounds with an out doesn't allocate.
	static final levelWorlds:Array<Matrix4> = [];

	// The layer whose root the node is, set by the layer; null for any other node. It doesn't have an initial value, as lightKind.
	@:allow(helix.gyre)
	var rootOf:Null<SceneLayer>;

	// The mode the node runs in, `Pausable` or `Always`: its own, or the first one above it that isn't `Inherit`, or at the top of its
	// tree its layer's when that isn't `Inherit`, or `Pausable`. The drawing step's animations and emitters follow it.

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

	// What the node adds to what decides its layer's programs (SceneShaders), shown while it and those above it are visible: a casting light, a
	// decal or a light volume overrides it. It and needShaders are linked by Scene.compileShaders alone, each kind's with the kind.

	@:allow(helix.gyre)
	function countNeeds(need:helix.gyre.renderer.LayerNeeds, shown:Bool):Void {}

	// The programs the node is drawn through, visible or not, created: a kind that is drawn overrides it.

	@:allow(helix.gyre)
	function needShaders(renderer:helix.gyre.renderer.Renderer, need:helix.gyre.renderer.LayerNeeds):Void {}

	// Whether the node is in one of a scene's layers: the top of its tree is the root of a layer in the scene.

	@:allow(helix.gyre)
	function inScene(scene:Scene):Bool {
		var node = this;
		while (node.parent != null)
			node = node.parent;
		var layer = node.rootOf;
		return layer != null && layer.scene == scene;
	}

	// Whether this node is above another, at any depth.
	function isAbove(node:Node3d):Bool {
		var above = node.parent;
		while (above != null) {
			if (above == this)
				return true;
			above = above.parent;
		}
		return false;
	}

	// Adds the nodes under this one that have the name, depth first.
	function collect(name:String, out:Array<Node3d>):Void
		for (child in children) {
			if (child.name == name)
				out.push(child);
			child.collect(name, out);
		}
}
