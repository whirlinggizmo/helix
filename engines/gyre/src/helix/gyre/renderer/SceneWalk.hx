package helix.gyre.renderer;

import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** The 3D layers' walk: each 3D node's place as drawn, between its last two fixed steps, and its world matrix, computed again only
	where its transform or a parent's changed.

	Installed by use. The steps' records (`recordSteps` and `endSteps`, `Application` hooks) are installed by the first read of a node's
	drawn place: `Node3d.computeDrawnPosition` and `computeDrawnDirection`, the camera's `follow`, `project`, `computeRay` and
	`isInView`. The follow is applied after the fixed steps, before `update` (`followAfterSteps`), and the frame's walk (`walk`, a
	`Renderer` hook) applies it again only when `update` moved the target or the camera; both are installed by the first `follow`.

	Each visible 3D layer is walked on its own. Before the screen's pass, last layer to first, each layer's follow is applied again, and
	once a light casts shadows, the layer is walked and its shadows' passes drawn (`ShadowPasses`, installed by the first light casting
	shadows). In the screen's pass, first layer to last, the depth is cleared when a layer was drawn before (`DepthClear`), the
	layer is walked unless its walk before the screen's pass is the last one, and its draws (`draw`, a `Renderer` hook) draw the models'
	opaque pass and the blended pass (`BlendedPass`). A walk computes the camera's view, then places the visible nodes of the layer's
	`root`, collecting the models' parts for the model pass (`ModelPass`), the lights (`SceneLights`, installed by the first light), the
	sprites (`SpriteDraws`, installed by the first `Sprite3d`) and the emitters (`EmitterDraws`, installed by the first
	`ParticleEmitter3d`). A layer's walk that isn't drawn next is forgotten by each part's `forgets` before the next walk. A layer's
	lights, shadows, sprites and emitters are its own tree's. The walk and its draws are installed by the first `follow`, the first
	`Model3d`, the first `Sprite3d` or the first `ParticleEmitter3d`. An application that doesn't read any of them doesn't link them. */
@:noCompletion
@:allow(helix.gyre)
class SceneWalk {
	// The values of a transform: its position, its rotation and its scale.
	static inline final VALUES = 10;

	// The follow's rate, per followSmoothing's seconds: after followSmoothing, e^-3 of the gap is left, so 95% of it is covered.
	static inline final FOLLOW_RATE = 3.;

	// A node's values as drawn, written by drawn.
	static final values:Array<Float> = [for (_ in 0...VALUES) 0.];
	// The matrices the drawn world is composed through, and the follow's.
	static final above:Matrix4 = new Matrix4();
	static final targetWorld:Matrix4 = new Matrix4();
	static final parentWorld:Matrix4 = new Matrix4();
	static final inverse:Matrix4 = new Matrix4();
	static final facing:Quaternion = new Quaternion();
	static final turned:Quaternion = new Quaternion();

	// The fraction of a step the nodes are drawn at this frame, read after the fixed steps (endSteps); 0 until then.
	static var fraction = 0.;

	// What the follow read in the walk, compared with what it read after the steps (Camera3d.followRecord), and the camera's drawn world
	// it is read through.
	static final followRead:Array<Float> = [for (_ in 0...FOLLOW_READ) 0.];
	static final cameraWorld:Matrix4 = new Matrix4();

	// What the follow reads: the target's drawn position (3), the offset (3) and the camera's drawn world (16).
	static inline final FOLLOW_READ = 22;
	// A camera's follow record (Camera3d.followRecord): its transform before the follow after the steps, at FOLLOWED_BEFORE, and after
	// it, at FOLLOWED_AFTER, then what that follow read, at FOLLOWED_READ.
	static inline final FOLLOWED_BEFORE = 0;
	static inline final FOLLOWED_AFTER = VALUES;
	static inline final FOLLOWED_READ = VALUES * 2;
	static inline final FOLLOW_RECORD = VALUES * 2 + FOLLOW_READ;

	// The layer whose nodes the last walk collected, until they are drawn; null once they are.
	static var walked:Null<Layer3d> = null;
	// What each part installed forgets of a walk's collection that isn't drawn, as a later walk replaces it, added by each part's
	// installation.
	static final forgets:Array<Void->Void> = [];

