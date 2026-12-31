package helix.gyre.renderer;

import helix.platform.Sampling;

/** The UI's pass: each node placed from its anchor, its stretch and the design size's fit, and drawn in tree order, or by its z index once
	one is set (`UiOrder`), through the quad batch, each node's opacity multiplied down its subtree, without depth. A node that isn't visible is skipped with its subtree: it isn't
	placed or drawn. */
@:noCompletion
@:allow(helix.gyre)
class UiPass {
	// Draws a placed root's nodes by their z indices' sums, set by the first zIndex (UiOrder.install). Without an initial value, as hxcpp
	// resets a static's initial value after the __init__s.
	static var drawOrdered:Null<(UiNode, Renderer) -> Void>;

	// Installs the pass, called by each UI node that draws as it is created.
	static function install():Void {
		if (Renderer.drawUi == null)
			Renderer.drawUi = draw;
	}

	// The scene's UI laid out in the visible area of the design size and drawn over the viewport the screen fits it to.
	static function draw(renderer:Renderer, scene:Scene):Void {
		var root = scene.ui;
		if (!root.visible || root.children.length == 0 || scene.owner == null)
			return;
		var window = scene.owner.window;
		renderer.applyWindowViewport(window);
		var quads = renderer.useQuads();
		root.placeTop();
		quads.begin(root.laidLeft, root.laidTop, root.laidWidth, root.laidHeight);
		if (drawOrdered != null)
			drawOrdered(root, renderer);
		else
			drawChildren(root, renderer, root.opacity);
		quads.flush();
	}

	// A node's visible children placed in its rectangle and drawn, each before its own children.
	static function drawChildren(node:UiNode, renderer:Renderer, opacity:Float):Void {
		for (child in node.children) {
			if (!child.visible)
				continue;
			child.place(node.laidLeft, node.laidTop, node.laidWidth, node.laidHeight);
			var shown = opacity * child.opacity;
			if (shown <= 0)
				continue;
			child.draw(renderer, shown);
			if (child.children.length > 0)
				drawChildren(child, renderer, shown);
		}
	}

	// A rectangle of a color, in design pixels, its alpha multiplied by opacity. It is drawn with the white texel of the sharp glyphs'
	// texture once there is one, so that a panel and the text on it are one draw.
	static function fill(renderer:Renderer, left:Float, top:Float, right:Float, bottom:Float, color:Int, opacity:Float):Void {
		if (right <= left || bottom <= top)
			return;
		var quads = renderer.useQuads();
		var sharp = renderer.sharpGlyphs;
		if (sharp != null && sharp.texture != 0) {
			var white = (sharp.side - .5) / sharp.side;
			quads.add(sharp.texture, Sampling.LINEAR, left, top, right, bottom, white, white, white, white, color, opacity);
			return;
		}
		quads.add(quads.white(), Sampling.NEAREST, left, top, right, bottom, 0, 0, 1, 1, color, opacity);
	}
}
