import haxe.ds.ObjectMap;
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Circle2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Line2d;
import helix.gyre.Node2d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.Text2d;
import helix.math.Vector2;
import helix.services.images.ImageData;
import SceneLayer2dTests.Scene2d;

/** Checks `SceneLayer2d.pick` and `Node2d.pickable` (SCENE2D.md step 6) over the renderer tests' fakes and their stand-in GPU that draws
	quads into pixels (`PixelGraphics`): each kind hit where it is drawn (a sprite's quad at its anchor, flipped, of a region, of a
	loading, failed and transparent image; an animated sprite's trimmed frame; a sprite batch's quads, turned, mirrored and scaled; a
	rectangle and a circle filled and outlined, an ellipse; a line's segments, joints and closing segment; a concave polygon filled and
	outlined in both orders; a text's box, its font loading and failed), under turned and scaled parents; the tree's order,
	`sortChildrenByY` and `zIndex`; `pickable` false on a node and on a parent, a hidden node, an opacity of 0; the camera moved, zoomed,
	turned, following and shaking; a place outside the window's visible area; a layer outside a scene or hidden; `SceneLayer2d.pick` in `enter`, in
	a fixed step and in `update` between fixed steps; and picking at every pixel of a frame of overlapping kinds under a turned, zoomed
	camera returning the node whose color is drawn there. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
@:access(AnimatedSprite2dTests)
class Pick2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// The background the scenes are cleared to.
	static inline final BACKGROUND = 0xff202020;

	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	static function frame(seconds = 1 / 60):Void
		SceneLayer2dTests.frame(seconds);

	// The scene started with the nodes its enter adds.
	static function started(build:Scene2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onEnter = build;
		SceneLayer2dTests.start(scene);
		return scene;
	}

	// An image filled with a color, created in code.
	static function filled(width:Int, height:Int, color:Int):ResourceHandle<ImageData>
		return SceneLayer2dTests.filled(width, height, color);

	static function points(values:Array<Float>):Array<Vector2>
		return [for (i in 0...values.length >> 1) new Vector2(values[i * 2], values[i * 2 + 1])];

	// A node's name, or null, for a message.
	static function nameOf(node:Node2d):String
		return node == null ? "null" : node.name;

	static function sprites():Void {
		var parent:Node2d = null, sprite:Sprite2d = null;
		var scene = started(s -> {
			parent = s.world.root.add(new Node2d());
			sprite = parent.add(new Sprite2d());
			sprite.width = 20;
			sprite.height = 10;
			sprite.transform.position.set(50, 40);
		});
		var world = scene.world;
		drawn();
		check(world.pick(50, 40) == sprite && world.pick(40.1, 35.1) == sprite && world.pick(59.9, 44.9) == sprite,
			"a sprite is hit within its quad, about its anchor");
		check(world.pick(39.9, 40) == null
			&& world.pick(60.1, 40) == null
			&& world.pick(50, 34.9) == null
			&& world.pick(50, 45.1) == null,
			"and not outside it");
		check(world.pick(40, 35) == sprite && world.pick(60, 40) == null && world.pick(50, 45) == null,
			"its left and top edges are within it, and its right and bottom edges outside, as a UI node's");
		sprite.anchorX = sprite.anchorY = 0;
		check(world.pick(50.1, 40.1) == sprite && world.pick(69.9, 49.9) == sprite && world.pick(49.9, 41) == null,
			"anchored at its top left, it is hit from its position");
		sprite.anchorX = sprite.anchorY = .5;
		sprite.flipX = sprite.flipY = true;
		check(world.pick(41, 36) == sprite && world.pick(59, 44) == sprite && world.pick(61, 40) == null, "flipped, its quad is the same");
		sprite.flipX = sprite.flipY = false;
		// Scaled by 2 across, then turned a quarter clockwise: 40 units down, from 20 to 60, and 10 across, from 45 to 55.
		parent.transform.position.set(50, 40);
		parent.transform.rotation = Math.PI / 2;
		parent.transform.scale.set(2, 1);
		sprite.transform.position.set(0, 0);
		drawn();
		check(SceneLayer2dTests.at(50, 21) == 0xffffffff
			&& SceneLayer2dTests.at(58, 40) == BACKGROUND, "a turned, scaled parent draws the sprite turned");
		check(world.pick(50, 21) == sprite && world.pick(54, 59) == sprite && world.pick(46, 40) == sprite, "and the sprite is hit within its quad as drawn");
		check(world.pick(58, 40) == null && world.pick(42, 40) == null && world.pick(50, 19) == null && world.pick(50, 61) == null,
			"and not within its unturned quad");
		parent.transform.rotation = 0;
		parent.transform.scale.set(1, 1);
		parent.transform.position.set(0, 0);
		sprite.transform.position.set(50, 40);
		// An image's region, its whole image by default, and a size of the sprite's own.
		var imaged = world.root.add(new Sprite2d(filled(8, 4, 0xff00ff00)));
		imaged.transform.position.set(20, 20);
		check(world.pick(23.9, 21.9) == imaged && world.pick(24.1, 20) == null && world.pick(20, 22.1) == null,
			"a sprite of an image is hit within the image's size in pixels");
		imaged.setRegion(0, 0, 2, 3);
		check(world.pick(20.9, 21.4) == imaged && world.pick(21.1, 20) == null, "of a region, within the region's size");
		imaged.setCell(1, 2, 2);
		check(world.pick(20.9, 20.9) == imaged && world.pick(20, 21.1) == null, "of a cell, within the cell's size");
		imaged.width = 30;
		check(world.pick(34.9, 20) == imaged && world.pick(35.1, 20) == null, "and within its own width");
		imaged.width = 0;
		var clear = world.root.add(new Sprite2d(filled(4, 4, 0x00000000)));
		clear.transform.position.set(80, 60);
		drawn();
		check(SceneLayer2dTests.at(80, 60) == BACKGROUND && world.pick(80, 60) == clear,
			"a transparent pixel of a sprite is hit: the image's pixels aren't read");
		var imageless = world.root.add(new Sprite2d());
		imageless.transform.position.set(10, 60);
		check(world.pick(10, 60) == null, "a sprite without an image or a size isn't drawn or hit");
		// An image that fails, and one that loads.
		var failed = world.root.add(new Sprite2d(SceneLayer2dTests.app.resources.loadImageData("bad.png")));
		failed.transform.position.set(30, 50);
		for (_ in 0...3)
			frame();
		check(failed.imageHandle.failed && world.pick(45.9, 50) == failed && world.pick(46.1, 50) == null,
			"a sprite whose image failed is hit within its magenta square of 32 units");
		RendererTests.decoder.hold = true;
		var loading = world.root.add(new Sprite2d(SceneLayer2dTests.app.resources.loadImageData("b.png")));
		loading.transform.position.set(90, 10);
		loading.width = loading.height = 6;
		drawn();
		check(!loading.imageHandle.ready && world.pick(90, 10) == null, "a sprite whose image loads isn't drawn or hit, whatever its size");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(world.pick(90, 10) == loading, "and is hit once its image is ready");
		world.root.remove(loading);
		check(world.pick(90, 10) == null, "a node removed from the tree isn't hit");
	}

	static function animatedSprites():Void {
		var scene = new Scene2d();
		AnimatedSprite2dTests.start(scene);
		var app = SceneLayer2dTests.app;
		var handle = app.resources.loadSpriteSheet("trimmed.json");
		for (_ in 0...3)
			frame();
		var world = scene.world;
		var sprite = world.root.add(new AnimatedSprite2d(handle));
		sprite.transform.position.set(50, 40);
		drawn();
		// The cell is 2 by 1 at 0, 2 of a source of 4 by 4: about the middle, from 48, 40 to 50, 41.
		check(world.pick(49, 40.5) == sprite && world.pick(48.1, 40.1) == sprite, "an animated sprite is hit within its trimmed frame's quad");
		check(world.pick(49, 41.5) == null && world.pick(51, 39) == null && world.pick(47.5, 38.5) == null, "and not within the rest of the frame's source");
		sprite.width = sprite.height = 8;
		check(world.pick(47, 41) == sprite && world.pick(46.1, 40.1) == sprite && world.pick(52, 39) == null, "sized, within the frame scaled with it");
		sprite.flipX = true;
		drawn();
		check(world.pick(52, 41) == sprite && world.pick(47, 41) == null, "flipped, within the frame mirrored in its source");
		var plain = world.root.add(new AnimatedSprite2d());
		plain.width = plain.height = 4;
		plain.transform.position.set(20, 20);
		check(world.pick(21.9, 21.9) == plain && world.pick(22.1, 20) == null, "without a sheet, as a sprite");
		RendererTests.decoder.hold = true;
		var waiting = world.root.add(new AnimatedSprite2d(app.resources.loadSpriteSheet("hero.json")));
		waiting.transform.position.set(80, 60);
		waiting.width = waiting.height = 10;
		drawn();
		check(world.pick(80, 60) == null, "a sprite whose sheet loads isn't hit");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(world.pick(80, 60) == waiting, "and is hit once it is ready");
	}

	static function batches():Void {
		var batch:SpriteBatch2d = null, behind:Sprite2d = null;
		var scene = started(s -> {
			behind = s.world.root.add(new Sprite2d());
			behind.width = 100;
			behind.height = 4;
			behind.transform.position.set(50, 2);
			batch = s.world.root.add(new SpriteBatch2d(filled(4, 4, 0xff00ff00)));
		});
		var world = scene.world;
		check(world.pick(20, 20) == null, "a batch without quads isn't hit");
		batch.quadCount = 3;
		var positions = batch.positions;
		positions[0] = positions[1] = 20;
		positions[2] = 40;
		positions[3] = 20;
		positions[4] = 60;
		positions[5] = 20;
		var sizes = batch.sizes;
		sizes[2] = 10;
		sizes[3] = 6;
		sizes[4] = 10;
		sizes[5] = 2;
		batch.rotations[2] = Math.PI / 2;
		drawn();
		check(world.pick(21.9, 21.9) == batch && world.pick(18.1, 18.1) == batch && world.pick(22.1, 20) == null,
			"a batch is hit within a quad of its image's size");
		check(world.pick(30, 20) == null && world.pick(50, 20) == null, "and not between its quads");
		check(world.pick(44, 22) == batch && world.pick(44, 23.5) == null, "within a quad of its own size");
		check(world.pick(60, 24) == batch && world.pick(60, 16) == batch && world.pick(62, 20) == null && world.pick(64, 20) == null,
			"within a turned quad as turned");
		batch.anchorX = 0;
		sizes[2] = -10;
		check(world.pick(35, 20) == batch && world.pick(44, 20) == null, "a negative width mirrors the quad about its anchor");
		batch.anchorX = .5;
		sizes[2] = 10;
		batch.transform.scale.set(2, 2);
		check(world.pick(43, 43) == batch && world.pick(22, 22) == null, "scaled by its node, its quads scaled with it");
		batch.transform.scale.set(1, 1);
		batch.regions[2] = 2;
		batch.regions[3] = 2;
		sizes[0] = sizes[1] = 0;
		check(world.pick(20.9, 20.9) == batch && world.pick(21.5, 20) == null, "a quad without a size is its region's size");
		check(world.pick(30, 2) == behind, "the node under a batch is hit between its quads");
		RendererTests.decoder.hold = true;
		batch.imageHandle = SceneLayer2dTests.app.resources.loadImageData("b.png");
		drawn();
		check(world.pick(20, 20) == null, "a batch whose image loads isn't hit");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(world.pick(20, 20) == batch, "and is hit once it is ready");
		batch.imageHandle = ResourceHandle.none;
		check(world.pick(20, 20) == null, "a batch without an image isn't drawn or hit");
	}

	static function shapes():Void {
		var behind:Sprite2d = null, rectangle:Rectangle2d = null;
		var scene = started(s -> {
			behind = s.world.root.add(new Sprite2d());
			behind.width = behind.height = 100;
			behind.transform.position.set(50, 40);
			behind.visible = false;
			rectangle = s.world.root.add(new Rectangle2d(20, 10, 0xffff0000));
			rectangle.transform.position.set(50, 40);
		});
		var world = scene.world;
		check(world.pick(40.1, 35.1) == rectangle && world.pick(50, 40) == rectangle && world.pick(60.1, 40) == null, "a rectangle is hit within it");
		rectangle.outlineWidth = 2;
		behind.visible = true;
		drawn();
		check(world.pick(41, 40) == rectangle && world.pick(50, 36) == rectangle && world.pick(59, 44) == rectangle,
			"an outlined rectangle is hit on its outline");
		check(world.pick(50, 40) == behind && world.pick(42.5, 40) == behind && SceneLayer2dTests.at(50, 40) == 0xffffffff,
			"and the node behind it within its outline, where it is drawn");
		rectangle.outlineWidth = 5;
		check(world.pick(50, 40) == rectangle, "an outline as wide as half its shorter side fills it, and is hit there");
		rectangle.outlineWidth = 0;
		rectangle.width = 0;
		check(world.pick(50, 40) == behind, "a rectangle of 0 width isn't hit");
		world.root.remove(rectangle);
		var circle = world.root.add(new Circle2d(10, 0xff00ff00));
		circle.transform.position.set(50, 40);
		check(world.pick(59.9, 40) == circle && world.pick(57, 47) == circle && world.pick(57.1, 47.1) == behind && world.pick(50, 40) == circle,
			"a circle is hit within its radius");
		circle.outlineWidth = 3;
		check(world.pick(58.5, 40) == circle && world.pick(50, 32) == circle && world.pick(56.9, 40) == behind && world.pick(50, 40) == behind,
			"an outlined circle on its ring alone");
		circle.outlineWidth = 10;
		check(world.pick(50, 40) == circle, "an outline as wide as the radius fills it");
		circle.outlineWidth = 0;
		circle.transform.scale.set(2, 1);
		check(world.pick(69, 40) == circle && world.pick(50, 50.5) == behind && world.pick(50, 49.5) == circle, "scaled across, an ellipse");
		circle.transform.scale.set(1, 1);
		world.root.remove(circle);
		behind.visible = false;
		var line = world.root.add(new Line2d(points([10, 10, 50, 10, 50, 50])));
		line.width = 4;
		check(world.pick(30, 11.9) == line && world.pick(30, 8.1) == line && world.pick(30, 12.1) == null, "a line is hit within its width");
		check(world.pick(51.9, 30) == line && world.pick(52.1, 30) == null, "along each segment");
		check(world.pick(51.5, 8.3) == line && world.pick(51.7, 8.1) == line && world.pick(51.9, 8.3) == line && world.pick(52.1, 8.5) == null
			&& world.pick(51.9, 7.9) == null,
			"at its mitred corner");
		check(world.pick(10.1, 10) == line && world.pick(9.9, 10) == null && world.pick(50, 50.1) == null, "its ends square at its first and last points");
		check(world.pick(30, 30) == null, "an open line isn't hit along the way back to its first point");
		line.closed = true;
		check(world.pick(30, 30) == line, "a closed line is");
		line.closed = false;
		line.points[2].set(50, 10);
		check(world.pick(30, 10) == line && world.pick(50, 30) == null, "a point moved in place is hit at its new place");
		line.points.resize(1);
		check(world.pick(10, 10) == null, "a line of one point isn't hit");
		world.root.remove(line);
		// An L of 40 by 40, its arms 10 wide, at 20, 10: a notch from 30, 20 to 60, 50.
		var polygon = world.root.add(new Polygon2d(points([0, 0, 40, 0, 40, 10, 10, 10, 10, 40, 0, 40])));
		polygon.transform.position.set(20, 10);
		check(world.pick(25, 15) == polygon && world.pick(55, 15) == polygon && world.pick(25, 45) == polygon, "a concave polygon is hit within it");
		check(world.pick(45, 35) == null && world.pick(65, 15) == null && world.pick(35, 25) == null, "and not within its notch");
		polygon.points.reverse();
		check(world.pick(25, 45) == polygon && world.pick(45, 35) == null, "in either order");
		polygon.outlineWidth = 2;
		check(world.pick(21, 30) == polygon
			&& world.pick(59, 15) == polygon
			&& world.pick(25, 30) == null
			&& world.pick(50, 15) == null,
			"outlined, on its outline inside its edges alone");
		polygon.points.reverse();
		check(world.pick(21, 30) == polygon && world.pick(25, 30) == null && world.pick(19, 30) == null, "in either order");
		polygon.points.resize(2);
		check(world.pick(21, 10.5) == null, "a polygon of two points isn't hit");
	}

	static function texts():Void {
		var text:Text2d = null;
		var scene = started(s -> {
			text = s.world.root.add(new Text2d("HI"));
			text.transform.position.set(50, 40);
		});
		var world = scene.world;
		var w = text.width, h = text.height;
		check(w > 0 && h > 0, 'the text has a box ($w, $h)');
		check(world.pick(50 - w / 2 + .1, 40 - h / 2 + .1) == text
			&& world.pick(50 + w / 2 - .1, 40 + h / 2 - .1) == text, "a text is hit within its box");
		check(world.pick(50 + w / 2 + .1, 40) == null && world.pick(50, 40 + h / 2 + .1) == null, "and not outside it");
		text.text = "";
		check(world.pick(50, 40) == null, "an empty text isn't hit");
		text.text = "HI";
		text.transform.rotation = Math.PI / 2;
		check(world.pick(50, 40 - w / 2 + .1) == text
			&& world.pick(50 - h / 2 + .1, 40) == text
			&& world.pick(50 - h / 2 - .1, 40) == null
			&& world.pick(50, 40 - w / 2 - .1) == null,
			"turned, within its turned box");
		text.transform.rotation = 0;
		RendererTests.decoder.hold = true;
		var held = world.root.add(new Text2d("A", SceneLayer2dTests.app.resources.loadBmFontData("fonts/held.fnt")));
		held.transform.position.set(20, 20);
		var gone = world.root.add(new Text2d("A", SceneLayer2dTests.app.resources.loadBmFontData("fonts/gone.fnt")));
		gone.transform.position.set(80, 60);
		for (_ in 0...3)
			frame();
		check(world.pick(20, 20) == null, "a text whose font loads isn't hit");
		check(gone.fontHandle.failed && world.pick(80, 60) == gone, "a text whose font failed is hit within its box in the built-in font");
		RendererTests.decoder.hold = false;
	}

	static function order():Void {
		var a:Sprite2d = null,
			b:Sprite2d = null,
			rows:Node2d = null,
			other:Node2d = null;
		var scene = started(s -> {
			rows = s.world.root.add(new Node2d());
			a = rows.add(new Sprite2d());
			a.name = "a";
			a.width = a.height = 20;
			a.transform.position.set(50, 45);
			b = rows.add(new Sprite2d());
			b.name = "b";
			b.width = b.height = 20;
			b.transform.position.set(50, 40);
			other = s.world.root.add(new Node2d());
		});
		var world = scene.world;
		check(world.pick(50, 42) == b, "of two nodes at a place, the later in the tree's order is hit");
		var child = a.add(new Sprite2d());
		child.width = child.height = 4;
		check(world.pick(50, 45) == b, "a child is drawn with its parent, under a later sibling");
		b.visible = false;
		check(world.pick(50, 45) == child && world.pick(55, 45) == a, "a child is drawn over its parent");
		b.visible = true;
		rows.sortChildrenByY = true;
		drawn();
		check(world.pick(50, 42) == a && world.pick(55, 46) == a && world.pick(50, 32) == b, "sorted by y, the node lower down is hit");
		rows.sortChildrenByY = false;
		var c = other.add(new Sprite2d());
		c.width = c.height = 6;
		c.transform.position.set(50, 42);
		check(world.pick(50, 42) == c, "a later branch is drawn over an earlier one");
		a.zIndex = 1;
		check(world.pick(50, 42) == a && world.pick(50, 45) == child, "a node of a larger z index's sum is hit over the others, and its child with it");
		other.zIndex = 1;
		check(world.pick(50, 42) == c, "of equal sums, the later in the tree's order");
		c.zIndex = -2;
		b.zIndex = -1;
		check(world.pick(50, 42) == a && world.pick(50, 32) == b, "the sums decide, whatever the branch");
		a.zIndex = b.zIndex = c.zIndex = other.zIndex = 0;
		check(world.pick(50, 42) == c, "and with every sum at 0, the tree's order");
	}

	static function hiding():Void {
		var under:Sprite2d = null, parent:Node2d = null, top:Sprite2d = null;
		var scene = started(s -> {
			under = s.world.root.add(new Sprite2d());
			under.width = under.height = 40;
			under.transform.position.set(50, 40);
			parent = s.world.root.add(new Node2d());
			top = parent.add(new Sprite2d());
			top.width = top.height = 10;
			top.transform.position.set(50, 40);
		});
		var world = scene.world;
		check(world.pick(50, 40) == top && top.pickable, "a node is pickable by default");
		top.pickable = false;
		drawn();
		check(world.pick(50, 40) == under && SceneLayer2dTests.at(50, 40) == 0xffffffff && SceneLayer2dTests.quads().length == 2,
			"a node with pickable false isn't hit, and the node under it is, but it is drawn");
		top.pickable = true;
		parent.pickable = false;
		check(world.pick(50, 40) == under, "a node under a parent with pickable false isn't hit either");
		parent.pickable = true;
		top.visible = false;
		check(world.pick(50, 40) == under, "a hidden node isn't hit");
		top.visible = true;
		parent.visible = false;
		check(world.pick(50, 40) == under, "a node under a hidden parent isn't hit either");
		parent.visible = true;
		parent.opacity = 0;
		check(world.pick(50, 40) == under, "a node drawn at an opacity of 0 down the tree isn't hit");
		parent.opacity = .01;
		check(world.pick(50, 40) == top, "a node drawn faintly is hit");
		parent.opacity = 1;
		top.tint = 0x00ffffff;
		check(world.pick(50, 40) == top, "a node whose color is clear is hit: its color isn't read");
		top.tint = 0xffffffff;
		scene.world.visible = false;
		check(world.pick(50, 40) == null, "a hidden layer's nodes aren't hit");
		scene.world.visible = true;
		var loose = new SceneLayer2d();
		var outside = loose.root.add(new Sprite2d());
		outside.width = outside.height = 200;
		check(loose.pick(.5, .5) == null && loose.pick(50, 40) == null, "a layer outside a scene isn't drawn, and its nodes aren't hit");
		check(world.pick(-.1, 40) == null && world.pick(100, 40) == null && world.pick(50, 75) == null && world.pick(50, -1) == null,
			"a place outside the window's visible area isn't over any node");
		under.width = under.height = 300;
		check(world.pick(.1, 40) == under && world.pick(99.9, 74.9) == under && world.pick(100.1, 40) == null, "even where a node's quad reaches past it");
	}

	static function camera():Void {
		var sprite:Sprite2d = null, far:Sprite2d = null;
		var scene = started(s -> {
			sprite = s.world.root.add(new Sprite2d());
			sprite.width = sprite.height = 4;
			sprite.transform.position.set(30, 20);
			far = s.world.root.add(new Sprite2d());
			far.width = far.height = 4;
			far.transform.position.set(300, 200);
		});
		var world = scene.world;
		var camera = world.camera;
		check(world.pick(30, 20) == sprite && world.pick(300, 200) == null, "a node outside the view isn't hit");
		// Each check tests the sprite's middle and a place 3 units right of it, through the camera as drawn.
		var place = new Vector2(), off = new Vector2();
		function hitAsDrawn():Bool {
			world.computeWindowPoint(30, 20, place);
			world.computeWindowPoint(33, 20, off);
			return world.pick(place.x, place.y) == sprite && world.pick(off.x, off.y) == null;
		}
		camera.transform.position.set(40, 30);
		check(world.pick(30, 20) == null && world.pick(40, 27.5) == sprite && hitAsDrawn(), "the camera moved, the node is hit where it is drawn");
		camera.zoom = 2;
		drawn();
		check(world.pick(30, 17.5) == sprite && world.pick(33.9, 17.5) == sprite && world.pick(34.1, 17.5) == null && hitAsDrawn(),
			"zoomed, at its zoomed size");
		camera.transform.rotation = .7;
		check(hitAsDrawn(), "turned");
		camera.zoom = 1;
		camera.transform.rotation = 0;
		camera.follow(far, 0, 0);
		drawn();
		check(world.pick(50, 37.5) == far && world.pick(30, 20) == null, "following a node, the node at the view's middle is hit");
		camera.follow(null, 0, 0);
		camera.transform.position.set(30, 20);
		camera.shake(1);
		drawn();
		var shaken = world.computeWindowPoint(30, 20);
		check(Math.abs(shaken.x - 50) + Math.abs(shaken.y - 37.5) > .01 && world.pick(shaken.x, shaken.y) == sprite && hitAsDrawn(),
			"shaking, where the shake draws it");
	}

	static function steps():Void {
		var moved:Sprite2d = null;
		var inEnter:Node2d = null,
			inStep:Node2d = null,
			inUpdate:Node2d = null,
			besideUpdate:Node2d = null;
		var scene = new Scene2d();
		scene.onEnter = s -> {
			moved = s.world.root.add(new Sprite2d());
			moved.width = moved.height = 4;
			moved.transform.position.set(10, 20);
			inEnter = s.world.pick(10, 20);
		};
		scene.onStep = s -> {
			moved.transform.position.x += 10;
			inStep = s.world.pick(moved.transform.position.x, 20);
		};
		scene.onUpdate = s -> {
			inUpdate = s.world.pick(moved.computeDrawnPosition().x, 20);
			besideUpdate = s.world.pick(moved.transform.position.x + 1.5, 20);
		};
		SceneLayer2dTests.start(scene);
		check(inEnter == moved, "a node added in enter is hit there, before the first frame is drawn");
		drawn(.25);
		check(Math.abs(moved.computeDrawnPosition().x - 25) < 1e-6, "the node is drawn between its last two steps");
		check(inStep == moved, "in a fixed step, a node the step moved is hit at its new place");
		check(inUpdate == moved && besideUpdate == null, "in update, where it is drawn between its steps, not where the step set it");
		check(scene.world.pick(25, 20) == moved && scene.world.pick(28.5, 20) == null, "and after the frame, where it was drawn");
	}

	// The colors of the frame's nodes, by node.
	static final colors = new ObjectMap<Node2d, Int>();

	static function colored<T:Node2d>(node:T, color:Int):T {
		colors.set(node, color);
		return node;
	}

	static function agreement():Void {
		var scene = started(s -> {
			var root = s.world.root;
			var turned = root.add(new Node2d());
			turned.transform.position.set(50, 38);
			turned.transform.rotation = .4;
			turned.transform.scale.set(1.2, .8);
			var plain = colored(turned.add(new Sprite2d()), 0xffff0000);
			plain.width = 30;
			plain.height = 14;
			plain.tint = 0xffff0000;
			var image = colored(root.add(new Sprite2d(filled(4, 4, 0xff00ff00))), 0xff00ff00);
			image.width = 18;
			image.transform.position.set(40, 30);
			image.transform.rotation = -.3;
			image.anchorX = .2;
			var outlined = colored(turned.add(new Rectangle2d(24, 16, 0xff0000ff)), 0xff0000ff);
			outlined.outlineWidth = 3;
			outlined.transform.position.set(-14, 8);
			var hill = colored(root.add(new Polygon2d(points([0, 0, 30, -20, 40, 0, 20, -8]))), 0xffffff00);
			hill.color = 0xffffff00;
			hill.transform.position.set(55, 60);
			var ring = colored(root.add(new Polygon2d(points([0, 0, 24, 0, 24, 18, 12, 6, 0, 18]))), 0xffff00ff);
			ring.color = 0xffff00ff;
			ring.outlineWidth = 2.5;
			ring.transform.position.set(10, 45);
			var path = colored(root.add(new Line2d(points([5, 10, 45, 14, 20, 20, 70, 12, 66, 40]))), 0xff00ffff);
			path.width = 3;
			path.color = 0xff00ffff;
			path.zIndex = 1;
			var loop = colored(turned.add(new Line2d(points([10, -10, 22, -4, 14, 6]))), 0xff808080);
			loop.closed = true;
			loop.width = 2;
			loop.color = 0xff808080;
			var tiles = colored(root.add(new SpriteBatch2d(filled(2, 2, 0xffffffff))), 0xffffffff);
			tiles.quadCount = 4;
			for (i in 0...4) {
				tiles.positions[i * 2] = 70 + i * 6;
				tiles.positions[i * 2 + 1] = 20 + i * 9;
				tiles.sizes[i * 2] = 5 + i;
				tiles.sizes[i * 2 + 1] = 7;
				tiles.rotations[i] = i * .5;
			}
			var crowd = root.add(new Node2d());
			crowd.sortChildrenByY = true;
			for (i in 0...3) {
				var color = [0xff804000, 0xff408000, 0xff004080][i];
				var member = colored(crowd.add(new Sprite2d()), color);
				member.tint = color;
				member.width = member.height = 12;
				member.transform.position.set(82 + i * 4, 60 - i * 3);
			}
			s.world.camera.zoom = 1.3;
			s.world.camera.transform.rotation = .15;
			s.world.camera.transform.position.set(52, 40);
		});
		drawn();
		var graphics = RendererTests.graphics;
		var world = scene.world;
		var mismatches = 0, hits = 0, first = "";
		for (py in 0...150)
			for (px in 0...200) {
				var node = world.pick((px + .5) / 2, (py + .5) / 2);
				var expected = node == null ? BACKGROUND : colors.get(node);
				var drawnColor = graphics.pixelAt(px, py);
				if (node != null)
					hits++;
				if (drawnColor != expected) {
					if (mismatches == 0)
						first = 'pixel $px, $py drawn ${StringTools.hex(drawnColor)}, returned ${nameOf(node)} ${StringTools.hex(expected)}';
					mismatches++;
				}
			}
		check(hits > 5000, 'the frame\'s nodes cover much of it ($hits pixels)');
		check(mismatches == 0, 'picking at every pixel of the frame returns the node whose color is drawn there ($mismatches differ; $first)');
	}

	static function main():Void {
		sprites();
		animatedSprites();
		batches();
		shapes();
		texts();
		order();
		hiding();
		camera();
		steps();
		agreement();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
