package helix.gyre;

/** Represents a value chosen by dragging a handle along a track, or by "ui-left" and "ui-right" while the slider has the focus. */
extern class UiSlider extends UiNode {
	/** Creates a slider at its minimum value.

		@param min  The minimum value.
		@param max  The maximum value.
		@param step  Optional. The amount the value is moved by "ui-left" and "ui-right". A tenth of the range by default. */
	function new(min:Float, max:Float, ?step:Float);

	/** Gets or sets the value, from `min` to `max`, clamped. */
	var value:Float;

	/** Gets the minimum value. */
	var min(default, null):Float;

	/** Gets the maximum value. */
	var max(default, null):Float;

	/** Gets or sets a value indicating whether the slider can be moved. True by default. A slider that can't be moved is drawn
		greyed and is skipped by the focus. */
	var enabled:Bool;

	/** Gets or sets the track's skin, or null for a flat track. */
	var trackSkin:UiSkin;

	/** Gets or sets the handle's skin, or null for a flat handle. */
	var handleSkin:UiSkin;

	/** Gets or sets the function called with the value when the value is changed by the player, or null. It isn't called when
		`value` is assigned. */
	var onChange:Float->Void;
}
