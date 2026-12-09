package helix.gyre.renderer;

import helix.math.Matrix3;

/** A 2D camera's follow (`Camera2d.follow`): the camera moved toward its target's drawn position plus its offset after the fixed steps,
	before `update`, through the dead zone and the smoothing, confined to the bounds, and applied again before the draw only when `update`
	moved the target or the camera, changed the offset or set another target, starting from where the camera was before the first
	application, so a smoothed follow advances once a frame. Installed by the first follow, as the 3D camera's follow is (`SceneWalk`). */
@:noCompletion
@:allow(helix.gyre)
class Follow2d {
	// The follow's rate, per followSmoothing's seconds: after followSmoothing, e^-3 of the gap is left, so 95% of it is covered.
	static inline final FOLLOW_RATE = 3.;

	// A camera's follow record (Camera2d.followRecord): its position before the follow after the steps, after it, then what it read: the
	// target's drawn position and the offset.
	static inline final BEFORE = 0;
	static inline final AFTER = 2;
	static inline final READ = 4;
	static inline final READ_COUNT = 4;
	static inline final RECORD = READ + READ_COUNT;

	// What the follow read before the draw, compared with the record, and the matrices the target's and the parent's drawn worlds are
	// written to.
	static final read:Array<Float> = [for (_ in 0...READ_COUNT) 0.];
	static final targetWorld:Matrix3 = new Matrix3();
	static final parentWorld:Matrix3 = new Matrix3();
	static final inverse:Matrix3 = new Matrix3();

	// Installs the follow after the steps and before the draw.
	static function install():Void {
		if (Walk2d.followAfterSteps == null) {
			Walk2d.followAfterSteps = afterSteps;
			Walk2d.followBeforeDraw = beforeDraw;
		}
	}

	// After a frame's fixed steps: the camera's follow applied, and recorded for the draw.
	static function afterSteps(camera:Camera2d):Void {
		camera.followApplied = false;
		var target = camera.target;
		var scene = camera.layer != null ? camera.layer.scene : null;
		if (target == null || target.disposed || scene == null || scene.owner == null)
			return;
		var record = camera.followRecord;
		if (record == null)
			record = camera.followRecord = [for (_ in 0...RECORD) 0.];
		var position = camera.transform.position;
		record[BEFORE] = position.x;
		record[BEFORE + 1] = position.y;
		camera.followedWasFollowing = camera.following;
		follow(camera, scene);
		record[AFTER] = position.x;
		record[AFTER + 1] = position.y;
		readFollow(camera, record, READ);
		camera.followApplied = true;
		camera.followedTarget = target;
	}

	// What the follow of a camera reads, written into an array from an index: the target's drawn position and the offset.
	static function readFollow(camera:Camera2d, into:Array<Float>, at:Int):Void {
		var t = Walk2d.drawnWorld(camera.target, Walk2d.fraction, targetWorld);
		into[at] = t.tx;
		into[at + 1] = t.ty;
		into[at + 2] = camera.followOffset.x;
		into[at + 3] = camera.followOffset.y;
	}

	// Before the draw: the follow applied again only when update moved the target, changed the offset or set another target, or when
	// the follow wasn't applied after this frame's steps (a follow started in update). Applied again, it starts from where the camera
	// was before the steps' follow, unless update moved the camera, so it advances once a frame.
	static function beforeDraw(camera:Camera2d):Void {
		var applied = camera.followApplied;
		camera.followApplied = false;
		var target = camera.target;
		var scene = camera.layer != null ? camera.layer.scene : null;
		if (target == null || scene == null || scene.owner == null)
			return;
		var record = camera.followRecord;
		var position = camera.transform.position;
		if (applied && target == camera.followedTarget && !target.disposed) {
			readFollow(camera, read, 0);
			var changed = false;
			for (i in 0...READ_COUNT)
				if (read[i] != record[READ + i]) {
					changed = true;
					break;
				}
			if (!changed)
				return;
			if (position.x == record[AFTER] && position.y == record[AFTER + 1]) {
				position.set(record[BEFORE], record[BEFORE + 1]);
				camera.following = camera.followedWasFollowing;
			}
		}
		follow(camera, scene);
	}

	// The camera moved toward its target's drawn position plus its offset: placed at once at the first frame of a follow, then through
	// the dead zone and the smoothing, confined to the bounds. Its seconds are the game's, or the real seconds when its process mode is
	// Always.
	static function follow(camera:Camera2d, scene:Scene):Void {
		var target = camera.target;
		if (target.disposed) {
			camera.target = null;
			return;
		}
		var t = Walk2d.drawnWorld(target, Walk2d.fraction, targetWorld);
		var wantX = t.tx + camera.followOffset.x,
			wantY = t.ty + camera.followOffset.y;
		var position = camera.transform.position;
		var parent = camera.parent != null ? Walk2d.drawnWorld(camera.parent, Walk2d.fraction, parentWorld) : null;
		var x = position.x, y = position.y;
		if (parent != null) {
			var px = x, py = y;
			x = parent.a * px + parent.c * py + parent.tx;
			y = parent.b * px + parent.d * py + parent.ty;
		}
		if (!camera.following) {
			x = wantX;
			y = wantY;
		} else {
			// The dead zone: the view's middle moved to place the target at the zone's edge once the target leaves the zone.
			var halfWidth = camera.deadZoneWidth / 2,
				halfHeight = camera.deadZoneHeight / 2;
			var gapX = wantX - x, gapY = wantY - y;
			wantX = gapX > halfWidth ? wantX - halfWidth : gapX < -halfWidth ? wantX + halfWidth : x;
			wantY = gapY > halfHeight ? wantY - halfHeight : gapY < -halfHeight ? wantY + halfHeight : y;
			if (camera.followSmoothing <= 0) {
				x = wantX;
				y = wantY;
			} else {
				var seconds = camera.effectiveProcessMode() == Always ? scene.owner.frameTime.realDelta : scene.time.delta;
				var k = seconds > 0 ? 1 - Math.exp(-FOLLOW_RATE * seconds / camera.followSmoothing) : 0;
				x += (wantX - x) * k;
				y += (wantY - y) * k;
			}
		}
		camera.following = true;
		if (camera.bounded) {
			Walk2d.readWindow(camera);
			x = Walk2d.boundX(camera, x);
			y = Walk2d.boundY(camera, y);
		}
		if (parent != null) {
			var undo = parent.invert(inverse);
			if (undo != null) {
				undo.transformPoint(x, y, position);
				return;
			}
		}
		position.set(x, y);
	}
}
