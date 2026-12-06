package helix.gyre;

/** Represents a light shining every way from one place, such as a lamp or a torch.

	Its position is the node's. Its rotation is ignored. The light dims with the square of the distance and fades to zero at its `range`.
	Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity) and by the falloff at the
	bounds' nearest point. A short `range` on each of many lamps lights each draw by the lamps near it. */
extern class PointLight3d extends Node3d {
	/** Creates a white light at an intensity of 1, reaching 10 world units. */
	function new();

	/** Gets or sets the light's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light 1 world unit away is
		drawn at its own color. */
	var intensity:Float;

	/** Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the
		range isn't lit by the light. */
	var range:Float;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Shadows are cast every way out to
		`range`, rendered as six faces, at about six times a directional light's cost.

		4 lights of any kind cast shadows at most, the first 4 in the scene's tree order. A fifth light with `castsShadows` set is
		logged once and drawn without shadows. */
	var castsShadows:Bool;
}
