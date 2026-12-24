package helix.gyre;

import helix.gyre.collision.CollisionSteps;
import helix.gyre.collision.Colliders3d;
import helix.gyre.collision.Colliders3d.Steps3d;
import helix.gyre.collision.SolidMove3d;
import helix.gyre.collision.WorldShape3d;

/** Represents a shape in a 3D layer that stops bodies (`Body3d`), or a trigger that they pass through.

	It isn't drawn: a model is added under it or beside it. Its shape's middle is at its node, and it moves, turns and is scaled with the
	node: a box is turned, and a capsule tilted, as the node is. It may be a child of any node, such as a moving one or one following a
	bone (`Model3d.createBoneColliders`). A body doesn't meet a collider above it or under it in the tree.

	A solid collider that the application moves also moves the bodies standing on it, and pushes the bodies it moves into. One moved far in
	one step pushes every body on its way. To place it elsewhere at once, set `enabled` to false for a step.

	```haxe
	var floor = world.root.add(new Collider3d(new BoxShape(40, 1, 40)));
	floor.transform.position.set(0, -0.5, 0);

	var coin = world.root.add(new Collider3d(new SphereShape(0.5)));
	coin.isTrigger = true;
	coin.onEnter = other -> if (other == player) coin.dispose();
	```

	A collider whose shape doesn't have a size, or whose place isn't a number, isn't tested. Whether it is drawn doesn't matter
	(`Node.visible`). */
@:allow(helix.gyre)
class Collider3d extends Node3d {
	/** Creates a collider.

		@param shape  The shape. */
	public function new(shape:ColliderShape3d) {
		super();
		this.shape = shape;
		serial = created++;
		Colliders3d.live.push(this);
		Colliders3d.synced = false;
		SceneLayer.installSteps();
	}

	/** Gets or sets the shape, which other colliders may share. A body's is a `BodyShape3d`: a `MeshShape3d` set on a body throws. */
	public var shape(default, set):ColliderShape3d;

	function set_shape(value:ColliderShape3d):ColliderShape3d {
		if (isBody && value != null && !Std.isOfType(value, BodyShape3d))
			throw 'collider: a Body3d accepts a BodyShape3d (a sphere, a box or a capsule), not $value';
		return shape = value;
	}

	/** Gets or sets a value indicating whether the collider is a trigger, which bodies pass through. False by default: bodies are stopped
		by it. A trigger's touches are reported as a solid's (`onEnter`, `onExit`). Bodies don't stop each other: on a `Body3d` it only
		states whether `SceneLayer3d.castRay` passes through it. */
	public var isTrigger:Bool = false;

	/** Gets or sets a value indicating whether bodies are stopped only when landing on it from above. False by default.

		Above is the layer's +y, whatever the collider's turn: a body is stopped by a surface that faces up within 45 degrees, whatever
		the body's `Body3d.maxSlope`. It passes through from any other side, and is stopped once it is wholly above. A `SceneLayer3d.castRay`
		meets it alike. */
	public var oneWay:Bool = false;

	/** Gets or sets a value indicating whether the collider is tested. True by default. A body set false doesn't move. */
	public var enabled:Bool = true;

	/** Gets or sets the bits of the groups that the collider belongs to. 1 by default. */
	public var group:Int = 1;

	/** Gets or sets the bits of the groups that the collider meets. -1, every group, by default. Two colliders meet when each one's
		mask includes the other's group. */
	public var mask:Int = -1;

	/** Gets or sets the function called in the fixed step in which another collider begins touching this one, or null.

		Touches are between a body and another collider: a solid, a trigger or a body. Two colliders that aren't bodies don't touch. A
		body touches a solid that it rests against or that moves into it, and a trigger or a body that it overlaps. A body that passes
		through a thin one in a step has touched it.

		It is called after every body has moved, and may dispose of, move or disable any collider, add others, or change the scene. Each
		of the two colliders' is called, unless that one is disposed. */
	public var onEnter:Null<Collider3d->Void> = null;

	/** Gets or sets the function called in the fixed step in which another collider stops touching this one, or null.

		A collider that is disposed, removed from the layer or disabled stops its touches: it is called in the next step, unless this
		collider is the one disposed. It isn't called as a scene ends. */
	public var onExit:Null<Collider3d->Void> = null;

	// The 3D bodies' part of each fixed step, in an application that names a collider: the collision's steps replace the application's
	// as it starts.
	static function __init__():Void
		CollisionSteps.addPart(new Steps3d());

	// The count of colliders created, and the collider's place among them.
	static var created = 0;

	final serial:Int;
	// Whether it is a Body3d.
	var isBody = false;

	// The layer's colliders it is among, or null while it isn't in a layer or isn't tested.
	var colliders:Null<Colliders3d> = null;
	// The shape in the layer's units.
	final worldShape = new WorldShape3d();
	// The transforms of the node and the nodes above it that the shape was placed from, 10 values each, and their count; and the shape.
	final kept:Array<Float> = [];
	var keptCount = 0;
	var keptShape:Null<ColliderShape3d> = null;
	var keptChanges = 0;
	// What decides whether a solid stops a body, as last read by a step (Colliders3d.advance).
	var keptTrigger = false;
	var keptOneWay = false;
	var keptGroup = 0;
	var keptMask = 0;
	// The node's world matrix: its axes' columns and its translation.
	var xx = 1.;
	var xy = 0.;
	var xz = 0.;
	var yx = 0.;
	var yy = 1.;
	var yz = 0.;
	var zx = 0.;
	var zy = 0.;
	var zz = 1.;
	var tx = 0.;
	var ty = 0.;
	var tz = 0.;
	// The inverse of the axes' columns, by rows, for a mesh's shape (MeshShape3d), or null.
	var inverse:Null<Array<Float>> = null;
	// How the collider moved in the step executing, since the last step while it was among the layer's.
	final move = new SolidMove3d();

	// Its place in the grid (ColliderGrid3d): its index there or -1, the cells it is listed in, or that it is listed apart, and the last
	// query that found it.
	var gridIndex = -1;
	var gridWide = false;
	var gridQuery = 0;
	var cellLeft = 0;
	var cellBottom = 0;
	var cellBack = 0;
	var cellRight = 0;
	var cellTop = 0;
	var cellFront = 0;
}
