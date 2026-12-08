package helix.box2d;

/** Represents the body events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body invalidates them. */
class B2BodyEvents {
	/** The move events, from index 0 up to `moveCount`. The array may be longer when it is reused. */
	public var moveEvents:Array<B2BodyMoveEvent>;

	/** The number of move events. */
	public var moveCount:Int;

	/** Creates one, its fields zero. */
	public function new() {
		helix.box2d.internal.Init.initB2BodyEvents(this);
	}
}
