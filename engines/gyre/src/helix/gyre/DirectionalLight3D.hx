package helix.gyre;

/** Represents a light from far away in one direction, as the sun's.

	Its direction is the node's forward direction, which is set with `transform.lookAt`. In a scene without any light, surfaces are
	drawn as if lit by a default sun from above and behind the camera, so a model isn't drawn black. */
extern class DirectionalLight3D extends Node3D {
	/** Creates a white light at an intensity of 1, pointing down. */
	function new();

	/** Gets or sets the light's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 1 by default, at which a surface facing the light is drawn at its own
		color. */
	var intensity:Float;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Shadows are cast in a square around
		the camera's target, `shadowDistance` wide. */
	var castsShadows:Bool;

	/** Gets or sets the width of the square around the camera's target in which shadows are cast, in world units. 30 by default. */
	var shadowDistance:Float;
}
