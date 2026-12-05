package helix.gyre;

/** Represents a rectangle drawn with a nine-slice skin, or filled with a color: a menu's background, a card. */
extern class UiPanel extends UiNode {
	/** Creates a panel.

		@param skin  Optional. The skin. The panel is filled with `color` when omitted. */
	function new(?skin:UiSkin);

	/** Gets or sets the skin, or null to fill the panel with `color`. */
	var skin:UiSkin;

	/** Gets or sets the color that the skin is multiplied by, or that the panel is filled with, `0xAARRGGBB`. White by default. */
	var color:Int;
}
