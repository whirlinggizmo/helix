// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one picking each frame at the window's middle in 5-skinned's 3D layer: the model's triangles in its pose.
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** An application on Gyre: 5-skinned's scene, with picking each frame at the window's middle (`SceneLayer3d.pick`), the node hit drawn larger.
	The rungs before it don't link the picking. */
@:adds("helix.geometry.Ray3d", "helix.geometry.RayHit3d", "helix.gyre.renderer.Pick3d")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new Pick3dScene());
	}
}

/** The scene: its image and its model requested in its preload, then 5-skinned's, with picking each frame at the window's middle. */
class Pick3dScene extends Scene {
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

	override public function update(delta:Float):Void {
		var node = world.pick(400, 225);
		if (node != null)
			node.transform.scale.set(1.1, 1.1, 1.1);
	}
}
