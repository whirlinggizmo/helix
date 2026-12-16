import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;

/** Demonstrates Gyre's lights: a sun, a lamp, a spot light and a hemisphere light over lit materials, in a design of 400 by 300 fitted
	to the window.

	A white ball stands at the centre of a grey floor, a blue lamp circling it in fixed steps. A gold ball, metallic and smooth, stands
	to its left, and a red box to its right under a spot light. Twelve posts stand in a ring, one mesh and one material, each lit by a
	colored lamp of short range above it: more lamps reach the ring than a draw is lit by, so the ring's draw is split by place, each
	part lit by the lamps near it. A warm sun shines from the upper left, and a hemisphere light adds a pale sky and a dark ground. The
	`quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check
	that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: lights", designWidth: 400, designHeight: 300}).run(new LightsScene());
	}
}

/** The scene: a floor, three lit shapes, a ring of posts with their lamps, and the four kinds of light. */
class LightsScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	static inline final RING = 12;
	static final LAMPS = [0xffff4040, 0xff40ff40, 0xff4060ff, 0xffffd040];

	var lamp:PointLight3d;
	var played = 0.;
	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff101820;
	}

	override public function enter():Void {
		addSceneLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 7, 13);
		world.camera.transform.lookAt(0, 0, 0);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff909090;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(24, 24, 1, 1)), grey));

		var ball = resources.createMeshData(MeshData.fromSphere(1, 32, 24));
		var white = resources.createMaterial3d();
		white.resource.roughness = .5;
		world.root.add(Model3d.fromMesh(ball, white)).transform.position.set(0, 1, 0);

		var gold = resources.createMaterial3d();
		gold.resource.color = 0xffd4af37;
		gold.resource.metallic = 1;
		gold.resource.roughness = .35;
		world.root.add(Model3d.fromMesh(ball, gold)).transform.position.set(-3.5, 1, 0);

		var red = resources.createMaterial3d();
		red.resource.color = 0xffc0392b;
		red.resource.roughness = .6;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.6, 1.6, 1.6)), red)).transform.position.set(3.5, .8, 0);

		var post = resources.createMeshData(MeshData.fromBox(.6, 1.6, .6));
		var stone = resources.createMaterial3d();
		stone.resource.color = 0xffe0e0e0;
		for (i in 0...RING) {
			var turn = i * 2 * Math.PI / RING;
			var x = 8 * Math.cos(turn), z = 8 * Math.sin(turn);
			world.root.add(Model3d.fromMesh(post, stone)).transform.position.set(x, .8, z);
			var light = world.root.add(new PointLight3d());
			light.color = LAMPS[i % LAMPS.length];
			light.intensity = 3;
			light.range = 3;
			light.transform.position.set(x * 1.12, 1.4, z * 1.12);
		}

		var sun = world.root.add(new DirectionalLight3d());
		sun.color = 0xfffff0d8;
		sun.intensity = .8;
		sun.transform.lookAt(1, -2, -1);

		var spot = world.root.add(new SpotLight3d());
		spot.transform.position.set(3.5, 5, 0);
		spot.transform.lookAt(3.5, 0, 0);
		spot.intensity = 25;
		spot.range = 9;

		world.root.add(new HemisphereLight());

		lamp = world.root.add(new PointLight3d());
		lamp.color = 0xff3070ff;
		lamp.intensity = 4;
		lamp.range = 2.5;
		trace("the lights: a sun, a lamp circling a ball, a spot light on a box, a hemisphere light, and a ring of posts each lit by its own lamp");
	}

	override public function fixedUpdate(step:Float):Void {
		played += step;
		lamp.transform.position.set(2 * Math.cos(played), 2, 2 * Math.sin(played));
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
