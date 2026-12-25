package helix.gyre;

/** Represents a light shining every way from one place, such as a lamp or a torch.

	Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`.
	Many lamps are drawn faster with a short `range` on each, as a surface is lit by the lamps it is within range of.

	With `castsShadows`, shadows are cast every way out to `range`, rendered as six faces, at about six times a directional light's
	cost. */
class PointLight3d extends Light3d {
	/** Creates a white light at an intensity of 1, reaching 10 world units. */
	public function new() {
		super(2);
	}

	/** Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A surface past the
		range isn't lit by the light. */
	public var range(default, set):Float = 10;

	// The range clamped to more than 0: a ten-thousandth of a unit at least.
	function set_range(value:Float):Float
		return range = value > 1e-4 ? value : 1e-4;
}
