import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.HemisphereLight;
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
	light; the 8 lights reaching a draw most, by score, past a point light's range and outside a spot light's cone left out; the
	hemisphere lights summed; an instanced run more than 8 lights reach split by place; a light that isn't visible left out; a light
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

	// A float of a lit draw's uniform: the component of an element.
	static function uniform(draw:Dynamic, name:String, element = 0, component = 0):Float {
		var program = app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform(name));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset + element * 16 + component * 4);
	}

	// The count of lights a lit draw is lit by.
	static function lightCount(draw:Dynamic):Int
		return Std.int(uniform(draw, "lightCount"));

	// The places of a lit draw's lights, as x of each.
	static function lightXs(draw:Dynamic):Array<Float>
		return [for (i in 0...lightCount(draw)) uniform(draw, "lightPositions", i, 0)];

	// An sRGB channel's value in linear light.
	static function linear(channel:Int):Float {
		var c = channel / 255;
		return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
	}

	// Whether a lit draw's hemisphere is the default ambient: a gray sky of 0.1 and a gray ground of 0.05, in linear light.
	static function ambient(draw:Dynamic):Bool {
		for (c in 0...3)
			if (!near(uniform(draw, "skyLight", 0, c), .1) || !near(uniform(draw, "groundLight", 0, c), .05))
				return false;
		return true;
	}

	// Whether a lit draw's hemisphere is dark.
	static function dark(draw:Dynamic):Bool
		return near(uniform(draw, "skyLight", 0, 0), 0) && near(uniform(draw, "groundLight", 0, 0), 0);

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
		check(SceneWalk.collectLight == null && ModelPass.splitRun == null && ModelPass.writeLights == null,
			"the lights' collection isn't installed before a light");
		var draws = drawn();
		check(draws.length == 1 && lit(draws[0]), "a lit material is drawn through the lit program");
		check(lightCount(draws[0]) == 1
			&& near(uniform(draws[0], "lightDirections", 0, 3), 0), "without a light, one directional light lights the draw");
		var dx = uniform(draws[0], "lightDirections", 0, 0),
			dy = uniform(draws[0], "lightDirections", 0, 1),
			dz = uniform(draws[0], "lightDirections", 0, 2);
		check(dy < 0 && dz < 0 && dx < 0 && near(dx * dx + dy * dy + dz * dz, 1),
			'the default sun shines from above, behind and right of the camera ($dx, $dy, $dz)');
		check(near(uniform(draws[0], "lightColors", 0, 0), 1), "the default sun is white");
		check(ambient(draws[0]), "the default sun is written with a dim gray ambient: a sky of 0.1 and a ground of 0.05 in linear light");
		check(near(uniform(draws[0], "cameraPosition", 0, 2), 0), "the camera's position is written");
		model.meshes[0].materialHandle.resource.lit = false;
		draws = drawn();
		check(draws.length == 1 && !lit(draws[0]), "an unlit material is drawn through the unlit program");
	}

	static function defaults():Void {
		var sun = new DirectionalLight3d();
		check(SceneWalk.collectLight != null && ModelPass.splitRun != null && ModelPass.writeLights != null, "the first light installs the lights' collection");
		var down = sun.computeWorldDirection(0, 0, -1);
		check(near(down.x, 0) && near(down.y, -1) && near(down.z, 0), "a directional light points down");
		check(sun.color == 0xffffffff && sun.intensity == 1 && !sun.castsShadows && sun.shadowDistance == 30, "a directional light's defaults");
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
		check(draws.length == 1 && lightCount(draws[0]) == 1, "a directional light lights the draw");
		var s = Math.sqrt(.5);
		check(near(uniform(draws[0], "lightDirections", 0, 0), s)
			&& near(uniform(draws[0], "lightDirections", 0, 1), -s)
			&& near(uniform(draws[0], "lightDirections", 0, 3), 0),
			"the light shines along its node's forward direction");
		check(near(uniform(draws[0], "lightColors", 0, 1), linear(0x80) * 2), "its color is written in linear light times its intensity");
		check(dark(draws[0]), "a scene with a light of its own isn't lit by the default ambient");
		sun.intensity = 0;
		draws = drawn();
		check(lightCount(draws[0]) == 0, "a light at intensity 0 darkens the scene: it doesn't light, and the default sun doesn't either");
		check(dark(draws[0]), "a light at intensity 0 darkens the scene: the default ambient doesn't light it");
		sun.intensity = 2;
		sun.visible = false;
		draws = drawn();
		check(lightCount(draws[0]) == 1 && near(uniform(draws[0], "lightColors", 0, 0), 1),
			"a light that isn't visible doesn't light, and the default sun lights the scene without a visible light");
		check(ambient(draws[0]), "the default ambient lights the scene without a visible light");
		sun.visible = true;
		sun.dispose();
		draws = drawn();
		check(lightCount(draws[0]) == 1
			&& near(uniform(draws[0], "lightColors", 0, 0), 1), "a disposed light doesn't light, and the default sun returns");
		check(ambient(draws[0]), "the default ambient returns with the default sun");
		// A hemisphere light alone: the scene's own light, which replaces the default sun and its ambient.
		var sky = scene.world.root.add(new HemisphereLight());
		sky.skyColor = 0xff808080;
		sky.groundColor = 0xff000000;
		sky.intensity = 1;
		draws = drawn();
		check(lightCount(draws[0]) == 0
			&& near(uniform(draws[0], "skyLight", 0, 0), linear(0x80))
			&& near(uniform(draws[0], "groundLight", 0, 0), 0),
			"a hemisphere light alone replaces the default sun and its ambient");
		sky.intensity = 0;
		draws = drawn();
		check(lightCount(draws[0]) == 0 && dark(draws[0]), "a hemisphere light at intensity 0 darkens the scene");
		sky.dispose();
		draws = drawn();
		check(lightCount(draws[0]) == 1 && ambient(draws[0]), "the default sun and its ambient return after the hemisphere light");
	}

	static function choice():Void {
		var scene = new LightScene();
		started(scene);
		box(scene, 0, 0, -5);
		// Ten lamps at growing distances along x: the eight nearest light the box.
		for (i in 0...10) {
			var lamp = scene.world.root.add(new PointLight3d());
			lamp.transform.position.set(1 + i, 0, -5);
			lamp.range = 20;
		}
		var draws = drawn();
		var xs = lightXs(draws[0]);
		check(xs.length == 8, 'a draw is lit by 8 lights (${xs.length})');
		check(xs[0] == 1 && xs.indexOf(9) < 0 && xs.indexOf(10) < 0, 'the nearest lights are chosen, best first ($xs)');
		check(near(uniform(draws[0], "lightDirections", 0, 3), 1) && near(uniform(draws[0], "lightPositions", 0, 3), 20),
			"a point light's kind and range are written");

		// Out of range and outside a cone.
		var far = new LightScene();
		started(far);
		box(far, 0, 0, -5);
		var lamp = far.world.root.add(new PointLight3d());
		lamp.transform.position.set(5, 0, -5);
		lamp.range = 3;
		var spot = far.world.root.add(new SpotLight3d());
		spot.transform.position.set(0, 3, -5);
		spot.transform.lookAt(0, 10, -5);
		draws = drawn();
		check(lightCount(draws[0]) == 0, "a point light past its range and a spot light facing away don't light the draw");
		spot.transform.lookAt(0, 0, -5);
		draws = drawn();
		check(lightCount(draws[0]) == 1 && near(uniform(draws[0], "lightDirections", 0, 3), 2), "a spot light facing the box lights it");
		check(near(uniform(draws[0], "lightCones", 0, 0), Math.cos(Math.PI / 6))
			&& near(uniform(draws[0], "lightCones", 0, 1), Math.cos(Math.PI / 4)),
			"a spot light's cone is written as cosines");
		var sky = far.world.root.add(new HemisphereLight());
		sky.skyColor = 0xffffffff;
		sky.groundColor = 0xff000000;
		sky.intensity = .5;
		var other = far.world.root.add(new HemisphereLight());
		other.skyColor = 0xff808080;
		other.intensity = 1;
		draws = drawn();
		check(near(uniform(draws[0], "skyLight", 0, 0), .5 + linear(0x80)) && near(uniform(draws[0], "groundLight", 0, 0), linear(0x4b)),
			"the hemisphere lights are summed");
	}

	static function split():Void {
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
		var instances = Lambda.fold(draws, (d, n) -> n + d.instanceCount, 0);
		check(instances == 4 && draws.length > 1, 'a run more than 8 lights reach is split by place (${draws.length} draws)');
		for (d in draws) {
			var xs = lightXs(d);
			check(xs.length == 8, "each part of the split is lit by the 8 lights near it");
			var middle = Lambda.fold(xs, (x, sum) -> sum + x, 0.) / xs.length;
			check(d.instanceCount == 1 && places.indexOf(Math.round(middle)) >= 0, 'each part\'s lights are those around its box ($middle)');
		}
		// One box alone, the same lights: a run of one isn't split.
		var near = new LightScene();
		started(near);
		var model = near.world.root.add(Model3d.fromMesh(mesh, material));
		model.transform.position.set(0, 0, -5);
		for (i in 0...12) {
			var lamp = near.world.root.add(new PointLight3d());
			lamp.transform.position.set(i * .1, 1, -5);
		}
		draws = drawn();
		check(draws.length == 1 && lightCount(draws[0]) == 8, "a lone model more than 8 lights reach is lit by 8");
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
		check(near(uniform(draws[0], "lightPositions", 0, 0), lamp.transform.position.x - .5),
			'a light moved in fixed steps lights from its place drawn between its steps (${uniform(draws[0], "lightPositions", 0, 0)})');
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
		choice();
		split();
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
