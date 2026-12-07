import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.UiBar;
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
}

/** Checks Gyre's renderer over the platform's fakes and a stand-in GPU that draws the quads into pixels (`PixelGraphics`): the frame
	cleared to the scene's background and the UI drawn over the screen's viewport; a panel, an image and a bar placed by their anchors,
	their stretch and the design size's fit, and drawn in tree order as runs of one texture, an opacity multiplied down its subtree, a
	node that isn't visible skipped, and 300 quads one draw from a grown buffer; `computeRectangle`; `hovered` from the mouse and a finger, a hidden parent's child not hovered;
	an image's size set once it is ready, an image left undrawn while it loads and drawn magenta after its load failed, its region and cells; the GPU copy of an image created at
	its first draw, replaced when its asset changes, created again after a lost context and released with its resource; a panel's skin
	refused until the nine slices are built; and an application without UI kinds drawing only its background. */
@:access(helix.gyre)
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

	static function fakes():ApplicationPlatform {
		system = new FakeSystem();
		events = new FakeEvents();
		graphics = new PixelGraphics();
		files = new FakeFileSystem();
		var window = new FakeWindow();
		// The design size's window, natively requested at that size, at a pixel ratio of 2.
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		window.ratio = 2;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		for (path => text in ["a.png" => "2x2", "b.png" => "4x4", "bad.png" => "junk"])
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
			imageDecoder: new FakeImageDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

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
		var pending:UiImage = null;
		scene.onUpdate = s -> {
			pending = s.ui.add(new UiImage(app.resources.loadImageData("bad.png")));
			pending.setRectangle(0, 20, 10, 10);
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
		pending.imageHandle = green;
		frame(app);
		check(graphics.pixelAt(5, 45) == 0xff00ff00 && graphics.pixelAt(15, 55) == 0xff00ff00, "a ready image is drawn with its texels");
		pending.dispose();

		// The opacity and the color multiplied.
		image.color = 0xff808080;
		image.opacity = .5;
		graphics.forget();
		frame(app);
		check(near(graphics.pixelAt(180, 130), 0xff105010), "an image's color and opacity multiply its texels");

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

		// A panel's skin waits for the nine slices.
		var refused = try {
			panel.skin = {
				imageHandle: helix.gyre.ResourceHandle.none,
				left: 4,
				top: 4,
				right: 4,
				bottom: 4
			};
			false;
		} catch (_:Dynamic)
			true;
		check(refused && panel.skin == null, "a panel's skin is refused until the nine slices are built");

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

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
