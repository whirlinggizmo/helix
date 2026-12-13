package helix.gyre;

/** Represents a rectangle, the shape of a `Collider2d` or a `Body2d`.

	```haxe
	var floor = world.root.add(new Collider2d(new RectangleShape(400, 20)));
	```

	A collider's rectangle turns with its node. A body's stays upright. */
class RectangleShape extends ColliderShape2d {
	/** Creates a rectangle.

		@param width  The width.
		@param height  The height. */
	public function new(width:Float, height:Float) {
		super();
		this.width = width;
		this.height = height;
	}

	/** Gets or sets the width. The colliders using the shape follow a change. */
	public var width(default, set):Float;

	/** Gets or sets the height. The colliders using the shape follow a change. */
	public var height(default, set):Float;

	function set_width(value:Float):Float {
		changes++;
		return width = value;
	}

	function set_height(value:Float):Float {
		changes++;
		return height = value;
	}

	function place(collider:Collider2d):Void {
		var a = collider.a, b = collider.b, c = collider.c, d = collider.d;
		var placed = collider.worldShape;
		if (!(width > 0 && height > 0))
			placed.valid = false;
		else if (collider.isBody)
			placed.placeRectangle(collider.tx, collider.ty, width / 2 * Math.sqrt(a * a + b * b), 0, 0, height / 2 * Math.sqrt(c * c + d * d));
		else
			placed.placeRectangle(collider.tx, collider.ty, a * width / 2, b * width / 2, c * height / 2, d * height / 2);
	}
}
