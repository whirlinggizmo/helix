package helix.gyre;

/** Specifies the shape of a `Collider2d`, its middle at the collider's node. It is in the node's units, so the node's scale applies. */
enum ColliderShape2d {
	/** A circle.

		@param radius  The radius. Under a scale that differs across and down, the larger one applies, and the circle stays a circle. */
	Circle(radius:Float);

	/** A rectangle.

		@param width  The width.
		@param height  The height. */
	Rectangle(width:Float, height:Float);
}
