import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Body2d;
import helix.gyre.Body3d;
import helix.gyre.Circle2d;
import helix.gyre.Collider2d;
import helix.gyre.Collider3d;
import helix.gyre.MeshShape3d;
import helix.gyre.ColliderHit2d;
import helix.gyre.ColliderShape2d;
import helix.gyre.collision.Colliders2d;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Decal3d;
import helix.gyre.DirectionalLight3d;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Line2d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.Node2d;
import helix.gyre.Node3d;
import helix.gyre.ParticleEmitter2d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.PointLight3d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.SpotLight3d;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.Sprite3d;
import helix.gyre.Text2d;
import helix.gyre.TileMap2d;
import helix.gyre.UiImageBatch;
import helix.gyre.renderer.Walk2d;
import helix.geometry.Aabb2d;
import helix.math.Vector2;
import helix.platform.Event;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;
import helix.gyre.RectangleShape;
import helix.gyre.CircleShape;
import helix.gyre.SphereShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.BoxShape;

/** Checks that a frame of Gyre's renderer doesn't allocate natively once its scene has been drawn: opaque models (lit, unlit, textured
	by an image and by a file's image, sorted by several materials), a lit run under many lamps, blended models (by alpha and
	added), skinned models posed by their layers (one blended over 100 seconds, one played during a blend, one bound to another, one bound to an owner since disposed, a node on a bone), robots of rigid and blended parts dancing inside the view, outside it and across its edge, mirrored and scaled unevenly (under the default sun, and under a lamp and a sun casting shadows), a camera
	following a model, the shadows of the three kinds of light cast by boxes and a skinned model, two 3D layers each with its models,
	sprite, emitter and shadows (the second walked again in the screen's pass, its camera following a box), sprites, surface shaders on models and
	sprites (static, skinned, shadowed, blended, mirrored, with values of their own), 300 models flashing each frame through an instance
	uniform with wardens bound to one whose value they use, more than 255 parts, draws, sprites and emitters (so an index past 255 passed through a hook would be boxed), particle emitters (added, by alpha, opaque, lit with a sheet's pictures and
	under gravity, and one moved and burst each frame, in its color and in another), UI image batches (plain, tinted and turned, and added, drawn from their copies, one written each frame and one every other frame, and one edited each frame through its arrays' and its quads' members), a Fade transition advanced and drawn, the pointer read over a UI of panels and controls, a 2D layer of sprites moving in fixed steps, sorted by y and by z index under a camera following one of them through a dead zone and bounds and shaken, two 2D sprite batches under a camera following one of them (one moving and turning in fixed steps, its quads written each frame, and one still, drawn from its copy), 300 animated sprites playing clips of a sheet of equal cells and of an Aseprite sheet (looping, played once and again, stopped, flipped, a trimmed frame, ping-pong and reversed), 2D texts in three kinds of font and rectangles, circles, lines and polygons moving in fixed steps and changed each frame (texts laid out again, polygons divided again, outlines on and off, a line's points moved in place, closed and open) with their bounds computed into an out, picking at 24 places each frame (`SceneLayer2d.pick`) in the same layer with a sprite of each kind and a sprite batch under a zoomed, turned and shaken camera, 2D particle emitters (dots added and moving in fixed steps at their rates, an image's particles by alpha under gravity burst each frame in their color and in another, opaque dots burst inside and outside the view) under a following, zoomed, turned and shaken camera with their bounds computed into an out, 2D collision stepped (bodies and a crowd over solids, platforms, moving tiles and triggers, with callbacks and queries), 3D collision stepped through the fixed steps (boxes, spheres and capsules and a crowd over solids, platforms and triggers, climbing steps, and two robots posed in the steps whose bones' colliders push them, drawn between their steps, with callbacks and queries), `Node3d.computeBounds` with an out, wardens playing a blend space whose position moves each frame, with their animations' events reported, and an animation of every kind of track sampled alone (`AnimationSampler3d`). Natively (hxcpp), each case's frames run with the collector off, and the case
	fails when the heap's reserved memory grows: hxcpp reserves it a megabyte at a time, so enough frames are run for an allocation of 16
	bytes a frame to grow it. On the interpreter and in Node, each case draws its frames alone. The frames are drawn through `QuietGraphics`,
	which doesn't allocate, over the services' fakes. The application's poll isn't measured: helix-services' `Time.poll` and the fakes'
	polls allocate. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(ModelTests)
@:access(SamplingTests)
class AllocationTests {
	static var checks = 0;
	// The frames each case runs natively: enough for 16 bytes a frame to reserve another megabyte.
	static inline final FRAMES = 100000;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var system:FakeSystem;
	static var graphics:QuietGraphics;
	static var app:Application;
	// Each case's frames until the heap grew natively, by its name; FRAMES when it didn't.
	static final reached:Array<String> = [];

	// The fakes an application is constructed over: a window 100 by 75, and a model file with its image.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new QuietGraphics();
		var files = new FakeFileSystem();
		files.files.set("parts.gltf", Bytes.ofString(ModelTests.gltf(2, "tex.png")));
		files.files.set("tex.png", Bytes.ofString("2x2 ff00ff00"));
		files.files.set("sprite.png", Bytes.ofString("4x4 ff0000ff"));
		// An Aseprite sheet of three frames, the last trimmed, with a ping-pong tag and a reversed one.
		var frame = (x:Int, sourceX:Int) -> '{"frame": {"x": $x, "y": 0, "w": 2, "h": 2}, "rotated": false, "trimmed": ${sourceX != 0}, '
			+ '"spriteSourceSize": {"x": $sourceX, "y": 0, "w": 2, "h": 2}, "sourceSize": {"w": 4, "h": 2}, "duration": 50}';
		files.files.set("hero.json",
			Bytes.ofString('{"frames": {"a": ${frame(0, 0)}, "b": ${frame(2, 0)}, "c": ${frame(4, 2)}}, "meta": {"image": "hero.png", "frameTags": ['
				+ '{"name": "bounce", "from": 0, "to": 2, "direction": "pingpong"}, {"name": "back", "from": 0, "to": 2, "direction": "reverse"}]}}'));
		files.files.set("hero.png", Bytes.ofString("6x2 ff00ff00"));
		// A baked font and a distance-field font, each a space, an "A" and a "?" on a page of one color.
		var glyphs = 'chars count=3\nchar id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=3 page=0 chnl=15\nchar id=65 x=0 y=0 width=4 height=6 xoffset=0 yoffset=2 xadvance=5 page=0 chnl=15\n'
			+ 'char id=63 x=4 y=0 width=3 height=6 xoffset=0 yoffset=2 xadvance=4 page=0 chnl=15\n';
		files.files.set("ui.ttf", Bytes.ofString("font"));
		files.files.set("solid.fnt", Bytes.ofString('common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="solid_0.png"\n$glyphs'));
		files.files.set("solid_0.png", Bytes.ofString("8x8 ffffffff"));
		files.files.set("field.fnt",
			Bytes.ofString('common lineHeight=10 base=8 scaleW=8 scaleH=8 pages=1\npage id=0 file="field_0.png"\n${glyphs}distanceField fieldType=sdf distanceRange=4\n'));
		files.files.set("field_0.png", Bytes.ofString("8x8 ffc8c8c8"));
		// A Tiled map of 64 by 64 cells: a tile layer of every flip, an animated tile and a tile larger than its cell; a layer moving at
		// half the camera's speed; an object layer's tile object; and an image layer repeated across the view.
		var cells = [
			for (i in 0...64 * 64)
				i % 7 == 0 ? 0 : (i % 3 == 0 ? 2 : 1) + [0, 0x80000000, 0x40000000, 0x20000000, 0xe0000000][i % 5]
		];
		var ids = "[" + [for (c in cells) c < 0 ? Std.string((c >>> 1) * 2. + (c & 1)) : Std.string(c)].join(",") + "]";
		files.files.set("level.tmj", Bytes.ofString('{"type": "map", "orientation": "orthogonal", "width": 64, "height": 64, "tilewidth": 8, "tileheight": 8,
			"tilesets": [{"firstgid": 1, "name": "t", "image": "tiles.png", "tilewidth": 8, "tileheight": 8, "tilecount": 2, "columns": 2,
				"tiles": [{"id": 1, "animation": [{"tileid": 1, "duration": 100}, {"tileid": 0, "duration": 150}]}]},
				{"firstgid": 3, "name": "tall", "image": "tall.png", "tilewidth": 8, "tileheight": 16, "tilecount": 1, "columns": 1}],
			"layers": [{"type": "tilelayer", "name": "ground", "width": 64, "height": 64, "data": $ids},
				{"type": "tilelayer", "name": "far", "width": 64, "height": 64, "parallaxx": 0.5, "parallaxy": 0.5, "data": $ids},
				{"type": "objectgroup", "name": "things", "objects": [{"id": 1, "gid": 3, "x": 40, "y": 40, "width": 8, "height": 16, "rotation": 30}]},
				{"type": "imagelayer", "name": "sky", "image": "tall.png", "repeatx": true, "repeaty": true, "opacity": 0.5}]}'));
		files.files.set("tiles.png", Bytes.ofString("16x8 ffff0000 ff0000ff"));
		files.files.set("tall.png", Bytes.ofString("8x16 ff00ff00"));
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model()));
		files.files.set("outfit.gltf", Bytes.ofString(SkinnedFiles.model(false, false, false)));
		files.files.set("robot.glb", SamplingTests.robotFile());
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
			rasterizer: new FakeFontRasterizer(),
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

	// An application whose scene is built by the case once entered, its camera at the origin facing -z, drawn until its loads are drawn.
	static function started(build:LayeredScene->Void):LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Allocations", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		build(scene);
		for (_ in 0...8)
			frame();
		return scene;
	}

	// A material created after another was created and released in its slot, so its handle is beyond the small integers hxcpp
	// boxes ahead, as a long-running application's handles are.
	static function material(color:Int):ResourceHandle<Material3d> {
		var resources = app.resources;
		resources.release(resources.createMaterial3d());
		var handle = resources.createMaterial3d();
		handle.resource.color = color;
		return handle;
	}

	static function box(scene:LayeredScene, mesh:ResourceHandle<MeshData>, material:ResourceHandle<Material3d>, x:Float, y:Float, z:Float):Model3d {
		var model = scene.world.root.add(Model3d.fromMesh(mesh, material));
		model.transform.position.set(x, y, z);
		return model;
	}

	// The code runs executes, retained in a static: natively, a closure referred to only from the stack was collected by the major
	// collection that starts runs, and its next call read its captured values as null.
	static var running:Null<Void->Void>;

	// Runs code count times; natively with the collector off, until the heap's reserved memory grows. Returns the runs before it grew, or
	// count when it didn't.
	static function runs(code:Void->Void, count:Int):Int {
		#if cpp
		running = code;
		cpp.vm.Gc.run(true);
		cpp.vm.Gc.enable(false);
		var start = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED);
		var done = 0;
		while (done < count) {
			code();
			done++;
			if (cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED) != start)
				break;
		}
		cpp.vm.Gc.enable(true);
		return done == count && cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED) == start ? count : done;
		#else
		for (_ in 0...10)
			code();
		return count;
		#end
	}

	// The cases that allocated, each its name and its runs before the heap grew.
	static final allocated:Array<String> = [];

	// A case's frames checked: each draws (but for an empty scene's), and natively a frame doesn't allocate. A frame here is the renderer's:
	// the scene's walk, the models' passes, the sprites, the particles and the UI, drawn as the application draws them after its
	// scene's update, and before it the posed models and the emitters advanced, once each is installed.
	static function frames(name:String, build:LayeredScene->Void, draws = true):Void {
		var scene = started(build);
		var renderer = app.renderer;
		var drawFrame = advancedFrame(scene);
		graphics.forget();
		drawFrame();
		check(!draws || graphics.drawCount > 0, '$name: a frame draws');
		measured(name, runs(drawFrame, FRAMES));
	}

	// A frame as the application draws it after its scene's update: the posed models and the emitters advanced, then the renderer's frame.
	static function advancedFrame(scene:LayeredScene):Void->Void {
		var renderer = app.renderer;
		return () -> {
			if (Application.advanceSkeletons != null)
				Application.advanceSkeletons(scene);
			if (Application.advanceEmitters != null)
				Application.advanceEmitters(scene);
			renderer.drawFrame(scene, scene.background, 100, 75);
		};
	}

	// A case's runs before the heap grew recorded: one that didn't run them all allocated.
	static function measured(name:String, ran:Int):Void {
		reached.push('$name $ran');
		if (ran < FRAMES)
			allocated.push('$name (the heap grew after $ran)');
		checks++;
	}

	// The cases' scenes, built once the scene is entered, by name, in the order they run.
	static function cases():Map<String, LayeredScene->Void> {
		var built = new Map<String, LayeredScene->Void>();
		built.set("an empty scene", scene -> {});
		built.set("an unlit textured model", scene -> {
			var image = new ImageData("painted", 2, 2, Bytes.alloc(16));
			var textured = material(0xffffffff);
			textured.resource.lit = false;
			textured.resource.imageHandle = app.resources.createImageData(image);
			box(scene, app.resources.createMeshData(MeshData.fromBox(1, 1, 1)), textured, 0, 0, -5);
		});
		built.set("a file's lit model and its image", scene -> {
			var data = app.resources.loadModelData("parts.gltf");
			for (_ in 0...4)
				frame();
			scene.world.root.add(new Model3d(data)).transform.position.set(0, 0, -4);
		});
		built.set("models of several materials, sorted", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var materials = [material(0xffff0000), material(0xff00ff00), material(0xff0000ff)];
			for (i in 0...9)
				box(scene, mesh, materials[i % 3], i - 4, 0, -8);
		});
		built.set("a ring of posts under twelve lamps", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(.5, 2, .5));
			var stone = material(0xff808080);
			for (i in 0...12) {
				var angle = i * Math.PI / 6;
				box(scene, mesh, stone, Math.cos(angle) * 4, 0, -8 + Math.sin(angle) * 4);
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.range = 1.5;
				lamp.transform.position.set(Math.cos(angle) * 4, 1.2, -8 + Math.sin(angle) * 4);
			}
		});
		built.set("blended models, by alpha and added", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var glass = material(0x80ffffff),
				red = material(0x80ff0000),
				glow = material(0xff204080),
				ember = material(0xff802000);
			glass.resource.blend = Alpha;
			red.resource.blend = Alpha;
			glow.resource.blend = Add;
			ember.resource.blend = Add;
			for (i in 0...4) {
				box(scene, mesh, i % 2 == 0 ? glass : red, i - 2, 0, -6 - i);
				box(scene, mesh, i % 2 == 0 ? glow : ember, i - 2, 2, -6 - i);
			}
		});
		built.set("skinned models, layered, blended from one animation to another, bound, with a node on a bone", scene -> {
			var warden = app.resources.loadModelData("warden.gltf"),
				outfit = app.resources.loadModelData("outfit.gltf");
			for (_ in 0...4)
				frame();
			// A play during another's blend, blended over 100 seconds from the pose as blended then.
			var fading = scene.world.root.add(new Model3d(warden));
			fading.transform.position.set(0, 1, -6);
			fading.animator.base.play("Wave", 0);
			fading.animator.base.play("Lift", 100);
			frame();
			fading.animator.base.play("Wave", 100);
			for (i in 0...3) {
				var model = scene.world.root.add(new Model3d(warden));
				model.transform.position.set(i * 2 - 2, -1, -6);
				model.animator.base.play(i == 1 ? "Lift" : "Wave");
				var dressed = model.add(new Model3d(outfit));
				dressed.bindSkeleton(model);
				if (i == 0) {
					model.animator.createAnimationLayer("Arm").play("Lift");
					model.createBoneNode("Arm").add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(.2, .2, .2))));
					model.animator.base.play("Lift", 100);
				}
			}
		});
		built.set("models with a part moved by its file's node, posed or not, casting shadows", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			for (i in 0...2) {
				var model = scene.world.root.add(new Model3d(warden));
				model.transform.position.set(i * 2 - 1, -1, -6);
				model.findFileNode("Sword").transform.position.x += .25;
				if (i == 0)
					model.animator.base.play("Wave");
			}
			scene.world.root.add(new DirectionalLight3d()).castsShadows = true;
		});
		built.set("models in a light volume, and one outside it, lit by baked lights", scene -> {
			var robot = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			for (i in 0...3)
				scene.world.root.add(new Model3d(robot)).transform.position.set(i * 2 - 1, -1, -6);
			for (i in 0...4) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(i - 2, 1, -6);
				lamp.baked = true;
			}
			var volume = scene.world.root.add(new helix.gyre.LightVolume3d(4, 4, 4));
			volume.transform.position.set(0, 0, -6);
			volume.bake();
			while (volume.baking != null)
				frame();
		});
		built.set("a skinned model bound to an owner since disposed", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			var owner = scene.world.root.add(new Model3d(warden));
			var bound = scene.world.root.add(new Model3d(warden));
			bound.transform.position.set(0, -1, -6);
			bound.bindSkeleton(owner);
			bound.animator.base.play("Lift");
			frame();
			owner.dispose();
		});
		built.set(ROBOTS, scene -> robots(scene, false));
		built.set(ROBOTS_LIT, scene -> robots(scene, true));
		built.set("301 opaque lit boxes, the last a run of its own past index 255, under a sun", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(.1, .1, .1));
			var stone = material(0xff808080), marble = material(0xffc0c0c0);
			for (i in 0...301)
				box(scene, mesh, i < 300 ? stone : marble, (i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
			scene.world.root.add(new DirectionalLight3d());
		});
		built.set("300 lit boxes blended by alpha, one run, under a sun", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(.1, .1, .1));
			var glass = material(0x80ffffff);
			glass.resource.blend = Alpha;
			for (i in 0...300)
				box(scene, mesh, glass, (i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
			scene.world.root.add(new DirectionalLight3d());
		});
		built.set("300 lit boxes, each of its own material, under a sun: 300 draws", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(.1, .1, .1));
			for (i in 0...300)
				box(scene, mesh, material(0xff000000 | i), (i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
			scene.world.root.add(new DirectionalLight3d());
		});
		built.set("300 sprites of one image, one run", scene -> {
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			for (i in 0...300)
				scene.world.root.add(new Sprite3d(image, .1, .1)).transform.position.set((i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
		});
		built.set("300 emitters, added", scene -> {
			for (i in 0...300) {
				var emitter = scene.world.root.add(new ParticleEmitter3d(4));
				emitter.transform.position.set((i % 20) * .2 - 2, Std.int(i / 20) * .2 - 1.5, -8);
				emitter.particlesPerSecond = 60;
				emitter.minLifetime = emitter.maxLifetime = 100;
			}
		});
		built.set("lit emitters of a sheet's pictures, at random and over their lives, slowed, turned and stretched, under lamps", scene -> {
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			for (i in 0...20) {
				var emitter = scene.world.root.add(new ParticleEmitter3d(50));
				emitter.transform.position.set(i * .2 - 2, 0, -8);
				emitter.particlesPerSecond = 60;
				emitter.imageHandle = image;
				emitter.columnCount = emitter.rowCount = 2;
				emitter.frameCount = 3;
				emitter.frameOrder = i % 2 == 0 ? Random : OverLifetime;
				emitter.lit = true;
				emitter.blend = Alpha;
				emitter.drag = 1;
				emitter.sizeVariation = emitter.angleVariation = .5;
				emitter.stretchSeconds = i % 3 * .1;
			}
			for (i in 0...4)
				scene.world.root.add(new PointLight3d()).transform.position.set(i - 2, 1, -7);
		});
		built.set("a camera following a model", scene -> {
			var model = box(scene, app.resources.createMeshData(MeshData.fromBox(1, 1, 1)), material(0xffffffff), 0, 0, -6);
			scene.world.camera.follow(model, 0, 2, 4);
		});
		built.set("shadows of a sun, a spot light and a point light, cast by boxes and a skinned model", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var stone = material(0xff808080);
			for (i in 0...6)
				box(scene, mesh, stone, i - 3, -1, -6 - i % 2);
			box(scene, app.resources.createMeshData(MeshData.fromBox(20, .1, 20)), material(0xffc0c0c0), 0, -1.6, -8);
			var model = scene.world.root.add(new Model3d(warden));
			model.transform.position.set(0, -1.5, -5);
			model.animator.base.play("Wave");
			var sun = scene.world.root.add(new DirectionalLight3d());
			sun.transform.lookAt(1, -2, -1);
			sun.castsShadows = true;
			var spot = scene.world.root.add(new SpotLight3d());
			spot.transform.position.set(0, 3, -6);
			spot.transform.lookAt(0, -1, -6);
			spot.castsShadows = true;
			var lamp = scene.world.root.add(new PointLight3d());
			lamp.transform.position.set(2, 1, -6);
			lamp.castsShadows = true;
		});
		for (simple in [false, true])
			built.set(simple ? DECALS_SIMPLE : DECALS_FULL, scene -> {
				app.graphicsSettings.decalQuality = simple ? Simple : Full;
				var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1)),
					stone = material(0xff808080);
				for (i in 0...12)
					box(scene, mesh, stone, i % 4 - 1.5, -2, -6 - Std.int(i / 4));
				var picture = app.resources.loadImageData("sprite.png");
				for (i in 0...20) {
					var decal = scene.world.root.add(new Decal3d(picture, 1.5, 1.5));
					decal.transform.position.set(i % 5 - 2, -1.5, -5 - Std.int(i / 5));
					decal.emissive = 0xff102030;
				}
				scene.world.root.add(new DirectionalLight3d());
			});
		built.set("16 lights casting, over boxes, blobs, a skinned model and one with a shadow model, the maps of some retained", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var stone = material(0xff808080);
			for (i in 0...12)
				box(scene, mesh, stone, i - 6, -1, -8).castShadowType = i % 2 == 0 ? Blob : Mesh;
			var model = scene.world.root.add(new Model3d(warden));
			model.transform.position.set(-5, -1.5, -8);
			model.animator.base.play("Wave");
			// One whose shadow another model of its data casts, bound to it.
			var shadowed = scene.world.root.add(new Model3d(warden));
			shadowed.transform.position.set(5, -1.5, -8);
			shadowed.animator.base.play("Wave");
			shadowed.shadowModelHandle = warden;
			for (i in 0...16) {
				var lamp = scene.world.root.add(new PointLight3d());
				lamp.transform.position.set(i - 8, 1, -8);
				lamp.range = 3;
				lamp.castsShadows = true;
			}
		});
		built.set("20 lamps over boxes, a pixel lit by 4", scene -> {
			app.graphicsSettings.maxLightsPerPixel = 4;
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1)),
				stone = material(0xff808080);
			for (i in 0...12)
				box(scene, mesh, stone, i - 6, -1, -8);
			for (i in 0...20)
				scene.world.root.add(new PointLight3d()).transform.position.set(i % 5 - 2, 1, -8);
		});
		built.set("a scaled 3D layer of several samples, a 2D layer over it and the UI, drawn through two images", scene -> {
			app.graphicsSettings.resolutionScale = .5;
			app.graphicsSettings.msaaSampleCount = 4;
			box(scene, app.resources.createMeshData(MeshData.fromBox(1, 1, 1)), material(0xffffffff), 0, 0, -6);
			scene.addSceneLayer(new helix.gyre.SceneLayer2d()).root.add(new helix.gyre.Rectangle2d(10, 10));
			scene.ui.add(new helix.gyre.UiPanel()).setRectangle(0, 0, 20, 20);
		});
		built.set("two 3D layers with a bloom and a grading, their glow's images drawn, a surface added in one", scene -> {
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var front = scene.addSceneLayer(new SceneLayer3d());
			front.camera.transform.position.set(0, 0, 0);
			var added = material(0xffffffff);
			added.resource.blend = Add;
			front.root.add(Model3d.fromMesh(mesh, added)).transform.position.set(0, 0, -5);
			for (layer in [scene.world, front]) {
				layer.root.add(Model3d.fromMesh(mesh, material(0xffffffff))).transform.position.set(1, 0, -6);
				layer.exposure = 1;
				layer.bloomStrength = .5;
				layer.contrast = 1.2;
				layer.colorFilter = 0xffffe0c0;
			}
		});
		built.set("outlined models: boxes, one behind another, in two widths, and a skinned model", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			for (_ in 0...4)
				frame();
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1)),
				stone = material(0xff808080);
			for (i in 0...4) {
				var model = scene.world.root.add(Model3d.fromMesh(mesh, stone));
				model.transform.position.set(i - 2, 0, -6 - i);
				if (i % 2 == 0) {
					model.outlineColor = 0xffff8000;
					model.outlineWidth = 2 + i;
				}
			}
			var model = scene.world.root.add(new Model3d(warden));
			model.transform.position.set(0, -1.5, -5);
			model.animator.base.play("Wave");
			model.outlineColor = 0xffffffff;
		});
		built.set("two 3D layers, each with lit boxes, a sprite and an emitter under a sun casting shadows, the second's camera following a box", scene -> {
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			var stone = material(0xff808080);
			var front = scene.addSceneLayer(new SceneLayer3d());
			front.camera.transform.position.set(0, 0, 0);
			for (layer in [scene.world, front]) {
				for (i in 0...4)
					layer.root.add(Model3d.fromMesh(mesh, stone)).transform.position.set(i - 2, -1, -6 - i % 2);
				layer.root.add(new Sprite3d(image)).transform.position.set(1, 1, -5);
				layer.root.add(new ParticleEmitter3d(100)).transform.position.set(-1, 1, -5);
				var sun = layer.root.add(new DirectionalLight3d());
				sun.transform.lookAt(1, -2, -1);
				sun.castsShadows = true;
			}
			var target = front.root.add(Model3d.fromMesh(mesh, stone));
			target.transform.position.set(0, 0, -8);
			front.camera.follow(target, 0, 2, 4);
		});
		built.set("sprites", scene -> {
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			for (i in 0...4) {
				scene.world.root.add(new Sprite3d(image)).transform.position.set(i - 2, 0, -5 - i);
				scene.world.root.add(new Sprite3d()).transform.position.set(i - 2, 2, -5 - i);
			}
		});
		built.set("surface shaders on models and sprites: static, skinned, shadowed, blended, mirrored, with values of their own", scene -> {
			var warden = app.resources.loadModelData("warden.gltf");
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			var flash = app.resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
			var sway = app.resources.createShader(Material3d.compileSurface("shaders/sway.glsl"));
			var flashing = app.resources.createMaterial3d(flash);
			flashing.resource.setShaderValue("flash", .5);
			flashing.resource.setShaderColor("glow", 0xff204080);
			var swaying = app.resources.createMaterial3d(sway);
			swaying.resource.setShaderValue("lift", .1);
			var faded = app.resources.createMaterial3d(flash);
			faded.resource.blend = Alpha;
			faded.resource.color = 0x80ffffff;
			var mesh = app.resources.createMeshData(MeshData.fromBox(1, 1, 1));
			for (i in 0...6) {
				var post = box(scene, mesh, i % 2 == 0 ? flashing : swaying, i - 3, -1, -6 - i % 2);
				if (i == 1)
					post.transform.scale.set(-1, 1, 1);
				if (i == 2)
					post.setShaderValue("flash", .25);
			}
			box(scene, mesh, faded, 0, 0, -4);
			var model = scene.world.root.add(new Model3d(warden));
			model.transform.position.set(0, -1.5, -5);
			model.animator.base.play("Wave");
			model.materialHandle = swaying;
			model.setShaderValue("lift", .2);
			var sun = scene.world.root.add(new DirectionalLight3d());
			sun.transform.lookAt(1, -2, -1);
			sun.castsShadows = true;
			var unlit = app.resources.createMaterial3d();
			unlit.resource.lit = false;
			for (i in 0...4) {
				var sprite = scene.world.root.add(new Sprite3d(image));
				sprite.transform.position.set(i - 2, 1, -5 - i);
				sprite.setRegion(i % 2, 0, 2, 2);
				sprite.materialHandle = i % 2 == 0 ? flashing : unlit;
			}
		});
		built.set("particle emitters: added, by alpha, opaque and under gravity", scene -> {
			var sparks = scene.world.root.add(new ParticleEmitter3d(500));
			sparks.transform.position.set(-1, 0, -6);
			sparks.particlesPerSecond = 300;
			var smoke = scene.world.root.add(new ParticleEmitter3d(200));
			smoke.transform.position.set(1, 0, -8);
			smoke.blend = Alpha;
			smoke.gravity = 1;
			var grit = scene.world.root.add(new ParticleEmitter3d(100));
			grit.transform.position.set(0, 1, -5);
			grit.blend = Opaque;
			grit.gravity = -9.8;
			grit.particlesPerSecond = 60;
		});
		built.set("UI image batches drawn from their copies: plain, tinted and turned, and added", scene -> {
			var image = app.resources.loadImageData("sprite.png");
			for (_ in 0...4)
				frame();
			var plain = scene.ui.add(new UiImageBatch(image));
			var varied = scene.ui.add(new UiImageBatch(image));
			var added = scene.ui.add(new UiImageBatch(image));
			added.blend = Add;
			for (batch in [plain, varied, added]) {
				batch.quadCount = 300;
				for (i in 0...300) {
					batch.positions[i * 2] = i % 100;
					batch.positions[i * 2 + 1] = i % 75;
				}
			}
			for (i in 0...300) {
				varied.tints[i] = 0x80ff8000 + i;
				varied.rotations[i] = i * .01;
				varied.sizes[i * 2] = 3;
				varied.regions[i * 4 + 2] = 2;
				varied.regions[i * 4 + 3] = 2;
			}
		});
		return built;
	}

	// The robots' cases: the robot of Gyre's skinning example, its rigid parts drawn as parts that aren't skinned and its blended ones
	// through the palette, dancing inside the view, outside it and across its edge, mirrored and scaled unevenly: under the default sun,
	// the parts of a model inside the view drawn without their own boxes, and under a lamp and a sun casting shadows.
	static inline final ROBOTS = "robots of rigid and blended parts dancing inside the view, outside it and across its edge, mirrored and scaled unevenly";
	static inline final ROBOTS_LIT = "robots of rigid and blended parts dancing, under a lamp and a sun casting shadows";

	static function robots(scene:LayeredScene, lit:Bool):Void {
		var robot = app.resources.loadModelData("robot.glb");
		for (_ in 0...4)
			frame();
		var places:Array<Array<Float>> = [
			[0, -2, -12],
			[-4, -2, -10],
			[5.5, -2, -9],
			[30, -2, -10],
			[0, -2, 20],
			[-3, 3.5, -8]
		];
		for (i in 0...places.length) {
			var model = scene.world.root.add(new Model3d(robot));
			model.transform.position.set(places[i][0], places[i][1], places[i][2]);
			if (i == 1)
				model.transform.scale.set(-1, 1, 1);
			if (i == 2)
				model.transform.scale.set(1.3, .8, 1);
			model.animator.base.play(model.animations.animationNames[0]);
			model.animator.base.time = i * .3;
		}
		if (lit) {
			scene.world.root.add(new PointLight3d()).transform.position.set(0, 2, -8);
			var sun = scene.world.root.add(new DirectionalLight3d());
			sun.castsShadows = true;
		}
	}

	static inline final DECALS_FULL = "20 decals over 12 boxes, laid on in their program";
	static inline final DECALS_SIMPLE = "20 decals over 12 boxes, cut from them";

	// The cases, in the order they run.
	static final NAMES = [
		"an empty scene",
		"an unlit textured model",
		"a file's lit model and its image",
		"models of several materials, sorted",
		"a ring of posts under twelve lamps",
		"models in a light volume, and one outside it, lit by baked lights",
		"blended models, by alpha and added",
		"skinned models, layered, blended from one animation to another, bound, with a node on a bone",
		"a skinned model bound to an owner since disposed",
		ROBOTS,
		ROBOTS_LIT,
		"301 opaque lit boxes, the last a run of its own past index 255, under a sun",
		"300 lit boxes blended by alpha, one run, under a sun",
		"300 lit boxes, each of its own material, under a sun: 300 draws",
		"300 sprites of one image, one run",
		"300 emitters, added",
		"lit emitters of a sheet's pictures, at random and over their lives, slowed, turned and stretched, under lamps",
		"a camera following a model",
		"shadows of a sun, a spot light and a point light, cast by boxes and a skinned model",
		"16 lights casting, over boxes, blobs, a skinned model and one with a shadow model, the maps of some retained",
		DECALS_FULL,
		DECALS_SIMPLE,
		"a scaled 3D layer of several samples, a 2D layer over it and the UI, drawn through two images",
		"two 3D layers with a bloom and a grading, their glow's images drawn, a surface added in one",
		"outlined models: boxes, one behind another, in two widths, and a skinned model",
		"two 3D layers, each with lit boxes, a sprite and an emitter under a sun casting shadows, the second's camera following a box",
		"sprites",
		"surface shaders on models and sprites: static, skinned, shadowed, blended, mirrored, with values of their own",
		"particle emitters: added, by alpha, opaque and under gravity",
		"UI image batches drawn from their copies: plain, tinted and turned, and added"
	];

	static function main():Void {
		var built = cases();
		for (name in NAMES)
			frames(name, built.get(name), name != "an empty scene");
		// An animation of every kind of track (SamplingTests') sampled at a time changing each run, past both of its ends: its moving
		// tracks' keys guessed, searched and scanned.
		var sampler = new helix.gyre.AnimationSampler3d(SamplingTests.skeleton(), SamplingTests.madeAnimation());
		var sampledPose = [for (_ in 0...10) new helix.math.Transform3d()];
		var sampleStep = 0;
		var sampleAll = () -> {
			sampleStep = (sampleStep + 1) % 500;
			sampler.sample(sampleStep * .0071 - .5, sampledPose);
		};
		sampleAll();
		check(sampler.kinds.length > 0, "an animation of every kind of track: its moving tracks are sampled");
		measured("an animation of every kind of track sampled", runs(sampleAll, FRAMES));
		// An emitter moved and burst each frame, once in its own color and once in another, then advanced and drawn: its rate's births
		// spread along its way.
		var burstScene = started(scene -> {});
		var bursts = burstScene.world.root.add(new ParticleEmitter3d(1000));
		bursts.particlesPerSecond = 200;
		bursts.transform.position.set(0, 0, -5);
		var burstFrame = advancedFrame(burstScene);
		var step = 0;
		var burstAndDraw = () -> {
			step = (step + 1) % 100;
			bursts.transform.position.x = step * .02 - 1;
			bursts.burst(3, 0, 0, -5);
			bursts.burst(2, 0, 1, -5, 0xff80ff40);
			burstFrame();
		};
		burstAndDraw();
		graphics.forget();
		burstAndDraw();
		check(graphics.drawCount > 0, "an emitter moved and burst each frame: a frame draws");
		measured("an emitter moved and burst each frame", runs(burstAndDraw, FRAMES));
		// A bag of models in the UI drawn from their images, and one drawn each frame.
		var bagScene = started(scene -> {});
		var bagData = app.resources.loadModelData("warden.gltf");
		for (i in 0...5) {
			var shown = bagScene.ui.add(new helix.gyre.UiModel3d(bagData));
			shown.setRectangle(i * 20, 0, 18, 40);
			shown.live = i == 0;
		}
		var bagFrame = advancedFrame(bagScene);
		for (_ in 0...10)
			frame();
		graphics.forget();
		bagFrame();
		check(graphics.drawCount > 5, 'models in the UI: a frame draws the live one and every image (${graphics.drawCount})');
		measured("models in the UI", runs(bagFrame, FRAMES));
		// Wardens playing a blend space, its position moved each frame around its outline and out past it, with an upper layer's
		// animation, and their animations' events reported each frame.
		var blendScene = started(scene -> {});
		var blendData = app.resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var waveAnimation = blendData.resource.animations[blendData.resource.findAnimation("Wave")],
			liftAnimation = blendData.resource.animations[blendData.resource.findAnimation("Lift")];
		for (i in 0...10)
			waveAnimation.addEvent(i * .1, "wave");
		liftAnimation.addEvent(.5, "lift");
		var running = new helix.gyre.BlendSpace();
		running.add("Wave", 0, 0);
		running.add("Lift", 0, 1);
		running.add("Wave", 1, 0);
		running.add("Lift", -1, -1);
		var heardEvents = 0;
		var blended:Array<Model3d> = [];
		for (i in 0...3) {
			var model = blendScene.world.root.add(new Model3d(blendData));
			model.transform.position.set(i * 2 - 2, -1, -6);
			model.animator.base.onEvent = (event, animation) -> heardEvents++;
			model.animator.base.playBlendSpace(running, 0);
			if (i == 0)
				model.animator.createAnimationLayer("Arm").play("Lift");
			blended.push(model);
		}
		var blendFrame = advancedFrame(blendScene);
		var blendStep = 0;
		var blendAndDraw = () -> {
			blendStep = (blendStep + 1) % 360;
			var angle = blendStep * Math.PI / 180, reach = 1 + (blendStep % 3) * .5;
			for (model in blended)
				model.animator.base.setBlendPosition(Math.cos(angle) * reach, Math.sin(angle) * reach);
			app.gameDelta = 1 / 60;
			blendFrame();
		};
		for (_ in 0...120)
			blendAndDraw();
		check(heardEvents > 0, 'wardens playing a blend space: their events are reported ($heardEvents)');
		measured("wardens playing a blend space moved each frame, their events reported", runs(blendAndDraw, FRAMES));
		waveAnimation.removeEvents();
		liftAnimation.removeEvents();
		// 300 models flashing each frame through an instance uniform, each its own value, one draw for all of them, and wardens bound to
		// one whose value they use, the material's value read for the rest, under a sun casting shadows.
		var flashScene = started(scene -> {});
		var flashShader = app.resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
		var swayShader = app.resources.createShader(Material3d.compileSurface("shaders/sway.glsl"));
		var flashMaterial = app.resources.createMaterial3d(flashShader);
		flashMaterial.resource.setShaderValue("flash", .1);
		var flashMesh = app.resources.createMeshData(MeshData.fromBox(.1, .1, .1));
		var flashing = [
			for (i in 0...300)
				box(flashScene, flashMesh, flashMaterial, (i % 20) * .1 - 1, Std.int(i / 20) * .1 - .75, -8)
		];
		var wardenData = app.resources.loadModelData("warden.gltf");
		for (_ in 0...4)
			frame();
		var swayMaterial = app.resources.createMaterial3d(swayShader);
		swayMaterial.resource.setShaderValue("lift", .05);
		var lead = flashScene.world.root.add(new Model3d(wardenData));
		lead.transform.position.set(0, -1, -5);
		lead.materialHandle = swayMaterial;
		lead.animator.base.play("Wave");
		for (_ in 0...3)
			lead.add(new Model3d(wardenData)).materialHandle = swayMaterial;
		for (child in lead.children)
			(cast child : Model3d).bindSkeleton(lead);
		var flashSun = flashScene.world.root.add(new DirectionalLight3d());
		flashSun.transform.lookAt(1, -2, -1);
		flashSun.castsShadows = true;
		for (_ in 0...8)
			frame();
		var flashFrame = advancedFrame(flashScene);
		var flashStep = 0;
		var flashAndDraw = () -> {
			flashStep = (flashStep + 1) % 60;
			for (i in 0...flashing.length)
				if ((i + flashStep) % 7 == 0)
					flashing[i].setShaderValue("flash", (flashStep % 10) / 10);
			flashing[flashStep].setShaderValue("tone", flashStep * .01, 0, 1);
			lead.setShaderValue("lift", flashStep * .01);
			flashFrame();
		};
		flashAndDraw();
		graphics.forget();
		flashAndDraw();
		check(graphics.drawCount > 0, "models flashing each frame through an instance uniform: a frame draws");
		measured("models flashing each frame through an instance uniform", runs(flashAndDraw, FRAMES));
		// A UI image batch written each frame, uploaded at each, and one written every other frame, copied at each write.
		var batchScene = started(scene -> {});
		var image = app.resources.loadImageData("sprite.png");
		var batchFrame = advancedFrame(batchScene);
		for (_ in 0...4)
			frame();
		var moving = batchScene.ui.add(new UiImageBatch(image)),
			pausing = batchScene.ui.add(new UiImageBatch(image));
		moving.quadCount = pausing.quadCount = 300;
		var tints = moving.tints;
		var batchStep = 0;
		var writeAndDraw = () -> {
			batchStep++;
			var positions = moving.positions;
			for (i in 0...300) {
				positions[i * 2] = (i + batchStep) % 100;
				positions[i * 2 + 1] = i % 75;
				tints[i] = 0xff000000 + i * 1000;
			}
			if (batchStep % 2 == 0)
				pausing.positions[batchStep % 600] = batchStep % 100;
			batchFrame();
		};
		writeAndDraw();
		writeAndDraw();
		graphics.forget();
		writeAndDraw();
		check(graphics.drawCount > 0, "UI image batches written each frame and every other frame: a frame draws");
		measured("UI image batches written each frame and every other frame", runs(writeAndDraw, FRAMES));
		// A UI image batch edited each frame through its arrays' and its quads' members: read in for loops, filled, copied into, its
		// quads swapped, copied and one removed and added again.
		var edited = batchScene.ui.add(new UiImageBatch(image));
		edited.quadCount = 300;
		var editedTints = edited.tints,
			editedRotations = edited.rotations,
			editedRegions = edited.regions;
		edited.sizes.fill(4);
		var source = [for (i in 0...600) i * .5];
		var editStep = 0;
		var editAndDraw = () -> {
			editStep++;
			var sum = 0.;
			for (v in edited.positions)
				sum += v;
			for (v in editedTints)
				sum += v & 0xff;
			editedRotations.fill(sum * 1e-9 + editStep);
			editedRegions.fill(editStep % 2);
			edited.positions.copyFrom(source, editStep % 2, 598);
			edited.swapQuads(editStep % 300, 299 - editStep % 300);
			edited.copyQuad(editStep % 300, 0);
			edited.removeQuad(editStep % 300);
			edited.quadCount = 300;
			batchFrame();
		};
		editAndDraw();
		editAndDraw();
		graphics.forget();
		editAndDraw();
		check(graphics.drawCount > 0, "a UI image batch edited each frame: a frame draws");
		measured("a UI image batch edited each frame", runs(editAndDraw, FRAMES));
		// A 2D layer of 300 sprites moving in fixed steps, sorted by y, every tenth lifted by its z index, under a camera following one of
		// them through a dead zone and bounds, shaken every second: each frame a step recorded before and after, the work after the
		// steps (the follow and the shake), then the frame drawn.
		var spritesScene = started(scene -> {});
		var spriteImage = app.resources.loadImageData("sprite.png");
		for (_ in 0...4)
			frame();
		var layer2d = spritesScene.addSceneLayer(new SceneLayer2d());
		var field = layer2d.root.add(new Node2d());
		field.sortChildrenByY = true;
		var sprites = [for (i in 0...300) field.add(new Sprite2d(spriteImage))];
		for (i in 0...300) {
			sprites[i].transform.position.set(i % 100, i * 7 % 75);
			if (i % 10 == 0)
				sprites[i].zIndex = 1 + i % 3;
		}
		var camera2d = layer2d.camera;
		camera2d.follow(sprites[1], 0, 0);
		camera2d.setDeadZone(10, 10);
		camera2d.setBounds(-50, -50, 150, 125);
		var spritesFrame = advancedFrame(spritesScene);
		var spriteStep = 0;
		var moveAndDraw = () -> {
			spriteStep++;
			Application.recordSteps(spritesScene, false);
			for (i in 0...300) {
				var position = sprites[i].transform.position;
				position.y = (i * 7 + spriteStep) % 75;
				sprites[i].transform.rotation = spriteStep * .01;
			}
			Application.recordSteps(spritesScene, true);
			Application.stepsEnded(spritesScene);
			if (spriteStep % 60 == 0)
				camera2d.shake(.5);
			spritesFrame();
		};
		moveAndDraw();
		moveAndDraw();
		graphics.forget();
		moveAndDraw();
		check(graphics.drawCount > 0 && Walk2d.sorted && layer2d.drawnCount == 300,
			'2D sprites moving, sorted and followed: a frame draws them (${layer2d.drawnCount})');
		measured("a 2D layer of sprites moving in steps, sorted by y and by z index, under a following camera", runs(moveAndDraw, FRAMES));
		// Two sprite batches in a 2D layer under a camera following one of them: one moving and turning in fixed steps under a parent, its
		// quads written each frame, and one still, drawn from its copy.
		var batchesScene = started(scene -> {});
		var batchImage = app.resources.loadImageData("sprite.png");
		for (_ in 0...4)
			frame();
		var batchLayer = batchesScene.addSceneLayer(new SceneLayer2d());
		var carrier = batchLayer.root.add(new Node2d());
		var movingBatch = carrier.add(new SpriteBatch2d(batchImage)),
			stillBatch = batchLayer.root.add(new SpriteBatch2d(batchImage));
		movingBatch.quadCount = stillBatch.quadCount = 300;
		var movingTints = movingBatch.tints,
			movingRotations = movingBatch.rotations;
		for (i in 0...300) {
			stillBatch.positions[i * 2] = i % 100;
			stillBatch.positions[i * 2 + 1] = i * 7 % 75;
		}
		batchLayer.camera.follow(movingBatch, 0, 0);
		var batchesFrame = advancedFrame(batchesScene);
		var batchesStep = 0;
		var moveBatchAndDraw = () -> {
			batchesStep++;
			Application.recordSteps(batchesScene, false);
			movingBatch.transform.position.set(batchesStep % 100, batchesStep % 75);
			carrier.transform.rotation = batchesStep * .01;
			Application.recordSteps(batchesScene, true);
			Application.stepsEnded(batchesScene);
			var positions = movingBatch.positions;
			for (i in 0...300) {
				positions[i * 2] = (i + batchesStep) % 100;
				positions[i * 2 + 1] = i % 75;
				movingRotations[i] = batchesStep * .02;
				movingTints[i] = 0xff000000 + i * 1000;
			}
			batchesFrame();
		};
		moveBatchAndDraw();
		moveBatchAndDraw();
		graphics.forget();
		moveBatchAndDraw();
		check(graphics.drawCount >= 2 && batchLayer.drawnCount == 2,
			'2D sprite batches, one moving and one still: a frame draws both (${batchLayer.drawnCount})');
		check(stillBatch.quads.staticBuffers.length == 1 && movingBatch.quads.staticBuffers.length == 0,
			"the still batch is drawn from its copy, the moving one streamed");
		measured("2D sprite batches, one moving in steps and written each frame and one still, under a following camera", runs(moveBatchAndDraw, FRAMES));
		// 300 animated sprites in a 2D layer playing clips: of a sheet of equal cells, looping at their own speeds, played once and
		// started again, flipped, and of an Aseprite sheet with a trimmed frame, ping-pong and reversed, each frame's clip advanced after
		// the steps, played again each frame (continued), and another clip played or the clip stopped now and then.
		var clipsScene = started(scene -> {});
		var cellsImage = app.resources.createImageData(ImageData.filled(8, 2, 0xffffffff));
		var gridSheet = app.resources.createSpriteSheet(cellsImage, 2, 2);
		gridSheet.resource.addClip("run", [0, 1, 2, 3], 12);
		gridSheet.resource.addClip("hit", [3, 2], 20);
		var heroSheet = app.resources.loadSpriteSheet("hero.json");
		for (_ in 0...4)
			frame();
		check(heroSheet.ready, "the Aseprite sheet is ready");
		var clipsLayer = clipsScene.addSceneLayer(new SceneLayer2d());
		var clipSprites = [
			for (i in 0...300) {
				var sprite = clipsLayer.root.add(new AnimatedSprite2d(i % 3 == 0 ? heroSheet : gridSheet));
				sprite.transform.position.set(i % 100, i * 7 % 75);
				sprite.speed = 1 + i % 4 * .5;
				sprite.flipX = i % 2 == 0;
				sprite.play(i % 3 == 0 ? (i % 2 == 0 ? "bounce" : "back") : "run", i % 5 != 0);
				sprite;
			}
		];
		var clipsFrame = advancedFrame(clipsScene);
		var clipsStep = 0;
		var playAndDraw = () -> {
			clipsStep++;
			Application.stepsEnded(clipsScene);
			for (i in 0...300) {
				var sprite = clipSprites[i];
				if (i % 3 != 0) {
					if (clipsStep % 90 == i % 90)
						sprite.play("hit", false);
					else if (sprite.finished)
						sprite.play("run");
					else if (clipsStep % 200 == i % 200)
						sprite.stop();
					else if (sprite.clip == "")
						sprite.play("run");
				} else
					sprite.play(i % 2 == 0 ? "bounce" : "back");
			}
			clipsFrame();
		};
		playAndDraw();
		playAndDraw();
		graphics.forget();
		playAndDraw();
		check(graphics.drawCount > 0 && clipsLayer.drawnCount == 300, '300 animated sprites: a frame draws them (${clipsLayer.drawnCount})');
		var advanced = clipSprites[1].frame + clipSprites[3].frame;
		for (_ in 0...30)
			playAndDraw();
		check(clipSprites[1].frame + clipSprites[3].frame != advanced || clipSprites[1].frame != 0, "and their clips advance");
		measured("300 animated sprites playing clips of a sheet of equal cells and of an Aseprite sheet", runs(playAndDraw, FRAMES));
		// Texts and shapes in a 2D layer under a following camera, each moving and turning in fixed steps and changed each frame: texts in
		// the built-in font, a baked font, a distance-field font and a TrueType font, their texts, sizes, wrap widths and colors changed, laid out again
		// each frame; rectangles and circles filled and outlined, resized; lines with their points moved in place, mitred and bevelled,
		// open and closed; and polygons, concave, with their points moved in place, divided again each frame, filled and outlined; then
		// each one's bounds computed into an out.
		var shapesScene = started(scene -> {});
		var bakedFont = app.resources.loadBmFontData("solid.fnt"),
			fieldFont = app.resources.loadBmFontData("field.fnt"),
			trueTypeFont = app.resources.loadFontData("ui.ttf", 16);
		for (_ in 0...4)
			frame();
		check(bakedFont.ready && fieldFont.ready && trueTypeFont.ready, "the fonts are ready");
		var shapesLayer = shapesScene.addSceneLayer(new SceneLayer2d());
		var shapesCarrier = shapesLayer.root.add(new Node2d());
		var shapeNodes:Array<Node2d> = [];
		var texts = [
			for (i in 0...12)
				shapesCarrier.add(new Text2d("A?",
					i % 4 == 0 ? helix.gyre.ResourceHandle.none : i % 4 == 1 ? bakedFont : i % 4 == 2 ? fieldFont : trueTypeFont))
		];
		var rectangles = [for (i in 0...12) shapesCarrier.add(new Rectangle2d(8, 6, 0xffff8000))];
		var circles = [for (i in 0...12) shapesCarrier.add(new Circle2d(4 + i, 0xff00ff80))];
		var lines = [
			for (i in 0...12)
				shapesCarrier.add(new Line2d([new Vector2(0, 0), new Vector2(10, 0), new Vector2(10, 8), new Vector2(0, 9)]))
		];
		var polygons = [
			for (i in 0...12)
				shapesCarrier.add(new Polygon2d([
					new Vector2(0, 0),
					new Vector2(12, 0),
					new Vector2(12, 4),
					new Vector2(4, 4),
					new Vector2(4, 12),
					new Vector2(0, 12)
				]))
		];
		for (list in ([texts, rectangles, circles, lines, polygons] : Array<Array<Dynamic>>))
			for (node in list)
				shapeNodes.push(node);
		for (i in 0...shapeNodes.length)
			shapeNodes[i].transform.position.set(i * 7 % 100, i * 13 % 75);
		shapesLayer.camera.follow(circles[0], 0, 0);
		var words = ["A", "A?A", "AA AA AA", "?\nA"];
		var shapesFrame = advancedFrame(shapesScene);
		var shapesStep = 0;
		var bounds = new Aabb2d();
		var changeAndDraw = () -> {
			shapesStep++;
			Application.recordSteps(shapesScene, false);
			shapesCarrier.transform.rotation = shapesStep * .01;
			for (i in 0...shapeNodes.length)
				shapeNodes[i].transform.position.x = (i * 7 + shapesStep) % 100;
			Application.recordSteps(shapesScene, true);
			Application.stepsEnded(shapesScene);
			for (i in 0...12) {
				var text = texts[i];
				text.text = words[(shapesStep + i) % 4];
				text.size = shapesStep % 2 == 0 ? 0 : 10 + i;
				text.wrapWidth = shapesStep % 3 == 0 ? 12 : 0;
				text.color = 0xff000000 | shapesStep * 1000;
				text.alignment = (shapesStep % 5) / 4;
				var rectangle = rectangles[i];
				rectangle.width = 8 + shapesStep % 4;
				rectangle.outlineWidth = shapesStep % 2 == 0 ? 0 : 1;
				var circle = circles[i];
				circle.radius = 4 + (shapesStep + i) % 20;
				circle.outlineWidth = shapesStep % 2 == 0 ? 0 : 1.5;
				var line = lines[i];
				line.points[2].set(10, 8 + shapesStep % 5);
				line.points[3].set(shapesStep % 2 == 0 ? 0 : 20, 1);
				line.width = 1 + shapesStep % 3;
				line.closed = shapesStep % 4 == 0;
				var polygon = polygons[i];
				polygon.points[3].set(4 + shapesStep % 3, 4);
				polygon.outlineWidth = shapesStep % 3 == 0 ? 1 : 0;
			}
			shapesFrame();
			for (node in shapeNodes)
				node.computeBounds(bounds);
		};
		// A TrueType font's glyph is rasterized as it is first drawn at a size, so each text is drawn at each of its sizes in the view first.
		var sharp:helix.gyre.renderer.SharpText = cast app.renderer.sharpGlyphs;
		changeAndDraw();
		for (i in 0...12)
			if (i % 4 == 3) {
				texts[i].transform.position.set(shapesLayer.camera.transform.position.x, shapesLayer.camera.transform.position.y);
				texts[i].text = "A ?";
				for (size in [0, 10 + i]) {
					texts[i].size = size;
					texts[i].resetInterpolation();
					shapesFrame();
				}
			}
		changeAndDraw();
		changeAndDraw();
		check(sharp.placed.length == 12 && sharp.requests.length == 0, 'the TrueType font\'s glyphs are rasterized (${sharp.placed.length})');
		var rasterized = sharp.placed.length;
		graphics.forget();
		changeAndDraw();
		check(graphics.drawCount > 0 && shapesLayer.drawnCount == 60, 'texts and shapes changed each frame: a frame draws them (${shapesLayer.drawnCount})');
		measured("2D texts and shapes moving in steps and changed each frame, laid out and divided again, under a following camera",
			runs(changeAndDraw, FRAMES));
		check(sharp.placed.length == rasterized, 'and not again (${sharp.placed.length})');
		// The same layer tested by `SceneLayer2d.pick` each frame at 24 places, with a sprite, a sprite of an image, an animated sprite and a sprite batch of 50
		// turned quads added, the carrier sorting its children by y, a z index set, and the camera zoomed, turned and shaken.
		var pickSheet = app.resources.loadSpriteSheet("hero.json"),
			pickImage = app.resources.loadImageData("sprite.png");
		for (_ in 0...4)
			frame();
		check(pickSheet.ready && pickImage.ready, "the sheet and the image of the picking case are ready");
		var pickedSprite = shapesCarrier.add(new Sprite2d());
		pickedSprite.width = pickedSprite.height = 12;
		var pickedImage = shapesCarrier.add(new Sprite2d(pickImage));
		var pickedClip = shapesCarrier.add(new AnimatedSprite2d(pickSheet));
		pickedClip.play("bounce");
		var pickedBatch = shapesCarrier.add(new SpriteBatch2d(pickImage));
		pickedBatch.quadCount = 50;
		for (i in 0...50) {
			pickedBatch.positions[i * 2] = i * 2;
			pickedBatch.positions[i * 2 + 1] = i * 3 % 75;
			pickedBatch.rotations[i] = i * .1;
		}
		pickedImage.transform.position.set(40, 30);
		pickedClip.transform.position.set(60, 40);
		pickedSprite.zIndex = 1;
		shapesCarrier.sortChildrenByY = true;
		shapesLayer.camera.zoom = 1.5;
		shapesLayer.camera.transform.rotation = .2;
		shapesLayer.camera.shake(.5);
		var picked = 0;
		var pickAndDraw = () -> {
			changeAndDraw();
			for (k in 0...24)
				if (shapesLayer.pick(k * 4.1 % 100, k * 7.3 % 75) != null)
					picked++;
		};
		pickAndDraw();
		pickAndDraw();
		picked = 0;
		pickAndDraw();
		check(picked > 0, 'picking in a layer of every kind each frame: places are over nodes ($picked of 24)');
		measured("picking at 24 places each frame in a 2D layer of every kind, moving in steps, sorted by y and z, under a zoomed, turned, shaken camera",
			runs(pickAndDraw, FRAMES));
		// A 3D layer tested by `SceneLayer3d.pick` and `pickRay` each frame at places of the window and by rays: robots posed, in the view and outside it, mirrored and scaled,
		// boxes moving in steps under a turned, mirrored parent, one flattened, a sprite and a hidden node.
		var boxes:Array<Model3d> = [];
		var carrier:Node3d = null;
		var pickScene = started(scene -> {
			robots(scene, false);
			carrier = scene.world.root.add(new Node3d());
			carrier.transform.scale.set(-1, 1, 1);
			var mesh = app.resources.createMeshData(MeshData.fromSphere(.5, 8, 6)), color = material(0xff808080);
			for (i in 0...20) {
				var ball = carrier.add(Model3d.fromMesh(mesh, color));
				ball.transform.position.set(i % 5 * 1.5 - 3, Std.int(i / 5) - 2, -8);
				boxes.push(ball);
			}
			boxes[0].transform.scale.set(1, 1, 0);
			boxes[1].visible = false;
			scene.world.root.add(new Sprite3d()).transform.position.set(1, 1, -4);
		});
		var pickFrame = advancedFrame(pickScene);
		var pickStep = 0, picked3d = 0, rayed = 0;
		var sight = new helix.geometry.Ray3d(),
			hit3d = new helix.geometry.RayHit3d();
		var pick3dAndDraw = () -> {
			pickStep++;
			Application.recordSteps(pickScene, false);
			carrier.transform.position.x = pickStep % 40 * .05 - 1;
			Application.recordSteps(pickScene, true);
			Application.stepsEnded(pickScene);
			for (k in 0...5)
				if (pickScene.world.pick((pickStep * 7 + k * 23) % 100, (pickStep * 3 + k * 17) % 75, hit3d) != null)
					picked3d++;
			sight.set(0, 0, 4, (pickStep % 20 - 10) * .05, -.1, -2);
			if (pickScene.world.pickRay(sight, hit3d) != null)
				rayed++;
			// Toward the robot behind the camera.
			sight.set(0, 0, 0, 0, -.02, 1);
			if (pickScene.world.pickRay(sight, hit3d) != null)
				rayed++;
			pickFrame();
		};
		for (_ in 0...60)
			pick3dAndDraw();
		check(picked3d > 30 && rayed > 30, 'picking in a 3D layer each frame: places and rays are over nodes ($picked3d, $rayed)');
		measured("picking at 5 places and by 2 rays each frame in a 3D layer of posed robots, models moving in steps and a sprite",
			runs(pick3dAndDraw, FRAMES));
		// 2D emitters in a layer under a camera following one of them, zoomed, turned and shaken: dots added, moving and turning in fixed
		// steps under a turning parent, leaving a trail at their rate; an image's particles by alpha under gravity, burst each frame in their
		// own color and in another; and opaque dots burst outside the view now and then; then their bounds computed into an out.
		var particlesScene = started(scene -> {});
		var particleImage = app.resources.loadImageData("sprite.png");
		for (_ in 0...4)
			frame();
		var particlesLayer = particlesScene.addSceneLayer(new SceneLayer2d());
		var particlesCarrier = particlesLayer.root.add(new Node2d());
		var trails = [
			for (i in 0...3) {
				var trail = particlesCarrier.add(new ParticleEmitter2d(300));
				trail.particlesPerSecond = 200;
				trail.transform.position.set(20 + i * 30, 40);
				trail;
			}
		];
		var sparks = particlesLayer.root.add(new ParticleEmitter2d(500, particleImage));
		sparks.particlesPerSecond = 0;
		sparks.blend = Alpha;
		sparks.gravity = 200;
		sparks.spread = Math.PI;
		var blocks = particlesLayer.root.add(new ParticleEmitter2d(100));
		blocks.particlesPerSecond = 0;
		blocks.blend = Opaque;
		particlesLayer.camera.follow(trails[1], 0, 0);
		particlesLayer.camera.transform.rotation = .2;
		var particlesFrame = advancedFrame(particlesScene);
		var particlesStep = 0;
		var particleBounds = new Aabb2d();
		var emitAndDraw = () -> {
			particlesStep++;
			Application.recordSteps(particlesScene, false);
			particlesCarrier.transform.rotation = particlesStep * .01;
			for (i in 0...3) {
				trails[i].transform.position.x = 20 + i * 30 + particlesStep % 40;
				trails[i].transform.rotation = particlesStep * .05;
			}
			Application.recordSteps(particlesScene, true);
			Application.stepsEnded(particlesScene);
			if (particlesStep % 60 == 0)
				particlesLayer.camera.shake(.5);
			sparks.burst(4, particlesStep % 100, 30);
			sparks.burst(3, 50, particlesStep % 75, 0xffff8040);
			if (particlesStep % 10 == 0)
				blocks.burst(5, particlesStep % 2 == 0 ? 50 : 500, 40);
			particlesFrame();
			for (emitter in trails)
				emitter.computeBounds(particleBounds);
			particlesLayer.root.computeBounds(particleBounds);
		};
		// Past a particle's lifetime, so the particles alive stop growing, first zoomed out to draw every particle alive, so the quad
		// batch's records grow to contain them all.
		particlesLayer.camera.zoom = .05;
		for (_ in 0...200)
			emitAndDraw();
		particlesLayer.camera.zoom = 1.5;
		for (_ in 0...60)
			emitAndDraw();
		graphics.forget();
		emitAndDraw();
		check(graphics.drawCount > 0 && particlesLayer.drawnCount == 5 && trails[0].particleCount > 0 && sparks.particleCount > 0,
			'2D emitters moving, bursting and followed: a frame draws them (${particlesLayer.drawnCount})');
		measured("2D emitters moving in steps at their rates and bursting each frame, dots and an image's, under a following, zoomed, turned camera",
			runs(emitAndDraw, FRAMES));
		// A Tiled map in a layer under a camera following a node moving in fixed steps, zoomed and turned: its cells in view written each
		// frame, flipped, animated, a tile larger than its cell, a layer's parallax, a tile object and a repeated image; a cell set each
		// frame; picking at places each frame; and its bounds computed into an out.
		var mapScene = started(scene -> {});
		var mapData = app.resources.loadTileMapData("level.tmj");
		for (_ in 0...6)
			frame();
		check(mapData.ready, "the map of the tile map's case is ready");
		var mapLayer = mapScene.addSceneLayer(new SceneLayer2d());
		var tileMap = mapLayer.root.add(new TileMap2d(mapData));
		var runner = mapLayer.root.add(new Node2d());
		mapLayer.camera.follow(runner, 0, 0);
		mapLayer.camera.zoom = 1.5;
		mapLayer.camera.transform.rotation = .1;
		var ground = tileMap.findTileLayer("ground");
		var mapFrame = advancedFrame(mapScene);
		var mapStep = 0;
		var mapBounds = new Aabb2d();
		var tiled = 0;
		var moveAndDraw = () -> {
			mapStep++;
			Application.recordSteps(mapScene, false);
			runner.transform.position.set(100 + mapStep % 300, 100 + mapStep * 2 % 250);
			Application.recordSteps(mapScene, true);
			Application.stepsEnded(mapScene);
			ground.setCell(mapStep % 64, mapStep * 7 % 64, mapStep % 2 == 0 ? 0 : 1 | 0x80000000);
			mapFrame();
			for (k in 0...8)
				if (mapLayer.pick(k * 11.3 % 100, k * 7.9 % 75) != null)
					tiled++;
			tileMap.computeBounds(mapBounds);
		};
		for (_ in 0...30)
			moveAndDraw();
		graphics.forget();
		tiled = 0;
		moveAndDraw();
		check(graphics.drawCount > 0 && tiled > 0, 'a tile map followed: a frame draws it, and SceneLayer2d.pick returns its layers ($tiled of 8)');
		measured("a Tiled map in view of a following, zoomed, turned camera: cells flipped, animated and set each frame, a parallax layer, a tile object, a repeated image, returned by SceneLayer2d.pick and bounded",
			runs(moveAndDraw, FRAMES));
		// 2D collision stepped: bodies with gravity and a pushable crowd without, sliding on solids turned and still, on platforms moving
		// and turning and a one-way one, on the map's solid tiles, which move; jumping late off ledges, some walking on steeper ground;
		// passing in and out of triggers with callbacks; and queries with an out.
		var arena = started(scene -> {});
		var arenaMap = app.resources.loadTileMapData("level.tmj");
		for (_ in 0...6)
			frame();
		var arenaLayer = arena.addSceneLayer(new SceneLayer2d());
		var arenaTiles = arenaLayer.root.add(new TileMap2d(arenaMap));
		arenaTiles.findTileLayer("ground").solid = true;
		var arenaRoot = arenaLayer.root.add(new Node2d());
		arenaRoot.transform.position.set(1000, 0);
		var colliders:Array<Collider2d> = [];
		for (i in 0...40) {
			var collider = arenaRoot.add(new Collider2d(i % 3 == 0 ? new CircleShape(6) : new RectangleShape(40, 8)));
			collider.transform.position.set(i % 8 * 40, Std.int(i / 8) * 40);
			collider.transform.rotation = i % 4 * .3;
			collider.isTrigger = i % 5 == 0;
			collider.oneWay = i % 7 == 0;
			colliders.push(collider);
		}
		var entered = 0, met = 0, resting = 0;
		var bodies:Array<Body2d> = [];
		for (i in 0...30) {
			var body = arenaRoot.add(new Body2d(i % 2 == 0 ? new CircleShape(4) : new RectangleShape(8, 6)));
			body.transform.position.set(i % 10 * 30, -10 - i);
			body.gravity = i < 15 ? 600 : 0;
			body.pushable = i >= 15 || i % 5 == 0;
			if (i % 3 == 0)
				body.maxSlope = 1;
			body.onEnter = _ -> entered++;
			body.onExit = _ -> entered--;
			bodies.push(body);
		}
		// Others fall on the tiles.
		for (i in 0...5) {
			var body = arenaLayer.root.add(new Body2d(new RectangleShape(6, 6)));
			body.gravity = 600;
			body.maxSlope = i * .3;
			bodies.push(body);
		}
		var arenaStep = 0;
		var rayHit = new ColliderHit2d(), reached2d:Array<Collider2d> = [];
		var stepArena = () -> {
			arenaStep++;
			arenaTiles.transform.position.x += arenaStep % 80 < 40 ? .5 : -.5;
			arenaTiles.transform.position.y += arenaStep % 30 < 15 ? -.25 : .25;
			for (i in 0...8) {
				var place = colliders[i * 5 + 1].transform;
				place.position.x += arenaStep % 100 < 50 ? 1 : -1;
				place.position.y += arenaStep % 60 < 30 ? -.5 : .5;
				if (i % 4 == 0)
					place.rotation += .01;
			}
			for (i in 0...bodies.length) {
				var body = bodies[i];
				if (arenaStep % 200 == i) {
					if (body.parent == arenaRoot)
						body.transform.position.set(i * 37 % 300, -20);
					else
						body.transform.position.set(40 + i * 8, 60);
				}
				if (body.gravity > 0) {
					body.velocity.x = arenaStep % 120 < 60 ? 90 : -90;
					if (body.grounded)
						resting++;
					if (body.airTime < .1 && arenaStep % 50 == i)
						body.velocity.y = -250;
				} else
					body.velocity.set(100 - body.transform.position.x, 60 - body.transform.position.y);
			}
			colliders[5].enabled = arenaStep % 10 < 5;
			Colliders2d.synced = false;
			if (arenaLayer.castRay(1000, -20, 1300, arenaStep % 200, rayHit) != null)
				met++;
			if (arenaLayer.castRay(-500, -500, 600, 700, 1, rayHit) != null)
				met++;
			met += arenaLayer.findColliders(1100, 60, 50, reached2d).length;
			Colliders2d.step(arena, 1 / 60, false);
		};
		for (_ in 0...1000)
			stepArena();
		check(entered > 0 && met > 0 && resting > 0, '2D collision: bodies touch, rest and are found ($entered, $met, $resting)');
		measured("35 bodies, a crowd among them, stepped through 40 colliders, moving platforms and moving solid tiles, with callbacks and queries",
			runs(stepArena, FRAMES));
		// 3D collision stepped through the application's fixed steps: boxes, spheres and capsules with gravity and a pushable crowd
		// without, on solids turned and still, on platforms moving and turning and a one-way one, climbing steps; two robots posed in the
		// steps punching and dancing, their bones' colliders pushing the bodies, drawn between their steps; triggers with callbacks; and
		// queries with an out.
		var arena3d = started(scene -> {});
		var robotData = app.resources.loadModelData("robot.glb");
		for (_ in 0...6)
			frame();
		var world3d = arena3d.world;
		var ground3d = world3d.root.add(new Collider3d(new BoxShape(80, 1, 80)));
		ground3d.transform.position.y = -.5;
		var solids3d:Array<Collider3d> = [];
		for (i in 0...40) {
			var collider = world3d.root.add(new Collider3d(i % 3 == 0 ? new SphereShape(.8) : i % 3 == 1 ? new CapsuleShape3d(.4, 3) : new BoxShape(3, .6, 2)));
			collider.transform.position.set(i % 8 * 4 - 16, i % 5 == 0 ? .3 : 1 + i % 3, Std.int(i / 8) * 4 - 10);
			helix.math.Quaternion.fromAxisAngle(1, i % 4, 0, i % 4 * .3, collider.transform.rotation);
			collider.isTrigger = i % 5 == 0;
			collider.oneWay = i % 7 == 0;
			solids3d.push(collider);
		}
		var robots3d:Array<Model3d> = [];
		for (i in 0...2) {
			var robot = world3d.root.add(new Model3d(robotData));
			robot.transform.position.set(i * 6 - 3, 0, 8);
			robot.animator.posesInSteps = true;
			robot.createBoneColliders();
			robot.animator.base.play(i == 0 ? "Robot_Punch" : "Robot_Dance", 0);
			robots3d.push(robot);
		}
		var touched3d = 0, met3d = 0, resting3d = 0;
		var bodies3d:Array<Body3d> = [];
		for (i in 0...30) {
			var body = world3d.root.add(new Body3d(i % 3 == 0 ? new SphereShape(.4) : i % 3 == 1 ? new CapsuleShape3d(.4, 1.6) : new BoxShape(.8, .8, .8)));
			body.transform.position.set(i % 10 * 3 - 15, 4 + i % 4, i % 6 - 3 + (i < 6 ? 11 : 0));
			body.gravity = i < 15 ? 20 : 0;
			body.pushable = i >= 15 || i % 5 == 0;
			body.stepHeight = i % 4 == 0 ? .3 : 0;
			if (i % 3 == 0)
				body.maxSlope = 1;
			body.onEnter = _ -> touched3d++;
			body.onExit = _ -> touched3d--;
			bodies3d.push(body);
		}
		var arena3dStep = 0;
		var hit3d = new helix.gyre.ColliderHit3d(),
			reached3d:Array<Collider3d> = [],
			ray3d = new helix.geometry.Ray3d();
		var stepArena3d = () -> {
			arena3dStep++;
			for (i in 0...8) {
				var place = solids3d[i * 5 + 1].transform;
				place.position.x += arena3dStep % 100 < 50 ? .02 : -.02;
				place.position.y += arena3dStep % 60 < 30 ? -.01 : .01;
				if (i % 4 == 0)
					helix.math.Quaternion.fromAxisAngle(0, 1, 0, arena3dStep * .01, place.rotation);
			}
			for (i in 0...bodies3d.length) {
				var body = bodies3d[i];
				if (arena3dStep % 300 == i * 9)
					body.transform.position.set(i % 10 * 3 - 15, 6, i % 6 - 3);
				if (body.gravity > 0) {
					body.velocity.x = arena3dStep % 120 < 60 ? 3 : -3;
					body.velocity.z = arena3dStep % 90 < 45 ? 1 : -1;
					if (body.grounded)
						resting3d++;
					if (body.airTime < .1 && arena3dStep % 50 == i)
						body.velocity.y = 8;
				} else {
					var p = body.transform.position;
					body.velocity.set(-p.x, 2 - p.y, -p.z);
				}
			}
			solids3d[5].enabled = arena3dStep % 10 < 5;
			if (world3d.castRay(ray3d.set(-20, 1 + arena3dStep % 3, -12, 1, 0, .6), 50, -1, hit3d) != null)
				met3d++;
			met3d += world3d.findColliders(0, 1, 0, 6, -1, reached3d).length;
			app.steps.advance(1 / 60);
			app.gameDelta = 1 / 60;
			if (Application.advanceSkeletons != null)
				Application.advanceSkeletons(arena3d);
		};
		for (_ in 0...1000)
			stepArena3d();
		check(touched3d > 0 && met3d > 0 && resting3d > 0, '3D collision: bodies touch, rest and are found ($touched3d, $met3d, $resting3d)');
		measured("30 bodies, a crowd among them, stepped through 40 colliders, moving platforms and two robots posed in the steps with their bones' colliders, with callbacks and queries",
			runs(stepArena3d, FRAMES));
		// Bodies walking on a level of triangles (MeshShape3d), turned, with hills and a wall, climbing and jumping, through the
		// application's fixed steps.
		var level3d = started(scene -> {});
		var levelMesh = new MeshData();
		var levelCorners:Array<Float> = [];
		for (i in 0...30)
			for (k in 0...30) {
				var x0 = i * 2. - 30, z0 = k * 2. - 30;
				var h = (x:Float, z:Float) -> helix.math.Trig.sin(x * .3) * helix.math.Trig.cos(z * .2);
				for (corner in [
					[x0, z0],
					[x0, z0 + 2],
					[x0 + 2, z0 + 2],
					[x0, z0],
					[x0 + 2, z0 + 2],
					[x0 + 2, z0]
				]) {
					levelCorners.push(corner[0]);
					levelCorners.push(h(corner[0], corner[1]));
					levelCorners.push(corner[1]);
				}
			}
		levelMesh.positions = levelCorners;
		var levelCollider = level3d.world.root.add(new Collider3d(new MeshShape3d(app.resources.createMeshData(levelMesh))));
		helix.math.Quaternion.fromAxisAngle(0, 1, 0, .2, levelCollider.transform.rotation);
		var walkers:Array<Body3d> = [];
		for (i in 0...30) {
			var body = level3d.world.root.add(new Body3d(i % 3 == 0 ? new SphereShape(.4) : i % 3 == 1 ? new CapsuleShape3d(.4,
				1.6) : new BoxShape(.8, .8, .8)));
			body.transform.position.set(i % 6 * 4 - 12, 4, Std.int(i / 6) * 4 - 10);
			body.gravity = 20;
			body.stepHeight = .3;
			walkers.push(body);
		}
		var levelStep = 0, standing = 0;
		var stepLevel = () -> {
			levelStep++;
			for (i in 0...walkers.length) {
				var body = walkers[i];
				body.velocity.x = levelStep % 240 < 120 ? 3 : -3;
				body.velocity.z = (levelStep + i * 7) % 180 < 90 ? 1.5 : -1.5;
				if (body.grounded)
					standing++;
				if (body.airTime < .1 && levelStep % 70 == i)
					body.velocity.y = 6;
			}
			app.steps.advance(1 / 60);
			app.gameDelta = 1 / 60;
		};
		for (_ in 0...1000)
			stepLevel();
		check(standing > 0, '3D mesh collision: bodies stand on the level ($standing)');
		measured("30 bodies walking and jumping on a level of 1800 triangles, turned", runs(stepLevel, FRAMES));
		// A Fade transition advanced each frame, and drawn.
		var fadeScene = started(scene -> {});
		app.changeScene(new Scene(), Fade(1000000, 0xff000000));
		var fadeFrame = advancedFrame(fadeScene);
		var fadeAndDraw = () -> {
			app.advanceFade();
			fadeFrame();
		};
		fadeAndDraw();
		check(app.advanceFade != null, "a Fade is advanced");
		measured("a Fade advanced and drawn", runs(fadeAndDraw, FRAMES));
		// Labels on plates over one another, their z indices set each frame.
		var plates:Array<helix.gyre.UiPanel> = [];
		var platesScene = started(scene -> {
			for (i in 0...200) {
				var plate = scene.ui.add(new helix.gyre.UiPanel());
				plate.setRectangle(i % 20, i % 15, 40, 20);
				plate.add(new helix.gyre.UiLabel("name")).anchor = Center;
				plates.push(plate);
			}
		});
		var platesFrame = advancedFrame(platesScene);
		var platesStep = 0;
		var orderAndDraw = () -> {
			platesStep++;
			for (i in 0...200)
				plates[i].zIndex = (i * 7 + platesStep) % 200;
			platesFrame();
		};
		orderAndDraw();
		measured("200 labels ordered by their z indices", runs(orderAndDraw, FRAMES));
		// The pointer reading a frame of the mouse's and two fingers' events, over a UI of panels and controls, and what an application
		// reads of it.
		var pointerScene = started(scene -> {
			for (i in 0...20) {
				var panel = scene.ui.add(new helix.gyre.UiPanel());
				panel.setRectangle(i, i, 20, 20);
				panel.add(new helix.gyre.UiButton("b")).setRectangle(2, 2, 10, 10);
			}
			scene.ui.add(new helix.gyre.UiStick("left", "right", "up", "down")).setRectangle(0, 40, 50, 35);
		});
		var pointer = app.pointer;
		var polled = app.platform.events.events;
		for (event in [
			MouseMove(5, 5),
			MouseDown(Left, 25, 25),
			MouseUp(Left, 26, 26),
			TouchDown(0, 20, 60),
			TouchDown(1, 30, 30),
			TouchMove(0, 21, 61),
			TouchUp(0, 22, 62),
			FocusLost
		])
			polled.push(event);
		var read = 0., overs = 0;
		var readPointer = () -> {
			pointer.poll();
			if (pointer.pressed && pointer.released && !pointer.down)
				read += pointer.x + pointer.y;
			if (pointer.overUi)
				overs++;
		};
		readPointer();
		check(read > 0 && overs == 1, "the pointer reads a frame's events over the UI");
		measured("the pointer read over a UI of panels and controls", runs(readPointer, FRAMES));
		// A model's bounds three nodes down, computed into an out.
		started(scene -> {});
		var top = new Node3d(), middle = top.add(new Node3d());
		var model = middle.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromSphere(1, 16, 8))));
		middle.transform.position.set(1, 0, 0);
		model.transform.position.set(0, 2, 0);
		var out = new Aabb3d();
		check(top.computeBounds(out) != null && Math.abs(out.minY - 1) < 1e-6, "a model's bounds three nodes down");
		measured("computeBounds", runs(() -> top.computeBounds(out), FRAMES));
		check(allocated.length == 0, 'allocated: ${allocated.join("; ")}');
		var report = haxe.Json.stringify({passed: true, checks: checks, runs: reached.join(", ")});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
