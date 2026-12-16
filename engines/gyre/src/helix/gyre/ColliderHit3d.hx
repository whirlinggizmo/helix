package helix.gyre;

import helix.math.Vector3;

/** Represents where a ray meets a solid collider (`SceneLayer3d.castRay`): the collider, the place, the surface's normal there and how far
	along the ray. */
class ColliderHit3d {
	/** Creates a hit at the origin. */
	public function new() {}

	/** Gets or sets the collider met. */
	public var collider:Null<Collider3d> = null;

	/** Gets the place, in world units, set in place. */
	public final point = new Vector3();

	/** Gets the surface's normal at the place, which points out of the surface and has a length of 1, set in place. A floor's is 0, 1,
		0. */
	public final normal = new Vector3();

	/** Gets or sets the distance from the ray's origin, in world units. */
	public var distance:Float = 0;
}
