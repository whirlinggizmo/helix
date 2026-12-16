import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.Resources;
import helix.gyre.Scene;

/** Demonstrates Gyre's skinning and animation: skinned models posed by their layers, a character built from several files, and a light
	in a hand, in a design of 400 by 300 fitted to the window.

	A robot on the left is posed part way through its punch and paused there, so its pose is the same in every frame. A robot in the
	middle runs, its head shaking "no" on a layer of its own over the run, and an orange lamp in its right hand is placed on a node
	that follows the hand's bone. On the right, a woman is built from four files of one skeleton (her body, head, legs and feet) and a sword
	file whose blade is placed under the hand's bone: the head, legs, feet and sword are bound to the body, which plays a slash from a
	file of animations alone. The robots' animations are their own file's. The `quit_after_frame` option (`--quit_after_frame=60`
	natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: skinning", designWidth: 400, designHeight: 300}).run(new SkinningScene());
	}
}

/** The scene: a floor, two robots and a woman, a sun and a hemisphere light. */
class SkinningScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	static final PARTS = ["Adventurer_Head.glb", "Adventurer_Legs.glb", "Adventurer_Feet.glb", "Sword.glb"];

	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff101820;
	}

	override public function preload(resources:Resources):Void {
		resources.loadModelData("robot.glb");
		resources.loadModelData("Adventurer_Body.glb");
		for (part in PARTS)
			resources.loadModelData(part);
		resources.loadAnimationData("Animations.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 3, 9);
		world.camera.transform.lookAt(0, 1.5, 0);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff707070;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));

		var robot = resources.loadModelData("robot.glb");
		var still = world.root.add(new Model3d(robot));
		still.transform.position.set(-2.6, 0, 0);
		still.transform.scale.set(.5, .5, .5);
		still.animator.base.play("Robot_Punch", 0, false);
		still.animator.base.time = .4;
		still.animator.base.pause();

		var runner = world.root.add(new Model3d(robot));
		runner.transform.scale.set(.5, .5, .5);
		runner.animator.base.play("Robot_Running");
		runner.animator.createAnimationLayer("Head").play("Robot_No");
		var lamp = runner.createBoneNode("Palm2.R").add(new PointLight3d());
		lamp.color = 0xffff8020;
		lamp.intensity = 3;
		lamp.range = 2;

		var body = world.root.add(new Model3d(resources.loadModelData("Adventurer_Body.glb")));
		body.transform.position.set(2.6, 0, 0);
		for (part in PARTS)
			body.add(new Model3d(resources.loadModelData(part))).bindSkeleton(body);
		body.animations.addAnimations(resources.loadAnimationData("Animations.glb"));
		body.animator.base.play("CharacterArmature|Sword_Slash");

		var sun = world.root.add(new DirectionalLight3d());
		sun.color = 0xfffff0d8;
		sun.transform.lookAt(1, -2, -2);
		world.root.add(new HemisphereLight());
		trace("the skinning: a robot paused mid-punch, a robot running with its head shaking and a lamp in its hand, and a woman of five files slashing with a sword");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
