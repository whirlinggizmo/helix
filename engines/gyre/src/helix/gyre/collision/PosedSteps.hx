package helix.gyre.collision;

import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** The models posed in the fixed steps (`Animator3d.posesInSteps`): their part of each fixed step, first, each advanced by the step and
	posed and the nodes following its bones placed, before the bodies move; and, after each frame's `update`, each drawn between its last
	two steps. Added by the first assignment of `Animator3d.posesInSteps`, so an application without one doesn't contain it.

	Such a model's skeleton is removed from the frame's advance (`ModelSkeleton.posed`) while it is posed in the steps. Its bones' places
	are the last step's during the steps and `update`; after `update` they are replaced by those drawn between the steps, which the
	renderer reads, and restored as the next frame's steps begin. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelSkeleton)
@:access(helix.gyre.Model3d)
@:access(helix.gyre.Application)
class PosedSteps extends StepPart {
	// The models' part of each fixed step, in an application that assigns posedInSteps.
	static function __init__():Void
		CollisionSteps.addPart(new PosedSteps());

	// The skeletons posed in the steps, and each one's poses. Without initial values, as Application's hooks: created by the first.
	static var skeletons:Null<Array<ModelSkeleton>>;
	static var poses:Null<Array<StepPoses>>;
	// The frame's advance of the other posed models, which drawAll calls first.
	static var advanceOthers:Null<Scene->Void>;

	function new() {
		super(0);
		isAnimation = true;
	}

	// A model is posed in the steps from now: its skeleton removed from the frame's advance.
	static function take(model:Model3d):Void {
		var skeleton = model.useSkeleton();
		if (skeletons == null) {
			skeletons = [];
			poses = [];
		}
		if (skeletons.indexOf(skeleton) >= 0)
			return;
		if (advanceOthers == null) {
			advanceOthers = Application.advanceSkeletons;
			Application.advanceSkeletons = drawAll;
		}
		ModelSkeleton.posed.remove(skeleton);
		skeletons.push(skeleton);
		poses.push(new StepPoses());
	}

	// A model is posed after update again: its skeleton returned to the frame's advance, its places the last step's.
	static function release(model:Model3d):Void {
		if (skeletons == null || model.posing == null)
			return;
		var skeleton:ModelSkeleton = cast model.posing;
		var index = skeletons.indexOf(skeleton);
		if (index < 0)
			return;
		restore(skeleton, poses[index]);
		skeletons.splice(index, 1);
		poses.splice(index, 1);
		if (!skeleton.disposed)
			ModelSkeleton.posed.push(skeleton);
	}

	// The skeletons of disposed models forgotten.
	static function forgetDisposed():Void {
		var kept = 0;
		for (i in 0...skeletons.length) {
			var skeleton = skeletons[i];
			if (skeleton.model.disposed)
				skeleton.dispose();
			if (skeleton.disposed)
				continue;
			poses[kept] = poses[i];
			skeletons[kept++] = skeleton;
		}
		skeletons.resize(kept);
		poses.resize(kept);
	}

	// The last step's places restored, where those drawn replaced them.
	static function restore(skeleton:ModelSkeleton, poses:StepPoses):Void {
		if (!poses.drawn)
			return;
		var drawn = skeleton.worlds;
		skeleton.worlds = poses.places;
		poses.places = drawn;
		poses.drawn = false;
	}

	override function begin():Void
		if (skeletons != null)
			for (i in 0...skeletons.length)
				restore(skeletons[i], poses[i]);

	override function step(scene:Scene, seconds:Float, paused:Bool):Void {
		if (skeletons == null)
			return;
		forgetDisposed();
		for (i in 0...skeletons.length) {
			var skeleton = skeletons[i];
			var model = skeleton.model;
			if (!model.inScene(scene) || (paused && model.effectiveProcessMode() != Always))
				continue;
			stepPose(skeleton, poses[i], seconds);
		}
	}

	// A model advanced by a step's seconds and posed, and the nodes following its bones placed, its pose before the step retained.
	static function stepPose(skeleton:ModelSkeleton, poses:StepPoses, seconds:Float):Void {
		restore(skeleton, poses);
		skeleton.refresh();
		var bones = skeleton.skeleton;
		if (bones == null)
			return;
		skeleton.posedNow();
		var count = bones.bones.length;
		ModelSkeleton.fit(poses.before, count);
		var known = poses.version == skeleton.version;
		var pose = skeleton.pose;
		for (i in 0...count)
			poses.before[i].copyFrom(pose[i]);
		skeleton.advance(seconds);
		if (!known) {
			// The first step of this data: its pose before isn't known, so it is drawn at the step's.
			poses.version = skeleton.version;
			for (i in 0...count)
				poses.before[i].copyFrom(pose[i]);
		}
		if (ModelSkeleton.placeNodes != null)
			ModelSkeleton.placeNodes(skeleton);
	}

	// After update: the other posed models advanced as they are, then each model posed in the steps drawn between its last two steps.
	static function drawAll(scene:Scene):Void {
		if (advanceOthers != null)
			advanceOthers(scene);
		var application = scene.owner;
		if (application == null)
			return;
		forgetDisposed();
		var fraction = application.interpolation;
		for (i in 0...skeletons.length) {
			var skeleton = skeletons[i];
			if (skeleton.model.inScene(scene))
				drawBetween(skeleton, poses[i], fraction);
		}
	}

	// A model drawn between its pose before its last step and after it, by the fraction of a step since: each bone's position and scale
	// between the two, and its rotation by a normalized blend. Its places are replaced by those drawn until the next steps begin.
	static function drawBetween(skeleton:ModelSkeleton, poses:StepPoses, fraction:Float):Void {
		restore(skeleton, poses);
		var bones = skeleton.skeleton;
		if (bones == null || poses.version != skeleton.version || skeleton.owner != null)
			return;
		var count = bones.bones.length;
		var drawnPose = poses.drawnPose, places = poses.places;
		ModelSkeleton.fit(drawnPose, count);
		while (places.length < count)
			places.push(new Matrix4());
		var pose = skeleton.pose;
		for (i in 0...count) {
			var from = poses.before[i], to = pose[i], out = drawnPose[i];
			var a = from.position, b = to.position;
			out.position.set(a.x + (b.x - a.x) * fraction, a.y + (b.y - a.y) * fraction, a.z + (b.z - a.z) * fraction);
			a = from.scale;
			b = to.scale;
			out.scale.set(a.x + (b.x - a.x) * fraction, a.y + (b.y - a.y) * fraction, a.z + (b.z - a.z) * fraction);
			Quaternion.nlerp(from.rotation, to.rotation, fraction, out.rotation);
		}
		skeleton.placeBones(drawnPose, places);
		poses.places = skeleton.worlds;
		skeleton.worlds = places;
		poses.drawn = true;
	}
}

/** A model's poses as it is posed in the fixed steps (`PosedSteps`). */
@:noCompletion
@:allow(helix.gyre)
class StepPoses {
	// The pose before the last step, and the data's version it was retained for, -1 until the first step.
	final before:Array<Transform3d> = [];
	var version = -1;
	// The pose drawn between the steps; and the bones' places that aren't the skeleton's now: those drawn, or the last step's while
	// those drawn replace them (drawn).
	final drawnPose:Array<Transform3d> = [];
	var places:Array<Matrix4> = [];
	var drawn = false;

	function new() {}
}
