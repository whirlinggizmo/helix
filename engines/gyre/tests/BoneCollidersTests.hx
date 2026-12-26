import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.gyre.Application;
import helix.gyre.Body3d;
import helix.gyre.Collider3d;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.Scene;
import helix.gyre.collision.Colliders3d;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;
import helix.gyre.BoxShape;
import helix.gyre.SphereShape;

/** Checks the colliders following a posed model's bones (`Model3d.createBoneColliders`) and a model posed in the fixed steps
	(`Animator3d.posesInSteps`), with the robot of Gyre's skinning example over the platform's fakes: a box for each bone that moves
	vertices, each of its vertices inside it in every pose, the model placed, turned, scaled and mirrored, tight at rest, and at least
	the size requested; not any before the data is ready; solid, so a ball rests on the robot's head and a ray meets it; and posed in the
	steps, the same collisions at 30, 60 and 144 frames a second to the bit, its animation advanced once a step at several steps a frame
	and not at a frame without one, drawn between its last two steps, and stopped while the scene is paused unless it runs Always. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(PosingTests)
class BoneCollidersTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static inline final STEP = 1 / 60;

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	// The robot's application entered, its colliders of earlier checks disposed.
	static function started():SteppedScene {
		for (collider in Colliders3d.live.copy())
			if (!collider.disposed)
				collider.dispose();
		var scene = new SteppedScene();
		Application.createPlatform = PosingTests.fakes;
		PosingTests.app = new Application({title: "Bones", designWidth: 160, designHeight: 90});
		PosingTests.app.start(scene);
		PosingTests.robot = PosingTests.app.resources.loadModelData("robot.glb");
		for (_ in 0...6)
			PosingTests.frame();
		check(PosingTests.robot.ready, "the robot is loaded");
		return scene;
	}

	static function robot(scene:Scene3dSteps):Model3d
		return scene.world.root.add(new Model3d(PosingTests.robot));

	// Each vertex of the robot, skinned in the model's pose, inside the box of the bone that moves it the most: returns the largest
	// share of a box's half side a vertex reaches, for a box that isn't padded.
	static function within(model:Model3d, colliders:Array<Collider3d>, message:String):Float {
		var skeleton:ModelSkeleton = cast model.posing;
		var data = skeleton.data;
		var byBone = new Map<Int, Collider3d>();
		for (collider in colliders)
			byBone.set(skeleton.findBone(collider.name), collider);
		var modelWorld = model.computeWorld();
		var reached = 0.;
		for (part in 0...data.meshes.length) {
			var skinIndex = data.meshSkinIndices[part];
			if (skinIndex < 0)
				continue;
			var mesh = data.meshes[part], skin = data.skins[skinIndex];
			for (v in 0...mesh.vertexCount) {
				var joint = -1, most = 0.;
				for (k in 0...4)
					if (mesh.weights[v * 4 + k] > most) {
						most = mesh.weights[v * 4 + k];
						joint = mesh.jointIndices[v * 4 + k];
					}
				var bone = skin.boneIndices[joint];
				var collider = byBone.get(bone);
				check(collider != null, '$message: a vertex\'s bone has a collider');
				var skinned = Matrix4.compose(Matrix4.compose(skin.inverseBinds[joint], skeleton.boneWorld(bone)), modelWorld);
				var p = skinned.transformPoint(mesh.positions[v * 3], mesh.positions[v * 3 + 1], mesh.positions[v * 3 + 2]);
				var local = collider.computeWorld().invert().transformPoint(p.x, p.y, p.z);
				var box = Std.downcast(collider.shape, BoxShape);
				switch box == null ? null : [box.width, box.height, box.depth] {
					case [w, h, d]:
						var share = Math.max(Math.abs(local.x) / (w / 2), Math.max(Math.abs(local.y) / (h / 2), Math.abs(local.z) / (d / 2)));
						var past = Math.max(Math.abs(local.x) - w / 2, Math.max(Math.abs(local.y) - h / 2, Math.abs(local.z) - d / 2));
						// The node's transform is the bone's place decomposed, within a float's rounding.
						check(past <= 1e-5, '$message: a vertex of ${collider.name} is inside its box: $past past it');
						reached = Math.max(reached, share);
					case _:
						check(false, "a bone's collider is a box");
				}
			}
		}
		return reached;
	}

	// The colliders follow the bones through a pose, the model placed in many ways.
	static function following():Void {
		var scene = started();
		for (place in [
			[0., 0, 0, 0, 1, 1, 1],
			[1, -.5, -2, .5, 1.5, 1.5, 1.5],
			[-2, 1, 3, -1.2, -1, 1, 1],
			[0, 0, 0, 2, .7, 1.3, -.9]
		]) {
			var model = robot(scene);
			model.transform.position.set(place[0], place[1], place[2]);
			Quaternion.fromAxisAngle(0, 1, 0, place[3], model.transform.rotation);
			model.transform.scale.set(place[4], place[5], place[6]);
			var colliders = model.createBoneColliders();
			check(colliders.length == 36, 'each bone that moves vertices has a collider: ${colliders.length}');
			var skeleton:ModelSkeleton = cast model.posing;
			for (collider in colliders) {
				check(collider.parent.name == collider.name
					&& collider.parent.parent == model, '${collider.name} is under its bone\'s node, under the model');
				check(!collider.isTrigger && collider.group == 1 && collider.enabled && !collider.isBody, "solid, of group 1");
				check(skeleton.findBone(collider.name) >= 0, "named for its bone");
			}
			var reached = within(model, colliders, 'at rest, $place');
			check(reached > 1 - 1e-6, 'and tight: $reached');
			model.animator.base.play("Robot_Punch", 0);
			for (k in 0...30) {
				PosingTests.frame(.05);
				within(model, colliders, 'punching, $place, frame $k');
			}
			model.animator.base.play("Robot_Dance", 0);
			for (k in 0...20) {
				PosingTests.frame(.07);
				within(model, colliders, 'dancing, $place, frame $k');
			}
			model.dispose();
		}
		// At least the size requested, in the model's units.
		var model = robot(scene);
		model.transform.scale.set(2, 2, 2);
		for (collider in model.createBoneColliders(.3)) {
			var world = collider.computeWorld();
			var box = Std.downcast(collider.shape, BoxShape);
			switch box == null ? null : [box.width, box.height, box.depth] {
				case [w, h, d]:
					var sides = [
						w * new Vector3(world.m0, world.m1, world.m2).length,
						h * new Vector3(world.m4, world.m5, world.m6).length,
						d * new Vector3(world.m8, world.m9, world.m10).length
					];
					// The model's scale of 2 applies.
					for (side in sides)
						check(side >= .6 - 1e-6, '${collider.name}: each side at least minSize in the model\'s units: $side');
				case _:
			}
		}
		model.dispose();
		// Not any before the data is ready, or without it.
		check(scene.world.root.add(new Model3d()).createBoneColliders().length == 0, "a model without data doesn't have bone colliders");
		var loading = scene.world.root.add(new Model3d(PosingTests.app.resources.loadModelData("later.glb")));
		check(loading.createBoneColliders().length == 0, "or one whose data isn't ready");
		var out = [scene.world.root.add(new Collider3d(new BoxShape(1, 1, 1)))];
		check(loading.createBoneColliders(out) == out && out.length == 0, "an array provided is emptied and returned");
		var added = robot(scene);
		check(added.createBoneColliders(0, out) == out && out.length == 36, "and the colliders written to it");
	}

	// The colliders are solid: a ball rests on the robot's head, and a ray meets it.
	static function solidity():Void {
		var scene = started();
		var model = robot(scene);
		var colliders = model.createBoneColliders();
		var ball = scene.world.root.add(new Body3d(new SphereShape(.3)));
		ball.transform.position.set(0, 8, 0);
		ball.gravity = 20;
		for (_ in 0...120)
			PosingTests.frame();
		check(ball.grounded && ball.floor != null && ball.floor.name == "Head", 'a ball rests on the robot\'s head: ${ball.transform.position.y}');
		ball.dispose();
		var hit = scene.world.castRay(new Ray3d().set(0, 10, 0, 0, -1, 0), 20);
		check(hit != null && hit.collider.name == "Head", "a ray meets the head's collider");
		var picked = scene.world.pickRay(new Ray3d().set(0, 10, 0, 0, -1, 0), new RayHit3d());
		check(picked == model, "and pickRay the model's triangles");
		for (collider in colliders)
			collider.isTrigger = true;
		check(scene.world.castRay(new Ray3d().set(0, 10, 0, 0, -1, 0), 20) == null, "a ray passes through them as triggers");
		check(scene.world.findColliders(0, 4, 0, .5).length > 0, "which are found");
	}

	// A ball beside a punching robot posed in the steps, at a frame rate: the ball's place and velocity, and the colliders' places, after
	// 180 steps.
	static function punched(framesPerSecond:Float, inSteps:Bool):Array<Float> {
		var scene = started();
		var floor = scene.world.root.add(new Collider3d(new BoxShape(40, 1, 40)));
		floor.transform.position.y = -.5;
		var model = robot(scene);
		model.animator.posesInSteps = inSteps;
		var colliders = model.createBoneColliders();
		model.animator.base.play("Robot_Punch", 0);
		var ball = scene.world.root.add(new Body3d(new SphereShape(.4)));
		ball.transform.position.set(-1.2, 2.6, 1.2);
		ball.gravity = 20;
		scene.steps = 0;
		while (scene.steps < 180)
			PosingTests.frame(1 / framesPerSecond);
		var p = ball.transform.position;
		var out = [p.x, p.y, p.z, ball.velocity.x, ball.velocity.y, ball.velocity.z];
		for (collider in colliders) {
			var world = collider.computeWorldPosition();
			out.push(world.x);
			out.push(world.y);
			out.push(world.z);
		}
		return out;
	}

	static function same(a:Array<Float>, b:Array<Float>):Bool {
		for (i in 0...a.length)
			if (a[i] != b[i])
				return false;
		return a.length == b.length;
	}

	// Posed in the steps, the collisions don't depend on the frame rate.
	static function rates():Void {
		var at60 = punched(60, true),
			at30 = punched(30, true),
			at144 = punched(144, true);
		check(same(at60, at30) && same(at60, at144), 'posed in the steps, the same collisions at 30, 60 and 144 frames a second: $at30, $at60, $at144');
		check(Math.abs(at60[0] + 1.2) > .05 || Math.abs(at60[2] - 1.2) > .05, 'the punch moved the ball: $at60');
		var after30 = punched(30, false), after144 = punched(144, false);
		check(!same(after30, after144), "posed after update, they differ with it");
	}

	// The animation advances once a step, and the model is drawn between its last two steps.
	static function steps():Void {
		var scene = started();
		var model = robot(scene);
		check(!model.animator.posesInSteps, "a model isn't posed in the steps by default");
		model.animator.posesInSteps = true;
		model.animator.base.play("Robot_Punch", 0);
		var node = model.createBoneNode("LowerArm.R");
		PosingTests.app.steps.reset();
		scene.steps = 0;
		var time = model.animator.base.time;
		PosingTests.frame(STEP * 3);
		check(scene.steps == 3 && near(model.animator.base.time, time + 3 * STEP, 1e-12),
			'at three steps a frame, it advances at each: ${model.animator.base.time}');
		time = model.animator.base.time;
		PosingTests.frame(STEP / 3);
		check(scene.steps == 3 && model.animator.base.time == time, "at a frame without a step it doesn't");
		PosingTests.frame(STEP * 2 / 3);
		var skeleton:ModelSkeleton = cast model.posing;
		var bone = skeleton.findBone("LowerArm.R");
		// The steps' places, read as the next steps begin: after update the places are those drawn.
		PosingTests.app.steps.advance(0);
		var before = skeleton.boneWorld(bone).getTranslation();
		PosingTests.frame(STEP);
		PosingTests.app.steps.advance(0);
		var after = skeleton.boneWorld(bone).getTranslation();
		check(before.distance(after) > 1e-4, "the arm moves in a step");
		var world = model.computeBoneWorld("LowerArm.R").getTranslation();
		check(world.distance(after) < 1e-9, "computeBoneWorld returns the last step's place");
		// Half a step later, without a step, the drawn places are between the two.
		PosingTests.frame(STEP / 2);
		var drawn = skeleton.boneWorld(bone).getTranslation();
		var middle = new Vector3((before.x + after.x) / 2, (before.y + after.y) / 2, (before.z + after.z) / 2);
		check(drawn.distance(middle) < .25 * before.distance(after), 'half a step later it is drawn between its last two steps: $drawn, $middle');
		PosingTests.app.steps.advance(0);
		check(skeleton.boneWorld(bone).getTranslation().distance(after) == 0, "and as the next steps begin its bones are the step's again");
		var nodeDrawn = node.computeDrawnPosition();
		var nodeAt = node.computeWorldPosition();
		check(nodeDrawn.distance(nodeAt) > 1e-6, "a node following a bone is drawn between its steps too");
		// Paused, it stops, unless it runs Always.
		scene.paused = true;
		time = model.animator.base.time;
		for (_ in 0...5)
			PosingTests.frame(STEP);
		check(model.animator.base.time == time, "a paused scene's model posed in the steps stops");
		model.processMode = Always;
		PosingTests.frame(STEP * 2);
		check(near(model.animator.base.time, time + 2 * STEP, 1e-9),
			'one that runs Always advances on the real clock\'s steps: ${model.animator.base.time - time}');
		scene.paused = false;
		model.processMode = Inherit;
		// Another posed in the steps continues to be drawn between its own steps as the first is set false.
		// The frame after a paused one is discarded.
		PosingTests.frame(STEP);
		var other = robot(scene);
		other.animator.posesInSteps = true;
		other.animator.base.play("Robot_Dance", 0);
		PosingTests.app.steps.reset();
		var otherSkeleton:ModelSkeleton = cast other.posing;
		var hips = otherSkeleton.findBone("LowerArm.L");
		PosingTests.frame(STEP);
		PosingTests.frame(STEP);
		model.animator.posesInSteps = false;
		PosingTests.app.steps.advance(0);
		var from = otherSkeleton.boneWorld(hips).getTranslation();
		PosingTests.frame(STEP);
		PosingTests.app.steps.advance(0);
		var to = otherSkeleton.boneWorld(hips).getTranslation();
		PosingTests.frame(STEP / 2);
		var between = otherSkeleton.boneWorld(hips).getTranslation();
		var halfway = new Vector3((from.x + to.x) / 2, (from.y + to.y) / 2, (from.z + to.z) / 2);
		check(from.distance(to) > 1e-4 && between.distance(halfway) < .25 * from.distance(to),
			'another model posed in the steps is drawn between its own steps: ${between.distance(halfway)} of ${from.distance(to)}');
		model.animator.posesInSteps = true;
		other.dispose();
		// Set false, it is posed after update again.
		model.animator.posesInSteps = false;
		time = model.animator.base.time;
		PosingTests.frame(STEP / 3);
		check(near(model.animator.base.time, time + STEP / 3, 1e-12), "set false, it advances by each frame");
	}

	static function main():Void {
		following();
		solidity();
		rates();
		steps();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}

/** A scene with one 3D layer, counting its fixed steps. */
class SteppedScene extends Scene {
	/** Gets the scene's 3D layer, added as the scene is created. */
	public final world = new helix.gyre.SceneLayer3d();

	/** Gets or sets the count of fixed steps. */
	public var steps = 0;

	/** Creates the scene and adds its layer. */
	public function new() {
		super();
		addSceneLayer(world);
	}

	override public function fixedUpdate(step:Float):Void
		steps++;
}

typedef Scene3dSteps = SteppedScene;
