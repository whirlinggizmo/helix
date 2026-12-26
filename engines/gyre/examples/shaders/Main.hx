import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.Sprite3d;

/** Demonstrates Gyre's surface shaders: materials shaded by the application's own GLSL files, on static and skinned models, casting
	shadows, and on a sprite, in a design of 400 by 300 fitted to the window.

	A grey floor is lit by a sun at the upper left, which casts shadows. At the left, a white box is dissolved (`dissolve.glsl`): cells
	of it are cut away, their edges glowing orange, and its shadow on the floor is cut the same. In the middle, two pillars share one
	material painted in bands (`paint.glsl`), each pillar's color its own (`Model3d.setShaderColor`): red at the front, blue behind. At the
	right, a robot paused part way through its punch, and a row of reeds beside it, sway in the wind (`sway.glsl`'s vertex function),
	their shadows swaying with them. Above the pillars, a sprite is drawn with an unlit material of the paint shader: white below, orange
	above. A dim hemisphere light lights what the shadows cover. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: surfaces", designWidth: 400, designHeight: 300}).run(new SurfacesScene());
	}
}

/** The scene: a floor, a dissolved box, two painted pillars, a swaying robot and reeds, a painted sprite and a sun. */
class SurfacesScene extends Scene {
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
		world.camera.transform.position.set(0, 6, 9);
		world.camera.transform.lookAt(0, 1, 0);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xffa0a0a0;
		grey.resource.roughness = .9;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));

		// A box dissolved: its cells below the amount cut away, its shadow with them.
		var dissolve = resources.createShader(Material3d.compileSurface("shaders/dissolve.glsl"));
		var dissolving = resources.createMaterial3d(dissolve);
		dissolving.resource.color = 0xffe0e0e0;
		dissolving.resource.setShaderValue("amount", .35);
		dissolving.resource.setShaderColor("edgeColor", 0xffff8020);
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1.5, 1.5, 1.5)), dissolving)).transform.position.set(-3, .75, 0);

		// Two pillars of one material, each painted its own color.
		var paint = resources.createShader(Material3d.compileSurface("shaders/paint.glsl"));
		var painted = resources.createMaterial3d(paint);
		painted.resource.setShaderValue("stripes", 1.5);
		var pillar = resources.createMeshData(MeshData.fromBox(.7, 2.4, .7));
		var front = world.root.add(Model3d.fromMesh(pillar, painted));
		front.transform.position.set(-.4, 1.2, 1.2);
		front.setShaderColor("paint", 0xffd02020);
		var back = world.root.add(Model3d.fromMesh(pillar, painted));
		back.transform.position.set(.6, 1.2, -1);
		back.setShaderColor("paint", 0xff2040e0);

		// A robot and reeds swaying in the wind, each part of the robot's file shaded by a copy of its material with the shader.
		var sway = resources.createShader(Material3d.compileSurface("shaders/sway.glsl"));
		var robot = world.root.add(new Model3d(resources.loadModelData("robot.glb")));
		robot.transform.position.set(3.2, 0, -.5);
		robot.transform.scale.set(.5, .5, .5);
		for (part in robot.meshes)
			part.materialHandle = resources.cloneMaterial3d(part.materialHandle, sway);
		robot.setShaderValue("strength", .01);
		robot.animator.base.play("Robot_Punch", 0, false);
		robot.animator.base.time = .4;
		robot.animator.base.pause();
		var reedColor = resources.createMaterial3d(sway);
		reedColor.resource.color = 0xff60a040;
		reedColor.resource.setShaderValue("strength", .04);
		var reed = resources.createMeshData(MeshData.fromCylinder(.06, .03, 2.2, 6, 8, true));
		for (i in 0...4)
			world.root.add(Model3d.fromMesh(reed, reedColor)).transform.position.set(1.8 + i * .3, 1.1, 1.6 - i * .2);

		// A sprite drawn with an unlit material of the paint shader: its upper half orange.
		var sign = resources.createMaterial3d(paint);
		sign.resource.lit = false;
		sign.resource.setShaderColor("paint", 0xffff9020);
		sign.resource.setShaderValue("stripes", 1);
		var sprite = world.root.add(new Sprite3d(1.4, .8));
		sprite.transform.position.set(0, 3.4, 0);
		sprite.materialHandle = sign;

		var sun = world.root.add(new DirectionalLight3d());
		sun.color = 0xfffff0d8;
		sun.transform.lookAt(.8, -1.2, -.6);
		sun.shadowDistance = 20;
		sun.castsShadows = true;
		var sky = world.root.add(new HemisphereLight());
		sky.intensity = .5;
		trace("the surfaces: a dissolved box, two painted pillars, a swaying robot and reeds, and a painted sprite, casting shadows");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
