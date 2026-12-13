package helix.gyre;

/** Represents a capsule, the shape of a `Collider3d` or a `Body3d`: a cylinder with a half sphere at each end, upright along the node's y.

	```haxe
	var player = world.root.add(new Body3d(new CapsuleShape3d(0.4, 1.8)));
	```

	A collider's capsule tilts with its node. A body's stays upright. */
class CapsuleShape3d extends BodyShape3d {
	/** Creates a capsule.

		@param radius  The radius. Under a scale that differs between the node's x and z, the larger one applies.
		@param height  The height from end to end, the half spheres included, scaled by the node's y. A height below twice the radius
			is a sphere. */
	public function new(radius:Float, height:Float) {
		super();
		this.radius = radius;
		this.height = height;
	}

	/** Gets or sets the radius. The colliders using the shape follow a change. */
	public var radius(default, set):Float;

	/** Gets or sets the height from end to end, the half spheres included. The colliders using the shape follow a change. */
	public var height(default, set):Float;

	function set_radius(value:Float):Float {
		changes++;
		return radius = value;
	}

	function set_height(value:Float):Float {
		changes++;
		return height = value;
	}

	function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void {
		var placed = collider.worldShape;
		var x = collider.tx, y = collider.ty, z = collider.tz;
		var round = radius * Math.max(lx, lz);
		var half = height * ly / 2 - round;
		if (!(radius > 0 && height > 0 && ly > 0))
			placed.valid = false;
		else if (half <= 0)
			placed.placeSphere(x, y, z, round);
		else if (collider.isBody)
			placed.placeCapsule(x, y, z, 0, half, 0, round);
		else
			placed.placeCapsule(x, y, z, collider.yx / ly * half, collider.yy / ly * half, collider.yz / ly * half, round);
	}
}
