package helix.gyre;

import helix.gyre.renderer.Renderer;

/** Represents one tree of a scene and the camera it is drawn through. A scene's layers are drawn first to last, and the UI is drawn over
	them all.

	A layer is created as its kind, `SceneLayer3d` or `SceneLayer2d`, and added to a scene with `Scene.addSceneLayer`. A later layer is drawn over an
	earlier one: a 3D layer clears the depth before it is drawn, and a 2D layer doesn't test or write the depth. A layer in a scene is
	disposed with the scene's nodes, and a layer removed with `Scene.removeSceneLayer` isn't disposed. */
@:allow(helix.gyre)
class SceneLayer {
	/** Gets or sets the layer's name. Empty by default. */
	public var name:String = "";

	/** Gets or sets a value indicating whether the layer is drawn. True by default. The nodes of a layer that isn't visible aren't
		walked or drawn, and their animations and particles continue. */
	public var visible:Bool = true;

	/** Gets or sets the layer's process mode: whether the animations and particles of the layer's nodes, and its 2D camera's follow and
		shake, stop while the scene is paused, as a node's `processMode` does for the nodes under it. `Inherit` by default, which runs as
		`Pausable`.

		The layer's `root` and the nodes under it at `Inherit` run as the layer does. `Always` is set on a layer that runs while the scene
		is paused, such as a pause menu's 3D preview. */
	public var processMode:ProcessMode = Inherit;

	// What a 3D layer's picture is changed by, or null.
	var effects:Null<helix.gyre.renderer.LayerEffects> = null;

	// The scene the layer is in, set by Scene.addSceneLayer and cleared by Scene.removeSceneLayer; null while it isn't in one.
	var scene:Null<Scene> = null;

	// The UI node the layer is drawn in, set by UiModel3d; without an initial value, as few layers have one.
	var viewNode:Null<UiNode>;

	function new() {}

	// The layer's work before the screen's pass: its camera's follow, and its nodes walked when they cast shadows. Each kind adds its
	// own. Called for each visible layer, last to first, so the first layer drawn is the last walked.
	function prepare(renderer:Renderer):Void {}

	// The layer drawn in the screen's pass, the depth cleared first when a layer was drawn before it (first false). Each kind adds its
	// own.
	function draw(renderer:Renderer, first:Bool):Void {}

	// Whether the layer is drawn at the graphics settings' resolution scale: a 3D layer is.
	function drawnScaled():Bool
		return false;

	// The transforms of the layer's nodes recorded before the last fixed step of a frame (after false) or after it (after true).
	function recordSteps(after:Bool):Void {}

	// The layer's work after a frame's fixed steps, before update, a fraction of a step after the last: each kind's camera's follow.
	function endSteps(fraction:Float):Void {}

	// The layer added to a scene: each kind's camera placed in the scene's window.
	function added():Void {}

	// Installs the steps' records and the layers' work after the steps, by which a node moved in fixed steps is drawn between its last
	// two steps: by the 3D walk's first read of a drawn place, and by the first SceneLayer2d.
	static function installSteps():Void {
		if (Application.recordSteps == null) {
			Application.recordSteps = recordLayers;
			Application.stepsEnded = endLayerSteps;
		}
	}

	// The scene's transforms recorded before its last fixed step of a frame (after false) or after it (after true): each layer's.
	static function recordLayers(scene:Scene, after:Bool):Void
		for (layer in scene.sceneLayers)
			layer.recordSteps(after);

	// After a frame's fixed steps: each layer's work, with the fraction of a step drawn now, so update reads where the nodes and the
	// cameras are drawn this frame.
	static function endLayerSteps(scene:Scene):Void {
		var application = scene.owner;
		var fraction = application != null ? application.interpolation : 0.;
		for (layer in scene.sceneLayers)
			layer.endSteps(fraction);
	}

	// The layer's nodes disposed, with the scene's.
	function disposeNodes():Void {}
}
