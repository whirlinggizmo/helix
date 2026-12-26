import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Decal3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.renderer.DecalCuts;
import helix.gyre.renderer.Decals;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.Program;
import helix.gyre.renderer.SceneWalk;
import helix.math.Quaternion;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;

/** Checks Gyre's decals over the platform's fakes and a stand-in GPU that records its passes and draws. At `Full`: the decals installed by the
	first `Decal3d`; its picture copied into each level of a layer of the array at the frame's start after its first, and drawn from then; the
	decal's place, tint, roughness, normal map and glow written into the draw of the part under it; two parts of one mesh with and without a
	decal drawn apart; the last 8 of more; a mask, a box that doesn't reach the part, a blended and an unlit material left out; the array
	created again for a picture past its layers and a larger one; and the pictures copied again after a lost context. At `Simple`: the
	triangles cut by the box, their places, texture coordinates and winding under a mirrored parent; retained until the decal or
	the part moves, and then cut again; a wall under a floor's decal and an animated model left out; the glow's second draw; and the
	buffer disposed with the decal, and cut again after a lost context. At `None`, without either. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class DecalTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75, and the skinning tests' model file.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model(false)));
		files.files.set("bad.png", Bytes.ofString("junk"));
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
			imageDecoder: new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera 5 units above the origin looking down.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Decals", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 5, .01);
		scene.world.camera.transform.lookAt(0, 0, 0);
		return scene;
	}

	static function picture(size:Int):ResourceHandle<ImageData>
		return app.resources.createImageData(ImageData.filled(size, size, 0xffffffff));

	// A lit floor 4 units wide at a place, of one mesh and one material for every floor.
	static var floorMesh:ResourceHandle<MeshData>;
	static var floorMaterial:ResourceHandle<Material3d>;

	static function floor(scene:LayeredScene, x:Float = 0):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(floorMesh, floorMaterial));
		model.transform.position.set(x, 0, 0);
		return model;
	}

	static function withFloor():LayeredScene {
		var scene = started();
		floorMesh = app.resources.createMeshData(MeshData.fromPlane(4, 4, 1, 1));
		floorMaterial = app.resources.createMaterial3d();
		return scene;
	}

	static function decal(scene:LayeredScene, handle:ResourceHandle<ImageData>, width:Float = 1, height:Float = 1, depth:Float = 1):Decal3d
		return scene.world.root.add(new Decal3d(handle, width, height, depth));

	// The next frame recorded.
	static function drawn():Void {
		graphics.forget();
		frame();
	}

	// The frame's draws of models' parts through a decaled program, and those through any other.
	static function laid(decaled:Bool):Array<Dynamic> {
		var program = decals().programs[0];
		return [
			for (d in graphics.draws)
				if (d.pipeline.indexed
					&& d.pipeline.depthTest == LessEqual
					&& (program != null && d.pipeline.shader == program.handle) == decaled) d
		];
	}

	// The frame's draws of cut triangles.
	static function cuts():Array<Dynamic> {
		var program = decals().cuts.program;
		return [
			for (d in graphics.draws)
				if (program != null && d.pipeline.shader == program.handle) d
		];
	}

	static function decals():Decals
		return app.renderer.installedDecals;

	// A float of a draw's uniform, by the uniform's name and the float's index.
	static function read(p:Program, draw:Dynamic, name:String, index:Int):Float {
		var place = p.placeOf(name);
		var blocks:Array<Null<Bytes>> = draw.uniforms;
		var block = blocks[place.blockSlot] != null
			&& p.uniforms[place.blockSlot] == place.bytes ? blocks[place.blockSlot] : blocks[4 + place.blockSlot];
		return block.getFloat(place.offset + index * 4);
	}

	static function value(draw:Dynamic, decal:Int, index:Int):Float
		return read(decals().programs[0], draw, "gyreDecals", decal * Decals.VALUES + index);

	static function count(draw:Dynamic):Int
		return Std.int(read(decals().programs[0], draw, "gyreDecalCount", 0));

	static function full():Void {
		var scene = withFloor();
		floor(scene);
		drawn();
		check(SceneWalk.collectDecal == null && ModelPass.layDecals == null, "the decals aren't installed before the first decal");
		var d = decal(scene, picture(8), 1, 2, .5);
		d.transform.position.set(.5, 0, -.25);
		d.tint = 0x80ff0000;
		check(SceneWalk.collectDecal != null && ModelPass.layDecals != null, "the first decal installs them");
		drawn();
		check(laid(true).length == 0 && laid(false).length == 1, "a decal whose picture isn't copied isn't drawn yet");
		drawn();
		var arrays = [
			for (line in graphics.log)
				if (StringTools.startsWith(line, "texture array")) line
		];
		check(arrays.length == 1
			&& StringTools.endsWith(arrays[0], "64 x 64 8 7"), 'an array of 8 layers of 64 texels, 7 levels ($arrays)');
		var passes = [
			for (line in graphics.log)
				if (StringTools.startsWith(line, "array ")) line.split(" ").slice(2).join(" ")
		];
		check(passes.join(",") == "0 0,0 1,0 2,0 3,0 4,0 5,0 6", 'the picture is copied into each level of the first layer ($passes)');
		var draws = laid(true);
		check(draws.length == 1 && laid(false).length == 0, "the floor is drawn once, with its decal");
		var draw = draws[0];
		check(count(draw) == 1, "the draw has one decal");
		var p = decals().programs[0];
		var bound:Array<Int> = draw.textures;
		check(bound[p.decalSlot] == decals().pictures.texture, "and its pictures' array");
		// The box's own corner, half its size from its middle, is .5 along each axis there.
		for (axis in 0...3) {
			var at = value(draw, 0, axis * 4) * 1
				+ value(draw, 0, axis * 4 + 1) * .25
				+ value(draw, 0, axis * 4 + 2) * .75
				+ value(draw, 0, axis * 4 + 3);
			check(near(at, .5), 'the corner is at .5 along axis $axis of the box ($at)');
		}
		check(value(draw, 0, 12) == 0 && value(draw, 0, 13) == -1 && value(draw, 0, 14) == -1, "the first layer, without a normal map or a roughness");
		check(value(draw, 0, 16) == 1 && value(draw, 0, 17) == 0 && near(value(draw, 0, 19), 128 / 255), "its tint, linear, and its alpha");
		check(value(draw, 0, 20) == 0, "without a glow");
		d.roughness = 3;
		check(d.roughness == 1, "a roughness is clamped");
		d.normalTextureHandle = picture(64);
		d.emissive = 0xff00ff00;
		drawn();
		drawn();
		draw = laid(true)[0];
		check(value(draw, 0, 13) == 1 && value(draw, 0, 14) == 1 && value(draw, 0, 21) == 1, "its normal map's layer, its roughness and its glow");
		d.roughness = null;
		d.tint = 0;
		drawn();
		check(laid(true).length == 0, "a decal faded out isn't drawn");
		d.tint = -1;
		d.visible = false;
		drawn();
		check(laid(true).length == 0, "a decal that isn't visible isn't drawn");
	}

	static function sets():Void {
		var scene = withFloor();
		var first = floor(scene);
		floor(scene, 4);
		var handle = picture(64);
		var d = decal(scene, handle);
		drawn();
		drawn();
		check(laid(true).length == 1 && laid(false).length == 1 && laid(true)[0].instanceCount == 1, "the floor with a decal is drawn apart");
		d.transform.position.set(2, 0, 0);
		drawn();
		check(laid(true).length == 1 && laid(true)[0].instanceCount == 2, "two floors under the same decal are one draw");
		d.transform.position.set(0, 2, 0);
		drawn();
		check(laid(true).length == 0, "a box over the floor doesn't reach it");
		d.transform.position.set(0, 0, 0);
		d.decalMask = ~1;
		drawn();
		check(laid(true).length == 0, "a decal leaves out a model its mask doesn't include");
		d.decalMask = 2;
		first.decalLayers = 3;
		drawn();
		check(laid(true).length == 1, "and is laid on one it includes");
		d.decalMask = -1;
		var material = app.resources.createMaterial3d();
		first.materialHandle = material;
		material.resource.lit = false;
		drawn();
		check(laid(true).length == 0, "an unlit material doesn't show a decal");
		material.resource.lit = true;
		drawn();
		check(laid(true).length == 1, "a lit one does");
		material.resource.blend = Alpha;
		drawn();
		check(laid(true).length == 0, "a blended one doesn't");
		first.materialHandle = ResourceHandle.none;
		d.dispose();
		for (i in 0...10)
			decal(scene, handle).tint = 0xff000000 | i;
		drawn();
		var draw = laid(true)[0];
		check(count(draw) == Decals.MOST, 'a part has 8 decals at most (${count(draw)})');
		check(near(value(draw, 0, 18), ModelPass.linear(2))
			&& near(value(draw, 7, 18), ModelPass.linear(9)), "the last 8, in the tree's order");
		app.graphicsSettings.decalQuality = None;
		drawn();
		check(laid(true).length == 0 && cuts().length == 0, "at None, decals aren't drawn");
	}

	static function pictures():Void {
		var scene = withFloor();
		floor(scene);
		var handles = [for (_ in 0...8) picture(64)];
		var laidFirst = [for (handle in handles) decal(scene, handle)][0];
		drawn();
		drawn();
		var own = decals().pictures;
		check(own.layerCount == 8 && own.size == 64, "8 pictures fit the first array");
		var before = own.texture;
		var ninth = decal(scene, picture(100));
		drawn();
		drawn();
		check(own.layerCount == 16 && own.size == 128 && own.texture != before, 'a ninth, larger one creates it again (${own.layerCount}, ${own.size})');
		check(!graphics.textures.exists(before), "the earlier array disposed");
		check(own.copied.indexOf(false) < 0, "and every picture copied again");
		check(count(laid(true)[0]) == 8, "its decals are drawn that frame");
		ninth.dispose();
		var released = own.handles.length;
		app.resources.release(handles[0]);
		laidFirst.dispose();
		drawn();
		check(own.handles[0] == null, "a released picture frees its layer");
		decal(scene, picture(64));
		drawn();
		check(own.handles.length == released && own.handles[0] != null, "which the next picture is assigned");
		drawn();
		graphics.loseContext();
		app.renderer.restored();
		drawn();
		check([for (line in graphics.log) if (StringTools.startsWith(line, "array ")) line].length > 0, "after a lost context, the pictures are copied again");
		check(laid(true).length == 1, "and the decals drawn that frame");
	}

	// The corners of a frame's first cut: x, y, z, u, v and the cover of each.
	static function corners(draw:Dynamic):Array<Array<Float>> {
		var bytes:Bytes = draw.vertices;
		return [
			for (i in 0...draw.count) [for (k in 0...6) bytes.getFloat(i * DecalCuts.VERTEX_BYTES + k * 4)]
		];
	}

	// The area of a cut's triangles seen from above.
	static function area(of:Array<Array<Float>>):Float {
		var sum = 0.;
		for (t in 0...Std.int(of.length / 3)) {
			var a = of[t * 3], b = of[t * 3 + 1], c = of[t * 3 + 2];
			sum += Math.abs((b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])) / 2;
		}
		return sum;
	}

	static function simple():Void {
		var scene = withFloor();
		app.graphicsSettings.decalQuality = Simple;
		var under = floor(scene);
		var d = decal(scene, picture(8), 1, 2);
		d.transform.position.set(.5, 0, 0);
		drawn();
		check(laid(true).length == 0, "at Simple, the floor is drawn as without decals");
		check(decals().pictures.texture == 0, "and an array isn't created");
		var draws = cuts();
		check(draws.length == 1 && !draws[0].pipeline.depthWrite, "and the decal over it, without writing the depth");
		var cut = corners(draws[0]);
		check(near(area(cut), 2), 'as large as its box (${area(cut)})');
		for (c in cut) {
			check(near(c[1], 0) && c[0] > -.0001 && c[0] < 1.0001 && Math.abs(c[2]) < 1.0001, 'each corner on the floor in the box ($c)');
			check(near(c[3], c[0]) && near(c[4], c[2] / 2 + .5), 'its texture coordinates across and down the picture ($c)');
			check(c[5] == 1, "whole on what faces it");
		}
		drawn();
		check(graphics.uploaded.indexOf(d.cut.buffer) < 0 && cuts().length == 1, "it isn't cut again until one of them moves");
		var before = d.cut.buffer;
		d.width = 2;
		drawn();
		check(d.cut.buffer != before && near(area(corners(cuts()[0])), 4), "it is cut again as its size changes");
		drawn();
		check(!graphics.buffers.exists(before), "the buffer before disposed at the next frame");
		under.transform.position.set(0, .1, 0);
		drawn();
		check(near(corners(cuts()[0])[0][1], .1), "and as the floor moves");
		d.transform.position.set(2, 0, 0);
		drawn();
		check(near(area(corners(cuts()[0])), 2), "it ends where the floor does");
		// Beside the floor's diagonal, where a triangle is near the box and isn't in it, and across it.
		d.width = d.height = .5;
		for (x in -3...4)
			for (z in -3...4) {
				d.transform.position.set(x * .5, 0, z * .5);
				Quaternion.fromAxisAngle(0, 1, 0, x + z * .3, d.transform.rotation);
				drawn();
				check(cuts().length == 1 && near(area(corners(cuts()[0])), .25), 'a turned decal at ${x * .5}, ${z * .5} is whole');
			}
		d.width = d.height = 2;
		d.transform.rotation.set(0, 0, 0, 1);
		d.transform.position.set(0, 0, 0);
		d.emissive = 0xff102030;
		drawn();
		check(cuts().length == 2
			&& near(read(decals().cuts.program, cuts()[1], "decalColor", 3), 1), "a glow is a second draw, which adds");
		d.emissive = 0xff000000;
		graphics.loseContext();
		app.renderer.restored();
		drawn();
		check(cuts().length == 1 && near(area(corners(cuts()[0])), 4), "after a lost context, it is cut again");
		var last = d.cut.buffer;
		d.dispose();
		drawn();
		check(cuts().length == 0 && !graphics.buffers.exists(last), "a disposed decal's buffer is disposed");
	}

	static function surfaces():Void {
		var scene = withFloor();
		app.graphicsSettings.decalQuality = Simple;
		var wall = floor(scene);
		Quaternion.fromAxisAngle(1, 0, 0, Math.PI / 2, wall.transform.rotation);
		var d = decal(scene, picture(8));
		drawn();
		check(cuts().length == 0, "a decal on a floor isn't laid on a wall");
		Quaternion.fromAxisAngle(1, 0, 0, Math.PI, wall.transform.rotation);
		drawn();
		check(cuts().length == 0, "a surface that faces away doesn't have one");
		Quaternion.fromAxisAngle(1, 0, 0, Math.PI / 3, wall.transform.rotation);
		drawn();
		var cover = corners(cuts()[0])[0][5];
		check(cover > 0 && cover < 1, 'it is faded on a steep one ($cover)');
		wall.transform.rotation.set(0, 0, 0, 1);
		wall.transform.scale.set(-1, 1, 1);
		drawn();
		check(cuts().length == 1 && corners(cuts()[0])[0][5] == 1, "a mirrored floor faces up as its mesh does");
		wall.dispose();
		var warden = scene.world.root.add(new Model3d(app.resources.loadModelData("warden.gltf")));
		for (_ in 0...6)
			frame();
		check(warden.skeleton != null, "the skinned model is ready");
		d.width = d.height = d.depth = 10;
		drawn();
		check(graphics.draws.length > 0 && cuts().length == 0, "an animated model isn't cut");
		app.graphicsSettings.decalQuality = Full;
		drawn();
		drawn();
		var skinned = decals().programs[1];
		check(skinned != null && [for (draw in graphics.draws) if (draw.pipeline.shader == skinned.handle) draw].length > 0,
			"and has decals at Full, through the skinned program");
	}

	static function main():Void {
		full();
		sets();
		pictures();
		simple();
		surfaces();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
