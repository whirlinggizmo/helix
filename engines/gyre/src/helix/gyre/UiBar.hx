package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;

/** Represents a bar filled from its left to a fraction of its width: experience, health, loading. */
class UiBar extends UiNode {
	/** Creates an empty bar. */
	public function new() {
		super();
		UiPass.install();
	}

	/** Gets or sets how full the bar is, from 0 to 1, clamped. 0 by default. */
	public var value(default, set):Float = 0;

	/** Gets or sets the filled part's color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the empty part's color, `0xAARRGGBB`. A transparent black by default. */
	public var backgroundColor:Int = 0;

	function set_value(fraction:Float):Float
		return value = fraction > 0 ? (fraction < 1 ? fraction : 1) : 0;

	// The filled part from the bar's left, then the empty part to its right.
	override function draw(renderer:Renderer, opacity:Float):Void {
		var filled = laidLeft + laidWidth * value,
			bottom = laidTop + laidHeight;
		UiPass.fill(renderer, laidLeft, laidTop, filled, bottom, color, opacity);
		UiPass.fill(renderer, filled, laidTop, laidLeft + laidWidth, bottom, backgroundColor, opacity);
	}
}
