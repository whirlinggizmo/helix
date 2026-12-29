// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a glTF model placed in the scene: the model, its parts and materials, the walk, the models' pass (its lit and unlit programs, lit by the default sun, and its sort by key), the meshes' GPU copies and the glTF reader.
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel, an image and a label in its UI, and a model in front of its camera.
	Its image is docs/trials/templates/assets/player.png, its model engines/raylib/parity/assets/robot.glb. */
@:adds("helix.formats.gltf", "helix.formats.obj", "helix.formats.text.Utf8Text", "helix.geometry.Aabb3d", "helix.geometry.Animation3d",
	"helix.geometry.AnimationEvent", "helix.geometry.AnimationProperty3d", "helix.geometry.AnimationTrack3d", "helix.geometry.Bone3d",
	"helix.geometry.Camera3d", "helix.geometry.Frustum", "helix.geometry.KeyInterpolation", "helix.geometry.MeshData", "helix.geometry.Skeleton3d",
	"helix.geometry.Skin3d", "helix.gyre.Camera3d", "helix.gyre.Material3d", "helix.gyre.Mesh3d", "helix.gyre.MeshPlacer", "helix.gyre.Model3d",
	"helix.gyre.ModelImages", "helix.gyre.ModelParts", "helix.gyre.Node3d", "helix.gyre.SceneLayer3d", "helix.gyre.SurfaceTextureValues",
	"helix.gyre._ModelImages.SharedImage", "helix.gyre.renderer.CameraView", "helix.gyre.renderer.DepthClear", "helix.gyre.renderer.GpuMeshes",
	"helix.gyre.renderer.HandleRanks", "helix.gyre.renderer.KeySort", "helix.gyre.renderer.LayerEffects", "helix.gyre.renderer.MeshCopy",
	"helix.gyre.renderer.ModelPass", "helix.gyre.renderer.SceneWalk", "helix.gyre.renderer.SurfaceTextures", "helix.math.Matrix4",
	"helix.math.Matrix4Storage", "helix.math.Quaternion", "helix.math.Transform3d", "helix.math.Trig", "helix.math.Vector3", "helix.services.models")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new ModelScene());
	}
}

/** The scene: its image and its model requested in its preload, then a panel, the image and a label placed in its UI, and the model
	in front of the camera. */
class ModelScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void {
		resources.loadImageData("player.png");
		resources.loadModelData("robot.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		var panel = ui.add(new UiPanel());
		panel.setRectangle(20, 20, 120, 60);
		panel.color = 0xff800000;
		var image = ui.add(new UiImage(application.resources.loadImageData("player.png")));
		image.setRectangle(20, 160, 64, 64);
		var label = ui.add(new UiLabel("Wardens"));
		label.setRectangle(20, 260, 0, 0);
		var robot = world.root.add(new Model3d(application.resources.loadModelData("robot.glb")));
		robot.transform.position.set(0, 0, -5);
	}
}
