import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.LightVolume3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.PointLight3d;
import helix.gyre.SpotLight3d;
import helix.gyre.renderer.LightVolumes;
import helix.gyre.renderer.Program;
import helix.services.assets.FileSystemSource;

/** Checks the light volumes (`LightVolume3d`) over the platform's fakes and a stand-in GPU that records its draws: a size and a volume without
	a layer refused; a bake done over the frames after its call, the lights live until then; a cell's light and its direction as a live light's at that
	place, a cell behind a box dark, and a cell inside the box filled from those beside it; a spot light's cone; a surface inside drawn through a program that reads the
	cells, a surface shader's too, with the baked lights left out of the light table; the live ones still in it; a surface or lit particles outside lit by the
	baked lights, last in the table; a light with a mask not baked; a light moved lighting the box as before; the lights live again while the
	volume isn't visible and once it is disposed; and a second bake in place of the first. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class LightVolumeTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-3):Bool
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
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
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

	static function started():LayeredScene {
		Application.createPlatform = fakes;
		app = new Application({
			title: "Volumes",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		var scene = new LayeredScene();
		app.start(scene);
		for (_ in 0...4)
			frame();
		scene.world.camera.transform.position.set(0, 0, 20);
		return scene;
	}

	// The lit models' draws of the next frame: their vertices contain their normals.
	static function drawn():Array<Dynamic> {
		graphics.forget();
		frame();
		return [
			for (d in graphics.draws)
				if (d.pipeline.depthTest == LessEqual && d.pipeline.buffers[0].attributes.length >= 4) d
		];
	}

	static function box(scene:LayeredScene, x:Float, y:Float, z:Float):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		model.transform.position.set(x, y, z);
		return model;
	}

	static function lamp(scene:LayeredScene, x:Float, y:Float, z:Float, baked:Bool):PointLight3d {
		var light = scene.world.root.add(new PointLight3d());
		light.transform.position.set(x, y, z);
		light.baked = baked;
		return light;
	}

	// The program of a draw that reads a light volume, or null.
	static function volumeProgram(draw:Dynamic):Null<Program>
		return Lambda.find(LightVolumes.programs, p -> p != null && p.handle == draw.pipeline.shader);

	// The program a draw of a lit part was drawn through.
	static function programOf(draw:Dynamic):Program {
		var found = volumeProgram(draw);
		return found != null ? found : LightReadings.litOf(draw, app.renderer.installedModelPass);
	}

	static function lights(draw:Dynamic):Array<LightReadings.TableLight>
		return LightReadings.all(draw, programOf(draw));

	// Frames played until a volume's bake is done.
	static function wait(volume:LightVolume3d):Void {
		for (_ in 0...10000) {
			if (volume.baking == null)
				return;
			frame();
		}
		throw "the bake isn't done after 10000 frames";
	}

	// A half float's value.
	static function half(bits:Int):Float {
		var exponent = (bits >> 10) & 31, fraction = bits & 1023;
		var size = exponent == 0 ? fraction * Math.pow(2, -24) : (1 + fraction / 1024) * Math.pow(2, exponent - 15);
		return bits & 0x8000 != 0 ? -size : size;
	}

	// The six sums of the cell a place is in: its light, then its directions.
	static function cell(volume:LightVolume3d, x:Float, y:Float, z:Float):Array<Float> {
		var b = volume.done;
		var i = Std.int((x - b.lowX) / volume.cellSize),
			j = Std.int((y - b.lowY) / volume.cellSize),
			k = Std.int((z - b.lowZ) / volume.cellSize);
		var at = ((Std.int(j / b.tiles) * volume.deep + k) * b.width + j % b.tiles * volume.across + i) * 8;
		var half = Std.int(b.texels.length / 2);
		return [
			for (n in 0...6)
				LightVolumeTests.half(b.texels.getUInt16(n < 3 ? at + n * 2 : at + half + (n - 3) * 2))
		];
	}

	static function refusals():Void {
		check(refused(() -> new LightVolume3d(0, 1, 1)), "a size of 0 is refused");
		check(refused(() -> new LightVolume3d(1, 1, 1, 0)), "a cell of 0 is refused");
		check(refused(() -> new LightVolume3d(129, 1, 1)), "more than 256 cells along a side are refused");
		check(refused(() -> new LightVolume3d(4, 4, 4).bake()), "a bake of a volume without a layer is refused");
		check(!new PointLight3d().baked, "a light isn't baked by default");
	}

	static function values():Void {
		var scene = started();
		box(scene, 0, 0, 0);
		var light = lamp(scene, 0, 3, 0, true);
		light.color = 0xffff0000;
		light.intensity = 4;
		var volume = scene.world.root.add(new LightVolume3d(8, 8, 8));
		var done = 0;
		volume.bake(() -> done++);
		check(done == 0 && volume.baking != null, "a bake isn't done as it is called");
		light.intensity = 1;
		light.transform.position.x = 100;
		wait(volume);
		check(done == 1, "completed is called once");
		// A cell in the open, at its middle, lit as a live light would light a surface facing it.
		var dx = -2.25, dy = 2.75, dz = -.25;
		var d2 = dx * dx + dy * dy + dz * dz, d = Math.sqrt(d2);
		var fade = 1 - Math.pow(d2 / 100, 2);
		var expected = 4 * fade * fade / d2;
		var c = cell(volume, 2.25, .25, .25);
		check(near(c[0], expected) && c[1] == 0 && c[2] == 0, 'the light of a cell is the light as it was at the call: ${c[0]}, not $expected');
		check(near(c[3], dx / d * expected) && near(c[4], dy / d * expected) && near(c[5], dz / d * expected), "its direction is toward the light");
		check(cell(volume, .25, -.75, .25)[0] == 0, "a cell behind the box isn't lit");
		check(cell(volume, .25, .25, .25)[0] > 0, "a cell inside the box is filled from those beside it");
	}

	static function cone():Void {
		var scene = started();
		var spot = scene.world.root.add(new SpotLight3d());
		spot.transform.position.set(0, 3, 0);
		spot.baked = true;
		var volume = scene.world.root.add(new LightVolume3d(8, 8, 8));
		volume.bake();
		wait(volume);
		check(cell(volume, .25, 0, .25)[0] > 0 && cell(volume, 3.75, 2, .25)[0] == 0, "a spot light is baked within its cone alone");
	}

	static function drawing():Void {
		var scene = started();
		box(scene, 0, 0, 0);
		var baked = lamp(scene, 0, 3, 0, true);
		baked.castsShadows = true;
		lamp(scene, 2, 3, 0, false).intensity = .5;
		var masked = lamp(scene, 1, 3, 0, true);
		masked.lightMask = ~2;
		var volume = scene.world.root.add(new LightVolume3d(8, 8, 8));
		var draws = drawn();
		check(lights(draws[0]).length == 3 && volumeProgram(draws[0]) == null, "before a bake, every light is live");
		volume.bake();
		draws = drawn();
		wait(volume);
		draws = drawn();
		check(draws.length == 1 && volumeProgram(draws[0]) != null, "a surface inside is drawn through a program that reads the cells");
		check(lights(draws[0]).length == 2, "the baked light is left out of the table, and the live one and the one with a mask are in it");
		var p = volumeProgram(draws[0]);
		check(near(LightReadings.uniform(draws[0], p, "lightVolumeCorner"), -4)
			&& near(LightReadings.uniform(draws[0], p, "lightVolumeCorner", 3), 2)
			&& near(LightReadings.uniform(draws[0], p, "lightVolumeCells", 1), 16),
			"the box and its cells are written");
		check(draws[0].textures[p.volumeSlot] == volume.texture && volume.texture > 0, "the cells are bound");

		// A second model outside the box: it is lit by the baked light, last in the table.
		var other = box(scene, -6, 0, 0);
		draws = drawn();
		var within = Lambda.find(draws, d -> volumeProgram(d) != null),
			without = Lambda.find(draws, d -> volumeProgram(d) == null);
		check(draws.length == 2 && within != null && without != null, "a surface outside is drawn through its own program");
		check(lights(without).length == 3, "the baked light is in the table for a surface outside");
		check(near(LightReadings.uniform(within, volumeProgram(within), "lightVolumeLights", 1), 2), "it is last, where the surface inside passes over it");
		check(lights(within)[2].caster == 0, "it doesn't cast shadows");
		// One partly inside is drawn in the volume, with the baked light in the table for the rest of it.
		other.transform.position.x = -4;
		draws = drawn();
		check(Lambda.count(draws, d -> volumeProgram(d) != null) >= 1 && lights(draws[0]).length == 3,
			"a surface partly outside has the baked light in the table");
		other.dispose();

		// Lit particles outside.
		var smoke = scene.world.root.add(new ParticleEmitter3d(16));
		smoke.lit = true;
		smoke.transform.position.set(-6, 0, 0);
		check(lights(drawn()[0]).length == 3, "lit particles outside have the baked light in the table");
		smoke.transform.position.set(0, 0, 0);
		check(lights(drawn()[0]).length == 2, "lit particles inside read the cells");
		smoke.dispose();

		volume.visible = false;
		draws = drawn();
		check(volumeProgram(draws[0]) == null && lights(draws[0]).length == 3, "while the volume isn't visible, its lights are live");
		volume.visible = true;
		check(volumeProgram(drawn()[0]) != null, "and baked again once it is");
		var texture = volume.texture;
		volume.dispose();
		draws = drawn();
		check(volumeProgram(draws[0]) == null && lights(draws[0]).length == 3, "once the volume is disposed, its lights are live");
		drawn();
		check(!graphics.textures.exists(texture), "its texture is disposed");
	}

	static function surfaces():Void {
		var scene = started();
		var model = box(scene, 0, 0, 0);
		model.meshes[0].materialHandle.resource.shaderHandle = app.resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
		lamp(scene, 0, 3, 0, true);
		var volume = scene.world.root.add(new LightVolume3d(8, 8, 8));
		volume.bake();
		wait(volume);
		var draws = drawn();
		check(draws.length == 1 && draws[0].textures.indexOf(volume.texture) >= 0, "a surface shader's part reads the cells");
	}

	static function again():Void {
		var scene = started();
		var light = lamp(scene, 0, 3, 0, true);
		var volume = scene.world.root.add(new LightVolume3d(8, 8, 8));
		var calls = [];
		volume.bake(() -> calls.push(1));
		volume.bake(() -> calls.push(2));
		wait(volume);
		check(calls.join(",") == "2", "a bake called again before it is done replaces the first");
		var first = cell(volume, 2.25, .25, .25)[0];
		light.intensity = 2;
		volume.bake();
		check(volume.done != null, "the last bake lights the box until the next is done");
		wait(volume);
		check(near(cell(volume, 2.25, .25, .25)[0], first * 2)
			&& light.volumes.length == 1, "the next bake has the lights as they are then");
		volume.bake(() -> calls.push(3));
		volume.dispose();
		for (_ in 0...3)
			frame();
		check(calls.length == 1 && light.volumes.length == 0, "a volume disposed doesn't finish its bake");
	}

	static function main():Void {
		refusals();
		values();
		cone();
		drawing();
		surfaces();
		again();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
