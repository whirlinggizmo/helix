// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before, but this one adds to 4-model: 3D bodies and colliders, moved in the fixed steps.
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

/** An application on Gyre: 4-model's scene, with a body that falls onto a solid collider (`Body3d`, `Collider3d`) and passes through a
	trigger. It builds on 4-model, not on the rung before it, so its increment over that one is the 3D collision's cost. The rungs before
	it don't link the 3D collision. */
@:adds("helix.gyre.Body3d", "helix.gyre.Collider3d", "helix.gyre.BodyShape3d", "helix.gyre.BoxShape", "helix.gyre.CapsuleShape3d",
	"helix.gyre.ColliderShape3d", "helix.gyre.SphereShape", "helix.gyre.collision.ColliderGrid3d", "helix.gyre.collision.Colliders3d",
	"helix.gyre.collision.Motion3d", "helix.gyre.collision.SolidMove3d", "helix.gyre.collision.WorldShape3d")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new CollisionScene());
	}
}

/** The scene: its image and its model requested in its preload, then 4-model's nodes, a body and what it meets. */
class CollisionScene extends Scene {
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
	}

	override public function fixedUpdate(step:Float):Void
		if (player.grounded)
			player.velocity.y = 6;
}
