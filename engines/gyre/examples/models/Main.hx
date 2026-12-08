import helix.geometry.Mesh3d;
import helix.gyre.Application;
import helix.gyre.Layer3d;
import helix.gyre.Model3d;
import helix.gyre.Scene;
import helix.services.images.ImageData;

/** Demonstrates Gyre's models, unlit: meshes created in code, placed with `Model3d.fromMesh` and drawn with unlit materials, in a design
	of 400 by 300 fitted to the window.

	A checkered box stands at the centre of a teal floor, textured by an image created in code. Eight yellow boxes stand in a ring around
	it, one mesh and one material, so they are drawn as one instanced draw. A red ball bobs beside them in fixed steps, drawn between its
	steps. Each material is unlit (`lit = false`), so the surfaces are drawn at their colors. The `quit_after_frame` option
	(`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: models", designWidth: 400, designHeight: 300}).run(new ModelsScene());
	}
}

/** The scene: a floor, a checkered box, a ring of boxes and a bobbing ball, seen from above and in front. */
class ModelsScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new Layer3d();

	static inline final RING = 8;

	var ball:Model3d;
	var played = 0.;
	var frames = 0;

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		addLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 4, 10);
		world.camera.transform.lookAt(0, 1, 0);

		var floorColor = resources.createMaterial3d();
		floorColor.resource.lit = false;
		floorColor.resource.color = 0xff2a9d8f;
		world.root.add(Model3d.fromMesh(resources.createMesh3d(Mesh3d.fromPlane(16, 16, 1, 1)), floorColor));

		var checks = resources.createMaterial3d();
		checks.resource.lit = false;
		checks.resource.textureHandle = resources.createImageData(ImageData.checked(64, 64, 16, 16, 0xfff4a261, 0xff264653));
		var crate = world.root.add(Model3d.fromMesh(resources.createMesh3d(Mesh3d.fromBox(2, 2, 2)), checks));
		crate.transform.position.set(0, 1, 0);

		var yellow = resources.createMaterial3d();
		yellow.resource.lit = false;
		yellow.resource.color = 0xffe9c46a;
		var post = resources.createMesh3d(Mesh3d.fromBox(.8, .8, .8));
		for (i in 0...RING) {
			var turn = i * 2 * Math.PI / RING;
			var box = world.root.add(Model3d.fromMesh(post, yellow));
			box.transform.position.set(5 * Math.cos(turn), .4, 5 * Math.sin(turn));
		}

		var red = resources.createMaterial3d();
		red.resource.lit = false;
		red.resource.color = 0xffe63946;
		ball = world.root.add(Model3d.fromMesh(resources.createMesh3d(Mesh3d.fromSphere(.6, 16, 12)), red));
		ball.transform.position.set(-3, 1, 3);
		trace("the models: a checkered box on a floor, a ring of boxes drawn as one instanced draw, and a ball bobbing in fixed steps");
	}

	override public function fixedUpdate(step:Float):Void {
		played += step;
		ball.transform.position.y = 1 + .5 * Math.sin(played * 3);
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
