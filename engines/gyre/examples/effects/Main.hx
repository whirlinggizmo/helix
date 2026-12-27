import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.HemisphereLight;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.Scene;
import helix.gyre.SceneLayer3d;
import helix.gyre.UiLabel;
import helix.services.images.ImageData;

/** Demonstrates Gyre's bloom and grading: a layer whose bright colors glow, its picture a little stronger and warmer, in a design of 400 by 300
	fitted to the window.

	On a dark floor stand a blue ball and an orange ring of posts that emit light brighter than white, which glow; a white box under a lamp, which
	glows where the lamp is near and at its red windows, read from an image; a pane of green light, added to what is behind it; and a white box without light, which is white and doesn't
	glow. The label is drawn over the picture, as it is. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: effects", designWidth: 400, designHeight: 300}).run(new EffectsScene());
	}
}

/** The scene: the floor, what glows and what doesn't, and the layer's effects. */
class EffectsScene extends Scene {
	static inline final POSTS = 8;

	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();
	var frames = 0;

	/** Creates the scene, its background nearly black. */
	public function new() {
		super();
		background = 0xff080a10;
	}

	override public function enter():Void {
		addSceneLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 5, 11);
		world.camera.transform.lookAt(0, .5, 0);

		world.exposure = .25;
		world.bloomStrength = .8;
		world.bloomRadius = .6;
		world.contrast = 1.1;
		world.saturation = 1.2;
		world.colorFilter = 0xfffff0e0;

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff606060;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));

		var blue = resources.createMaterial3d();
		blue.resource.color = 0xff000000;
		blue.resource.emissive = 0xff4080ff;
		blue.resource.emissiveIntensity = 5;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromSphere(.7, 32, 24)), blue)).transform.position.set(0, .9, 0);

		var orange = resources.createMaterial3d();
		orange.resource.color = 0xff000000;
		orange.resource.emissive = 0xffff8020;
		orange.resource.emissiveIntensity = 3;
		var post = resources.createMeshData(MeshData.fromBox(.12, .8, .12));
		for (i in 0...POSTS) {
			var turn = i * 2 * Math.PI / POSTS;
			world.root.add(Model3d.fromMesh(post, orange)).transform.position.set(2 * Math.cos(turn), .4, 2 * Math.sin(turn));
		}

		var white = resources.createMaterial3d();
		// Its windows emit light, and the walls between them don't.
		white.resource.emissive = 0xffffffff;
		white.resource.emissiveIntensity = 2;
		white.resource.emissiveImageHandle = resources.createImageData(ImageData.checked(64, 64, 16, 16, 0xff000000, 0xffff6040));
		var box = resources.createMeshData(MeshData.fromBox(1.4, 1.4, 1.4));
		world.root.add(Model3d.fromMesh(box, white)).transform.position.set(-4, .7, 0);
		var lamp = world.root.add(new PointLight3d());
		lamp.transform.position.set(-4, 2.4, .4);
		lamp.intensity = 6;
		lamp.range = 6;

		var plain = resources.createMaterial3d();
		plain.resource.lit = false;
		world.root.add(Model3d.fromMesh(box, plain)).transform.position.set(4, .7, 0);

		var green = resources.createMaterial3d();
		green.resource.color = 0xc0000000;
		green.resource.emissive = 0xff20c040;
		green.resource.emissiveIntensity = 4;
		green.resource.blend = Add;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.6, 1, .05)), green)).transform.position.set(0, .6, 4);

		world.root.add(new HemisphereLight()).intensity = .3;

		var label = ui.add(new UiLabel("bloom and grading"));
		label.setRectangle(12, 12, 0, 0);
		trace("the effects: a ball, a ring, a lamp's light and a pane that glow, and a white box that doesn't");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
