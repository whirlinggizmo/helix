package helix.gyre;

/** Represents a light shining in a cone from one place, such as a flashlight or a stage light.

	Its position is the node's, and its direction is the node's forward direction, which is set with `transform.lookAt`. The cone is
	full within `innerAngle` and fades to zero at `outerAngle`. The light dims with the square of the distance and fades to zero at its
	`range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity), by the falloff at
	the bounds' nearest point, and by the cone.

	With `castsShadows`, shadows are cast within the cone out to `range`, at the cost of one depth pass. */
class SpotLight3d extends Light3d {
	// The widest outer angle: just under a quarter turn, 89.9 degrees in radians, as helix-raylib clamps it.
	static inline final WIDEST = 1.5690509975429023;

	/** Creates a white light at an intensity of 1, reaching 10 world units, pointing down, its cone full to π/6 and fading out at
		π/4. */
	public function new() {
		super(3);
		// A quarter turn about x, from facing -z to facing -y.
		var half = Math.sqrt(.5);
		transform.rotation.set(-half, 0, 0, half);
	}

	/** Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the
		range isn't lit by the light. */
	public var range(default, set):Float = 10;

	/** Gets or sets the angle from the cone's middle within which the light is full, in radians, from 0 to `outerAngle`, clamped. π/6
		by default. */
	public var innerAngle(default, set):Float = Math.PI / 6;

	/** Gets or sets the angle from the cone's middle at which the light fades to zero, in radians, from 0 to just under π/2, clamped.
		π/4 by default. */
	public var outerAngle(default, set):Float = Math.PI / 4;

	// The range clamped to more than 0: a ten-thousandth of a unit at least.
	function set_range(value:Float):Float
		return range = value > 1e-4 ? value : 1e-4;

	function set_innerAngle(value:Float):Float
		return innerAngle = value > 0 ? (value < outerAngle ? value : outerAngle) : 0;

	// The inner angle follows a narrower outer angle.
	function set_outerAngle(value:Float):Float {
		outerAngle = value > 0 ? (value < WIDEST ? value : WIDEST) : 0;
		if (innerAngle > outerAngle)
			innerAngle = outerAngle;
		return outerAngle;
	}
}
