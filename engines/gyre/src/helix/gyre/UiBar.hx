package helix.gyre;

/** Represents a bar filled from its left to a fraction of its width: experience, health, loading. */
extern class UiBar extends UiNode {
	/** Creates an empty bar. */
	function new();

	/** Gets or sets how full the bar is, from 0 to 1, clamped. 0 by default. */
	var value:Float;

	/** Gets or sets the filled part's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the empty part's color, `0xAARRGGBB`. A transparent black by default. */
	var backgroundColor:Int;
}
