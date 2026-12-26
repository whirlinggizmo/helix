import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.Decal3d;
import helix.gyre.DecalQuality;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.Model3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SceneLayer3d;
import helix.math.Quaternion;
import helix.services.images.ImageData;

/** Demonstrates Gyre's decals: pictures laid on a floor, over a step, up a wall and on a character, in a design of 400 by 300 fitted to the
	window.

	A sign, red at its top with a green right edge and a blue disk, is laid on the grey floor at the left. A dark stain in the middle covers the
	floor and the top of a low step, and not the step's side. In front of it a green pool lies over a yellow one, as it is later in the tree. A
	marker that glows lies in the shadow at the right, around a robot that leaves it out by its layer, and a mark is on the robot's chest,
	attached to its bone. The sign is on the wall too. The `quality` option (`?quality=simple` in a page, `--quality=simple` natively) draws the decals
	`none`, `simple` or `full`, the default. The `quit_after_frame` option quits after that frame, for a check that executes it
	unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: decals", designWidth: 400, designHeight: 300}).run(new DecalsScene());
	}
}

/** The scene: a floor, a step, a wall and a robot, and the decals laid on them. */
class DecalsScene extends Scene {
	// The decal layer of the robot, which the marker leaves out.
	static inline final CHARACTERS = 2;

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
		application.graphicsSettings.decalQuality = switch application.config.getString("quality", "full") {
			case "none": None;
			case "simple": Simple;
			default: Full;
		}
		var resources = application.resources;
		world.camera.transform.position.set(0, 7, 8);
		world.camera.transform.lookAt(0, .5, -.5);

		var stone = resources.createMaterial3d();
		stone.resource.color = 0xffb0b0b0;
		stone.resource.roughness = .9;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), stone));
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.5, .4, 1.5)), stone)).transform.position.set(0, .2, -.4);
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(12, 3, .5)), stone)).transform.position.set(0, 1.5, -3.5);

		// Its top red, its right edge green, a blue disk in its middle, and clear between them.
		var sign = resources.createImageData(ImageData.filled(64, 64, 0x00ffffff)
			.drawRectangle(0, 0, 64, 16, 0xffff0000)
			.drawRectangle(48, 16, 16, 48, 0xff00ff00)
			.drawCircle(28, 40, 10, 0xff0000ff));
		var disk = resources.createImageData(ImageData.filled(128, 128, 0x00ffffff).drawCircle(64, 64, 60, 0xffffffff));
		var ring = resources.createImageData(ImageData.filled(128, 128, 0x00ffffff).drawCircle(64, 64, 62, 0xffffffff).drawCircle(64, 64, 48, 0x00ffffff));

		world.root.add(new Decal3d(sign, 2, 2)).transform.position.set(-3.5, 0, .5);

		var stain = world.root.add(new Decal3d(disk, 2.5, 2.5, 1.2));
		stain.tint = 0xff601010;
		stain.roughness = .3;
		stain.transform.position.set(-.8, .2, -.2);

		for (i => tint in [0xffe0c020, 0xff20a040]) {
			var pool = world.root.add(new Decal3d(disk, 1.2, 1.2));
			pool.tint = tint;
			pool.transform.position.set(-.4 + i * .6, 0, 2.6);
		}

		// Its y axis out of the wall, toward +z.
		var poster = world.root.add(new Decal3d(sign, 1.5, 1.5, .4));
		poster.transform.position.set(-1.5, 2, -3.25);
		Quaternion.fromAxisAngle(1, 0, 0, Math.PI / 2, poster.transform.rotation);

		var robot = world.root.add(new Model3d(resources.loadModelData("robot.glb")));
		robot.decalLayers = CHARACTERS;
		robot.transform.position.set(3, 0, .5);
		robot.transform.scale.set(.5, .5, .5);
		robot.animator.base.play("Robot_Punch", 0, false);
		robot.animator.base.time = .4;
		robot.animator.base.pause();

		// Follows the robot's chest, its y axis out of it.
		var mark = robot.createBoneNode("Torso").add(new Decal3d(disk, 1, 1, 2));
		mark.tint = 0xffa01020;
		mark.decalMask = CHARACTERS;
		Quaternion.fromAxisAngle(1, 0, 0, Math.PI / 2, mark.transform.rotation);

		var marker = world.root.add(new Decal3d(ring, 2.6, 2.6));
		marker.tint = 0xff000000;
		marker.emissive = 0xff30c0ff;
		marker.decalMask = ~CHARACTERS;
		marker.transform.position.set(3, 0, .5);

		var sun = world.root.add(new DirectionalLight3d());
		sun.transform.lookAt(.8, -1.2, -.6);
		sun.shadowDistance = 20;
		sun.castsShadows = true;
		var sky = world.root.add(new HemisphereLight());
		sky.intensity = .5;
		trace("the decals: a sign on the floor and on the wall, a stain over a step, two pools, and a marker around a robot");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