	// Installs the steps' records, by which a node moved in fixed steps is drawn between its last two steps.
	static function install():Void {
		if (Application.recordSteps == null) {
			Application.recordSteps = recordSteps;
			Application.stepsEnded = endSteps;
		}
	}

	// The parts each placed node that draws is collected by, and what draws them after the walk, set by the first model
	// (ModelPass.install); and the follow applied again in the walk, set by the first follow. Without initial values, as hxcpp resets a
	// static's initial value after the __init__s.
	static var collect:Null<(node:Node3d, world:Matrix4) -> Void>;
	static var drawCollected:Null<(renderer:Renderer, layer:Layer3d) -> Void>;
	static var followInWalk:Null<Layer3d->Void>;
	// The lights each placed light is collected by, and what starts the frame's lights before the walk, set by the first light
	// (SceneLights.install). Without initial values, as collect.
	static var collectLight:Null<(node:Node3d, world:Matrix4) -> Void>;
	static var startLights:Null<Void->Void>;
	// The sprites each placed sprite is collected by, set by the first sprite (SpriteDraws.install), and what draws the blended surfaces
	// and the sprites after the models' opaque pass, set by the first sprite or the first material blended (BlendedPass.install).
	// Without initial values, as collect.
	static var collectSprite:Null<(node:Node3d, world:Matrix4) -> Void>;
	static var drawBlended:Null<(renderer:Renderer, layer:Layer3d) -> Void>;
	// The emitters each placed emitter is collected by, set by the first emitter (EmitterDraws.install). Without an initial value, as
	// collect.
	static var collectEmitter:Null<(node:Node3d, world:Matrix4) -> Void>;
	// The shadows' passes after a layer's walk, before the screen's pass, and the layer's shadows read back before its draws in the
	// screen's pass, set by the first light whose castsShadows is set (ShadowPasses.install). Without initial values, as collect.
	static var castShadows:Null<(renderer:Renderer, layer:Layer3d) -> Void>;
	static var restoreShadows:Null<Layer3d->Void>;

	// Installs the frame's walk and its draws, and the steps' records the walk reads.
	static function installPlacing():Void {
		install();
		if (Renderer.walk3d == null) {
			Renderer.walk3d = walk;
			Renderer.draw3d = draw;
		}
	}

	// Installs the follow after the steps and in the frame's walk, and the walk.
	static function installWalk():Void {
		installPlacing();
		if (followInWalk == null) {
			followInWalk = followAfterUpdate;
			Application.stepsEnded = followLayersAfterSteps;
		}
	}

	// After a frame's fixed steps: the fraction of a step drawn now read.
	static function endSteps(scene:Scene):Void {
		var application = scene.owner;
		fraction = application != null ? application.interpolation : 0;
	}

	// After a frame's fixed steps: the fraction read, then each layer's camera's follow applied, so update reads the cameras as drawn
	// this frame.
	static function followLayersAfterSteps(scene:Scene):Void {
		endSteps(scene);
		for (layer in scene.layers)
			layer.followAfterSteps();
	}

	// After a frame's fixed steps: a 3D layer's camera's follow applied, and recorded for the walk.
	static function followAfterSteps(layer:Layer3d):Void {
		var camera = layer.camera;
		var target = camera.target;
		var scene = layer.scene;
		camera.followApplied = false;
		if (target == null || target.disposed || scene == null || scene.owner == null)
			return;
		var record = camera.followRecord;
		if (record == null)
			record = camera.followRecord = [for (_ in 0...FOLLOW_RECORD) 0.];
		write(camera.transform, record, FOLLOWED_BEFORE);
		camera.followedWasFollowing = camera.following;
		follow(camera, scene, fraction);
		write(camera.transform, record, FOLLOWED_AFTER);
		readFollow(camera, record, FOLLOWED_READ);
		camera.followApplied = true;
		camera.followedTarget = target;
	}

