import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.Node2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.renderer.BatchQuads;
import helix.services.images.ImageData;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's `SpriteBatch2d` (SCENE2D.md step 3) over the renderer tests' fakes and their stand-in GPU that draws quads into pixels
	(`PixelGraphics`): quads placed in the layer's units where sprites at the same places are, under a moved and a zoomed camera; the
	node's turn and scale and its parents', a quad turned within them, and `computeBounds`; the opacity multiplied down the tree; its
	place in the tree's order between sprites of one image, which it splits into two draws, under `sortChildrenByY` by the node's own
	`y`, and with `zIndex`; the quads written to the GPU once after a write, and not written at the frames after, or when the node, its
	parents or the camera move, turn, zoom or shake; more than 65,536 quads copied and uploaded a part at a time; `swapQuads`,
	`copyQuad`, `removeQuad` and `trim` and their refusals; an image loading, failed, reloaded and after a lost context; a node moved in
	fixed steps drawn between its last two steps without writing its quads again; and its image's use and buffers released with it. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class SpriteBatch2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	// The background the scenes are cleared to.
	static inline final BACKGROUND = 0xff202020;

	// The frame's pixel at a design pixel, as SceneLayer2dTests reads it.
	static function at(x:Float, y:Float):Int
		return SceneLayer2dTests.at(x, y);

	// An image filled with a color, created in code.
	static function filled(width:Int, height:Int, color:Int):ResourceHandle<ImageData>
		return SceneLayer2dTests.filled(width, height, color);

	// The next frame drawn and recorded alone.
	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	// The uploads of a batch's records at the last frame drawn: its static buffers created and its stream buffers appended to.
	static function uploads(batch:SpriteBatch2d):Int {
		var count = 0;
		for (handle in RendererTests.graphics.uploaded)
			if (batch.quads.staticBuffers.indexOf(handle) >= 0 || batch.quads.partBuffers.indexOf(handle) >= 0)
				count++;
		return count;
	}

	// A frame drawn, and the uploads of a batch's records at it.
	static function uploadsAtFrame(batch:SpriteBatch2d):Int {
		drawn();
		return uploads(batch);
	}

	// The draws of the last frame that drew a texture.
	static function drawsOf(texture:Int):Array<Int> {
		var draws = RendererTests.graphics.draws;
		return [for (i in 0...draws.length) if (draws[i].textures[0] == texture) i];
	}

	// Whether the stand-in retains a buffer.
	static function retains(buffer:Int):Bool
		return RendererTests.graphics.buffers.exists(buffer);

	static function placement():Void {
		var scene = new Scene2d();
		var batch:SpriteBatch2d = null, sprite:Sprite2d = null;
		scene.onEnter = s -> {
			batch = s.world.root.add(new SpriteBatch2d(filled(4, 4, 0xff00ff00)));
			batch.anchorX = batch.anchorY = 0;
			batch.quadCount = 2;
			batch.positions[0] = 10;
			batch.positions[1] = 10;
			batch.positions[2] = 30;
			batch.positions[3] = 10;
			sprite = s.world.root.add(new Sprite2d(filled(4, 4, 0xffff0000)));
			sprite.anchorX = sprite.anchorY = 0;
			sprite.transform.position.set(10, 20);
		};
		SceneLayer2dTests.start(scene);
		drawn();
		check(at(10.5, 10.5) == 0xff00ff00 && at(13, 13) == 0xff00ff00 && at(32, 12) == 0xff00ff00,
			"a batch's quads are drawn at their positions in the layer's units, the region's size");
		check(at(9, 12) == BACKGROUND && at(14.5, 12) == BACKGROUND && at(12, 14.5) == BACKGROUND, "and aren't larger");
		check(at(12, 22) == 0xffff0000 && at(14.5, 22) == BACKGROUND, "as a sprite of the same size is drawn");

		var camera = scene.world.camera;
		camera.transform.position.set(60, 42.5);
		check(uploadsAtFrame(batch) == 0, "a moved camera doesn't write the quads again");
		check(at(1, 6) == 0xff00ff00 && at(21, 6) == 0xff00ff00 && at(12, 12) == BACKGROUND && at(4.5, 6) == BACKGROUND,
			"the quads are drawn through the moved camera");
		camera.transform.position.set(12, 12);
		camera.zoom = 2;
		check(uploadsAtFrame(batch) == 0, "a zoom doesn't write the quads again");
		check(at(47, 35) == 0xff00ff00 && at(53, 40.5) == 0xff00ff00 && at(44, 35) == BACKGROUND && at(55, 35) == BACKGROUND && at(90, 37) == 0xff00ff00,
			"the quads are drawn twice as large about the view's middle");
		check(at(47, 55) == 0xffff0000 && at(53, 60.5) == 0xffff0000 && at(55, 55) == BACKGROUND, "where the sprite's pixels are drawn as large");
	}

	static function turns():Void {
		var scene = new Scene2d();
		var parent:Node2d = null, batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			parent = s.world.root.add(new Node2d());
			parent.transform.position.set(50, 30);
			parent.transform.rotation = Math.PI / 2;
			parent.transform.scale.set(2, 2);
			batch = parent.add(new SpriteBatch2d(filled(2, 2, 0xffff8000)));
			batch.transform.position.set(5, 0);
			batch.quadCount = 2;
			var sizes = batch.sizes;
			for (i in 0...2) {
				sizes[i * 2] = 4;
				sizes[i * 2 + 1] = 2;
			}
			batch.positions[3] = -10;
		};
		SceneLayer2dTests.start(scene);
		drawn();
		check(at(50, 40) == 0xffff8000 && at(51, 40) == 0xffff8000 && at(50, 43) == 0xffff8000,
			"a quad is turned and scaled by its parent: 4 across, 8 down, as a sprite is");
		check(at(52.5, 40) == BACKGROUND && at(50, 44.5) == BACKGROUND, "and isn't larger");
		check(at(70, 40) == 0xffff8000 && at(71, 43) == 0xffff8000 && at(72.5, 40) == BACKGROUND,
			"a quad 10 up in the batch's units is placed 20 to the right by the parent's quarter turn and scale");
		batch.rotations[1] = Math.PI / 2;
		check(uploadsAtFrame(batch) == 1, "a quad's turn writes the quads");
		check(at(73, 40) == 0xffff8000 && at(67, 40) == 0xffff8000 && at(70, 42.5) == BACKGROUND,
			"a quad turned within the node is turned again by its parents: 8 across, 4 down");
		var box = batch.computeBounds(new Aabb2d());
		check(near(box.minX, 48, 1e-4) && near(box.maxX, 74, 1e-4) && near(box.minY, 36, 1e-4) && near(box.maxY, 44, 1e-4),
			'computeBounds contains every quad as drawn (${box.minX}, ${box.minY}, ${box.maxX}, ${box.maxY})');
		check(near(parent.computeBounds().maxX, 74, 1e-4), "a parent's bounds contain the batch's");

		parent.transform.rotation = 0;
		check(uploadsAtFrame(batch) == 0, "a parent's turn doesn't write the quads again");
		check(at(60, 30) == 0xffff8000 && at(55, 30) == BACKGROUND && at(60, 32.5) == BACKGROUND,
			"the quads are drawn by the parent's new turn: 8 across, 4 down at 10, 0 times the scale");
		batch.transform.scale.set(.5, .5);
		batch.transform.rotation = Math.PI;
		check(uploadsAtFrame(batch) == 0, "the node's own scale and turn don't write the quads again");
		check(at(60, 30) == 0xffff8000 && at(62.5, 30) == BACKGROUND && at(60, 31.5) == BACKGROUND,
			"the quads are drawn by the node's scale: 4 across, 2 down");
	}

	static function opacity():Void {
		var scene = new Scene2d();
		var parent:Node2d = null, batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			parent = s.world.root.add(new Node2d());
			batch = parent.add(new SpriteBatch2d(filled(2, 2, 0xffffffff)));
			batch.quadCount = 1;
			batch.sizes[0] = batch.sizes[1] = 10;
			batch.positions[0] = 50;
			batch.positions[1] = 40;
			batch.tints[0] = 0xff4080c0;
		};
		SceneLayer2dTests.start(scene);
		drawn();
		check(at(50, 40) == 0xff4080c0, "the tint multiplies the image");
		parent.opacity = .5;
		batch.opacity = .5;
		check(uploadsAtFrame(batch) == 1, "a new opacity writes the quads");
		var color = RendererTests.graphics.quadOf(drawsOf(batch.quads.resolvedTexture)[0], 0).color;
		check(color.join(",") == "64,128,192,64", 'the opacity is multiplied down the tree: a quarter of the alpha (${color})');
		check(RendererTests.near(at(50, 40), 0xff283848), 'the batch is blended by it (${StringTools.hex(at(50, 40))})');
		check(uploadsAtFrame(batch) == 0, "once");
		parent.opacity = 0;
		drawn();
		check(drawsOf(batch.quads.resolvedTexture).length == 0 && at(50, 40) == BACKGROUND, "a parent at 0 doesn't draw the batch");
		parent.opacity = 1;
		batch.opacity = 1;
		batch.visible = false;
		drawn();
		check(at(50, 40) == BACKGROUND, "a batch that isn't visible isn't drawn");
		batch.visible = true;
		drawn();
		check(at(50, 40) == 0xff4080c0, "shown again, it is");
	}

	static function order():Void {
		var scene = new Scene2d();
		var first:Sprite2d = null,
			batch:SpriteBatch2d = null,
			last:Sprite2d = null;
		var red:ResourceHandle<ImageData> = ResourceHandle.none;
		scene.onEnter = s -> {
			red = filled(2, 2, 0xffff0000);
			first = s.world.root.add(new Sprite2d(red));
			first.anchorX = first.anchorY = 0;
			first.width = first.height = 10;
			first.transform.position.set(10, 10);
			batch = s.world.root.add(new SpriteBatch2d(filled(2, 2, 0xff00ff00)));
			batch.anchorX = batch.anchorY = 0;
			batch.quadCount = 1;
			batch.sizes[0] = batch.sizes[1] = 4;
			batch.positions[0] = batch.positions[1] = 12;
			last = s.world.root.add(new Sprite2d(red));
			last.anchorX = last.anchorY = 0;
			last.width = last.height = 4;
			last.transform.position.set(14, 14);
		};
		SceneLayer2dTests.start(scene);
		drawn();
		check(at(11, 11) == 0xffff0000 && at(13, 13) == 0xff00ff00 && at(15, 15) == 0xffff0000 && at(17, 17) == 0xffff0000,
			"a batch is drawn over the sprite before it and under the sprite after it");
		var draws = RendererTests.graphics.draws;
		check(draws.length == 3 && draws[0].textures[0] == draws[2].textures[0] && draws[1].textures[0] == batch.quads.resolvedTexture,
			'it ends the run of the sprites before it and starts one after it: three draws (${draws.length})');

		batch.zIndex = 1;
		drawn();
		draws = RendererTests.graphics.draws;
		check(at(15, 15) == 0xff00ff00 && at(17, 17) == 0xffff0000, "a z index draws the batch over the sprite after it");
		check(draws.length == 2
			&& draws[1].textures[0] == batch.quads.resolvedTexture, "the sprites of one image are then one run, the batch after");
		batch.zIndex = 0;

		// Sorted by y: the batch's own y, not its quads'.
		var field = scene.world.root.add(new Node2d());
		field.sortChildrenByY = true;
		var sorted = field.add(new SpriteBatch2d(filled(2, 2, 0xff0000ff)));
		sorted.anchorX = sorted.anchorY = 0;
		sorted.quadCount = 1;
		sorted.sizes[0] = sorted.sizes[1] = 4;
		sorted.transform.position.set(0, 50);
		sorted.positions[0] = 40;
		sorted.positions[1] = -30;
		var standing = field.add(new Sprite2d(red));
		standing.anchorX = 0;
		standing.anchorY = 1;
		standing.width = 4;
		standing.height = 4;
		standing.transform.position.set(40, 24);
		drawn();
		check(at(42, 22) == 0xff0000ff, "a batch at y 50 is drawn over a sprite at y 24 under a node sorting by y");
		standing.height = 44;
		standing.transform.position.y = 64;
		drawn();
		check(at(42, 22) == 0xffff0000, "and under a sprite at y 64");
	}

	static function writes():Void {
		var scene = new Scene2d();
		var parent:Node2d = null, batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			parent = s.world.root.add(new Node2d());
			batch = parent.add(new SpriteBatch2d(filled(2, 2, 0xff00ff00)));
			batch.anchorX = batch.anchorY = 0;
			batch.quadCount = 2;
			batch.positions[0] = 10;
			batch.positions[1] = 10;
			batch.positions[2] = 30;
			batch.positions[3] = 10;
		};
		SceneLayer2dTests.start(scene);
		check(uploadsAtFrame(batch) == 0 && batch.quads.staticBuffers.length == 1, "the quads were copied once as the scene was entered");
		var buffer = batch.quads.staticBuffers[0];
		check(uploadsAtFrame(batch) == 0
			&& batch.quads.staticBuffers[0] == buffer
			&& at(11, 11) == 0xff00ff00, "a frame without a write draws the copy");
		batch.positions[0] = 50;
		check(uploadsAtFrame(batch) == 1 && at(51, 11) == 0xff00ff00 && at(11, 11) == BACKGROUND, "a write writes the quads once, at the next frame");
		check(!retains(buffer), "the copy it replaced is disposed");
		check(uploadsAtFrame(batch) == 0, "and the frame after doesn't write them");

		buffer = batch.quads.staticBuffers[0];
		batch.transform.position.set(5, 6);
		check(uploadsAtFrame(batch) == 0
			&& batch.quads.staticBuffers[0] == buffer
			&& at(56, 17) == 0xff00ff00
			&& at(51, 11) == BACKGROUND,
			"moving the node moves the quads without writing them again");
		parent.transform.position.set(-5, -6);
		check(uploadsAtFrame(batch) == 0 && at(51, 11) == 0xff00ff00, "and moving a parent");
		parent.transform.rotation = .3;
		parent.transform.scale.set(1.5, 1.5);
		check(uploadsAtFrame(batch) == 0, "and turning and scaling a parent");
		parent.transform.rotation = 0;
		parent.transform.scale.set(1, 1);
		var camera = scene.world.camera;
		camera.transform.position.set(40, 30);
		camera.zoom = 1.5;
		check(uploadsAtFrame(batch) == 0, "and moving and zooming the camera");
		camera.shake(1);
		check(uploadsAtFrame(batch) == 0 && uploadsAtFrame(batch) == 0, "and shaking it");
		// The shake fades in a second.
		for (_ in 0...12)
			SceneLayer2dTests.frame(.1);
		check(camera.shakeX == 0 && camera.shakeY == 0, "the shake fades");
		camera.zoom = 1;
		camera.transform.position.set(50, 37.5);
		batch.blend = Add;
		check(uploadsAtFrame(batch) == 0, "a new blend doesn't write the quads");
		batch.blend = Alpha;
		batch.anchorX = 1;
		check(uploadsAtFrame(batch) == 0, "and a new anchor doesn't either");
		batch.anchorX = 0;
		batch.quadCount = 1;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a new count writes the quads once");

		// Writes at consecutive frames, then a frame without one.
		for (step in 0...3) {
			batch.positions[0] = 60 + step;
			check(uploadsAtFrame(batch) == 1, "a write each frame uploads the quads at each");
		}
		check(batch.quads.staticBuffers.length == 0
			&& RendererTests.graphics.draws[drawsOf(batch.quads.resolvedTexture)[0]].buffers[1] == batch.quads.partBuffers[0]
			&& at(63, 11) == 0xff00ff00,
			"from a stream buffer, the copy disposed, placed through the view at the node");
		check(uploadsAtFrame(batch) == 1 && batch.quads.staticBuffers.length == 1 && at(63, 11) == 0xff00ff00,
			"the first frame without a write copies the quads");
		check(uploadsAtFrame(batch) == 0, "and the frames after draw the copy");
	}

	static function many():Void {
		var scene = new Scene2d();
		var batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			batch = s.world.root.add(new SpriteBatch2d(filled(1, 1, 0xffffffff)));
		};
		SceneLayer2dTests.start(scene);
		var count = BatchQuads.PART_QUADS + 100;
		batch.quadCount = count;
		batch.positions[(count - 1) * 2] = 7;
		batch.positions[(count - 1) * 2 + 1] = 7;
		scene.world.camera.transform.position.set(10, 10);
		scene.world.camera.zoom = 2;
		check(uploadsAtFrame(batch) == 2, "more quads than a part are copied a part at a time");
		var draws = RendererTests.graphics.draws;
		check(draws.length == 2
			&& batch.quads.staticBuffers.length == 2
			&& draws[0].buffers[1] == batch.quads.staticBuffers[0]
			&& draws[1].buffers[1] == batch.quads.staticBuffers[1]
			&& draws[0].instanceCount == BatchQuads.PART_QUADS
			&& draws[1].instanceCount == 100,
			"each part's copy is a buffer of its own, a draw each");
		check(at(44, 31.5) == 0xffffffff && at(30, 17.5) == 0xffffffff && at(46, 31.5) == BACKGROUND,
			"the last part's quad and the first part's are drawn through the zoomed camera");
		batch.positions[(count - 1) * 2] = 8;
		check(uploadsAtFrame(batch) == 2, "written again at the next frame, the parts are uploaded");
		draws = RendererTests.graphics.draws;
		check(draws.length == 2
			&& batch.quads.staticBuffers.length == 0
			&& draws[0].buffers[1] == batch.quads.partBuffers[0]
			&& draws[1].buffers[1] == batch.quads.partBuffers[1]
			&& at(46, 31.5) == 0xffffffff
			&& at(42, 31.5) == BACKGROUND,
			"a draw a part, each from a stream buffer of its own, the moved quad drawn there");
	}

	// The values of a quad of a batch in all five arrays, as one list.
	static function quadValues(batch:SpriteBatch2d, index:Int):String
		return [
			batch.positions[index * 2], batch.positions[index * 2 + 1],       batch.sizes[index * 2],   batch.sizes[index * 2 + 1], batch.rotations[index],
			  batch.regions[index * 4],   batch.regions[index * 4 + 1], batch.regions[index * 4 + 2], batch.regions[index * 4 + 3],     batch.tints[index]
		].join(",");

	static function edits():Void {
		var scene = new Scene2d();
		var batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			batch = s.world.root.add(new SpriteBatch2d(filled(2, 2, 0xffffffff)));
			batch.anchorX = batch.anchorY = 0;
			batch.quadCount = 3;
			for (i in 0...3) {
				batch.positions[i * 2] = 10 + i * 20;
				batch.positions[i * 2 + 1] = 10;
				batch.sizes[i * 2] = batch.sizes[i * 2 + 1] = 4;
			}
			batch.tints[0] = 0xffff0000;
			batch.tints[1] = 0xff00ff00;
			batch.tints[2] = 0xff0000ff;
		};
		SceneLayer2dTests.start(scene);
		drawn();
		check(at(11, 11) == 0xffff0000 && at(31, 11) == 0xff00ff00 && at(51, 11) == 0xff0000ff, "three quads in their tints");
		var first = quadValues(batch, 0),
			second = quadValues(batch, 1),
			third = quadValues(batch, 2);
		check(batch.swapQuads(0, 2) && quadValues(batch, 0) == third && quadValues(batch, 2) == first, "swapQuads exchanges two quads' values");
		check(uploadsAtFrame(batch) == 1 && at(11, 11) == 0xffff0000 && at(51, 11) == 0xff0000ff,
			"and writes the quads, each drawn where its own position places it");
		check(batch.copyQuad(1, 0) && quadValues(batch, 0) == second, "copyQuad copies one quad's values over another's");
		check(uploadsAtFrame(batch) == 1 && at(51, 11) == BACKGROUND && at(31, 11) == 0xff00ff00, "the quad copied over is drawn at the copy's place");
		check(batch.removeQuad(0) && batch.quadCount == 2 && quadValues(batch, 0) == first, "removeQuad moves the last quad into the removed one's place");
		check(uploadsAtFrame(batch) == 1 && at(11, 11) == 0xffff0000 && at(31, 11) == 0xff00ff00, "and lowers the count");
		drawn();
		drawn();
		check(!batch.swapQuads(0, 2) && !batch.copyQuad(-1, 0) && !batch.removeQuad(2), "an index outside the quads is refused");
		check(uploadsAtFrame(batch) == 0 && batch.quadCount == 2, "a refused call leaves the batch unchanged");
		var positions = batch.positions;
		batch.trim();
		check(batch.positions == positions && positions.length == 4 && batch.tints.length == 2, "trim shrinks the arrays to the count, in the same arrays");
		batch.quadCount = -1;
		check(batch.quadCount == 0, "a count below 0 is 0");
		drawn();
		check(drawsOf(batch.quads.resolvedTexture).length == 0, "a batch without quads isn't drawn");

		// Disposal.
		batch.quadCount = 1;
		drawn();
		batch.positions[0] = 12;
		drawn();
		drawn();
		var streamed = batch.quads.partBuffers[0],
			copy = batch.quads.staticBuffers[0];
		check(retains(streamed) && retains(copy), "a batch's quads are uploaded into a stream buffer of its own, and copied into another");
		var image = batch.imageHandle;
		var uses = helix.gyre.ResourceTable.entryOf(image.toInt()).uses;
		batch.dispose();
		check(helix.gyre.ResourceTable.entryOf(image.toInt()).uses == uses - 1, "a disposed batch ends its image's use");
		check(!retains(streamed) && !retains(copy), "a disposed batch's buffers are disposed");
		check(!batch.swapQuads(0, 0) && !batch.removeQuad(0), "a disposed batch refuses the quads' calls");
		batch.quadCount = 3;
		check(batch.quadCount == 1, "and its count");
	}

	static function loads():Void {
		var scene = new Scene2d();
		var batch:SpriteBatch2d = null, failed:SpriteBatch2d = null;
		scene.onPreload = s -> SceneLayer2dTests.app.resources.loadImageData("late.png");
		scene.onEnter = s -> {
			batch = s.world.root.add(new SpriteBatch2d(SceneLayer2dTests.app.resources.loadImageData("late.png")));
			batch.quadCount = 1;
			batch.positions[0] = batch.positions[1] = 20;
			batch.sizes[0] = batch.sizes[1] = 10;
			failed = s.world.root.add(new SpriteBatch2d(SceneLayer2dTests.app.resources.loadImageData("bad.png")));
			failed.quadCount = 1;
			failed.positions[0] = 70;
			failed.positions[1] = 40;
		};
		SceneLayer2dTests.start(scene);
		for (_ in 0...4)
			SceneLayer2dTests.frame();
		drawn();
		check(at(20, 20) == 0xff0000ff, "a batch draws its loaded image");
		check(at(70, 40) == 0xffff00ff && at(55, 40) == 0xffff00ff && at(53, 40) == BACKGROUND && at(85, 40) == 0xffff00ff && at(87, 40) == BACKGROUND,
			"a failed image draws a magenta square of 32 units");
		check(near(failed.computeBounds().width, 32), "its bounds are 32 units wide");
		RendererTests.decoder.hold = true;
		var loading = scene.world.root.add(new SpriteBatch2d(SceneLayer2dTests.app.resources.loadImageData("b.png")));
		loading.quadCount = 1;
		loading.positions[0] = 50;
		loading.positions[1] = 60;
		drawn();
		check(at(50, 60) == BACKGROUND && loading.computeBounds() == null, "a batch whose image loads doesn't draw anything, and doesn't have bounds");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			SceneLayer2dTests.frame();
		drawn();
		check(at(50, 60) != BACKGROUND, "once loaded, it draws");

		// A changed asset: the batch writes its quads again from the new copy.
		var first = batch.quads.resolvedTexture;
		RendererTests.files.files.set("late.png", Bytes.ofString("4x2 ff00ff00"));
		SceneLayer2dTests.app.assets.notifyChanged("late.png");
		for (_ in 0...3)
			SceneLayer2dTests.frame();
		check(batch.quads.resolvedTexture != first && at(20, 20) == 0xff00ff00, "after a hot reload the batch draws the new image's copy");

		// A lost context: the copy and the texture created again.
		var texture = batch.quads.resolvedTexture,
			buffer = batch.quads.staticBuffers[0];
		RendererTests.events.next.push(GraphicsRestored);
		drawn();
		check(batch.quads.resolvedTexture != texture && batch.quads.staticBuffers[0] != buffer && at(20, 20) == 0xff00ff00,
			"after a lost context the batch's copy and its image's are created again");
		check(retains(buffer), "the copy from before the lost context isn't disposed, as the GPU discarded it");
	}

	static function interpolation():Void {
		var scene = new Scene2d();
		var batch:SpriteBatch2d = null;
		scene.onEnter = s -> {
			batch = s.world.root.add(new SpriteBatch2d(filled(2, 2, 0xffffffff)));
			batch.quadCount = 1;
			batch.transform.position.set(10, 20);
		};
		scene.onStep = s -> batch.transform.position.x += 10;
		SceneLayer2dTests.start(scene);
		SceneLayer2dTests.frame(.25);
		RendererTests.graphics.forget();
		SceneLayer2dTests.frame(.1);
		check(uploads(batch) == 0, "a node moved in fixed steps doesn't write its quads again");
		var drawnX = batch.computeDrawnPosition().x,
			worldX = batch.computeWorldPosition().x;
		check(near(drawnX, worldX - 5), 'the node is drawn halfway between its last two steps (${drawnX}, ${worldX})');
		check(at(drawnX - .5, 20) == 0xffffffff && at(drawnX - 2.5, 20) == BACKGROUND && at(worldX - .5, 20) == BACKGROUND
			&& at(drawnX + 1.5, 20) == BACKGROUND,
			"its quads are drawn there, not at the last step");
	}

	static function main():Void {
		placement();
		turns();
		opacity();
		order();
		writes();
		many();
		edits();
		loads();
		interpolation();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
