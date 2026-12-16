// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a model posed in the fixed steps, its bones followed by colliders, which push a body.
import helix.gyre.Application;
import helix.gyre.Body3d;
import helix.gyre.Collider3d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;
import helix.gyre.SphereShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.BoxShape;

/** An application on Gyre: 24-3d-collision's scene, its robot dancing beside the body, posed in the fixed steps
	(`Animator3d.posesInSteps`), and its bones followed by colliders (`Model3d.createBoneColliders`). The rungs before it don't link the bone
	colliders or the posing in the steps. */
@:adds("helix.gyre.BoneColliders", "helix.gyre.collision.PosedSteps")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new BonesScene());
	}
}

/** The scene: 24-3d-collision's, and a robot dancing beside its body, posed in the fixed steps, its bones followed by colliders. */
class BonesScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();
	var player:Body3d;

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
		var floor = world.root.add(new Collider3d(new BoxShape(20, 1, 20)));
		floor.transform.position.set(0, -.5, -5);
		var coin = world.root.add(new Collider3d(new SphereShape(.5)));
		coin.transform.position.set(0, 2, -5);
		coin.isTrigger = true;
		coin.onEnter = _ -> coin.dispose();
		player = world.root.add(new Body3d(new CapsuleShape3d(.5, 2)));
		player.transform.position.set(0, 5, -5);
		player.gravity = 20;
		player.add(new Model3d(application.resources.loadModelData("robot.glb"))).transform.position.y = -1;
		var dancer = world.root.add(new Model3d(application.resources.loadModelData("robot.glb")));
		dancer.transform.position.set(1, 0, -5);
		dancer.animator.posesInSteps = true;
		dancer.createBoneColliders();
		dancer.animator.base.play("Robot_Dance");
	}

	override public function fixedUpdate(step:Float):Void
		if (player.grounded)
			player.velocity.y = 6;
}
