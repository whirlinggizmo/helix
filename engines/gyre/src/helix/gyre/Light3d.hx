package helix.gyre;

import helix.gyre.renderer.SceneLights;

/** Represents a light placed in a layer: a `DirectionalLight3d`, a `PointLight3d` or a `SpotLight3d`. It lights the layer's nodes
	alone. A surface is lit by every light that reaches it, and a layer may have hundreds: what costs is how many reach each place.

	A light that isn't visible, or is under a node that isn't, doesn't light anything. A light moved in fixed steps lights from its
	place drawn between its last two steps.

	16 lights of any kind cast shadows in a layer at most, the first 16 in the layer's tree order with `castsShadows` set, and the layers of
	a scene share 32. A light past them is logged once and drawn without shadows. A place in the shadows of more than 8 of them is
	darkened by the 8 that light it most. */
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
		under a point or spot light, 1 world unit away, and within a spot light's inner cone. A light measured in candelas, as a glTF file's, has its
		candelas over π. */
	public var intensity(default, set):Float = 1;

	/** Gets or sets the intensity of the light's reflections on shiny surfaces, 0 or more, clamped. 1 by default. At 0, the light is
		drawn faster, and a metal isn't lit by it, as a metal only reflects. */
	public var specularIntensity(default, set):Float = 1;

	/** Gets or sets the light layers the light lights, a bit for each of 32. Every one by default. A model is lit when one of its
		`Model3d.lightLayers` is among them. A light leaves out the models of the second layer, 2, with a mask of `~2`. */
	public var lightMask:Int = -1;

	/** Gets or sets a value indicating whether shadows are cast by the light. False by default. Each kind states where its shadows are
		cast and what they cost.

		The shadows are cast by the models' opaque surfaces and fall on the lit surfaces, blended ones included. A surface blended by
		`Alpha` or `Add`, and a `Sprite3d`, doesn't cast. */
	public var castsShadows(default, set):Bool = false;

	/** Gets or sets how dark the light's shadows are, from 0 to 1, clamped. 1 by default: the light doesn't reach what it is hidden from.
		At 0, its shadows aren't drawn. Moved over a fraction of a second, it fades the shadows of a light in or out. */
	public var shadowStrength(default, set):Float = 1;

	/** Gets or sets a value indicating whether a light volume's bake includes the light, which then doesn't light what is inside the volume
		itself. False by default. A directional light, and one with a `lightMask`, isn't baked. See `LightVolume3d`. */
	public var baked:Bool = false;

	// The light volumes whose last bakes include the light (LightVolumes), null until the first.
	@:allow(helix.gyre)
	var volumes:Null<Array<LightVolume3d>>;

	function set_shadowStrength(value:Float):Float
		return shadowStrength = value > 0 ? value < 1 ? value : 1 : 0;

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

	override function countNeeds(need:helix.gyre.renderer.LayerNeeds, shown:Bool):Void
		if (castsShadows) {
			need.casterCount++;
			if (shown)
				need.shownCasterCount++;
		}
}
