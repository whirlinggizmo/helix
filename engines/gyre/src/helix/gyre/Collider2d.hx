package helix.gyre;

import helix.gyre.collision.CollisionSteps;
import helix.gyre.collision.Colliders2d;
import helix.gyre.collision.WorldShape2d;

/** Represents a shape in a 2D layer that stops bodies (`Body2d`), or a trigger that they pass through.

	It isn't drawn: a sprite or a shape is added under it or beside it. Its shape's middle is at its node, and it moves, turns and is
	scaled with the node. It may be a child of any node, such as a moving one. A body doesn't meet a collider above it or under it in the
	tree.

	A solid collider that the application moves also moves the bodies standing on it, and pushes the bodies it moves into. One moved far in
	one step pushes every body on its way. To place it elsewhere at once, set `enabled` to false for a step.

	```haxe
	var floor = world.root.add(new Collider2d(Rectangle(400, 20)));
	floor.transform.position.set(200, 290);

	var coin = world.root.add(new Collider2d(Circle(8)));
	coin.solid = false;
	coin.onEnter = other -> if (other == player) coin.dispose();
	```

	A collider whose shape doesn't have a size, or whose place isn't a number, isn't tested. Whether it is drawn doesn't matter
	(`Node.visible`). */
@:allow(helix.gyre)
class Collider2d extends Node2d {
	/** Creates a collider.

		@param shape  The shape. */
	public function new(shape:ColliderShape2d) {
		super();
		this.shape = shape;
		serial = created++;
		Colliders2d.live.push(this);
		Colliders2d.synced = false;
	}

	/** Gets or sets the shape. */
	public var shape:ColliderShape2d;

	/** Gets or sets a value indicating whether bodies are stopped by the collider. True by default. When it is false the collider is a
		trigger, which bodies pass through. Bodies don't stop each other: on a `Body2d` it only states whether `Layer2d.castRay` meets
		it. */
	public var solid:Bool = true;

	/** Gets or sets a value indicating whether bodies are stopped only when landing on it from above. False by default.

		Above is the layer's, whatever the collider's turn: a body is stopped by a surface that faces up within 45 degrees. It passes
		through from any other side, and is stopped once it is wholly above. A `Layer2d.castRay` meets it alike. */
	public var oneWay:Bool = false;

	/** Gets or sets a value indicating whether the collider is tested. True by default. A body set false doesn't move. */
	public var enabled:Bool = true;

	/** Gets or sets the bits of the groups that the collider belongs to. 1 by default. */
	public var group:Int = 1;

	/** Gets or sets the bits of the groups that the collider meets. -1, every group, by default. Two colliders meet when each one's
		mask includes the other's group. A solid tile is of group 1, and meets every group. */
	public var mask:Int = -1;

	/** Gets or sets the function called in the fixed step in which another collider begins touching this one, or null.

		Touches are between a body and another collider: a solid, a trigger or a body. Two colliders that aren't bodies don't touch, and
		a tile doesn't either. A body touches a solid that it rests against, and a trigger or a body that it overlaps. A body that passes
		through a thin one in a step has touched it.

		It is called after every body has moved, and may dispose of, move or disable any collider, add others, or change the scene. Each
		of the two colliders' is called, unless that one is disposed. */
	public var onEnter:Null<Collider2d->Void> = null;

	/** Gets or sets the function called in the fixed step in which another collider stops touching this one, or null.

		A collider that is disposed, removed from the layer or disabled stops its touches: it is called in the next step, unless this
		collider is the one disposed. It isn't called as a scene ends. */
	public var onExit:Null<Collider2d->Void> = null;

	// The collision's steps replace the application's as it starts, in an application that names a collider.
	static function __init__():Void
		Application.installOnStart(CollisionSteps.install);

	// The count of colliders created, and the collider's place among them.
	static var created = 0;

	final serial:Int;
	// Whether it is a Body2d.
	var isBody = false;

	// The layer's colliders it is among, or null while it isn't in a layer or isn't tested.
	var colliders:Null<Colliders2d> = null;
	// The shape in the layer's units.
	final worldShape = new WorldShape2d();
	// The transforms of the node and the nodes above it that the shape was placed from, 5 values each, and their count; and the shape.
	final kept:Array<Float> = [];
	var keptCount = 0;
	var keptShape:Null<ColliderShape2d> = null;
	// The node's world matrix, and at the last fixed step, when there was one since the collider was among the layer's; and before the
	// step executing, whether it differed.
	var a = 1.;
	var b = 0.;
	var c = 0.;
	var d = 1.;
	var tx = 0.;
	var ty = 0.;
	var stepKnown = false;
	var stepA = 1.;
	var stepB = 0.;
	var stepC = 0.;
	var stepD = 1.;
	var stepTx = 0.;
	var stepTy = 0.;
	var moved = false;
	// How a place of the layer moved with it in the step executing: from its matrix before to its matrix now.
	var moveA = 1.;
	var moveB = 0.;
	var moveC = 0.;
	var moveD = 1.;
	var moveTx = 0.;
	var moveTy = 0.;

	// Its place in the grid (ColliderGrid2d): its index there or -1, the cells it is listed in, or that it is listed apart, and the last
	// query that found it.
	var gridIndex = -1;
	var gridWide = false;
	var gridQuery = 0;
	var cellLeft = 0;
	var cellTop = 0;
	var cellRight = 0;
	var cellBottom = 0;
}
