import haxe.io.Bytes;
import helix.geometry.Mesh3d;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.BlendMode;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite3d;
import helix.gyre.renderer.HandleRanks;
import helix.gyre.renderer.KeySort;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.ShadowPasses;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;
import helix.services.models.ModelData;

/** Checks the order Gyre's renderer draws its opaque parts and its shadows' casters in: sorted by one key each, packed from their
	program's key (or whether a caster is skinned) and their material's, their values' and their mesh's ranks (`KeySort`,
	`HandleRanks`), the order equal to comparing the keys themselves, as the passes compared them before (the comparisons are retained here
	as the reference). Random parts of many programs, materials, values and meshes with ties, sprites' runs below the meshes; the ranks
	in their handles' order, without gaps, recycled as handles are released and their slots reused; the ranks a sort didn't read dropped
	when the ranks outgrow a key, and the comparisons sorting the parts when they still do. Then scenes drawn: lit, unlit and failed
	materials, mirrored models, surface shaders with values of their own, the robot's rigid and blended skinned parts, blended and added
	parts, sprites with materials, and a sun casting shadows, as models and materials are added and removed, each frame's order compared with the
	reference's for the screen's pass and the shadows' casters. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(SamplingTests)
class SortTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 160 by 90, the robot, an image and one that fails.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("robot.glb", SamplingTests.robotFile());
		files.files.set("sheet.png", Bytes.ofString("4x2 ff0000ff"));
		files.files.set("bad.png", Bytes.ofString("junk"));
		var window = new FakeWindow();
		window.logicalWidth = 160;
		window.logicalHeight = 90;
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
		graphics.forget();
		system.now += 1 / 60;
		app.frame();
	}

	// An application, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Sort", designWidth: 160, designHeight: 90});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// The seed of the tests' random numbers.
	static var seed = 12345;

	// A random integer from 0 to count less one.
	static function random(count:Int):Int {
		seed = (seed * 1103515245 + 12345) & 0x7fffffff;
		return (seed >> 8) % count;
	}

	// A handle at a slot and a generation, as the resources' table writes one.
	static function handleOf(slot:Int, generation:Int):Int
		return (generation << 20) | (slot + 1);

	// The reference: whether part a is drawn before part b, as the models' pass compared them.
	static function partBefore(pass:ModelPass, a:Int, b:Int):Bool {
		var programs = pass.programKeys;
		if (programs[a] != programs[b])
			return programs[a] < programs[b];
		var materials = pass.materialKeys;
		if (materials[a] != materials[b])
			return materials[a] < materials[b];
		var own = pass.ownKeys;
		if (own[a] != own[b])
			return own[a] < own[b];
		return pass.meshKeys[a] < pass.meshKeys[b];
	}

	// The reference: whether caster a is drawn before caster b, as the shadows' passes compared them.
	static function casterBefore(passes:ShadowPasses, a:Int, b:Int):Bool {
		var skinnedA = passes.bones[a] >= 0, skinnedB = passes.bones[b] >= 0;
		if (skinnedA != skinnedB)
			return skinnedB;
		var surfaces = passes.surfaceKeys;
		if (surfaces[a] != surfaces[b])
			return surfaces[a] < surfaces[b];
		var own = passes.ownKeys;
		if (own[a] != own[b])
			return own[a] < own[b];
		return passes.meshKeys[a] < passes.meshKeys[b];
	}

	// Indices sorted stably by a comparison: a merge sort, so equal indices retain their order.
	static function stableSorted(indices:Array<Int>, before:(Int, Int) -> Bool):Array<Int> {
		var sorted = indices.copy();
		haxe.ds.ArraySort.sort(sorted, (a, b) -> before(a, b) ? -1 : before(b, a) ? 1 : 0);
		return sorted;
	}

	static function same(a:Array<Int>, b:Array<Int>):Bool {
		if (a.length != b.length)
			return false;
		for (i in 0...a.length)
			if (a[i] != b[i])
				return false;
		return true;
	}

	// The ranks in their handles' order without gaps, each slot's rank its handle's.
	static function ranksHold(ranks:HandleRanks, what:String):Void {
		for (k in 0...ranks.count) {
			var handle = ranks.handles[k];
			check(k == 0 || ranks.handles[k - 1] < handle, '$what: rank $k is in its handle\'s order');
			var slot = HandleRanks.slotOf(handle);
			check(ranks.slotHandles[slot] == handle && ranks.slotRanks[slot] == k, '$what: rank $k is read through its slot');
		}
		var ranked = 0;
		for (h in ranks.slotHandles)
			if (h != 0)
				ranked++;
		check(ranked == ranks.count, '$what: each slot ranked is a rank\'s');
	}

	// A key sort compared with a stable sort by the keys, for random keys with ties, short and long, of few and many bits.
	static function keys():Void {
		var sort = new KeySort();
		for (round in 0...60) {
			var count = [0, 1, 2, 3, 15, 16, 17, 100, 1000, 3000][round % 10];
			var bits = [1, 3, 8, 9, 16, 17, 24, 31][random(8)];
			var distinct = 1 + random(round % 3 == 0 ? 4 : 400);
			var values = [
				for (_ in 0...distinct)
					random(1 << (bits > 30 ? 30 : bits)) | (bits == 31 && random(2) == 0 ? 1 << 30 : 0)
			];
			var drawn = [for (_ in 0...count) values[random(distinct)]];
			var indices = [for (i in 0...count) i];
			sort.fit(count);
			for (i in 0...count)
				sort.keys[i] = drawn[i];
			sort.sort(indices, count, bits);
			var expected = stableSorted([for (i in 0...count) i], (a, b) -> drawn[a] < drawn[b]);
			check(same(indices, expected), 'the key sort is stable and ordered ($count keys of $bits bits)');
		}
		check(KeySort.bitsFor(0) == 0 && KeySort.bitsFor(1) == 0 && KeySort.bitsFor(2) == 1 && KeySort.bitsFor(3) == 2 && KeySort.bitsFor(256) == 8
			&& KeySort.bitsFor(257) == 9,
			"the bits number the values");
	}

	// Handles ranked in their order, through their slots, recycled as their slots are reused, and dropped when a sort didn't read them.
	static function ranks():Void {
		var ranks = new HandleRanks();
		ranks.begin();
		var a = handleOf(5, 0), b = handleOf(2, 0), c = handleOf(9, 1);
		check(ranks.rankOf(a) == 0 && ranks.rankOf(b) == 0 && ranks.rankOf(c) == 2 && ranks.changed, "a handle is ranked at its place");
		check(ranks.rankOf(a) == 1 && ranks.rankOf(b) == 0 && ranks.count == 3, "the handles after it moved up a rank");
		ranksHold(ranks, "three handles");
		ranks.begin();
		check(ranks.rankOf(c) == 2 && !ranks.changed, "a ranked handle's rank is read without a change");
		var b2 = handleOf(2, 4);
		check(ranks.rankOf(b2) == 2 && ranks.count == 3 && ranks.changed, "a handle reusing a released handle's slot recycles its rank");
		check(ranks.rankOf(a) == 0 && ranks.rankOf(c) == 1, "the released handle's rank is recycled");
		ranksHold(ranks, "a slot reused");
		ranks.begin();
		ranks.rankOf(c);
		ranks.drop();
		check(ranks.count == 1 && ranks.rankOf(c) == 0 && ranks.changed, "the handles a sort didn't read are dropped");
		ranksHold(ranks, "dropped");
		check(ranks.rankOf(a) == 0 && ranks.rankOf(c) == 1, "a dropped handle is ranked again");

		// Handles ranked and released over many sorts: the ranks stay in order, without gaps, and recycled.
		var generations = [for (_ in 0...64) 0];
		for (round in 0...200) {
			ranks.begin();
			for (_ in 0...20) {
				var slot = random(64);
				if (random(4) == 0)
					generations[slot] = (generations[slot] + 1) & 2047;
				ranks.rankOf(handleOf(slot, generations[slot]));
			}
			check(ranks.count <= 64, "a slot has one rank");
			if (round % 50 == 49)
				ranksHold(ranks, 'round $round');
		}
	}

	// The models' pass's parts in random orders: many programs, materials, values and meshes, ties, sprites'
	// runs, and handles released and their slots reused, sorted by their keys as the reference compares them, then with keys too short for the ranks.
	static function parts():Void {
		started();
		var pass = app.renderer.useModelPass();
		var generations = [for (_ in 0...300) 0];
		var programs = [for (p in 0...32) if (p & ModelPass.PROGRAM != 3) p];
		for (round in 0...120) {
			var count = [1, 2, 5, 15, 16, 40, 300, 2000][round % 8];
			var materialPool = [for (_ in 0...1 + random(round % 4 == 0 ? 3 : 60)) random(150)];
			var meshPool = [for (_ in 0...1 + random(round % 5 == 0 ? 2 : 80)) 150 + random(150)];
			var sprites = random(3) == 0 ? 1 + random(6) : 0;
			// Some handles released and their slots reused.
			for (_ in 0...random(10))
				generations[random(300)]++;
			var total = count + random(count + 1);
			pass.leastMeshKey = 0;
			var opaque = [];
			for (i in 0...total) {
				pass.programKeys[i] = programs[random(programs.length)];
				var slot = materialPool[random(materialPool.length)];
				pass.materialKeys[i] = handleOf(slot, generations[slot]);
				pass.ownKeys[i] = random(4) == 0 ? 1 + random(round % 2 == 0 ? 3 : 1000) : 0;
				var mesh = meshPool[random(meshPool.length)];
				var meshKey = sprites > 0 && random(3) == 0 ? -1 - random(sprites) : handleOf(mesh, generations[mesh]);
				pass.meshKeys[i] = meshKey;
				if (meshKey < pass.leastMeshKey)
					pass.leastMeshKey = meshKey;
				// Parts left out of order stand for the blended ones.
				if (opaque.length < count && (total - i <= count - opaque.length || random(2) == 0))
					opaque.push(i);
			}
			for (k in 0...count)
				pass.order[k] = opaque[k];
			var expected = stableSorted(opaque, (a, b) -> partBefore(pass, a, b));
			pass.sortParts(count);
			check(same(pass.order.slice(0, count), expected), 'the parts are in the reference\'s order (round $round, $count parts)');
			if (round % 20 == 19) {
				ranksHold(pass.materialRanks, "materials");
				ranksHold(pass.meshRanks, "meshes");
				ranksHold(pass.ownRanks, "values");
			}
		}

		// The ranks outgrow the keys: those the sort didn't read are dropped, then the comparisons sort the parts.
		var count = 200;
		for (i in 0...count) {
			pass.programKeys[i] = programs[random(programs.length)];
			pass.materialKeys[i] = handleOf(1000 + random(4), 0);
			pass.ownKeys[i] = random(5) == 0 ? 7 : 0;
			pass.meshKeys[i] = handleOf(2000 + random(4), 0);
			pass.order[i] = i;
		}
		pass.leastMeshKey = 0;
		var expected = stableSorted([for (i in 0...count) i], (a, b) -> partBefore(pass, a, b));
		var before = pass.materialRanks.count;
		check(before > 4, "earlier sorts ranked more materials than this one reads");
		// 5 bits of program, 2 of material, 1 of values and 2 of mesh fit once the others are dropped.
		KeySort.keyBits = ModelPass.PROGRAM_BITS + 5;
		pass.sortParts(count);
		check(pass.materialRanks.count == 4 && pass.meshRanks.count == 4 && pass.ownRanks.count == 1,
			"the ranks the sort didn't read are dropped once they outgrow a key");
		check(same(pass.order.slice(0, count), expected), "the parts are in the reference's order after the ranks are dropped");
		for (i in 0...count)
			pass.order[i] = i;
		pass.materialKeys[0] = handleOf(1100, 0);
		expected = stableSorted([for (i in 0...count) i], (a, b) -> partBefore(pass, a, b));
		pass.sortParts(count);
		check(pass.materialRanks.count == 5, "a fifth material outgrows the key's 3 bits of material");
		check(same(pass.order.slice(0, count), expected), "the comparisons sort the parts when the ranks outgrow a key");
		KeySort.keyBits = 31;
		for (i in 0...count)
			pass.order[i] = i;
		pass.sortParts(count);
		check(same(pass.order.slice(0, count), expected), "the keys sort the parts again once they fit");
	}

	// The shadows' casters in random orders: skinned and not, with a surface material or without one, values and meshes, sorted by their keys as
	// the reference compares them, then with keys too short for the ranks.
	static function casters():Void {
		started();
		var pass = app.renderer.useModelPass();
		var passes = app.renderer.useShadows();
		var generations = [for (_ in 0...300) 0];
		for (round in 0...80) {
			var count = [1, 3, 15, 16, 17, 64, 500, 2000][round % 8];
			var materialPool = [for (_ in 0...1 + random(40)) random(150)];
			var meshPool = [for (_ in 0...1 + random(round % 3 == 0 ? 2 : 80)) 150 + random(150)];
			for (_ in 0...random(10))
				generations[random(300)]++;
			passes.count = count;
			for (i in 0...count) {
				passes.bones[i] = random(3) == 0 ? random(100) : -1;
				var slot = materialPool[random(materialPool.length)];
				var surface = random(3) == 0;
				passes.surfaceKeys[i] = surface ? handleOf(slot, generations[slot]) : 0;
				passes.ownKeys[i] = surface && random(3) == 0 ? 1 + random(50) : 0;
				var mesh = meshPool[random(meshPool.length)];
				passes.meshKeys[i] = handleOf(mesh, generations[mesh]);
				passes.order[i] = i;
			}
			var expected = stableSorted([for (i in 0...count) i], (a, b) -> casterBefore(passes, a, b));
			passes.sortCasters(pass);
			check(same(passes.order.slice(0, count), expected), 'the casters are in the reference\'s order (round $round, $count casters)');
		}
		var count = 100;
		for (i in 0...count) {
			passes.bones[i] = random(2) == 0 ? 0 : -1;
			passes.surfaceKeys[i] = random(2) == 0 ? handleOf(1000 + random(9), 0) : 0;
			passes.ownKeys[i] = 0;
			passes.meshKeys[i] = handleOf(2000 + random(9), 0);
			passes.order[i] = i;
		}
		passes.count = count;
		var expected = stableSorted([for (i in 0...count) i], (a, b) -> casterBefore(passes, a, b));
		KeySort.keyBits = 6;
		passes.sortCasters(pass);
		check(same(passes.order.slice(0, count), expected), "the comparisons sort the casters when the ranks outgrow a key");
		KeySort.keyBits = 31;
	}

	// A scene's opaque parts and casters as drawn this frame compared with the reference's order.
	static function drawnInOrder(what:String):Void {
		var pass = app.renderer.installedModelPass;
		var opaque = [
			for (i in 0...pass.partCount)
				if (!(pass.materials[i].blendState > ModelPass.OPAQUE && ModelPass.blendPart != null)) i
		];
		check(opaque.length == pass.opaqueCount, '$what: the opaque parts are counted (${opaque.length} of ${pass.partCount}, ${pass.opaqueCount})');
		var expected = stableSorted(opaque, (a, b) -> partBefore(pass, a, b));
		check(same(pass.order.slice(0, pass.opaqueCount), expected), '$what: the opaque parts are drawn in the reference\'s order');
		var passes = app.renderer.installedShadows;
		if (passes != null && passes.count > 0) {
			var casters = stableSorted([for (i in 0...passes.count) i], (a, b) -> casterBefore(passes, a, b));
			check(same(passes.order.slice(0, passes.count), casters), '$what: the casters are drawn in the reference\'s order');
		}
	}

	// Scenes of every kind of part, as models and materials are added and removed, drawn in the reference's order.
	static function scenes():Void {
		var scene = started();
		var resources = app.resources;
		var robot:ResourceHandle<ModelData> = resources.loadModelData("robot.glb");
		var sheet:ResourceHandle<ImageData> = resources.loadImageData("sheet.png");
		var bad:ResourceHandle<ImageData> = resources.loadImageData("bad.png");
		for (_ in 0...6)
			frame();
		check(robot.ready && sheet.ready && bad.failed, "the files are loaded");
		var flash = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
		var meshes = [
			for (k in 0...6)
				resources.createMesh3d(k % 2 == 0 ? Mesh3d.fromBox(.5 + k * .1, .5, .5) : Mesh3d.fromSphere(.4, 6 + k, 4))
		];
		var materials:Array<ResourceHandle<Material3d>> = [];
		var models:Array<Model3d> = [];
		var sprites:Array<Sprite3d> = [];
		// A material of a kind, or of a random kind: lit or unlit, textured, failed, blended or added, and a surface shader's or not.
		function material(kind = -1, shaded = false):ResourceHandle<Material3d> {
			var handle = shaded || kind < 0 && random(4) == 0 ? resources.createMaterial3d(flash) : resources.createMaterial3d();
			var m = handle.resource;
			m.lit = kind >= 0 || random(3) != 0;
			m.color = 0xff000000 | random(0xffffff);
			switch kind >= 0 ? kind : random(8) {
				case 0:
					m.textureHandle = bad;
				case 1:
					m.textureHandle = sheet;
				case 2:
					m.blend = BlendMode.Alpha;
				case 3:
					m.blend = BlendMode.Add;
				default:
			}
			materials.push(handle);
			return handle;
		}
		// A model of a mesh and a material at a place in view, mirrored or not.
		function place(material:ResourceHandle<Material3d>, x:Float, mirrored:Bool):Model3d {
			var model = scene.world.root.add(Model3d.fromMesh(meshes[random(meshes.length)], material));
			model.transform.position.set(x, 0, -8);
			if (mirrored)
				model.transform.scale.set(-1, 1, 1);
			models.push(model);
			return model;
		}
		// A model of a random kind, at a random place in view: a mesh's, mirrored or not, with values of its own or not, or a robot.
		function add():Void {
			var model:Model3d;
			if (random(4) == 0) {
				model = scene.world.root.add(new Model3d(robot));
				model.base.play(model.animationNames[0], 0);
				model.base.time = random(100) / 60;
				if (random(3) == 0)
					model.materialHandle = materials[random(materials.length)];
			} else
				model = scene.world.root.add(Model3d.fromMesh(meshes[random(meshes.length)], materials[random(materials.length)]));
			model.transform.position.set(random(9) - 4, random(5) - 2, -6 - random(10));
			if (random(4) == 0)
				model.transform.scale.set(-1, 1, 1);
			if (random(5) == 0)
				model.setFloat("flash", random(10) / 10);
			models.push(model);
		}
		// A sprite with a material, in one of three regions.
		function sprite(?material:ResourceHandle<Material3d>):Void {
			var s = scene.world.root.add(new Sprite3d(sheet, 1, 1));
			s.transform.position.set(random(9) - 4, random(5) - 2, -6 - random(10));
			s.setRegion(random(3), 0, 2, 2);
			s.materialHandle = material != null ? material : materials[random(materials.length)];
			sprites.push(s);
		}
		var plain = material(4),
			failed = material(0),
			shaded = material(4, true);
		for (_ in 0...12)
			material();
		place(plain, -3, false);
		place(plain, -2, true);
		place(failed, -1, false);
		place(shaded, 0, false).setFloat("flash", .5);
		place(shaded, 1, true);
		for (_ in 0...2) {
			var dancer = scene.world.root.add(new Model3d(robot));
			dancer.transform.position.set(3, -1, -8);
			dancer.base.play(dancer.animationNames[0], 0);
			models.push(dancer);
		}
		for (_ in 0...30)
			add();
		sprite(plain);
		sprite(plain);
		for (_ in 0...6)
			sprite();
		frame();
		drawnInOrder("a scene of every kind of part");
		var pass = app.renderer.installedModelPass;
		var kinds = new Map<Int, Bool>();
		for (k in 0...pass.opaqueCount)
			kinds.set(pass.programKeys[pass.order[k]], true);
		var skinned = false, rigid = false, mirrored = false, surface = false, failed = false, own = false, sprited = false;
		for (k in 0...pass.opaqueCount) {
			var part = pass.order[k], key = pass.programKeys[part];
			skinned = skinned || key & ModelPass.SKINNED != 0;
			rigid = rigid || key & ModelPass.SKINNED == 0 && pass.partModels[part] != null && pass.partModels[part].posing != null;
			mirrored = mirrored || key & ModelPass.MIRRORED != 0;
			surface = surface || key & ModelPass.SURFACE_SHADER != 0;
			failed = failed || key & ModelPass.PROGRAM == ModelPass.FAILED_PROGRAM;
			own = own || pass.ownKeys[part] != 0;
			sprited = sprited || pass.meshKeys[part] < 0;
		}
		check(skinned && rigid && mirrored && surface && failed && own && sprited,
			'the scene draws blended and rigid skinned, mirrored, surface, failed, own values\' and sprites\' parts ($skinned $rigid $mirrored $surface $failed $own $sprited)');
		check(pass.opaqueCount < pass.partCount, "the scene draws blended parts apart");
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		frame();
		drawnInOrder("under a sun casting shadows");
		check(app.renderer.installedShadows.count > 0, "the sun's shadows have casters");
		// Models, sprites and materials added and removed, their handles' slots reused by others.
		for (round in 0...40) {
			for (_ in 0...random(6)) {
				if (models.length == 0)
					break;
				var model = models.splice(random(models.length), 1)[0];
				model.dispose();
			}
			if (random(2) == 0 && sprites.length > 0)
				sprites.splice(random(sprites.length), 1)[0].dispose();
			for (_ in 0...random(3)) {
				if (materials.length <= 4)
					break;
				resources.release(materials.splice(random(materials.length), 1)[0]);
			}
			for (_ in 0...random(4))
				material();
			for (_ in 0...random(8))
				add();
			if (random(2) == 0)
				sprite();
			for (model in models)
				if (model.posing == null && random(6) == 0)
					model.parts[0].materialHandle = materials[random(materials.length)];
			frame();
			drawnInOrder('round $round');
		}
		ranksHold(pass.materialRanks, "the scene's materials");
		ranksHold(pass.meshRanks, "the scene's meshes");
	}

	static function main():Void {
		keys();
		ranks();
		parts();
		casters();
		scenes();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
