package helix.box2d;

/** Represents the sensor events of the last step, buffered in the world and populated by Box2D. The events are read right after the step, as the next step replaces them. Destroying a body or a shape can invalidate them. */
class B2SensorEvents {
	/** The sensor begin touch events, from index 0 up to `beginCount`. The array may be longer when it is reused. */
	public var beginEvents:Array<B2SensorBeginTouchEvent>;

	/** The sensor end touch events, from index 0 up to `endCount`. The array may be longer when it is reused. */
	public var endEvents:Array<B2SensorEndTouchEvent>;

	/** The number of sensor begin touch events. */
	public var beginCount:Int;

	/** The number of sensor end touch events. */
	public var endCount:Int;

	/** Creates one, its fields zero. */
	public function new() {
		helix.box2d.internal.Init.initB2SensorEvents(this);
	}
}
