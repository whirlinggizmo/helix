package helix.geometry;

/** Represents a named moment of an animation: an attack's moment of striking, a footstep. A player of the animation reports it as its
	time passes it. */
class AnimationEvent {
	/** Gets the moment, in seconds from the animation's start. */
	public final time:Float;

	/** Gets its name. */
	public final name:String;

	/** Creates an event.

		@param time  The moment, in seconds from the animation's start.
		@param name  Its name. */
	public function new(time:Float, name:String) {
		this.time = time;
		this.name = name;
	}
}
