package helix.gyre;

/** Represents a soft light from all around: a sky color from above and a ground color from below, blended by a surface's normal.

	Its position and rotation are ignored. */
extern class HemisphereLight3D extends Node3D {
	/** Creates a light, its sky color a pale blue and its ground color a dark brown, at an intensity of 0.3. */
	function new();

	/** Gets or sets the color from above, `0xAARRGGBB`. */
	var skyColor:Int;

	/** Gets or sets the color from below, `0xAARRGGBB`. */
	var groundColor:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 0.3 by default. */
	var intensity:Float;
}
