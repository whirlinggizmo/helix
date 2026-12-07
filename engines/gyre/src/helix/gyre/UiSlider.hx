package helix.gyre;

import helix.gyre.renderer.NineSlices;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;

/** Represents a value chosen by dragging a handle along a track, or by "ui-left" and "ui-right" while the slider has the focus.

	The track spans the slider's rectangle, and the handle is half as wide as the slider is tall. A press on the track moves the handle
	there, and dragging moves it with the pointer. */
class UiSlider extends UiNode {
	/** Creates a slider at its minimum value.

		@param min  The minimum value.
		@param max  The maximum value.
		@param step  Optional. The amount the value is moved by "ui-left" and "ui-right". A tenth of the range by default. */
	public function new(min:Float, max:Float, ?step:Float) {
		super();
		UiPass.install();
		UiInput.install();
		controlKind = UiNode.FOCUSABLE_CONTROL;
		this.min = min;
		this.max = max > min ? max : min;
		this.step = step != null && step > 0 ? step : (this.max - this.min) / 10;
		value = min;
	}

	/** Gets or sets the value, from `min` to `max`, clamped. */
	public var value(default, set):Float = 0;

	/** Gets the minimum value. */
	public var min(default, null):Float;

	/** Gets the maximum value. */
	public var max(default, null):Float;

	/** Gets or sets a value indicating whether the slider can be moved. True by default. A slider that can't be moved is drawn
		greyed and is skipped by the focus. */
	public var enabled:Bool = true;

	/** Gets or sets the track's skin, or null for a flat track. */
	public var trackSkin(default, set):UiSkin = null;

	/** Gets or sets the handle's skin, or null for a flat handle. */
	public var handleSkin(default, set):UiSkin = null;

	/** Gets or sets the function called with the value when the value is changed by the player, or null. It isn't called when
		`value` is assigned. */
	public var onChange:Float->Void = null;

	// The flat track's, filled part's and handle's colors, and the handle's when focused or hovered.
	static inline final TRACK = 0xff3c3c3c;
	static inline final FILLED = 0xff8a8a8a;
	static inline final HANDLE = 0xffd0d0d0;
	static inline final HANDLE_LIT = 0xffffffff;

	// The amount "ui-left" and "ui-right" move the value.
	final step:Float;

	function set_trackSkin(value:UiSkin):UiSkin {
		if (refused("trackSkin"))
			return trackSkin;
		UiNode.useSkin(trackSkin, value);
		return trackSkin = value;
	}

	function set_handleSkin(value:UiSkin):UiSkin {
		if (refused("handleSkin"))
			return handleSkin;
		UiNode.useSkin(handleSkin, value);
		return handleSkin = value;
	}

	// The skins' images' uses ended with the node.
	override function disposeTree():Void {
		super.disposeTree();
		trackSkin = null;
		handleSkin = null;
	}

	function set_value(v:Float):Float
		return value = v > min ? (v < max ? v : max) : min;

	// The handle's width, in design pixels: half the slider's height.
	function handleWidth():Float
		return laidHeight / 2;

	// The fraction of the track the value is at, from 0 to 1.
	function fraction():Float
		return max > min ? (value - min) / (max - min) : 0;

	// The value moved by the player: set, and onChange called when it changed.
	function change(v:Float):Void {
		var was = value;
		value = v;
		if (value != was && onChange != null)
			onChange(value);
	}

	// The track over the rectangle, filled to the handle, then the handle at the value; greyed while it can't be moved.
	override function draw(renderer:Renderer, opacity:Float):Void {
		var shown = enabled ? opacity : opacity * .5;
		var right = laidLeft + laidWidth, bottom = laidTop + laidHeight;
		var handle = handleWidth(), travel = Math.max(0, laidWidth - handle);
		var handleLeft = laidLeft + travel * fraction();
		var state = !enabled ? 3 : grabbedBy != -2 ? 2 : pointerOver || topNode().focusedNode == this ? 1 : 0;
		if (trackSkin != null)
			NineSlices.draw(renderer, trackSkin, 0, laidLeft, laidTop, right, bottom, 0xffffffff, shown);
		else {
			var third = laidHeight / 3;
			UiPass.fill(renderer, laidLeft, laidTop + third, right, bottom - third, TRACK, shown);
			UiPass.fill(renderer, laidLeft, laidTop + third, handleLeft + handle / 2, bottom - third, FILLED, shown);
		}
		if (handleSkin != null)
			NineSlices.draw(renderer, handleSkin, state, handleLeft, laidTop, handleLeft + handle, bottom, 0xffffffff, shown);
		else
			UiPass.fill(renderer, handleLeft, laidTop, handleLeft + handle, bottom, state == 1 || state == 2 ? HANDLE_LIT : HANDLE, shown);
	}

	override function canFocus():Bool
		return enabled;

	override function canPress():Bool
		return enabled;

	// The handle centred on the pointer, the value from its place along the track.
	override function pointerPress(x:Float, y:Float):Void
		pointerDrag(x, y);

	override function pointerDrag(x:Float, y:Float):Void {
		var handle = handleWidth(), travel = laidWidth - handle;
		var along = travel > 0 ? (x - laidLeft - handle / 2) / travel : 0;
		change(min + Math.max(0, Math.min(1, along)) * (max - min));
	}

	override function stepFocused(direction:Int):Bool {
		if (enabled)
			change(value + direction * step);
		return true;
	}
}
