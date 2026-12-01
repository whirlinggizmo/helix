package helix.raylib;

/** Represents raylib's `AutomationEventList`: the events recorded, or loaded from a file, to be played. */
class AutomationEventList {
	/** Gets or sets the most events the list contains: 16384 (raylib's MAX_AUTOMATION_EVENTS) for a list `LoadAutomationEventList` or
		`LoadAutomationEventListAsync` created. */
	public var capacity:Int = 0;

	/** Gets or sets how many events the list contains. */
	public var count:Int = 0;

	/** Gets or sets the events, `count` of them. */
	public var events:Array<AutomationEvent> = [];

	/** Creates an empty list with a capacity of 0. */
	public function new() {}
}
