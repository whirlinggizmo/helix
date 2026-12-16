import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.Body3d;
import helix.gyre.Collider3d;
import helix.gyre.ColliderShape3d;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.platform.Key;
import helix.gyre.SphereShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.BoxShape;

/** Demonstrates Gyre's 3D collision in a walled room, in a design of 400 by 300 fitted to the window: the arrow keys or W, A, S and D
	walk, and Space jumps, under a camera that follows.

	The player is a capsule that walks up a ramp, climbs a flight of stairs by its step height, and rides a platform that moves to and
	fro. A robot punches, posed in the fixed steps, its bones followed by colliders: its fist knocks a ball off a pedestal, and the
	ball rolls across the floor and stops at the walls. The player lands as the scene begins, and the knock follows. Both are printed.
	The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a
	check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: 3D collision", designWidth: 400, designHeight: 300}).run(new RoomScene());
	}
}

/** The scene: the room, the player, the robot and its ball. */
class RoomScene extends Scene {
	final world = new SceneLayer3d();
	var resources:Resources;
	var player:Body3d;
	var platform:Collider3d;
	var ball:Body3d;
	var seconds = 0.;
	var landed = false;
	var knocked = false;
	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff14213d;
	}

	override public function preload(resources:Resources):Void
		resources.loadModelData("robot.glb");

	override public function enter():Void {
		var actions = application.actions;
		actions.bind("left", Keyboard(Key.Left), Keyboard(Key.A));
		actions.bind("right", Keyboard(Key.Right), Keyboard(Key.D));
		actions.bind("forward", Keyboard(Key.Up), Keyboard(Key.W));
		actions.bind("back", Keyboard(Key.Down), Keyboard(Key.S));
		actions.bind("jump", Keyboard(Key.Space));
		resources = application.resources;
		addSceneLayer(world);
		var root = world.root;

		// The floor and four walls.
		block(new BoxShape(20, 1, 20), 0xff8d99ae, 0, -.5, 0);
		for (side in [-1, 1]) {
			block(new BoxShape(.5, 3, 20), 0xff2b2d42, side * 10, 1.5, 0);
			block(new BoxShape(20, 3, .5), 0xff2b2d42, 0, 1.5, side * 10);
		}
		// A ramp up to a ledge, and stairs beside it.
		var ramp = block(new BoxShape(6, .4, 3), 0xff588157, 5, .8, -6);
		ramp.transform.rotation.set(0, 0, Math.sin(.15), Math.cos(.15));
		block(new BoxShape(3, 1.75, 3), 0xff588157, 8.5, .875, -6);
		for (i in 0...6)
			block(new BoxShape(.6, .25 * (i + 1), 2.5), 0xffe9c46a, -6 + i * .6, .125 * (i + 1), -6);
		platform = block(new BoxShape(2.5, .4, 2.5), 0xffe76f51, 0, .6, 6);

		// The robot, posed in the fixed steps, its bones followed by colliders, and its ball on a pedestal.
		var robot = root.add(new Model3d(resources.loadModelData("robot.glb")));
		robot.transform.position.set(0, 0, -4);
		robot.transform.scale.set(.5, .5, .5);
		robot.animator.posesInSteps = true;
		robot.createBoneColliders();
		robot.animator.base.play("Robot_Punch");
		block(new BoxShape(.6, .9, .6), 0xff6c757d, -.35, .45, -2.25);
		ball = root.add(new Body3d(new SphereShape(.25)));
		ball.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromSphere(.25, 16, 8)), colored(0xfff4d35e)));
		ball.transform.position.set(-.35, 1.15, -2.35);
		ball.gravity = 20;
		ball.onEnter = other -> if (!knocked && other.parent != null && other.parent.parent == robot) {
			knocked = true;
			trace('the ball is knocked by ${other.name}');
			ball.velocity.set(-2, 4, 6);
		};

		player = root.add(new Body3d(new CapsuleShape3d(.4, 1.8)));
		player.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromCapsule(.4, 1, 16, 4)), colored(0xffe63946)));
		player.transform.position.set(-3, 3, 3);
		player.gravity = 20;
		player.stepHeight = .3;
		world.camera.follow(player, 0, 5, 9);

		var sun = root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -2, -1);
		root.add(new HemisphereLight());
	}

	// A material of a color.
	function colored(color:Int) {
		var material = resources.createMaterial3d();
		material.resource.color = color;
		return material;
	}

	// A solid box drawn in a color, at a place.
	function block(shape:BoxShape, color:Int, x:Float, y:Float, z:Float):Collider3d {
		var collider = world.root.add(new Collider3d(shape));
		collider.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(shape.width, shape.height, shape.depth)), colored(color)));
		collider.transform.position.set(x, y, z);
		return collider;
	}

	override public function fixedUpdate(step:Float):Void {
		seconds += step;
		platform.transform.position.x = 3 * Math.sin(seconds * .8);
		// The ball rolls to a stop.
		if (ball.grounded) {
			ball.velocity.x *= .98;
			ball.velocity.z *= .98;
		}
	}

	override public function update(delta:Float):Void {
		// The velocity is set here, where a key pressed is read once, and the body moves in the next step.
		var actions = application.actions;
		player.velocity.x = actions.getAxis("left", "right") * 4;
		player.velocity.z = actions.getAxis("forward", "back") * 4;
		// A jump is allowed a tenth of a second after walking off a ledge, and not again in the air.
		if (player.airTime < .1 && actions.isPressed("jump"))
			player.velocity.y = 7;
		if (player.grounded && !landed) {
			landed = true;
			var p = player.transform.position;
			trace('landed at ${Math.round(p.x)}, ${Math.round(p.y * 10) / 10}, ${Math.round(p.z)}');
		}
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
