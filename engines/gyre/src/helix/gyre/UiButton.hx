package helix.gyre;

import helix.services.fonts.Font2D;

/** Represents a button: pressed by a click, a tap, or by the UI's actions while it has the focus.

	Nodes added under it (an icon, more labels) are drawn on it and are pressed with it, so a card is a button. The focus moves among
	the visible, enabled buttons and sliders by the "ui-up", "ui-down", "ui-left" and "ui-right" actions, to the nearest one in that
	direction, and "ui-press" presses the button that has it. */
extern class UiButton extends UiNode {
	/** Creates a button.

		@param text  The text drawn centered on it; empty for a button displaying only the nodes under it.
		@param skin  Optional. The skin, with its four states; a flat grey rectangle when omitted.
		@param font  Optional. The text's font; the built-in font when omitted. */
	function new(text:String, ?skin:UiSkin, ?font:Font2D);

	/** Gets or sets the text drawn centered on the button. */
	var text:String;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	var textColor:Int;

	/** Gets or sets the skin. */
	var skin:UiSkin;

	/** Gets or sets the function called when the button is pressed, or null. It is called during the frame's input, before
		`Scene.update`. */
	var onPress:Void->Void;

	/** Gets or sets the name of an action that is down while the button is held, so a touch button does what its key does, or null.
		Null by default. A finger on the button isn't read as a touch of the play area. */
	var action:String;

	/** Gets a value indicating whether the button has the focus. */
	var focused(get, never):Bool;

	/** Moves the focus to this button. */
	function focus():Void;
}
