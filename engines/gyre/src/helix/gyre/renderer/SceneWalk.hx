package helix.gyre.renderer;

import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** The scene's walk: each 3D node's place as drawn, between its last two fixed steps, and its world matrix, computed again only where
	its transform or a parent's changed.

	Installed by use. The steps' records (`recordSteps`, an `Application` hook) are installed by the first read of a node's drawn place:
	the camera's `follow`, `project`, `computeRay` and `isInView`. The frame's walk (`walk`, a `Renderer` hook) is installed by the first
	`follow`: it applies the follow, then places the visible nodes of the scene's `root` and computes the camera's view. An application
	that doesn't read either doesn't link them. */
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

	// Installs the steps' records, by which a node moved in fixed steps is drawn between its last two steps.
	static function install():Void {
		if (Application.recordSteps == null)
			Application.recordSteps = recordSteps;
	}

	// Installs the frame's walk, and the steps' records it reads.
	static function installWalk():Void {
		install();
		if (Renderer.walk3d == null)
			Renderer.walk3d = walk;
	}

	// The scene's transforms recorded before its last fixed step of a frame (after false) or after it (after true).
	static function recordSteps(scene:Scene, after:Bool):Void
		record(scene.root, after);

	// A node's transform recorded, and its children's. A node recorded the first time, or placed at once, starts and ends the step where
	// it is.
	static function record(node:Node3d, after:Bool):Void {
		var steps = node.steps;
		if (steps == null) {
			steps = node.steps = [for (_ in 0...VALUES * 2) 0.];
			write(node.transform, steps, 0);
			write(node.transform, steps, VALUES);
		} else if (after && node.snapped) {
			write(node.transform, steps, 0);
			write(node.transform, steps, VALUES);
		} else
			write(node.transform, steps, after ? VALUES : 0);
		if (after)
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

	// The frame's walk: the camera's follow applied, then each visible node of the scene's root placed, and the camera's view computed.
	static function walk(renderer:Renderer, scene:Scene):Void {
		var application = scene.owner;
		if (application == null)
			return;
		var fraction = application.interpolation;
		follow(scene.camera, scene, fraction);
		var root = scene.root;
		if (root.visible)
			place(root, null, false, fraction);
		CameraView.computeDrawn(scene.camera, fraction);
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
