import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;

/** Demonstrates Gyre's shadows: a sun, a spot light and a lamp casting shadows of static and skinned models onto a floor, in a design of
	400 by 300 fitted to the window.

	A red pillar stands at the centre of a grey floor, its shadow from a sun at the upper left falling to the right and away. A blue box
	to the left stands under a spot light, whose shadow of it falls forward. A robot to the right is paused part way through its punch,
	its shadow from the sun falling beside it. A warm lamp low between the pillar and the robot casts a crate's shadow forward and to
	the left, and the robot's back. A pane of green glass, blended by its alpha, stands in front of the pillar: the sun's light passes
	through it, as a blended surface doesn't cast. A dim hemisphere light lights what the shadows cover. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: shadows", designWidth: 400, designHeight: 300}).run(new ShadowsScene());
	}
}

/** The scene: a floor, a pillar, a box, a crate, a robot and a pane of glass, and the three kinds of light casting shadows. */
class ShadowsScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff101820;
	}

	override public function preload(resources:Resources):Void {
		resources.loadModelData("robot.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 7, 9);
		world.camera.transform.lookAt(0, .5, -.5);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xffa0a0a0;
		grey.resource.roughness = .9;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));

		var red = resources.createMaterial3d();
		red.resource.color = 0xffb04030;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(.8, 3, .8)), red)).transform.position.set(0, 1.5, 0);

		var blue = resources.createMaterial3d();
		blue.resource.color = 0xff3060c0;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.2, 1.2, 1.2)), blue)).transform.position.set(-3.5, .6, 0);

		var crate = resources.createMaterial3d();
		crate.resource.color = 0xffc8a060;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(.5, .5, .5)), crate)).transform.position.set(1.5, .25, 1.7);

		var robot = world.root.add(new Model3d(resources.loadModelData("robot.glb")));
		robot.transform.position.set(3.5, 0, -.5);
		robot.transform.scale.set(.5, .5, .5);
		robot.animator.base.play("Robot_Punch", 0, false);
		robot.animator.base.time = .4;
		robot.animator.base.pause();

		var glass = resources.createMaterial3d();
		glass.resource.color = 0x6040e060;
		glass.resource.blend = Alpha;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.6, 1.2, .05)), glass)).transform.position.set(-1.6, .6, 2);

		var sun = world.root.add(new DirectionalLight3d());
		sun.color = 0xfffff0d8;
		sun.transform.lookAt(.8, -1.2, -.6);
		sun.shadowDistance = 20;
		sun.castsShadows = true;

		var spot = world.root.add(new SpotLight3d());
		spot.transform.position.set(-5.5, 4.5, -1.5);
		spot.transform.lookAt(-3.5, 0, 0);
		spot.color = 0xffc0d0ff;
		spot.intensity = 30;
		spot.range = 12;
		spot.castsShadows = true;

		var lamp = world.root.add(new PointLight3d());
		lamp.transform.position.set(2.2, 1, 1);
		lamp.color = 0xffffb060;
		lamp.intensity = 6;
		lamp.range = 6;
		lamp.castsShadows = true;

		var sky = world.root.add(new HemisphereLight());
		sky.intensity = .5;
		trace("the shadows: a sun's of a pillar and a robot, a spot light's of a box, and a lamp's of a crate, through a pane of glass");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