	// What the follow of a camera reads, written into an array from an index: the target's drawn position, the offset and the camera's
	// drawn world.
	static function readFollow(camera:Camera3d, into:Array<Float>, at:Int):Void {
		var t = drawnWorld(camera.target, fraction, targetWorld);
		into[at] = t.m12;
		into[at + 1] = t.m13;
		into[at + 2] = t.m14;
		var offset = camera.followOffset;
		into[at + 3] = offset.x;
		into[at + 4] = offset.y;
		into[at + 5] = offset.z;
		var c = drawnWorld(camera, fraction, cameraWorld);
		into[at + 6] = c.m0;
		into[at + 7] = c.m1;
		into[at + 8] = c.m2;
		into[at + 9] = c.m3;
		into[at + 10] = c.m4;
		into[at + 11] = c.m5;
		into[at + 12] = c.m6;
		into[at + 13] = c.m7;
		into[at + 14] = c.m8;
		into[at + 15] = c.m9;
		into[at + 16] = c.m10;
		into[at + 17] = c.m11;
		into[at + 18] = c.m12;
		into[at + 19] = c.m13;
		into[at + 20] = c.m14;
		into[at + 21] = c.m15;
	}

	// The follow in a layer's walk, after update: applied again only when update moved the target or the camera, changed the offset or
	// set another target, or when the follow wasn't applied after this frame's steps (a follow started in update). Applied again, it
	// starts from where the camera was before the steps' follow, unless update moved the camera, so it advances once a frame. The
	// fraction of a step is read from the application, not passed, as a Float passed through a function value is boxed natively.
	static function followAfterUpdate(layer:Layer3d):Void {
		var scene = layer.scene;
		var application = scene.owner;
		var fraction = application != null ? application.interpolation : 0;
		var camera = layer.camera;
		var target = camera.target;
		var applied = camera.followApplied;
		camera.followApplied = false;
		if (target == null)
			return;
		var record = camera.followRecord;
		if (applied && target == camera.followedTarget && !target.disposed) {
			readFollow(camera, followRead, 0);
			var changed = false;
			for (i in 0...FOLLOW_READ)
				if (followRead[i] != record[FOLLOWED_READ + i]) {
					changed = true;
					break;
				}
			if (!changed)
				return;
			write(camera.transform, values, 0);
			if (same(values, 0, record, FOLLOWED_AFTER)) {
				read(record, FOLLOWED_BEFORE, camera.transform);
				camera.following = camera.followedWasFollowing;
			}
		}
		follow(camera, scene, fraction);
	}

	// A transform's values read from an array, from an index.
	static function read(from:Array<Float>, at:Int, transform:Transform3d):Void {
		transform.position.set(from[at], from[at + 1], from[at + 2]);
		transform.rotation.set(from[at + 3], from[at + 4], from[at + 5], from[at + 6]);
		transform.scale.set(from[at + 7], from[at + 8], from[at + 9]);
	}

	// The scene's transforms recorded before its last fixed step of a frame (after false) or after it (after true): each layer's.
	static function recordSteps(scene:Scene, after:Bool):Void
		for (layer in scene.layers)
			layer.recordSteps(after);

	// A node's transform recorded, and its children's. A node recorded the first time, or placed at once since the last record, starts
	// and ends the step where it is: one added or reset before the step is drawn from there, one added or reset in the step at its new
	// place.
	static function record(node:Node3d, after:Bool):Void {
		var steps = node.steps;
		var fresh = steps == null;
		if (fresh)
			steps = node.steps = [for (_ in 0...VALUES * 2) 0.];
		if (fresh || node.snapped) {
			write(node.transform, steps, 0);
			write(node.transform, steps, VALUES);
		} else
			write(node.transform, steps, after ? VALUES : 0);
		node.snapped = false;
		for (child in node.children)
			record(child, after);
	}

	// A transform's values written into an array at an index.
	static function write(transform:Transform3d, into:Array<Float>, at:Int):Void {
		var p = transform.position,
			r = transform.rotation,
			s = transform.scale;
		into[at] = p.x;
		into[at + 1] = p.y;
		into[at + 2] = p.z;
		into[at + 3] = r.x;
		into[at + 4] = r.y;
		into[at + 5] = r.z;
		into[at + 6] = r.w;
		into[at + 7] = s.x;
		into[at + 8] = s.y;
		into[at + 9] = s.z;
	}

