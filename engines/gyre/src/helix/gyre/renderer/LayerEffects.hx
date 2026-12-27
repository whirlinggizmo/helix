package helix.gyre.renderer;

/** What a 3D layer's picture is changed by (`SceneLayer3d.exposure` to `SceneLayer3d.colorFilter`), created by the first of them set. */
@:noCompletion
@:allow(helix.gyre)
class LayerEffects {
	var exposure = 0.;
	// 2 to the exposure.
	var exposureScale = 1.;
	// Whether light past white is rolled off (ToneMapping.Neutral), and not cut.
	var toneMapped = true;
	var bloomStrength = 0.;
	var bloomThreshold = 1.;
	var bloomRadius = .5;
	var contrast = 1.;
	var saturation = 1.;
	var colorFilter = 0xffffffff;
	// Whether the layer is drawn with a bloom this frame.
	var glows = false;

	function new() {}

	// Whether the picture is graded.
	function grades():Bool
		return contrast != 1 || saturation != 1 || colorFilter & 0xffffff != 0xffffff;
}
