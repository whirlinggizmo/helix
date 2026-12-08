package helix.box2d;

/** Represents the contact events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body or a shape can invalidate them. */
class B2ContactEvents {
	/** The begin touch events, from index 0 up to `beginCount`. The array may be longer when it is reused. */
	public var beginEvents:Array<B2ContactBeginTouchEvent>;

	/** The end touch events, from index 0 up to `endCount`. The array may be longer when it is reused. */
	public var endEvents:Array<B2ContactEndTouchEvent>;

	/** The hit events, from index 0 up to `hitCount`. The array may be longer when it is reused. */
	public var hitEvents:Array<B2ContactHitEvent>;

	/** The number of begin touch events. */
	public var beginCount:Int;

	/** The number of end touch events. */
	public var endCount:Int;

	/** The number of hit events. */
	public var hitCount:Int;

	/** Creates one, its fields zero. */
	public function new() {
		helix.box2d.internal.Init.initB2ContactEvents(this);
	}
}
