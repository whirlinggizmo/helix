package helix.gyre;

/** Represents a value chosen by dragging a handle along a track, or by "ui-left" and "ui-right" while it has the focus. */
extern class UiSlider extends UiNode {
	/** Creates a slider at its least value.

		@param min  The least value.
		@param max  The most value.
		@param step  Optional. How far "ui-left" and "ui-right" move the value. A tenth of the range by default. */
	function new(min:Float, max:Float, ?step:Float);

	/** Gets or sets the value, from `min` to `max`, clamped. */
	var value:Float;

	/** Gets the least value. */
	var min(default, null):Float;

	/** Gets the most value. */
	var max(default, null):Float;

	/** Gets or sets the track's skin, or null for a flat track. */
	var trackSkin:UiSkin;

	/** Gets or sets the handle's skin, or null for a flat handle. */
	var handleSkin:UiSkin;

	/** Gets or sets the function called with the value when it is changed by the player, or null. Not called when `value` is
		assigned. */
	var onChange:Float->Void;
}
