import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.BlendMode;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Scene;
import helix.gyre.Sprite3d;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.SurfaceShaders;
import helix.math.Vector3;
import helix.platform.Blend;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;
import helix.services.shaders.Shader;

/** Checks Gyre's surface shaders (RENDERER.md step 10) over the platform's fakes and a stand-in GPU that records its draws: a surface
	compiled into its fourteen programs, its `vertex` function found or not; the surface shaders installed by the first `createShader`,
	and a shader that isn't a surface's refused; a material shaded by its surface shader drawn through the shader's lit or unlit
	program, skinned, mirrored, blended by alpha or added, and through the shadowed lit program and the shader's casters once a light
	casts shadows; the material's values written into a draw, 0 for one that isn't set, a color in linear light, the seconds played;
	the instance uniforms read from the file and their values in each instance's record (the model's, its skeleton's owner's, the
	material's, or 0), a plain uniform set on a model ignored, and 200 models with different values in one draw; the shader retained by its
	materials, a copy of a material retaining its shader and values, the programs disposed with the shader's release, and a program
	replaced in place created again at its next draw; and sprites drawn with a material as squares of the models' pass, by its values or
	its surface shader, in its blend, at their region. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(helix.services.shaders)
class SurfaceTests {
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
	static var app:Application;
	static var decoder:PaintedDecoder;

	// The fakes an application is constructed over: a window 100 by 75, the skinning tests' model file and an image of 4 by 2.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model(false)));
		files.files.set("mapped.gltf", Bytes.ofString(mappedFile()));
		files.files.set("late.png", Bytes.ofString("4x4 ffffffff"));
		files.files.set("sheet.png", Bytes.ofString("4x2 ff0000ff"));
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

	// The skinned file with a material of every texture, all one image.
	static function mappedFile():String {
		var file:Dynamic = haxe.Json.parse(SkinnedFiles.model(false));
		file.images = [{uri: "sheet.png"}];
		file.textures = [{source: 0}];
		file.materials = [
			{
				pbrMetallicRoughness: {metallicRoughnessTexture: {index: 0}},
				normalTexture: {index: 0, scale: .5},
				occlusionTexture: {index: 0, strength: .25},
				emissiveTexture: {index: 0},
				emissiveFactor: [1, 1, 1]
			}
		];
		for (mesh in (file.meshes : Array<Dynamic>))
			for (primitive in (mesh.primitives : Array<Dynamic>))
				primitive.material = 0;
		return haxe.Json.stringify(file);
	}

	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Surfaces", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// The next frame's draws into shadow maps and onto the screen.
	static var casterDraws:Array<Dynamic>;
	static var screenDraws:Array<Dynamic>;

	static function drawn():Void {
		graphics.forget();
		frame();
		casterDraws = [for (d in graphics.draws) if (d.pipeline.depthOnly) d];
		screenDraws = [
			for (d in graphics.draws)
				if (!d.pipeline.depthOnly && d.pipeline.depthTest == LessEqual) d
		];
	}

	// The compiled shaders of a surface shader's fourteen programs.
	static function programsOf(shader:Shader):Array<Shader>
		return SurfaceShaders.sets.get(shader);

	// Whether a draw is drawn through a program of a shader: its pipeline's program's source is the shader's.
	static function drawnBy(draw:Dynamic, shader:Shader):Bool
		return graphics.shaders.get(draw.pipeline.shader) == shader.source;

	// A float of a draw's uniform, read by a shader's reflection.
	static function uniform(draw:Dynamic, shader:Shader, name:String, component = 0):Float {
		var place = shader.findUniformPlace(shader.getUniform(name));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset + component * 4);
	}

	// A float of an instance's values in a draw's records: its instance values' component.
	static function instanceValue(draw:Dynamic, instance:Int, component = 0):Float {
		var records:Bytes = draw.instances;
		var offset:Int = draw.bufferOffsets[1], first:Int = draw.firstInstance;
		return records.getFloat(offset + (first + instance) * ModelPass.RECORD_BYTES + ModelPass.INSTANCE_VALUES + component * 4);
	}

	// Whether a draw's pipeline reads the records' instance values.
	static function readsValues(draw:Dynamic):Bool {
		var attributes:Array<Dynamic> = draw.pipeline.buffers[1].attributes;
		return Lambda.exists(attributes, a -> a.offset == ModelPass.INSTANCE_VALUES && a.format == helix.platform.VertexFormat.Float4);
	}

	// The boxes' mesh, one for each application.
	static var boxMesh:Null<MeshData> = null;
	static var boxOf:Null<Application> = null;

	// A box of a material at a place, every box of an application one mesh.
	static function box(scene:LayeredScene, material:ResourceHandle<Material3d>, x:Float, y:Float, z:Float):Model3d {
		if (boxOf != app) {
			boxOf = app;
			boxMesh = MeshData.fromBox(1, 1, 1);
		}
		var model = scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(boxMesh), material));
		model.transform.position.set(x, y, z);
		return model;
	}

	static function compiled():Void {
		var flash = Material3d.compileSurface("shaders/flash.glsl");
		var sway = Material3d.compileSurface("shaders/sway.glsl");
		check(SurfaceShaders.isSurface(flash) && programsOf(flash).length == 14 && programsOf(flash)[0] == flash,
			"a surface compiles into fourteen programs, the first standing for them");
		check(Material3d.compileSurface("shaders/flash.glsl") == flash, "a surface compiled twice is the same shader");
		check(sway.findAttribute("instanceValues") != null && !sway.hasUniform("lift"), "a vertex function is found and called");
		check(flash.getUniform("shift").active && flash.getUniform("glow").type == Vec4, "the file's loose uniforms are the program's");
		check(!flash.hasUniform("flash") && !flash.hasUniform("tone") && flash.findAttribute("instanceValues") != null,
			"the file's instance uniforms are read from the records, not uniforms");
		check(SurfaceShaders.instanceNames.get(flash).join(",") == "flash,tone"
			&& SurfaceShaders.instanceSizes.get(flash).join(",") == "1,3"
			&& SurfaceShaders.instanceNames.get(sway).join(",") == "lift",
			"the instance uniforms are registered in their order, with their sizes");
		check(programsOf(flash)[SurfaceShaders.CASTER].getUniform("shift").active, "a caster runs the surface, for what it discards");
		var read = InstanceReadings.read();
		check(read == "flash,tone|1,3|#define GYRE_INSTANCE_VALUES(v) flash = v.x; tone = v.yzw; \n|true|crowded.glsl:6|together.glsl:2|matrix.glsl:2|named.glsl:3|true|/inside|true|fourth.glsl:4|pair.glsl:2",
			'instance uniforms are read from the preprocessed tokens, through #ifdef and macros and across lines, with the defines stated, and a fifth float, a mat4 or another use of instance refused at its line ($read)');
		// The file is read for each stage of each program, with that one's defines.
		var staged = programsOf(Material3d.compileSurface("shaders/staged.glsl"));
		var has = (program:Int, name:String) -> staged[program].hasUniform(name) && staged[program].getUniform(name).active;
		check(has(SurfaceShaders.LIT, "inFragment") && has(SurfaceShaders.LIT, "inVertex") && has(SurfaceShaders.UNLIT, "inFragment"),
			"a line under a stage's define is compiled in that stage");
		check(has(SurfaceShaders.LIT, "whenLit")
			&& !staged[SurfaceShaders.UNLIT].hasUniform("whenLit")
			&& has(SurfaceShaders.LIT_SKINNED, "whenSkinned")
			&& !staged[SurfaceShaders.LIT].hasUniform("whenSkinned")
			&& has(SurfaceShaders.CASTER, "whenCast")
			&& !staged[SurfaceShaders.LIT].hasUniform("whenCast")
			&& has(SurfaceShaders.SHADOWED_SKINNED, "whenLit")
			&& has(SurfaceShaders.SHADOWED_SKINNED, "whenSkinned")
			&& has(SurfaceShaders.SHADOWED, "whenReceiving")
			&& !staged[SurfaceShaders.LIT].hasUniform("whenReceiving"),
			"a line under a program's define is compiled in the programs that define it");
		check(programsOf(sway)[SurfaceShaders.CASTER_SKINNED].hasSampler("bonePalette")
			&& programsOf(sway)[SurfaceShaders.SHADOWED].hasSampler("shadowMap")
			&& !programsOf(sway)[SurfaceShaders.LIT].hasSampler("shadowMap"),
			"the skinned programs read the bone palette, the shadowed ones the shadow map");
		check(flash.filePath == "shaders/flash.lit.shader"
			&& programsOf(flash)[SurfaceShaders.UNLIT_SKINNED].filePath == "shaders/flash.unlit_skinned.shader",
			"each program has a file, which a development build watches");
	}

	static function installation():Void {
		var scene = started();
		var resources = app.resources;
		box(scene, resources.createMaterial3d(), 0, 0, -5);
		drawn();
		check(app.renderer.installedSurfaces == null, "the surface shaders aren't installed by a material without one");
		check(refused(() -> resources.createShader(Type.createEmptyInstance(Shader))), "a shader that isn't a surface shader is refused");
		check(refused(() -> resources.createMaterial3d(cast resources.createMeshData(MeshData.fromBox(1, 1, 1)))), "a handle that isn't a shader's is refused");
		var flash = Material3d.compileSurface("shaders/flash.glsl");
		var handle = resources.createShader(flash);
		check(app.renderer.installedSurfaces != null
			&& ModelPass.surfaceProgram != null, "the first createShader installs the surface shaders");
		check(resources.createShader(flash) == handle && handle.resource == flash, "a second createShader returns the same handle");
		var material = resources.createMaterial3d(handle);
		check(material.resource.shaderHandle == handle
			&& ResourceTable.entryOf(handle.toInt()).uses == 1, "a material retains its shader");
		var copy = resources.cloneMaterial3d(material);
		check(copy.resource.shaderHandle == handle && ResourceTable.entryOf(handle.toInt()).uses == 2, "a copy retains its shader too");
		var plain = resources.cloneMaterial3d(resources.createMaterial3d(), handle);
		check(plain.resource.shaderHandle == handle, "cloneMaterial3d shades the copy by the shader passed to it");
	}

	static function drawing():Void {
		var scene = started();
		var resources = app.resources;
		var flash = Material3d.compileSurface("shaders/flash.glsl");
		var programs = programsOf(flash);
		var handle = resources.createShader(flash);
		var material = resources.createMaterial3d(handle);
		var a = box(scene, material, -1, 0, -5),
			b = box(scene, material, 1, 0, -5);
		b.transform.scale.set(-1, 1, 1);
		drawn();
		check(screenDraws.length == 2 && drawnBy(screenDraws[0], programs[SurfaceShaders.LIT]),
			"a lit material with a surface shader is drawn through the shader's lit program");
		check(!screenDraws[0].pipeline.clockwise
			&& screenDraws[1].pipeline.clockwise
			&& drawnBy(screenDraws[1], programs[SurfaceShaders.LIT]),
			"a mirrored model is drawn through the same program, its faces wound the other way");
		b.transform.scale.set(1, 1, 1);
		material.resource.setShaderValue("flash", .5);
		material.resource.setShaderValue("shift", 1, 2, 3);
		material.resource.setShaderColor("glow", 0x80bc0000);
		system.now = 0;
		drawn();
		var lit = programs[SurfaceShaders.LIT];
		check(screenDraws.length == 1 && screenDraws[0].instanceCount == 2, "models of one mesh and one material are one draw");
		var d = screenDraws[0];
		check(near(uniform(d, lit, "shift", 2), 3), "the material's values are written");
		check(readsValues(d) && near(instanceValue(d, 0), .5) && near(instanceValue(d, 1), .5) && near(instanceValue(d, 1, 1), 0),
			"an instance uniform a model doesn't set is the material's value in its record, 0 when the material doesn't set it either");
		check(near(uniform(d, lit, "glow"), 0.5029, 1e-3) && near(uniform(d, lit, "glow", 3), 128 / 255, 1e-6),
			"a color is written in linear light, its alpha 0 to 1");
		check(material.resource.getShaderColor("glow") == 0x80bc0000
			&& material.resource.getShaderValue("shift").z == 3, "the values are read as set");
		check(near(uniform(d, lit, "gyreTime"), app.playClock.seconds, 1e-3)
			&& app.playClock.seconds > 0, "the seconds played are written");
		a.setShaderValue("flash", .75);
		a.setShaderValue("tone", 1, 2, 3);
		check(a.getShaderValue("flash").x == .75 && b.getShaderValue("flash").x == 0 && a.getShaderValue("tone").z == 3, "a model's values are its own");
		a.setShaderValue("corner", 1, 2, 3, 4);
		var corner = a.getShaderValue("corner", new helix.math.Vector4());
		check(corner.x == 1 && corner.w == 4 && a.getShaderValue("tone").w == 0, "a value's four components are retained, unset ones 0");
		drawn();
		check(screenDraws.length == 1 && screenDraws[0].instanceCount == 2, "models with values of their own are still one draw");
		var values = [for (i in 0...2) instanceValue(screenDraws[0], i)];
		values.sort(Reflect.compare);
		check(near(values[0], .5) && near(values[1], .75), 'the model\'s value is in its record over the material\'s ($values)');
		var tones = [for (i in 0...2) instanceValue(screenDraws[0], i, 3)];
		tones.sort(Reflect.compare);
		check(near(tones[0], 0) && near(tones[1], 3), 'a vec3 follows the float in the record ($tones)');
		a.setShaderValue("flash", .5);
		a.setShaderValue("tone", 0, 0, 0);
		drawn();
		check(screenDraws.length == 1 && screenDraws[0].instanceCount == 2, "a model's values set back are still one draw");
		a.setShaderValue("shift", 9, 9, 9);
		drawn();
		check(screenDraws.length == 1 && near(uniform(screenDraws[0], lit, "shift", 1), 2), "a plain uniform set on a model is ignored");
		var other = resources.createMaterial3d(handle);
		var c = box(scene, other, 0, 2, -5);
		drawn();
		var otherDraw = [for (s in screenDraws) if (s.instanceCount == 1) s];
		check(otherDraw.length == 1 && near(uniform(otherDraw[0], lit, "shift"), 0) && near(instanceValue(otherDraw[0], 0), 0),
			"a value a material doesn't set is 0, and so is an instance value the model doesn't set either");
		other.resource.lit = false;
		drawn();
		check([for (s in screenDraws) if (drawnBy(s, programs[SurfaceShaders.UNLIT])) s].length == 1,
			"an unlit material is drawn through the shader's unlit program");
		other.resource.blend = BlendMode.Alpha;
		drawn();
		var blended = [for (s in screenDraws) if (s.pipeline.blend == Blend.ALPHA) s];
		check(blended.length == 1 && drawnBy(blended[0], programs[SurfaceShaders.UNLIT]) && !blended[0].pipeline.depthWrite,
			"a material blended by alpha is drawn through its program after the opaque ones");
		other.resource.blend = BlendMode.Add;
		drawn();
		check([
			for (s in screenDraws)
				if (s.pipeline.blend == helix.gyre.renderer.SurfaceBlend.GLOWING && drawnBy(s, programs[SurfaceShaders.UNLIT])) s
		].length == 1, "an added material is drawn through its program");
		c.dispose();

		// 200 models of one mesh and one material, each with a value of its own, are one draw.
		var crowd = resources.createMaterial3d(handle);
		var many = [
			for (i in 0...200) {
				var m = box(scene, crowd, (i % 20) * .1 - 1, Std.int(i / 20) * .1 - .5, -8);
				m.setShaderValue("flash", i / 200);
				m;
			}
		];
		drawn();
		var crowdDraws = [for (s in screenDraws) if (s.instanceCount == 200) s];
		var distinct = new Map<Int, Bool>();
		if (crowdDraws.length == 1)
			for (i in 0...200)
				distinct.set(Math.round(instanceValue(crowdDraws[0], i) * 200), true);
		check(crowdDraws.length == 1 && [for (k in distinct.keys()) k].length == 200,
			'200 models with different values are one draw, each record its own value (${screenDraws.length} draws)');
		for (m in many)
			m.dispose();
		resources.release(crowd);

		// A program replaced in place is created again at its next draw; the programs are disposed with the shader's release.
		var before = screenDraws.length;
		var programsBefore = [for (k in graphics.shaders.keys()) k].length;
		lit.reloaded();
		drawn();
		check(screenDraws.length > 0 && drawnBy(screenDraws[0], lit) && [for (k in graphics.shaders.keys()) k].length == programsBefore,
			"a program replaced in place is created again at its next draw");
		a.dispose();
		b.dispose();
		resources.release(material);
		resources.release(other);
		resources.release(handle);
		drawn();
		check(refused(() -> handle.ready), "the shader is released with its last use");
		check(![for (s in graphics.shaders) s].contains(lit.source), "its programs are disposed with it");
	}

	// A material's textures besides its base color's.
	static function maps():Void {
		var scene = started();
		var resources = app.resources;
		var handle = resources.createMaterial3d();
		var m = handle.resource;
		check(m.normalScale == 1 && m.occlusionStrength == 1 && !m.mapped, "a material doesn't have other textures at first");
		m.normalScale = -1;
		m.occlusionStrength = 2;
		check(m.normalScale == 0 && m.occlusionStrength == 1, "the normal map's scale and the occlusion's strength are clamped");
		m.metallic = .5;
		m.normalScale = .75;
		m.occlusionStrength = .25;
		var drawnBox = box(scene, handle, 0, 0, -5);
		drawn();
		var plain = graphics.shaders.get(screenDraws[0].pipeline.shader);
		check(screenDraws.length == 1 && plain == ModelPass.litShader().source, "a material without other textures is drawn through the lit program");

		var image = resources.loadImageData("sheet.png");
		m.normalImageHandle = image;
		check(!image.ready && app.renderer.useModelPass().resolve(m, app) == 0, "a surface isn't drawn while its normal map loads");
		for (_ in 0...3)
			frame();
		drawn();
		var mapped = ModelPass.mappedShader();
		var d = screenDraws[0];
		check(screenDraws.length == 1 && drawnBy(d, mapped), "a material with a normal map is drawn through the mapped program");
		var normal = d.textures[mapped.findSampler("surfaceNormal").slot],
			values = d.textures[mapped.findSampler("surfaceMetallicRoughness").slot];
		check(normal != 0 && values != 0 && normal != values && d.textures[mapped.findSampler("surfaceOcclusion").slot] == values,
			"the normal map is bound, and a white texel in place of the others");
		check(near(uniform(d, mapped, "surfaceMaterial"), .5)
			&& near(uniform(d, mapped, "surfaceMaterial", 2), .75)
			&& near(uniform(d, mapped, "surfaceMaterial", 3), .25),
			"its scale and the occlusion's strength are written");
		var entry = ResourceTable.entryOf(image.toInt()), uses = entry.uses;
		var copy = resources.cloneMaterial3d(handle);
		check(copy.resource.normalImageHandle == image
			&& copy.resource.normalScale == .75
			&& copy.resource.mapped
			&& entry.uses == uses + 1,
			"a copy has the normal map and retains it");
		resources.release(copy);
		check(entry.uses == uses, "a released material's use of its normal map ends");

		m.metallicRoughnessImageHandle = resources.loadImageData("missing.png");
		for (_ in 0...3)
			frame();
		drawn();
		check(screenDraws.length == 1 && screenDraws[0].textures[mapped.findSampler("surfaceMetallicRoughness").slot] == values,
			"a texture whose load failed is left out");
		m.lit = false;
		drawn();
		check(screenDraws.length == 1 && drawnBy(screenDraws[0], ModelPass.shader()), "an unlit material doesn't read them");
		m.lit = true;

		// Through a surface shader, which reads those the material has.
		var flash = Material3d.compileSurface("shaders/flash.glsl"),
			lit = programsOf(flash)[SurfaceShaders.LIT];
		var shaded = resources.cloneMaterial3d(handle, resources.createShader(flash));
		drawnBox.dispose();
		drawnBox = box(scene, shaded, 0, 0, -5);
		drawn();
		d = screenDraws[0];
		check(drawnBy(d, lit)
			&& d.textures[lit.findSampler("surfaceNormal").slot] == normal, "a surface shader's program binds the normal map");
		check(near(uniform(d, lit, "surfaceMaps"), 0)
			&& near(uniform(d, lit, "surfaceMaps", 1), 1)
			&& near(uniform(d, lit, "surfaceMaps", 2), 0),
			"and is written which there are");
		var glowing = shaded.resource;
		glowing.emissive = 0xffffffff;
		glowing.emissiveImageHandle = image;
		drawn();
		d = screenDraws[0];
		check(d.textures[lit.findSampler("surfaceEmission").slot] == normal
			&& near(uniform(d, lit, "surfaceMaps", 3), 1)
			&& near(uniform(d, lit, "surfaceEmissive"), 1),
			"its emissive image is bound, and multiplies the emitted color");
		glowing.emissiveImageHandle = resources.loadImageData("missing-lamps.png");
		for (_ in 0...3)
			frame();
		drawn();
		check(screenDraws.length == 1 && near(uniform(screenDraws[0], lit, "surfaceEmissive"), 0), "one whose load failed doesn't emit");

		// A file's own, skinned.
		var data = resources.loadModelData("mapped.gltf");
		for (_ in 0...6)
			frame();
		drawnBox.dispose();
		var model = scene.world.root.add(new Model3d(data));
		model.transform.position.set(0, 0, -5);
		var own = model.meshes[0].materialHandle.resource;
		check(own.mapped && own.metallic == 1 && near(own.normalScale, .5) && near(own.occlusionStrength, .25),
			"a file's textures and their scales are read from the file");
		check(own.fileNormalHandle != ResourceHandle.none
			&& own.fileMetallicRoughnessHandle == own.fileNormalHandle
			&& own.fileOcclusionHandle == own.fileNormalHandle
			&& own.fileEmissiveHandle == own.fileNormalHandle
			&& own.emissive == 0xffffffff,
			"one image is one resource");
		drawn();
		check(screenDraws.length > 0 && screenDraws[0].textures.length >= 4, "a skinned model of the file is drawn with its textures");
	}

	static function skinnedAndShadowed():Void {
		var scene = started();
		var resources = app.resources;
		var sway = Material3d.compileSurface("shaders/sway.glsl");
		var programs = programsOf(sway);
		var swaying = resources.createShader(sway);
		var data:ResourceHandle<ModelData> = resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var warden = scene.world.root.add(new Model3d(data));
		warden.transform.position.set(0, -1, -5);
		warden.animator.base.play("Wave");
		var swayed = resources.cloneMaterial3d(warden.meshes[0].materialHandle, swaying);
		warden.materialHandle = swayed;
		warden.setShaderValue("lift", .25);
		// A second warden bound to the first's skeleton uses its owner's value, and a third its own over its owner's.
		var bound = warden.add(new Model3d(data));
		bound.materialHandle = swayed;
		var own = warden.add(new Model3d(data));
		own.materialHandle = swayed;
		check(bound.bindSkeleton(warden) && own.bindSkeleton(warden), "the wardens are bound to the first's skeleton");
		own.setShaderValue("lift", .1);
		swayed.resource.setShaderValue("lift", .05);
		var crate = box(scene, resources.createMaterial3d(swaying), 2, -1, -5);
		var unbound = scene.world.root.add(new Model3d(data));
		unbound.materialHandle = swayed;
		unbound.transform.position.set(-2, -1, -5);
		unbound.animator.base.play("Wave");
		drawn();
		var skinnedDraws = [for (s in screenDraws) if (drawnBy(s, programs[SurfaceShaders.LIT_SKINNED])) s];
		check(skinnedDraws.length == 1 && skinnedDraws[0].instanceCount == 4,
			'skinned models with a surface shader are drawn through its skinned program, with different values in one draw (${skinnedDraws.length} draws)');
		var skinned = skinnedDraws[0];
		var lifts = [for (i in 0...4) instanceValue(skinned, i)];
		lifts.sort(Reflect.compare);
		check(readsValues(skinned) && near(lifts[0], .05) && near(lifts[1], .1) && near(lifts[2], .25) && near(lifts[3], .25),
			'the records contain the model\'s own value, its owner\'s, then the material\'s ($lifts)');
		var crateDraw = [for (s in screenDraws) if (drawnBy(s, programs[SurfaceShaders.LIT])) s];
		check(crateDraw.length == 1 && near(instanceValue(crateDraw[0], 0), 0), "a model of a material without the value records 0");
		bound.dispose();
		own.dispose();
		unbound.dispose();
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		drawn();
		check([for (s in screenDraws) if (drawnBy(s, programs[SurfaceShaders.ONE_SHADOWED])) s].length == 1 && [
			for (s in screenDraws)
				if (drawnBy(s, programs[SurfaceShaders.ONE_SHADOWED_SKINNED])) s
		].length == 1, "once a light casts shadows, the shader's lit programs are its shadowed ones");
		var shadowed = [for (s in screenDraws) if (drawnBy(s, programs[SurfaceShaders.ONE_SHADOWED])) s][0];
		var program = app.renderer.installedSurfaces.copies.get(swaying.toInt())[SurfaceShaders.ONE_SHADOWED];
		check(shadowed.textures[program.shadowSlot] == app.renderer.installedShadows.map, "a shadowed surface binds the shadow map");
		var static_ = [for (s in casterDraws) if (drawnBy(s, programs[SurfaceShaders.CASTER])) s];
		var moving = [
			for (s in casterDraws)
				if (drawnBy(s, programs[SurfaceShaders.CASTER_SKINNED])) s
		];
		check(static_.length == 1 && moving.length == 1, 'the casters are drawn through the shader\'s casters (${casterDraws.length} caster draws)');
		check(readsValues(moving[0]) && near(instanceValue(moving[0], 0), .25) && static_[0].pipeline.depthWrite,
			"a caster's record contains the model's value, so its shadow moves as it does");
		var casterProgram = app.renderer.installedSurfaces.copies.get(swaying.toInt())[SurfaceShaders.CASTER];
		check(casterProgram.surfaceSlot < 0
			|| static_[0].textures[casterProgram.surfaceSlot] != 0, "a caster binds the material's texture");
		// A surface shader that leaves its vertices where they are and its pixels drawn casts through the shadows' own casters.
		var tint = Material3d.compileSurface("shaders/tint.glsl");
		var tinting = resources.createShader(tint);
		var tinted = box(scene, resources.createMaterial3d(tinting), -2, -1, -5);
		var walker = scene.world.root.add(new Model3d(data));
		walker.materialHandle = resources.cloneMaterial3d(warden.meshes[0].materialHandle, tinting);
		walker.transform.position.set(-3.5, -1, -5);
		walker.animator.base.play("Wave");
		drawn();
		var shadows = app.renderer.installedShadows;
		check(programsOf(tint)[SurfaceShaders.CASTER] == null && programsOf(tint)[SurfaceShaders.CASTER_SKINNED] == null,
			"a surface without a vertex function and without a discard is compiled without casters");
		check([
			for (s in screenDraws)
				if (drawnBy(s, programsOf(tint)[SurfaceShaders.ONE_SHADOWED])) s
		].length == 1 && [
			for (s in screenDraws)
				if (drawnBy(s, programsOf(tint)[SurfaceShaders.ONE_SHADOWED_SKINNED])) s
		].length == 1, "and is drawn through its own lit programs");
		var plain = [
			for (s in casterDraws)
				if (shadows.program != null && drawnBy(s, shadows.program.shader)) s
		];
		var posed = [
			for (s in casterDraws)
				if (shadows.skinnedProgram != null && drawnBy(s, shadows.skinnedProgram.shader)) s
		];
		check(plain.length == 1 && posed.length == 1 && !readsValues(posed[0]),
			'and casts through the shadows\' own casters, which read positions alone (${plain.length} and ${posed.length} of ${casterDraws.length} caster draws)');
		check([for (s in casterDraws) if (drawnBy(s, programs[SurfaceShaders.CASTER])) s].length == 1 && [
			for (s in casterDraws)
				if (drawnBy(s, programs[SurfaceShaders.CASTER_SKINNED])) s
		].length == 1, "beside the casters of a shader that moves its vertices");
		tinted.dispose();
		walker.dispose();
		crate.dispose();
	}

	static function sprites():Void {
		var scene = started();
		var resources = app.resources;
		var sheet = resources.loadImageData("sheet.png");
		for (_ in 0...2)
			frame();
		var glow = resources.createMaterial3d();
		glow.resource.lit = false;
		var bar = scene.world.root.add(new Sprite3d(sheet, 2, 1));
		bar.transform.position.set(1, 2, -10);
		bar.tint = 0xff20e040;
		bar.setRegion(2, 0, 2, 2);
		bar.materialHandle = glow;
		check(ResourceTable.entryOf(glow.toInt()).uses == 1 && ModelPass.addSprites != null,
			"a sprite retains its material, and the first installs the sprites with materials");
		drawn();
		check(screenDraws.length == 1 && screenDraws[0].pipeline.buffers[1].stride == 72 && screenDraws[0].pipeline.depthWrite,
			"an opaque material's sprite is a part of the models' pass, writing the depth");
		var d = screenDraws[0];
		var records:Bytes = d.instances,
			at:Int = d.bufferOffsets[1] + d.firstInstance * 72;
		check(near(records.getFloat(at), 2)
			&& near(records.getFloat(at + 20), 1)
			&& near(records.getFloat(at + 12), 0)
			&& near(records.getFloat(at + 28), 1.5)
			&& near(records.getFloat(at + 44), -10),
			"its square is its size along the camera's right and up, placed at its anchor");
		check(records.getInt32(at + 48) == 0xff40e020 | 0, "its color is its tint");
		var vertices:Bytes = d.vertices;
		check(near(vertices.getFloat(24), .5)
			&& near(vertices.getFloat(28), 1)
			&& near(vertices.getFloat(36 * 2 + 24), 1)
			&& near(vertices.getFloat(36 * 2 + 28), 0),
			"its square's texture coordinates are its region's");
		var flash = Material3d.compileSurface("shaders/flash.glsl");
		var shaded = resources.createMaterial3d(resources.createShader(flash));
		shaded.resource.blend = BlendMode.Add;
		shaded.resource.setShaderValue("flash", .25);
		var spark = scene.world.root.add(new Sprite3d(null, 1, 1));
		spark.transform.position.set(-1, 0, -8);
		spark.materialHandle = shaded;
		drawn();
		var added = [
			for (s in screenDraws)
				if (s.pipeline.blend == helix.gyre.renderer.SurfaceBlend.GLOWING) s
		];
		check(added.length == 1 && drawnBy(added[0], programsOf(flash)[SurfaceShaders.LIT]) && near(instanceValue(added[0], 0), .25),
			"a sprite with a surface shader in the Add blend is drawn through the shader, added, with its material's instance value");
		bar.materialHandle = ResourceHandle.none;
		check(ResourceTable.entryOf(glow.toInt()).uses == 0, "a sprite's material replaced ends its use");
		drawn();
		check([for (s in screenDraws) if (s.pipeline.buffers[1].stride == 52) s].length == 1, "a sprite without a material is drawn as a sprite again");
		spark.dispose();
		check(ResourceTable.entryOf(shaded.toInt()).uses == 0, "a sprite's material's use ends with the sprite");
	}

	static function textures():Void {
		var scene = started();
		var resources = app.resources;
		var shader = Material3d.compileSurface("shaders/textured.glsl");
		check(programsOf(shader)[SurfaceShaders.CASTER] != null
			&& programsOf(shader)[SurfaceShaders.CASTER].hasSampler("holes")
			&& !shader.getUniform("gyreVertexTexture").active,
			"a file's textures are read by its fragment stages, its caster's too");
		var material = resources.createMaterial3d(resources.createShader(shader));
		box(scene, material, 0, 0, -5);
		drawn();
		var d = graphics.draws[graphics.draws.length - 1];
		var program = Lambda.find(programsOf(shader), s -> s != null && drawnBy(d, s));
		var white = app.renderer.installedModelPass.whiteTexture;
		var bound = (name:String) -> (d.textures : Array<Int>)[program.getSampler(name).slot];
		check(bound("paint") == white && bound("holes") == white, "a texture that isn't set is white");
		var paint = resources.createImageData(helix.services.images.ImageData.filled(4, 4, 0xffff0000));
		material.resource.setShaderTexture("paint", paint);
		material.resource.setShaderTexture("unknown", paint);
		check(material.resource.getShaderTexture("paint") == paint && material.resource.getShaderTexture("holes") == ResourceHandle.none,
			"a texture is read back as it was set");
		drawn();
		d = graphics.draws[graphics.draws.length - 1];
		check(bound("paint") == app.renderer.installedModelPass.surfaceTextures.texture(paint) && bound("holes") == white,
			"a texture is bound at its name's slot");
		var sampling:helix.platform.Sampling = (d.samplings : Array<helix.platform.Sampling>)[program.getSampler("paint").slot];
		check(sampling == ModelPass.SURFACE, "filtered and repeated as the material's own are");
		var copy = resources.cloneMaterial3d(material);
		check(copy.resource.getShaderTexture("paint") == paint, "a copy has the textures");
		// Retained by both materials past the scene's own use, and released with the last.
		resources.release(paint);
		check(paint.ready, "the materials retain the texture");
		material.resource.setShaderTexture("paint", ResourceHandle.none);
		material.resource.setShaderTexture("unknown", ResourceHandle.none);
		check(paint.ready, "the copy retains it alone");
		resources.release(copy);
		check(refused(() -> paint.ready), "it is released with its last use");
		decoder.hold = true;
		var late = resources.loadImageData("late.png");
		material.resource.setShaderTexture("holes", late);
		drawn();
		check(graphics.draws.length == 0, "the surface isn't drawn while its texture loads");
		decoder.hold = false;
		for (_ in 0...6)
			frame();
		drawn();
		d = graphics.draws[graphics.draws.length - 1];
		check(graphics.draws.length == 1 && bound("holes") == app.renderer.installedModelPass.surfaceTextures.texture(late),
			"and is drawn with it once it has loaded");
		var missing = resources.loadImageData("missing.png");
		material.resource.setShaderTexture("holes", missing);
		for (_ in 0...6)
			frame();
		drawn();
		d = graphics.draws[graphics.draws.length - 1];
		check(missing.failed && graphics.draws.length == 1 && bound("holes") == white, "a texture whose load failed is white");
	}

	static function main():Void {
		compiled();
		installation();
		drawing();
		maps();
		textures();
		skinnedAndShadowed();
		sprites();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
