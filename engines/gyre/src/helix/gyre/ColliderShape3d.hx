package helix.gyre;

/** Specifies the shape of a `Collider3d`, its middle at the collider's node. It is in the node's units, so the node's scale applies. */
enum ColliderShape3d {
	/** A sphere.

		@param radius  The radius. Under a scale that differs between the node's axes, the largest one applies, and the sphere stays a
			sphere. */
	Sphere(radius:Float);

	/** A box.

		@param width  The width, along the node's x.
		@param height  The height, along the node's y.
		@param depth  The depth, along the node's z. */
	Box(width:Float, height:Float, depth:Float);

	/** A capsule: a cylinder with a half sphere at each end, upright along the node's y.

		@param radius  The radius. Under a scale that differs between the node's x and z, the larger one applies.
		@param height  The height from end to end, the half spheres included, scaled by the node's y. A height below twice the radius
			is a sphere. */
	Capsule(radius:Float, height:Float);
}
