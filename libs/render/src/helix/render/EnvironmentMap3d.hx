package helix.render;

/** Represents an environment map on the GPU: the irradiance, prefiltered cube and background cube a finished `EnvironmentBake3d`
	produced.

	`Renderer.createEnvironmentMap` creates one; an `Environment3d` lights by it (`setMap`) and displays it behind everything
	(`setBackground`, `Batch3d.drawBackground`), and a `Material3d` may name one of its own. The application frees it with `dispose`. */
class EnvironmentMap3d {
	/** Gets the irradiance: 9 spherical-harmonic coefficients, red, green and blue each (27 floats), over π, in linear light. */
	public final irradiance:Array<Float>;

	@:allow(helix.render)
	function new(irradiance:Array<Float>) {
		this.irradiance = irradiance;
	}

	/** Frees its cubes on the GPU, after the frame being recorded when it contains a draw with them. A second call doesn't do
		anything. */
	public function dispose():Void {
		throw "helix-render: EnvironmentMap3d.dispose is not yet built (stage 4, environment maps)";
	}
}
