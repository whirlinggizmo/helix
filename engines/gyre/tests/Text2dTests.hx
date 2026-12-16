import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Node2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite2d;
import helix.gyre.Text2d;
import helix.gyre.UiLabel;
import helix.gyre.renderer.Renderer;
import helix.math.Matrix3;
import helix.math.Vector2;
import helix.platform.Sampling;
import helix.services.fonts.FontData;
import helix.services.images.ImageData;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's `Text2d` (SCENE2D.md step 5) over the renderer tests' fakes and their stand-in GPU that draws quads into pixels
	(`PixelGraphics`): a text without the UI's pass; a text placed at its anchor's top left drawn where a `UiLabel` at the same place
	is, at the same size, and its box about its anchor; its size in the layer's units; its lines broken and wrapped as a label's, and
	aligned across its box; its color and the opacity down the tree; its glyphs turned and scaled by its node and its parents and through
	the camera's zoom; the built-in font sampled nearest, a baked font linearly and a distance-field font through its program; texts of
	one font one draw, and a text between sprites of one image three; a text outside the view not written; its font loading, failed,
	ready, loaded again, and after a lost context; `computeBounds`; the text laid out again only when it changes; and its font's use
	ended with the node. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class Text2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	// The background the scenes are cleared to.
	static inline final BACKGROUND = 0xff202020;

	static function start(scene:Scene2d):Void
		SceneLayer2dTests.start(scene);

	static function frame(seconds = 1 / 60):Void
		SceneLayer2dTests.frame(seconds);

	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	static function at(x:Float, y:Float):Int
		return SceneLayer2dTests.at(x, y);

	static function quads():Array<{floats:Array<Float>, color:Array<Int>, draw:Int}>
		return SceneLayer2dTests.quads();

	// The quads of one draw.
	static function quadsOfDraw(drawIndex:Int):Array<{floats:Array<Float>, color:Array<Int>, draw:Int}>
		return [for (q in quads()) if (q.draw == drawIndex) q];

	// The built-in font's width of a text at 20 design pixels, as RendererTests reads it.
	static function builtInWidth(text:String):Float
		return RendererTests.builtInWidth(text);

	// A font loaded from the renderer tests' files.
	static function font(path:String):ResourceHandle<FontData>
		return SceneLayer2dTests.app.resources.loadBmFontData(path);

	// The scene started with a text added in its enter.
	static function started(build:Scene2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onEnter = build;
		start(scene);
		return scene;
	}

	static function linking():Void {
		var text:Text2d = null;
		started(s -> text = s.world.root.add(new Text2d("A")));
		drawn();
		check(Renderer.drawUi == null, "a text doesn't install the UI's pass");
		check(quads().length == 1, 'a text of one character draws one glyph (${quads().length})');
	}

	static function placement():Void {
		var label:UiLabel = null, text:Text2d = null;
		started(s -> {
			label = s.ui.add(new UiLabel("AB"));
			label.setRectangle(20, 30, 0, 0);
			text = s.world.root.add(new Text2d("AB"));
			text.anchorX = text.anchorY = 0;
			text.transform.position.set(20, 30);
		});
		drawn();
		var graphics = RendererTests.graphics;
		check(graphics.draws.length == 2, 'the text is one draw and the label another (${graphics.draws.length})');
		var layer = quadsOfDraw(0), ui = quadsOfDraw(1);
		check(layer.length == 2 && ui.length == 2, "each draws a glyph a character");
		for (i in 0...2)
			check([for (k in 0...12) Math.round(layer[i].floats[k] * 1000)].join(",") == [for (k in 0...12) Math.round(ui[i].floats[k] * 1000)].join(","),
				'a text at 20, 30 anchored at its top left draws its glyph $i where a UiLabel at 20, 30 does (${layer[i].floats}, ${ui[i].floats})');
		check(text.width == label.width && text.width == builtInWidth("AB") && text.height == 20,
			'its box is the label\'s, the built-in font at 20 units (${text.width} by ${text.height})');
		check(text.size == 0, "its size is 0 by default, the font's own");
		text.anchorX = text.anchorY = .5;
		drawn();
		var middle = quadsOfDraw(0)[0].floats;
		check(near(middle[0], layer[0].floats[0] - text.width / 2) && near(middle[1], layer[0].floats[1] - 10),
			'anchored at its middle, the box is centred on its position (${middle})');
		text.anchorX = 2;
		text.anchorY = -1;
		check(text.anchorX == 1 && text.anchorY == 0, "the anchor is clamped to 0 to 1");
		check(new Text2d("x").anchorX == .5 && new Text2d("x").anchorY == .5, "a new text's anchor is its middle");
	}

	static function sizes():Void {
		var text:Text2d = null, baked:Text2d = null;
		started(s -> {
			text = s.world.root.add(new Text2d("AB"));
			text.anchorX = text.anchorY = 0;
			text.transform.position.set(10, 10);
			baked = s.world.root.add(new Text2d("AA", font("fonts/solid.fnt")));
			baked.anchorX = baked.anchorY = 0;
			baked.transform.position.set(10, 50);
		});
		for (_ in 0...3)
			frame();
		drawn();
		var small = quadsOfDraw(0)[0].floats;
		var width = text.width,
			bakedWidth = baked.width,
			bakedHeight = baked.height;
		check(bakedWidth == 10 && bakedHeight == 10, 'a baked font is drawn at its own size by default (${bakedWidth} by ${bakedHeight})');
		text.size = 40;
		baked.size = 20;
		drawn();
		var large = quadsOfDraw(0)[0].floats;
		check(text.width == width * 2 && text.height == 40, 'a size of 40 draws the built-in font twice as large (${text.width} by ${text.height})');
		check(near(large[4] - large[0], (small[4] - small[0]) * 2)
			&& near(large[5] - large[1], (small[5] - small[1]) * 2), "its glyphs twice as large");
		check(baked.width == bakedWidth * 2 && baked.height == 20, 'and a baked font of 10 at 20 twice as large (${baked.width})');
		text.size = -5;
		check(text.size == 0 && text.width == width, "a negative size is clamped to 0, the font's own");
	}

	static function lines():Void {
		var cases = [
			{text: "aa bb cc", wrapWidth: builtInWidth("aa bb")},
			{text: "one\nthree", wrapWidth: 0.},
			{text: "abcdefghijkl", wrapWidth: builtInWidth("abc")},
			{text: "a b  c   d", wrapWidth: builtInWidth("a b")},
			{text: "\n\nx\n", wrapWidth: 0.},
			{text: "", wrapWidth: 0.}
		];
		var texts:Array<Text2d> = [], labels:Array<UiLabel> = [];
		started(s -> for (c in cases) {
			var text = s.world.root.add(new Text2d(c.text));
			text.wrapWidth = c.wrapWidth;
			texts.push(text);
			var label = s.ui.add(new UiLabel(c.text));
			label.wrapWidth = c.wrapWidth;
			labels.push(label);
		});
		drawn();
		for (i in 0...cases.length) {
			var text = texts[i], layout = labels[i].label.layout;
			check(text.lineCount == layout.lines.length, 'the text "${cases[i].text}" has the label\'s ${layout.lines.length} lines (${text.lineCount})');
			for (k in 0...text.lineCount)
				check(text.lineWidths[k] == layout.widths[k], 'and its line $k is the label\'s width (${text.lineWidths[k]}, ${layout.widths[k]})');
			check(text.width == labels[i].width && text.height == labels[i].height,
				'and its box is the label\'s (${text.width} by ${text.height}, ${labels[i].width} by ${labels[i].height})');
		}
		check(texts[0].height == 42, "two lines are 22 apart, 42 high");
		var wrapped = texts[0];
		wrapped.anchorX = wrapped.anchorY = 0;
		wrapped.transform.position.set(4, 4);
		wrapped.alignment = 1;
		for (t in texts.slice(1))
			t.visible = false;
		for (l in labels)
			l.visible = false;
		drawn();
		var left = 999.;
		for (q in quads())
			if (q.floats[1] > 4 + 22 - 1)
				left = Math.min(left, q.floats[0]);
		check(near(left, 4 + builtInWidth("aa bb") - builtInWidth("cc")), 'a line aligned at 1 ends at the box\'s right ($left)');
		wrapped.alignment = 5;
		check(wrapped.alignment == 1, "the alignment is clamped to 0 to 1");
		wrapped.wrapWidth = -3;
		check(wrapped.wrapWidth == 0, "a negative wrap width is clamped to 0");
	}

	static function colorAndOpacity():Void {
		var parent:Node2d = null, text:Text2d = null;
		started(s -> {
			parent = s.world.root.add(new Node2d());
			text = parent.add(new Text2d("A", font("fonts/solid.fnt")));
			text.transform.position.set(50, 40);
		});
		for (_ in 0...3)
			frame();
		text.color = 0xff00ff00;
		drawn();
		var f = quads()[0].floats;
		var x = (f[0] + f[4]) / 2, y = (f[1] + f[5]) / 2;
		check(at(x, y) == 0xff00ff00, 'the color multiplies the glyphs (${StringTools.hex(at(x, y))})');
		check(text.color == 0xff00ff00 && new Text2d("x").color == 0xffffffff, "a text is white by default");
		parent.opacity = .5;
		text.opacity = .5;
		drawn();
		check(quads()[0].color.join(",") == "0,255,0,64", 'the opacity is multiplied down the tree (${quads()[0].color})');
		parent.opacity = 0;
		drawn();
		check(quads().length == 0, "a parent at 0 doesn't draw the text");
	}

	static function turns():Void {
		var parent:Node2d = null, text:Text2d = null;
		var scene = started(s -> {
			text = s.world.root.add(new Text2d("AB"));
			text.anchorX = text.anchorY = 0;
		});
		drawn();
		// At the origin and the camera's start, a place in the layer is the same design pixel.
		var local = [for (q in quads()) [for (k in 0...12) q.floats[k]]];
		parent = scene.world.root.add(new Node2d());
		parent.add(text);
		parent.transform.position.set(30, 20);
		parent.transform.rotation = Math.PI / 3;
		parent.transform.scale.set(2, 1.5);
		text.transform.position.set(4, -2);
		text.transform.rotation = .2;
		scene.world.camera.zoom = 1.5;
		drawn();
		var world = text.computeWorld(new Matrix3());
		var placed = new Vector2(), windowPoint = new Vector2();
		var got = quads();
		check(got.length == local.length, "the turned text draws the same glyphs");
		for (i in 0...local.length)
			for (corner in 0...4) {
				world.transformPoint(local[i][corner * 2], local[i][corner * 2 + 1], placed);
				scene.world.computeWindowPoint(placed.x, placed.y, windowPoint);
				check(near(got[i].floats[corner * 2], windowPoint.x, 1e-3) && near(got[i].floats[corner * 2 + 1], windowPoint.y, 1e-3),
					'glyph $i\'s corner $corner is placed by the node\'s world and the camera ($windowPoint, ${got[i].floats})');
			}
		check(got[0].floats[8] == local[0][8] && got[0].floats[11] == local[0][11], "the glyphs' regions are unchanged");
	}

	static function sampling():Void {
		var builtIn:Text2d = null, baked:Text2d = null, field:Text2d = null;
		started(s -> {
			builtIn = s.world.root.add(new Text2d("A"));
			builtIn.transform.position.set(20, 15);
			baked = s.world.root.add(new Text2d("A", font("fonts/solid.fnt")));
			baked.transform.position.set(20, 40);
			field = s.world.root.add(new Text2d("A?", font("fonts/field.fnt")));
			field.transform.position.set(20, 60);
			field.color = 0xff0000ff;
		});
		for (_ in 0...3)
			frame();
		drawn();
		var graphics = RendererTests.graphics;
		check(graphics.draws.length == 3, 'three fonts are three draws (${graphics.draws.length})');
		check(graphics.draws[0].samplings[0] == Sampling.NEAREST, "the built-in font is sampled nearest, its pixels sharp at any size");
		check(graphics.draws[1].samplings[0] == Sampling.LINEAR, "a baked font is sampled linearly");
		var fragment = (d:Int) -> graphics.shaders.get(graphics.draws[d].pipeline.shader).glsl300es.fragment;
		check(fragment(2).indexOf("fwidth") >= 0 && fragment(0).indexOf("fwidth") < 0 && graphics.draws[2].instanceCount == 2,
			"a distance-field font's glyphs are drawn through the distance-field program");
		var f = quadsOfDraw(2)[0].floats;
		check(at((f[0] + f[4]) / 2, (f[1] + f[5]) / 2) == 0xff0000ff, "and drawn inside their outline");
	}

	static function runs():Void {
		started(s -> for (i in 0...3)
			s.world.root.add(new Text2d("ab")).transform.position.set(15 + i * 30, 20));
		drawn();
		var graphics = RendererTests.graphics;
		check(graphics.draws.length == 1 && graphics.draws[0].instanceCount == 6, "three texts of one font are one draw");
		started(s -> {
			var image = SceneLayer2dTests.filled(2, 2, 0xffff0000);
			s.world.root.add(new Sprite2d(image)).transform.position.set(10, 20);
			s.world.root.add(new Text2d("ab")).transform.position.set(40, 20);
			s.world.root.add(new Sprite2d(image)).transform.position.set(70, 20);
		});
		drawn();
		check(RendererTests.graphics.draws.length == 3,
			'a text between sprites of one image splits their run: three draws (${RendererTests.graphics.draws.length})');
	}

	static function culling():Void {
		var text:Text2d = null;
		var scene = started(s -> {
			text = s.world.root.add(new Text2d("abc"));
			text.transform.position.set(300, 40);
		});
		drawn();
		check(quads().length == 0, "a text outside the view isn't written");
		text.transform.position.x = 100 + text.width / 2 - 2;
		drawn();
		check(quads().length > 0, "one reaching into the view is written");
		text.transform.position.set(50, 40);
		text.transform.rotation = Math.PI / 2;
		scene.world.camera.zoom = 4;
		drawn();
		check(quads().length == 3, "a turned text under a zoom is written whole while its box reaches into the view");
	}

	static function loads():Void {
		var held:Text2d = null, gone:Text2d = null, baked:Text2d = null;
		var scene = started(s -> {
			baked = s.world.root.add(new Text2d("A", font("fonts/solid.fnt")));
			baked.anchorX = baked.anchorY = 0;
			baked.transform.position.set(5, 5);
		});
		for (_ in 0...3)
			frame();
		RendererTests.decoder.hold = true;
		held = scene.world.root.add(new Text2d("A", font("fonts/held.fnt")));
		held.transform.position.set(50, 20);
		gone = scene.world.root.add(new Text2d("A", font("fonts/gone.fnt")));
		gone.transform.position.set(50, 50);
		gone.color = 0xff00ff00;
		for (_ in 0...4)
			frame();
		drawn();
		check(held.width == 0 && held.height == 0 && held.computeBounds() == null, "a text whose font loads isn't sized or bounded");
		check(gone.fontHandle.failed
			&& gone.width == builtInWidth("A")
			&& quads().filter(q -> q.color.join(",") == "255,0,255,255").length == 1,
			"a text whose font failed is drawn in the built-in font in magenta");
		check(quads().length == 2, "and the loading text isn't drawn");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		drawn();
		check(held.width == 5 && quads().length == 3, 'once its font is ready the text is drawn in it (${held.width})');
		// The font's file changed: the text is laid out again in the new data.
		RendererTests.files.files.set("fonts/solid.fnt",
			Bytes.ofString('common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="solid_0.png"\n'
				+ 'chars count=1\nchar id=65 x=0 y=0 width=4 height=6 xoffset=0 yoffset=2 xadvance=7 page=0 chnl=15\n'));
		SceneLayer2dTests.app.assets.notifyChanged("fonts/solid.fnt");
		for (_ in 0...4)
			frame();
		check(baked.width == 7, 'after a hot reload the text is laid out in the new font (${baked.width})');
		RendererTests.events.next.push(GraphicsRestored);
		frame();
		drawn();
		check(quads().length == 3, "after a lost context the texts are drawn from their atlases' new copies");
		var entry = helix.gyre.ResourceTable.entryOf(held.fontHandle.toInt());
		check(entry.uses == 1, "a text uses its font's resource");
		held.dispose();
		check(entry.uses == 0, "and ends the use when disposed");
		var errors = [];
		var listener = (level:helix.log.LogLevel, line:String) -> if (level == helix.log.LogLevel.Error) errors.push(line);
		helix.log.Log.listen(listener);
		held.fontHandle = baked.fontHandle;
		helix.log.Log.unlisten(listener);
		check(errors.length == 1 && entry.uses == 0, "a font assigned to a disposed text is refused and logged");
	}

	static function bounds():Void {
		var text:Text2d = null;
		started(s -> {
			text = s.world.root.add(new Text2d("AB"));
			text.transform.position.set(50, 40);
			text.transform.rotation = Math.PI / 2;
		});
		var w = text.width, h = text.height;
		var box = text.computeBounds(new Aabb2d());
		check(near(box.minX, 50 - h / 2) && near(box.maxX, 50 + h / 2) && near(box.minY, 40 - w / 2) && near(box.maxY, 40 + w / 2),
			'a turned text\'s bounds contain its turned box (${box.minX}, ${box.minY}, ${box.maxX}, ${box.maxY})');
		text.text = "";
		check(text.computeBounds() == null, "an empty text doesn't have bounds");
	}

	static function layoutOnce():Void {
		var text:Text2d = null;
		started(s -> text = s.world.root.add(new Text2d("abc")));
		drawn();
		var width = text.width;
		check(!text.dirty, "a drawn text is laid out");
		text.text = "abc";
		text.color = 0xff00ff00;
		text.alignment = .5;
		text.transform.position.set(30, 30);
		check(!text.dirty, "the same text, a color, an alignment or a move doesn't lay it out again");
		text.text = "abcd";
		check(text.dirty && text.width > width, "another text is laid out again, and is wider");
		text.text = null;
		check(text.text == "" && text.width == 0, "a null text is empty");
	}

	static function main():Void {
		linking();
		placement();
		sizes();
		lines();
		colorAndOpacity();
		turns();
		sampling();
		runs();
		culling();
		loads();
		bounds();
		layoutOnce();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
