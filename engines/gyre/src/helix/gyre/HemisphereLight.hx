package helix.gyre;

import helix.gyre.renderer.SceneLights;

/** Represents a soft light from all around: a sky color from above and a ground color from below, blended by a surface's normal.

	Its position and rotation are ignored. Every hemisphere light in a layer is summed into every lit draw of the layer, in addition to the
	8 lights that reach each draw most. A hemisphere light that isn't visible, or is under a node that isn't, isn't summed.

	A layer without any visible light is lit by a default sun and a dim gray ambient (`DirectionalLight3d`), which a hemisphere light
	replaces: a layer lit by a hemisphere light alone isn't lit by the default sun. */
class HemisphereLight extends Node3d {
	/** Creates a light at an intensity of 0.3, its sky color a pale blue and its ground color a dark brown. */
	public function new() {
		super();
		SceneLights.install();
		lightKind = 4;
	}

	/** Gets or sets the color from above, `0xAARRGGBB`. Its alpha is ignored. */
	public var skyColor:Int = 0xffb4d2f0;

	/** Gets or sets the color from below, `0xAARRGGBB`. Its alpha is ignored. */
	public var groundColor:Int = 0xff4b3a2a;

	/** Gets or sets the light's intensity, 0 or more, clamped. 0.3 by default. */
	public var intensity(default, set):Float = .3;

	function set_intensity(value:Float):Float
		return intensity = value > 0 ? value : 0;
}
