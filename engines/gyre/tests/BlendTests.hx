import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.BlendMode;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.Sprite3d;
import helix.gyre.renderer.BlendedPass;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.SceneWalk;
import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.BlendOperation;
import helix.services.assets.FileSystemSource;

/** Checks Gyre's blended pass and its sprites (RENDERER.md step 6) over the platform's fakes and a stand-in GPU that records its draws:
	the pass installed by the first blended material or the first sprite, the sprites' draws by the first sprite alone; the opaque
	pipelines retaining the target's alpha; surfaces blended by alpha drawn after the opaque ones, back to front, depth tested and not
	written, consecutive ones of one mesh and one material one instanced draw, its records back to front; added surfaces drawn last, sorted
	by their material; a lit blended surface lit by its lights, a run more than 8 lights reach split in its order; a material's copy
	retaining its blend; sprites placed facing the camera at their anchor and scale, culled by their spheres, one draw for one image's
	sprites next to each other, between blended surfaces by depth, not drawn while their image loads, magenta after it failed, their
	region; the anchor's clamp and a sprite's bounds; two applications drawn alternately, each retaining its own buffers; and more sprites' squares than are retained, each created once and the undrawn disposed. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class BlendTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static function refused(f:Void->Void):Bool {
		try {
			f();
		} catch (e:Dynamic) {
			return true;
		}
		return false;
	}

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var decoder:PaintedDecoder;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75 at a pixel ratio of 1, and the images the tests load.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("wall.png", Bytes.ofString("4x2 ff0000ff"));
		files.files.set("late.png", Bytes.ofString("2x2 ff00ff00"));
		files.files.set("bad.png", Bytes.ofString("junk"));
		files.files.set("strip.png", Bytes.ofString("512x1 ff00ff00"));
		var window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		return {
			window: window,
			events: new FakeEvents(),
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: decoder = new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({
			title: "Blends",
			designWidth: 100,
			designHeight: 75
		});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// The 3D draws of the next frame, in order: the models' and the sprites'.
	static function drawn():Array<Dynamic> {
		graphics.forget();
		frame();
		return [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
	}

	// Whether a draw is a run of sprites: its records are the quad batch's.
	static function sprite(draw:Dynamic):Bool
		return draw.pipeline.buffers[1].stride == 52;

	// A float of an instance's record in a draw: the instance by its index in the draw, the float by its index in the record.
	static function record(draw:Dynamic, instance:Int, float:Int):Float {
		var stride:Int = draw.pipeline.buffers[1].stride,
			offset:Int = draw.bufferOffsets[1],
			first:Int = draw.firstInstance;
		var bytes:Bytes = draw.instances;
		return bytes.getFloat(offset + (first + instance) * stride + float * 4);
	}

	// A model's record's z, its world matrix's place along z.
	static function modelZ(draw:Dynamic, instance:Int):Float
		return record(draw, instance, 11);

	// A 32-bit word of an instance's record in a draw.
	static function word(draw:Dynamic, instance:Int, at:Int):Int {
		var stride:Int = draw.pipeline.buffers[1].stride,
			offset:Int = draw.bufferOffsets[1],
			first:Int = draw.firstInstance;
		var bytes:Bytes = draw.instances;
		return bytes.getInt32(offset + (first + instance) * stride + at);
	}

	// A material of a color and a blend, unlit unless lit is true.
	static function material(color:Int, blend:BlendMode, lit = false):ResourceHandle<Material3d> {
		var handle = app.resources.createMaterial3d();
		handle.resource.color = color;
		handle.resource.blend = blend;
		handle.resource.lit = lit;
		return handle;
	}

	// A box of a mesh and a material at a place.
	static function box(scene:LayeredScene, mesh:ResourceHandle<MeshData>, material:ResourceHandle<Material3d>, x:Float, y:Float, z:Float):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(mesh, material));
		model.transform.position.set(x, y, z);
		return model;
	}

	static function installation():Void {
		var scene = started();
		var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
		box(scene, mesh, app.resources.createMaterial3d(), 0, 0, -5);
		var draws = drawn();
		check(SceneWalk.drawBlended == null && ModelPass.blendPart == null && SceneWalk.collectSprite == null,
			"the blended pass isn't installed by opaque models");
		check(draws.length == 1
			&& draws[0].pipeline.depthWrite
			&& draws[0].pipeline.blend == new Blend(BlendFactor.One, BlendFactor.Zero, BlendOperation.Add, BlendFactor.Zero, BlendFactor.One),
			"an opaque surface writes the depth and retains the target's alpha");
		var glass = app.resources.createMaterial3d();
		glass.resource.blend = BlendMode.Alpha;
		check(SceneWalk.drawBlended != null && ModelPass.blendPart != null && BlendedPass.drawParts != null && SceneWalk.collectSprite == null,
			"the first blended material installs the blended pass, and not the sprites");
		var copy = app.resources.cloneMaterial3d(glass);
		check(copy.resource.blend == BlendMode.Alpha && copy.resource.blendState == 1, "a material's copy retains its blend");
		new Sprite3d();
		check(SceneWalk.collectSprite != null && BlendedPass.drawSprites != null, "the first sprite installs the sprites' draws");
	}

	static function backToFront():Void {
		var scene = started();
		var resources = app.resources;
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		box(scene, mesh, resources.createMaterial3d(), 0, 0, -12);
		var red = material(0x80ff0000, Alpha),
			blue = material(0x800000ff, Alpha);
		box(scene, mesh, red, 0, 0, -3);
		box(scene, mesh, blue, 0, 0, -6);
		box(scene, mesh, red, 0, 0, -9);
		var draws = drawn();
		check(draws.length == 4 && draws[0].pipeline.depthWrite, 'the opaque box is drawn first (${draws.length} draws)');
		check(draws[1].pipeline.blend == Blend.ALPHA
			&& !draws[1].pipeline.depthWrite
			&& draws[1].pipeline.depthTest == helix.platform.DepthTest.LessEqual,
			"a surface blended by alpha is depth tested and doesn't write the depth");
		check(near(modelZ(draws[1], 0), -9) && near(modelZ(draws[2], 0), -6) && near(modelZ(draws[3], 0), -3),
			'the blended surfaces are drawn back to front (${modelZ(draws[1], 0)}, ${modelZ(draws[2], 0)}, ${modelZ(draws[3], 0)})');
		check(draws[1].instanceCount == 1 && draws[3].instanceCount == 1, "a material between two of another's splits its run");

		// One mesh and one material: one instanced draw, its records back to front.
		var near2 = started();
		var glass = material(0x80ffffff, Alpha);
		for (z in [-4., -10, -7])
			box(near2, mesh, glass, 0, 0, z);
		draws = drawn();
		check(draws.length == 1 && draws[0].instanceCount == 3, "consecutive surfaces of one mesh and one material are one draw");
		check(near(modelZ(draws[0], 0), -10) && near(modelZ(draws[0], 1), -7) && near(modelZ(draws[0], 2), -4), "its instances are drawn back to front");
		check(draws[0].pipeline.buffers[0].attributes.length == 3, "an unlit blended surface is drawn through the unlit program");

		// A mirrored surface between two of its mesh and material: drawn with the other winding as its front faces, in its order.
		var mirroring = started();
		var middle = null;
		for (z in [-4., -7, -10]) {
			var placed = box(mirroring, mesh, glass, 0, 0, z);
			if (z == -7)
				middle = placed;
		}
		middle.transform.scale.set(1, 1, -1);
		draws = drawn();
		check(draws.length == 3 && !draws[0].pipeline.clockwise && draws[1].pipeline.clockwise && !draws[2].pipeline.clockwise,
			'a mirrored blended surface is drawn with the other winding, in its order (${draws.length} draws)');
		check(near(modelZ(draws[1], 0), -7) && draws[1].pipeline.blend == Blend.ALPHA, "between the two others");
	}

	static function added():Void {
		var scene = started();
		var resources = app.resources;
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var glow = material(0xffff8000, Add),
			spark = material(0xff00ff80, Add);
		var glass = material(0x80ffffff, Alpha);
		box(scene, mesh, spark, 0, 0, -3);
		box(scene, mesh, glow, 0, 0, -5);
		box(scene, mesh, spark, 0, 0, -9);
		box(scene, mesh, glass, 0, 0, -7);
		var draws = drawn();
		check(draws.length == 3 && draws[0].pipeline.blend == Blend.ALPHA,
			'the surfaces blended by alpha are drawn before the added ones (${draws.length} draws)');
		check(draws[1].pipeline.blend == Blend.ADDITIVE && !draws[1].pipeline.depthWrite && draws[2].pipeline.blend == Blend.ADDITIVE,
			"an added surface is added, depth tested and doesn't write the depth");
		var first = glow.toInt() < spark.toInt() ? 1 : 2;
		check(draws[first].instanceCount == 1 && draws[3 - first].instanceCount == 2,
			"the added surfaces are sorted by their material, so one material's are one draw");
	}

	static function lights():Void {
		var scene = started();
		var resources = app.resources;
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var glass = material(0x80ffffff, Alpha, true);
		box(scene, mesh, glass, 0, 0, -5);
		var draws = drawn();
		check(draws.length == 1
			&& draws[0].pipeline.buffers[0].attributes.length == 4, "a lit blended surface is drawn through the lit program");
		check(uniform(draws[0], "lightCount") == 1, "a lit blended surface is lit by the default sun without a light");

		// Four boxes along z, each with 8 short lamps: the run is split in its order, back to front.
		var lit = started();
		for (z in [-20., -50, -30, -40]) {
			box(lit, mesh, glass, 0, 0, z);
			for (i in 0...8) {
				var lamp = lit.world.root.add(new PointLight3d());
				lamp.transform.position.set((i - 3.5) * .2, 1, z);
				lamp.range = 3;
			}
		}
		draws = drawn();
		var zs = [for (d in draws) for (i in 0...d.instanceCount) modelZ(d, i)];
		check(draws.length > 1 && zs.join(",") == "-50,-40,-30,-20", 'a blended run more than 8 lights reach is split in its order ($zs)');
		for (d in draws)
			check(uniform(d, "lightCount") == 8, "each part of the split is lit by the 8 lights near it");
	}

	// A float of a lit draw's uniform.
	static function uniform(draw:Dynamic, name:String):Float {
		var program = app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform(name));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset);
	}

	static function sprites():Void {
		var scene = started();
		var bar = scene.world.root.add(new Sprite3d(null, 2, .5));
		bar.transform.position.set(1, 2, -10);
		bar.tint = 0xff20e040;
		var draws = drawn();
		check(draws.length == 1 && sprite(draws[0]) && draws[0].instanceCount == 1, "a sprite is drawn");
		var d = draws[0];
		check(d.pipeline.blend == Blend.ALPHA && !d.pipeline.depthWrite && d.pipeline.depthTest == helix.platform.DepthTest.LessEqual,
			"a sprite is blended by alpha, depth tested and doesn't write the depth");
		check(near(record(d, 0, 0), 1) && near(record(d, 0, 1), 2) && near(record(d, 0, 2), -10), "the record contains the sprite's place");
		check(near(record(d, 0, 4), -1) && near(record(d, 0, 5), -.25) && near(record(d, 0, 6), 1) && near(record(d, 0, 7), .25),
			"its sides are centred on its place by the default anchor");
		check(near(record(d, 0, 8), 0) && near(record(d, 0, 9), 0) && near(record(d, 0, 10), 1) && near(record(d, 0, 11), 1),
			"a sprite without an image draws the whole white texture");
		check(word(d, 0, 48) == 0xff40e020 | 0, "its color is the record's bytes, red first");
		check(graphics.textures.get(d.textures[0]).width == 1, "a sprite without an image is drawn with a white texel");

		bar.anchorX = 0;
		bar.anchorY = 2;
		bar.transform.scale.set(2, 3, 1);
		draws = drawn();
		check(near(record(draws[0], 0, 4), 0) && near(record(draws[0], 0, 6), 4) && near(record(draws[0], 0, 5), -1.5) && near(record(draws[0], 0, 7), 0),
			"the anchor is clamped, and the sides are its size times the node's scale from the anchor");
		check(bar.anchorY == 1, "an anchor is clamped to 1");
		var bounds = bar.computeBounds();
		check(bounds != null
			&& near(bounds.maxX - bounds.minX, 2 * Math.sqrt(16 + 2.25)), "a sprite's bounds contain the sphere it reaches");

		// Culling: behind the camera and outside the view.
		bar.transform.position.set(0, 0, 5);
		draws = drawn();
		check(draws.length == 0, "a sprite behind the camera isn't drawn");
		bar.transform.position.set(40, 0, -10);
		draws = drawn();
		check(draws.length == 0, "a sprite outside the view isn't drawn");
		bar.transform.position.set(0, 0, -10);
		bar.visible = false;
		draws = drawn();
		check(draws.length == 0, "a sprite that isn't visible isn't drawn");
	}

	static function spriteImages():Void {
		var scene = started();
		var resources = app.resources;
		var wall = resources.loadImageData("wall.png");
		for (_ in 0...3)
			frame();
		var a = scene.world.root.add(new Sprite3d(wall));
		a.transform.position.set(0, 0, -8);
		a.setRegion(2, 0, 2, 1);
		var b = scene.world.root.add(new Sprite3d(wall));
		b.transform.position.set(1, 0, -6);
		var draws = drawn();
		check(draws.length == 1 && draws[0].instanceCount == 2, "sprites of one image next to each other are one draw");
		check(graphics.textures.get(draws[0].textures[0]).width == 4, "they are drawn with their image");
		check(near(record(draws[0], 0, 2), -8) && near(record(draws[0], 1, 2), -6), "the sprites are drawn back to front");
		check(near(record(draws[0], 0, 8), .5) && near(record(draws[0], 0, 9), 0) && near(record(draws[0], 0, 10), 1) && near(record(draws[0], 0, 11), .5),
			"a sprite's region is drawn");
		check(a.regionWidth == 2 && b.regionWidth == 4 && b.regionHeight == 2, "a region's size is the image's by default");

		// Between blended surfaces, by depth.
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var glass = material(0x80ffffff, Alpha);
		box(scene, mesh, glass, 0, 0, -12);
		box(scene, mesh, glass, 0, 0, -7);
		draws = drawn();
		var kinds = [for (d in draws) sprite(d) ? "sprite" : "part"].join(",");
		check(kinds == "part,sprite,part,sprite", 'sprites are drawn between the blended surfaces by depth ($kinds)');

		// An image that loads, then one that failed.
		decoder.hold = true;
		var late = resources.loadImageData("late.png");
		var c = scene.world.root.add(new Sprite3d(late));
		c.transform.position.set(0, 0, -3);
		draws = drawn();
		check(Lambda.fold(draws, (d, n) -> n + (sprite(d) ? d.instanceCount : 0), 0) == 2, "a sprite whose image loads isn't drawn");
		decoder.hold = false;
		var bad = resources.loadImageData("bad.png");
		for (_ in 0...3)
			frame();
		c.imageHandle = bad;
		draws = drawn();
		var last = draws[draws.length - 1];
		check(sprite(last) && word(last, 0, 48) == 0xffff00ff | 0, "a sprite whose image failed is drawn solid magenta");
		c.width = 2;
		draws = drawn();
		last = draws[draws.length - 1];
		check(sprite(last) && record(last, 0, 6) - record(last, 0, 4) == 2 && record(last, 0, 7) - record(last, 0, 5) == 1,
			"a sprite whose image failed is drawn at its width and height");
		c.dispose();
		check(c.imageHandle == ResourceHandle.none, "a disposed sprite ends its use of its image");
	}

	// Two applications drawn alternately, each with a sprite drawn with a material and a batch of quads drawn from its copy: each one's buffers are
	// created once and retained, and its renderer's lost-context hooks don't grow.
	static function twoApplications():Void {
		var apps = [], graphicses = [], systems = [];
		for (_ in 0...2) {
			var scene = started();
			var sprite = scene.world.root.add(new Sprite3d(null, 1, 1));
			sprite.transform.position.set(0, 0, -5);
			sprite.materialHandle = app.resources.createMaterial3d();
			var batch = scene.ui.add(new helix.gyre.UiImageBatch(app.resources.createImageData(helix.services.images.ImageData.filled(2, 2, 0xffffffff))));
			batch.quadCount = 4;
			apps.push(app);
			graphicses.push(graphics);
			systems.push(system);
		}
		function alternate(frames:Int):Void
			for (_ in 0...frames)
				for (k in 0...2) {
					app = apps[k];
					graphics = graphicses[k];
					system = systems[k];
					frame();
				}
		alternate(3);
		var buffers = [for (g in graphicses) Lambda.count(g.buffers)],
			restores = [for (a in apps) a.renderer.restores.length];
		alternate(10);
		var after = [for (g in graphicses) Lambda.count(g.buffers)],
			restoresAfter = [for (a in apps) a.renderer.restores.length];
		check(after.join(",") == buffers.join(","), 'each application\'s buffers are created once ($buffers, then $after)');
		check(restoresAfter.join(",") == restores.join(","), 'each renderer\'s lost-context hooks are added once ($restores, then $restoresAfter)');
	}

	// 300 sprites drawn with a material, each a region of its own, more squares than are retained: each square is created once, and
	// the frames after don't create a buffer.
	static function manyRegions():Void {
		var scene = started();
		var strip = app.resources.loadImageData("strip.png");
		for (_ in 0...4)
			frame();
		var shaded = app.resources.createMaterial3d();
		var sprites = [];
		for (i in 0...300) {
			var sprite = scene.world.root.add(new Sprite3d(strip, .1, .1));
			sprites.push(sprite);
			sprite.transform.position.set((i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
			sprite.setRegion(i, 0, 1, 1);
			sprite.materialHandle = shaded;
		}
		frame();
		var squares = app.renderer.installedSpriteMaterials.squares.length;
		var handles = @:privateAccess graphics.next;
		for (_ in 0...3)
			frame();
		check(squares == 300 && @:privateAccess graphics.next == handles,
			'a frame of 300 regions creates its squares once (${squares} squares, ${@:privateAccess graphics.next - handles} handles created after)');
		var buffers = Lambda.count(graphics.buffers);
		for (i in 150...300)
			sprites[i].visible = false;
		frame();
		frame();
		check(app.renderer.installedSpriteMaterials.squares.length == 150 && Lambda.count(graphics.buffers) == buffers - 300,
			"past the most retained, the squares a frame didn't draw are disposed");
	}

	static function main():Void {
		installation();
		twoApplications();
		manyRegions();
		backToFront();
		added();
		lights();
		sprites();
		spriteImages();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
