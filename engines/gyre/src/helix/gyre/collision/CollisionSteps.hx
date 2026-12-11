package helix.gyre.collision;

/** The fixed steps of an application with colliders: after each of the scene's, its bodies move and its colliders' touches are reported.

	It replaces the application's steps as it starts, installed by `Collider2d`, and executes the steps due itself, so an application
	without colliders doesn't contain a trace of it. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class CollisionSteps extends FixedSteps {
	// The application whose steps they are.
	final application:Application;
	// The real seconds passed while the scene is paused that weren't a whole step yet.
	var pausedSeconds = 0.;

	// Replaces an application's steps.
	static function install(application:Application):Void
		application.steps = new CollisionSteps(application);

	function new(application:Application) {
		super(application.options.fixedStep);
		this.application = application;
	}

	// The scene's steps due are executed, and the bodies moved after each. While the scene is paused, the bodies that run Always are
	// moved on the real clock.
	override function advance(seconds:Float):Int {
		var due = super.advance(seconds);
		var scene = application.scene;
		if (scene == null)
			return due;
		Colliders2d.synced = false;
		if (scene.pausedNow) {
			pausedSeconds += application.frameTime.realDelta;
			while (pausedSeconds + FixedSteps.ROUNDING >= step) {
				pausedSeconds -= step;
				Colliders2d.step(scene, step, true);
			}
		} else
			pausedSeconds = 0;
		for (index in 0...due) {
			if (index == due - 1 && Application.recordSteps != null)
				Application.recordSteps(scene, false);
			scene.fixedUpdate(step);
			Colliders2d.step(scene, step, false);
		}
		if (due > 0 && Application.recordSteps != null)
			Application.recordSteps(scene, true);
		return 0;
	}
}