	// Whether the values at two indices are the same.
	static function same(a:Array<Float>, at:Int, b:Array<Float>, bAt:Int):Bool {
		for (i in 0...VALUES)
			if (a[at + i] != b[bAt + i])
				return false;
		return true;
	}

	// The node's transform as drawn now, written into values: between its last two steps by the fraction of a step since the last, or
	// as it is when it was changed outside the steps (in enter or update), placed at once, or not moved by the last step.
	static function drawn(node:Node3d, fraction:Float):Array<Float> {
		write(node.transform, values, 0);
		var steps = node.steps;
		if (node.snapped || steps == null || !same(values, 0, steps, VALUES) || same(steps, 0, steps, VALUES))
			return values;
		var f = fraction < 0 ? 0 : fraction > 1 ? 1 : fraction;
		// The position and the scale, linearly.
		for (i in 0...3) {
			values[i] = steps[i] + (steps[VALUES + i] - steps[i]) * f;
			values[i + 7] = steps[i + 7] + (steps[VALUES + i + 7] - steps[i + 7]) * f;
		}
		// The rotation the short way round, normalized (nlerp): a step's turn is small.
		var dot = 0.;
		for (i in 3...7)
			dot += steps[i] * steps[VALUES + i];
		var sign = dot < 0 ? -1 : 1, length = 0.;
		for (i in 3...7) {
			var v = steps[i] * (1 - f) + sign * steps[VALUES + i] * f;
			values[i] = v;
			length += v * v;
		}
		length = Math.sqrt(length);
		if (length > 0)
			for (i in 3...7)
				values[i] /= length;
		return values;
	}

	// The matrix of a transform's values: scaled, rotated, then moved, as Transform3d.toMatrix.
	static function toMatrix(v:Array<Float>, out:Matrix4):Matrix4 {
		var matrix = Matrix4.fromQuaternion(v[3], v[4], v[5], v[6], out);
		var sx = v[7], sy = v[8], sz = v[9];
		matrix.m0 *= sx;
		matrix.m1 *= sx;
		matrix.m2 *= sx;
		matrix.m4 *= sy;
		matrix.m5 *= sy;
		matrix.m6 *= sy;
		matrix.m8 *= sz;
		matrix.m9 *= sz;
		matrix.m10 *= sz;
		matrix.m12 = v[0];
		matrix.m13 = v[1];
		matrix.m14 = v[2];
		return matrix;
	}

	// A node's world matrix as drawn now, composed through its parents, computed on demand.
	static function drawnWorld(node:Node3d, fraction:Float, out:Matrix4):Matrix4 {
		toMatrix(drawn(node, fraction), out);
		var parent = node.parent;
		while (parent != null) {
			Matrix4.compose(out, toMatrix(drawn(parent, fraction), above), out);
			parent = parent.parent;
		}
		return out;
	}

	// A layer's work before the screen's pass: its camera's follow applied again when update changed what it read, then, once a light
	// casts shadows, the layer walked and its shadows' passes drawn.
	static function walk(renderer:Renderer, layer:Layer3d):Void {
		var scene = layer.scene;
		if (scene == null || scene.owner == null)
			return;
		if (followInWalk != null)
			followInWalk(layer);
		if (castShadows != null) {
			collectLayer(layer, scene.owner.interpolation);
			castShadows(renderer, layer);
		}
	}

	// A layer drawn in the screen's pass: the depth cleared when a layer was drawn before it, the layer walked unless its walk is the last
	// one, its shadows read back, then the parts the walk collected drawn: the opaque ones, then the blended ones and the sprites.
	static function draw(renderer:Renderer, layer:Layer3d, first:Bool):Void {
		var scene = layer.scene;
		if (scene == null || scene.owner == null)
			return;
		if (!first)
			renderer.useDepthClear().draw();
		if (walked != layer)
			collectLayer(layer, scene.owner.interpolation);
		walked = null;
		if (restoreShadows != null)
			restoreShadows(layer);
		if (drawCollected != null)
			drawCollected(renderer, layer);
		if (drawBlended != null)
			drawBlended(renderer, layer);
	}

