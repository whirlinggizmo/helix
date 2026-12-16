import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.Camera2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Node2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;
import helix.gyre.renderer.Walk2d;
import helix.math.Matrix3;
import helix.math.Vector2;
import helix.platform.Blend;
import helix.services.images.ImageData;

/** A scene with one 2D layer, `world`, whose code is provided by the test: its preload, its enter, each fixed step and its update. */
class Scene2d extends Scene {
	/** Gets the scene's 2D layer, added as the scene is created. */
	public final world = new SceneLayer2d();

	/** Gets or sets the code called in preload, or null. */
	public var onPreload:Scene2d->Void = null;

	/** Gets or sets the code called in enter, or null. */
	public var onEnter:Scene2d->Void = null;

	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:Scene2d->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:Scene2d->Void = null;

	/** Creates the scene and adds its layer. */
	public function new() {
		super();
		background = 0xff202020;
		addSceneLayer(world);
	}

	override public function preload(resources:helix.gyre.Resources):Void
		if (onPreload != null)
			onPreload(this);

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);
}

/** Checks Gyre's 2D layer (SCENE2D.md step 2) over the renderer tests' fakes and their stand-in GPU that draws quads into pixels
	(`PixelGraphics`): a sprite placed where a `UiImage` at the same place is, in a design that fits the window and in a window without a
	design, its size read from its region, its anchor, its flips, its region and cell, its tint and the opacity multiplied down the tree,
	a turn and a scale through its parents; the tree's order, `sortChildrenByY` and `zIndex` across branches, each sort linked by its
	first set and a layer whose z indices are 0 left unsorted; a sprite outside the view not written; sprites of one image and blend one
	draw, and a draw for each blend; a node moved in fixed steps drawn between its last two steps, the world and drawn pair and
	`resetInterpolation`; the camera's zoom, follow and smoothing, dead zone, bounds, `fit` in a wide and a tall window, shake, `isInView`
	and the camera placed in a resized window until moved; `computeWorldPoint` and `computeWindowPoint` as inverses; a 2D layer drawn under
	a 3D layer after it and over one before it, without the depth, under the UI; the pause and the process modes; an image loading,
	failed, reloaded and after a lost context; `computeBounds`; the tree's members; and the nodes disposed with the scene. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayerTests)
class SceneLayer2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	// Whether two colors' channels are each within a step of rounding.
	static function nearColor(a:Int, b:Int):Bool
		return RendererTests.near(a, b);

	static var app:Application;

	// One frame of a number of seconds.
	static function frame(seconds = 1 / 60):Void {
		RendererTests.system.now += seconds;
		app.frame();
	}

	// An application over the renderer tests' fakes (a window 100 by 75 at a pixel ratio of 2), its scene entered and its steps reset:
	// at a design of 100 by 75 with steps of 0.1 s unless options are provided.
	static function start(scene:Scene, ?options:ApplicationOptions):Void {
		Application.createPlatform = RendererTests.fakes;
		app = new Application(options != null ? options : {
			title: "2D",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		RendererTests.app = app;
		app.start(scene);
		for (_ in 0...4)
			frame(.001);
		check(app.scene == scene, "the scene is entered");
		app.steps.reset();
	}

	// The fake window, to resize.
	static function window():FakeWindow
		return cast app.platform.window;

	// The frame's pixel at a design pixel's centre, at the pixel ratio of 2 and a visible area from 0, 0.
	static function at(x:Float, y:Float):Int
		return RendererTests.graphics.pixelAt(Std.int(x * 2 + 1), Std.int(y * 2 + 1));

	// An image filled with a color, created in code.
	static function filled(width:Int, height:Int, color:Int):ResourceHandle<ImageData>
		return app.resources.createImageData(ImageData.filled(width, height, color));

	// The quads drawn this frame, in order, each its floats (the corners in design pixels and the region) and its color, with its
	// draw's index.
	static function quads():Array<{floats:Array<Float>, color:Array<Int>, draw:Int}> {
		var graphics = RendererTests.graphics;
		var out = [];
		for (d in 0...graphics.draws.length)
			for (i in 0...graphics.draws[d].instanceCount) {
				var q = graphics.quadOf(d, i);
				out.push({floats: q.floats, color: q.color, draw: d});
			}
		return out;
	}

	// The quads drawn this frame of a sprite's texture.
	static function quadsOf(sprite:Sprite2d):Array<{floats:Array<Float>, color:Array<Int>, draw:Int}> {
		var graphics = RendererTests.graphics;
		return [
			for (q in quads())
				if (graphics.draws[q.draw].textures[0] == sprite.drawnTexture) q
		];
	}

	// The next frame drawn and recorded alone.
	static function drawn(seconds = 1 / 60):Void {
		RendererTests.graphics.forget();
		frame(seconds);
	}

	// Whether a quad's corners are the rectangle from left, top to right, bottom, in raylib's order.
	static function cornersAre(f:Array<Float>, left:Float, top:Float, right:Float, bottom:Float):Bool
		return near(f[0], left, 1e-4) && near(f[1], top, 1e-4) && near(f[2], left, 1e-4) && near(f[3], bottom, 1e-4) && near(f[4], right, 1e-4)
			&& near(f[5], bottom, 1e-4) && near(f[6], right, 1e-4) && near(f[7], top, 1e-4);

	static function linking():Void {
		check(Walk2d.sortDrawn == null && Walk2d.orderChildren == null, "the sorts aren't installed before the first zIndex or sortChildrenByY");
		check(Walk2d.followAfterSteps == null && Walk2d.shakeStep == null, "the follow and the shake aren't installed before their first call");
		var node = new Node2d();
		node.sortChildrenByY = false;
		check(Walk2d.orderChildren == null, "sortChildrenByY set false doesn't install the sort by y");
		node.sortChildrenByY = true;
		check(Walk2d.orderChildren != null && Walk2d.sortDrawn == null, "the first sortChildrenByY set true installs the sort by y alone");
		node.zIndex = 0;
		check(Walk2d.sortDrawn != null, "the first zIndex set installs the sort by z");
	}

	static function placement():Void {
		var scene = new Scene2d();
		var sprite:Sprite2d = null, image:UiImage = null;
		scene.onEnter = s -> {
			image = s.ui.add(new UiImage(filled(2, 2, 0xff00ff00)));
			image.setRectangle(20, 30, 8, 8);
			sprite = s.world.root.add(new Sprite2d(filled(2, 2, 0xffff0000)));
			sprite.anchorX = sprite.anchorY = 0;
			sprite.width = sprite.height = 8;
			sprite.transform.position.set(20, 30);
		};
		start(scene);
		var camera = scene.world.camera.transform.position;
		check(near(camera.x, 50) && near(camera.y, 37.5), 'a new layer\'s camera is at the middle of the view (${camera.x}, ${camera.y})');
		check(scene.world.camera.windowPlaced, "and is placed by the layer");
		drawn();
		var spriteQuad = quadsOf(sprite)[0].floats;
		check(cornersAre(spriteQuad, 20, 30, 28, 38), 'a sprite at 20, 30 is drawn from 20, 30 in design pixels (${spriteQuad})');
		var imageQuad = [for (q in quads()) if (q.draw != quadsOf(sprite)[0].draw) q][0].floats;
		check([for (k in 0...8) imageQuad[k]].join(",") == [for (k in 0...8) spriteQuad[k]].join(","),
			'and the UI image at 20, 30 is drawn at the same corners (${imageQuad})');
		check(at(21, 31) == 0xff00ff00 && at(27, 37) == 0xff00ff00 && at(19, 31) == 0xff202020 && at(28, 31) == 0xff202020,
			"the UI is drawn over the layer, over the sprite's pixels alone");
		image.visible = false;
		drawn();
		check(at(21, 31) == 0xffff0000 && at(27, 37) == 0xffff0000 && at(19, 31) == 0xff202020 && at(28, 31) == 0xff202020,
			"the sprite's pixels are where its quad is");
		image.visible = true;
		// The size read from the region, and the default anchor at the middle.
		sprite.imageHandle = filled(6, 4, 0xffff0000);
		sprite.width = sprite.height = 0;
		sprite.anchorX = sprite.anchorY = .5;
		sprite.transform.position.set(50, 40);
		image.visible = false;
		drawn();
		check(cornersAre(quadsOf(sprite)[0].floats, 47, 38, 53, 42), 'a sprite without a size is its region\'s size about its middle');
		// A sprite without an image is a white rectangle of its size, tinted.
		var plain = scene.world.root.add(new Sprite2d());
		plain.width = 4;
		plain.height = 2;
		plain.transform.position.set(10, 10);
		plain.tint = 0xff0000ff;
		drawn();
		check(at(10, 10) == 0xff0000ff && at(10, 11.5) == 0xff202020, "a sprite without an image is a tinted white rectangle of its size");
		plain.width = 0;
		drawn();
		check(at(10, 10) == 0xff202020, "and isn't drawn without a size");
		plain.width = -3;
		check(plain.width == 0, "a negative width is clamped to 0");

		// A design that fits a wider window: the visible area grows across, and the layer's origin remains the window's top left.
		var wide = window();
		wide.logicalWidth = 150;
		sprite.transform.position.set(0, 0);
		sprite.anchorX = sprite.anchorY = 0;
		sprite.width = sprite.height = 4;
		image.visible = true;
		image.setRectangle(10, 0, 4, 4);
		drawn();
		check(app.window.visibleX < 0, 'the visible area grows across (${app.window.visibleX})');
		check(at(1, 1) == 0xffff0000 && at(11, 1) == 0xff00ff00, "the sprite at 0, 0 and the image at 10, 0 are drawn from the window's left");
		check(near(scene.world.camera.transform.position.x, 75), "the camera untouched follows the window's size");
		var drawnAt = scene.world.computeWindowPoint(0, 0);
		check(near(drawnAt.x, app.window.visibleX) && near(drawnAt.y, app.window.visibleY),
			"the layer's origin is drawn at the visible area's top left in design pixels");
		check(near(image.laidLeft, app.window.visibleX + 10), "where the UI's image at 10 is laid at 10 from it");
		// Moved by the application, the camera stays where it is set.
		scene.world.camera.transform.position.x = 80;
		wide.logicalWidth = 100;
		drawn();
		check(!scene.world.camera.windowPlaced
			&& near(scene.world.camera.transform.position.x, 80), "a camera moved stays where it is set");
	}

	static function images():Void {
		var scene = new Scene2d();
		var sprite:Sprite2d = null;
		scene.onEnter = s -> {
			// Left half red, right half blue.
			var halves = filled(4, 2, 0xffff0000);
			var image = halves.resource;
			for (y in 0...2)
				for (x in 2...4)
					image.setPixel(x, y, 0xff0000ff);
			sprite = s.world.root.add(new Sprite2d(halves));
			sprite.width = 20;
			sprite.height = 10;
			sprite.transform.position.set(50, 40);
		};
		start(scene);
		drawn();
		check(at(45, 40) == 0xffff0000 && at(55, 40) == 0xff0000ff, "the image's left is drawn on the left");
		sprite.flipX = true;
		drawn();
		check(at(45, 40) == 0xff0000ff && at(55, 40) == 0xffff0000, "flipX mirrors it left to right");
		check(cornersAre(quadsOf(sprite)[0].floats, 40, 35, 60, 45), "about the sprite's middle, the quad unmoved");
		sprite.flipX = false;
		sprite.anchorX = 0;
		sprite.anchorY = 1;
		drawn();
		check(cornersAre(quadsOf(sprite)[0].floats, 50, 30, 70, 40), "an anchor of 0, 1 places the bottom left corner at the position");
		sprite.anchorX = 2;
		sprite.anchorY = -1;
		check(sprite.anchorX == 1 && sprite.anchorY == 0, "the anchor is clamped to 0 to 1");
		sprite.anchorX = sprite.anchorY = .5;
		// The region: the right half alone, then the left cell of 2 by 2.
		sprite.width = sprite.height = 0;
		sprite.setRegion(2, 0, 2, 2);
		drawn();
		var q = quadsOf(sprite)[0].floats;
		check(cornersAre(q, 49, 39, 51, 41) && near(q[8], .5) && near(q[10], 1), 'the region sets the size and the texture\'s part (${q})');
		check(at(50, 40) == 0xff0000ff, "the region's pixels are drawn");
		check(sprite.regionX == 2 && sprite.regionWidth == 2 && sprite.regionHeight == 2, "the region reads back");
		sprite.setCell(0, 2, 2);
		drawn();
		check(at(50, 40) == 0xffff0000 && sprite.regionX == 0, "the first cell is the left one");
		sprite.setCell(1, 2, 2);
		drawn();
		check(at(50, 40) == 0xff0000ff && sprite.regionX == 2 && sprite.regionY == 0, "the second cell is the right one");
		sprite.regionWidth = 4;
		check(sprite.regionWidth == 4 && sprite.cellIndex < 0, "a region's value set ends the cell");
		// flipY on an image of a red top and a blue bottom.
		var tall = filled(2, 4, 0xffff0000);
		for (y in 2...4)
			for (x in 0...2)
				tall.resource.setPixel(x, y, 0xff0000ff);
		sprite.imageHandle = tall;
		sprite.setRegion(0, 0, 2, 4);
		sprite.width = 10;
		sprite.height = 20;
		drawn();
		check(at(50, 35) == 0xffff0000 && at(50, 45) == 0xff0000ff, "the image's top is drawn at the top");
		sprite.flipY = true;
		drawn();
		check(at(50, 35) == 0xff0000ff && at(50, 45) == 0xffff0000, "flipY mirrors it top to bottom");
	}

	static function tintAndOpacity():Void {
		var scene = new Scene2d();
		var parent:Node2d = null, sprite:Sprite2d = null;
		scene.onEnter = s -> {
			parent = s.world.root.add(new Node2d());
			sprite = parent.add(new Sprite2d(filled(2, 2, 0xffffffff)));
			sprite.width = sprite.height = 10;
			sprite.transform.position.set(50, 40);
		};
		start(scene);
		sprite.tint = 0xff4080c0;
		drawn();
		check(at(50, 40) == 0xff4080c0, "the tint multiplies the image");
		parent.opacity = .5;
		sprite.opacity = .5;
		drawn();
		var color = quadsOf(sprite)[0].color;
		check(color.join(",") == "64,128,192,64", 'the opacity is multiplied down the tree: a quarter of the alpha (${color})');
		check(nearColor(at(50, 40), 0xff283848), 'the sprite is blended by it (${StringTools.hex(at(50, 40))})');
		parent.opacity = 2;
		check(parent.opacity == 1, "the opacity is clamped to 0 to 1");
		parent.opacity = 0;
		drawn();
		check(quadsOf(sprite).length == 0 && at(50, 40) == 0xff202020, "a parent at 0 doesn't draw its children");
		parent.opacity = 1;
		parent.visible = false;
		drawn();
		check(at(50, 40) == 0xff202020, "a node that isn't visible skips its children");
		parent.visible = true;
		drawn();
		check(quadsOf(sprite).length == 1, "shown again, they are drawn");
	}

	static function turns():Void {
		var scene = new Scene2d();
		var parent:Node2d = null, sprite:Sprite2d = null;
		scene.onEnter = s -> {
			parent = s.world.root.add(new Node2d());
			parent.transform.position.set(50, 30);
			parent.transform.rotation = Math.PI / 2;
			parent.transform.scale.set(2, 2);
			sprite = parent.add(new Sprite2d(filled(2, 2, 0xffff8000)));
			sprite.width = 4;
			sprite.height = 2;
			sprite.transform.position.set(5, 0);
		};
		start(scene);
		drawn();
		var world = sprite.computeWorldPosition();
		check(near(world.x, 50) && near(world.y, 40), 'a quarter turn clockwise and a scale of 2 place a child 5 along x 10 down (${world.x}, ${world.y})');
		check(at(50, 40) == 0xffff8000 && at(51, 40) == 0xffff8000 && at(50, 43) == 0xffff8000, "the quad is turned: 4 across, 8 down");
		check(at(52.5, 40) == 0xff202020 && at(50, 44.5) == 0xff202020, "and isn't larger");
		var f = quadsOf(sprite)[0].floats;
		check(near(f[0], 52, 1e-4) && near(f[1], 36, 1e-4), 'its top left corner is turned to the top right (${f})');
		var m = sprite.computeWorld(new Matrix3());
		check(near(m.tx, 50) && near(m.ty, 40) && near(m.b, 2) && near(m.c, -2), "computeWorld composes the parent's turn and scale");
		var box = sprite.computeBounds(new Aabb2d());
		check(near(box.minX, 48) && near(box.maxX, 52) && near(box.minY, 36) && near(box.maxY, 44), 'computeBounds contains the turned quad');
		var whole = parent.computeBounds();
		check(near(whole.minX, 48) && near(whole.maxY, 44), "a parent's bounds contain its children's");
		var out = new Aabb2d();
		out.set(1, 2, 3, 4);
		check(new Node2d().computeBounds(out) == null && out.minX == 1, "a node that doesn't draw doesn't have bounds, the out unchanged");
	}

	static function order():Void {
		var scene = new Scene2d();
		var a:Sprite2d = null,
			b:Sprite2d = null,
			child:Sprite2d = null,
			image:ResourceHandle<ImageData> = ResourceHandle.none;
		scene.onEnter = s -> {
			image = filled(2, 2, 0xffffffff);
			a = s.world.root.add(new Sprite2d(image));
			a.tint = 0xffff0000;
			child = a.add(new Sprite2d(image));
			child.tint = 0xff00ff00;
			child.transform.position.set(4, 0);
			b = s.world.root.add(new Sprite2d(image));
			b.tint = 0xff0000ff;
			for (sprite in [a, child, b]) {
				sprite.width = 10;
				sprite.height = 10;
			}
			a.transform.position.set(40, 40);
			b.transform.position.set(48, 40);
		};
		start(scene);
		drawn();
		check(at(42, 40) == 0xff00ff00, "a child is drawn over its parent");
		check(at(46, 40) == 0xff0000ff, "a later sibling is drawn over an earlier one and its children");
		check(RendererTests.graphics.draws.length == 1 && RendererTests.graphics.draws[0].instanceCount == 3,
			"sprites of one image and one blend are one draw");

		// By y: the children of a node drawn from the smallest y to the largest, equal ones in their order.
		var rows = scene.world.root.add(new Node2d());
		var ys = [30., 10, 20, 10];
		var sorted = [for (i in 0...4) rows.add(new Sprite2d(image))];
		for (i in 0...4) {
			sorted[i].width = sorted[i].height = 2;
			sorted[i].tint = 0xff000000 + i + 1;
			sorted[i].transform.position.set(10 + i * 4, ys[i]);
		}
		rows.sortChildrenByY = true;
		drawn();
		var blues = [
			for (q in quads())
				if (q.color[0] == 0 && q.color[1] == 0 && q.color[2] > 0 && q.color[2] < 5) q.color[2]
		];
		check(blues.join(",") == "2,4,3,1", 'sortChildrenByY draws the children by y, equal ones in their order (${blues})');
		rows.sortChildrenByY = false;
		drawn();
		blues = [
			for (q in quads())
				if (q.color[0] == 0 && q.color[1] == 0 && q.color[2] > 0 && q.color[2] < 5) q.color[2]
		];
		check(blues.join(",") == "1,2,3,4", "without it, in their order");
		rows.visible = false;

		// The z index: a branch's child over a later branch, the sums added down the tree, equal sums in the tree's order.
		child.zIndex = 1;
		drawn();
		check(at(46, 40) == 0xff00ff00 && Walk2d.sorted, "a child with a z index of 1 is drawn over a later sibling of its parent");
		a.zIndex = 2;
		child.zIndex = -1;
		b.zIndex = 1;
		drawn();
		check(at(46, 40) == 0xff0000ff, "a parent's 2 and a child's -1 sum to 1, equal to the later 1: the tree's order");
		check(at(42, 40) == 0xffff0000, "the parent of sum 2 is drawn last, over its child");
		var reds = [
			for (q in quads())
				q.color[0] == 255 ? "a" : q.color[1] == 255 ? "c" : q.color[2] == 255 ? "b" : "?"
		].join("");
		check(reds == "cba", 'the draws by their sums: the child and b at 1 in the tree\'s order, then a at 2 (${reds})');
		a.zIndex = child.zIndex = b.zIndex = 0;
		drawn();
		check(!Walk2d.sorted && at(46, 40) == 0xff0000ff, "a layer whose z indices are all 0 isn't sorted");
	}

	static function culling():Void {
		var scene = new Scene2d();
		var inside:Sprite2d = null, outside:Sprite2d = null;
		scene.onEnter = s -> {
			var image = filled(2, 2, 0xffffffff);
			inside = s.world.root.add(new Sprite2d(image));
			outside = s.world.root.add(new Sprite2d(image));
			inside.width = inside.height = outside.width = outside.height = 10;
			inside.transform.position.set(50, 40);
			outside.transform.position.set(250, 40);
		};
		start(scene);
		drawn();
		check(quads().length == 1, "a sprite outside the view isn't written");
		outside.transform.position.x = 104;
		drawn();
		check(quads().length == 2, "one reaching into the view is");
		scene.world.camera.transform.position.x = 250;
		outside.transform.position.x = 250;
		drawn();
		check(quads().length == 1 && at(50, 40) == 0xffffffff, "the view moved: the other one is written alone, at the view's middle");
	}

	static function blends():Void {
		var scene = new Scene2d();
		var sprites:Array<Sprite2d> = [];
		var red:ResourceHandle<ImageData> = ResourceHandle.none,
			blue:ResourceHandle<ImageData> = ResourceHandle.none;
		scene.onEnter = s -> {
			red = filled(2, 2, 0xffff0000);
			blue = filled(2, 2, 0xff0000ff);
			for (i in 0...10) {
				var sprite = s.world.root.add(new Sprite2d(red));
				sprite.transform.position.set(5 + i * 9, 20);
				sprites.push(sprite);
			}
		};
		start(scene);
		drawn();
		var graphics = RendererTests.graphics;
		check(graphics.draws.length == 1 && graphics.draws[0].instanceCount == 10, "ten sprites of one image are one draw");
		sprites[5].imageHandle = blue;
		drawn();
		check(graphics.draws.length == 3, "another image between them splits the run: three draws");
		sprites[5].imageHandle = red;
		sprites[3].blend = Add;
		sprites[7].blend = Opaque;
		drawn();
		check(graphics.draws.length == 5, 'each blend is a run of its own: five draws (${graphics.draws.length})');
		check(graphics.draws[1].pipeline.blend == Blend.ADDITIVE
			&& graphics.draws[3].pipeline.blend == Blend.OPAQUE
			&& graphics.draws[0].pipeline.blend == Blend.ALPHA,
			"an added sprite is drawn added, an opaque one opaque, the others by alpha");
		check(graphics.draws[0].pipeline.depthTest == helix.platform.DepthTest.Off
			&& !graphics.draws[0].pipeline.depthWrite, "without the depth");
	}

	static function interpolation():Void {
		var scene = new Scene2d();
		var moved:Sprite2d = null, child:Node2d = null, added:Sprite2d = null;
		var teleport = false,
			adding = false,
			stepWorld = Math.NaN,
			updateWorld = Math.NaN,
			updateDrawn = Math.NaN;
		scene.onEnter = s -> {
			moved = s.world.root.add(new Sprite2d(filled(2, 2, 0xffffffff)));
			moved.width = moved.height = 2;
			moved.transform.position.set(10, 20);
			child = moved.add(new Node2d());
			child.transform.position.set(0, 5);
		};
		scene.onStep = s -> {
			moved.transform.position.x += 10;
			moved.transform.rotation += .2;
			stepWorld = moved.computeWorldPosition().x;
			if (teleport) {
				moved.transform.position.x = 80;
				moved.resetInterpolation();
				teleport = false;
			}
			if (adding) {
				added = s.world.root.add(new Sprite2d(filled(2, 2, 0xffffffff)));
				added.transform.position.set(70, 60);
				adding = false;
			}
		};
		scene.onUpdate = s -> {
			updateWorld = moved.computeWorldPosition().x;
			updateDrawn = moved.computeDrawnPosition().x;
		};
		start(scene);
		drawn(.25);
		check(near(stepWorld, 30) && near(updateWorld, 30), "the world position is the same in fixedUpdate and update");
		check(near(updateDrawn, 25), 'the drawn position is halfway between the last two steps ($updateDrawn)');
		var q = quadsOf(moved)[0].floats;
		var middleX = (q[0] + q[4]) / 2;
		check(near(middleX, 25, 1e-4), 'the sprite is drawn there ($middleX)');
		var w = Walk2d.drawnWorld(moved, app.interpolation, new Matrix3());
		check(near(Math.atan2(w.b, w.a), .3, 1e-6), "a turn is drawn halfway too");
		var c = child.computeDrawnPosition();
		check(near(c.x, 25 - 5 * Math.sin(.3), 1e-6)
			&& !near(c.x, child.computeWorldPosition().x, 1e-3), "a child is drawn with its parent");
		teleport = true;
		drawn(.1);
		check(near(moved.computeDrawnPosition().x, 80), "a node reset in a step is drawn at its new place at once");
		adding = true;
		drawn(.1);
		check(added != null
			&& near(added.computeDrawnPosition().x, 70)
			&& quadsOf(added).length == 1, "a node added in a step is drawn at its place at once");
		moved.transform.position.x = 5;
		moved.resetInterpolation();
		check(near(moved.computeDrawnPosition().x, 5), "resetInterpolation in update places it at once");
		var loose = new Node2d();
		loose.transform.position.set(4, 5);
		check(near(loose.computeDrawnPosition().x, 4), "a node outside a layer is drawn at its world position");
	}

	static function cameras():Void {
		var scene = new Scene2d();
		var target:Sprite2d = null;
		scene.onEnter = s -> {
			target = s.world.root.add(new Sprite2d(filled(2, 2, 0xffffffff)));
			target.width = target.height = 4;
			target.transform.position.set(200, 100);
		};
		start(scene);
		var camera = scene.world.camera;
		// The zoom: a sprite at the view's middle drawn twice as large.
		camera.transform.position.set(200, 100);
		camera.zoom = 2;
		drawn();
		check(cornersAre(quadsOf(target)[0].floats, 46, 33.5, 54, 41.5), 'at a zoom of 2 a sprite of 4 is drawn 8 across (${quadsOf(target)[0].floats})');
		camera.zoom = 0;
		check(camera.zoom == .01, "the zoom is clamped to 0.01 to 100");
		camera.zoom = 1;
		// The follow, at once, then smoothed.
		camera.followSmoothing = 0;
		camera.follow(target, 10, -5);
		check(camera.target == target && near(camera.followOffset.x, 10) && near(camera.followOffset.y, -5), "follow sets the target and the offset");
		frame();
		check(near(camera.transform.position.x, 210)
			&& near(camera.transform.position.y, 95), "the camera follows at once without smoothing");
		camera.followSmoothing = .15;
		target.transform.position.x = 220;
		frame();
		var k = 1 - Math.exp(-3 * (1 / 60) / .15);
		check(near(camera.transform.position.x, 210 + 20 * k, 1e-6), 'a smoothed follow covers part of the gap a frame (${camera.transform.position.x})');
		camera.followSmoothing = -1;
		check(camera.followSmoothing == 0, "a negative smoothing is clamped to 0");
		// The dead zone, from a follow placed at once again.
		camera.follow(null, 0, 0);
		camera.follow(target, 0, 0);
		camera.setDeadZone(20, 10);
		frame();
		check(near(camera.transform.position.x, 220), "the camera is placed on its target");
		target.transform.position.x = 228;
		frame();
		check(near(camera.transform.position.x, 220), "the camera stays while its target is within the dead zone");
		target.transform.position.x = 235;
		frame();
		check(near(camera.transform.position.x, 225), "and places the target at the zone's edge once it leaves");
		camera.setDeadZone(0, 0);
		// The bounds.
		camera.setBounds(0, 0, 300, 150);
		target.transform.position.set(10, 10);
		frame();
		check(near(camera.transform.position.x, 50) && near(camera.transform.position.y, 37.5), "the view stays inside the bounds");
		target.transform.position.set(400, 400);
		frame();
		check(near(camera.transform.position.x, 250) && near(camera.transform.position.y, 112.5), "at each edge");
		camera.follow(null, 0, 0);
		camera.transform.position.set(0, 0);
		var origin = scene.world.computeWindowPoint(0, 0);
		check(near(origin.x, 0) && near(origin.y, 0), "a camera the application places is confined to them as drawn");
		camera.setBounds(0, 0, 60, 40);
		origin = scene.world.computeWindowPoint(30, 20);
		check(near(origin.x, 50) && near(origin.y, 37.5), "bounds smaller than the view are centred in it");
		camera.clearBounds();
		origin = scene.world.computeWindowPoint(0, 0);
		check(near(origin.x, 50) && near(origin.y, 37.5), "clearBounds frees the view");
		// isInView.
		camera.transform.position.set(50, 37.5);
		check(camera.isInView(50, 40) && !camera.isInView(150, 40) && camera.isInView(150, 40, 60), "isInView, with a margin");
		camera.zoom = 2;
		check(!camera.isInView(90, 40) && camera.isInView(70, 40), "at a zoom of 2 the view is half as wide");
		camera.zoom = 1;
		// The conversions, inverses under a zoom and a turn.
		camera.zoom = 2.5;
		camera.transform.rotation = .3;
		camera.transform.position.set(10, 20);
		var windowPoint = scene.world.computeWindowPoint(17, -4);
		var back = scene.world.computeWorldPoint(windowPoint.x, windowPoint.y, new Vector2());
		check(near(back.x, 17, 1e-9) && near(back.y, -4, 1e-9), 'computeWorldPoint undoes computeWindowPoint (${back.x}, ${back.y})');
		var middle = scene.world.computeWindowPoint(10, 20);
		check(near(middle.x, 50) && near(middle.y, 37.5), "the camera's position is drawn at the view's middle");
		var right = scene.world.computeWindowPoint(10 + Math.cos(.3), 20 + Math.sin(.3));
		check(near(right.x, 52.5) && near(right.y, 37.5), "a step along the camera's turned x is drawn to the right, by the zoom");
		camera.transform.rotation = 0;
		camera.zoom = 1;
	}

	static function fitting():Void {
		var scene = new Scene2d();
		start(scene, {
			title: "Fit",
			designWidth: 100,
			designHeight: 100,
			fixedStep: .1
		});
		var camera = scene.world.camera, w = window(), visible = app.window;
		w.logicalWidth = 200;
		w.logicalHeight = 100;
		frame();
		check(near(visible.visibleWidth, 200) && near(camera.transform.position.x, 100) && near(camera.transform.position.y, 50),
			"a design of 100 by 100 grows to the wide window's 200 by 100, the camera at its middle");
		camera.fit(0, 0, 100, 50);
		var topLeft = scene.world.computeWindowPoint(0, 0),
			bottomRight = scene.world.computeWindowPoint(100, 50);
		check(camera.zoom == 2
			&& near(topLeft.x, visible.visibleX)
			&& near(topLeft.y, visible.visibleY)
			&& near(bottomRight.x, visible.visibleX + 200)
			&& near(bottomRight.y, visible.visibleY + 100),
			"a box of the window's shape fills a wide window");
		w.logicalWidth = 100;
		w.logicalHeight = 200;
		frame();
		camera.fit(0, 0, 100, 50);
		topLeft = scene.world.computeWindowPoint(0, 0);
		bottomRight = scene.world.computeWindowPoint(100, 50);
		check(camera.zoom == 1
			&& near(topLeft.x, visible.visibleX)
			&& near(bottomRight.x, visible.visibleX + 100)
			&& near(topLeft.y - visible.visibleY, 75)
			&& near(bottomRight.y - visible.visibleY, 125),
			'in a tall window the box is whole in the middle, the window\'s height displaying more (${topLeft.y}, ${bottomRight.y})');
		camera.fit(-20, 10, 40, 40);
		check(camera.zoom == 2.5
			&& near(camera.transform.position.x, 0)
			&& near(camera.transform.position.y, 30), "fit sets the position and the zoom");
		check(!camera.windowPlaced, "a fitted camera isn't placed by the window again");
	}

	static function shaking():Void {
		var scene = new Scene2d();
		var other = new SceneLayer2d();
		scene.onEnter = s -> s.addSceneLayer(other);
		start(scene);
		var camera = scene.world.camera;
		check(camera.shakeX == 0, "a camera doesn't shake before shake");
		camera.shake(.5);
		other.camera.shake(.5);
		camera.shake(.8);
		check(camera.shakeAmount == 1, "a shake adds to one in progress, up to 1");
		other.camera.shake(.5);
		frame();
		check(camera.shakeX != 0 && Math.abs(camera.shakeX) <= 16 && Math.abs(camera.shakeY) <= 16, 'the view is moved up to 16 pixels (${camera.shakeX})');
		check(camera.shakeX == other.camera.shakeX
			&& camera.shakeY == other.camera.shakeY, "two cameras shaken alike move alike: the moves are seeded");
		var middle = scene.world.computeWindowPoint(50, 37.5);
		check(near(middle.x, 50 + camera.shakeX) && near(camera.transform.position.x, 50), "the move is drawn, the position unchanged");
		scene.paused = true;
		var x = camera.shakeX, left = camera.shakeAmount;
		frame();
		check(camera.shakeX == x && camera.shakeAmount == left, "a paused scene's camera retains its shake");
		scene.paused = false;
		for (_ in 0...70)
			frame();
		check(camera.shakeAmount == 0 && camera.shakeX == 0 && camera.shakeY == 0, "the shake fades by itself in a second");
	}

	static function pausing():Void {
		var scene = new Scene2d();
		var target:Node2d = null;
		scene.onEnter = s -> target = s.world.root.add(new Node2d());
		start(scene);
		var camera = scene.world.camera;
		camera.follow(target, 0, 0);
		frame();
		target.transform.position.x = 100;
		scene.paused = true;
		frame();
		check(near(camera.transform.position.x, 0), "a smoothed follow stays while the scene is paused");
		scene.world.processMode = Always;
		check(camera.effectiveProcessMode() == Always && target.effectiveProcessMode() == Always, "a layer's mode is its nodes'");
		frame();
		check(camera.transform.position.x > 0, "a layer running Always follows while paused");
		scene.world.processMode = Inherit;
		var before = camera.transform.position.x;
		camera.processMode = Always;
		frame();
		check(camera.transform.position.x > before, "and so does a camera running Always");
		camera.processMode = Pausable;
		before = camera.transform.position.x;
		frame();
		check(camera.transform.position.x == before, "a Pausable camera stays");
		check(scene.world.root.effectiveProcessMode() == Pausable, "a layer's root at Inherit runs as Pausable");
		scene.paused = false;
	}

	static function loads():Void {
		var sprite:Sprite2d = null,
			failed:Sprite2d = null,
			loading:Sprite2d = null;
		var scene = new Scene2d();
		scene.onPreload = s -> app.resources.loadImageData("late.png");
		scene.onEnter = s -> {
			sprite = s.world.root.add(new Sprite2d(app.resources.loadImageData("late.png")));
			sprite.width = sprite.height = 10;
			sprite.transform.position.set(20, 20);
			failed = s.world.root.add(new Sprite2d(app.resources.loadImageData("bad.png")));
			failed.transform.position.set(70, 40);
		};
		start(scene);
		for (_ in 0...4)
			frame();
		drawn();
		check(at(20, 20) == 0xff0000ff, "a sprite draws its loaded image");
		check(at(70, 40) == 0xffff00ff && at(55, 40) == 0xffff00ff && at(53, 40) == 0xff202020 && at(85, 40) == 0xffff00ff && at(87, 40) == 0xff202020,
			"a failed image draws a magenta square of 32 units");
		var box = failed.computeBounds();
		check(near(box.width, 32), "its bounds are 32 units wide");
		RendererTests.decoder.hold = true;
		loading = scene.world.root.add(new Sprite2d(app.resources.loadImageData("b.png")));
		loading.transform.position.set(50, 60);
		drawn();
		check(at(50, 60) == 0xff202020 && loading.computeBounds() == null, "a sprite whose image loads doesn't draw anything");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(loading.regionWidth == 4, "once loaded, it reads the image's size");
		// A changed asset: the sprite draws the new copy.
		var first = sprite.drawnTexture;
		RendererTests.files.files.set("late.png", Bytes.ofString("4x2 ff00ff00"));
		app.assets.notifyChanged("late.png");
		for (_ in 0...3)
			frame();
		check(sprite.drawnTexture != first && at(20, 20) == 0xff00ff00, "after a hot reload the sprite draws the new image's copy");
		// A lost context: the sprite draws the texture created again.
		var before = sprite.drawnTexture;
		RendererTests.events.next.push(GraphicsRestored);
		frame();
		check(sprite.drawnTexture != before && at(20, 20) == 0xff00ff00, "after a lost context the sprite draws its image's new copy");
		// The sprite's use of its image, ended when it is disposed.
		var entry = helix.gyre.ResourceTable.entryOf(sprite.imageHandle.toInt());
		var uses = entry.uses;
		sprite.dispose();
		check(entry.uses == uses - 1 && sprite.disposed, "a disposed sprite ends its image's use");
	}

	static function tree():Void {
		var top = new Node2d(),
			a = top.add(new Node2d()),
			b = a.add(new Node2d()),
			c = top.add(new Node2d());
		a.name = "a";
		b.name = "x";
		c.name = "x";
		check(top.findChild("x") == c, "findChild searches the children before their children");
		check(top.findChildren("x").length == 2 && top.findChildren("none").length == 0, "findChildren at any depth");
		var out = [top];
		check(top.findChildren("a", out) == out && out.length == 1 && out[0] == a, "into an out, emptied first");
		c.add(a);
		check(a.parent == c && top.children.length == 1, "a node added elsewhere leaves its parent");
		var raised = false;
		try
			b.add(top)
		catch (_:Dynamic)
			raised = true;
		check(raised, "a node can't be added under itself");
		c.remove(a);
		check(a.parent == null && c.children.length == 0, "remove");
		a.dispose();
		a.add(new Node2d());
		check(a.children.length == 0 && a.disposed, "a disposed node refuses add");
	}

	static function disposal():Void {
		var scene = new Scene2d();
		var sprite:Sprite2d = null;
		scene.onEnter = s -> sprite = s.world.root.add(new Sprite2d());
		start(scene);
		app.changeScene(new Scene());
		for (_ in 0...4)
			frame();
		check(scene.world.root.disposed && scene.world.camera.disposed && sprite.disposed, "a scene's 2D layers' nodes are disposed with it");
	}

	// The draws of a frame over a 2D layer and 3D layers, as letters: M a model's, C the depth's clear, S a quad (a sprite or the UI).
	static function letters():String {
		var graphics = SceneLayerTests.graphics;
		var out = "";
		for (d in graphics.draws)
			if (!d.pipeline.depthOnly)
				out += SceneLayerTests.isClear(d) ? "C" : SceneLayerTests.isModel(d) ? "M" : d.pipeline.depthTest == helix.platform.DepthTest.Off ? "S" : "?";
		return out;
	}

	static function withLayers3d():Void {
		var scene = SceneLayerTests.started();
		var back = scene.addSceneLayer(new SceneLayer2d());
		var middle = SceneLayerTests.layer(scene);
		var front = scene.addSceneLayer(new SceneLayer2d());
		SceneLayerTests.box(middle, 0, 0, -5);
		var image = SceneLayerTests.app.resources.createImageData(ImageData.filled(2, 2, 0xffffffff));
		for (layer in [back, front])
			layer.root.add(new Sprite2d(image)).transform.position.set(50, 40);
		scene.ui.add(new UiPanel()).setRectangle(0, 0, 10, 10);
		SceneLayerTests.drawn();
		check(letters() == "SCMSS", 'the back 2D layer, the depth cleared and the 3D layer, the front 2D layer, then the UI (${letters()})');
		scene.removeSceneLayer(back);
		SceneLayerTests.drawn();
		check(letters() == "MSS", 'a 2D layer after the 3D layer is drawn over it without a clear (${letters()})');
		scene.removeSceneLayer(front);
		scene.addSceneLayer(back);
		scene.addSceneLayer(SceneLayerTests.layer(scene));
		SceneLayerTests.drawn();
		check(letters() == "MSCS", 'a 3D layer after a 2D layer clears the depth as after any layer (${letters()})');
	}

	static function main():Void {
		linking();
		placement();
		images();
		tintAndOpacity();
		turns();
		order();
		culling();
		blends();
		interpolation();
		cameras();
		fitting();
		shaking();
		pausing();
		loads();
		tree();
		disposal();
		withLayers3d();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
