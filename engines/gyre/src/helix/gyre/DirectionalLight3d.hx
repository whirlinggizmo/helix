package helix.gyre;

/** Represents a light from far away in one direction, such as the sun.

	Its direction is the node's forward direction, which is set with `transform.lookAt`. A directional light reaches every draw, and each
	draw is lit by the 8 lights reaching it most.

	In a scene without any visible light, surfaces are lit by a default sun, white from above and behind the camera, and a dim gray
	ambient, so a model isn't drawn black and its faces turned away from the sun are dark but readable. A scene with a light of its own,
	`HemisphereLight` included, is lit by its own lights alone, and a scene is darkened by a light at an intensity of 0.

	With `castsShadows`, shadows are cast in a square around the camera's target, `shadowDistance` wide, at the cost of one depth pass. */
class DirectionalLight3d extends Light3d {
	/** Creates a white light at an intensity of 1, pointing down. */
	public function new() {
		super(1);
		// A quarter turn about x, from facing -z to facing -y.
		var half = Math.sqrt(.5);
		transform.rotation.set(-half, 0, 0, half);
	}

	/** Gets or sets the width of the square around the camera's target in which shadows are cast, in world units. 30 by default. */
	public var shadowDistance:Float = 30;
}
