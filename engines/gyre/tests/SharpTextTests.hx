import SceneLayer2dTests.Scene2d;
import helix.gyre.Application;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Text2d;
import helix.gyre.UiButton;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;
import helix.gyre.renderer.SharpGlyph;
import helix.gyre.renderer.SharpText;
import helix.services.fonts.FontData;

/** Checks text in TrueType fonts over the renderer tests' fakes, in a design drawn at 2 pixels a unit: a glyph drawn from its font's atlas,
	then rasterized before the next frame's pass at the size it is drawn at and placed on whole pixels; one font at every `UiLabel.size`; panels and
	the texts in them drawn at once;
	a `Text2d` under its scale and the camera's zoom, turned and stretched; the glyphs a frame rasterizes at most; the texture grown, full,
	and without the glyphs that aren't drawn; a lost context; a font loaded again, failed and released; and
	`Application.defaultFontHandle`. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class SharpTextTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static function app():Application
		return SceneLayer2dTests.app;

	static function font(path = "ui.ttf", size = 16):ResourceHandle<FontData>
		return app().resources.loadFontData(path, size);

	static function sharp():SharpText
		return cast app().renderer.sharpGlyphs;

	static function frames(count:Int):Void
		for (_ in 0...count)
			SceneLayer2dTests.frame();

	static function started(build:Scene2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onEnter = build;
		SceneLayer2dTests.start(scene);
		return scene;
	}

	// The first quad's corners in a frame drawn alone, and whether it is of the sharp glyphs' texture.
	static function first():{floats:Array<Float>, sharp:Bool} {
		SceneLayer2dTests.drawn();
		var quads = SceneLayer2dTests.quads();
		return {floats: quads[0].floats, sharp: RendererTests.graphics.draws[quads[0].draw].textures[0] == sharp().texture};
	}

	static function cornersAre(f:Array<Float>, left:Float, top:Float, right:Float, bottom:Float):Bool
		return SceneLayer2dTests.cornersAre(f, left, top, right, bottom);

	static function labels():Void {
		var label:UiLabel = null;
		var scene = started(s -> {
			label = s.ui.add(new UiLabel("", font()));
			label.setRectangle(10, 20, 0, 0);
		});
		frames(3);
		check(label.fontHandle.ready && sharp().texture == 0, "a font without a text drawn doesn't have a texture");
		label.text = "A";
		var soft = first();
		check(!soft.sharp, "a glyph's first draw is from its font's atlas");
		SceneLayer2dTests.drawn();
		var log = RendererTests.graphics.log;
		var written = [for (i in 0...log.length) if (StringTools.startsWith(log[i], "update ")) i],
			begun = [for (i in 0...log.length) if (StringTools.startsWith(log[i], "begin screen")) i];
		check(written.length == 1 && written[0] < begun[0], 'its texels are written before the next frame\'s pass (${log})');
		// The fake's glyph is 1 wide and as high as its line, a pixel right of the pen and its whole height over the baseline.
		var f = first();
		check(f.sharp && cornersAre(f.floats, 10.5, 16, 11, 32), 'the glyph is rasterized for a line of 32 pixels (${f.floats})');
		check(label.width == label.fontHandle.resource.getGlyph("A".code).advance, "its layout is the font's");
		var height = label.height;
		check(near(height, 16), 'a label is its font\'s size (${height})');
		label.size = 8;
		check(label.size == 8, "a label's size is read back");
		first();
		f = first();
		check(near(label.height, 8) && f.sharp && cornersAre(f.floats, 10.5, 18, 11, 26), 'a size of 8 is a line of 16 pixels (${f.floats})');
		check(sharp().placed.length == 2, "each size has its own glyph");
		// A place between two pixels is moved to the nearest.
		label.setRectangle(10.2, 20.3, 0, 0);
		f = first();
		check(cornersAre(f.floats, 10.5, 18.5, 11, 26.5), 'a glyph is placed on whole pixels (${f.floats})');
		label.size = -3;
		check(label.size == 0, "a negative size is clamped to 0");
		first();
		check(near(label.height, 16), "and 0 is the font's own size");
		label.size = 8;
		label.fontHandle = ResourceHandle.none;
		first();
		check(near(label.height, 8), "the built-in font is drawn at a label's size too");
	}

	// The textures of a frame's draws, drawn alone.
	static function drawnTextures():Array<Int> {
		SceneLayer2dTests.drawn();
		return [for (d in RendererTests.graphics.draws) d.textures[0]];
	}

	// Panels with their texts in them, drawn as one with the glyphs' texture.
	static function panels():Void {
		var panels:Array<UiPanel> = [];
		started(s -> {
			for (i in 0...3) {
				var panel = s.ui.add(new UiPanel());
				panel.setRectangle(5, 5 + 20 * i, 40, 18);
				panel.color = 0x80204060;
				panels.push(panel);
			}
		});
		frames(3);
		var plain = drawnTextures();
		check(plain.length == 1, "panels alone are one draw");
		var sharp = sharp();
		check(sharp == null || sharp.texture == 0 || plain[0] == sharp.texture, "with the glyphs' texture once there is one");
		for (panel in panels)
			panel.add(new UiLabel("A", font()));
		frames(4);
		sharp = SharpTextTests.sharp();
		var textures = drawnTextures();
		check(textures.length == 1 && textures[0] == sharp.texture, 'panels with texts in them are one draw ($textures)');
		var quads = SceneLayer2dTests.quads();
		check(quads.length == 6, "a quad for each panel and each glyph, in the tree's order");
		check(cornersAre(quads[0].floats, 5, 5, 45, 23)
			&& quads[0].color.join(",") == "32,64,96,128", "a panel's place and color are its own");
		var middle = (sharp.side - .5) / sharp.side;
		for (k in 8...12)
			check(quads[0].floats[k] == middle, "a panel is drawn with the middle of the texture's last texel");
		panels[0].color = 0xff204060;
		drawnTextures();
		// Two pixels a design pixel: inside the panel, right of its text.
		check(RendererTests.graphics.pixelAt(80, 30) & 0xffffff == 0x204060,
			'which is white and opaque (${StringTools.hex(RendererTests.graphics.pixelAt(80, 30))})');
		// The last texel and the ones around it stay clear of the glyphs, however full the texture is.
		for (g in sharp.placed)
			check(g.x + g.width < sharp.side - 1 && g.y + g.height < sharp.side - 1, "a glyph doesn't reach the last texel's neighbors");
	}

	static function texts():Void {
		var text:Text2d = null;
		var scene = started(s -> {
			text = s.world.root.add(new Text2d("A", font()));
			text.anchorX = text.anchorY = 0;
			text.transform.position.set(10, 20);
		});
		frames(3);
		first();
		var f = first();
		check(f.sharp && cornersAre(f.floats, 10.5, 16, 11, 32), 'a text is drawn as a label is (${f.floats})');
		scene.world.camera.zoom = 2;
		frames(2);
		f = first();
		check(f.sharp && near(f.floats[3] - f.floats[1], 32), 'under a zoom of 2, its line is 64 pixels (${f.floats})');
		scene.world.camera.zoom = 1;
		text.transform.rotation = Math.PI / 2;
		frames(2);
		f = first();
		// A texel more at each edge: 1.5 design pixels for 1 texel, and 17 for 32.
		check(f.sharp && near(Math.abs(f.floats[2] - f.floats[0]), 17) && near(Math.abs(f.floats[5] - f.floats[3]), 1.5),
			'a turned text is drawn with the texels around its glyphs (${f.floats})');
		text.transform.rotation = 0;
		text.transform.scale.set(3, 1);
		frames(2);
		check(!first().sharp, "a stretched text is drawn from its font's atlas");
		text.transform.scale.set(20, 20);
		frames(2);
		f = first();
		check(f.sharp && near(sharp().texelPixels, 640 / SharpText.LARGEST_LINE), "a text larger than the largest line is drawn from it");
	}

	// Whether two placed glyphs share a texel, the clear ones after each counted.
	static function overlapping(glyphs:Array<SharpGlyph>, side:Int):Bool {
		for (i in 0...glyphs.length) {
			var a = glyphs[i];
			if (a.x < 1 || a.y < 1 || a.x + a.width > side || a.y + a.height > side)
				return true;
			for (j in 0...i) {
				var b = glyphs[j];
				if (a.x < b.x + b.width + 2 && b.x < a.x + a.width + 2 && a.y < b.y + b.height + 2 && b.y < a.y + a.height + 2)
					return true;
			}
		}
		return false;
	}

	static function texture():Void {
		var label:UiLabel = null;
		started(s -> label = s.ui.add(new UiLabel("", font())));
		frames(3);
		label.text = [for (c in 40...110) String.fromCharCode(c)].join("");
		SceneLayer2dTests.frame();
		SceneLayer2dTests.frame();
		var sharp = sharp();
		check(sharp.placed.length == SharpText.FRAME_GLYPHS, 'a frame rasterizes ${SharpText.FRAME_GLYPHS} glyphs at most (${sharp.placed.length})');
		frames(2);
		check(sharp.placed.length == 70 && sharp.side == 512, 'the others follow (${sharp.placed.length})');
		// Glyphs as wide as they are high, until the texture is full of them.
		RendererTests.rasterizer.square = true;
		var sizes = [100., 110., 120., 126.];
		for (size in sizes) {
			label.size = size;
			frames(4);
			check(!overlapping(sharp.placed, sharp.side), 'the glyphs of a line of $size don\'t overlap');
		}
		for (g in sharp.placed)
			check(g.x + g.width < sharp.side - 1 && g.y + g.height < sharp.side - 1, "a full texture's last texel and its neighbors are clear of glyphs");
		check(sharp.side == SharpText.LARGEST_SIDE, 'the texture grew to its largest (${sharp.side})');
		check(sharp.fullUntil > sharp.frame, "a texture full of glyphs drawn lately doesn't accept more for a while");
		check(first().floats.length > 0 && SceneLayer2dTests.quads().length == 70, "each glyph without room is drawn from its font's atlas");
		label.size = 40;
		frames(2 * SharpText.IDLE_FRAMES + 8);
		check(sharp.fullUntil <= sharp.frame && first().sharp, "once the others aren't drawn, they are removed for those that are");
		check(!overlapping(sharp.placed, sharp.side), "and the glyphs that remain are placed again");
		var side = sharp.side;
		RendererTests.events.next.push(GraphicsRestored);
		SceneLayer2dTests.frame();
		check(first().sharp && sharp.side == side, "after a lost context the texture is created again with its glyphs");
		RendererTests.rasterizer.square = false;
	}

	static function files():Void {
		var label:UiLabel = null, bad:UiLabel = null;
		started(s -> {
			label = s.ui.add(new UiLabel("A", font()));
			bad = s.ui.add(new UiLabel("A", font("bad.ttf")));
		});
		frames(4);
		var open = RendererTests.rasterizer.openFonts;
		check(bad.fontHandle.failed && open.length == 1, "a file that isn't a font fails, and isn't left open");
		check(first().sharp, "the font is drawn");
		var old = open[0];
		app().assets.notifyChanged("ui.ttf");
		frames(5);
		check(open.length == 1 && open[0] != old && first().sharp, "a changed font is opened again, and the old one closed");
		label.dispose();
		bad.dispose();
		var next = new Scene2d();
		app().changeScene(next);
		frames(4);
		check(app().scene == next && open.length == 0, 'a font is closed as it is released (${open.length})');
	}

	static function defaultFont():Void {
		Application.createPlatform = RendererTests.fakes;
		var app = new Application({title: "Default font", designWidth: 100, designHeight: 75});
		SceneLayer2dTests.app = RendererTests.app = app;
		check(app.defaultFontHandle == ResourceHandle.none, "an application doesn't have a default font at first");
		var handle = app.resources.loadFontData("ui.ttf", 16);
		app.defaultFontHandle = handle;
		check(app.defaultFontHandle == handle, "it is read back");
		var label:UiLabel = null,
			text:Text2d = null,
			button:UiButton = null,
			own:UiLabel = null;
		var scene = new Scene2d();
		scene.onEnter = s -> {
			label = s.ui.add(new UiLabel("A"));
			own = s.ui.add(new UiLabel("A", app.resources.loadBmFontData("fonts/solid.fnt")));
			button = s.ui.add(new UiButton("A"));
			text = s.world.root.add(new Text2d("A"));
		};
		app.start(scene);
		frames(6);
		SceneLayer2dTests.drawn();
		check(label.height == 16 && text.height == 16 && button.label.height() == 16, "a label, a text and a button without a font are drawn in it");
		check(own.height == 10, "a label with a font is drawn in its own");
		check(label.fontHandle == ResourceHandle.none, "a label's own font remains ResourceHandle.none");
		var entry = ResourceTable.entryOf(handle.toInt());
		var next = new Scene2d();
		next.onEnter = s -> label = s.ui.add(new UiLabel("A"));
		app.changeScene(next);
		frames(6);
		check(app.scene == next && !entry.released && label.height == 16, "it remains in the next scene");
		app.defaultFontHandle = ResourceHandle.none;
		frames(1);
		check(label.height == 20, "without it, text is drawn in the built-in font again");
		app.defaultFontHandle = app.resources.loadFontData("bad.ttf", 16);
		frames(4);
		SceneLayer2dTests.drawn();
		check(label.height == 20 && SceneLayer2dTests.quads()[0].color.join(",") == "255,0,255,255",
			"after its load failed, text is drawn in the built-in font in magenta");
		app.quit();
		frames(1);
		app.dispose();
		check(helix.gyre.renderer.DefaultFont.assigned == ResourceHandle.none, "it ends with the application");
	}

	static function main():Void {
		labels();
		panels();
		texts();
		texture();
		files();
		defaultFont();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
