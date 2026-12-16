import haxe.io.Bytes;
import helix.geometry.Camera2d;
import helix.geometry.Camera3d;
import helix.geometry.MeshData;
import helix.geometry.Aabb3d;
import helix.math.Matrix3;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.VertexBuffer;
import helix.render.*;
import helix.services.fonts.FontData;
import helix.services.fonts.Glyph;
import helix.services.images.ImageData;

/** Checks helix-render's work on the CPU over a recording stand-in for the GPU: the frame's passes in order, copies created on write and
	their textures pooled, clears recorded in order, viewports and scissors; the 2D batch's joining and splitting of GPU draws, culling,
	shapes, sprites and draw lists; text measured, wrapped and aligned, a character a font lacks drawn as its stand-in and warned of
	once; the 3D batch's views, points, lines, polygon modes, instances, meshes, materials, mesh state and skinning, a mesh's large
	points, a lit material drawn black without a light, the lights chosen for a draw by its box, and a light casting shadows drawn into
	its passes first. */
@:access(helix.services.fonts)
@:access(helix.render)
class RenderTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function throws(f:() -> Void, part:String, message:String):Void {
		var thrown:Null<String> = null;
		try
			f()
		catch (e:Dynamic)
			thrown = Std.string(e);
		check(thrown != null && thrown.indexOf(part) >= 0, '$message (threw ${thrown})');
	}

	static function near(a:Float, b:Float, within = 1e-4):Bool
		return Math.abs(a - b) <= within;

	// A font of fixed glyphs: size 10, ascent 8, descent -2, gap 2; each glyph 4 wide, advancing 5; a space advancing 3.
	static function font():FontData {
		var glyphs = [
			for (c in 33...127)
				new Glyph(c, (c - 33) * 4 % 64, Std.int((c - 33) * 4 / 64) * 8, 4, 8, 0, -8, 5)
		];
		glyphs.push(new Glyph(32, 0, 0, 0, 0, 0, 0, 3));
		return new FontData(Coverage, 10, 8, -2, 2, ImageData.filled(64, 64, 0xffffffff), glyphs);
	}

	// Whether a draw is a Batch2d run of sprites: instances of one quad's four corners, a 56-byte record each.
	static function isSprites(d:Dynamic):Bool {
		var buffers:Array<VertexBuffer> = d.pipeline.buffers;
		return buffers.length == 2 && buffers[0].stride == 4 && buffers[1].stride == 56 && buffers[1].instanced;
	}

	// The vertices a draw produces as triangles: a run of sprites' six a quad, its first, second and third corners then its first, third
	// and fourth.
	static function vertexCount(d:Dynamic):Int
		return isSprites(d) ? (d.instanceCount : Int) * 6 : (d.count : Int);

	// Where a run of sprites' record stores a part of a vertex (0 x, 1 y, 2 u, 3 v), the vertex counted as its triangles produce them.
	static function spriteAt(d:Dynamic, i:Int, part:Int):Int {
		var quad = Std.int(i / 6), corner = [0, 1, 2, 0, 2, 3][i % 6];
		var at:Int = (d.firstInstance + quad) * 56;
		return switch part {
			case 0: at + corner * 8;
			case 1: at + corner * 8 + 4;
			case 2: at + (corner == 1 || corner == 2 ? 40 : 32);
			case _: at + (corner < 2 ? 36 : 44);
		}
	}

	static function vertexX(d:Dynamic, i:Int, stride:Int):Float
		return isSprites(d) ? (d.instances : Bytes).getFloat(spriteAt(d, i, 0)) : (d.vertices : Bytes).getFloat((d.first + i) * stride);

	static function vertexY(d:Dynamic, i:Int, stride:Int):Float
		return isSprites(d) ? (d.instances : Bytes).getFloat(spriteAt(d, i, 1)) : (d.vertices : Bytes).getFloat((d.first + i) * stride + 4);

	// A 2D vertex's u: a 24-byte vertex's, or a sprite's corner's.
	static function vertexU(d:Dynamic, i:Int):Float
		return isSprites(d) ? (d.instances : Bytes).getFloat(spriteAt(d, i, 2)) : (d.vertices : Bytes).getFloat((d.first + i) * 24 + 8);

	static function main():Void {
		frames();
		batching2d();
		culling2d();
		text();
		missingGlyphs();
		shapes();
		lists2d();
		views3d();
		draws3d();
		meshes3d();
		points3d();
		// Last: the first light links the lighting for the rest of the run.
		lights3d();
		var space:ColorSpace = Linear, align:TextAlign = Right;
		check('$space $align' == "Linear Right", "the enums print as their names: $space $align");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}

	static function frames():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var target = r.createRenderTarget(64, 32),
			other = r.createRenderTarget(16, 16, Rgba8, None);
		check(target.msaaSampleCount == 4 && other.msaaSampleCount == 4, "the screen's count when omitted, with depth or without");
		var plain = r.createRenderTarget(8, 8, Rgba8, Buffer, 1),
			many = r.createRenderTarget(8, 8, Rgba8, None, 8),
			odd = r.createRenderTarget(8, 8, Rgba8, None, 3);
		check(plain.msaaSampleCount == 1
			&& many.msaaSampleCount == 4
			&& odd.msaaSampleCount == 2
			&& g.log.indexOf('target ${plain.handle} 8 8 samples 1') >= 0,
			"a count provided, passed to the platform, clamped to what it draws with and rounded down to a power of two");
		throws(() -> r.createRenderTarget(0, 4), "above 0", "a size of 0 refused");
		throws(() -> r.endFrame(), "without a frame", "endFrame outside a frame");
		r.beginFrame(200, 100, 0xff102030);
		throws(() -> r.beginFrame(10, 10), "already", "a frame inside a frame");
		r.beginTarget(target, 0xff800000);
		throws(() -> r.beginTarget(other), "already open", "a target pass inside another");
		b.begin();
		throws(() -> r.endTarget(), "batch", "endTarget with a batch open");
		b.fillRectangle(0, 0, 10, 10, 0xffffffff);
		throws(() -> b.drawTexture(target, 0, 0), "draws into", "a target drawn into itself");
		b.end();
		r.endTarget();
		b.begin();
		b.drawTexture(target, 0, 0);
		b.end();
		r.beginTarget(other);
		r.endTarget();
		r.endFrame();
		var passes = [
			for (l in g.log)
				if (StringTools.startsWith(l, "begin") || StringTools.startsWith(l, "resume")) l
		];
		check(passes.length == 3
			&& StringTools.startsWith(passes[0], 'begin target ${target.handle} clear 128 0 0 255')
			&& passes[1] == 'resume target ${other.handle}'
			&& passes[2] == "begin screen 200 100 clear FF102030",
			"target passes first, in the order begun, then the screen's: "
			+ passes);
		check(g.log.indexOf("viewport 0 0 200 100") > 0, "the screen's viewport from the bottom left");

		// Copy on write: a target read, then drawn into again.
		g.forget();
		var first = target.handle;
		r.beginFrame(200, 100);
		b.begin();
		b.drawTexture(target, 0, 0);
		b.end();
		r.beginTarget(target);
		b.begin();
		b.fillRectangle(0, 0, 4, 4, 0xffffffff);
		b.end();
		r.endTarget();
		check(target.handle != first
			&& target.sharedTexture.texture == target.handle, "a target read then drawn into receives a fresh texture");
		b.begin();
		b.drawTexture(target, 0, 0);
		b.end();
		r.endFrame();
		var second = target.handle;
		check(g.draws[0].textures[0] == first && g.draws[2].textures[0] == first && g.draws[3].textures[0] == second,
			"the copy pass reads the old texture, the screen's first draw the old, its second the new");
		check(g.log.indexOf('begin target $second clear 0 0 0 0') >= 0, "the fresh texture cleared, then the old copied into it");
		check(g.textures.exists(first), "the old texture retained after the frame, pooled");
		// The next frame reuses the pooled one: two textures, ping-ponged.
		r.beginFrame(200, 100);
		b.begin();
		b.drawTexture(target, 0, 0);
		b.end();
		r.beginTarget(target, 0xff000000);
		r.endTarget();
		r.endFrame();
		check(target.handle == first, "a target read and redrawn each frame ping-pongs between two textures");
		// A frame where the target isn't read: a copy isn't created, and the pooled texture freed after a frame unused.
		r.beginFrame(200, 100);
		r.beginTarget(target, 0xff000000);
		r.endTarget();
		r.endFrame();
		r.beginFrame(200, 100);
		r.endFrame();
		check(!g.textures.exists(second), "a pooled texture unused for a frame is freed");

		// clearTarget with a batch open: the draws before discarded, the batch still open.
		g.forget();
		r.beginFrame(200, 100);
		b.begin();
		b.fillRectangle(0, 0, 4, 4, 0xffff0000);
		r.clearTarget(0xff00ff00);
		check(b.open, "a batch stays open through a clear");
		b.fillRectangle(0, 0, 8, 8, 0xff0000ff);
		b.end();
		r.endFrame();
		check(g.draws.length == 1 && g.draws[0].count == 6 && g.log.indexOf("begin screen 200 100 clear FF00FF00") >= 0,
			"the draws before a clear discarded, the pass cleared to its color");

		// Viewport and scissor, from the top left, passed to the platform from the bottom left.
		g.forget();
		r.beginFrame(200, 100);
		r.applyViewport(10, 20, 50, 30);
		check(r.viewportWidth == 50 && r.viewportHeight == 30, "the viewport's size");
		b.begin();
		throws(() -> r.applyViewport(0, 0, 1, 1), "batch open", "a viewport set with a batch open");
		r.applyScissor(5, 10, 20, 40);
		b.fillRectangle(0, 0, 4, 4, 0xffffffff);
		r.resetScissor();
		b.end();
		r.resetViewport();
		r.endFrame();
		check(g.log.indexOf("viewport 10 50 50 30") >= 0
			&& g.log.indexOf("scissor 5 50 20 40") >= 0
			&& g.log.indexOf("reset scissor") >= 0,
			"a viewport and a scissor from the bottom left: " + g.log);

		// Updates before the pass they are called in; disposal after the frame.
		var texture = r.createTexture(ImageData.filled(4, 4, 0xffffffff));
		g.forget();
		r.beginFrame(200, 100);
		texture.update(ImageData.filled(2, 2, 0xff000000), 1, 1);
		var region = texture.writeWhiteTexel(3, 3);
		check(region.regionX == 3 && region.regionWidth == 1, "a white texel's region");
		throws(() -> texture.update(ImageData.filled(4, 4, 0), 2, 0), "outside", "an update outside the texture");
		throws(() -> target.update(ImageData.filled(1, 1, 0)), "render target", "an update of a render target");
		b.begin();
		b.drawTexture(texture, 0, 0);
		b.end();
		var held = texture.handle;
		texture.dispose();
		check(texture.handle == 0 && texture.sharedTexture.texture == 0 && g.textures.exists(held), "disposed in a frame: freed after it");
		r.endFrame();
		check(g.log[0] == 'update $held 1 1 2 2' && g.log[1] == 'update $held 3 3 1 1' && !g.textures.exists(held),
			"updates before the pass; the texture freed after the frame");
		// The screen's pass is drawn last, so an update called in it still precedes a target pass begun after it.
		var later = r.createTexture(ImageData.filled(4, 4, 0xffffffff));
		g.forget();
		r.beginFrame(200, 100);
		later.update(ImageData.filled(1, 1, 0xff000000));
		r.beginTarget(target, 0xff000000);
		b.begin();
		b.drawTexture(later, 0, 0);
		b.end();
		r.endTarget();
		r.endFrame();
		var updatedAt = g.log.indexOf('update ${later.handle} 0 0 1 1'), targetAt = -1;
		for (i => l in g.log)
			if (targetAt < 0 && StringTools.startsWith(l, "begin target"))
				targetAt = i;
		check(updatedAt >= 0 && targetAt > updatedAt, "an update in the screen's pass executes before a target pass begun after it: " + g.log);
		later.dispose();
		r.beginFrame(10, 10);
		b.begin();
		throws(() -> b.drawTexture(texture, 0, 0), "disposed", "a disposed texture's draw");
		b.end();
		r.endFrame();
		// Resize: the old texture freed after the frame.
		var before = target.handle;
		target.resize(32, 32);
		check(target.width == 32 && target.handle != before && !g.textures.exists(before), "a resize outside a frame frees the old at once");
		r.dispose();
		check([for (_ in g.textures) 1].length == 0, "dispose frees every texture");
	}

	static function batching2d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var sheet = r.createTexture(ImageData.filled(64, 64, 0xffffffff)),
			other = r.createTexture(ImageData.filled(8, 8, 0xffffffff));
		var a = new TextureRegion2d(sheet, 0, 0, 16, 16),
			c = new TextureRegion2d(sheet, 16, 0, 16, 16);
		r.beginFrame(400, 300);
		b.begin();
		b.drawSprite(a, 10, 10);
		b.customData = 0x11223344;
		b.drawSprite(c, 40, 10);
		b.transform.appendTranslation(5, 0, b.transform);
		b.drawSprite(a, 70, 10);
		b.shapeRegion = sheet.writeWhiteTexel(63, 63);
		b.fillRectangle(100, 100, 10, 10, 0xffff0000);
		b.drawSprite(a, 70, 10);
		b.fillCircle(100, 100, 10, 0xffff0000);
		b.end();
		r.endFrame();
		check(g.draws.length == 3,
			"sprites of one sheet, customData and a transform between them, one GPU draw; assigning shapeRegion ends it; a circle's triangles start the next: " +
			g.draws.length);
		var d = g.draws[0];
		check(isSprites(d) && vertexCount(d) == 18 && near(vertexX(d, 12, 24), 75), "three quads, the third moved by the transform");
		check(d.instances.get((d.firstInstance + 1) * 56 + 52) == 0x22 && d.instances.get((d.firstInstance + 1) * 56 + 55) == 0x11,
			"customData's bytes in the record");
		check(g.draws[1].textures[0] == sheet.handle && isSprites(g.draws[1]) && vertexCount(g.draws[1]) == 12,
			"a filled rectangle drawn from the sheet's white texel joins the sprites' GPU draw");
		check(near(vertexU(g.draws[1], 0), 63.5 / 64), "a shape reads the white texel's center");
		check(g.draws[2].textures[0] == sheet.handle && !isSprites(g.draws[2]) && near(vertexU(g.draws[2], 0), 63.5 / 64),
			"a circle drawn as triangles from the white texel");
		b.resetState();
		check(b.transform.tx == 0 && b.customData == 0 && b.blend == Blend.ALPHA, "resetState restores the draw state");

		g.forget();
		r.beginFrame(400, 300);
		b.begin();
		b.drawSprite(a, 10, 10);
		b.drawTexture(other, 0, 0);
		b.blend = Blend.ADDITIVE;
		b.drawTexture(other, 0, 0);
		b.blend = Blend.ALPHA;
		b.drawSprite(a, 10, 10);
		r.applyScissor(0, 0, 10, 10);
		b.drawSprite(a, 10, 10);
		b.end();
		r.endFrame();
		check(g.draws.length == 5
			&& g.draws[2].pipeline.blend == Blend.ADDITIVE, "a texture, a blend and a scissor each start the next GPU draw");
		check(g.draws[0].pipeline.depthTest == Off && g.draws[0].pipeline.cull == None && g.draws[0].pipeline.flip == ClipScale,
			"2D: without depth or culling, flipped by the clip scale");
		throws(() -> b.drawTexture(other, 0, 0), "outside begin", "a draw outside begin and end");
		// A sprite's flips and origin.
		g.forget();
		r.beginFrame(400, 300);
		b.begin();
		b.drawSprite(TextureRegion2d.fromTexture(other, 4, 4), 100, 100, 0, 2, 1, -1, true);
		b.end();
		r.endFrame();
		var s = g.draws[0];
		check(near(vertexX(s, 0, 24), 108) && near(vertexX(s, 1, 24), 92) && near(vertexY(s, 0, 24), 96),
			"a sprite placed by its origin, scaled, and mirrored by flipX about it");
		r.dispose();
	}

	static function culling2d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var t = r.createTexture(ImageData.filled(8, 8, 0xffffffff));
		var camera = new Camera2d();
		camera.transform.position.set(1000, 1000);
		r.beginFrame(100, 100);
		b.beginCamera(camera);
		b.drawTexture(t, 0, 0);
		b.fillCircle(1050, 1050, 4, 0xffffffff);
		b.end();
		b.begin();
		b.drawTexture(t, 200, 0);
		b.culling = false;
		b.drawTexture(t, 200, 0);
		b.culling = true;
		b.end();
		r.endFrame();
		check(g.draws.length == 2 && g.draws[1].count == 6, "what is out of the camera's or the viewport's view skipped; with culling disabled drawn");
		r.dispose();
	}

	static function text():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var f = r.createFont(font());
		check(f.lineHeight == 12, "a line's height: ascent, descent and gap");
		var size = f.measureText("ab c");
		check(near(size.x, 5 + 5 + 3 + 4 * 0 + 5) && near(size.y, 10), "one line: the advances, its height ascent to descent: " + size);
		size = f.measureText("ab\nabc", 20, 1);
		check(near(size.x, (15) * 2 + 2) && near(size.y, (12 + 10) * 2), "two lines at twice the size, letter spacing between characters: " + size);
		var layout = new TextLayout(f, "aaaa bbbb cc", 10);
		check(layout.lineCount == 1 && near(layout.width, 20 + 3 + 20 + 3 + 10), "without a width: one line");
		layout.maxWidth = 45;
		check(layout.lineCount == 2 && near(layout.width, 43) && near(layout.height, 22), "wrapped between words: "
			+ layout.lineCount
			+ " "
			+ layout.width);
		layout.text = "aaaaaaaaaaaa";
		check(layout.lineCount == 2 && near(layout.width, 45), "a word wider than the box broken between characters");
		layout.text = "aa\n\nbb";
		check(layout.lineCount == 3, "line breaks retained, an empty line too");
		layout.maxWidth = -5;
		check(layout.maxWidth == 0, "a width below 0 is 0");
		layout.text = "a";
		layout.maxWidth = 100;
		layout.align = Right;
		r.beginFrame(200, 200);
		b.begin();
		b.drawTextLayout(layout, 10, 0);
		b.drawText(f, "a b", 0, 50);
		b.end();
		r.endFrame();
		var d = g.draws[0];
		check(d.textures[0] == f.atlas.handle && near(vertexX(d, 0, 24), 10 + 100 - 5) && near(vertexY(d, 0, 24), 0),
			"a right-aligned line ends at the box's right edge, its glyph's top at the ascent");
		check(vertexCount(d) == 18 && near(vertexX(d, 6, 24), 0) && near(vertexX(d, 12, 24), 8) && near(vertexY(d, 6, 24), 50),
			"a space doesn't draw anything; text's top at y");
		r.dispose();
		kerning();
	}

	// A font's kerning pairs: measured, laid out and drawn unless kerned is false; a hard-edged font's atlas sampled nearest.
	static function kerning():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var base = font();
		var f = r.createFont(new FontData(Coverage, 10, 8, -2, 2, base.atlas, base.glyphs, [{first: 97, second: 98, amount: -2}]));
		check(near(f.measureText("ab").x, 8) && near(f.measureText("ab", 20).x, 16) && near(f.measureText("ba").x, 10),
			"a pair kerned as the font declares it, at the size drawn; another pair not");
		check(near(f.measureText("ab", null, 0, false).x, 10), "unkerned when kerned is false");
		var layout = new TextLayout(f, "abab");
		check(near(layout.width, 16), "a layout kerned");
		layout.kerned = false;
		check(near(layout.width, 20), "a layout unkerned");
		r.beginFrame(64, 64);
		b.begin();
		b.drawText(f, "ab", 0, 0);
		b.drawText(f, "ab", 0, 20, 0xffffffff, null, 0, false);
		b.end();
		r.endFrame();
		var d = g.draws[0];
		check(near(vertexX(d, 6, 24), 3) && near(vertexX(d, 18, 24), 5), "drawn kerned, and unkerned when requested");
		check(f.atlas.sampling == helix.platform.Sampling.LINEAR, "a coverage font's atlas sampled linearly");
		var hard = r.createFont(new FontData(Bitmap, 10, 8, -2, 2, base.atlas, base.glyphs));
		check(hard.atlas.sampling == helix.platform.Sampling.NEAREST, "a hard-edged font's atlas sampled nearest");
		r.dispose();
	}

	static function missingGlyphs():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var warnings:Array<String> = [];
		var listener = (level:helix.log.LogLevel, line:String) -> if (level == Warning) warnings.push(line);
		helix.log.Log.listen(listener);
		var f = r.createFont(font());
		check(near(f.measureText("aé").x, 10), "a character the font lacks measured as its '?'");
		r.beginFrame(64, 64);
		b.begin();
		b.drawText(f, "ééü", 0, 0);
		b.drawText(f, "a\tb\r", 0, 20);
		b.end();
		r.endFrame();
		var question = f.font.getGlyph("?".code);
		check(vertexCount(g.draws[0]) == 6 * 5 && near(vertexX(g.draws[0], 6, 24), 5), "each character it lacks drawn as its '?', advancing as it does");
		check(near(vertexU(g.draws[0], 0), question.x / 64), "from the '?' glyph's place on the atlas");
		check(warnings.length == 2 && warnings[0].indexOf("U+00E9") >= 0 && warnings[1].indexOf("U+00FC") >= 0,
			'warned once per character a font lacks, not for a control character: $warnings');
		f.dispose();

		var noQuestion = r.createFont(new FontData(Coverage, 10, 8, -2, 2, ImageData.filled(8, 8, 0xffffffff), [new Glyph(65, 0, 0, 4, 8, 0, -8, 5)]));
		check(near(noQuestion.measureText("AéA").x, 10) && warnings.length == 3 && warnings[2].indexOf("nothing") >= 0,
			"without '?' or .notdef, a character it lacks skipped, and warned of: " + warnings);
		noQuestion.measureText("é");
		check(warnings.length == 3, "warned once per font");
		noQuestion.dispose();
		var notdef = new Glyph(-1, 4, 0, 4, 8, 0, -8, 7);
		var withNotdef = r.createFont(new FontData(Coverage, 10, 8, -2, 2, ImageData.filled(8, 8, 0xffffffff), [new Glyph(65, 0, 0, 4, 8, 0, -8, 5), notdef],
			null, notdef));
		check(near(withNotdef.measureText("Aé").x, 12) && warnings.length == 4 && warnings[3].indexOf(".notdef") >= 0,
			"without a '?', its .notdef: " + warnings);
		withNotdef.dispose();
		helix.log.Log.unlisten(listener);
		r.dispose();
	}

	static function shapes():Void {
		var count = 0;
		var t = new Tessellator2d((_, _, _, _, _, _) -> count++);
		check(!t.fillPolygon([0, 0, 10, 10, 10, 0, 0, 10])
			&& count == 0, "a polygon whose edges cross is refused, without drawing anything");
		check(t.fillPolygon([0, 0, 10, 0, 10, 10, 5, 4, 0, 10]) && count == 3, "a concave pentagon is three triangles");
		count = 0;
		t.stroke([0, 0, 10, 0, 10, 10], false, 2);
		check(count == 6, "two segments and a mitered corner: " + count);
		count = 0;
		t.stroke([0, 0, 10, 0, 0, .5], false, 2);
		check(count == 5, "a sharp corner bevelled, its miter past twice the thickness: " + count);
		t.scale = 1;
		var small = t.segments(10);
		t.scale = 10;
		check(t.segments(10) > small, "a curve cut finer where it is drawn larger");
	}

	static function lists2d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch2d(r);
		var list = new DrawList2d();
		list.fillRectangle(0, 0, 20, 10, 0xffffffff);
		list.drawLine(0, 0, 40, 0, 2, 0xffffffff);
		var points = [0., 0, 5, 5, 0, 10];
		list.fillPolygon(points, 0xffffffff);
		points[0] = 1000;
		check(list.callCount == 3 && list.bounds.maxX == 41 && list.bounds.minY == -1, "a list's box around what it contains; arrays copied");
		r.beginFrame(100, 100);
		b.begin();
		b.drawList(list, Matrix3.fromTranslation(10, 10));
		b.drawList(list, Matrix3.fromTranslation(500, 10));
		b.end();
		r.endFrame();
		check(g.draws.length == 2
			&& isSprites(g.draws[0])
			&& vertexCount(g.draws[0]) == 6
			&& near(vertexX(g.draws[0], 0, 24), 10)
			&& g.draws[1].count == 6 + 3,
			"replayed placed, its rectangle a sprite's GPU draw and its line and polygon one of triangles; a list out of view skipped whole");
		check(list.makeEmpty().callCount == 0 && list.bounds.isEmpty, "makeEmpty");
		r.dispose();
	}

	static function views3d():Void {
		var view = new View3d().setFromScreen(100, 50);
		var box = new Aabb3d().set(10, 10, 0, 20, 20, 0);
		check(view.isInView(box), "a box in a screen view");
		check(!view.isInView(new Aabb3d().set(200, 10, 0, 210, 20, 0)), "one past its right");
		var camera = new Camera3d();
		camera.transform.position.set(0, 0, 10);
		view.setFromCamera(camera, 1);
		check(view.isInView(new Aabb3d().set(-1, -1, -1, 1, 1, 1)) && !view.isInView(new Aabb3d().set(-1, -1, 20, 1, 1, 21)),
			"in front of the camera, and behind it");
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch3d(r);
		var left = new View3d().setFromScreen(50, 100).setViewport(0, 0, 50, 100);
		var right = new View3d().setFromScreen(50, 100).setViewport(50, 0, 50, 100);
		r.beginFrame(100, 100);
		throws(() -> b.beginViews([new View3d().setViewport(60, 0, 50, 100)]), "outside", "a view past the viewport");
		b.beginViews([left, right]);
		b.drawLine(10, 10, 0, 20, 20, 0, 0xffffffff);
		b.end();
		r.endFrame();
		check(g.draws.length == 2 && g.log.indexOf("viewport 0 0 50 100") >= 0 && g.log.indexOf("viewport 50 0 50 100") >= 0,
			"a draw drawn once in each view, in its rectangle");
		r.dispose();
	}

	static function draws3d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch3d(r);
		var screen = new View3d().setFromScreen(100, 100);
		r.beginFrame(100, 100);
		b.beginViews([screen]);
		b.drawPoints([10, 10, 0, 20, 20, 0], 0xffffffff);
		b.pointSize = 8;
		b.drawPoints([10, 10, 0], 0xffffffff);
		b.resetState();
		b.drawLines([0, 0, 0, 50, 50, 0], 0xffffffff, null, 4);
		b.drawLines([0, 0, 0, 50, 50, 0, 90, 10, 0], 0xffffffff, null, 1, true);
		b.polygonMode = Lines;
		b.drawTriangles(null, [0, 0, 0, 10, 0, 0, 0, 10, 0]);
		b.resetState();
		b.drawSprite(new TextureRegion2d(r.white, 0, 0, 1, 1), 50, 50, 0, 10, 10);
		b.drawPoints([500, 500, 0], 0xffffffff);
		b.end();
		r.endFrame();
		var kinds = [for (d in g.draws) '${d.pipeline.primitive}:${d.count}'];
		check(kinds.join(" ") == "Points:2 Triangles:6 Triangles:6 Lines:10 Triangles:6",
			"one-pixel points, a large point and a wide line as quads, thin lines, a triangle's edges, a sprite in the plane; out of view skipped: " +
			kinds.join(" "));
		check(g.draws[1].pipeline.buffers[0].stride == 60 && g.draws[0].pipeline.buffers[0].stride == 40,
			"quads created in the vertex stage read 60-byte vertices");
		r.dispose();
	}

	static function meshes3d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch3d(r);
		var mesh = r.createMesh(MeshData.fromBox(1, 1, 1));
		check(mesh.vertexCount == 24 && mesh.triangleCount == 12 && near(mesh.bounds.maxX, .5), "a box's mesh: its counts and box");
		var material = new Material3d();
		var camera = new Camera3d();
		camera.transform.position.set(0, 0, 10);
		r.beginFrame(100, 100);
		b.begin(camera);
		material.shading = Unlit;
		var state = new MeshState3d();
		state.depthTest = Off;
		b.drawMesh(mesh, material, new Matrix4(), null, null, 0xff808080, state);
		b.drawMesh(mesh, material, Matrix4.fromTranslation(0, 0, 50));
		var copies = [for (i in 0...4) Matrix4.fromTranslation(i * 100 - 100, 0, 0)];
		b.drawMeshInstanced(mesh, material, copies, null, null, 1, 3);
		b.polygonMode = Lines;
		b.drawMesh(mesh, material, new Matrix4());
		b.resetState();
		b.end();
		r.endFrame();
		check(g.draws.length == 3, "a mesh behind the camera culled: " + g.draws.length);
		var d = g.draws[0];
		check(d.pipeline.depthTest == Off && d.pipeline.indexed && d.count == 36 && d.pipeline.cull == Back,
			"the state's depth test in place of the material's, its cull retained, indexed");
		check(g.draws[1].instanceCount == 1 && g.draws[1].firstInstance == 0, "instanced copies out of view omitted: " + g.draws[1].instanceCount);
		check(g.draws[2].pipeline.primitive == Lines && g.draws[2].count == 72, "a mesh's edges in polygon mode Lines");
		// Skinning: two joints, a vertex on each.
		var skinned = new MeshData();
		skinned.positions = [0, 0, 0, 1, 0, 0, 0, 1, 0];
		skinned.jointIndices = [0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
		skinned.weights = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
		var gpu = r.createMesh(skinned);
		check(gpu.hasJoints && gpu.jointBoxes.length == 2, "a joint's box for each joint");
		var skin = [new Matrix4(), Matrix4.fromTranslation(0, 5, 0)];
		var bounds = gpu.computeBounds(Matrix4.fromTranslation(10, 0, 0), skin);
		check(near(bounds.maxY, 6) && near(bounds.minX, 10), "exact bounds posed on the CPU: " + bounds.maxY);
		g.forget();
		r.beginFrame(100, 100);
		b.begin(camera);
		b.drawMesh(gpu, material, new Matrix4(), skin);
		b.end();
		r.endFrame();
		var updated = [for (i => l in g.log) if (StringTools.startsWith(l, "update")) i],
			drawn = [for (i => l in g.log) if (StringTools.startsWith(l, "draw")) i];
		check(updated.length == 1 && drawn.length == 1 && updated[0] < drawn[0], "a skin's matrices written before its draw: " + g.log);
		gpu.dispose();
		r.beginFrame(100, 100);
		b.begin(camera);
		throws(() -> b.drawMesh(gpu, material, new Matrix4()), "disposed", "a disposed mesh's draw");
		b.end();
		r.endFrame();
		r.dispose();
	}

	// Whether a draw's program declares a uniform block of a name.
	static function declaresBlock(g:RecordingGraphics, draw:Dynamic, name:String):Bool {
		var source = g.shaders.get(draw.pipeline.shader);
		return Lambda.exists(source.uniformBlocks, b -> b.glslName == name);
	}

	// A uniform's first floats as a draw submitted them (an int's bits read as an int), from the block its program declares it in.
	static function uniformOf(g:RecordingGraphics, draw:Dynamic, name:String, count:Int):Array<Float> {
		var source = g.shaders.get(draw.pipeline.shader);
		for (b in source.uniformBlocks)
			for (m in b.members)
				if (m.glslName == name) {
					var bytes:Bytes = draw.uniforms[b.stage == "vertex" ? b.slot : 4 + b.slot];
					return [
						for (i in 0...count)
							m.type == "int" ? bytes.getInt32(m.offset + i * 4) : bytes.getFloat(m.offset + Std.int(i / 4) * m.stride + i % 4 * 4)
					];
				}
		throw 'uniform $name isn\'t declared';
	}

	static function points3d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch3d(r);
		var mesh = r.createMesh(MeshData.fromBox(1, 1, 1));
		var material = new Material3d();
		material.shading = Unlit;
		var camera = new Camera3d();
		camera.transform.position.set(0, 0, 10);
		r.beginFrame(100, 100);
		b.begin(camera);
		b.polygonMode = Points;
		b.drawMesh(mesh, material, new Matrix4());
		b.pointSize = 6;
		b.drawMesh(mesh, material, new Matrix4());
		b.drawMeshInstanced(mesh, material, [Matrix4.fromTranslation(-1, 0, 0), Matrix4.fromTranslation(1, 0, 0)]);
		b.resetState();
		b.end();
		r.endFrame();
		check(g.draws.length == 4, "one-pixel points, large ones, and a draw for each large copy: " + g.draws.length);
		check(g.draws[0].pipeline.primitive == Points && g.draws[0].count == 36, "a pixel a corner as indexed");
		var large = g.draws[1];
		check(large.pipeline.primitive == Triangles
			&& !large.pipeline.indexed
			&& large.count == 6
			&& large.instanceCount == 24
			&& large.pipeline.buffers[0].instanced
			&& large.pipeline.cull == None,
			"large points: a square of six corners for each of the mesh's vertices, its records one an instance, never culled");
		check(g.draws[2].first == 0 && g.draws[3].first == 6 && g.draws[3].instanceCount == 24, "each copy's corners its own six");
		r.dispose();
	}

	static function lights3d():Void {
		var g = new RecordingGraphics(),
			r = new Renderer(g),
			b = new Batch3d(r);
		var mesh = r.createMesh(MeshData.fromBox(1, 1, 1));
		var material = new Material3d();
		var camera = new Camera3d();
		camera.transform.position.set(0, 0, 10);
		r.beginFrame(100, 100);
		b.begin(camera);
		b.drawMesh(mesh, material, new Matrix4());
		b.end();
		r.endFrame();
		check(g.draws.length == 1 && !declaresBlock(g, g.draws[0], "Lighting") && Batch3d.makeLighting == null,
			"a lit material without a light: drawn black, without linking the lighting");
		// Ten point lights a unit apart, from 1 to 10 from the box's face; one past its range; a spot turned away and one whose cone
		// reaches the box's edge.
		for (i in 0...10) {
			var p = new PointLight3d();
			p.position.set(0, 0, .5 + 1 + i);
			b.lights.push(p);
		}
		var short = new PointLight3d();
		short.position.set(0, .5 + 2, 0);
		short.range = 1.5;
		b.lights.push(short);
		var away = new SpotLight3d();
		away.position.set(0, -2.5, 0);
		away.direction.set(0, -1, 0);
		b.lights.push(away);
		// Straight down past the box's side: its axis misses the box, its cone of 0.15 radians doesn't reach the box's center, but it
		// reaches the box.
		var toward = new SpotLight3d();
		toward.position.set(.6, 3, 0);
		toward.direction.set(0, -1, 0);
		toward.setCone(.1, .15);
		b.lights.push(toward);
		g.forget();
		r.beginFrame(100, 100);
		b.begin(camera);
		b.drawMesh(mesh, material, new Matrix4());
		b.lights.resize(0);
		b.lights.push(short);
		b.lights.push(away);
		b.lights.push(toward);
		b.lights.push(new HemisphereLight());
		b.end();
		b.begin(camera);
		b.drawMesh(mesh, material, new Matrix4());
		b.end();
		r.endFrame();
		check(g.draws.length == 2
			&& declaresBlock(g, g.draws[0], "Lighting"), "a lit material drawn by the lit program, once lights are created");
		var many = g.draws[0], few = g.draws[1];
		var positions = uniformOf(g, many, "lightPositions", 32);
		inline function tenths(v:Float):Float
			return Math.round(v * 10) / 10;
		var placesChosen = [for (k in 0...8) '${tenths(positions[k * 4])} ${tenths(positions[k * 4 + 2])}'].join(", ");
		check(uniformOf(g, many, "lightCount", 1)[0] == 8 && placesChosen == "0 1.5, 0 2.5, 0.6 0, 0 3.5, 0 4.5, 0 5.5, 0 6.5, 0 7.5",
			"the 8 lights reaching the box most, most first, the spot 2.5 away between the point lights 2 and 3 away: " + placesChosen);
		var kinds = uniformOf(g, few, "lightDirections", 8);
		check(uniformOf(g, few, "lightCount", 1)[0] == 2 && kinds[3] == 3 && kinds[7] == 2,
			"a point light past its range and a spot turned away omitted, the hemisphere light first: " + kinds);
		// A sun casting, two cascades, and a material that doesn't cast any: the sun's two passes before the screen's, the caster drawn
		// depth alone into each, and the lit draw provided its shadow's index.
		b.lights.resize(0);
		var sun = new DirectionalLight3d();
		sun.castsShadow = true;
		sun.shadow.cascadeCount = 2;
		b.lights.push(sun);
		var glass = new Material3d();
		glass.castShadows = false;
		g.draws.resize(0);
		g.log.resize(0);
		r.beginFrame(100, 100);
		b.begin(camera);
		b.drawMesh(mesh, material, new Matrix4());
		b.drawMesh(mesh, glass, Matrix4.fromTranslation(0, 2, 0));
		b.end();
		r.endFrame();
		var order = [
			for (l in g.log)
				if (l.indexOf("shadow") == 0 || l.indexOf("begin screen") == 0) l.split(" ")[0] + " " + l.split(" ")[2]
		];
		check(order.join(", ") == "shadow 0, shadow 1, begin 100", "the shadow passes first, a layer each: " + order.join(", "));
		check(g.draws.length == 4 && g.draws[0].pipeline.depthOnly && g.draws[1].pipeline.depthOnly && !g.draws[2].pipeline.depthOnly,
			"the caster drawn depth alone into each pass, the glass not drawn into any: " + g.draws.length);
		check(uniformOf(g, g.draws[2], "lightCones", 4)[2] == 0, "the lit draw reading the sun's shadow, its index 0");
		check(uniformOf(g, g.draws[2], "shadowParams", 4)[0] == 0 + 32 * 2 + 1024 * 16, "its first map, two of them, a radius of 1");
		r.dispose();
	}
}
