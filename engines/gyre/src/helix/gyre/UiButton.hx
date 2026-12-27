package helix.gyre;

import helix.gyre.renderer.NineSlices;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;
import helix.platform.GamepadButton;
import helix.services.fonts.FontData;
import helix.services.input.Actions;

/** Represents a button, which is pressed by a click, by a tap, or by the UI's actions while it has the focus.

	Nodes added under a button (an icon, more labels) are drawn on it and are pressed with it, so a card is a button. The focus is
	moved among the visible, enabled, focusable buttons and sliders by the "ui-up", "ui-down", "ui-left" and "ui-right" actions, to the nearest
	one in that direction. The focused button is pressed by "ui-press". */
class UiButton extends UiNode {
	/** Creates a button.

		@param text  The text drawn centered on the button. Empty for a button that displays only the nodes under it.
		@param skin  Optional. The skin, with its four states. A flat grey rectangle is drawn when omitted.
		@param fontHandle  Optional. The handle of the text's font. The application's `defaultFontHandle` is used when omitted. */
	public function new(text:String, ?skin:UiSkin, ?fontHandle:ResourceHandle<FontData>) {
		super();
		UiPass.install();
		UiInput.install();
		controlKind = UiNode.FOCUSABLE_CONTROL;
		label = new UiText(text);
		if (fontHandle != null)
			label.fontHandle = fontHandle;
		this.skin = skin;
	}

	/** Gets or sets the text drawn centered on the button. */
	public var text(get, set):String;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	public var textColor:Int = 0xffffffff;

	/** Gets or sets the skin, or null for a flat grey rectangle. */
	public var skin(default, set):UiSkin = null;

	/** Gets or sets a value indicating whether the button can be pressed. True by default. A button that can't be pressed is drawn
		in its disabled state and is skipped by the focus. */
	public var enabled:Bool = true;

	/** Gets or sets the function called when the button is pressed, or null. It is called during the frame's input, before
		`Scene.update`. */
	public var onPress:Void->Void = null;

	/** Gets or sets the name of an action that is down while the button is held, or null. Null by default. A touch button with an
		action behaves as a key bound to that action. A finger on the button isn't read as a touch of the play area. */
	public var action(default, set):String = null;

	/** Gets or sets a value indicating whether the focus reaches the button. True by default. A touch button over play, such as a
		pause button with an `action`, is set to false, so the UI's actions don't focus and press it during play. */
	public var focusable:Bool = true;

	/** Gets a value indicating whether the button has the focus. */
	public var focused(get, never):Bool;

	/** Moves the focus to this button. */
	public function focus():Void {
		if (refused("focus"))
			return;
		topNode().focusedNode = this;
	}

	// The flat rectangle's color in each state: normal, focused or hovered, pressed, disabled.
	static final FLAT = [0xff5a5a5a, 0xff787878, 0xff3c3c3c, 0xff464646];

	// The text, laid out when it or its font changes.
	final label:UiText;
	// Whether "ui-press" is down on the focused button this frame.
	var keyDown = false;
	// The actions the button's action is bound to, and the slot it is bound through.
	var boundActions:Null<Actions> = null;
	var boundAction:Null<String> = null;
	var slot = -1;

	function get_text():String
		return label.text;

	function set_text(value:String):String {
		if (refused("text"))
			return label.text;
		return label.text = value;
	}

	function set_action(value:String):String {
		if (refused("action"))
			return action;
		unbind();
		return action = value;
	}

	function set_skin(value:UiSkin):UiSkin {
		if (refused("skin"))
			return skin;
		UiNode.useSkin(skin, value);
		return skin = value;
	}

	function get_focused():Bool
		return !disposed && topNode().focusedNode == this;

	// The state drawn: 0 normal, 1 focused or hovered, 2 pressed, 3 disabled.
	function state():Int {
		if (!enabled)
			return 3;
		if (grabbedBy != -2 || keyDown)
			return 2;
		return pointerOver || focused ? 1 : 0;
	}

	// The skin's cell for the state, or the flat rectangle, then the text centred over it.
	override function draw(renderer:Renderer, opacity:Float):Void {
		var state = state();
		var right = laidLeft + laidWidth, bottom = laidTop + laidHeight;
		if (skin != null)
			NineSlices.draw(renderer, skin, state, laidLeft, laidTop, right, bottom, 0xffffffff, opacity);
		else
			UiPass.fill(renderer, laidLeft, laidTop, right, bottom, FLAT[state], opacity);
		label.drawCentred(renderer, laidLeft, laidTop, laidWidth, laidHeight, textColor, state == 3 ? opacity * .5 : opacity);
	}

	override function canFocus():Bool
		return enabled && focusable;

	override function canPress():Bool
		return enabled;

	// A press counted on its release over the button, as raygui's button counts it.
	override function pointerRelease(over:Bool):Void
		if (over && enabled && onPress != null)
			onPress();

	override function activate():Void
		if (enabled && onPress != null)
			onPress();

	override function updateActions(device:UiActions, actions:Actions, pressDown:Bool):Void {
		keyDown = pressDown;
		if (action == null)
			return;
		if (boundActions != actions) {
			unbind();
			if (slot < 0)
				slot = device.allocateSlot();
			actions.bind(action, UiActions.binding(slot, GamepadButton.South));
			boundActions = actions;
			boundAction = action;
		}
		device.setValue(slot, GamepadButton.South, grabbedBy != -2 ? 1 : 0);
	}

	// The action's binding removed.
	function unbind():Void {
		if (boundActions != null)
			boundActions.unbind(boundAction, UiActions.binding(slot, GamepadButton.South));
		boundActions = null;
		boundAction = null;
	}

	// The button's binding and the font's use ended with the node.
	override function disposeTree():Void {
		super.disposeTree();
		unbind();
		label.dispose();
		skin = null;
	}
}
