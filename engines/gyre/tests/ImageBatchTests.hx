import haxe.io.Bytes;
import helix.gyre.ResourceHandle;
import helix.gyre.UiImage;
import helix.gyre.UiImageBatch;
import helix.gyre.UiPanel;
import helix.platform.Blend;
import helix.services.images.ImageData;

/** Checks Gyre's `UiImageBatch` over the renderer tests' fakes and their stand-in GPU that draws quads into pixels (`PixelGraphics`): a
	batch's defaults; its count raised and lowered, its arrays grown by doubling and shrunk by `trim`, each array retained; each value's
	effect on the records written (the anchor, a size and a mirrored one, a region and its values clamped, a turn, a tint and the
	opacity), the untouched values skipped; a batch left undrawn while its image loads and drawn magenta after the load failed (a quad
	without a size or a region a square of 32 design pixels); the quads written to the GPU once after a write to each array, a change to
	the count, the image or the opacity, and a lost context, and drawn from the GPU's copy at the frames between, moved through the view;
	quads written at consecutive frames uploaded at each, then copied once; its place in the UI's order beside its siblings, a draw of its
	own in each blend; a thousand quads one draw, and more than a part a draw a part; `hovered` over the node's rectangle; and its image's
	use and buffers released with it. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
class ImageBatchTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function frame():Void
		RendererTests.frame(RendererTests.app);

	static function close(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-4;

	// The draws of the last frame that drew a texture.
	static function drawsOf(texture:Int):Array<Int> {
		var draws = RendererTests.graphics.draws;
		return [for (i in 0...draws.length) if (draws[i].textures[0] == texture) i];
	}

	// A quad drawn: its 12 floats (the corners and the region) and its color as the bytes red, green, blue and alpha.
	static function record(drawIndex:Int, quadIndex:Int):{floats:Array<Float>, color:Array<Int>}
		return RendererTests.graphics.quadOf(drawIndex, quadIndex);

	// A record of a batch's first draw this frame, its corners in design pixels: a copy's records are from the node's top left, placed
	// at the node through the view, so the node's place is added to them.
	static function drawn(batch:UiImageBatch, quadIndex:Int):{floats:Array<Float>, color:Array<Int>} {
		var draws = drawsOf(batch.quads.resolvedTexture);
		check(draws.length > 0, "the batch is drawn");
		var r = record(draws[0], quadIndex);
		if (batch.quads.staticBuffers.indexOf(RendererTests.graphics.draws[draws[0]].buffers[1]) >= 0)
			for (k in 0...4) {
				r.floats[k * 2] += batch.laidLeft;
				r.floats[k * 2 + 1] += batch.laidTop;
			}
		return r;
	}

	// Whether a record's corners are the rectangle from left, top to right, bottom, in raylib's order.
	static function cornersAre(r:{floats:Array<Float>, color:Array<Int>}, left:Float, top:Float, right:Float, bottom:Float):Bool {
		var f = r.floats;
		return close(f[0], left) && close(f[1], top) && close(f[2], left) && close(f[3], bottom) && close(f[4], right) && close(f[5], bottom)
			&& close(f[6], right) && close(f[7], top);
	}

	// The uploads of a batch's records at a frame: its static buffers created and its stream buffers appended to.
	static function uploads(batch:UiImageBatch):Int {
		var count = 0;
		for (handle in RendererTests.graphics.uploaded)
			if (batch.quads.staticBuffers.indexOf(handle) >= 0 || batch.quads.partBuffers.indexOf(handle) >= 0)
				count++;
		return count;
	}

	// A frame drawn, and the uploads of a batch's records at it.
	static function uploadsAtFrame(batch:UiImageBatch):Int {
		RendererTests.graphics.forget();
		frame();
		return uploads(batch);
	}

	static function defaultsAndCount():Void {
		var batch:UiImageBatch = null;
		RendererTests.started(s -> {
			batch = s.ui.add(new UiImageBatch(RendererTests.app.resources.createImageData(ImageData.filled(8, 4, 0xffff0000))));
		});
		check(batch.quadCount == 0
			&& batch.positions.length == 0
			&& batch.anchorX == .5
			&& batch.anchorY == .5
			&& batch.blend == Alpha,
			"a batch is created without quads, its anchor in the middle, blended by alpha");
		RendererTests.graphics.forget();
		frame();
		check(RendererTests.graphics.draws.length == 0, "a batch without quads isn't drawn");

		batch.quadCount = 3;
		var positions = batch.positions;
		check(positions.length == 16 && [for (i in 0...positions.length) positions[i]].filter(v -> v != 0).length == 0,
			"the first count grows the arrays to 8 quads, at 0");
		positions[0] = 1;
		positions[5] = 2;
		batch.quadCount = 8;
		check(batch.positions == positions, "a count within the capacity retains the arrays");
		batch.quadCount = 9;
		check(batch.positions == positions && positions.length == 32 && positions[0] == 1 && positions[5] == 2,
			"a count past the capacity doubles it, the values retained, in the same array");
		positions[4] = 7;
		batch.quadCount = 2;
		check(batch.positions == positions, "a lower count retains the arrays");
		batch.quadCount = 3;
		check(positions[4] == 0 && positions[0] == 1, "a quad added again is at its defaults");
		var tints = batch.tints,
			sizes = batch.sizes,
			regions = batch.regions,
			rotations = batch.rotations;
		check(tints.length == 16 && tints[2] == 0xffffffff && sizes.length == 32 && regions.length == 64 && rotations.length == 16,
			"each array read is the capacity's length, at its default");
		tints[2] = 0xff00ff00;
		sizes[5] = 3;
		batch.quadCount = 2;
		batch.quadCount = 3;
		check(tints[2] == 0xffffffff && sizes[5] == 0, "every read array's added quad is at its default");
		batch.trim();
		check(positions.length == 6 && tints.length == 3 && sizes.length == 6 && regions.length == 12 && rotations.length == 3 && positions[0] == 1
			&& batch.positions == positions && batch.tints == tints,
			"trim shrinks the arrays to the count, the values retained, in the same arrays");
		batch.quadCount = -1;
		check(batch.quadCount == 0, "a count below 0 is 0");
	}

	static function records():Void {
		var batch:UiImageBatch = null, untouched:UiImageBatch = null;
		var red:ResourceHandle<ImageData> = ResourceHandle.none;
		RendererTests.started(s -> {
			red = RendererTests.app.resources.createImageData(ImageData.filled(8, 4, 0xffff0000));
			batch = s.ui.add(new UiImageBatch(red));
			batch.setRectangle(5, 5, 0, 0);
		});
		batch.quadCount = 2;
		batch.positions[0] = 10;
		batch.positions[1] = 20;
		batch.positions[2] = 40;
		batch.positions[3] = 30;
		RendererTests.graphics.forget();
		frame();
		check(!batch.quads.sizesRead && !batch.quads.rotationsRead && !batch.quads.regionsRead && !batch.quads.tintsRead,
			"values not read aren't used: each quad the whole image, unturned and white");
		var r = drawn(batch, 0);
		check(cornersAre(r, 5 + 10 - 4, 5 + 20 - 2, 5 + 10 + 4, 5 + 20 + 2),
			'a quad is its region\'s size about its position, from the node\'s top left (${r.floats})');
		check(close(r.floats[8], 0) && close(r.floats[9], 0) && close(r.floats[10], 1) && close(r.floats[11], 1) && r.color.join(",") == "255,255,255,255",
			"the whole image, white");
		check(cornersAre(drawn(batch, 1), 5 + 40 - 4, 5 + 30 - 2, 5 + 40 + 4, 5 + 30 + 2), "each quad at its own position");
		check(RendererTests.at(5 + 10, 5 + 20) == 0xffff0000, "the quad's pixels are the image's");

		// The anchor.
		batch.anchorX = 0;
		batch.anchorY = 1;
		RendererTests.graphics.forget();
		frame();
		check(cornersAre(drawn(batch, 0), 15, 25 - 4, 15 + 8, 25), "the anchor places a fraction of the quad at its position");
		batch.anchorX = batch.anchorY = .5;

		// A size, 0 the region's, and a negative one mirrored about the anchor.
		var sizes = batch.sizes;
		sizes[0] = 16;
		sizes[2] = -8;
		sizes[3] = -4;
		RendererTests.graphics.forget();
		frame();
		check(cornersAre(drawn(batch, 0), 15 - 8, 25 - 2, 15 + 8, 25 + 2), "a width set, the height the region's");
		check(cornersAre(drawn(batch, 1), 45 + 4, 35 + 2, 45 - 4, 35 - 2), "a negative size mirrors the quad about its anchor");
		sizes[0] = sizes[2] = sizes[3] = 0;

		// A region: its texture coordinates and its size.
		var regions = batch.regions;
		regions[0] = 2;
		regions[1] = 0;
		regions[2] = 4;
		regions[3] = 2;
		regions[6] = 3;
		RendererTests.graphics.forget();
		frame();
		r = drawn(batch, 0);
		check(cornersAre(r, 15 - 2, 25 - 1, 15 + 2, 25 + 1)
			&& close(r.floats[8], .25)
			&& close(r.floats[9], 0)
			&& close(r.floats[10], .75)
			&& close(r.floats[11], .5),
			'a region is drawn at its size, its texture coordinates in the image (${r.floats})');
		r = drawn(batch, 1);
		check(cornersAre(r, 45 - 4, 35 - 2, 45 + 4, 35 + 2) && close(r.floats[10], 1), "a region of 0 height is the whole image");
		// A region's values outside 0 to 65535, clamped: a left of -5 is 0, and a width of 70000 is 65535.
		regions[0] = -5;
		regions[2] = 70000;
		RendererTests.graphics.forget();
		frame();
		r = drawn(batch, 0);
		check(close(r.floats[8], 0) && close(r.floats[10], 65535 / 8) && cornersAre(r, 15 - 65535 / 2, 25 - 1, 15 + 65535 / 2, 25 + 1),
			'a region\'s values are clamped to 0 to 65535 (${r.floats})');
		regions[0] = regions[2] = regions[3] = regions[6] = 0;

		// A turn about the anchor, clockwise on the screen.
		batch.rotations[0] = Math.PI / 2;
		RendererTests.graphics.forget();
		frame();
		r = drawn(batch, 0);
		var f = r.floats;
		check(close(f[0], 15 + 2) && close(f[1], 25 - 4) && close(f[4], 15 - 2) && close(f[5], 25 + 4),
			'a quarter turn moves the top left corner to the top right ($f)');
		check(cornersAre(drawn(batch, 1), 45 - 4, 35 - 2, 45 + 4, 35 + 2), "a quad at 0 isn't turned");
		batch.rotations[0] = 0;

		// A tint, and the node's opacity.
		batch.tints[1] = 0x80204060;
		RendererTests.graphics.forget();
		frame();
		check(drawn(batch, 1).color.join(",") == "32,64,96,128" && drawn(batch, 0).color.join(",") == "255,255,255,255",
			"a tint is the quad's color, an untinted quad white");
		batch.opacity = .5;
		RendererTests.graphics.forget();
		frame();
		check(drawn(batch, 1).color[3] == 64 && drawn(batch, 0).color[3] == 128, "the opacity multiplies each quad's alpha");

		// The fast path with an opacity.
		untouched = RendererTests.app.scene.ui.add(new UiImageBatch(red));
		untouched.opacity = .5;
		untouched.quadCount = 1;
		RendererTests.graphics.forget();
		frame();
		// Its own draw, after the other batch's of the same image.
		var draws = drawsOf(untouched.quads.resolvedTexture);
		check(draws.length == 2
			&& RendererTests.graphics.draws[draws[1]].instanceCount == 1
			&& record(draws[1], 0).color.join(",") == "255,255,255,128",
			"an untinted batch's opacity multiplies its alpha");
	}

	static function loading():Void {
		var pending:UiImageBatch = null,
			failed:UiImageBatch = null,
			none:UiImageBatch = null,
			bare:UiImageBatch = null;
		var scene = RendererTests.started(s -> {
			failed = s.ui.add(new UiImageBatch(RendererTests.app.resources.loadImageData("bad.png")));
			none = s.ui.add(new UiImageBatch(ResourceHandle.none));
			bare = s.ui.add(new UiImageBatch(RendererTests.app.resources.loadImageData("bad.png")));
		});
		RendererTests.decoder.hold = true;
		pending = scene.ui.add(new UiImageBatch(RendererTests.app.resources.loadImageData("late.png")));
		for (b in [pending, failed, none, bare]) {
			b.quadCount = 1;
			b.anchorX = b.anchorY = 0;
		}
		pending.positions[0] = 10;
		failed.positions[0] = 40;
		failed.sizes[0] = failed.sizes[1] = 10;
		bare.positions[0] = 60;
		bare.positions[1] = 10;
		check(failed.imageHandle.failed && !pending.imageHandle.ready, "one image loads, another failed");
		RendererTests.graphics.forget();
		frame();
		check(RendererTests.at(12, 2) == 0xff202020, "a batch whose image loads isn't drawn");
		check(RendererTests.at(45, 5) == 0xffff00ff, "a batch whose image failed is drawn magenta");
		check(drawn(failed, 0).color.join(",") == "255,0,255,255", "every quad magenta");
		check(RendererTests.at(60, 10) == 0xffff00ff
			&& RendererTests.at(91, 41) == 0xffff00ff
			&& RendererTests.at(92, 20) == 0xff202020
			&& RendererTests.at(70, 42) == 0xff202020,
			"a quad without a size or a region whose image failed is a magenta square of 32 design pixels");
		check(RendererTests.graphics.draws.length == 2, "a batch without an image isn't drawn");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		check(RendererTests.at(12, 2) == 0xff0000ff, "once its image is ready the batch is drawn");
	}

	// Whether the stand-in retains a buffer.
	static function retains(buffer:Int):Bool
		return RendererTests.graphics.buffers.exists(buffer);

	static function copies():Void {
		var batch:UiImageBatch = null;
		var red:ResourceHandle<ImageData> = ResourceHandle.none;
		RendererTests.started(s -> {
			red = RendererTests.app.resources.createImageData(ImageData.filled(2, 2, 0xffff0000));
			batch = s.ui.add(new UiImageBatch(RendererTests.app.resources.createImageData(ImageData.filled(2, 2, 0xff00ff00))));
			batch.anchorX = batch.anchorY = 0;
		});
		batch.quadCount = 2;
		batch.positions[0] = 10;
		batch.positions[1] = 10;
		batch.positions[2] = 30;
		batch.positions[3] = 10;
		check(uploadsAtFrame(batch) == 1, "the first frame writes the quads once");
		var buffer = batch.quads.staticBuffers[0];
		var d = RendererTests.graphics.draws[drawsOf(batch.quads.resolvedTexture)[0]];
		check(batch.quads.staticBuffers.length == 1
			&& d.buffers[1] == buffer
			&& d.instanceCount == 2
			&& RendererTests.at(11, 11) == 0xff00ff00,
			"the quads are drawn from a copy of their own");
		check(cornersAre(record(drawsOf(batch.quads.resolvedTexture)[0], 0), 10, 10, 12, 12), "its records from the node's top left");
		check(uploadsAtFrame(batch) == 0 && batch.quads.staticBuffers[0] == buffer && RendererTests.at(11, 11) == 0xff00ff00,
			"a frame without a write draws the copy again");
		for (_ in 0...3)
			frame();

		// A write to one value of a batch drawn from its copy for several frames.
		batch.positions[0] = 50;
		check(uploadsAtFrame(batch) == 1
			&& batch.quads.staticBuffers[0] != buffer
			&& RendererTests.at(51, 11) == 0xff00ff00
			&& RendererTests.at(11, 11) == 0xff202020
			&& RendererTests.at(31, 11) == 0xff00ff00,
			"a write to a position writes the quads once, at the next frame");
		check(!retains(buffer), "the copy it replaced is disposed");
		check(uploadsAtFrame(batch) == 0, "and the frame after doesn't write them");

		// A write through each array, the same value as before.
		batch.sizes[0] = 2;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a write to a size writes the quads at the next frame alone");
		batch.rotations[0] = 0;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a write to a turn writes the quads at the next frame alone");
		batch.regions[2] = 0;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a write to a region writes the quads at the next frame alone");
		batch.tints[1] = 0xffffffff;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a write to a tint writes the quads at the next frame alone");
		check(RendererTests.at(51, 11) == 0xff00ff00 && RendererTests.at(31, 11) == 0xff00ff00, "the quads drawn the same");

		// The count, the image, the anchor, the node's place, the opacity and the blend.
		batch.quadCount = 1;
		check(uploadsAtFrame(batch) == 1 && RendererTests.at(31, 11) == 0xff202020, "a new count writes the quads");
		check(uploadsAtFrame(batch) == 0, "once");
		batch.quadCount = 2;
		batch.positions[2] = 30;
		batch.positions[3] = 10;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0 && RendererTests.at(31, 11) == 0xff00ff00, "the count raised again");
		var green = batch.imageHandle;
		batch.imageHandle = red;
		check(uploadsAtFrame(batch) == 1 && RendererTests.at(51, 11) == 0xffff0000, "a new image writes the quads");
		check(uploadsAtFrame(batch) == 0, "once");
		batch.imageHandle = green;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0 && RendererTests.at(51, 11) == 0xff00ff00, "the first image again");
		batch.anchorX = 1;
		check(uploadsAtFrame(batch) == 0 && RendererTests.at(49, 11) == 0xff00ff00 && RendererTests.at(51, 11) == 0xff202020,
			"a new anchor moves the quads without writing them again");
		batch.anchorX = 0;
		buffer = batch.quads.staticBuffers[0];
		batch.x = 20;
		check(uploadsAtFrame(batch) == 0
			&& batch.quads.staticBuffers[0] == buffer
			&& RendererTests.at(71, 11) == 0xff00ff00
			&& RendererTests.at(31, 11) == 0xff202020,
			"moving the node moves the quads without writing them again");
		batch.blend = Add;
		check(uploadsAtFrame(batch) == 0, "a new blend doesn't write the quads");
		batch.blend = Alpha;
		batch.opacity = .5;
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "a new opacity writes the quads once");
		batch.opacity = 1;
		frame();
		frame();

		// A lost context.
		buffer = batch.quads.staticBuffers[0];
		RendererTests.events.next.push(GraphicsRestored);
		frame();
		check(batch.quads.staticBuffers[0] != buffer
			&& RendererTests.at(71, 11) == 0xff00ff00, "after a lost context the copy is created again");
		check(retains(buffer), "the copy from before the lost context isn't disposed, as the GPU discarded it");
		frame();

		// Writes at consecutive frames.
		buffer = batch.quads.staticBuffers[0];
		batch.positions[0] = 60;
		check(uploadsAtFrame(batch) == 1 && batch.quads.staticBuffers[0] != buffer, "a write after frames without one writes a copy");
		buffer = batch.quads.staticBuffers[0];
		batch.positions[0] = 50;
		check(uploadsAtFrame(batch) == 1
			&& batch.quads.staticBuffers.length == 0
			&& !retains(buffer)
			&& RendererTests.graphics.draws[drawsOf(batch.quads.resolvedTexture)[0]].buffers[1] == batch.quads.partBuffers[0]
			&& RendererTests.at(71, 11) == 0xff00ff00,
			"a write at the next frame too uploads the quads into a stream buffer, the copy disposed");
		batch.positions[0] = 52;
		check(uploadsAtFrame(batch) == 1
			&& batch.quads.staticBuffers.length == 0
			&& RendererTests.at(73, 11) == 0xff00ff00, "and at each frame after");
		check(uploadsAtFrame(batch) == 1 && batch.quads.staticBuffers.length == 1 && RendererTests.at(73, 11) == 0xff00ff00,
			"the first frame without a write copies the quads");
		check(uploadsAtFrame(batch) == 0 && RendererTests.at(73, 11) == 0xff00ff00, "and the frames after draw the copy");

		// A write after trim.
		var positions = batch.positions;
		batch.quadCount = 1;
		batch.trim();
		frame();
		frame();
		positions[0] = 10;
		check(batch.positions == positions && positions.length == 2, "trim retains the array");
		check(uploadsAtFrame(batch) == 1 && RendererTests.at(31, 11) == 0xff00ff00 && RendererTests.at(73, 11) == 0xff202020,
			"a write after trim writes the quads");
		check(uploadsAtFrame(batch) == 0, "once");

		buffer = batch.quads.staticBuffers[0];
		batch.dispose();
		check(!retains(buffer), "a disposed batch's copy is disposed");
	}

	static function order():Void {
		var below:UiPanel = null,
			image:UiImage = null,
			batch:UiImageBatch = null,
			above:UiPanel = null;
		RendererTests.started(s -> {
			var blue = RendererTests.app.resources.createImageData(ImageData.filled(4, 4, 0xff0000ff));
			below = s.ui.add(new UiPanel());
			below.setRectangle(0, 0, 40, 40);
			below.color = 0xffff0000;
			image = s.ui.add(new UiImage(blue));
			image.setRectangle(50, 0, 4, 4);
			batch = s.ui.add(new UiImageBatch(blue));
			batch.quadCount = 2;
			batch.anchorX = batch.anchorY = 0;
			batch.positions[0] = 10;
			batch.positions[1] = 10;
			batch.positions[2] = 30;
			batch.positions[3] = 10;
			above = s.ui.add(new UiPanel());
			above.setRectangle(30, 10, 2, 2);
			above.color = 0xff00ff00;
		});
		RendererTests.graphics.forget();
		frame();
		var draws = RendererTests.graphics.draws;
		check(draws.length == 4
			&& draws[1].instanceCount == 1
			&& draws[2].instanceCount == 2
			&& draws[2].pipeline.blend == Blend.ALPHA,
			'a batch by alpha is a draw of its own after the image before it (${draws.length} draws, ${[for (d in draws) d.instanceCount]})');
		check(RendererTests.at(11, 11) == 0xff0000ff && RendererTests.at(31, 11) == 0xff00ff00 && RendererTests.at(20, 20) == 0xffff0000,
			"the batch is drawn over the panel before it and under the panel after it");

		batch.blend = Add;
		RendererTests.graphics.forget();
		frame();
		draws = RendererTests.graphics.draws;
		check(draws.length == 4
			&& draws[2].instanceCount == 2
			&& draws[2].pipeline.blend == Blend.ADDITIVE
			&& draws[1].instanceCount == 1
			&& draws[3].textures[0] != draws[2].textures[0],
			'an added batch is a draw of its own, in its place (${draws.length} draws)');
		batch.blend = Opaque;
		RendererTests.graphics.forget();
		frame();
		draws = RendererTests.graphics.draws;
		check(draws.length == 4 && draws[2].pipeline.blend == Blend.OPAQUE, "and an opaque one");
		check(draws[2].buffers[1] == batch.quads.staticBuffers[0] && RendererTests.at(31, 11) == 0xff00ff00,
			"a batch without writes is drawn from its copy, in its place, in its blend");

		// The node's rectangle is hovered, not its quads.
		batch.setRectangle(0, 0, 8, 8);
		RendererTests.mouseAt(4, 4);
		frame();
		check(batch.hovered, "the node's rectangle is hovered");
		RendererTests.mouseAt(11, 11);
		frame();
		check(!batch.hovered, "a quad outside the node's rectangle isn't");
	}

	static function many():Void {
		var batch:UiImageBatch = null;
		RendererTests.started(s -> {
			batch = s.ui.add(new UiImageBatch(RendererTests.app.resources.createImageData(ImageData.filled(1, 1, 0xffffffff))));
			batch.quadCount = 1000;
			for (i in 0...1000) {
				batch.positions[i * 2] = i % 100;
				batch.positions[i * 2 + 1] = Std.int(i / 100);
			}
		});
		RendererTests.graphics.forget();
		frame();
		var draws = RendererTests.graphics.draws;
		check(draws.length == 1 && draws[0].instanceCount == 1000 && draws[0].instances.length >= 1000 * 32,
			"a thousand quads, past the records' first capacity, are one draw");
		var count = helix.gyre.renderer.BatchQuads.PART_QUADS + 100;
		batch.quadCount = count;
		batch.positions[(count - 1) * 2] = 7;
		check(uploadsAtFrame(batch) == 2, "more quads than a part are copied a part at a time");
		draws = RendererTests.graphics.draws;
		check(draws.length == 2
			&& batch.quads.staticBuffers.length == 2
			&& draws[0].buffers[1] == batch.quads.staticBuffers[0]
			&& draws[1].buffers[1] == batch.quads.staticBuffers[1]
			&& draws[0].instanceCount == helix.gyre.renderer.BatchQuads.PART_QUADS
			&& draws[1].instanceCount == 100
			&& close(record(1, 99).floats[0], 7 - .5),
			"each part's copy is a buffer of its own, a draw each");
		batch.positions[(count - 1) * 2] = 8;
		check(uploadsAtFrame(batch) == 2, "written again at the next frame, the parts are uploaded");
		draws = RendererTests.graphics.draws;
		check(draws.length == 2
			&& batch.quads.staticBuffers.length == 0
			&& draws[0].instanceCount == helix.gyre.renderer.BatchQuads.PART_QUADS
			&& draws[1].instanceCount == 100
			&& draws[0].buffers[1] == batch.quads.partBuffers[0]
			&& draws[1].buffers[1] == batch.quads.partBuffers[1]
			&& draws[1].buffers[1] != draws[0].buffers[1]
			&& draws[1].bufferOffsets[1] == 0
			&& close(record(1, 99).floats[0], 8 - .5),
			"more quads than a part uploaded are a draw a part, each from a stream buffer of its own");
	}

	static function disposed():Void {
		var batch:UiImageBatch = null;
		var image:ResourceHandle<ImageData> = ResourceHandle.none;
		RendererTests.started(s -> {
			image = RendererTests.app.resources.createImageData(ImageData.filled(1, 1, 0xffffffff));
			batch = s.ui.add(new UiImageBatch(image));
		});
		batch.quadCount = 1;
		frame();
		batch.positions[0] = 1;
		frame();
		frame();
		var streamed = batch.quads.partBuffers[0],
			copy = batch.quads.staticBuffers[0];
		check(retains(streamed) && retains(copy), "a batch's quads are uploaded into a stream buffer of its own, and copied into another");
		var uses = helix.gyre.ResourceTable.entryOf(image.toInt()).uses;
		batch.dispose();
		check(helix.gyre.ResourceTable.entryOf(image.toInt()).uses == uses - 1, "a disposed batch ends its image's use");
		check(!retains(streamed) && !retains(copy), "a disposed batch's buffers are disposed");
		batch.quadCount = 3;
		check(batch.quadCount == 1, "a disposed batch's count is refused, its count unchanged");
	}

	// The values of each quad of a batch in all five arrays, as one list.
	static function quadValues(batch:UiImageBatch, index:Int):String
		return [
			batch.positions[index * 2], batch.positions[index * 2 + 1],       batch.sizes[index * 2],   batch.sizes[index * 2 + 1], batch.rotations[index],
			  batch.regions[index * 4],   batch.regions[index * 4 + 1], batch.regions[index * 4 + 2], batch.regions[index * 4 + 3],     batch.tints[index]
		].join(",");

	// A quad's values written in all five arrays, each from a number.
	static function writeQuad(batch:UiImageBatch, index:Int, n:Int):Void {
		batch.positions[index * 2] = n;
		batch.positions[index * 2 + 1] = n + 1;
		batch.sizes[index * 2] = n + 2;
		batch.sizes[index * 2 + 1] = n + 3;
		batch.rotations[index] = n + 4;
		for (k in 0...4)
			batch.regions[index * 4 + k] = n + 5 + k;
		batch.tints[index] = 0xff000000 + n;
	}

	static function edits():Void {
		var batch:UiImageBatch = null, plain:UiImageBatch = null;
		RendererTests.started(s -> {
			var image = RendererTests.app.resources.createImageData(ImageData.filled(2, 2, 0xff00ff00));
			batch = s.ui.add(new UiImageBatch(image));
			plain = s.ui.add(new UiImageBatch(image));
		});
		batch.quadCount = 3;
		plain.quadCount = 3;
		frame();
		frame();

		// Reading in a for loop: the values of the quads, past them the capacity's left out.
		var positions = batch.positions;
		for (i in 0...6)
			positions[i] = i + 1;
		var read = [for (v in positions) v];
		check(read.join(",") == "1,2,3,4,5,6" && positions.length == 16, 'a for loop reads the values of the quads ($read)');
		var tints = batch.tints;
		tints[1] = 0xff102030;
		var colors = [for (v in tints) v];
		check(colors.length == 3 && colors[1] == 0xff102030 && colors[0] == 0xffffffff, "and an array of integers");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "the writes are uploaded once");
		var counted = 0;
		for (_ in batch.positions)
			counted++;
		check(counted == 6 && uploadsAtFrame(batch) == 0, "a read doesn't upload the quads");

		// fill.
		positions.fill(7);
		check([for (v in positions) v].join(",") == "7,7,7,7,7,7" && positions.values[6] == 0,
			"fill sets every value of the quads, and the values past them are unchanged");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "fill writes the quads at the next frame alone");
		frame();
		frame();
		tints.fill(0xff00ff00);
		check([for (v in tints) v].join(",") == [for (_ in 0...3) 0xff00ff00].join(",") && uploadsAtFrame(batch) == 1, "fill of integers");
		batch.regions.fill(1);
		check(batch.regions[11] == 1 && batch.regions.values[12] == 0 && uploadsAtFrame(batch) == 1, "fill covers four values a quad");
		frame();
		frame();

		// copyFrom.
		check(positions.copyFrom([1, 2, 3, 4, 9], 2, 4), "copyFrom copies");
		check([for (v in positions) v].join(",") == "7,7,1,2,3,4", "count values from the source's start, at the index");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "copyFrom writes the quads at the next frame alone");
		check(batch.rotations.copyFrom([.5], 2, 1) && batch.rotations[2] == .5, "copyFrom of a value");
		check(tints.copyFrom([1, 2], 0, 2) && tints[0] == 1 && tints[1] == 2 && tints[2] == 0xff00ff00, "copyFrom of integers");
		check(positions.copyFrom([], 6, 0), "a count of 0 at the end is copied, without a value");
		frame();
		check(!positions.copyFrom([1, 2], -1, 2) && !positions.copyFrom([1, 2], 5, 2) && !positions.copyFrom([1, 2], 0, 3)
			&& !positions.copyFrom([1, 2], 0, -1) && !tints.copyFrom([1, 2], 2, 2),
			"copyFrom refuses a start or a count outside the values of the quads, or past the source's end");
		check(!positions.changed
			&& [for (v in positions) v].join(",") == "7,7,1,2,3,4"
			&& tints[2] == 0xff00ff00
			&& uploadsAtFrame(batch) == 0,
			"a refused copy leaves the array unchanged, unmarked");

		// swapQuads, copyQuad and removeQuad.
		for (i in 0...3)
			writeQuad(batch, i, i * 100);
		frame();
		frame();
		var first = quadValues(batch, 0),
			second = quadValues(batch, 1),
			third = quadValues(batch, 2);
		check(batch.swapQuads(0, 2)
			&& quadValues(batch, 0) == third
			&& quadValues(batch, 2) == first
			&& quadValues(batch, 1) == second,
			"swapQuads exchanges two quads' values in all five arrays");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "swapQuads writes the quads at the next frame alone");
		check(batch.swapQuads(1, 1) && quadValues(batch, 1) == second, "a quad swapped with itself");
		frame();
		frame();
		check(batch.copyQuad(1, 0)
			&& quadValues(batch, 0) == second
			&& quadValues(batch, 1) == second
			&& quadValues(batch, 2) == first,
			"copyQuad copies one quad's values over another's in all five arrays");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "copyQuad writes the quads at the next frame alone");
		writeQuad(batch, 0, 300);
		var moved = quadValues(batch, 2);
		frame();
		frame();
		check(batch.removeQuad(0) && batch.quadCount == 2 && quadValues(batch, 0) == moved && quadValues(batch, 1) == second,
			"removeQuad moves the last quad into the removed one's place and lowers the count");
		check(uploadsAtFrame(batch) == 1 && uploadsAtFrame(batch) == 0, "removeQuad writes the quads at the next frame alone");
		check(batch.removeQuad(1) && batch.quadCount == 1 && quadValues(batch, 0) == moved, "the last quad removed lowers the count alone");
		frame();
		frame();
		check(!batch.swapQuads(0, 1) && !batch.swapQuads(-1, 0) && !batch.copyQuad(0, 1) && !batch.copyQuad(1, 0) && !batch.removeQuad(1)
			&& !batch.removeQuad(-1),
			"an index outside the quads is refused");
		check(batch.quadCount == 1 && quadValues(batch, 0) == moved && uploadsAtFrame(batch) == 0, "a refused call leaves the batch unchanged");
		check(batch.removeQuad(0) && batch.quadCount == 0 && !batch.removeQuad(0), "the only quad removed, then a removal refused at a count of 0");

		// The arrays the batch didn't read aren't read by the quads' calls.
		for (i in 0...3)
			plain.positions[i * 2] = i;
		check(plain.swapQuads(0, 2) && plain.copyQuad(0, 1) && plain.removeQuad(0), "a batch of positions alone");
		check(!plain.quads.sizesRead && !plain.quads.rotationsRead && !plain.quads.regionsRead && !plain.quads.tintsRead, "its other arrays aren't read");
		check(plain.quadCount == 2 && plain.positions[0] == 0 && plain.positions[2] == 2, "its positions moved");
		check(uploadsAtFrame(plain) == 1, "and uploaded");

		// A disposed batch.
		plain.dispose();
		check(!plain.swapQuads(0, 1) && !plain.copyQuad(0, 1) && !plain.removeQuad(0) && plain.quadCount == 2, "a disposed batch refuses the quads' calls");
	}

	static function main():Void {
		defaultsAndCount();
		records();
		loading();
		copies();
		order();
		many();
		disposed();
		edits();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
