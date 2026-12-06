package helix.gyre;

/** Represents a soft light from all around: a sky color from above and a ground color from below, blended by a surface's normal.

	Its position and rotation are ignored. Every hemisphere light in the scene is summed into every lit draw, in addition to the 8 lights
	that reach each draw most. */
extern class HemisphereLight extends Node3d {
	/** Creates a light at an intensity of 0.3, its sky color a pale blue and its ground color a dark brown. */
	function new();

	/** Gets or sets the color from above, `0xAARRGGBB`. */
	var skyColor:Int;

	/** Gets or sets the color from below, `0xAARRGGBB`. */
	var groundColor:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 0.3 by default. */
	var intensity:Float;
}
