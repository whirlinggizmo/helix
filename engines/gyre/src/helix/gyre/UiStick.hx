package helix.gyre;

/** Represents an on-screen stick for touch. The stick is displayed where a finger lands on the node's rectangle, away from any
	button. Four actions are set by how far the finger is moved from there, as a gamepad's stick sets them.

	When the finger is lifted, the stick is hidden and the actions are released. The actions are the ones bound to the keys and the
	gamepad's stick (`actions.computeVector("left", "right", "up", "down")`), so the application reads touch, keys and a gamepad
	the same way. */
extern class UiStick extends UiNode {
	/** Creates a stick that sets four actions.

		@param left  The action set by moving left.
		@param right  The action set by moving right.
		@param up  The action set by moving up.
		@param down  The action set by moving down. */
	function new(left:String, right:String, up:String, down:String);

	/** Gets or sets the distance the finger is moved to push the stick fully, in design pixels. 60 by default. */
	var radius:Float;
}
