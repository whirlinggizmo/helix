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
	lights' caster indices written into a lit draw with the map bound; a fifth casting light drawn without shadows; a light whose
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
	static var events:FakeEvents;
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
		check(pass.litProgram.shadowSlot >= 0, "once shadows are installed, the lit program is replaced by its shadowed twin");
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
		check(screenDraws.length == 1 && screenDraws[0].textures.length == 2, "the box's lit draw binds its texture and the shadow map");
		var map = app.renderer.installedShadows.map;
		check(screenDraws[0].textures[pass.litProgram.shadowSlot] == map, "the lit draw binds the frame's shadow map");
		check(readCone(screenDraws[0], 0) == 1, "the sun's caster index plus 1 is written into its light");
		sun.castsShadows = false;
		drawn();
		check(passes().length == 0 && casterDraws.length == 0, "a light whose castsShadows is cleared doesn't add a pass");
		check(readCone(screenDraws[0], 0) == 0, "and its light is written without shadows");
	}

	// The z of a lit draw's lightCones[i]: its caster's index plus 1.
	static function readCone(draw:Dynamic, i:Int):Float {
		var program = app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform("lightCones"));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset + i * 16 + 8);
	}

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
		var texel = 2 / ShadowPasses.MAP_SIZE;
		check(Math.abs(t.x) <= texel && Math.abs(t.y) <= texel, 'the square is centred on the camera\'s target (${t.x}, ${t.y})');
		// A point 10 units from the target across the light, on the square's edge.
		var p = ShadowPasses.views[0];
		var right = new helix.math.Vector3(p.m0, p.m4, p.m8);
		var edge = m.transformPoint(3 + right.x * 10, right.y * 10, -10 + right.z * 10);
		check(near(Math.abs(edge.x - t.x), 1, 1e-3), 'the square is shadowDistance wide (${edge.x - t.x})');
		var projection = ShadowPasses.projections[0];
		check(near(projection.m12 * ShadowPasses.MAP_SIZE / 2, Math.round(projection.m12 * ShadowPasses.MAP_SIZE / 2), 1e-3),
			"the square is snapped to the map's texels");
		var before = projection.m12;
		target.transform.position.x += .001;
		drawn();
		check(projection.m12 == before, "a move shorter than a texel doesn't move the square");
		check(ShadowPasses.casterLayers[1] == ShadowPasses.SQUARE, "the sun's kind is the square");
		check(casterDraws.length == 2, "the two boxes, each of its own mesh, are drawn into the layer");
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
		check(passes().join(",") == "0,1,2,3,4,5,6,7", 'a sun, a spot light and a point light add 1, 1 and 6 passes (${passes()})');
		check(ShadowPasses.casterLayers.slice(0, 6).join(",") == "0,0,1,1,2,2", "each caster's first layer and kind");
		var byLayer = drawsByLayer();
		check(byLayer[0] == 1 && byLayer[1] == 1, "the sun's and the spot light's layers each draw the three boxes as one draw");
		var sunDraw = casterDraws[0];
		check(sunDraw.instanceCount == 3, "three boxes of one mesh and material are one instanced draw; the glass doesn't cast");
		// The point light's faces: +x reaches the box at x 2, -x the one at -2 and -y the three below the light; +y doesn't reach a box.
		check(byLayer[2] == 1 && byLayer[3] == 1 && byLayer[4] == 0 && byLayer[5] == 1, 'the point light\'s faces draw the casters each reaches ($byLayer)');
		check(near(ShadowPasses.projections[1].m11, -1, 1e-9), "the spot light's layer is a perspective view");
		var map = [for (line in log) if (StringTools.startsWith(line, "shadow map")) line];
		check(map.length == 1 && map[0].split(" ")[4] == "8", 'the map is created again with 8 layers ($map)');
		var fifth = [for (i in 0...2) scene.world.root.add(new SpotLight3d())];
		for (light in fifth)
			light.castsShadows = true;
		drawn();
		check(passes().length == 9, "a fourth casting light adds its layer, a fifth doesn't");
		var values = SceneLights.values,
			last = (SceneLights.lightCount - 1) * SceneLights.LIGHT_VALUES;
		check(values[last + 14] == 0
			&& values[last - SceneLights.LIGHT_VALUES + 14] == 4, "the fifth casting light is drawn without shadows");
		// A caster's matrix is written at its own index, not at its layer's: the fourth caster's layer is the ninth, after the six faces.
		var program = app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform("shadowMatrices"));
		var lit = screenDraws[0];
		var block:Bytes = lit.uniforms[place.blockSlot] != null ? lit.uniforms[place.blockSlot] : lit.uniforms[4 + place.blockSlot];
		var fourth = ShadowPasses.matrices[8],
			second = ShadowPasses.matrices[1];
		check(program.shader.getUniform("shadowMatrices").elementCount == ShadowPasses.MOST_CASTERS, "a program has a matrix for each caster");
		check(near(block.getFloat(place.offset + 3 * 64), fourth.m0, 1e-6)
			&& near(block.getFloat(place.offset + 3 * 64 + 56), fourth.m14, 1e-5)
			&& near(block.getFloat(place.offset + 64 + 20), second.m5, 1e-6)
			&& near(block.getFloat(place.offset + 64 + 56), second.m14, 1e-5),
			"each caster's matrix is its first layer's, at the caster's index");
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
		check(lit.length == 1 && lit[0].textures.length == 3, "the skinned lit draw binds its texture, the bone palette and the shadow map");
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
		failed.resource.textureHandle = bad;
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
		sparks.rate = 60;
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
		var shadowSlot = app.renderer.installedModelPass.litProgram.shadowSlot;
		var map = app.renderer.installedShadows.map;
		var waterDraw = screenDraws[screenDraws.length - 1];
		check(casterDraws.length == 1 && waterDraw.textures[shadowSlot] == map && readCone(waterDraw, 0) == 1,
			"the crate casts, and the water's draw reads the sun's shadows");
		crate.visible = false;
		drawn();
		waterDraw = screenDraws[screenDraws.length - 1];
		check(casterDraws.length == 0 && screenDraws.length == 1, "the hidden crate isn't drawn onto the screen or into the map");
		check(waterDraw.textures[shadowSlot] == 0, 'without a caster, the water\'s draw doesn\'t bind the last frame\'s map (${waterDraw.textures})');
		check(readCone(waterDraw, 0) == 0, "without a caster, the sun is written without shadows");
		crate.visible = true;
		drawn();
		waterDraw = screenDraws[screenDraws.length - 1];
		check(casterDraws.length == 1
			&& waterDraw.textures[shadowSlot] == map
			&& readCone(waterDraw, 0) == 1, "the crate shown again casts again");
	}

	// The default sun after a casting light was drawn: the light hidden, the default sun is written without the light's caster.
	static function defaultSunAfterShadows():Void {
		var scene = started();
		box(scene, 1, 0, 0, -5);
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check(readCone(screenDraws[0], 0) == 1, "the casting sun's caster index plus 1 is written");
		sun.visible = false;
		drawn();
		check(readCone(screenDraws[0], 0) == 0, 'the default sun is written without a caster (${readCone(screenDraws[0], 0)})');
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
		check(readCone(screenDraws[0], 0) == 0, 'without a caster drawn, the sprite\'s sun is written without shadows (${readCone(screenDraws[0], 0)})');
	}

	static function main():Void {
		installation();
		withoutCasters();
		defaultSunAfterShadows();
		spriteWithoutModels();
		square();
		kinds();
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
