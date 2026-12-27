import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SceneLayer3d;

/** Demonstrates Gyre's outlines: lines around models, hidden with them by what is in front, in a design of 400 by 300 fitted to the window.

	A robot stands behind a pillar, a red line around what is seen of it, and a crate beside it has a wide yellow one. At the right, a blue ball
	behind a wall is seen through a round hole, which a surface shader cuts, with its white line. The model under the mouse has a green line in place of
	its own. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check
	that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: outlines", designWidth: 400, designHeight: 300}).run(new OutlinesScene());
	}
}

/** The scene: the outlined models, and what is in front of them. */
class OutlinesScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();
	// The model under the mouse, with the color it had.
	var pointed:Model3d = null;
	var color = 0;
	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff203040;
	}

	override public function preload(resources:Resources):Void
		resources.loadModelData("robot.glb");

	override public function enter():Void {
		addSceneLayer(world);
		application.graphicsSettings.msaaSampleCount = 4;
		world.camera.transform.position.set(0, 4, 10);
		world.camera.transform.lookAt(0, 1, 0);
		var resources = application.resources;

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff808890;
		var floor = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));
		floor.pickable = false;
		var pillar = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(.5, 3, .5)), grey));
		pillar.transform.position.set(-3, 1.5, 1.6);
		pillar.pickable = false;

		var robot = world.root.add(new Model3d(resources.loadModelData("robot.glb")));
		robot.transform.position.set(-2.6, 0, 0);
		robot.transform.scale.set(.6, .6, .6);
		robot.outlineColor = 0xffff3030;

		var crate = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1, 1, 1)), grey));
		crate.transform.position.set(0, .5, 0);
		crate.outlineColor = 0xffffd040;
		crate.outlineWidth = 4;

		var holed = resources.createMaterial3d(resources.createShader(Material3d.compileSurface("shaders/hole.glsl")));
		holed.resource.color = 0xffa08060;
		holed.resource.setShaderValue("radius", .35);
		var wall = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(2.4, 2.4, .1)), holed));
		wall.transform.position.set(3, 1.2, 1);
		wall.pickable = false;
		var blue = resources.createMaterial3d();
		blue.resource.color = 0xff3060c0;
		var ball = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromSphere(.5, 24, 16)), blue));
		ball.transform.position.set(3.7, .9, -1);
		ball.outlineColor = 0xffffffff;

		world.root.add(new DirectionalLight3d()).transform.lookAt(1, -2, -1);
		world.root.add(new HemisphereLight()).intensity = .5;
		trace("the outlines: a robot behind a pillar, a crate, and a ball behind a wall with a hole");
	}

	override public function update(delta:Float):Void {
		var pointer = application.pointer;
		var under = pointer.present ? cast(world.pick(pointer.x, pointer.y), Model3d) : null;
		if (under != pointed) {
			if (pointed != null)
				pointed.outlineColor = color;
			pointed = under;
			if (under != null) {
				color = under.outlineColor;
				under.outlineColor = 0xff40ff60;
			}
		}
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
