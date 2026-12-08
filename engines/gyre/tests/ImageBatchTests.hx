import haxe.io.Bytes;
import helix.gyre.ResourceHandle;
import helix.gyre.UiImage;
import helix.gyre.UiImageBatch;
import helix.gyre.UiPanel;
import helix.platform.Blend;
import helix.services.images.ImageData;

/** Checks Gyre's `UiImageBatch` over the renderer tests' fakes and their stand-in GPU that draws quads into pixels (`PixelGraphics`): a
	batch's defaults; its count raised and lowered, its arrays grown by doubling, read again after they grow and shrunk by `trim`; each
	value's effect on the records written (the anchor, a size and a mirrored one, a region and its values clamped, a turn, a tint and the opacity), the untouched
	values skipped; a batch left undrawn while its image loads and drawn magenta after the load failed (a quad without a size or a region a square of 32 design pixels); a static batch written once, again
	after `invalidate` and after a lost context, and moved through the view; its place in the UI's order beside its siblings, a draw
	of its own in each blend; a thousand quads one draw, and more than a part a draw a part; `hovered` over the node's
	rectangle; and its image's use and buffer released with it. */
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

	// A batch's first draw this frame and a record of it.
	static function drawn(batch:UiImageBatch, quadIndex:Int):{floats:Array<Float>, color:Array<Int>} {
		var draws = drawsOf(batch.resolvedTexture);
		check(draws.length > 0, "the batch is drawn");
		return record(draws[0], quadIndex);
	}

	// Whether a record's corners are the rectangle from left, top to right, bottom, in raylib's order.
	static function cornersAre(r:{floats:Array<Float>, color:Array<Int>}, left:Float, top:Float, right:Float, bottom:Float):Bool {
		var f = r.floats;
		return close(f[0], left) && close(f[1], top) && close(f[2], left) && close(f[3], bottom) && close(f[4], right) && close(f[5], bottom)
			&& close(f[6], right) && close(f[7], top);
	}

	static function defaultsAndCount():Void {
		var batch:UiImageBatch = null;
		RendererTests.started(s -> {
			batch = s.ui.add(new UiImageBatch(RendererTests.app.resources.createImageData(ImageData.filled(8, 4, 0xffff0000))));
		});
		check(batch.quadCount == 0 && batch.positions.length == 0 && batch.anchorX == .5 && batch.anchorY == .5 && batch.blend == Alpha && !batch.isStatic,
			"a batch is created without quads, its anchor in the middle, blended by alpha, not static");
		RendererTests.graphics.forget();
		frame();
		check(RendererTests.graphics.draws.length == 0, "a batch without quads isn't drawn");

		batch.quadCount = 3;
		var positions = batch.positions;
		check(positions.length == 16
			&& [for (v in positions) v].filter(v -> v != 0).length == 0, "the first count grows the arrays to 8 quads, at 0");
		positions[0] = 1;
		positions[5] = 2;
		batch.quadCount = 8;
		check(batch.positions == positions, "a count within the capacity retains the arrays");
		batch.quadCount = 9;
		check(batch.positions != positions && batch.positions.length == 32 && batch.positions[0] == 1 && batch.positions[5] == 2,
			"a count past the capacity doubles it, the values retained, in a new array");
		positions = batch.positions;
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
		check(batch.positions.length == 6 && batch.tints.length == 3 && batch.sizes.length == 6 && batch.regions.length == 12
			&& batch.rotations.length == 3 && batch.positions[0] == 1,
			"trim shrinks the arrays to the count, the values retained");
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
		check(!batch.sizesRead && !batch.rotationsRead && !batch.regionsRead && !batch.tintsRead,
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
		var draws = drawsOf(untouched.resolvedTexture);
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

	static function statics():Void {
		var batch:UiImageBatch = null;
		RendererTests.started(s -> {
			batch = s.ui.add(new UiImageBatch(RendererTests.app.resources.createImageData(ImageData.filled(2, 2, 0xff00ff00))));
			batch.quadCount = 2;
			batch.isStatic = true;
			batch.anchorX = batch.anchorY = 0;
			batch.positions[0] = 10;
			batch.positions[1] = 10;
			batch.positions[2] = 30;
			batch.positions[3] = 10;
		});
		RendererTests.graphics.forget();
		frame();
		var buffer = batch.staticBuffer;
		var d = RendererTests.graphics.draws[drawsOf(batch.resolvedTexture)[0]];
		check(buffer != 0 && d.buffers[1] == buffer && d.instanceCount == 2 && RendererTests.at(11, 11) == 0xff00ff00,
			"a static batch is drawn from its own buffer");
		check(cornersAre(record(drawsOf(batch.resolvedTexture)[0], 0), 10, 10, 12, 12), "its records from the node's top left");
		batch.positions[0] = 50;
		frame();
		check(batch.staticBuffer == buffer && RendererTests.at(11, 11) == 0xff00ff00 && RendererTests.at(51, 11) == 0xff202020,
			"a static batch isn't written again when its arrays change");
		batch.invalidate();
		frame();
		check(batch.staticBuffer != buffer
			&& RendererTests.at(51, 11) == 0xff00ff00
			&& RendererTests.at(11, 11) == 0xff202020, "invalidate writes it again");
		check(!retains(buffer), "the buffer it replaced is disposed");
		buffer = batch.staticBuffer;
		batch.x = 20;
		frame();
		check(batch.staticBuffer == buffer && RendererTests.at(71, 11) == 0xff00ff00 && RendererTests.at(31, 11) == 0xff202020,
			"moving the node moves the quads without writing them again");
		batch.opacity = .5;
		frame();
		check(batch.staticBuffer != buffer, "a new opacity writes the quads again");
		buffer = batch.staticBuffer;
		RendererTests.events.next.push(GraphicsRestored);
		frame();
		check(batch.staticBuffer != buffer && RendererTests.at(71, 11) != 0xff202020, "after a lost context the buffer is created again");
		check(retains(buffer), "the buffer from before the lost context isn't disposed, as the GPU discarded it");
		buffer = batch.staticBuffer;
		batch.isStatic = false;
		RendererTests.graphics.forget();
		frame();
		check(batch.staticBuffer == 0 && !retains(buffer) && RendererTests.graphics.draws[0].buffers[1] != buffer,
			"a batch that isn't static any more draws from its parts' buffers, its static buffer disposed");
		batch.isStatic = true;
		frame();
		buffer = batch.staticBuffer;
		check(buffer != 0 && retains(buffer), "static again");
		batch.dispose();
		check(!retains(buffer), "a disposed batch's buffer is disposed");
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
		batch.isStatic = true;
		RendererTests.graphics.forget();
		frame();
		draws = RendererTests.graphics.draws;
		check(draws.length == 4
			&& draws[2].pipeline.blend == Blend.OPAQUE
			&& draws[2].buffers[1] == batch.staticBuffer
			&& RendererTests.at(31, 11) == 0xff00ff00,
			"a static batch is drawn in its place, in its blend");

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
		var count = UiImageBatch.PART_QUADS + 100;
		batch.quadCount = count;
		batch.positions[(count - 1) * 2] = 7;
		RendererTests.graphics.forget();
		frame();
		draws = RendererTests.graphics.draws;
		check(draws.length == 2
			&& draws[0].instanceCount == UiImageBatch.PART_QUADS
			&& draws[1].instanceCount == 100
			&& draws[1].buffers[1] != draws[0].buffers[1]
			&& draws[1].bufferOffsets[1] == 0
			&& close(record(1, 99).floats[0], 7 - .5),
			"more quads than a part are a draw a part, each from a buffer of its own");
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
		var buffer = batch.partBuffers[0];
		check(retains(buffer), "a batch's quads are drawn from a buffer of its own");
		var uses = helix.gyre.ResourceTable.entryOf(image.toInt()).uses;
		batch.dispose();
		check(helix.gyre.ResourceTable.entryOf(image.toInt()).uses == uses - 1, "a disposed batch ends its image's use");
		check(!retains(buffer), "a disposed batch's buffers are disposed");
		batch.quadCount = 3;
		check(batch.quadCount == 1, "a disposed batch's count is refused, its count unchanged");
	}

	static function main():Void {
		defaultsAndCount();
		records();
		loading();
		statics();
		order();
		many();
		disposed();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
