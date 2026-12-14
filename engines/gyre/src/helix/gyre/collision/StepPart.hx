package helix.gyre.collision;

/** A part of each fixed step after the scene's own (`CollisionSteps`): the posed models' poses, the 2D layers' bodies, the 3D layers'
	bodies. Each kind extends it, and is added by the first of its kind the application names, so an application without it doesn't
	contain it. A method, not a function value, as hxcpp boxes a Float passed through a function value. */
@:noCompletion
@:allow(helix.gyre)
class StepPart {
	// Where the part runs among the others in a step: the lower first.
	final order:Int;
	// Whether the part poses models (Performance.animationTime) rather than moving colliders (physicsTime).
	var isAnimation = false;

	function new(order:Int)
		this.order = order;

	// Called as a frame's steps begin, whether or not a step is due: the places the scene's code may have changed since are to be
	// read again.
	function begin():Void {}

	// Executes the part in a step of a scene. While the scene is paused, only for what runs Always, on the real clock.
	function step(scene:Scene, seconds:Float, paused:Bool):Void {}
}
