package helix.gyre.collision;

import helix.gyre.Performance;

/** The fixed steps of an application with colliders or models posed in steps: after each of the scene's steps, its parts (`StepPart`)
	are executed in their order: the posed models' poses, then the bodies of its 2D layers and of its 3D layers, each moved and its
	touches reported.

	It replaces the application's steps as it starts, installed by the first part's kind (`Collider2d`, `Collider3d`,
	`Animator3d.posesInSteps`), and executes the steps due itself, so an application without any doesn't contain a trace of it. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class CollisionSteps extends FixedSteps {
	// The parts, in their order. Without an initial value, as Application's hooks: added from the parts' __init__s.
	static var parts:Null<Array<StepPart>>;
	// Whether the steps are installed as each application starts.
	static var installing:Bool;

	// The application whose steps they are.
	final application:Application;
	// The real seconds passed while the scene is paused that weren't a whole step yet.
	var pausedSeconds = 0.;

	// Adds a part to each step of every application from its start, the steps installed as it starts. Called from a part's __init__.
	static function addPart(part:StepPart):Void {
		if (parts == null)
			parts = [];
		var at = 0;
		while (at < parts.length && parts[at].order <= part.order)
			at++;
		parts.insert(at, part);
		if (!installing) {
			installing = true;
			Application.installOnStart(install);
		}
	}

	// Replaces an application's steps.
	static function install(application:Application):Void
		application.steps = new CollisionSteps(application);

	function new(application:Application) {
		super(application.options.fixedStep, application.options.maxStepsPerFrame);
		this.application = application;
	}

	// The scene's steps due are executed, and the parts after each. While the scene is paused, the parts are executed for what runs
	// Always, on the real clock.
	override function advance(seconds:Float):Int {
		var due = super.advance(seconds);
		var scene = application.scene;
		if (scene == null)
			return due;
		for (part in parts)
			part.begin();
		if (scene.pausedNow) {
			pausedSeconds += application.frameTime.realDelta;
			while (pausedSeconds + FixedSteps.ROUNDING >= step) {
				pausedSeconds -= step;
				for (part in parts)
					part.step(scene, step, true);
			}
		} else
			pausedSeconds = 0;
		var counting = Performance.counting;
		counting.physicsStepCount += due;
		for (index in 0...due) {
			if (index == due - 1 && Application.recordSteps != null)
				Application.recordSteps(scene, false);
			var start = Performance.now();
			scene.fixedUpdate(step);
			var partsStart = Performance.now();
			counting.updateTime += partsStart - start;
			for (part in parts) {
				part.step(scene, step, false);
				var end = Performance.now();
				if (part.isAnimation)
					counting.animationTime += end - partsStart;
				else
					counting.physicsTime += end - partsStart;
				partsStart = end;
			}
		}
		if (due > 0 && Application.recordSteps != null)
			Application.recordSteps(scene, true);
		return 0;
	}
}
