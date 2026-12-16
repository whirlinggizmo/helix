import helix.gyre.SceneLayer3d;
import helix.gyre.Scene;

/** A scene with one 3D layer, `world`, added as the scene is created, as the tests' scenes draw their 3D nodes. */
class LayeredScene extends Scene {
	/** Gets the scene's 3D layer. */
	public final world = new SceneLayer3d();

	/** Creates the scene and adds its layer. */
	public function new() {
		super();
		addSceneLayer(world);
	}
}
