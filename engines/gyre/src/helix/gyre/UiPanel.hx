package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;

/** Represents a rectangle drawn with a nine-slice skin, or filled with a color: a menu's background, a card. */
class UiPanel extends UiNode {
	/** Creates a panel.

		@param skin  Optional. The skin. The panel is filled with `color` when omitted. */
	public function new(?skin:UiSkin) {
		super();
		UiPass.install();
		if (skin != null)
			this.skin = skin;
	}

	/** Gets or sets the skin, or null to fill the panel with `color`. */
	public var skin(default, set):UiSkin = null;

	/** Gets or sets the color that the skin is multiplied by, or that the panel is filled with, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	function set_skin(value:UiSkin):UiSkin {
		if (value != null)
			throw Unbuilt.member("UiPanel.skin");
		return skin = value;
	}

	override function draw(renderer:Renderer, opacity:Float):Void
		UiPass.fill(renderer, laidLeft, laidTop, laidLeft + laidWidth, laidTop + laidHeight, color, opacity);
}
