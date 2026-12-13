package helix.gyre;

/** Represents a sphere, the shape of a `Collider3d` or a `Body3d`.

	```haxe
	var coin = world.root.add(new Collider3d(new SphereShape(0.5)));
	```

	Under a scale that differs between the node's axes, the largest one applies, and the sphere stays a sphere. */
class SphereShape extends BodyShape3d {
	/** Creates a sphere.

		@param radius  The radius. */
	public function new(radius:Float) {
		super();
		this.radius = radius;
	}

	/** Gets or sets the radius. The colliders using the shape follow a change. */
	public var radius(default, set):Float;

	function set_radius(value:Float):Float {
		changes++;
		return radius = value;
	}

	function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void
		collider.worldShape.placeSphere(collider.tx, collider.ty, collider.tz, radius * Math.max(lx, Math.max(ly, lz)));
}
