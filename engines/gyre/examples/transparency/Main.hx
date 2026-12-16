import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.gyre.Sprite3d;

/** Demonstrates Gyre's blended surfaces and sprites: panes of colored glass blended by their alpha, glowing orbs added, and health bars
	facing the camera, in a design of 400 by 300 fitted to the window.

	Two boxes stand on a grey floor, a red one at the back and a white one at the front, under the default sun and its ambient. Three
	panes of glass, blue, green and amber, stand across the scene at different depths, overlapping in the view, and are drawn back to
	front over the boxes. A row of five small glass cubes of one mesh and one material is one instanced draw, its instances drawn back to
	front. Two orange orbs are added to what's behind them, and glow brighter where they overlap a pane. Each box has a health bar over
	it: a dark back and a green fill anchored at its left, two sprites facing the camera. An orb bobs in fixed steps. The
	`quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check
	that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: transparency", designWidth: 400, designHeight: 300}).run(new TransparencyScene());
	}
}

/** The scene: a floor, two boxes with their health bars, three panes, a row of glass cubes and two glowing orbs. */
class TransparencyScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	var orb:Model3d;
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
		world.camera.transform.position.set(0, 4, 10);
		world.camera.transform.lookAt(0, 1, 0);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff808080;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));

		var cube = resources.createMeshData(MeshData.fromBox(1.4, 1.4, 1.4));
		var red = resources.createMaterial3d();
		red.resource.color = 0xffc0392b;
		world.root.add(Model3d.fromMesh(cube, red)).transform.position.set(-2.5, .7, -3);
		var white = resources.createMaterial3d();
		white.resource.color = 0xffe0e0e0;
		world.root.add(Model3d.fromMesh(cube, white)).transform.position.set(2.5, .7, 1);

		// Three panes at different depths, overlapping in the view.
		var pane = resources.createMeshData(MeshData.fromBox(3, 2.4, .1));
		var tints = [0x803070ff, 0x8030d050, 0x80ffb020];
		for (i in 0...3) {
			var glass = resources.createMaterial3d();
			glass.resource.color = tints[i];
			glass.resource.blend = Alpha;
			world.root.add(Model3d.fromMesh(pane, glass)).transform.position.set(-1.5 + i * 1.5, 1.2, -1 + i * 1.5);
		}

		// A row of glass cubes of one mesh and one material: one instanced draw, back to front.
		var small = resources.createMeshData(MeshData.fromBox(.5, .5, .5));
		var clear = resources.createMaterial3d();
		clear.resource.color = 0x60c0e0ff;
		clear.resource.blend = Alpha;
		for (i in 0...5)
			world.root.add(Model3d.fromMesh(small, clear)).transform.position.set(-4 + i * .4, .25, 3 - i * 1.2);

		// Two glowing orbs, added.
		var ball = resources.createMeshData(MeshData.fromSphere(.5, 24, 16));
		var glow = resources.createMaterial3d();
		glow.resource.color = 0xc0ff7020;
		glow.resource.lit = false;
		glow.resource.blend = Add;
		world.root.add(Model3d.fromMesh(ball, glow)).transform.position.set(3.5, 2.6, -2);
		orb = world.root.add(Model3d.fromMesh(ball, glow));
		orb.transform.position.set(-.5, 2.8, 2);

		// A health bar over each box: a dark back and a green fill anchored at its left.
		for (place in [[-2.5, 2, -3, .7], [2.5, 2, 1, .35]]) {
			var back = world.root.add(new Sprite3d(null, 1.6, .22));
			back.tint = 0xff202020;
			back.transform.position.set(place[0], place[1], place[2]);
			var fill = world.root.add(new Sprite3d(null, 1.5 * place[3], .14));
			fill.tint = 0xff30d040;
			fill.anchorX = 0;
			// A little nearer the camera than the back, so it is drawn after it.
			fill.transform.position.set(place[0] - .75, place[1], place[2] + .02);
		}
		trace("the transparency: three panes of glass, a row of glass cubes, two glowing orbs and two health bars");
	}

	override public function fixedUpdate(step:Float):Void {
		played += step;
		orb.transform.position.y = 2.8 + .3 * Math.sin(played * 2);
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
