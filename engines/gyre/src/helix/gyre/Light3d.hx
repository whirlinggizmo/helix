package helix.gyre;

import helix.gyre.renderer.SceneLights;

/** Represents a light placed in a layer: a `DirectionalLight3d`, a `PointLight3d` or a `SpotLight3d`. It lights the layer's nodes
	alone. A surface is lit by every light that reaches it.

	A light that isn't visible, or is under a node that isn't, doesn't light anything. A light moved in fixed steps lights from its
	place drawn between its last two steps.

	4 lights of any kind cast shadows in a layer at most, the first 4 in the layer's tree order with `castsShadows` set. A fifth light
	with `castsShadows` set is logged once and drawn without shadows. The layers of a scene share 24 shadow maps, a point light's six
	and another light's one, and a light whose maps don't fit after the earlier layers' is logged once and drawn without shadows. */
class Light3d extends Node3d {
	// Created as one of its kinds, which installs the lights' collection.
	@:allow(helix.gyre)
	private function new(kind:Int) {
		super();
		SceneLights.install();
		lightKind = kind;
	}

	/** Gets or sets the light's color, `0xAARRGGBB`. White by default. Its alpha is ignored. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the light's intensity, 0 or more, clamped. 1 by default. At 1, a surface facing the light is drawn at its own color:
		under a point or spot light, 1 world unit away, and within a spot light's inner cone. */
	public var intensity(default, set):Float = 1;

	/** Gets or sets the intensity of the light's reflections on shiny surfaces, 0 or more, clamped. 1 by default. At 0, the light is
		drawn faster, and a metal isn't lit by it, as a metal only reflects. */
	public var specularIntensity(default, set):Float = 1;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Each kind states where its shadows are
		cast and what they cost.

		The shadows are cast by the models' opaque surfaces and fall on the lit surfaces, blended ones included. A surface blended by
		`Alpha` or `Add`, and a `Sprite3d`, doesn't cast. */
	public var castsShadows(default, set):Bool = false;

	function set_intensity(value:Float):Float
		return intensity = value > 0 ? value : 0;

	function set_specularIntensity(value:Float):Float
		return specularIntensity = value > 0 ? value : 0;

	// The shadows are installed by the first light set to cast them.
	function set_castsShadows(value:Bool):Bool {
		if (value)
			helix.gyre.renderer.ShadowPasses.install();
		return castsShadows = value;
	}
}
