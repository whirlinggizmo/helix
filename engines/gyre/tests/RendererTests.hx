import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SceneTransition;
import helix.gyre.UiBar;
import helix.gyre.UiButton;
import helix.gyre.UiLabel;
import helix.gyre.UiSkin;
import helix.gyre.UiSlider;
import helix.gyre.UiStick;
import helix.gyre.renderer.DefaultFont;
import helix.platform.Key;
import helix.gyre.UiImage;
import helix.gyre.UiNode;
import helix.gyre.UiPanel;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;

/** A scene whose code is provided by the test: its preload, its enter and its update, each called with the scene. */
class DrawnScene extends Scene {
	/** Gets or sets the code called in preload, or null. */
	public var onPreload:DrawnScene->Void = null;

	/** Gets or sets the code called in enter, or null. */
	public var onEnter:DrawnScene->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:DrawnScene->Void = null;

	/** Gets or sets the code called in exit, or null. */
	public var onExit:DrawnScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function preload(resources:Resources):Void
		if (onPreload != null)
			onPreload(this);

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);

	override public function exit():Void
		if (onExit != null)
			onExit(this);
}

/** Checks Gyre's renderer over the platform's fakes and a stand-in GPU that draws the quads into pixels (`PixelGraphics`): the frame
	cleared to the scene's background and the UI drawn over the screen's viewport; a panel, an image and a bar placed by their anchors,
	their stretch and the design size's fit, and drawn in tree order as runs of one texture, an opacity multiplied down its subtree, a
	node that isn't visible skipped, and 300 quads one draw from a grown buffer; `computeRectangle`; `hovered` from the mouse and a finger, a hidden parent's child not hovered;
	an image's size set once it is ready, an image left undrawn while it loads and drawn magenta after its load failed (a node without a size a square of 32 design pixels), its region and cells; the GPU copy of an image created at
	its first draw, replaced when its asset changes, created again after a lost context and released with its resource, and a node drawing
	the texture it resolved until its image, its region, its cell or the copies change (a hot reload, a lost context, another's release); a panel's skin
	refused until the nine slices are built; and an application without UI kinds drawing only its background. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class RendererTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// The fakes an application is constructed over.
	static var system:FakeSystem;
	static var events:FakeEvents;
	static var graphics:PixelGraphics;
	static var files:FakeFileSystem;
	static var decoder:PaintedDecoder;
	static var rasterizer:FakeFontRasterizer;

	static function fakes(?options:ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		events = new FakeEvents();
		graphics = new PixelGraphics();
		files = new FakeFileSystem();
		decoder = new PaintedDecoder();
		rasterizer = new FakeFontRasterizer();
		var window = new FakeWindow();
		// The design size's window, natively requested at that size, at a pixel ratio of 2.
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		window.ratio = 2;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		for (path => text in [
			"a.png" => "2x2",
			"b.png" => "4x4",
			"bad.png" => "junk",
			// TrueType fonts, as the fake rasterizer reads them, and a file that isn't one.
			"ui.ttf" => "font",
			"bad.ttf" => "junk",
			"late.png" => "4x4 ff0000ff",
			// A baked font: an "A" and a "?" on an opaque white page, read as coverage at 255.
			"fonts/solid.fnt" => 'common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="solid_0.png"\n$GLYPHS',
			"fonts/solid_0.png" => "8x8 ffffffff",
			// A distance-field font: the same glyphs on a page of 200, inside the outline everywhere.
			"fonts/field.fnt" =>
			'common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="field_0.png"\n${GLYPHS}distanceField fieldType=sdf distanceRange=4\n',
			"fonts/field_0.png" => "8x8 ffc8c8c8",
			"fonts/held.fnt" => 'common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="held_0.png"\n$GLYPHS',
			"fonts/held_0.png" => "8x8 ffffffff",
			"fonts/gone.fnt" => 'common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="missing.png"\n$GLYPHS'
		])
			files.files.set(path, Bytes.ofString(text));
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: decoder,
			rasterizer: rasterizer,
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	// The baked fonts' glyphs: an "A" 4 by 6 and a "?" 3 by 6, each 2 pixels below the top of a line 10 high.
	static inline final GLYPHS = 'chars count=2\nchar id=65 x=0 y=0 width=4 height=6 xoffset=0 yoffset=2 xadvance=5 page=0 chnl=15\nchar id=63 x=4 y=0 width=3 height=6 xoffset=0 yoffset=2 xadvance=4 page=0 chnl=15\n';

	// One frame, the clock moved first.
	static function frame(app:Application):Bool {
		system.now += 1 / 60;
		return app.frame();
	}

	// Whether two colors' channels are each within a step of rounding.
	static function near(a:Int, b:Int):Bool {
		for (shift in [0, 8, 16, 24])
			if (Math.abs(((a >> shift) & 0xff) - ((b >> shift) & 0xff)) > 1)
				return false;
		return true;
	}

	// The quads drawn since the log was last cleared, over every draw.
	static function instancesDrawn():Int {
		var count = 0;
		for (draw in graphics.draws)
			count += draw.instanceCount;
		return count;
	}

	// The textures created and not disposed, by their size.
	static function texturesOf(width:Int, height:Int):Int
		return [for (t in graphics.textures) if (t.width == width && t.height == height) t].length;

	static function background():Void {
		Application.createPlatform = fakes;
		var app = new Application({title: "Empty", designWidth: 100, designHeight: 75});
		var scene = new DrawnScene();
		scene.background = 0xff336699;
		scene.onEnter = s -> {
			s.ui.add(new UiNode());
		};
		app.start(scene);
		for (_ in 0...4)
			frame(app);
		graphics.forget();
		frame(app);
		check(graphics.log[0] == "begin screen 200 150 clear FF336699" && graphics.log[graphics.log.length - 1] == "end screen",
			"a frame is cleared to the scene's background");
		check(graphics.draws.length == 0 && graphics.pixelAt(100, 75) == 0xff336699, "a UI without nodes that draw draws only the background");
	}

	// The application the step's checks run, constructed over the fakes by started.
	static var app:Application;

	// An application over the fakes at a design of 100 by 75 drawn at 200 by 150, its first scene entered, its background dark grey.
	static function started(onEnter:DrawnScene->Void, ?onPreload:DrawnScene->Void):DrawnScene {
		Application.createPlatform = fakes;
		app = new Application({title: "Renderer", designWidth: 100, designHeight: 75});
		var scene = new DrawnScene();
		scene.background = 0xff202020;
		scene.onEnter = onEnter;
		scene.onPreload = onPreload;
		app.start(scene);
		for (_ in 0...6)
			frame(app);
		check(app.scene == scene, "the scene is entered");
		return scene;
	}

	// The frame's pixel at a design pixel's centre.
	static function at(x:Float, y:Float):Int
		return graphics.pixelAt(Std.int(x * 2 + 1), Std.int(y * 2 + 1));

	// The left edges of the quads drawn this frame whose top is at a design y.
	static function leftsAt(top:Float):Array<Float> {
		var lefts = [];
		for (d in graphics.draws)
			for (i in 0...d.instanceCount) {
				var record = (d.bufferOffsets[1] + (d.firstInstance + i) * 52);
				if (Math.abs(d.instances.getFloat(record + 4) - top) < .01)
					lefts.push(d.instances.getFloat(record));
			}
		return lefts;
	}

	// The built-in font's width of a text at 20 design pixels: each glyph's width and the pixel after it, twice.
	static function builtInWidth(text:String):Float {
		var width = 0.;
		for (c in new haxe.iterators.StringIteratorUnicode(text))
			width += (DefaultFont.WIDTHS[c - 32] + 1) * 2;
		return width;
	}

	// Whether the built-in font's sheet sets a texel.
	static function sheetBit(x:Int, y:Int):Bool {
		var index = y * 128 + x;
		return (DefaultFont.BITS[index >> 5] >>> (index & 31)) & 1 == 1;
	}

	// The pointer's events at a design pixel, in framebuffer pixels.
	static function mouseAt(x:Float, y:Float):Void
		events.next.push(MouseMove(x * 2, y * 2));

	static function mouseDown(x:Float, y:Float):Void
		events.next.push(MouseDown(Left, x * 2, y * 2));

	static function mouseUp(x:Float, y:Float):Void
		events.next.push(MouseUp(Left, x * 2, y * 2));

	// A key pressed and released over two frames.
	static function tap(key:Key):Void {
		events.next.push(KeyDown(key, false));
		frame(app);
		events.next.push(KeyUp(key));
		frame(app);
	}

	static function labels():Void {
		var label:UiLabel = null,
			wrapped:UiLabel = null,
			lines:UiLabel = null,
			broken:UiLabel = null,
			right:UiLabel = null,
			lacking:UiLabel = null;
		started(s -> {
			label = s.ui.add(new UiLabel("Hi"));
			label.setRectangle(4, 4, 0, 0);
			wrapped = s.ui.add(new UiLabel("aa bb cc"));
			wrapped.wrapWidth = builtInWidth("aa bb");
			wrapped.setRectangle(4, 30, 0, 0);
			wrapped.visible = false;
			lines = s.ui.add(new UiLabel("one\ntwo"));
			lines.visible = false;
			broken = s.ui.add(new UiLabel("abcdefgh"));
			broken.wrapWidth = builtInWidth("abc");
			broken.visible = false;
			lacking = s.ui.add(new UiLabel("\u0100"));
			lacking.visible = false;
		});
		check(app.renderer.drawFailures == null, "the failed-load screen isn't installed by default");
		graphics.forget();
		frame(app);
		check(label.width == builtInWidth("Hi") && label.height == 20,
			'the built-in font sizes a label to its text at 20 design pixels (${label.width} by ${label.height})');
		// Every design pixel of the label: its glyph's texel at twice its size, white where the sheet's bit is set.
		var font = DefaultFont.font(), pen = 4, wrong = 0, lit = 0;
		for (c in [for (c in new haxe.iterators.StringIteratorUnicode("Hi")) c]) {
			var g = font.getGlyph(c);
			for (y in 0...20)
				for (x in 0...Std.int(g.advance * 2)) {
					var on = x < g.width * 2 && sheetBit(g.x + (x >> 1), g.y + (y >> 1));
					var pixel = at(pen + x, 4 + y);
					if (pixel != (on ? 0xffffffff : 0xff202020))
						wrong++;
					if (on)
						lit++;
				}
			pen += Std.int(g.advance * 2);
		}
		check(wrong == 0 && lit > 20, 'the built-in font\'s glyphs are drawn at 20 design pixels, each texel 2 by 2 ($wrong pixels wrong of $lit lit)');
		check(texturesOf(128, 128) == 1, "the built-in font's atlas is one texture");

		// Laid out only when its text, font or wrap width changes.
		var first = label.label.layout.lines[0];
		label.color = 0xff00ff00;
		label.alignment = 1;
		frame(app);
		check(label.label.layout.lines[0] == first, "a label isn't laid out again when its text doesn't change");
		label.text = "Hi there";
		frame(app);
		check(label.label.layout.lines[0] != first
			&& label.width == builtInWidth("Hi there"), "a label is laid out again when its text changes");

		// Wrapping and line breaks.
		wrapped.visible = lines.visible = broken.visible = lacking.visible = true;
		wrapped.alignment = 1;
		graphics.forget();
		frame(app);
		check(wrapped.label.layout.lines.length == 2 && wrapped.width == builtInWidth("aa bb") && wrapped.height == 42,
			'a label wraps between words at its wrap width, a line 22 below the one above (${wrapped.height})');
		check(lines.label.layout.lines.length == 2 && lines.width == builtInWidth("one"), "a line break starts a new line");
		var widths = broken.label.layout.widths;
		check(broken.label.layout.lines.length >= 3 && widths.filter(w -> w > broken.wrapWidth).length == 0,
			"a word wider than the wrap width is broken between its characters");
		var second = leftsAt(30 + 22);
		check(second.length > 0 && Lambda.fold(second, Math.min, 999.) == 4 + builtInWidth("aa bb") - builtInWidth("cc"),
			"a line aligned at 1 ends at the label's right");
		check(lacking.width == builtInWidth("?"), "a character the font lacks is drawn as its ?");
	}

	static function bakedFonts():Void {
		var baked:UiLabel = null,
			field:UiLabel = null,
			held:UiLabel = null,
			gone:UiLabel = null;
		var scene = started(s -> {
			baked = s.ui.add(new UiLabel("AA", app.resources.loadBmFontData("fonts/solid.fnt")));
			baked.setRectangle(10, 10, 0, 0);
			baked.color = 0xff00ff00;
			field = s.ui.add(new UiLabel("A?", app.resources.loadBmFontData("fonts/field.fnt")));
			field.setRectangle(10, 30, 0, 0);
			field.color = 0xff0000ff;
		}, s -> {
			app.resources.loadBmFontData("fonts/solid.fnt");
			app.resources.loadBmFontData("fonts/field.fnt");
		});
		check(app.renderer.drawFailures == null, "a load doesn't install the failed-load screen");
		graphics.forget();
		frame(app);
		check(baked.width == 10 && baked.height == 10, 'a baked font sizes its label from its advances and its line (${baked.width} by ${baked.height})');
		check(at(11, 13) == 0xff00ff00 && at(13, 17) == 0xff00ff00 && at(16, 13) == 0xff00ff00, "a baked font's glyphs are drawn from its page");
		check(at(11, 11) == 0xff202020 && at(14, 13) == 0xff202020, "between and above its glyphs the background remains");
		check(texturesOf(8, 8) == 2, "each font's atlas is one texture, created at its first draw");
		var distance = graphics.draws.filter(d -> graphics.shaders.get(d.pipeline.shader).glsl300es.fragment.indexOf("fwidth") >= 0);
		check(distance.length == 1 && distance[0].instanceCount == 2, "a distance-field font's glyphs are drawn through the distance-field program");
		check(at(11, 33) == 0xff0000ff && at(16, 33) == 0xff0000ff, "and drawn inside their outline");

		// A font that loads isn't drawn, and one whose load failed is drawn in the built-in font in magenta.
		decoder.hold = true;
		scene.onUpdate = s -> {
			held = s.ui.add(new UiLabel("A", app.resources.loadBmFontData("fonts/held.fnt")));
			held.setRectangle(50, 10, 0, 0);
			gone = s.ui.add(new UiLabel("A", app.resources.loadBmFontData("fonts/gone.fnt")));
			gone.setRectangle(50, 40, 0, 0);
			s.onUpdate = null;
		};
		for (_ in 0...4)
			frame(app);
		check(held.width == 0 && at(51, 13) == 0xff202020, "a label whose font loads isn't drawn or sized");
		check(gone.fontHandle.failed && gone.width == builtInWidth("A") && at(51, 46) == 0xffff00ff,
			"a label whose font failed is drawn in the built-in font in magenta");
		decoder.hold = false;
		for (_ in 0...3)
			frame(app);
		check(held.width == 5 && at(51, 13) == 0xffffffff, "and drawn in its font once it is ready");
		var entry = helix.gyre.ResourceTable.entryOf(held.fontHandle.toInt());
		check(entry.uses == 1, "a label uses its font's resource");
		held.dispose();
		check(entry.uses == 0, "and ends the use when disposed");
	}

	// A 6 by 6 image: 2 by 2 corners red, the edges between them green, the middle blue.
	static function nineImage():ImageData {
		var pixels = Bytes.alloc(6 * 6 * 4);
		for (y in 0...6)
			for (x in 0...6) {
				var edgeX = x < 2 || x >= 4, edgeY = y < 2 || y >= 4;
				var color = edgeX && edgeY ? 0xffff0000 : edgeX || edgeY ? 0xff00ff00 : 0xff0000ff;
				var at = (y * 6 + x) * 4;
				pixels.set(at, (color >> 16) & 0xff);
				pixels.set(at + 1, (color >> 8) & 0xff);
				pixels.set(at + 2, color & 0xff);
				pixels.set(at + 3, 255);
			}
		return new ImageData("", 6, 6, pixels);
	}

	// A button's skin of four states, each a cell 4 high of one color, top to bottom: normal, focused, pressed, disabled.
	static final STATES = [0xff800000, 0xff008000, 0xff000080, 0xff808000];

	static function statesImage():ImageData {
		var pixels = Bytes.alloc(4 * 16 * 4);
		for (y in 0...16)
			for (x in 0...4) {
				var color = STATES[y >> 2], at = (y * 4 + x) * 4;
				pixels.set(at, (color >> 16) & 0xff);
				pixels.set(at + 1, (color >> 8) & 0xff);
				pixels.set(at + 2, color & 0xff);
				pixels.set(at + 3, 255);
			}
		return new ImageData("", 4, 16, pixels);
	}

	static function skins():Void {
		var panel:UiPanel = null, small:UiPanel = null;
		var handle:helix.gyre.ResourceHandle<ImageData> = helix.gyre.ResourceHandle.none;
		started(s -> {
			handle = app.resources.createImageData(nineImage());
			var skin:UiSkin = {
				imageHandle: handle,
				left: 2,
				top: 2,
				right: 2,
				bottom: 2
			};
			panel = s.ui.add(new UiPanel(skin));
			panel.setRectangle(10, 10, 20, 12);
			small = s.ui.add(new UiPanel(skin));
			small.setRectangle(40, 10, 2, 2);
		});
		graphics.forget();
		frame(app);
		check(at(10, 10) == 0xffff0000 && at(11, 11) == 0xffff0000 && at(29, 21) == 0xffff0000 && at(28, 10) == 0xffff0000,
			"a skin's corners are drawn at their size");
		check(at(12, 10) == 0xff00ff00 && at(27, 11) == 0xff00ff00 && at(10, 15) == 0xff00ff00 && at(20, 21) == 0xff00ff00,
			"its edges are stretched along their length");
		check(at(12, 12) == 0xff0000ff && at(20, 15) == 0xff0000ff && at(27, 19) == 0xff0000ff, "its middle is stretched both ways");
		check(at(9, 10) == 0xff202020 && at(30, 15) == 0xff202020, "within the panel's rectangle");
		check(at(40, 10) == 0xffff0000 && at(41, 11) == 0xffff0000 && graphics.pixelAt(81, 21) == 0xffff0000,
			"a panel smaller than the skin's edges shrinks them in proportion");
		var entry = helix.gyre.ResourceTable.entryOf(handle.toInt());
		check(entry.uses == 2, "each panel uses its skin's image");
		small.skin = null;
		check(entry.uses == 1, "and ends the use when the skin is replaced");
		panel.color = 0xff808080;
		frame(app);
		check(near(at(20, 15), 0xff000080), "a skin is multiplied by the panel's color");
	}

	static function buttons():Void {
		var plain:UiButton = null,
			skinned:UiButton = null,
			touch:UiButton = null;
		var presses:Array<Int> = [], updates = 0, skinnedPresses = 0;
		var scene = started(s -> {
			plain = s.ui.add(new UiButton("Go"));
			plain.setRectangle(10, 10, 40, 20);
			plain.onPress = () -> presses.push(updates);
			var skin:UiSkin = {
				imageHandle: app.resources.createImageData(statesImage()),
				left: 1,
				top: 1,
				right: 1,
				bottom: 1,
				cellHeight: 4,
				cellPaddings: [0, 0, 1, 0]
			};
			skinned = s.ui.add(new UiButton("", skin));
			skinned.setRectangle(10, 40, 40, 10);
			skinned.onPress = () -> skinnedPresses++;
			touch = s.ui.add(new UiButton(""));
			touch.setRectangle(60, 10, 20, 20);
			touch.action = "jump";
			touch.focusable = false;
		});
		scene.onUpdate = s -> updates++;
		graphics.forget();
		frame(app);
		check(at(11, 11) == 0xff5a5a5a && at(11, 41) == STATES[0], "a button is drawn in its normal state, flat or from its skin's first cell");
		var white = 0;
		for (x in 10...50)
			for (y in 10...30)
				if (at(x, y) == 0xffffffff)
					white++;
		check(white > 10, "its text is drawn on it in the built-in font");
		var lefts = leftsAt(10).filter(x -> x > 10 && x < 50);
		check(lefts.length == 2
			&& Lambda.fold(lefts, Math.min, 999.) == Math.round(10 + (40 - builtInWidth("Go")) / 2), 'centred (${lefts})');

		// The pointer over it, down, and up: pressed on its release over it, before the scene's update.
		mouseAt(12, 12);
		frame(app);
		check(at(11, 11) == 0xff787878 && plain.hovered, "a button under the pointer is drawn in its focused state");
		mouseDown(12, 12);
		frame(app);
		check(at(11, 11) == 0xff3c3c3c && presses.length == 0, "a button under a pointer down is drawn pressed and isn't pressed yet");
		mouseUp(12, 12);
		frame(app);
		check(presses.length == 1 && presses[0] == updates - 1, 'a button is pressed when the pointer lifts over it, before the scene\'s update (${presses})');
		mouseDown(12, 12);
		frame(app);
		mouseAt(90, 70);
		frame(app);
		mouseUp(90, 70);
		frame(app);
		check(presses.length == 1, "a pointer lifted away from the button doesn't press it");

		// The skin's states.
		mouseAt(12, 42);
		frame(app);
		check(at(11, 41) == STATES[1], "a skinned button under the pointer is drawn from its focused cell");
		mouseDown(12, 42);
		frame(app);
		check(at(11, 41) == STATES[2] && at(11, 49) == 0xff202020 && at(11, 48) == STATES[2], "pressed, from its pressed cell, a row shorter by its padding");
		mouseUp(12, 42);
		frame(app);
		check(skinnedPresses == 1, "a skinned button is pressed too");
		skinned.enabled = false;
		mouseDown(12, 42);
		frame(app);
		mouseUp(12, 42);
		frame(app);
		check(at(11, 41) == STATES[3] && skinnedPresses == 1, "a disabled button is drawn from its disabled cell and isn't pressed");
		plain.enabled = false;
		frame(app);
		check(at(11, 11) == 0xff464646, "a disabled flat button is drawn in its disabled grey");
		plain.enabled = skinned.enabled = true;
		mouseAt(95, 70);
		frame(app);

		// An action, down while a finger is on the button.
		events.next.push(TouchDown(5, 140, 40));
		frame(app);
		check(app.actions.isDown("jump") && app.actions.isPressed("jump"), "a button's action is pressed as a finger lands on it");
		frame(app);
		check(app.actions.isDown("jump") && !app.actions.isPressed("jump"), "and down while the finger stays");
		events.next.push(TouchUp(5, 140, 40));
		frame(app);
		check(!app.actions.isDown("jump") && app.actions.isReleased("jump"), "and released as it lifts");
		frame(app);

		// The focus, moved by the UI's actions among the focusable buttons, and "ui-press".
		check(!plain.focused, "the focus isn't on any button at first");
		tap(Down);
		check(plain.focused, "ui-down focuses the first focusable button");
		check(at(11, 11) == 0xff787878, "a focused button is drawn in its focused state");
		tap(Down);
		check(skinned.focused && !plain.focused, "ui-down moves the focus to the nearest button below");
		tap(Right);
		check(skinned.focused, "a button that isn't focusable is skipped");
		tap(Up);
		check(plain.focused, "ui-up moves it back");
		var before = presses.length;
		tap(Enter);
		check(presses.length == before + 1, "ui-press presses the focused button");
		skinned.focus();
		check(skinned.focused && !plain.focused, "focus() moves the focus");
		skinned.enabled = false;
		frame(app);
		check(!skinned.focused, "a disabled button loses the focus");
		touch.dispose();
		check(app.actions.getBindings("jump").length == 0, "a disposed button's action is unbound");
	}

	static function sliders():Void {
		var slider:UiSlider = null;
		var changes:Array<Float> = [];
		started(s -> {
			slider = s.ui.add(new UiSlider(0, 10));
			slider.setRectangle(10, 50, 50, 10);
			slider.onChange = v -> changes.push(v);
		});
		check(slider.value == 0 && slider.min == 0 && slider.max == 10, "a slider starts at its minimum");
		mouseDown(35, 55);
		frame(app);
		check(slider.value == 5 && changes.length == 1 && changes[0] == 5, 'a press on the track moves the handle there (${slider.value})');
		mouseAt(100, 55);
		frame(app);
		check(slider.value == 10, "dragging moves it with the pointer, clamped to the maximum");
		mouseUp(100, 55);
		frame(app);
		mouseAt(0, 0);
		frame(app);
		tap(Down);
		check(slider.value == 10, "the focus reaches a slider");
		tap(Left);
		check(slider.value == 9 && changes[changes.length - 1] == 9, "ui-left moves a focused slider by its step, a tenth of its range");
		var count = changes.length;
		slider.value = 3;
		check(slider.value == 3 && changes.length == count, "an assigned value doesn't call onChange");
		slider.value = -4;
		check(slider.value == 0, "an assigned value is clamped");
		slider.value = 3;
		graphics.forget();
		frame(app);
		// The handle, 5 wide, at 0.3 of the 45 it travels; the track's middle third filled to the handle.
		check(at(25, 55) != 0xff202020 && (at(25, 55) == 0xffffffff || at(25, 55) == 0xffd0d0d0), "the handle is drawn at the value");
		check(at(12, 55) == 0xff8a8a8a && at(50, 55) == 0xff3c3c3c && at(12, 51) == 0xff202020, "the track is filled to the handle");
		slider.enabled = false;
		mouseDown(50, 55);
		frame(app);
		check(slider.value == 3, "a disabled slider isn't moved");
		mouseUp(50, 55);
		frame(app);
	}

	static function sticks():Void {
		var stick:UiStick = null, button:UiButton = null;
		started(s -> {
			stick = s.ui.add(new UiStick("left", "right", "up", "down"));
			stick.stretch = Both;
			stick.radius = 30;
			button = s.ui.add(new UiButton(""));
			button.setRectangle(0, 0, 20, 20);
		});
		graphics.forget();
		frame(app);
		check(at(50, 40) == 0xff202020, "a stick isn't drawn until a finger lands on it");
		events.next.push(TouchDown(1, 100, 80));
		frame(app);
		check((at(50, 40 - 27) & 0xff) > 0x60 && (at(50, 40 - 15) & 0xff) == 0x20, "a ring is drawn where the finger lands, its radius the stick's");
		check((at(50, 40) & 0xff) > 0x80, "and a knob under the finger");
		check(app.actions.getValue("right") == 0, "a finger that hasn't moved doesn't set an action");
		events.next.push(TouchMove(1, 130, 80));
		frame(app);
		check(Math.abs(app.actions.getValue("right") - .5) < 1e-6 && app.actions.getValue("left") == 0,
			"a finger moved half the radius sets its action to a half");
		var v = app.actions.computeVector("left", "right", "up", "down");
		check(Math.abs(v.x - .5) < 1e-6 && v.y == 0, "read as a gamepad's stick is");
		events.next.push(TouchMove(1, 100, 80 - 400));
		frame(app);
		check(app.actions.getValue("up") == 1 && app.actions.isDown("up"), "beyond the radius, fully");
		events.next.push(TouchUp(1, 100, 80 - 400));
		frame(app);
		check(app.actions.getValue("up") == 0 && !app.actions.isDown("up") && at(50, 40) == 0xff202020,
			"a lifted finger hides the stick and releases its actions");
		events.next.push(TouchDown(2, 20, 20));
		frame(app);
		check(stick.grabbedBy == -2, "a finger that lands on a button isn't the stick's");
		events.next.push(TouchUp(2, 20, 20));
		frame(app);
	}

	static function fades():Void {
		var order:Array<String> = [];
		var first = started(s -> {});
		first.onExit = s -> order.push("exit first");
		var next = new DrawnScene();
		next.background = 0xff406080;
		next.onEnter = s -> order.push("enter next");
		app.changeScene(next, Fade(1, 0xff000000));
		var frames = 0;
		while (app.scene != next && frames < 100) {
			frame(app);
			frames++;
			if (frames == 15)
				check(near(at(50, 40), 0xff101010), 'the Fade covers the view as the current scene plays (${StringTools.hex(at(50, 40))})');
		}
		check(frames >= 30 && frames <= 31, 'the scene changes once the color covers the view, at its half ($frames frames)');
		check(at(50, 40) == 0xff000000, "the frame it changes in is covered");
		check(order.join(", ") == "exit first, enter next", "the current scene exits, then the next enters");
		// The frame after the change detects it, and starts the second half.
		for (_ in 0...16)
			frame(app);
		check(near(at(50, 40), 0xff203040), 'over its second half the color uncovers the next scene (${StringTools.hex(at(50, 40))})');
		for (_ in 0...15)
			frame(app);
		check(at(50, 40) == 0xff406080 && app.renderer.drawFade == null, "and is removed once it has");

		// The color retained while the next scene's resources load.
		var slow = new DrawnScene();
		slow.background = 0xff808080;
		slow.onPreload = s -> app.resources.loadImageData("late.png");
		decoder.hold = true;
		app.changeScene(slow, Fade(.2, 0xff000000));
		for (_ in 0...20)
			frame(app);
		check(app.scene == next && at(50, 40) == 0xff000000, "the color is retained while the next scene's resources load");
		decoder.hold = false;
		for (_ in 0...3)
			frame(app);
		check(app.scene == slow, "the scene changes once they are ready");
		for (_ in 0...10)
			frame(app);
		check(at(50, 40) == 0xff808080, "and the color uncovers it");

		// A failed load: the color uncovers the current scene.
		var failing = new DrawnScene();
		failing.onPreload = s -> app.resources.loadImageData("bad.png");
		app.changeScene(failing, Fade(.2, 0xff000000));
		for (_ in 0...30)
			frame(app);
		check(app.scene == slow && app.failedLoads.length == 1 && at(97, 70) == 0xff808080,
			"a scene whose load failed isn't entered, and the color uncovers the current one");
	}

	static function failedLoads():Void {
		var current = started(s -> {});
		var failing = new DrawnScene();
		failing.onPreload = s -> {
			app.resources.loadImageData("bad.png");
			app.resources.loadImageData("a.png");
		};
		app.changeScene(failing);
		for (_ in 0...4)
			frame(app);
		check(app.scene == current
			&& app.failedLoads.join("|") == "bad.png: not an image", 'the failed loads are recorded (${app.failedLoads})');
		check(!app.failedLoadsDisplayed && app.renderer.drawFailures == null && at(9, 9) == 0xff202020, "by default they are logged and aren't displayed");
		app.failedLoadsDisplayed = true;
		check(app.failedLoadsDisplayed, "failedLoadsDisplayed reads back true once set");
		frame(app);
		check(near(at(9, 9), 0xff121212), 'a dark panel at the top left (${StringTools.hex(at(9, 9))})');
		var white = 0;
		for (x in 16...60)
			for (y in 16...36)
				if (at(x, y) == 0xffffffff)
					white++;
		var below = 0;
		for (x in 16...60)
			for (y in 38...58)
				if (at(x, y) == 0xffffffff)
					below++;
		check(white > 20 && below > 20 && at(97, 9) == 0xff202020,
			"the failure in white text in the built-in font, wrapped between words to the visible width");
		frame(app);
		check(near(at(9, 9), 0xff121212), "the list remains while the current scene plays");
		app.changeScene(new DrawnScene());
		for (_ in 0...3)
			frame(app);
		check(app.failedLoads.length == 0 && at(9, 9) == 0xff202020, "until the next changeScene");
		app.failedLoadsDisplayed = false;
		var unshown = new DrawnScene();
		unshown.onPreload = s -> app.resources.loadImageData("bad.png");
		app.changeScene(unshown);
		for (_ in 0...4)
			frame(app);
		check(app.failedLoads.length == 1 && !app.failedLoadsDisplayed && at(9, 9) == 0xff202020,
			"and aren't displayed once failedLoadsDisplayed is false again");

		// Before the first scene: over the background.
		Application.createPlatform = fakes;
		app = new Application({title: "Renderer", designWidth: 100, designHeight: 75});
		app.failedLoadsDisplayed = true;
		var unentered = new DrawnScene();
		unentered.onPreload = s -> app.resources.loadImageData("bad.png");
		app.start(unentered);
		for (_ in 0...6)
			frame(app);
		check(app.scene == null && app.failedLoads.length == 1 && near(at(9, 9), 0xff0e0e0e),
			"a first scene that failed lists its failures over the background");
	}

	static function cachedTextures():Void {
		var reloaded:UiImage = null, kept:UiImage = null, gone:UiImage = null;
		var keptHandle:helix.gyre.ResourceHandle<ImageData> = helix.gyre.ResourceHandle.none;
		var goneHandle:helix.gyre.ResourceHandle<ImageData> = helix.gyre.ResourceHandle.none;
		var scene = started(s -> {
			reloaded = s.ui.add(new UiImage(app.resources.loadImageData("late.png")));
			reloaded.setRectangle(10, 10, 10, 10);
			keptHandle = app.resources.createImageData(ImageData.filled(2, 2, 0xffffff00));
			kept = s.ui.add(new UiImage(keptHandle));
			kept.setRectangle(30, 10, 10, 10);
			goneHandle = app.resources.createImageData(ImageData.filled(2, 2, 0xff00ffff));
			gone = s.ui.add(new UiImage(goneHandle));
			gone.setRectangle(50, 10, 10, 10);
		}, s -> app.resources.loadImageData("late.png"));
		frame(app);
		check(at(15, 15) == 0xff0000ff && at(35, 15) == 0xffffff00 && at(55, 15) == 0xff00ffff, "each image is drawn with its texture");
		var first = reloaded.drawnTexture;
		frame(app);
		check(reloaded.drawnTexture == first && at(15, 15) == 0xff0000ff, "a node draws the texture it resolved until something changes");

		// A changed asset: the node draws the new copy.
		files.files.set("late.png", Bytes.ofString("4x2 ff00ff00"));
		app.assets.notifyChanged("late.png");
		for (_ in 0...3)
			frame(app);
		check(reloaded.drawnTexture != first && at(15, 15) == 0xff00ff00, "after a hot reload the node draws the new image's copy");
		check(reloaded.drawnV1 == 1 && reloaded.drawnU1 == 1, "its region read from the new image");

		// The region changed: its texture coordinates follow.
		reloaded.setRegion(0, 0, 2, 1);
		frame(app);
		check(reloaded.drawnU1 == .5 && reloaded.drawnV1 == .5, 'a changed region is drawn at once (${reloaded.drawnU1}, ${reloaded.drawnV1})');
		reloaded.setCell(1, 2, 2);
		frame(app);
		check(reloaded.drawnU0 == .5 && reloaded.drawnU1 == 1, "and a changed cell");

		// A lost context: each node draws the texture created again.
		var keptTexture = kept.drawnTexture,
			reloadedTexture = reloaded.drawnTexture;
		events.next.push(GraphicsRestored);
		frame(app);
		check(kept.drawnTexture != keptTexture
			&& reloaded.drawnTexture != reloadedTexture
			&& at(35, 15) == 0xffffff00
			&& at(15, 15) == 0xff00ff00,
			"after a lost context each node draws its image's new copy");

		// Another image released: the other nodes draw their own textures, and a new image its own.
		keptTexture = kept.drawnTexture;
		gone.dispose();
		app.resources.release(goneHandle);
		var added = scene.ui.add(new UiImage(app.resources.createImageData(ImageData.filled(2, 2, 0xffff00ff))));
		added.setRectangle(50, 30, 10, 10);
		frame(app);
		check(kept.drawnTexture == keptTexture && at(35, 15) == 0xffffff00 && at(55, 15) == 0xff202020 && at(55, 35) == 0xffff00ff,
			"after another image's release the nodes draw their own textures");

		// The node's image replaced: the node draws the new one.
		kept.imageHandle = added.imageHandle;
		frame(app);
		check(kept.drawnTexture == added.drawnTexture && at(35, 15) == 0xffff00ff, "a node assigned another image draws it");
	}

	// The UI drawn by its z indices, whose sums order nodes wherever they are in the tree.
	static function order():Void {
		var red:UiPanel = null,
			green:UiPanel = null,
			blue:UiPanel = null,
			group:UiNode = null;
		started(s -> {
			red = s.ui.add(new UiPanel());
			red.setRectangle(10, 10, 20, 20);
			red.color = 0xffff0000;
			group = s.ui.add(new UiNode());
			green = group.add(new UiPanel());
			green.setRectangle(20, 10, 20, 20);
			green.color = 0xff00ff00;
			blue = green.add(new UiPanel());
			blue.setRectangle(0, 10, 20, 10);
			blue.color = 0xff0000ff;
		});
		var shows = (upper:Int, lower:Int, message:String) -> {
			graphics.forget();
			frame(app);
			check(near(at(25, 15), upper) && near(at(25, 25), lower), message);
		};
		shows(0xff00ff00, 0xff0000ff, "without z indices, the tree's order");
		red.zIndex = 1;
		shows(0xffff0000, 0xffff0000, "a node of a greater z index over the others");
		check(near(at(35, 15), 0xff00ff00) && near(at(35, 25), 0xff0000ff), "which remain in their order beside it");
		group.zIndex = 1;
		shows(0xff00ff00, 0xff0000ff, "of equal sums, the tree's order");
		red.zIndex = 2;
		blue.zIndex = 2;
		shows(0xffff0000, 0xff0000ff, "a sum is over every parent's, so a child is over what its parent is under");
		blue.zIndex = -1;
		shows(0xffff0000, 0xffff0000, "a negative one");
		check(near(at(35, 25), 0xff00ff00), "places a child under its parent");
		blue.zIndex = 5;
		group.visible = false;
		shows(0xffff0000, 0xffff0000, "a hidden node isn't drawn with those under it");
		group.visible = true;
		group.opacity = .5;
		red.visible = false;
		shows(0xff109010, 0xff084888, "each drawn at the product of its parents' opacities");
		group.opacity = 1;
		red.visible = true;
		red.zIndex = group.zIndex = blue.zIndex = 0;
		shows(0xff00ff00, 0xff0000ff, "set to 0 again, the tree's order");
	}

	static function main():Void {
		background();
		Application.createPlatform = fakes;
		var app = new Application({title: "Renderer", designWidth: 100, designHeight: 75});
		var panel:UiPanel = null,
			image:UiImage = null,
			bar:UiBar = null,
			shade:UiNode = null,
			card:UiPanel = null,
			loaded:UiImage = null;
		var green:helix.gyre.ResourceHandle<ImageData> = helix.gyre.ResourceHandle.none;
		var scene = new DrawnScene();
		scene.background = 0xff202020;
		scene.onPreload = s -> {
			app.resources.loadImageData("a.png");
		};
		scene.onEnter = s -> {
			panel = s.ui.add(new UiPanel());
			panel.setRectangle(10, 5, 20, 10);
			panel.color = 0xffff0000;
			green = app.resources.createImageData(ImageData.filled(2, 2, 0xff00ff00));
			image = s.ui.add(new UiImage(green));
			image.anchor = BottomRight;
			image.setRectangle(-5, -5, 10, 10);
			bar = s.ui.add(new UiBar());
			bar.anchor = Bottom;
			bar.stretch = Width;
			bar.setRectangle(10, -2, 0, 6);
			bar.value = .5;
			bar.color = 0xff0000ff;
			bar.backgroundColor = 0xff000000;
			shade = s.ui.add(new UiNode());
			shade.stretch = Both;
			shade.opacity = .5;
			card = shade.add(new UiPanel());
			card.anchor = Center;
			card.setRectangle(0, 0, 20, 10);
			loaded = s.ui.add(new UiImage(app.resources.loadImageData("a.png")));
			loaded.visible = false;
		};
		app.start(scene);
		for (_ in 0...6)
			frame(app);
		check(app.scene == scene && panel != null, "the scene is entered");
		graphics.forget();
		frame(app);

		// The UI's pass: placed by anchor, stretch and fit, drawn in tree order as runs of one texture.
		check(graphics.log.indexOf("viewport 0 0 200 150") >= 0, "the UI is drawn over the screen's viewport");
		check(graphics.draws.length == 3,
			'a run of one texture is one draw: the panel, the image, then the bar and the shaded card (${graphics.draws.length})');
		check(graphics.draws[0].instanceCount == 1 && graphics.draws[1].instanceCount == 1 && graphics.draws[2].instanceCount == 3,
			"the bar's two parts and the card share the white texture's run");
		check(graphics.pixelAt(30, 20) == 0xffff0000 && graphics.pixelAt(19, 20) == 0xff202020 && graphics.pixelAt(60, 20) == 0xff202020,
			"a panel at its offset from the top left, scaled by the fit");
		check(graphics.pixelAt(170, 120) == 0xff00ff00
			&& graphics.pixelAt(189, 139) == 0xff00ff00
			&& graphics.pixelAt(190, 140) == 0xff202020,
			"an image anchored at the bottom right, its offset inward");
		check(graphics.pixelAt(20, 140) == 0xff0000ff
			&& graphics.pixelAt(99, 140) == 0xff0000ff
			&& graphics.pixelAt(100, 140) == 0xff000000
			&& graphics.pixelAt(179, 140) == 0xff000000
			&& graphics.pixelAt(180, 140) == 0xff202020,
			"a bar stretched across less its margins, filled to its value and empty after it");
		check(bar.width == 80, "a stretched width is set each frame");
		check(near(graphics.pixelAt(100, 75), 0xff909090) && graphics.pixelAt(79, 75) == 0xff202020,
			"a card centred in a shade of half opacity is drawn at half its alpha");
		check(texturesOf(2, 2) == 1, "an image that isn't drawn doesn't have a copy on the GPU");

		// The rectangles computed.
		var r = image.computeRectangle();
		check(r.minX == 85 && r.minY == 60 && r.maxX == 95 && r.maxY == 70, "computeRectangle applies the anchors, in design pixels");
		var out = new Aabb2d();
		check(card.computeRectangle(out) == out && out.minX == 40 && out.minY == 32.5 && out.maxX == 60, "into an out, through the parents");
		var top = scene.ui.computeRectangle();
		check(top.minX == 0 && top.maxX == 100 && top.maxY == 75, "the root is the visible part of the design size");
		var loose = new UiNode();
		loose.setRectangle(5, 5, 40, 30);
		var inner = loose.add(new UiNode());
		inner.anchor = BottomRight;
		inner.setRectangle(0, 0, 10, 10);
		r = inner.computeRectangle();
		check(r.minX == 35 && r.minY == 25, "a tree outside a scene is placed in its top node's rectangle");

		// hovered, from the mouse and the fingers.
		check(app.installedPointer == null, "the pointer isn't installed before hovered is read");
		events.next.push(MouseMove(181, 131));
		frame(app);
		check(image.hovered && !panel.hovered, "the node under the mouse is hovered");
		check(app.installedPointer != null, "the first read installs the pointer");
		events.next.push(MouseMove(30, 20));
		frame(app);
		check(panel.hovered && !image.hovered, "the pointer follows the mouse each frame");
		events.next.push(MouseLeave);
		frame(app);
		check(!panel.hovered, "a mouse that left the window doesn't hover");
		events.next.push(TouchDown(3, 100, 75));
		frame(app);
		check(card.hovered && shade.hovered, "a finger hovers the nodes under it");
		events.next.push(TouchUp(3, 100, 75));
		frame(app);
		check(card.hovered, "a finger lifted this frame still hovers");
		frame(app);
		check(!card.hovered, "and doesn't after it");
		events.next.push(MouseMove(100, 75));
		frame(app);
		shade.visible = false;
		check(!card.hovered, "a node under one that isn't visible isn't hovered");
		graphics.forget();
		frame(app);
		check(graphics.pixelAt(100, 75) == 0xff202020
			&& graphics.draws.length == 3, "a node that isn't visible is skipped with its subtree");
		shade.visible = true;

		// The GPU copies: at the first draw, replaced, recreated after a lost context, released.
		var copies = texturesOf(2, 2);
		loaded.visible = true;
		frame(app);
		check(texturesOf(2, 2) == copies + 1 && loaded.width == 2, "an image's copy is created at its first draw, the node at its size");
		files.files.set("a.png", Bytes.ofString("3x3"));
		app.assets.notifyChanged("a.png");
		for (_ in 0...3)
			frame(app);
		check(texturesOf(2, 2) == copies && texturesOf(3, 3) == 1, "a changed asset's copy is replaced");
		check(loaded.width == 2 && loaded.regionWidth == 3, "the node's size remains, and the default region is the new image's");
		var before = Lambda.count(graphics.textures);
		events.next.push(GraphicsRestored);
		frame(app);
		check(Lambda.count(graphics.textures) > before && texturesOf(3, 3) == 2, "every copy is created again after a lost context");

		// An image's region, its cells and its placeholder.
		var later:UiImage = null;
		scene.onUpdate = s -> {
			later = s.ui.add(new UiImage(app.resources.loadImageData("b.png")));
			s.onUpdate = null;
		};
		frame(app);
		check(later != null && later.width == 0 && !later.imageHandle.ready, "an image that isn't ready doesn't size its node yet");
		later.setCell(5, 1, 2);
		check(later.regionX == 0 && later.regionWidth == 1 && later.regionHeight == 2, "a cell's place waits for the image's width");
		for (_ in 0...3)
			frame(app);
		check(later.width == 4 && later.height == 4, "the node's size is the image's once it is ready");
		check(later.regionX == 1 && later.regionY == 2, "a cell counted along the rows");
		later.regionY = 0;
		check(later.regionX == 1 && later.regionY == 0 && later.regionWidth == 1, "a region's value set alone retains the others");
		later.setRegion(2, 2, 2, 2);
		later.dispose();
		graphics.forget();
		frame(app);
		var quads = instancesDrawn();
		var pending:UiImage = null, bare:UiImage = null;
		scene.onUpdate = s -> {
			pending = s.ui.add(new UiImage(app.resources.loadImageData("bad.png")));
			pending.setRectangle(0, 20, 10, 10);
			bare = s.ui.add(new UiImage(app.resources.loadImageData("bad.png")));
			bare.x = 60;
			s.onUpdate = null;
		};
		graphics.forget();
		frame(app);
		check(!pending.imageHandle.ready && !pending.imageHandle.failed, "the image still loads");
		check(instancesDrawn() == quads
			&& graphics.pixelAt(5, 45) == 0xff202020
			&& graphics.pixelAt(15, 55) == 0xff202020, "an image that loads isn't drawn");
		for (_ in 0...3)
			frame(app);
		check(pending.imageHandle.failed, "the image's load failed");
		check(graphics.pixelAt(5, 45) == 0xffff00ff && graphics.pixelAt(15, 55) == 0xffff00ff && graphics.pixelAt(21, 45) == 0xff202020,
			"an image whose load failed is drawn solid magenta over its rectangle");
		check(bare.width == 32 && bare.height == 32 && at(60, 0) == 0xffff00ff && at(91, 31) == 0xffff00ff && at(92, 16) == 0xff202020
			&& at(76, 32) == 0xff202020,
			'a node without a size whose image failed is a magenta square of 32 design pixels (${bare.width} by ${bare.height})');
		bare.imageHandle = green;
		frame(app);
		check(bare.width == green.resource.width && bare.height == green.resource.height, "an image ready later sets the node's size");
		bare.dispose();
		pending.imageHandle = green;
		frame(app);
		check(graphics.pixelAt(5, 45) == 0xff00ff00 && graphics.pixelAt(15, 55) == 0xff00ff00, "a ready image is drawn with its texels");
		pending.dispose();

		// The opacity and the tint multiplied.
		image.tint = 0xff808080;
		image.opacity = .5;
		graphics.forget();
		frame(app);
		check(near(graphics.pixelAt(180, 130), 0xff105010), "an image's tint and opacity multiply its texels");

		// Many quads: the records and the stream buffer grown, one run of the white texture.
		var many = scene.ui.add(new UiNode());
		many.stretch = Both;
		for (i in 0...300) {
			var dot = many.add(new UiPanel());
			dot.setRectangle(i % 100, Std.int(i / 100), 1, 1);
		}
		graphics.forget();
		frame(app);
		var last = graphics.draws[graphics.draws.length - 1];
		check(last.instanceCount >= 300 && last.instances.length >= 300 * 52, "300 quads are one draw, from a grown buffer");
		check(graphics.pixelAt(199, 5) == 0xffffffff, "the last of them drawn");
		many.dispose();

		// Released with the resource: the node disposed, and the scene's requests ended.
		var ready = texturesOf(3, 3);
		app.changeScene(new DrawnScene());
		for (_ in 0...3)
			frame(app);
		check(texturesOf(3, 3) == ready - 1, "a released image's copy is disposed");
		check(graphics.log.filter(l -> StringTools.startsWith(l, "dispose texture")).length > 0, "through the graphics");
		var refusedRead = try {
			green.ready;
			false;
		} catch (_:Dynamic)
			true;
		check(refusedRead, "the scene's created image is released with it");

		// The text and the overlays, after the checks above, as the controls install the UI's input for every application after them.
		labels();
		bakedFonts();
		skins();
		buttons();
		sliders();
		sticks();
		fades();
		failedLoads();
		cachedTextures();

		order();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