	// A layer walked: the collection of an earlier walk that wasn't drawn forgotten, the camera's view computed, then each visible node
	// of the layer's root placed, its parts, lights, sprites and emitters collected.
	static function collectLayer(layer:Layer3d, fraction:Float):Void {
		if (walked != null)
			for (forget in forgets)
				forget();
		walked = layer;
		CameraView.computeDrawn(layer.camera, fraction);
		if (startLights != null)
			startLights();
		var root = layer.root;
		if (root.visible)
			place(root, null, false, fraction);
	}

	// A node placed: its world matrix computed again when its drawn transform or a parent's changed, or when it was added or shown again
	// since. Its visible children follow, and a child that isn't visible is computed again once it is.
	static function place(node:Node3d, parent:Null<Matrix4>, parentChanged:Bool, fraction:Float):Void {
		var now = drawn(node, fraction);
		if (node.snapped) {
			if (node.steps != null) {
				write(node.transform, node.steps, 0);
				write(node.transform, node.steps, VALUES);
			}
			node.snapped = false;
		}
		var kept = node.drawnValues, world = node.drawnWorld;
		if (kept == null) {
			kept = node.drawnValues = [for (_ in 0...VALUES) 0.];
			world = node.drawnWorld = new Matrix4();
			node.placed = false;
		}
		var changed = parentChanged || !node.placed || !same(now, 0, kept, 0);
		if (changed) {
			for (i in 0...VALUES)
				kept[i] = now[i];
			toMatrix(kept, world);
			if (parent != null)
				Matrix4.compose(world, parent, world);
			node.placed = true;
		}
		if (node.drawsParts)
			collect(node, world);
		if (node.lightKind > 0)
			collectLight(node, world);
		if (node.drawsSprite)
			collectSprite(node, world);
		if (node.drawsEmitter)
			collectEmitter(node, world);
		for (child in node.children)
			if (child.visible)
				place(child, world, changed, fraction);
			else
				child.placed = false;
	}

	// The camera moved toward its target's drawn position plus its offset, and turned to face the target. The first frame of a follow
	// places it at once. Its seconds are the game's, or the real seconds when its process mode is Always.
	static function follow(camera:Camera3d, scene:Scene, fraction:Float):Void {
		var target = camera.target;
		if (target == null)
			return;
		if (target.disposed) {
			camera.target = null;
			return;
		}
		var t = drawnWorld(target, fraction, targetWorld);
		var tx = t.m12, ty = t.m13, tz = t.m14;
		var offset = camera.followOffset;
		var wantX = tx + offset.x,
			wantY = ty + offset.y,
			wantZ = tz + offset.z;
		var position = camera.transform.position;
		var parent = camera.parent != null ? drawnWorld(camera.parent, fraction, parentWorld) : null;
		var x = position.x, y = position.y, z = position.z;
		if (parent != null) {
			// The camera's place in the world: its position through its parent's matrix.
			var px = x, py = y, pz = z;
			x = parent.m0 * px + parent.m4 * py + parent.m8 * pz + parent.m12;
			y = parent.m1 * px + parent.m5 * py + parent.m9 * pz + parent.m13;
			z = parent.m2 * px + parent.m6 * py + parent.m10 * pz + parent.m14;
		}
		if (!camera.following || camera.followSmoothing <= 0) {
			x = wantX;
			y = wantY;
			z = wantZ;
		} else {
			var seconds = camera.effectiveProcessMode() == Always ? scene.owner.frameTime.realDelta : scene.time.delta;
			var k = seconds > 0 ? 1 - Math.exp(-FOLLOW_RATE * seconds / camera.followSmoothing) : 0;
			x += (wantX - x) * k;
			y += (wantY - y) * k;
			z += (wantZ - z) * k;
		}
		camera.following = true;
		var rotation = camera.transform.rotation;
		Quaternion.fromLookRotation(tx - x, ty - y, tz - z, 0, 1, 0, facing);
		if (parent == null) {
			position.set(x, y, z);
			rotation.copyFrom(facing);
			return;
		}
		// Under a parent: the place and the turn in the parent's space.
		var undo = parent.invert(inverse);
		if (undo == null) {
			position.set(x, y, z);
			rotation.copyFrom(facing);
			return;
		}
		undo.transformPoint(x, y, z, position);
		Quaternion.compose(facing, parent.getRotation(turned).invert(turned), rotation);
		rotation.normalize(rotation);
	}
}
