package helix.gyre;

import helix.gyre.renderer.Renderer;

/** Represents one tree of a scene and the camera it is drawn through. A scene's layers are drawn first to last, and the UI is drawn over
	them all.

	A layer is created as its kind, such as `Layer3d`, and added to a scene with `Scene.addLayer`. The depth is cleared before each layer
	is drawn, so a later layer is drawn over an earlier one. A layer in a scene is disposed with the scene's nodes, and a layer removed
	with `Scene.removeLayer` isn't disposed. */
@:allow(helix.gyre)
class Layer {
	/** Gets or sets the layer's name. Empty by default. */
	public var name:String = "";

	/** Gets or sets a value indicating whether the layer is drawn. True by default. The nodes of a layer that isn't visible aren't
		walked or drawn, and their animations and particles continue. */
	public var visible:Bool = true;

	/** Gets or sets the layer's process mode: whether the animations and particles of the layer's nodes stop while the scene is paused,
		as a node's `processMode` does for the nodes under it. `Inherit` by default, which runs as `Pausable`.

		The layer's `root` and the nodes under it at `Inherit` run as the layer does. `Always` is set on a layer that runs while the scene
		is paused, such as a pause menu's 3D preview. */
	public var processMode:ProcessMode = Inherit;

	// The scene the layer is in, set by Scene.addLayer and cleared by Scene.removeLayer; null while it isn't in one.
	var scene:Null<Scene> = null;

	function new() {}

	// The layer's work before the screen's pass: its camera's follow, and its nodes walked when they cast shadows. Each kind adds its
	// own. Called for each visible layer, last to first, so the first layer drawn is the last walked.
	function prepare(renderer:Renderer):Void {}

	// The layer drawn in the screen's pass, the depth cleared first when a layer was drawn before it (first false). Each kind adds its
	// own.
	function draw(renderer:Renderer, first:Bool):Void {}

	// The transforms of the layer's nodes recorded before the last fixed step of a frame (after false) or after it (after true).
	function recordSteps(after:Bool):Void {}

	// The layer's camera's follow applied after a frame's fixed steps, before update.
	function followAfterSteps():Void {}

	// The layer's nodes disposed, with the scene's.
	function disposeNodes():Void {}
}
