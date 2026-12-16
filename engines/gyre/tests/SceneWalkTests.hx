import helix.geometry.Aabb3d;
import helix.geometry.Ray3d;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Camera3d;
import helix.gyre.Node3d;
import helix.gyre.Scene;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneWalk;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;

/** A scene whose code is provided by the test: its enter, each fixed step and its update, each called with the scene. */
class WalkedScene extends LayeredScene {
	/** Gets or sets the code called in enter, or null. */
	public var onEnter:WalkedScene->Void = null;

	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:WalkedScene->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:WalkedScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);
}

/** Checks Gyre's scene walk and camera without the GPU: `Node3d`'s world transform, position and bounds through its parents; a node
	moved in fixed steps drawn between its last two steps, one moved in update drawn as it is, and one added or reset drawn at once; the
	walk computing a world matrix again only where a transform or a parent's changed; the camera's `project`, `computeRay` and
	`isInView` over the visible area of the design size; `follow`, placed at once, then smoothed the same at any frame rate, facing its
	target's drawn position, stopped by the pause, by null and by the target's disposal; and each part installed by its first use. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class SceneWalkTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-9):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var window:FakeWindow;

	// The fakes an application is constructed over, its window 100 by 75 logical pixels at a pixel ratio of 1.
	static function fakes(?options:ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var files = new FakeFileSystem();
		return {
			window: window,
			events: new FakeEvents(),
			graphics: new FakeGraphics(),
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: new FakeImageDecoder(),
			saveFiles: files,
			sources: [],
			polled: [files]
		};
	}

	// One frame of a number of seconds.
	static function frame(app:Application, seconds:Float):Void {
		system.now += seconds;
		app.frame();
	}

	// An application at a design of 100 by 75 with fixed steps of 0.1 s, its scene entered.
	static function started(scene:WalkedScene):Application {
		Application.createPlatform = fakes;
		var app = new Application({
			title: "Walk",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		app.start(scene);
		for (_ in 0...3)
			frame(app, .001);
		check(app.scene == scene, "the scene is entered");
		app.steps.reset();
		return app;
	}

	// A node's x as drawn now.
	static function drawnX(app:Application, node:Node3d):Float
		return SceneWalk.drawnWorld(node, app.interpolation, new Matrix4()).m12;

	static function computations():Void {
		var top = new Node3d();
		top.transform.position.set(1, 0, 0);
		Quaternion.fromAxisAngle(0, 1, 0, Math.PI / 2, top.transform.rotation);
		top.transform.scale.set(2, 2, 2);
		var leaf = top.add(new Node3d());
		leaf.transform.position.set(1, 0, 0);
		var p = leaf.computeWorldPosition();
		check(near(p.x, 1) && near(p.y, 0) && near(p.z, -2), 'a position through its parent: scaled, turned, then moved (${p.x}, ${p.y}, ${p.z})');
		var out = new Vector3();
		check(leaf.computeWorldPosition(out) == out, "computeWorldPosition writes into its out");
		var world = new Matrix4();
		check(leaf.computeWorld(world) == world
			&& near(world.m12, 1)
			&& near(world.m14, -2)
			&& near(world.m0, 0)
			&& near(world.m2, -2),
			"computeWorld composes the node's transform with its parent's");
		check(near(top.computeWorld().m12, 1) && near(top.computeWorld().m5, 2), "a node without a parent is its own transform");
		var box = new Aabb3d().set(1, 2, 3, 4, 5, 6);
		check(top.computeBounds(box) == null && box.minX == 1 && box.maxZ == 6, "nodes that don't draw don't have bounds, the out unchanged");
	}

	static function installation():Void {
		var scene = new WalkedScene();
		var app = started(scene);
		var node = scene.world.root.add(new Node3d());
		for (_ in 0...3)
			frame(app, .25);
		check(Application.recordSteps == null && Renderer.walk3d == null, "the steps' records and the walk aren't installed before use");
		check(node.steps == null && node.drawnWorld == null, "a node isn't recorded or placed before");
		scene.world.camera.project(0, 0, 0);
		check(Application.recordSteps != null
			&& Reflect.compareMethods(Application.stepsEnded, helix.gyre.SceneLayer.endLayerSteps)
			&& SceneWalk.followInWalk == null
			&& Renderer.walk3d == null,
			"project installs the steps' records alone");
		frame(app, .25);
		check(node.steps != null && node.drawnWorld == null, "the steps are recorded from then");
		scene.world.camera.follow(node, 0, 1, 1);
		check(Renderer.walk3d != null && SceneWalk.followInWalk != null, "follow installs the walk and the follow after the steps");
		frame(app, .001);
		check(node.drawnWorld != null && node.placed, "the walk places the nodes");
	}

	static function interpolation():Void {
		var scene = new WalkedScene();
		var moved:Node3d = null,
			child:Node3d = null,
			turned:Node3d = null,
			still:Node3d = null;
		var teleport = false,
			adding = false,
			added:Node3d = null,
			updateX = Math.NaN;
		scene.onEnter = s -> {
			moved = s.world.root.add(new Node3d());
			child = moved.add(new Node3d());
			child.transform.position.set(0, 1, 0);
			turned = s.world.root.add(new Node3d());
			still = s.world.root.add(new Node3d());
			still.transform.position.set(5, 0, 0);
		};
		scene.onStep = s -> {
			moved.transform.position.x += 1;
			turned.transform.yaw(.2);
			if (teleport) {
				moved.transform.position.x = 100;
				moved.resetInterpolation();
				teleport = false;
			}
			if (adding) {
				added = s.world.root.add(new Node3d());
				added.transform.position.set(7, 0, 0);
				adding = false;
			}
		};
		scene.onUpdate = s -> if (!Math.isNaN(updateX)) still.transform.position.x = updateX;
		var app = started(scene);
		check(near(drawnX(app, moved), 0) && near(drawnX(app, child), 0), "a node added in enter is drawn where it is");
		frame(app, .25);
		check(near(moved.transform.position.x, 2), "two steps of 0.1 in a frame of 0.25 s");
		check(near(app.interpolation, .5) && near(drawnX(app, moved), 1.5, 1e-6),
			'a node moved in fixed steps is drawn halfway between its last two steps (${drawnX(app, moved)})');
		check(near(drawnX(app, child), 1.5, 1e-6), "a child is drawn with its parent's drawn place");
		check(near(moved.computeWorldPosition().x, 2), "computeWorldPosition reads the transform as set");
		check(near(drawnX(app, still), 5), "a node the steps don't move is drawn where it is");
		var r = SceneWalk.drawnWorld(turned, app.interpolation, new Matrix4());
		var angle = Math.atan2(-r.m2, r.m0);
		check(near(angle, .3, 1e-6), 'a turn is drawn halfway too ($angle)');
		frame(app, .025);
		check(near(drawnX(app, moved), 1.75, 1e-6), "a frame without a step moves on by the fraction");
		updateX = 9;
		frame(app, .025);
		check(near(drawnX(app, still), 9), "a node moved in update is drawn as it is");
		frame(app, .1);
		check(near(drawnX(app, still), 9), "and stays there through the next step");
		teleport = true;
		frame(app, .1);
		check(near(drawnX(app, moved), 100), "a node reset in a step is drawn at its new place at once");
		frame(app, .15);
		check(near(drawnX(app, moved), 100.5, 1e-6), 'and is drawn between its steps from the next (${drawnX(app, moved)})');
		adding = true;
		frame(app, .1);
		check(added != null && near(drawnX(app, added), 7), "a node added in a step is drawn at its place at once");
		moved.transform.position.x = 50;
		moved.resetInterpolation();
		check(near(drawnX(app, moved), 50), "resetInterpolation in update places it at once");
		var before = drawnX(app, turned);
		scene.paused = true;
		frame(app, .05);
		check(near(drawnX(app, moved), 50) && near(drawnX(app, turned), before), "a paused scene's nodes stay where they are drawn");
	}

	static function drawn():Void {
		var scene = new WalkedScene();
		var moved:Node3d = null, child:Node3d = null, still:Node3d = null;
		var stepWorld = Math.NaN,
			updateWorld = Math.NaN,
			updateDrawn = Math.NaN;
		scene.onEnter = s -> {
			moved = s.world.root.add(new Node3d());
			child = moved.add(new Node3d());
			child.transform.position.set(0, 0, 2);
			still = s.world.root.add(new Node3d());
			still.transform.position.set(5, 0, 0);
		};
		scene.onStep = s -> {
			moved.transform.position.x += 1;
			moved.transform.yaw(.2);
			stepWorld = moved.computeWorldPosition().x;
		};
		scene.onUpdate = s -> {
			updateWorld = moved.computeWorldPosition().x;
			updateDrawn = moved.computeDrawnPosition().x;
		};
		var app = started(scene);
		// The parts installed by the tests before are removed, so the test starts as an application does.
		Application.recordSteps = null;
		Application.stepsEnded = null;
		Renderer.walk3d = null;
		SceneWalk.followInWalk = null;
		SceneWalk.fraction = 0;
		var out = new Vector3();
		check(moved.computeDrawnPosition(out) == out
			&& near(out.x, 0), "computeDrawnPosition writes into its out, the world position before a step");
		check(Application.recordSteps != null && Renderer.walk3d == null, "computeDrawnPosition installs the steps' records alone");
		frame(app, .25);
		check(near(stepWorld, 2) && near(updateWorld, 2), "the world position is the same in fixedUpdate and update");
		check(near(updateDrawn, 1.5, 1e-6), 'the drawn position in update is between the last two steps ($updateDrawn)');
		var p = child.computeDrawnPosition();
		var expected = SceneWalk.drawnWorld(child, app.interpolation, new Matrix4());
		check(near(p.x, expected.m12) && near(p.z, expected.m14) && !near(p.x, child.computeWorldPosition().x, 1e-3),
			"a node under one moved in steps is drawn with it");
		check(near(still.computeDrawnPosition().x, 5)
			&& near(still.computeWorldPosition().x, 5), "a node the steps don't move is drawn at its world position");

		var forward = moved.computeWorldDirection(0, 0, -1);
		check(near(forward.length, 1) && near(Math.atan2(-forward.x, -forward.z), .4, 1e-6),
			'computeWorldDirection turns a local direction by the transforms as set (${forward.x}, ${forward.z})');
		var seen = moved.computeDrawnDirection(0, 0, -1, out);
		check(seen == out && near(seen.length, 1) && near(Math.atan2(-seen.x, -seen.z), .3, 1e-6),
			"computeDrawnDirection turns it as drawn, between the steps");
		moved.transform.scale.set(3, 3, 3);
		check(near(moved.computeWorldDirection(0, 0, -1).length, 1), "a scaled node's direction is normalized");
		check(near(moved.computeWorldDirection(0, 0, 0).length, 0), "a direction of length 0 stays 0");
		moved.transform.scale.set(1, 1, 1);
		var loose = new Node3d();
		loose.transform.position.set(4, 5, 6);
		var q = loose.computeDrawnPosition();
		check(near(q.x, 4) && near(q.y, 5) && near(q.z, 6), "a node outside a scene is drawn at its world position");
	}

	static function followOrder():Void {
		var scene = new WalkedScene();
		var target:Node3d = null,
			stepping = false,
			moveInUpdate = Math.NaN,
			cameraInUpdate = Math.NaN,
			projected:Vector3 = null;
		scene.onEnter = s -> target = s.world.root.add(new Node3d());
		scene.onStep = s -> if (stepping) target.transform.position.x += 1;
		scene.onUpdate = s -> {
			if (!Math.isNaN(moveInUpdate))
				target.transform.position.x = moveInUpdate;
			if (!Math.isNaN(cameraInUpdate))
				s.world.camera.transform.position.x = cameraInUpdate;
			if (projected != null) {
				var at = target.computeDrawnPosition();
				s.world.camera.project(at.x, at.y, at.z, projected);
			}
		};
		var app = started(scene);
		var camera = scene.world.camera;
		camera.followSmoothing = 0;
		camera.follow(target, 0, 10, 10);
		frame(app, .001);

		// project in update reads this frame's follow.
		stepping = true;
		projected = new Vector3();
		app.steps.reset();
		frame(app, .25);
		check(near(projected.x, 50, 1e-6) && near(projected.y, 37.5, 1e-6),
			'project in update reads the camera followed this frame, its target at the centre (${projected.x}, ${projected.y})');
		frame(app, .06);
		check(near(projected.x, 50, 1e-6), "and again in a frame without a step");
		stepping = false;
		projected = null;

		// A smoothed follow advances once a frame when update moves the target.
		camera.followSmoothing = .15;
		for (_ in 0...200)
			frame(app, .02);
		var start = camera.transform.position.x;
		var from = target.transform.position.x;
		check(near(start, from, 1e-6), "the camera reached its target");
		moveInUpdate = from + 10;
		frame(app, .02);
		var expected = start + 10 * (1 - Math.exp(-3 * .02 / camera.followSmoothing));
		check(near(camera.transform.position.x, expected, 1e-9),
			'a target moved in update is followed once a frame, not twice (${camera.transform.position.x}, $expected)');
		var after = camera.transform.position.x;
		frame(app, .02);
		var gap = from + 10 - after;
		expected = after + gap * (1 - Math.exp(-3 * .02 / camera.followSmoothing));
		check(near(camera.transform.position.x, expected, 1e-9), "and the next frame advances once from there");
		moveInUpdate = Math.NaN;

		// A camera moved in update is followed from where update placed it.
		camera.followSmoothing = 0;
		frame(app, .02);
		camera.followSmoothing = .15;
		var want = camera.transform.position.x;
		cameraInUpdate = want - 4;
		frame(app, .02);
		expected = want - 4 + 4 * (1 - Math.exp(-3 * .02 / camera.followSmoothing));
		check(near(camera.transform.position.x, expected, 1e-9),
			'a camera moved in update is followed from there, once (${camera.transform.position.x}, $expected)');
		cameraInUpdate = Math.NaN;

		// A follow started in update is applied by the walk, at once.
		var other:Node3d = null;
		scene.onStep = null;
		other = scene.world.root.add(new Node3d());
		other.transform.position.set(-20, 0, 0);
		scene.onUpdate = s -> if (s.world.camera.target != other) s.world.camera.follow(other, 0, 10, 10);
		frame(app, .02);
		check(near(camera.transform.position.x, -20)
			&& near(camera.transform.position.z, 10), "a follow started in update places the camera at once");
		scene.onUpdate = null;
		frame(app, .02);
		check(near(camera.transform.position.x, -20), "and stays");
	}

	static function walk():Void {
		var scene = new WalkedScene();
		var top:Node3d = null,
			middle:Node3d = null,
			leaf:Node3d = null,
			other:Node3d = null;
		scene.onEnter = s -> {
			top = s.world.root.add(new Node3d());
			middle = top.add(new Node3d());
			middle.transform.position.set(0, 1, 0);
			leaf = middle.add(new Node3d());
			leaf.transform.position.set(0, 0, 1);
			other = s.world.root.add(new Node3d());
			s.world.camera.follow(other, 0, 1, 1);
		};
		var app = started(scene);
		frame(app, .001);
		check(near(leaf.drawnWorld.m13, 1) && near(leaf.drawnWorld.m14, 1), "the walk composes a node's world through its parents");
		// A mark in each world matrix indicates whether the walk computed it again.
		leaf.drawnWorld.m0 = 7;
		other.drawnWorld.m0 = 7;
		frame(app, .001);
		check(leaf.drawnWorld.m0 == 7 && other.drawnWorld.m0 == 7, "an unchanged node's world isn't computed again");
		top.transform.position.x = 2;
		frame(app, .001);
		check(near(leaf.drawnWorld.m0, 1) && near(leaf.drawnWorld.m12, 2) && other.drawnWorld.m0 == 7,
			"a parent's change computes its subtree again, and only it");
		leaf.drawnWorld.m0 = 7;
		leaf.transform.position.z = 3;
		frame(app, .001);
		check(near(leaf.drawnWorld.m0, 1) && near(leaf.drawnWorld.m14, 3), "a node's own change computes it again");
		middle.visible = false;
		top.transform.position.x = 4;
		frame(app, .001);
		check(!middle.placed && near(leaf.drawnWorld.m12, 2), "a subtree that isn't visible isn't placed");
		middle.visible = true;
		frame(app, .001);
		check(middle.placed && near(leaf.drawnWorld.m12, 4), "it is placed again once it is visible, with its parent's change");
		var moved = scene.world.root.add(leaf);
		moved.drawnWorld.m0 = 7;
		frame(app, .001);
		check(near(moved.drawnWorld.m0, 1) && near(moved.drawnWorld.m12, 0) && near(moved.drawnWorld.m13, 0), "a node moved to another parent is placed again");
		check(scene.world.camera.drawnFrustum != null && scene.world.camera.drawnFrustum.contains(0, 0, 0),
			"the walk retains the camera's frustum, its target in view");
	}

	static function camera():Void {
		var scene = new WalkedScene();
		var app = started(scene);
		var camera = scene.world.camera;
		var p = camera.project(0, 10, -5);
		check(near(p.x, 50) && near(p.y, 37.5) && p.z > 0 && p.z < 1, 'a point ahead of the camera is drawn at the view\'s centre (${p.x}, ${p.y}, ${p.z})');
		var out = new Vector3();
		check(camera.project(0, 11, -5, out) == out && out.y < 37.5 && near(out.x, 50), "a point above is drawn higher, into the out");
		check(camera.project(0, 10, 5).z > 1, "a point behind the camera has a depth above 1");
		var edge = 5 * Math.tan(Math.PI / 8);
		p = camera.project(0, 10 + edge, -5);
		check(near(p.y, 0, 1e-6), "the field of view spans the visible area's height");
		p = camera.project(edge * 100 / 75, 10, -5);
		check(near(p.x, 100, 1e-6), "and its width at the visible area's aspect");
		var ray = camera.computeRay(50, 37.5);
		check(near(ray.origin.y, 10) && near(ray.direction.z, -1) && near(ray.direction.x, 0), "the ray through the centre is the camera's forward");
		var seen = camera.project(1, 7, -9);
		var through = camera.computeRay(seen.x, seen.y, new Ray3d());
		var t = (-9 - through.origin.z) / through.direction.z;
		check(near(through.origin.x + through.direction.x * t, 1, 1e-6) && near(through.origin.y + through.direction.y * t, 7, 1e-6),
			"the ray through a projected point passes through the point");
		check(camera.isInView(0, 10, -5) && !camera.isInView(0, 10, 5), "a point ahead is in view, one behind isn't");
		var side = edge * 100 / 75;
		check(!camera.isInView(side + .5, 10, -5) && camera.isInView(side + .5, 10, -5, 1), "a margin counts a point near the view as in it");
		check(!camera.isInView(0, 10, -2000), "a point past far isn't in view");
		camera.fieldOfView = Math.PI / 2;
		p = camera.project(0, 15, -5);
		check(near(p.y, 0, 1e-6), "the field of view is read at each call");
		camera.fieldOfView = Math.PI / 4;

		// The view follows the window's fit: Expand grows the visible area across in a wider window.
		window.logicalWidth = 200;
		p = camera.project(0, 10, -5);
		check(near(p.x, 50) && near(app.window.visibleX, -50), 'the centre stays the design\'s in a wider window (${p.x})');
		p = camera.project(edge * 200 / 75, 10, -5);
		check(near(p.x, 150, 1e-6), "the view widens with the visible area, its height retained");
		window.logicalWidth = 100;

		// A camera under a parent.
		var rig = scene.world.root.add(new Node3d());
		rig.transform.position.set(0, 0, 10);
		rig.add(camera);
		p = camera.project(0, 10, 5);
		check(near(p.x, 50) && near(p.y, 37.5), "a camera under a parent is placed through it");

		var loose = new Camera3d();
		p = loose.project(0, 0, -5);
		check(near(p.x, .5) && near(p.y, .5), "a camera outside a played scene projects over a square of 1 by 1");
	}

	static function follow():Void {
		var scene = new WalkedScene();
		var target:Node3d = null, stepping = false;
		scene.onEnter = s -> target = s.world.root.add(new Node3d());
		scene.onStep = s -> if (stepping) target.transform.position.x += 1;
		var app = started(scene);
		var camera = scene.world.camera;
		camera.follow(target, 0, 10, 10);
		frame(app, .001);
		var at = camera.computeWorldPosition();
		check(near(at.x, 0) && near(at.y, 10) && near(at.z, 10), "the follow's first frame places the camera at once");
		var p = camera.project(0, 0, 0);
		check(near(p.x, 50, 1e-6) && near(p.y, 37.5, 1e-6), "the camera faces its target");
		target.transform.position.x = 10;
		target.resetInterpolation();
		var total = 0.;
		for (seconds in [.01, .03, .06]) {
			frame(app, seconds);
			total += seconds;
		}
		var expected = 10 * (1 - Math.exp(-3 * total / camera.followSmoothing));
		check(near(camera.transform.position.x, expected, 1e-9),
			'the camera covers the gap by its smoothing, the same at any frame rate (${camera.transform.position.x}, $expected)');
		p = camera.project(10, 0, 0);
		check(near(p.x, 50, 1e-6) && near(p.y, 37.5, 1e-6), "the camera faces its target as it moves");
		for (_ in 0...100)
			frame(app, .02);
		check(near(camera.transform.position.x, 10, 1e-6), "it reaches its target");
		check(1 - Math.exp(-3) > .95, "followSmoothing's seconds cover most of the gap");

		camera.followSmoothing = 0;
		target.transform.position.x = 20;
		frame(app, .001);
		check(near(camera.transform.position.x, 20), "without smoothing the camera is moved at once");

		// The drawn position is followed.
		stepping = true;
		app.steps.reset();
		frame(app, .25);
		check(near(camera.transform.position.x, 21.5, 1e-6), 'the camera follows the drawn position between steps (${camera.transform.position.x})');
		stepping = false;

		// The pause.
		camera.followSmoothing = .15;
		scene.paused = true;
		target.transform.position.x = 30;
		frame(app, .1);
		var held = camera.transform.position.x;
		check(near(held, 21.5, 1e-6), "a paused scene's layer's camera doesn't follow");
		camera.processMode = Always;
		frame(app, .1);
		check(camera.transform.position.x > held, "a camera running Always follows while paused");
		scene.paused = false;
		camera.processMode = Inherit;

		// The camera under a parent.
		camera.followSmoothing = 0;
		var rig = scene.world.root.add(new Node3d());
		rig.transform.position.set(5, 0, 0);
		rig.transform.yaw(1);
		rig.add(camera);
		frame(app, .001);
		at = camera.computeWorldPosition();
		check(near(at.x, 30, 1e-6) && near(at.y, 10, 1e-6) && near(at.z, 10, 1e-6),
			'a camera under a parent is placed in the world (${at.x}, ${at.y}, ${at.z})');
		p = camera.project(30, 0, 0);
		check(near(p.x, 50, 1e-6) && near(p.y, 37.5, 1e-6), "and faces its target");

		// Stopping.
		camera.follow(null, 0, 0, 0);
		target.transform.position.x = 40;
		frame(app, .001);
		check(near(camera.computeWorldPosition().x, 30, 1e-6) && camera.target == null, "follow(null) stops following");
		camera.follow(target, 0, 10, 10);
		frame(app, .001);
		target.dispose();
		frame(app, .001);
		check(camera.target == null, "a disposed target stops the follow");
	}

	static function main():Void {
		computations();
		installation();
		drawn();
		interpolation();
		walk();
		camera();
		follow();
		followOrder();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
