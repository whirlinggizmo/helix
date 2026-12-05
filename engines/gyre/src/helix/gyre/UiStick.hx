package helix.gyre;

/** Represents an on-screen stick for touch: it appears where a finger lands on the node's rectangle, away from any button, and sets
	four actions by how far the finger moves from there, as a gamepad's stick does.

	Lifting the finger hides it and releases the actions. A game reads the same actions it binds to the keys and the gamepad's stick
	(`actions.computeVector("left", "right", "up", "down")`), so it doesn't distinguish touch from the others. */
extern class UiStick extends UiNode {
	/** Creates a stick setting four actions.

		@param left  The action set by moving left.
		@param right  The action set by moving right.
		@param up  The action set by moving up.
		@param down  The action set by moving down. */
	function new(left:String, right:String, up:String, down:String);

	/** Gets or sets how far the finger moves for the stick to be full, in design pixels. 60 by default. */
	var radius:Float;
}
