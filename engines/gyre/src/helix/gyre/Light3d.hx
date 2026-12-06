package helix.gyre;

/** Represents a light placed in a scene: a `DirectionalLight3d`, a `PointLight3d` or a `SpotLight3d`. Each draw is lit by the 8 lights
	reaching it most. A `HemisphereLight` isn't one of them: it is summed into every lit draw beside them.

	4 lights of any kind cast shadows at most, the first 4 in the scene's tree order with `castsShadows` set. A fifth light with
	`castsShadows` set is logged once and drawn without shadows. */
extern class Light3d extends Node3d {
	// Created as one of its kinds.
	@:allow(helix.gyre)
	private function new();

	/** Gets or sets the light's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light is drawn at its own color:
		under a point or spot light, 1 world unit away, and within a spot light's inner cone. */
	var intensity:Float;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Each kind states where its shadows are
		cast and what they cost. */
	var castsShadows:Bool;
}
