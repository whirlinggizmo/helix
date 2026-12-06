package helix.gyre;

/** Represents a light shining in a cone from one place, such as a flashlight or a stage light.

	Its position is the node's, and its direction is the node's forward direction, which is set with `transform.lookAt`. The cone is
	full within `innerAngle` and fades to zero at `outerAngle`. The light dims with the square of the distance and fades to zero at its
	`range`. Each draw is lit by the 8 lights reaching its bounds most, scored by brightness (color times intensity), by the falloff at
	the bounds' nearest point, and by the cone. */
extern class SpotLight3d extends Node3d {
	/** Creates a white light at an intensity of 1, reaching 10 world units, pointing down, its cone full to π/6 and fading out at
		π/4. */
	function new();

	/** Gets or sets the light's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light 1 world unit away within
		the inner cone is drawn at its own color. */
	var intensity:Float;

	/** Gets or sets how far the light reaches, in world units, more than 0, clamped. 10 by default. A draw whose bounds lie past the
		range isn't lit by the light. */
	var range:Float;

	/** Gets or sets the angle from the cone's middle within which the light is full, in radians, from 0 to `outerAngle`, clamped. π/6
		by default. */
	var innerAngle:Float;

	/** Gets or sets the angle from the cone's middle at which the light fades to zero, in radians, from 0 to just under π/2, clamped.
		π/4 by default. */
	var outerAngle:Float;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Shadows are cast within the cone out to
		`range`, at the cost of one depth pass.

		4 lights of any kind cast shadows at most, the first 4 in the scene's tree order. A fifth light with `castsShadows` set is
		logged once and drawn without shadows. */
	var castsShadows:Bool;
}
