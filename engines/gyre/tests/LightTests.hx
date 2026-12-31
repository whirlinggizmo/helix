import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ModelParts;
import helix.gyre.PointLight3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.SceneWalk;
import helix.math.Vector3;
import helix.services.assets.FileSystemSource;

/** A scene whose code is provided by the test: its fixed steps, each called with the scene. */
class LightScene extends LayeredScene {
	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:LightScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);
}

/** Checks Gyre's lighting (RENDERER.md step 5) over the platform's fakes and a stand-in GPU that records its draws: the lights'
	collection installed by the first light; the lights' defaults and clamps; a lit material drawn through the lit program and an unlit
	one through the unlit program; the default sun and its ambient in a scene without any light, and the scene's own lights alone in a
	scene with a light; a directional light's direction and color in linear
	light; every light that reaches a point in the cell's list there, for lights of each kind around a turned camera, and the brightest alone under a limit; the cells above and below everything lit left out; the lights with a
	specular intensity listed first; the hemisphere lights summed; a run many lights reach drawn once; a light that isn't visible left out; a light
	disposed, which doesn't light any more; a light moved in fixed steps lighting from its drawn place; and a file's linear factors encoded to sRGB. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class LightTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-5):Bool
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

	// The fakes an application is constructed over: a window 100 by 75 at a pixel ratio of 1.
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

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started(scene:LightScene):Void {
		Application.createPlatform = fakes;
		app = new Application({
			title: "Lights",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
	}

	// The models' draws of the next frame.
	static function drawn():Array<Dynamic> {
		graphics.forget();
		frame();
		return [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
	}

	// Whether a draw is through the lit program: its vertices contain their normals.
	static function lit(draw:Dynamic):Bool
		return draw.pipeline.buffers[0].attributes.length == 4;

	// A component of a lit draw's uniform.
	static function uniform(draw:Dynamic, name:String, component = 0):Float
		return LightReadings.uniform(draw, app.renderer.installedModelPass.litProgram, name, component);

	// The lights of a lit draw's table.
	static function lights(draw:Dynamic):Array<LightReadings.TableLight>
		return LightReadings.all(draw, app.renderer.installedModelPass.litProgram);

	// How many of a lit draw's lights may light a point.
	static function listed(draw:Dynamic, x:Float, y:Float, z:Float):Array<Int>
		return LightReadings.listed(draw, app.renderer.installedModelPass.litProgram, x, y, z);

	// An sRGB channel's value in linear light.
	static function linear(channel:Int):Float {
		var c = channel / 255;
		return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
	}

	// Whether a lit draw's hemisphere is the default ambient: a gray sky of 0.1 and a gray ground of 0.05, in linear light.
	static function ambient(draw:Dynamic):Bool {
		for (c in 0...3)
			if (!near(uniform(draw, "skyLight", c), .1) || !near(uniform(draw, "groundLight", c), .05))
				return false;
		return true;
	}

	// Whether a lit draw's hemisphere is dark.
	static function dark(draw:Dynamic):Bool
		return near(uniform(draw, "skyLight", 0), 0) && near(uniform(draw, "groundLight", 0), 0);

	// A lit box in front of the camera, at a place.
	static function box(scene:LayeredScene, x:Float, y:Float, z:Float):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		model.transform.position.set(x, y, z);
		return model;
	}

	static function defaultSun():Void {
		var scene = new LightScene();
		started(scene);
		var model = box(scene, 0, 0, -5);
		check(SceneWalk.collectLight == null && ModelPass.writeLights == null, "the lights' collection isn't installed before a light");
		var draws = drawn();
		check(draws.length == 1 && lit(draws[0]), "a lit material is drawn through the lit program");
		check(lights(draws[0]).length == 1 && near(lights(draws[0])[0].kind, 0), "without a light, one directional light lights the draw");
		var dx = lights(draws[0])[0].dx,
			dy = lights(draws[0])[0].dy,
			dz = lights(draws[0])[0].dz;
		check(dy < 0 && dz < 0 && dx < 0 && near(dx * dx + dy * dy + dz * dz, 1),
			'the default sun shines from above, behind and right of the camera ($dx, $dy, $dz)');
		check(near(lights(draws[0])[0].red, 1), "the default sun is white");
		check(ambient(draws[0]), "the default sun is written with a dim gray ambient: a sky of 0.1 and a ground of 0.05 in linear light");
		check(near(uniform(draws[0], "cameraPosition", 2), 0), "the camera's position is written");
		model.meshes[0].materialHandle.resource.lit = false;
		draws = drawn();
		check(draws.length == 1 && !lit(draws[0]), "an unlit material is drawn through the unlit program");
	}

	static function defaults():Void {
		var sun = new DirectionalLight3d();
		check(SceneWalk.collectLight != null && ModelPass.writeLights != null, "the first light installs the lights' collection");
		var down = sun.computeWorldDirection(0, 0, -1);
		check(near(down.x, 0) && near(down.y, -1) && near(down.z, 0), "a directional light points down");
		check(sun.color == 0xffffffff && sun.intensity == 1 && !sun.castsShadows && sun.shadowDistance == 30, "a directional light's defaults");
		check(sun.specularIntensity == 1, "a light's specular intensity is 1");
		sun.specularIntensity = -1;
		check(sun.specularIntensity == 0, "it is clamped to 0 or more");
		sun.intensity = -2;
		check(sun.intensity == 0, "the intensity is clamped to 0 or more");
		sun.shadowDistance = -1;
		check(sun.shadowDistance == .01, "the shadows' width is clamped to 0.01 or more");
		check(SceneWalk.castShadows == null, "a light that doesn't cast shadows doesn't install them");
		var lamp = new PointLight3d();
		check(lamp.range == 10, "a point light reaches 10 units");
		lamp.range = -1;
		check(lamp.range > 0, "a range is clamped to more than 0");
		var spot = new SpotLight3d();
		var spotDown = spot.computeWorldDirection(0, 0, -1);
		check(near(spot.innerAngle, Math.PI / 6) && near(spot.outerAngle, Math.PI / 4) && near(spotDown.y, -1), "a spot light's cone and direction");
		spot.innerAngle = 1;
		check(near(spot.innerAngle, Math.PI / 4), "the inner angle is clamped to the outer");
		spot.outerAngle = 3;
		check(spot.outerAngle < Math.PI / 2 && spot.outerAngle > 1.5, "the outer angle is clamped to just under a quarter turn");
		spot.outerAngle = .2;
		check(near(spot.innerAngle, .2), "a narrower outer angle narrows the inner");
		var sky = new HemisphereLight();
		check(near(sky.intensity, .3) && sky.skyColor != sky.groundColor, "a hemisphere light's defaults");
	}

	static function directional():Void {
		var scene = new LightScene();
		started(scene);
		box(scene, 0, 0, -5);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -1, 0);
		sun.color = 0xff808080;
		sun.intensity = 2;
		var draws = drawn();
		check(draws.length == 1 && lights(draws[0]).length == 1, "a directional light lights the draw");
		var s = Math.sqrt(.5);
		check(near(lights(draws[0])[0].dx, s) && near(lights(draws[0])[0].dy, -s) && near(lights(draws[0])[0].kind, 0),
			"the light shines along its node's forward direction");
		check(near(lights(draws[0])[0].green, linear(0x80) * 2), "its color is written in linear light times its intensity");
		check(dark(draws[0]), "a scene with a light of its own isn't lit by the default ambient");
		sun.intensity = 0;
		draws = drawn();
		check(lights(draws[0]).length == 0, "a light at intensity 0 darkens the scene: it doesn't light, and the default sun doesn't either");
		check(dark(draws[0]), "a light at intensity 0 darkens the scene: the default ambient doesn't light it");
		sun.intensity = 2;
		sun.visible = false;
		draws = drawn();
		check(lights(draws[0]).length == 1 && near(lights(draws[0])[0].red, 1),
			"a light that isn't visible doesn't light, and the default sun lights the scene without a visible light");
		check(ambient(draws[0]), "the default ambient lights the scene without a visible light");
		sun.visible = true;
		sun.dispose();
		draws = drawn();
		check(lights(draws[0]).length == 1 && near(lights(draws[0])[0].red, 1), "a disposed light doesn't light, and the default sun returns");
		check(ambient(draws[0]), "the default ambient returns with the default sun");
		// A hemisphere light alone: the scene's own light, which replaces the default sun and its ambient.
		var sky = scene.world.root.add(new HemisphereLight());
		sky.skyColor = 0xff808080;
		sky.groundColor = 0xff000000;
		sky.intensity = 1;
		draws = drawn();
		check(lights(draws[0]).length == 0
			&& near(uniform(draws[0], "skyLight", 0), linear(0x80))
			&& near(uniform(draws[0], "groundLight", 0), 0),
			"a hemisphere light alone replaces the default sun and its ambient");
		sky.intensity = 0;
		draws = drawn();
		check(lights(draws[0]).length == 0 && dark(draws[0]), "a hemisphere light at intensity 0 darkens the scene");
		sky.dispose();
		draws = drawn();
		check(lights(draws[0]).length == 1 && ambient(draws[0]), "the default sun and its ambient return after the hemisphere light");
	}

	static function table():Void {
		var scene = new LightScene();
		started(scene);
		box(scene, 0, 0, -5);
		// Ten lamps at growing distances along x: every one lights the box's middle, which is in reach of all.
		for (i in 0...10) {
			var lamp = scene.world.root.add(new PointLight3d());
			lamp.transform.position.set(1 + i, 0, -5);
			lamp.range = 20;
			lamp.specularIntensity = i % 2;
		}
		var draws = drawn();
		check(lights(draws[0]).length == 10
			&& listed(draws[0], 0, 0, -4.5).length == 10, "a surface is lit by every light that reaches it");
		var first = lights(draws[0])[0];
		check(first.kind == 1 && near(first.range, 20) && near(first.x, 2) && near(first.specular, 1), "a point light's kind, range and place are written");
		check([for (l in lights(draws[0])) l.specular].join(",") == "1,1,1,1,1,0,0,0,0,0",
			"the lights with a specular intensity are first among the point lights");
		var list = listed(draws[0], 0, 0, -4.5);
		check([for (i in 1...list.length) if (list[i] < list[i - 1]) i].length == 0, "a list is in the lights' order");

		// Out of range, and outside a cone.
		var far = new LightScene();
		started(far);
		box(far, 0, 0, -5);
		var lamp = far.world.root.add(new PointLight3d());
		lamp.transform.position.set(5, 0, -5);
		lamp.range = 1;
		var spot = far.world.root.add(new SpotLight3d());
		spot.transform.position.set(0, 1.5, -5);
		spot.transform.lookAt(0, 10, -5);
		draws = drawn();
		check(listed(draws[0], 0, -.5, -5).length == 0, "a point light past its range and a spot light facing away aren't listed at the box");
		spot.transform.lookAt(0, 0, -5);
		draws = drawn();
		check(listed(draws[0], 0, -.5, -5).length == 1 && lights(draws[0])[0].kind == 2, "a spot light facing the box is");
		check(near(lights(draws[0])[0].inner, Math.cos(Math.PI / 6)) && near(lights(draws[0])[0].outer, Math.cos(Math.PI / 4)),
			"a spot light's cone is written as cosines");
		lamp.color = 0xff000000;
		spot.intensity = 0;
		draws = drawn();
		check(lights(draws[0]).length == 0 && dark(draws[0]), "a black light and one at an intensity of 0 aren't written, and the default sun doesn't light");
		var sky = far.world.root.add(new HemisphereLight());
		sky.skyColor = 0xffffffff;
		sky.groundColor = 0xff000000;
		sky.intensity = .5;
		var other = far.world.root.add(new HemisphereLight());
		other.skyColor = 0xff808080;
		other.intensity = 1;
		draws = drawn();
		check(near(uniform(draws[0], "skyLight"), .5 + linear(0x80)) && near(uniform(draws[0], "groundLight"), linear(0x4b)),
			"the hemisphere lights are summed");
	}

	// A pseudorandom number from 0 to 1, the same sequence at every run.
	static var seed = 1;

	static function next():Float {
		seed = (seed * 16807) % 2147483647;
		return (seed & 0xffffff) / 0x1000000;
	}

	static function cells():Void {
		var scene = new LightScene();
		started(scene);
		var camera = scene.world.camera;
		camera.transform.position.set(4, 9, 12);
		camera.transform.lookAt(-1, 0, -3);
		// A box in view as tall as the places checked, so a draw reads the table, and the rows of cells they are in are listed.
		box(scene, 0, 5, 0).transform.scale.set(1, 14, 1);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.intensity = .1;
		for (i in 0...120) {
			var x = next() * 50 - 25,
				y = next() * 5,
				z = next() * 60 - 40,
				range = .5 + next() * 8;
			if (i % 3 == 0) {
				var spot = scene.world.root.add(new SpotLight3d());
				spot.transform.position.set(x, y, z);
				spot.transform.lookAt(x + next() - .5, y + next() - .5, z + next() - .5);
				spot.range = range;
				spot.outerAngle = .1 + next() * 1.45;
			} else {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(x, y, z);
				lamp.range = range;
				lamp.specularIntensity = i % 2;
			}
		}
		var draw = drawn()[0];
		var all = lights(draw);
		check(all.length == 121 && all[0].kind == 0, "the directional light is first in the table");
		var view = camera.drawnViewProjection;
		var points = 0, reached = 0, inLists = 0;
		while (points < 4000) {
			var x = next() * 60 - 30,
				y = next() * 14 - 2,
				z = next() * 70 - 50;
			var w = view.m3 * x + view.m7 * y + view.m11 * z + view.m15;
			if (w <= camera.near
				|| Math.abs(view.m0 * x + view.m4 * y + view.m8 * z + view.m12) > w
				|| Math.abs(view.m1 * x + view.m5 * y + view.m9 * z + view.m13) > w)
				continue;
			points++;
			var list = listed(draw, x, y, z);
			inLists += list.length;
			check(list[0] == 0, "the directional light lights every point");
			for (i in 1...all.length) {
				var l = all[i];
				var dx = x - l.x, dy = y - l.y, dz = z - l.z;
				var d = Math.sqrt(dx * dx + dy * dy + dz * dz);
				// A thousandth inside its edge, where rounding doesn't matter: the light is all but 0 there.
				if (d >= l.range * .999 || l.kind == 2 && (dx * l.dx + dy * l.dy + dz * l.dz) / d <= l.outer + .001)
					continue;
				reached++;
				check(list.indexOf(i) > 0, 'light $i reaches ($x, $y, $z), and is in its list');
			}
		}
		check(reached > 2000, 'the points are reached by lights ($reached)');
		check(inLists / points < 121 / 6, 'a list is a small part of the lights (${inLists / points} of 121 on average)');
	}

	// A cell many lights reach, limited to its brightest: checked at a box that 12 lamps of different intensities light.
	static function limits():Void {
		var scene = new LightScene();
		started(scene);
		box(scene, 0, 0, -10);
		scene.world.root.add(new DirectionalLight3d());
		var lamps = [
			for (i in 0...12) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(0, 3, -10);
				lamp.range = 8;
				// The brightest in the middle of the tree's order: 2, 4 ... 12, 11, 9 ... 1.
				lamp.intensity = i < 6 ? (i + 1) * 2 : (12 - i) * 2 - 1;
				lamp;
			}
		];
		// A spot light that doesn't reach the box, which the table has before the lamps.
		var far = scene.world.root.add(new SpotLight3d());
		far.transform.position.set(30, 3, -60);
		var at = () -> listed(drawn()[0], 0, .5, -10).join(",");
		check(at() == "0,2,3,4,5,6,7,8,9,10,11,12,13", 'without a limit, the sun and every lamp light the box (${at()})');
		var settings = app.graphicsSettings;
		settings.maxLightsPerPixel = 12;
		check(at() == "0,2,3,4,5,6,7,8,9,10,11,12,13", 'a limit the lamps are within leaves every one (${at()})');
		settings.maxLightsPerPixel = 4;
		check(at() == "0,6,7,8,9", 'the sun and the 4 brightest light it, in order (${at()})');
		settings.maxLightsPerPixel = 1;
		check(at() == "0,7", 'the brightest alone (${at()})');
		lamps[5].transform.position.set(0, 7.5, -10);
		check(at() == "0,8", 'a light farther away is dimmer there (${at()})');
		settings.maxLightsPerPixel = 2;
		lamps[11].castsShadows = true;
		// The lamp with shadows is first in the table, before the spot light.
		// The draws of its shadows are first.
		var draws = drawn(), draw = draws[draws.length - 1];
		var shadowed = LightReadings.listed(draw, app.renderer.installedModelPass.shadowedPrograms[0], 0, .5, -10).join(",");
		check(shadowed == "0,1,9", 'a dim lamp that casts shadows is retained before the others ($shadowed)');
		lamps[11].castsShadows = false;
		settings.maxLightsPerPixel = null;
		check(listed(drawn()[0], 0, .5, -10).length == 13, "and without a limit again, every one");
	}

	// The rows of cells above and below everything lit are left out: a box, a lit emitter above it, and a part whose shader moves its vertices.
	static function heights():Void {
		var scene = new LightScene();
		started(scene);
		scene.world.camera.transform.position.set(0, 4, 0);
		box(scene, 0, 0, -10);
		for (y in [0, 5]) {
			var lamp = scene.world.root.add(new PointLight3d());
			lamp.transform.position.set(0, y, -10);
			lamp.range = 3;
		}
		// The draw of the box, through the lit program.
		var at = (y:Float) -> {
			var draws = drawn(), program = app.renderer.installedModelPass.litProgram;
			var draw = Lambda.find(draws, d -> d.pipeline.shader == program.handle);
			return listed(draw, 0, y, -10).join(",");
		};
		check(at(0) == "0" && at(.5) == "0" && at(-.5) == "0", "the lamp lights the box, to its top and its base");
		check(at(5) == "", 'a lamp above everything lit isn\'t listed (${at(5)})');
		var unlit = app.resources.createMaterial3d();
		unlit.resource.lit = false;
		var sign = box(scene, 0, 5, -10);
		sign.materialHandle = unlit;
		check(at(5) == "", "it isn't listed at an unlit part");
		sign.visible = false;
		var emitter = scene.world.root.add(new helix.gyre.ParticleEmitter3d(4));
		emitter.particlesPerSecond = 0;
		emitter.lit = true;
		emitter.minLifetime = emitter.maxLifetime = 1000;
		emitter.minSpeed = emitter.maxSpeed = 0;
		emitter.gravity = 0;
		check(at(5) == "", "it isn't listed for a lit emitter without particles");
		emitter.burst(1, 0, 5, -10);
		check(at(5) == "1", 'it is listed at a lit particle (${at(5)})');
		emitter.lit = false;
		check(at(5) == "", "and isn't at an unlit one");
		var tinted = app.resources.createMaterial3d(app.resources.createShader(Material3d.compileSurface("shaders/flash.glsl")));
		box(scene, -2, 0, -10).materialHandle = tinted;
		check(at(5) == "", "it isn't listed beside a part whose shader leaves its vertices where they are");
		var sway = app.resources.createMaterial3d(app.resources.createShader(Material3d.compileSurface("shaders/sway.glsl")));
		box(scene, 2, 0, -10).materialHandle = sway;
		check(at(5) == "1", "every row is listed beside a part whose shader moves its vertices");
	}

	static function runs():Void {
		var scene = new LightScene();
		started(scene);
		var resources = app.resources;
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var material = resources.createMaterial3d();
		// Four boxes of one mesh and one material far apart, each with eight lamps of short range around it.
		var places = [-30., -10, 10, 30];
		for (x in places) {
			var model = scene.world.root.add(Model3d.fromMesh(mesh, material));
			model.transform.position.set(x, 0, -60);
			for (i in 0...8) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(x + (i - 3.5) * .2, 1, -60);
				lamp.range = 3;
			}
		}
		var draws = drawn();
		check(draws.length == 1 && draws[0].instanceCount == 4, 'a run many lights reach is one draw (${draws.length} draws)');
		for (x in places) {
			var all = lights(draws[0]);
			var there = [for (i in listed(draws[0], x, .5, -60)) all[i].x];
			for (i in 0...8)
				check(Lambda.exists(there, lx -> near(lx, x + (i - 3.5) * .2, 1e-4)), 'each box is lit by the 8 lamps around it ($there at $x)');
			check(there.length < 32, "and not by every lamp");
		}
		var uploads = [for (line in graphics.log) if (StringTools.startsWith(line, "update")) line];
		check(uploads.length == 1, 'the table is uploaded once a frame ($uploads)');
	}

	static function layers():Void {
		var scene = new LightScene();
		started(scene);
		var resources = app.resources;
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var material = resources.createMaterial3d();
		var models = [
			for (i in 0...6) {
				var model = scene.world.root.add(Model3d.fromMesh(mesh, material));
				model.transform.position.set(i - 3, 0, -6);
				model;
			}
		];
		var lamp = scene.world.root.add(new PointLight3d());
		lamp.transform.position.set(0, 1, -5);
		check(models[0].lightLayers == 1 && lamp.lightMask == -1, "a model is in the first light layer, and a light lights every one");
		check(drawn().length == 1, "six boxes of one mesh and material are one draw");
		models[1].lightLayers = 2;
		models[4].lightLayers = 2;
		models[5].lightLayers = 0x80000001;
		lamp.lightMask = ~2;
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.lightMask = 2;
		var draws = drawn();
		var described = [
			for (d in draws)
				'${d.instanceCount} in ${Std.int(uniform(d, "lightLayers", 2)) | Std.int(uniform(d, "lightLayers", 3)) << 16}'
		];
		described.sort((a, b) -> a < b ? -1 : 1);
		check(described.join(",") == "1 in -2147483647,2 in 2,3 in 1", 'the boxes of each set of layers are a draw ($described)');
		var all = lights(draws[0]);
		check(all[0].kind == 0 && all[0].mask == 2 && all[1].kind == 1 && all[1].mask == ~2 && near(all[1].range, 10, 1e-4), "each light's mask is written");
		check(listed(draws[0], 0, 0, -6).length == 2, "a light with a mask is listed where it reaches");
	}

	static function steps():Void {
		var scene = new LightScene();
		var lamp:PointLight3d = null;
		scene.onStep = s -> lamp.transform.position.x += 1;
		started(scene);
		box(scene, 0, 0, -5);
		lamp = scene.world.root.add(new PointLight3d());
		lamp.transform.position.set(0, 2, -5);
		frame();
		app.steps.reset();
		system.now += .25;
		graphics.forget();
		app.frame();
		var draws = [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
		check(near(lights(draws[0])[0].x, lamp.transform.position.x - .5),
			'a light moved in fixed steps lights from its place drawn between its steps (${lights(draws[0])[0].x})');
	}

	static function fileColors():Void {
		check(ModelParts.encoded(.5) == 188
			&& ModelParts.encoded(1) == 255
			&& ModelParts.encoded(0) == 0
			&& ModelParts.encoded(-1) == 0,
			"a file's linear factors are encoded to sRGB");
	}

	static function main():Void {
		defaultSun();
		defaults();
		directional();
		table();
		cells();
		limits();
		heights();
		runs();
		layers();
		steps();
		fileColors();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
