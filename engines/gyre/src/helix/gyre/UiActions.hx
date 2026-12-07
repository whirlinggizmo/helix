package helix.gyre;

import helix.platform.GamepadButton;
import helix.services.input.Binding;
import helix.services.input.IActionDevice;

/** The device the UI's buttons and sticks set actions through: a button's `action` is down while the button is held, and a stick's four
	actions are set by how far its finger has moved. Each control is bound to its actions through a gamepad slot of its own from slot 16 up,
	past the gamepads' slots, so an action reads a key, a gamepad and a control alike. The UI's input sets the values each frame before the
	scene's code reads them. */
@:noCompletion
@:allow(helix.gyre)
class UiActions implements IActionDevice {
	// The first slot a control is bound through.
	static inline final FIRST_SLOT = 16;

	// The next slot a control is bound through.
	var nextSlot = FIRST_SLOT;
	// Each binding's value this frame and the last, by its slot and button (slot * 32 + button).
	var values = new Map<Int, Float>();
	var previous = new Map<Int, Float>();

	function new() {}

	// A slot for a control's bindings.
	function allocateSlot():Int
		return nextSlot++;

	// The binding of a slot's button, which a control's action is bound to.
	static function binding(slot:Int, button:GamepadButton):Binding
		return Binding.Gamepad(slot, button);

	// Starts a frame: this frame's values become the last frame's, and every value is 0 until a control sets it.
	function startFrame():Void {
		var last = previous;
		previous = values;
		values = last;
		values.clear();
	}

	// Sets a binding's value this frame, from 0 to 1.
	function setValue(slot:Int, button:GamepadButton, value:Float):Void
		if (value > 0)
			values.set(slot * 32 + (button : Int), value > 1 ? 1 : value);

	@:noCompletion
	public function reads(binding:Binding):Bool
		return switch binding {
			case Gamepad(slot, _): slot >= FIRST_SLOT;
			case _: false;
		}

	@:noCompletion
	public function getValue(binding:Binding):Float
		return valueIn(values, binding);

	@:noCompletion
	public function wasDown(binding:Binding):Bool
		return valueIn(previous, binding) > 0;

	@:noCompletion
	public function isPressed(binding:Binding):Bool
		return valueIn(values, binding) > 0 && valueIn(previous, binding) <= 0;

	@:noCompletion
	public function isReleased(binding:Binding):Bool
		return valueIn(values, binding) <= 0 && valueIn(previous, binding) > 0;

	static function valueIn(map:Map<Int, Float>, binding:Binding):Float
		return switch binding {
			case Gamepad(slot, button):
				var value = map.get(slot * 32 + (button : Int));
				value == null ? 0 : value;
			case _: 0;
		}
}
