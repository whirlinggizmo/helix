package helix.services.input;

import helix.platform.IEvents;
import helix.platform.IKeyboard;
import helix.platform.IPollable;
import helix.platform.Key;

/** Provides the keyboard as state: what is down, what was pressed or released this frame, which keys the OS repeated, and the text
	typed.

	The application constructs one over its `IEvents` and its `IKeyboard`, and calls `poll` once a frame. The state then remains
	unchanged until the next poll. `poll` reads the events the last `IEvents.poll` delivered, so the two may be polled in either order.
	When the keyboard is polled first, it is a frame behind. "Pressed" is true for the frame a key is pressed, once per press however
	long it remains down.

	```haxe
	var keyboard = new Keyboard(events, keyboardAdapter);
	// each frame:
	keyboard.poll();
	if (keyboard.isKeyPressed(Space)) jump();
	``` */
class Keyboard implements IPollable implements IActionDevice {
	final events:IEvents;
	final keyboard:IKeyboard;
	final held = new Map<Int, Bool>();
	final repeated = new Map<Int, Bool>();
	final pressed = new Map<Int, Bool>();
	final released = new Map<Int, Bool>();

	/** Creates the keyboard over the platform's events and keyboard, with every key up.

		@param events  The platform's events, whose last `poll` this one reads.
		@param keyboard  The platform's keyboard, whose keys those events report. */
	public function new(events:IEvents, keyboard:IKeyboard) {
		this.events = events;
		this.keyboard = keyboard;
	}

	/** Gets the keys that were pressed this frame, in the order they were pressed; a key the OS repeats isn't among them again. The
		array is reused by the next poll. */
	public final pressedKeys:Array<Key> = [];

	/** Gets the text typed this frame, in the order it was, while `textInput` is on; "" otherwise. */
	public var text(default, null):String = "";

	/** Gets or sets whether typed text arrives in `text`. A phone displays its keyboard while it is on. Defaults to false. */
	public var textInput(get, set):Bool;

	function get_textInput():Bool
		return keyboard.textInput;

	function set_textInput(on:Bool):Bool
		return keyboard.textInput = on;

	/** Reads the events the last `IEvents.poll` delivered. Call it once a frame. When the window loses focus, every key that is down is
		released. */
	public function poll():Void {
		pressed.clear();
		released.clear();
		repeated.clear();
		pressedKeys.resize(0);
		var typed = new StringBuf();
		for (event in events.events)
			switch event {
				case KeyDown(key, true):
					if (held.exists(key))
						repeated.set(key, true);
				case KeyDown(key, false):
					if (!held.exists(key)) {
						held.set(key, true);
						pressed.set(key, true);
						pressedKeys.push(key);
					}
				case Text(typedText):
					typed.add(typedText);
				case KeyUp(key):
					if (held.remove(key))
						released.set(key, true);
				case FocusLost:
					// A key down when the window loses the keyboard never sends its up, so it's released here.
					for (key in held.keys())
						released.set(key, true);
					held.clear();
				case _:
			}
		text = typed.toString();
	}

	/** Returns whether a key is down.

		@param key  The key.
		@return  True from the frame it was pressed until the frame it was released. */
	public function isKeyDown(key:Key):Bool {
		return held.exists(key);
	}

	/** Returns whether a key was pressed this frame.

		@param key  The key.
		@return  True for that frame alone. A key the OS repeats while it is down isn't pressed again. */
	public function isKeyPressed(key:Key):Bool {
		return pressed.exists(key);
	}

	/** Returns whether a key was released this frame.

		@param key  The key.
		@return  True for that frame alone. */
	public function isKeyReleased(key:Key):Bool {
		return released.exists(key);
	}

	/** Returns whether the OS repeated a key that is down this frame, as it does after a moment, at its own rate.

		@param key  The key.
		@return  True for the frames it repeated. */
	public function isKeyRepeated(key:Key):Bool {
		return repeated.exists(key);
	}

	@:noCompletion
	public function reads(binding:Binding):Bool
		return binding.match(Keyboard(_));

	@:noCompletion
	public function getValue(binding:Binding):Float
		return switch binding {
			case Keyboard(key): isKeyDown(key) ? 1 : 0;
			case _: 0;
		}

	@:noCompletion
	public function wasDown(binding:Binding):Bool
		return switch binding {
			case Keyboard(key): (isKeyDown(key) || isKeyReleased(key)) && !isKeyPressed(key);
			case _: false;
		}

	@:noCompletion
	public function isPressed(binding:Binding):Bool
		return switch binding {
			case Keyboard(key): isKeyPressed(key);
			case _: false;
		}

	@:noCompletion
	public function isReleased(binding:Binding):Bool
		return switch binding {
			case Keyboard(key): isKeyReleased(key);
			case _: false;
		}
}
