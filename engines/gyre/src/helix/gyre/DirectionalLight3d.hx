package helix.gyre;

/** Represents a light from far away in one direction, such as the sun.

	Its direction is the node's forward direction, which is set with `transform.lookAt`. A directional light reaches every draw, and each
	draw is lit by the 8 lights reaching it most. In a scene without any light, surfaces are drawn as if lit by a default sun from above
	and behind the camera, so a model isn't drawn black.

	With `castsShadows`, shadows are cast in a square around the camera's target, `shadowDistance` wide, at the cost of one depth pass. */
extern class DirectionalLight3d extends Light3d {
	/** Creates a white light at an intensity of 1, pointing down. */
	function new();

	/** Gets or sets the width of the square around the camera's target in which shadows are cast, in world units. 30 by default. */
	var shadowDistance:Float;
}
