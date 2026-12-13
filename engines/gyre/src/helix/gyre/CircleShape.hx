package helix.gyre;

/** Represents a circle, the shape of a `Collider2d` or a `Body2d`.

	```haxe
	var coin = world.root.add(new Collider2d(new CircleShape(8)));
	```

	Under a scale that differs across and down, the larger one applies, and the circle stays a circle. */
class CircleShape extends ColliderShape2d {
	/** Creates a circle.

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

	function place(collider:Collider2d):Void {
		var a = collider.a, b = collider.b, c = collider.c, d = collider.d;
		collider.worldShape.placeCircle(collider.tx, collider.ty, radius * Math.sqrt(Math.max(a * a + b * b, c * c + d * d)));
	}
}
