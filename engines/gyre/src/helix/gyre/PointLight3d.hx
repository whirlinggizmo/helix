package helix.gyre;

/** Represents a light shining every way from one place, such as a lamp or a torch.

	Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`.
	Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity) and by the falloff at the
	bounds' nearest point. A short `range` on each of many lamps lights each draw by the lamps near it.

	With `castsShadows`, shadows are cast every way out to `range`, rendered as six faces, at about six times a directional light's
	cost. */
class PointLight3d extends Light3d {
	/** Creates a white light at an intensity of 1, reaching 10 world units. */
	public function new() {
		super(2);
	}

	/** Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the
		range isn't lit by the light. */
	public var range(default, set):Float = 10;

	// The range clamped to more than 0: a ten-thousandth of a unit at least.
	function set_range(value:Float):Float
		return range = value > 1e-4 ? value : 1e-4;
}
