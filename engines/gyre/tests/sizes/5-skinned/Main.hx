// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one skinning: the model's own animation played on its base layer, the model posed by its skeleton and drawn by its bones through the bone palette and the skinned programs, under the default sun.
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel, an image and a label in its UI, and a model in front of its camera playing one of
	its animations. Its image is docs/trials/templates/assets/player.png, its model engines/raylib/parity/assets/robot.glb. */
@:adds("helix.gyre.AnimationLayer3d", "helix.gyre.Animator3d", "helix.gyre.BlendSpace", "helix.gyre.AnimationSampler3d", "helix.gyre.ModelSkeleton",
	"helix.gyre.PlayState", "helix.gyre.ProcessMode", "helix.gyre.renderer.BonePalette")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new SkinnedScene());
	}
}

/** The scene: its image and its model requested in its preload, then a panel, the image and a label placed in its UI, and the model
	in front of the camera playing its dance. */
class SkinnedScene extends Scene {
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
		robot.animator.base.play("Robot_Dance");
	}
}
