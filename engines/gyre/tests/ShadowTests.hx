import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Light3d;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.SceneLights;
import helix.gyre.renderer.SceneWalk;
import helix.gyre.renderer.ShadowPasses;
import helix.math.Matrix4;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;

/** Checks Gyre's shadows (RENDERER.md step 8) over the platform's fakes and a stand-in GPU that records its passes and draws: the
	shadows installed by the first `castsShadows = true` and not before; the lit programs replaced by their shadowed twins then; a
	directional light's square around the camera's target, its width `shadowDistance`, snapped to the map's texels; a spot light's one
	layer and a point light's six; the passes before the screen's, one a layer, each drawing the opaque casters its view reaches as
	instances of one mesh, through depth-only pipelines; a blended part that doesn't cast; a skinned caster drawn by its bones, and in its bind pose after its texture failed, as it is drawn; the
	lights' caster indices written into a lit draw with the map bound; another model's data casting in a model's place, in its pose (`shadowModelHandle`); a fifth casting light drawn without shadows; a light whose
	`castsShadows` is cleared, which doesn't add a pass; a frame without an opaque caster, whose lit draws don't read the map; the
	default sun written without the caster of a light drawn before; a lit sprite without a model, written without shadows; and a lost context, the skin's buffer and the sprites' squares created again,
	the bone palette, the shadow map and the emitters' records retained. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class ShadowTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var sourceFiles:FakeFileSystem;
	static var events:FakeEvents;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75, and the skinning tests' model file.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = sourceFiles = new FakeFileSystem();
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model(false)));
		files.files.set("bad.png", Bytes.ofString("junk"));
		var window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		return {
			window: window,
			events: events = new FakeEvents(),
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

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Shadows", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// A lit box of a size at a place.
	static function box(scene:LayeredScene, size:Float, x:Float, y:Float, z:Float):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(size, size, size))));
		model.transform.position.set(x, y, z);
		return model;
	}

	// The next frame recorded: its log, and its draws into shadow maps and onto the screen.
	static var log:Array<String>;
	static var casterDraws:Array<Dynamic>;
	static var screenDraws:Array<Dynamic>;

	static function drawn():Void {
		graphics.forget();
		frame();
		log = graphics.log.copy();
		casterDraws = [for (d in graphics.draws) if (d.pipeline.depthOnly) d];
		screenDraws = [
			for (d in graphics.draws)
				if (!d.pipeline.depthOnly && d.pipeline.depthTest == LessEqual) d
		];
	}

	// The shadow passes of the frame recorded, as their layers.
	static function passes():Array<Int>
		return [
			for (line in log)
				if (StringTools.startsWith(line, "shadow ")
					&& !StringTools.startsWith(line, "shadow map")) Std.parseInt(line.split(" ")[2])
		];

	// The draws of the frame into each layer, by the layer's index.
	static function drawsByLayer():Array<Int> {
		var counts = [];
		var layer = -1;
		for (line in log) {
			if (StringTools.startsWith(line, "shadow ") && !StringTools.startsWith(line, "shadow map")) {
				layer = Std.parseInt(line.split(" ")[2]);
				counts[layer] = 0;
			} else if (line == "end target")
				layer = -1;
			else if (layer >= 0 && StringTools.startsWith(line, "draw "))
				counts[layer]++;
		}
		return counts;
	}

	static function installation():Void {
		var scene = started();
		box(scene, 1, 0, 0, -5);
		var sun = scene.world.root.add(new DirectionalLight3d());
		drawn();
		check(SceneWalk.castShadows == null && SceneLights.collectCaster == null && ModelPass.shadowedProgram == null,
			"the shadows aren't installed before a light casts them");
		check(passes().length == 0 && casterDraws.length == 0, "without a casting light, a frame doesn't add a shadow pass");
		var pass = app.renderer.installedModelPass;
		check(pass.litProgram != null && pass.litProgram.shadowSlot < 0, "the lit program is drawn without shadows");
		sun.castsShadows = true;
		check(SceneWalk.castShadows != null && SceneLights.collectCaster != null && ModelPass.shadowedProgram != null && ModelPass.receiveShadows != null,
			"the first castsShadows = true installs the shadows");
		drawn();
		var lit = LightReadings.litOf(screenDraws[0], pass);
		check(lit == pass.shadowedPrograms[0] && lit.shadowSlot >= 0, "a part the casting light reaches is drawn through the lit program's shadowed twin");
		var screen = -1;
		for (i in 0...log.length)
			if (StringTools.startsWith(log[i], "begin screen"))
				screen = i;
		var mapLine = [for (line in log) if (StringTools.startsWith(line, "shadow map")) line];
		check(mapLine.length == 1 && mapLine[0].split(" ")[3] == "2048" && mapLine[0].split(" ")[4] == "1",
			'one shadow map of one layer, 2048 texels wide ($mapLine)');
		check(passes().join(",") == "0", "a directional light adds one pass");
		var lastPass = 0;
		for (i in 0...log.length)
			if (log[i] == "end target")
				lastPass = i;
		check(screen > lastPass, "the shadow passes precede the screen's");
		check(casterDraws.length == 1
			&& casterDraws[0].pipeline.depthWrite
			&& casterDraws[0].pipeline.cull == helix.platform.CullFace.None
			&& casterDraws[0].textures.length == 0,
			"the box is drawn into the layer, depth alone, both faces");
		check(screenDraws.length == 1 && screenDraws[0].textures.length == 3, "the box's lit draw binds its texture, the light table and the shadow map");
		var map = app.renderer.installedShadows.map;
		check(screenDraws[0].textures[lit.shadowSlot] == map, "the lit draw binds the frame's shadow map");
		check(readCaster(screenDraws[0], 0) == 1, "the sun's caster index plus 1 is written into its light");
		sun.castsShadows = false;
		drawn();
		check(passes().length == 0 && casterDraws.length == 0, "a light whose castsShadows is cleared doesn't add a pass");
		check(readCaster(screenDraws[0], 0) == 0, "and its light is written without shadows");
	}

	// A lit draw's light's caster's index plus 1, by the light's index in the table.
	static function readCaster(draw:Dynamic, i:Int):Int
		return LightReadings.all(draw, LightReadings.litOf(draw, app.renderer.installedModelPass))[i].caster;

	static function square():Void {
		var scene = started();
		box(scene, 1, 0, 0, -5);
		var target = box(scene, 1, 3, 0, -10);
		scene.world.camera.follow(target, 0, 5, 5);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -2, -1);
		sun.castsShadows = true;
		sun.shadowDistance = 20;
		drawn();
		var m = ShadowPasses.matrices[0];
		// The target's place in the layer's view: the square's middle, within a texel.
		var t = m.transformPoint(3, 0, -10);
		var texel = 2 / ShadowPasses.mapSize;
		check(Math.abs(t.x) <= texel && Math.abs(t.y) <= texel, 'the square is centred on the camera\'s target (${t.x}, ${t.y})');
		// A point 10 units from the target across the light, on the square's edge.
		var p = ShadowPasses.views[0];
		var right = new helix.math.Vector3(p.m0, p.m4, p.m8);
		var edge = m.transformPoint(3 + right.x * 10, right.y * 10, -10 + right.z * 10);
		check(near(Math.abs(edge.x - t.x), 1, 1e-3), 'the square is shadowDistance wide (${edge.x - t.x})');
		var projection = ShadowPasses.projections[0];
		check(near(projection.m12 * ShadowPasses.mapSize / 2, Math.round(projection.m12 * ShadowPasses.mapSize / 2), 1e-3),
			"the square is snapped to the map's texels");
		var before = projection.m12;
		target.transform.position.x += .001;
		drawn();
		check(projection.m12 == before, "a move shorter than a texel doesn't move the square");
		check(ShadowPasses.casterPlaces[1] == ShadowPasses.SQUARE, "the sun's kind is the square");
		check(casterDraws.length == 2, "the two boxes, each of its own mesh, are drawn into the layer");
	}

	// The program a lit part is drawn through by how many lights cast: without shadows, for few, or for more.
	static function programs():Void {
		var scene = started();
		box(scene, 1, 0, 0, -6);
		var lamps = [
			for (i in 0...5) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(i - 2, 2, -6);
				lamp;
			}
		];
		var drawnBy = () -> {
			drawn();
			LightReadings.litOf(screenDraws[0], app.renderer.installedModelPass);
		};
		var pass = app.renderer.installedModelPass;
		for (i in 0...4) {
			lamps[i].castsShadows = true;
			var p = drawnBy();
			pass = app.renderer.installedModelPass;
			check(p == pass.shadowedPrograms[i == 0 ? 0 : 4] && p.castersPlace != null,
				'with ${i + 1} casting, the box is drawn through the program for ${i == 0 ? "one" : "few"}');
			if (i == 0)
				check(LightReadings.uniform(screenDraws[0], p, "gyreCasters", 20) == -2
					&& LightReadings.uniform(screenDraws[0], p, "gyreCasters", 24) == ShadowPasses.mapSize,
					"which contains the one caster's rows and the map's width after them");
		}
		var few = pass.shadowedPrograms[4];
		var row = (caster:Int, float:Int) -> LightReadings.uniform(screenDraws[0], few, "gyreCasters", caster * 24 + float);
		check([for (c in 0...4) row(c, 20)].join(",") == "-2,-1,0,1"
			&& row(3, 23) == lamps[3].range, "each caster's place and range are uniforms");
		check(row(4, 0) == ShadowPasses.mapSize, "the map's width is after the last caster's rows");
		lamps[4].castsShadows = true;
		var many = drawnBy();
		check(many == pass.shadowedPrograms[8] && many.castersPlace == null, "with a fifth, through the one for more");
		check(near(LightReadings.caster(screenDraws[0], many, 4, 20), 2), "which reads the fifth's place from the light table");
		lamps[4].castsShadows = false;
		check(drawnBy() == few, "and with four again, through the one for few");
		for (lamp in lamps)
			lamp.castsShadows = false;
		check(drawnBy() == pass.litProgram, "once the last stops casting, through the lit program, which doesn't read a map");
	}

	static function kinds():Void {
		var scene = started();
		var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
		for (i in 0...3)
			scene.world.root.add(Model3d.fromMesh(mesh)).transform.position.set(i * 2 - 2, 0, -6);
		var glass = Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1)));
		glass.meshes[0].materialHandle.resource.blend = Alpha;
		scene.world.root.add(glass).transform.position.set(0, 2, -6);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		var spot = scene.world.root.add(new SpotLight3d());
		spot.transform.position.set(0, 5, -6);
		spot.transform.lookAt(0, 0, -6);
		spot.castsShadows = true;
		var lamp = scene.world.root.add(new PointLight3d());
		lamp.transform.position.set(0, 1.5, -6);
		lamp.castsShadows = true;
		drawn();
		check(passes().join(",") == "0,1,2", 'a sun, a spot light and a point light add a pass each (${passes()})');
		check(ShadowPasses.casterPlaces.slice(0, 9).join(",") == "0,0,0,1,1,1,2,2,2", "each caster's layer, kind and first view");
		var byLayer = drawsByLayer();
		check(byLayer[0] == 1 && byLayer[1] == 1, "the sun's and the spot light's layers each draw the three boxes as one draw");
		var sunDraw = casterDraws[0];
		check(sunDraw.instanceCount == 3, "three boxes of one mesh and material are one instanced draw; the glass doesn't cast");
		// The point light's faces: +x reaches the box at x 2, -x the one at -2 and -y the three below the light; +y doesn't reach a box.
		check(byLayer[2] == 3, 'the point light\'s faces draw the casters each reaches, in one layer ($byLayer)');
		var tiles = [
			for (i in 0...log.length)
				if (log[i] == "shadow " + app.renderer.installedShadows.map + " 2") for (k in i...log.length)
					if (StringTools.startsWith(log[k], "viewport") && k < log.indexOf("end target", i))
						log[k].substr(9)
		];
		check(tiles.join(",") == "0 0 682 682,682 0 682 682,0 682 682 682", 'each into its ninth of the layer: +x, -x and -y ($tiles)');
		check(near(ShadowPasses.projections[1].m11, -1, 1e-9), "the spot light's layer is a perspective view");
		var map = [for (line in log) if (StringTools.startsWith(line, "shadow map")) line];
		check(map.length == 1 && map[0].split(" ")[4] == "3", 'the map has a layer a light ($map)');
		// A caster's record is written at its own index: the fourth caster's first view is the ninth, after the six faces.
		var fourth = scene.world.root.add(new SpotLight3d());
		fourth.castsShadows = true;
		fourth.shadowStrength = .25;
		drawn();
		var program = LightReadings.litOf(screenDraws[0], app.renderer.installedModelPass);
		var value = (caster:Int, at:Int) -> LightReadings.caster(screenDraws[0], program, caster, at);
		var view = ShadowPasses.matrices[8], second = ShadowPasses.matrices[1];
		check([for (c in 0...4) '${value(c, 16)} ${Math.floor(value(c, 17))} ${value(c, 19)}'].join(",") == "0 1 1,1 5 1,2 9 1,3 5 0.25",
			"each caster's layer, its kind times 4 plus the filter, and its shadows' strength are in the table");
		var cosine = Math.cos(fourth.outerAngle);
		check(near(value(3, 17) - 5, cosine * cosine, 1e-3)
			&& value(2, 17) == 9, "a spot light's cone is its code's fraction, its cosine squared");
		check(near(value(3, 0), view.m0, 1e-6) && near(value(3, 11), view.m14, 1e-5) && near(value(1, 5), second.m5, 1e-6)
			&& near(value(1, 11), second.m14, 1e-5),
			"each caster's matrix is its first view's, at the caster's index");
		fourth.shadowStrength = 0;
		drawn();
		var values = SceneLights.values,
			last = (SceneLights.lightCount - 1) * SceneLights.LIGHT_VALUES;
		check(ShadowPasses.castCount == 3 && values[last + 14] == 0, "at a strength of 0 a light doesn't cast");
		// While 8 cast or fewer, the uniforms count them and each is looked up; past 8, a pixel looks up the strongest.
		var state = () -> LightReadings.uniform(screenDraws[0], program, "lightSlices", 2);
		check(state() == 1 + 3 / 16, 'three casting lights are counted (${state()})');
		var more = [
			for (i in 0...6) {
				var light = scene.world.root.add(new SpotLight3d());
				light.transform.position.set(i - 3, 5, -6);
				light.castsShadows = i < 5;
				light;
			}
		];
		drawn();
		check(state() == 1 + 8 / 16, 'eight casting lights are counted (${state()})');
		more[5].castsShadows = true;
		drawn();
		check(state() == 2, 'past eight, the strongest are looked up (${state()})');
		for (light in more)
			light.dispose();
		// 16 lights at most.
		for (i in 0...16) {
			var light = scene.world.root.add(new SpotLight3d());
			light.transform.position.set(i - 8, 5, -6);
			light.castsShadows = true;
		}
		drawn();
		last = (SceneLights.lightCount - 1) * SceneLights.LIGHT_VALUES;
		check(ShadowPasses.castCount == 16 && values[last + 14] == 0 && values[last - 3 * SceneLights.LIGHT_VALUES + 14] == 16,
			'the first 16 lights cast (${ShadowPasses.castCount})');
	}

	// A light's map layer is retained while the light and what it reaches stay where they are, and drawn again once either moves.
	static function retained():Void {
		var scene = started();
		var near = box(scene, 1, 0, 0, -6), far = box(scene, 1, 9, 0, -6);
		var lamps = [
			for (x in [0., 9]) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(x, 2, -5);
				lamp.range = 4;
				lamp.castsShadows = true;
				lamp;
			}
		];
		drawn();
		check(passes().join(",") == "0,1", 'both lamps\' layers are drawn at first (${passes()})');
		drawn();
		check(passes().length == 0 && ShadowPasses.castCount == 2 && readCaster(screenDraws[0], 1) == 2, "and retained while the lamps and the boxes stay");
		near.transform.position.x += .1;
		drawn();
		check(passes().join(",") == "0", 'a box moved is drawn again into the layer of the lamp it is near (${passes()})');
		lamps[1].transform.position.y += .1;
		drawn();
		check(passes().join(",") == "1", 'a lamp moved draws its own layer again (${passes()})');
		lamps[0].shadowStrength = .5;
		lamps[0].intensity = 2;
		drawn();
		check(passes().length == 0, "a light's strength and its shadows' don't");
		far.visible = false;
		drawn();
		check(passes().join(",") == "1", 'a box hidden is left out of its lamp\'s layer (${passes()})');
		far.visible = true;
		far.castShadowType = Blob;
		drawn();
		drawn();
		check(passes().length == 0, "a blob is retained too");
		// A lamp that stops casting frees its layer for another light two frames later.
		lamps[0].castsShadows = false;
		drawn();
		drawn();
		var third = scene.world.root.add(new PointLight3d());
		third.transform.position.set(0, 3, -6);
		third.castsShadows = true;
		drawn();
		check(app.renderer.installedShadows.slotLights.length == 2
			&& passes().join(",") == "0", 'a layer left is used again (${passes()})');
		graphics.loseContext();
		events.next.push(GraphicsRestored);
		var again = 0;
		for (_ in 0...3) {
			drawn();
			again += passes().length;
		}
		check(again == 2 && passes().length == 0, 'after a lost context each layer is drawn once more ($again)');
	}

	// The shadow a model casts: not any, a ball stretched to its size, or its meshes'.
	static function types():Void {
		var scene = started();
		var boxes = [for (i in 0...3) box(scene, 1, i * 2 - 2, 0, -6)];
		boxes[0].castShadowType = None;
		boxes[1].castShadowType = Blob;
		boxes[2].castShadowType = Blob;
		boxes[2].transform.scale.set(1, 3, 1);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(casterDraws.length == 1 && casterDraws[0].instanceCount == 2,
			'the two blobs are one draw, and the first box doesn\'t cast (${casterDraws.length})');
		var passes = app.renderer.installedShadows;
		var world = passes.worlds[1];
		check(near(world.m0, 1) && near(world.m5, 3) && near(world.m10, 1) && near(world.m12, 2) && near(world.m14, -6),
			"a ball is as large as its model, and in its place");
		check(casterDraws[0].count == passes.ball.indexCount, "it is drawn as the ball");
		boxes[1].castShadowType = Mesh;
		drawn();
		check(casterDraws.length == 2, "a mesh is drawn beside it");
	}

	// A shadow cast by another model's data: this model's own meshes until it is ready, then its meshes in this model's pose, one draw for two
	// models of it; its own again for data its skeleton doesn't fit, and after it is removed.
	static function shadowModels():Void {
		var scene = started();
		var files = sourceFiles;
		files.files.set("full.gltf", Bytes.ofString(SkinnedFiles.model(false, true)));
		files.files.set("low.gltf", Bytes.ofString(SkinnedFiles.model(false)));
		files.files.set("other.gltf", Bytes.ofString(StringTools.replace(SkinnedFiles.model(false), '"Arm"', '"Unknown"')));
		var data:ResourceHandle<ModelData> = app.resources.loadModelData("full.gltf");
		for (_ in 0...4)
			frame();
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		var warden = scene.world.root.add(new Model3d(data));
		warden.transform.position.set(-1, -1, -5);
		warden.animator.base.play("Wave");
		drawn();
		var passes = app.renderer.installedShadows;
		var ownKey = warden.meshes[0].meshHandle.toInt();
		check(passes.count == 1 && passes.meshKeys[0] == ownKey, "a model without a shadow model casts its own mesh");
		var low:ResourceHandle<ModelData> = app.resources.loadModelData("low.gltf");
		warden.shadowModelHandle = low;
		check(!low.ready && warden.shadowModel.casterFor(warden) == warden, "its own meshes cast until the data is ready");
		for (_ in 0...4)
			drawn();
		var lowKey = warden.shadowModel.meshes[0].meshHandle.toInt();
		check(low.ready && lowKey != ownKey && passes.count == 1 && passes.meshKeys[0] == lowKey, "then the shadow model's meshes cast");
		check(casterDraws.length == 1 && casterDraws[0].buffers.length == 3, "by its bones");
		check([for (d in screenDraws) if (d.buffers.length == 3) d].length == 1, "and it isn't drawn on the screen");
		var own:helix.gyre.ModelSkeleton = cast warden.posing,
			followed:helix.gyre.ModelSkeleton = cast warden.shadowModel.posing;
		check(followed.owner == own, "it is bound to the model's skeleton");
		var moved = false;
		for (name in ["Root", "Arm"]) {
			var bone = followed.findBone(name);
			check(bone >= 0 && bone != own.findBone(name), "a bone's index differs from the model's");
			var a = own.boneWorld(own.findBone(name)),
				b = followed.boneWorld(bone),
				rest = followed.worlds[bone];
			for (k in 0...16)
				check(a.toArray()[k] == b.toArray()[k], "each bone is where the model's is");
			moved = moved || !near(rest.m0, b.m0) || !near(rest.m1, b.m1) || !near(rest.m13, b.m13);
		}
		check(moved, "in a pose other than its own");
		// The shadow model's skin matrices and box are the model's, computed once. The counts are from the frame after their first read.
		app.performance;
		drawn();
		check(followed.borrows() && followed.data.skins[0].boneIndices.length > 1, "every joint of its skin is one of the model's");
		for (j in 0...followed.data.skins[0].boneIndices.length)
			check(followed.skinnings[0][j] == own.skinnings[0][followed.lentJoints[0][j]], "its matrices are the model's");
		check(app.performance.skinnedModelCount == 1, 'one model is skinned (${app.performance.skinnedModelCount})');
		var box = helix.gyre.renderer.BonePalette.coarseOf(followed, own.skinFrame);
		check(box == helix.gyre.renderer.BonePalette.coarseOf(own, own.skinFrame)
			&& own.casterFits == followed.coarseFits, "and so is its box");
		var around = new helix.geometry.Aabb3d().makeEmpty(), b = 0;
		for (skeleton in [own, followed]) {
			b = 0;
			while (b < skeleton.coarseBoxes.length) {
				var c = skeleton.coarseBoxes;
				Model3d.addCorners(c[b + 2], c[b + 3], c[b + 4], c[b + 5], c[b + 6], c[b + 7], skeleton.skinnings[0][Std.int(c[b + 1])], around);
				b += 8;
			}
		}
		check(box.minX <= around.minX && box.minY <= around.minY && box.minZ <= around.minZ && box.maxX >= around.maxX && box.maxY >= around.maxY
			&& box.maxZ >= around.maxZ,
			"which contains both models' parts");
		// Unbound, it computes its own, and the model's aren't written.
		var lent = own.skinnings[0][0];
		followed.owner = null;
		followed.computeSkin(0);
		check(followed.skinnings[0].indexOf(lent) < 0, "a skeleton unbound has matrices of its own");
		drawn();
		check(followed.owner == own && followed.borrows(), "and it is bound again");
		// Another model shares the draw.
		var second = scene.world.root.add(new Model3d(app.resources.loadModelData("full.gltf")));
		second.transform.position.set(1, -1, -5);
		second.shadowModelHandle = low;
		drawn();
		check(second.posing == null && casterDraws.length == 2, "one that isn't posed casts it in its bind pose, a draw of its own");
		second.animator.base.play("Lift");
		drawn();
		check(casterDraws.length == 1 && casterDraws[0].instanceCount == 2, 'two models of one shadow model are one draw (${casterDraws.length})');
		second.castShadowType = Blob;
		drawn();
		check(casterDraws.length == 2 && passes.meshKeys.indexOf(lowKey) == 0, "a blob is cast in its place");
		second.dispose();
		check(second.shadowModel.disposed, "it is disposed with its model");
		// Data whose skin follows a bone the model doesn't have.
		var other:ResourceHandle<ModelData> = app.resources.loadModelData("other.gltf");
		warden.shadowModelHandle = other;
		for (_ in 0...4)
			drawn();
		check(other.ready && passes.count == 1 && passes.meshKeys[0] == ownKey, "its own mesh casts when the bones don't match");
		warden.shadowModelHandle = low;
		drawn();
		check(passes.meshKeys[0] == lowKey, "data that fits casts again");
		var held = warden.shadowModel;
		warden.shadowModelHandle = ResourceHandle.none;
		drawn();
		check(held.disposed && warden.shadowModel == null && passes.meshKeys[0] == ownKey, "its own mesh casts once it is removed");
	}

	static function skinned():Void {
		var scene = started();
		var data:ResourceHandle<ModelData> = app.resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var model = scene.world.root.add(new Model3d(data));
		model.transform.position.set(0, -1, -5);
		model.animator.base.play("Wave");
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(casterDraws.length == 1 && casterDraws[0].buffers.length == 3 && casterDraws[0].textures.length == 1,
			"a skinned caster is drawn by its bones: its mesh's bones and weights, and the bone palette");
		check(casterDraws[0].textures[0] == app.renderer.installedModelPass.paletteTexture, "the caster binds the frame's bone palette");
		var lit = [for (d in screenDraws) if (d.buffers.length == 3) d];
		check(lit.length == 1 && lit[0].textures.length == 4, "the skinned lit draw binds its texture, the bone palette, the light table and the shadow map");
	}

	// A skinned model whose texture failed: drawn magenta in its bind pose, and cast in the same pose.
	static function failedSkinned():Void {
		var scene = started();
		var data:ResourceHandle<ModelData> = app.resources.loadModelData("warden.gltf");
		var bad = app.resources.loadImageData("bad.png");
		for (_ in 0...4)
			frame();
		var model = scene.world.root.add(new Model3d(data));
		model.transform.position.set(0, -1, -5);
		model.animator.base.play("Wave");
		var failed = app.resources.createMaterial3d();
		failed.resource.imageHandle = bad;
		model.materialHandle = failed;
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(bad.failed && screenDraws.length == 1 && screenDraws[0].buffers.length == 2, "the model is drawn in its bind pose");
		check(casterDraws.length == 1 && casterDraws[0].buffers.length == 2, 'its shadow is cast in its bind pose too (${casterDraws.length} draws)');
	}

	// A lost context with a skinned model casting under a sun, a sprite drawn with a material and an emitter: the skin's buffer, the
	// sprite's square and the meshes are created again, the bone palette, the shadow map, the emitter's records and the programs are
	// retained under their handles, and a handle isn't disposed twice or created again beside one retained.
	static function lostContext():Void {
		var scene = started();
		var data:ResourceHandle<ModelData> = app.resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var model = scene.world.root.add(new Model3d(data));
		model.transform.position.set(0, -1, -5);
		model.animator.base.play("Wave");
		box(scene, 1, 2, -1, -6);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		var sprite = scene.world.root.add(new helix.gyre.Sprite3d(null, 1, 1));
		sprite.transform.position.set(-2, 0, -5);
		sprite.materialHandle = app.resources.createMaterial3d();
		var sparks = scene.world.root.add(new helix.gyre.ParticleEmitter3d(8));
		sparks.transform.position.set(0, 1, -5);
		sparks.particlesPerSecond = 60;
		for (_ in 0...3)
			drawn();
		var pass = app.renderer.installedModelPass;
		var palette = pass.paletteTexture,
			map = app.renderer.installedShadows.map;
		var textures = Lambda.count(graphics.textures),
			buffers = Lambda.count(graphics.buffers);
		graphics.loseContext();
		events.next.push(GraphicsRestored);
		drawn();
		drawn();
		var skinnedCasts = [for (d in casterDraws) if (d.buffers.length == 3) d];
		var skinnedDraws = [for (d in screenDraws) if (d.buffers.length == 3) d];
		check(skinnedCasts.length == 1 && skinnedDraws.length == 1 && graphics.buffers.exists(skinnedDraws[0].buffers[2]),
			"the skin's buffer is created again, and the model cast and drawn by its bones");
		check(pass.paletteTexture == palette
			&& skinnedDraws[0].textures.indexOf(palette) >= 0, "the bone palette is retained under its handle");
		check(app.renderer.installedShadows.map == map
			&& skinnedDraws[0].textures.indexOf(map) >= 0, "the shadow map is retained under its handle");
		check(Lambda.count(graphics.textures) == textures && Lambda.count(graphics.buffers) == buffers,
			'each texture and buffer is created again once, or retained (${Lambda.count(graphics.textures)} textures, $textures before; ${Lambda.count(graphics.buffers)} buffers, $buffers before)');
	}

	// The bone palette grown twice in one frame: by the casters' opaque skinned parts before the shadow passes, then by the screen's
	// blended skinned parts. Each replaced texture is disposed at the next frame's start, the first one too.
	static function paletteGrownTwice():Void {
		var scene = started();
		var data:ResourceHandle<ModelData> = app.resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var glass = app.resources.createMaterial3d();
		glass.resource.blend = Alpha;
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		// One model first, so the palette's texture of one row is created; then 40 opaque models of 2 bones each fill 80 bones, more than
		// the palette's first row of 64, and 30 blended ones 140, more than 2 rows.
		for (i in 0...70) {
			var model = scene.world.root.add(new Model3d(data));
			model.transform.position.set((i % 10 - 4.5) * .3, -1, -5 - Std.int(i / 10));
			model.animator.base.play("Wave");
			if (i >= 40)
				model.materialHandle = glass;
			if (i == 0)
				drawn();
		}
		var first = app.renderer.installedModelPass.paletteTexture;
		check(graphics.textures.get(first).height == 1, "the palette starts with one row");
		var before = [for (handle in graphics.textures.keys()) handle];
		drawn();
		var palette = app.renderer.installedModelPass.paletteTexture;
		check(graphics.textures.get(palette).height == 4, 'the palette grew to 4 rows in one frame (${graphics.textures.get(palette).height})');
		drawn();
		drawn();
		// The palette's textures are 192 texels wide (64 bones of 3 texels): the first, and those created since.
		var palettes = [
			for (handle in graphics.textures.keys())
				if (graphics.textures.get(handle).width == 192 && (handle == first || before.indexOf(handle) < 0)) handle
		];
		check(palettes.length == 1 && palettes[0] == palette, 'each texture the palette replaced in one frame is disposed ($palettes)');
	}

	// A crate casting onto a lit water plane blended by alpha, under a casting sun, then the crate hidden: a frame without an opaque
	// caster doesn't draw the last frame's shadow onto the water.
	static function withoutCasters():Void {
		var scene = started();
		var crate = box(scene, 1, 0, 0, -5);
		var water = box(scene, 4, 0, -3, -5);
		water.meshes[0].materialHandle.resource.blend = Alpha;
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		var map = app.renderer.installedShadows.map;
		var waterDraw = screenDraws[screenDraws.length - 1];
		var shadowSlot = LightReadings.litOf(waterDraw, app.renderer.installedModelPass).shadowSlot;
		check(casterDraws.length == 1 && waterDraw.textures[shadowSlot] == map && readCaster(waterDraw, 0) == 1,
			"the crate casts, and the water's draw reads the sun's shadows");
		crate.visible = false;
		drawn();
		waterDraw = screenDraws[screenDraws.length - 1];
		check(casterDraws.length == 0 && screenDraws.length == 1, "the hidden crate isn't drawn onto the screen or into the map");
		check(LightReadings.litOf(waterDraw, app.renderer.installedModelPass).shadowSlot < 0,
			"without a caster, the water is drawn through the lit program, which doesn't read a map");
		check(readCaster(waterDraw, 0) == 0, "without a caster, the sun is written without shadows");
		crate.visible = true;
		drawn();
		waterDraw = screenDraws[screenDraws.length - 1];
		check(casterDraws.length == 0 && waterDraw.textures[shadowSlot] == map && readCaster(waterDraw, 0) == 1,
			"the crate shown again where it was casts again, from the map it is still in");
	}

	// The default sun after a casting light was drawn: the light hidden, the default sun is written without the light's caster.
	static function defaultSunAfterShadows():Void {
		var scene = started();
		box(scene, 1, 0, 0, -5);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(readCaster(screenDraws[0], 0) == 1, "the casting sun's caster index plus 1 is written");
		sun.visible = false;
		drawn();
		check(readCaster(screenDraws[0], 0) == 0, 'the default sun is written without a caster (${readCaster(screenDraws[0], 0)})');
	}

	// A lit sprite with a material, without a model, under a casting sun: a caster isn't drawn, and the sprite's sun is written
	// without one.
	static function spriteWithoutModels():Void {
		var scene = started();
		var material = app.resources.createMaterial3d();
		var sprite = scene.world.root.add(new helix.gyre.Sprite3d(null, 1, 1));
		sprite.transform.position.set(0, 0, -5);
		sprite.materialHandle = material;
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(casterDraws.length == 0 && screenDraws.length == 1, "the sprite is drawn, and doesn't cast");
		check(readCaster(screenDraws[0], 0) == 0, 'without a caster drawn, the sprite\'s sun is written without shadows (${readCaster(screenDraws[0], 0)})');
	}

	static function main():Void {
		installation();
		withoutCasters();
		defaultSunAfterShadows();
		spriteWithoutModels();
		square();
		kinds();
		programs();
		retained();
		types();
		shadowModels();
		skinned();
		failedSkinned();
		lostContext();
		paletteGrownTwice();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
