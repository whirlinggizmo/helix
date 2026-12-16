import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.SceneLayer2d;
import helix.gyre.Node2d;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Scene;
import helix.gyre.SpriteSheet;
import helix.log.Log;
import helix.log.LogLevel;
import helix.services.images.ImageData;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's `SpriteSheet` and `AnimatedSprite2d` (SCENE2D.md step 4) over the renderer tests' fakes and their stand-in GPU that
	draws quads into pixels (`PixelGraphics`): the clips' code installed by the first animated sprite alone; a sheet of equal cells
	created from an image and its clips added in code, with their refusals; a clip played at its frames a second, looping and once,
	`speed`, a play of the clip playing continued, a finished clip played again, `stop`, an unknown clip refused, and the frame read in
	`update` the frame drawn; the scene's pause and the process modes; Aseprite's JSON in its hash form (its frames in the file's order)
	and its array form, a sheet without tags, the four directions, each frame's duration, a second tag of a name skipped, a trimmed
	frame placed, flipped and bounded, the image beside the JSON, and the files refused; a sheet loading, its image loading, failed,
	reloaded with the clip playing continued or stopped, and after a lost context; another sheet assigned; and the uses of the sheet and
	its image ended with the sprite and the scene. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class AnimatedSprite2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	// The background the scenes are cleared to.
	static inline final BACKGROUND = 0xff202020;

	// The four cells' colors of the sheet created in code, left to right.
	static final COLORS = [0xffff0000, 0xff00ff00, 0xff0000ff, 0xffffffff];

	// Whether code throws.
	static function throws(code:Void->Void):Bool {
		try
			code()
		catch (_:Dynamic)
			return true;
		return false;
	}

	// The errors logged while code runs.
	static function errorsOf(code:Void->Void):Array<String> {
		var errors = [];
		var listener = (level:LogLevel, line:String) -> if (level == LogLevel.Error) errors.push(line);
		Log.listen(listener);
		code();
		Log.unlisten(listener);
		return errors;
	}

	// One frame of a number of seconds.
	static function frame(seconds = 1 / 60):Void
		SceneLayer2dTests.frame(seconds);

	// The next frame drawn and recorded alone.
	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	// The frame's pixel at a design pixel, as SceneLayer2dTests reads it.
	static function at(x:Float, y:Float):Int
		return SceneLayer2dTests.at(x, y);

	// The application's scene started with the files an Aseprite sheet's checks read added to the fakes, as SceneLayer2dTests.start starts it.
	static function start(scene:Scene):Void {
		Application.createPlatform = options -> {
			var platform = RendererTests.fakes(options);
			for (path => text in files())
				RendererTests.files.files.set(path, Bytes.ofString(text));
			return platform;
		};
		var app = SceneLayer2dTests.app = new Application({
			title: "Clips",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		RendererTests.app = app;
		app.start(scene);
		for (_ in 0...4)
			frame(.001);
		check(app.scene == scene, "the scene is entered");
		app.steps.reset();
	}

	// An Aseprite frame: its cell in the image, where the cell is in the frame's untrimmed source, and its duration in milliseconds.
	static function asepriteFrame(x:Int, y:Int, w:Int, h:Int, duration:Int, ?sourceX:Int, ?sourceY:Int, ?sourceWidth:Int, ?sourceHeight:Int,
			rotated = false):String {
		var sx = sourceX == null ? 0 : sourceX,
			sy = sourceY == null ? 0 : sourceY;
		var sw = sourceWidth == null ? w : sourceWidth,
			sh = sourceHeight == null ? h : sourceHeight;
		var trimmed = sx != 0 || sy != 0 || sw != w || sh != h;
		return '{"frame": {"x": $x, "y": $y, "w": $w, "h": $h}, "rotated": $rotated, "trimmed": $trimmed, '
			+ '"spriteSourceSize": {"x": $sx, "y": $sy, "w": $w, "h": $h}, "sourceSize": {"w": $sw, "h": $sh}, "duration": $duration}';
	}

	// An Aseprite tag.
	static function tag(name:String, from:Int, to:Int, direction:String):String
		return '{"name": "$name", "from": $from, "to": $to, "direction": "$direction", "color": "#000000ff"}';

	// An Aseprite sheet's meta: its image and its tags.
	static function meta(image:String, tags:Array<String>):String
		return '"meta": {"app": "https://www.aseprite.org/", "version": "1.3.7", "image": "$image", "format": "RGBA8888", '
			+ '"size": {"w": 8, "h": 2}, "scale": "1", "frameTags": [${tags.join(", ")}], "layers": [], "slices": []}';

	// The hero's tags: forward, reverse, ping-pong and ping-pong reversed, then a second tag named fwd, skipped.
	static final HERO_TAGS = [
		tag("fwd", 0, 3, "forward"),
		tag("back", 0, 3, "reverse"),
		tag("bounce", 0, 3, "pingpong"),
		tag("bounceBack", 0, 2, "pingpong_reverse"),
		tag("fwd", 1, 1, "forward")
	];

	// The hero in Aseprite's hash form: four frames of 2 by 2 across an image of 8 by 2, keyed by names in an order that differs from
	// their order sorted and from JavaScript's order of an object's keys, which places the integers first.
	static function hero(image:String):String
		return '{"frames": {\n "z": ${asepriteFrame(0, 0, 2, 2, 100)},\n "10": ${asepriteFrame(2, 0, 2, 2, 200)},\n'
			+ ' "a": ${asepriteFrame(4, 0, 2, 2, 100)},\n "2": ${asepriteFrame(6, 0, 2, 2, 150)}\n},\n${meta(image, HERO_TAGS)}}';

	// The files the checks read: the hero's image of one color (the stand-in decoder paints one), its sheets, and the files refused.
	static function files():Map<String, String> {
		var one = asepriteFrame(0, 0, 2, 2, 100);
		return [
			"hero.png" => "8x2 ffff0000",
			"hero.json" => hero("hero.png"),
			"sheets/hero.png" => "8x2 ff00ff00",
			"sheets/hero.json" => hero("hero.png"),
			"array.json" =>
			'{"frames": [\n {"filename": "b", ${asepriteFrame(6, 0, 2, 2, 100).substr(1)},\n {"filename": "a", ${asepriteFrame(0, 0, 2, 2, 50).substr(1)}\n],\n${meta("hero.png", [tag("walk", 0, 1, "forward")])}}',
			"untagged.json" => '{"frames": {"x": $one, "y": ${asepriteFrame(2, 0, 2, 2, 100)}}, ${meta("hero.png", [])}}',
			"trimmed.json" => '{"frames": {"t": ${asepriteFrame(0, 0, 2, 1, 100, 0, 2, 4, 4)}}, ${meta("hero.png", [])}}',
			"broken.json" => '{"frames": ',
			"frameless.json" => '{${meta("hero.png", [])}}',
			"rotated.json" => '{"frames": {"r": ${asepriteFrame(0, 0, 2, 2, 100, null, null, null, null, true)}}, ${meta("hero.png", [])}}',
			"direction.json" => '{"frames": {"x": $one}, ${meta("hero.png", [tag("odd", 0, 0, "sideways")])}}',
			"range.json" => '{"frames": {"x": $one}, ${meta("hero.png", [tag("far", 0, 9, "forward")])}}',
			"outside.json" => '{"frames": {"x": ${asepriteFrame(7, 0, 2, 2, 100)}}, ${meta("hero.png", [])}}',
			"duration.json" => '{"frames": {"x": ${asepriteFrame(0, 0, 2, 2, 0)}}, ${meta("hero.png", [])}}',
			"gone.json" => '{"frames": {"x": $one}, ${meta("missing.png", [])}}',
			"junk.json" => '{"frames": {"x": $one}, ${meta("bad.png", [])}}'
		];
	}

	// An image of four cells of 2 by 2 in a row, each a color of COLORS, created in code.
	static function cells():ResourceHandle<ImageData> {
		var handle = SceneLayer2dTests.filled(8, 2, COLORS[0]);
		var image = handle.resource;
		for (cell in 1...4)
			for (y in 0...2)
				for (x in 0...2)
					image.setPixel(cell * 2 + x, y, COLORS[cell]);
		return handle;
	}

	// The color a sprite at 50, 40 is drawn in.
	static function shown():Int
		return at(50, 40);

	// The sprite's quad drawn this frame: its corners and its region in the texture.
	static function quadOf(sprite:AnimatedSprite2d):Array<Float> {
		var found = SceneLayer2dTests.quadsOf(sprite);
		return found.length == 1 ? found[0].floats : null;
	}

	static function linking():Void {
		check(!AnimatedSprite2d.installed && Application.stepsEnded == null, "the clips' advance isn't installed before the first animated sprite");
		new SceneLayer2d();
		check(!AnimatedSprite2d.installed && Application.stepsEnded != null, "a 2D layer installs the work after the steps without the clips");
		var sprite = new AnimatedSprite2d();
		check(AnimatedSprite2d.installed && Application.stepsEnded != null, "the first animated sprite installs the clips' advance");
		check(sprite.clip == "" && sprite.frame == 0 && !sprite.finished && sprite.speed == 1, "a new sprite doesn't play a clip");
	}

	static function grid():Void {
		var scene = new Scene2d();
		start(scene);
		var app = SceneLayer2dTests.app;
		var image = cells();
		var uses = ResourceTable.entryOf(image.toInt()).uses;
		var sheetHandle = app.resources.createSpriteSheet(image, 2, 2);
		check(sheetHandle.ready && sheetHandle.resource != null, "a sheet created in code is ready at once");
		var sheet = sheetHandle.resource;
		check(sheet.imageHandle == image && ResourceTable.entryOf(image.toInt()).uses == uses + 1, "the sheet retains its image");
		check(sheet.cellCount == 4 && sheet.clipNames.length == 0, 'equal cells of 2 by 2 across an image of 8 by 2 are 4 (${sheet.cellCount})');
		sheet.addClip("run", [0, 1, 2, 3], 10);
		sheet.addClip("blink", [3, 0]);
		check(sheet.clipNames.join(",") == "run,blink"
			&& sheet.hasClip("run")
			&& !sheet.hasClip("walk"), "addClip adds the clips in order");
		check(sheet.getFrameCount("run") == 4 && sheet.getFrameCount("blink") == 2 && sheet.getFrameCount("walk") == 0, "getFrameCount");
		check(throws(() -> sheet.addClip("run", [0])), "a second clip of a name is refused");
		check(throws(() -> sheet.addClip("", [0])), "a clip without a name is refused");
		check(throws(() -> sheet.addClip("none", [])), "a clip without a cell is refused");
		check(throws(() -> sheet.addClip("low", [-1])), "a negative cell is refused");
		check(throws(() -> sheet.addClip("past", [4])), "a cell past the image's is refused");
		check(throws(() -> sheet.addClip("still", [0], 0)), "a clip of 0 frames a second is refused");
		check(!sheet.hasClip("past") && sheet.clipNames.length == 2, "and a refused clip isn't added");
		check(throws(() -> app.resources.createSpriteSheet(image, 0, 2)), "cells less than a pixel across are refused");
		check(throws(() -> app.resources.createSpriteSheet(ResourceHandle.none, 2, 2)), "a sheet without an image is refused");
		var second = app.resources.createSpriteSheet(image, 4, 2);
		check(second != sheetHandle && second.resource.cellCount == 2, "each call creates another sheet");
		app.resources.release(second);
		check(ResourceTable.isReleased(second.toInt())
			&& ResourceTable.entryOf(image.toInt()).uses == uses + 1, "a released sheet ends its use of its image");
	}

	static function playing():Void {
		var scene = new Scene2d();
		var sprite:AnimatedSprite2d = null;
		var seen = -1;
		var sheetHandle:ResourceHandle<SpriteSheet> = ResourceHandle.none;
		scene.onEnter = s -> {
			sheetHandle = s.application.resources.createSpriteSheet(cells(), 2, 2);
			sheetHandle.resource.addClip("run", [0, 1, 2, 3], 10);
			sheetHandle.resource.addClip("once", [1, 2], 10);
			sprite = s.world.root.add(new AnimatedSprite2d(sheetHandle));
			sprite.transform.position.set(50, 40);
			sprite.width = sprite.height = 10;
		};
		scene.onUpdate = s -> seen = sprite.frame;
		start(scene);
		drawn();
		check(shown() == COLORS[0] && sprite.clip == "" && sprite.frame == 0, "before a play the sprite draws the sheet's first cell");
		check(sprite.imageHandle == sheetHandle.resource.imageHandle && sprite.regionWidth == 2 && sprite.regionX == 0,
			"its image and region are the sheet's and the cell's");
		var quad = quadOf(sprite);
		check(near(quad[8], 0) && near(quad[10], .25), 'the cell is a quarter of the image (${quad})');
		sprite.play("run");
		check(sprite.clip == "run" && sprite.frame == 0 && !sprite.finished, "play starts the clip at its first frame");
		drawn(.06);
		check(sprite.frame == 0 && shown() == COLORS[0], "a frame lasts a tenth of a second at 10 frames a second");
		drawn(.06);
		check(sprite.frame == 1 && shown() == COLORS[1] && seen == 1, 'the next frame once it has passed, read in update as drawn (${sprite.frame})');
		check(sprite.regionX == 2, "the region follows the frame");
		sprite.play("run");
		check(sprite.frame == 1, "a play of the clip playing continues it");
		for (_ in 0...3)
			frame(.1);
		check(sprite.frame == 0 && !sprite.finished, 'a looping clip starts again after its last frame (${sprite.frame})');
		sprite.speed = 10;
		drawn(.145);
		check(sprite.frame == 2 && shown() == COLORS[2], 'a frame of 1.45 s at a speed of 10 passes 14 frames, three loops and 2 frames (${sprite.frame})');
		sprite.speed = -1;
		check(sprite.speed == 0, "a negative speed is clamped to 0");
		frame(.2);
		check(sprite.frame == 2, "at a speed of 0 the clip stands still");
		sprite.speed = 1;
		var errors = errorsOf(() -> sprite.play("walk"));
		check(errors.length == 1 && sprite.clip == "run" && sprite.frame == 2, 'a clip the sheet doesn\'t contain is refused and logged (${errors})');
		errors = errorsOf(() -> sprite.play(""));
		check(errors.length == 1 && sprite.clip == "run", "an empty clip's name is refused and logged");
		sprite.play("once", false);
		check(sprite.clip == "once" && sprite.frame == 0, "another clip starts at its first frame");
		drawn(.12);
		check(sprite.frame == 1 && !sprite.finished && shown() == COLORS[2], "a clip played once advances");
		drawn(.12);
		check(sprite.frame == 1 && sprite.finished && sprite.clip == "once" && shown() == COLORS[2],
			"and finishes once its last frame has lasted its time, its last frame drawn");
		frame(.3);
		check(sprite.frame == 1 && sprite.finished, "a finished clip stays at its last frame");
		sprite.play("once", false);
		check(sprite.frame == 0 && !sprite.finished, "a finished clip played again starts again");
		frame(.12);
		sprite.stop();
		check(sprite.clip == "" && sprite.frame == 0 && !sprite.finished, "stop ends the clip");
		drawn(.5);
		check(shown() == COLORS[2], "a stopped sprite draws the cell it drew");
		sprite.play("run");
		frame(.12);
		check(sprite.frame == 1, "and plays again from a clip's first frame");
		// Without a size, the sprite is drawn at the cell's size in pixels.
		sprite.width = sprite.height = 0;
		drawn(.01);
		check(SceneLayer2dTests.cornersAre(quadOf(sprite), 49, 39, 51, 41), 'without a size the sprite is the cell\'s size (${quadOf(sprite)})');
		var box = sprite.computeBounds();
		check(near(box.width, 2) && near(box.height, 2), "and its bounds are the cell's");
	}

	static function pausing():Void {
		var scene = new Scene2d();
		var sprite:AnimatedSprite2d = null;
		scene.onEnter = s -> {
			var sheet = s.application.resources.createSpriteSheet(cells(), 2, 2);
			sheet.resource.addClip("run", [0, 1, 2, 3], 10);
			sprite = s.world.root.add(new AnimatedSprite2d(sheet));
		};
		start(scene);
		// The frame reached after .12 s from the clip's start.
		var after = () -> {
			sprite.stop();
			sprite.play("run");
			frame(.12);
			return sprite.frame;
		};
		scene.paused = true;
		check(after() == 0, "a pausable sprite stands still while the scene is paused");
		sprite.processMode = Always;
		check(after() == 1, "a sprite running Always advances while the scene is paused");
		sprite.processMode = Inherit;
		scene.world.processMode = Always;
		check(after() == 1, "and so does a sprite in a layer running Always");
		scene.world.processMode = Inherit;
		check(after() == 0, "a layer at Inherit stops it again");
		scene.paused = false;
		check(after() == 0, "the frame after the pause is discarded, as the scene's is");
		check(after() == 1, "then the sprite advances");
		sprite.visible = false;
		check(after() == 1, "a sprite that isn't visible advances");
		sprite.visible = true;
		scene.world.visible = false;
		check(after() == 1, "and so does one in a layer that isn't visible");
		scene.world.visible = true;
		var parent = sprite.parent;
		parent.remove(sprite);
		check(after() == 0, "a sprite outside the scene's layers doesn't advance");
		parent.add(sprite);
		scene.removeSceneLayer(scene.world);
		check(after() == 0, "a sprite in a layer removed from the scene doesn't advance either");
		scene.addSceneLayer(scene.world);
		check(after() == 1, "added again, it advances");
	}

	static function aseprite():Void {
		var scene = new Scene2d();
		start(scene);
		var app = SceneLayer2dTests.app;
		var resources = app.resources;
		var heroHandle = resources.loadSpriteSheet("hero.json");
		check(resources.loadSpriteSheet("hero.json") == heroHandle, "a second request for a path returns the same handle");
		check(throws(() -> resources.loadSpriteSheet("hero.png")), "a path that isn't a .json is refused");
		check(!heroHandle.ready, "a sheet loads");
		for (_ in 0...3)
			frame();
		check(heroHandle.ready, "then is ready, its image with it");
		var hero = heroHandle.resource;
		check(hero.imageHandle.ready && hero.imageHandle.resource.width == 8 && hero.cellCount == 4, "its image and its four frames");
		check(hero.clipNames.join(",") == "fwd,back,bounce,bounceBack", 'its tags are its clips, a second tag of a name skipped (${hero.clipNames})');
		check(hero.getFrameCount("fwd") == 4 && hero.getFrameCount("back") == 4 && hero.getFrameCount("bounce") == 6 && hero.getFrameCount("bounceBack") == 4,
			"a ping-pong clip returns without repeating its ends");
		check(throws(() -> hero.addClip("more", [0])), "a sheet read from a file refuses addClip");
		var sprite = scene.world.root.add(new AnimatedSprite2d(heroHandle));
		sprite.transform.position.set(50, 40);
		// Each clip's frames, by their cells' left edges: the frames are in the file's order, z, 10, a, 2.
		var lefts = (clip:String, times:Array<Float>) -> {
			sprite.play(clip);
			frame(.001);
			var out = [sprite.regionX];
			for (t in times) {
				frame(t);
				out.push(sprite.regionX);
			}
			sprite.stop();
			return out.join(",");
		};
		// The durations: z 0.1 s, 10 0.2 s, a 0.1 s, 2 0.15 s, each under a frame's longest, a quarter of a second.
		var forward = lefts("fwd", [.1, .2, .1, .15]);
		check(forward == "0,2,4,6,0", 'forward, each frame its own duration ($forward)');
		check(lefts("back", [.15, .1, .2, .1]) == "6,4,2,0,6", "reverse");
		check(lefts("bounce", [.1, .2, .1, .15, .1, .2]) == "0,2,4,6,4,2,0", "ping-pong");
		check(lefts("bounceBack", [.1, .2, .1, .2]) == "4,2,0,2,4", "ping-pong reversed");
		sprite.play("fwd");
		frame(.15);
		check(sprite.frame == 1, "a frame of 0.2 s at 0.15 s");
		frame(.1);
		check(sprite.frame == 1, "still at 0.25 s");
		frame(.06);
		check(sprite.frame == 2, "the next at 0.31 s");
		// The array form, the image beside the JSON, and a sheet without tags.
		var array = resources.loadSpriteSheet("array.json"),
			beside = resources.loadSpriteSheet("sheets/hero.json"),
			untagged = resources.loadSpriteSheet("untagged.json");
		for (_ in 0...3)
			frame();
		check(array.ready && array.resource.cellCount == 2 && array.resource.getFrameCount("walk") == 2, "the array form");
		var walker = scene.world.root.add(new AnimatedSprite2d(array));
		walker.play("walk");
		frame(.001);
		check(walker.regionX == 6, "its frames in the array's order");
		frame(.11);
		check(walker.regionX == 0, "each its duration");
		check(beside.ready && beside.resource.imageHandle.resource.getPixel(0, 0) == 0xff00ff00, "the image is read beside the JSON");
		check(untagged.ready && untagged.resource.clipNames.join(",") == "default" && untagged.resource.getFrameCount("default") == 2,
			"a sheet without tags has one clip, default, of every frame");
		// The files refused: each fails, logged with the path.
		var warnings = [];
		var listener = (level:LogLevel, line:String) -> if (level == LogLevel.Warning) warnings.push(line);
		Log.listen(listener);
		var refused = [
			for (path in [
				"broken.json",
				"frameless.json",
				"rotated.json",
				"direction.json",
				"range.json",
				"outside.json",
				"duration.json",
				"gone.json",
				"junk.json",
				"none.json"
			])
				path => resources.loadSpriteSheet(path)
		];
		for (_ in 0...4)
			frame();
		Log.unlisten(listener);
		for (path => handle in refused) {
			check(handle.failed && handle.resource == null, '$path fails');
			check([for (w in warnings) if (w.indexOf(path) >= 0) w].length == 1, '$path\'s failure is logged with its path (${warnings})');
		}
		// A sprite of a failed sheet is drawn magenta, 32 units across.
		var failed = scene.world.root.add(new AnimatedSprite2d(refused["broken.json"]));
		failed.transform.position.set(70, 40);
		failed.play("fwd");
		drawn();
		check(at(70, 40) == 0xffff00ff && at(55, 40) == 0xffff00ff && at(53, 40) == BACKGROUND && failed.clip == "fwd",
			"a sprite whose sheet failed is drawn magenta, 32 units across");
	}

	static function trimmed():Void {
		var scene = new Scene2d();
		start(scene);
		var app = SceneLayer2dTests.app;
		var handle = app.resources.loadSpriteSheet("trimmed.json");
		for (_ in 0...3)
			frame();
		var sprite = scene.world.root.add(new AnimatedSprite2d(handle));
		sprite.transform.position.set(50, 40);
		drawn();
		// The cell is 2 by 1 at 0, 2 of a source of 4 by 4: at a size of 4 by 4 about the middle, from 48, 40 to 50, 41.
		check(SceneLayer2dTests.cornersAre(quadOf(sprite), 48, 40, 50, 41), 'a trimmed frame is placed in its source\'s size (${quadOf(sprite)})');
		sprite.width = sprite.height = 8;
		drawn();
		check(SceneLayer2dTests.cornersAre(quadOf(sprite), 46, 40, 50, 42), 'and scaled with it (${quadOf(sprite)})');
		var box = sprite.computeBounds();
		check(near(box.minX, 46) && near(box.maxX, 50) && near(box.minY, 40) && near(box.maxY, 42), 'its bounds are the trimmed cell\'s (${box})');
		sprite.flipX = true;
		drawn();
		var quad = quadOf(sprite);
		check(SceneLayer2dTests.cornersAre(quad, 50, 40, 54, 42)
			&& near(quad[8], .25)
			&& near(quad[10], 0), 'flipX mirrors the cell in its source (${quad})');
		sprite.flipX = false;
		sprite.flipY = true;
		drawn();
		check(SceneLayer2dTests.cornersAre(quadOf(sprite), 46, 38, 50, 40), 'flipY too (${quadOf(sprite)})');
	}

	static function loads():Void {
		var scene = new Scene2d();
		var preloaded:ResourceHandle<SpriteSheet> = ResourceHandle.none;
		var readyInEnter = false;
		scene.onPreload = s -> preloaded = SceneLayer2dTests.app.resources.loadSpriteSheet("hero.json");
		scene.onEnter = s -> readyInEnter = preloaded.ready;
		start(scene);
		check(readyInEnter, "a sheet requested in preload is ready in enter, its image too");
		var app = SceneLayer2dTests.app;
		var resources = app.resources;
		// A sheet loading: the sprite isn't drawn, and its clip waits.
		RendererTests.decoder.hold = true;
		var later = resources.loadSpriteSheet("sheets/hero.json");
		var sprite = scene.world.root.add(new AnimatedSprite2d(later));
		sprite.transform.position.set(50, 40);
		sprite.play("bounce");
		drawn(.5);
		check(!later.ready
			&& sprite.clip == "bounce"
			&& sprite.frame == 0
			&& at(50, 40) == BACKGROUND
			&& sprite.computeBounds() == null,
			"while its sheet loads, a sprite's clip waits and it isn't drawn");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame(.001);
		check(later.ready && sprite.clip == "bounce" && sprite.frame == 0, "once ready, the clip plays from its first frame");
		drawn(.12);
		check(sprite.frame == 1 && at(50, 40) == 0xff00ff00, "and the sprite is drawn");
		// A clip the sheet turns out not to contain: logged once the sheet is ready, and the sprite stops.
		RendererTests.decoder.hold = true;
		var other = resources.loadSpriteSheet("array.json");
		var waiting = scene.world.root.add(new AnimatedSprite2d(other));
		waiting.play("fwd");
		RendererTests.decoder.hold = false;
		var errors = errorsOf(() -> for (_ in 0...3)
			frame());
		check(errors.length == 1 && waiting.clip == "", 'a clip the arriving sheet doesn\'t contain stops the sprite, logged (${errors})');
		// An image loading and failed under a sheet created in code.
		RendererTests.decoder.hold = true;
		var loadingImage = resources.loadImageData("b.png");
		var grid = resources.createSpriteSheet(loadingImage, 2, 2);
		check(grid.ready && grid.resource.cellCount == 0, "a sheet of equal cells counts 0 while its image loads");
		var gridSprite = scene.world.root.add(new AnimatedSprite2d(grid));
		gridSprite.transform.position.set(20, 20);
		drawn();
		check(at(20, 20) == BACKGROUND, "and its sprite isn't drawn");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		drawn();
		check(grid.resource.cellCount == 4
			&& SceneLayer2dTests.cornersAre(quadOf(gridSprite), 19, 19, 21, 21), "once the image is ready, the cells are read");
		var failedGrid = scene.world.root.add(new AnimatedSprite2d(resources.createSpriteSheet(resources.loadImageData("bad.png"), 2, 2)));
		failedGrid.transform.position.set(80, 60);
		for (_ in 0...3)
			frame();
		drawn();
		check(at(80, 60) == 0xffff00ff, "a sheet whose image failed is drawn magenta");
		// A hot reload: the clip playing continues in the new sheet, and the old sheet's image is released once the sprite draws the new.
		sprite.play("fwd");
		frame(.12);
		var oldSheet = later.resource, oldImage = later.resource.imageHandle;
		RendererTests.files.files.set("sheets/hero.json",
			Bytes.ofString('{"frames": {"p": ${asepriteFrame(0, 0, 2, 2, 100)}, "q": ${asepriteFrame(4, 0, 2, 2, 100)}}, ${meta("hero.png", [tag("fwd", 0, 1, "forward")])}}'));
		app.assets.notifyChanged("sheets/hero.json");
		for (_ in 0...3)
			frame(.001);
		check(later.resource != oldSheet && later.resource.cellCount == 2, "the changed file is read again");
		check(sprite.clip == "fwd" && sprite.frame == 1 && sprite.regionX == 4, 'the clip playing continues at its frame in the new sheet (${sprite.regionX})');
		check(sprite.imageHandle == later.resource.imageHandle
			&& ResourceTable.isReleased(oldImage.toInt()), "the old sheet's image is released");
		RendererTests.files.files.set("sheets/hero.json",
			Bytes.ofString('{"frames": {"p": ${asepriteFrame(0, 0, 2, 2, 100)}}, ${meta("hero.png", [tag("idle", 0, 0, "forward")])}}'));
		app.assets.notifyChanged("sheets/hero.json");
		errors = errorsOf(() -> for (_ in 0...3)
			frame(.001));
		check(sprite.clip == "" && errors.length == 1 && sprite.regionX == 0, 'a reload without the clip playing stops the sprite, logged (${errors})');
		RendererTests.files.files.set("sheets/hero.json", Bytes.ofString("junk"));
		var kept = later.resource;
		app.assets.notifyChanged("sheets/hero.json");
		for (_ in 0...3)
			frame();
		check(later.resource == kept && later.ready, "a broken file loaded again retains the sheet");
		// A lost context: the sprite draws its image's new copy.
		var before = sprite.drawnTexture;
		RendererTests.events.next.push(GraphicsRestored);
		drawn();
		check(sprite.drawnTexture != before && at(50, 40) == 0xff00ff00, "after a lost context the sprite draws its image's new copy");
	}

	static function sheets():Void {
		var scene = new Scene2d();
		start(scene);
		var resources = SceneLayer2dTests.app.resources;
		var image = cells();
		var first = resources.createSpriteSheet(image, 2, 2),
			second = resources.createSpriteSheet(image, 2, 2),
			third = resources.createSpriteSheet(image, 2, 2);
		first.resource.addClip("run", [0, 1], 10);
		second.resource.addClip("run", [2, 3, 0], 10);
		third.resource.addClip("idle", [3], 10);
		var sprite = scene.world.root.add(new AnimatedSprite2d(first));
		sprite.transform.position.set(50, 40);
		sprite.play("run");
		frame(.12);
		sprite.sheetHandle = second;
		drawn(.001);
		check(sprite.clip == "run" && sprite.frame == 1 && sprite.imageHandle == image && sprite.regionX == 6,
			"another sheet with the clip continues it at its frame");
		var errors = errorsOf(() -> {
			sprite.sheetHandle = third;
			frame(.001);
		});
		check(sprite.clip == "" && errors.length == 1, "another sheet without the clip stops it, logged");
		var firstUses = ResourceTable.entryOf(first.toInt()).uses;
		sprite.sheetHandle = first;
		check(ResourceTable.entryOf(first.toInt()).uses == firstUses + 1, "the sprite retains its sheet");
		sprite.play("run");
		sprite.sheetHandle = ResourceHandle.none;
		drawn(.2);
		check(sprite.clip == "" && sprite.imageHandle == image && at(50, 40) == COLORS[0],
			"without a sheet the sprite stops and draws its image and region as a Sprite2d");
		check(ResourceTable.entryOf(first.toInt()).uses == firstUses, "and ends its use of the sheet");
		errors = errorsOf(() -> sprite.play("run"));
		check(errors.length == 1 && sprite.clip == "", "a play without a sheet is refused and logged");
	}

	static function disposal():Void {
		var scene = new Scene2d();
		var sprite:AnimatedSprite2d = null;
		var sheetHandle:ResourceHandle<SpriteSheet> = ResourceHandle.none;
		var image:ResourceHandle<ImageData> = ResourceHandle.none;
		scene.onEnter = s -> {
			image = cells();
			sheetHandle = s.application.resources.createSpriteSheet(image, 2, 2);
			sheetHandle.resource.addClip("run", [0, 1], 10);
			sprite = s.world.root.add(new AnimatedSprite2d(sheetHandle));
			sprite.play("run");
		};
		start(scene);
		var app = SceneLayer2dTests.app;
		var sheetUses = ResourceTable.entryOf(sheetHandle.toInt()).uses,
			imageUses = ResourceTable.entryOf(image.toInt()).uses;
		var count = AnimatedSprite2d.animated.length;
		sprite.dispose();
		check(ResourceTable.entryOf(sheetHandle.toInt()).uses == sheetUses - 1
			&& ResourceTable.entryOf(image.toInt()).uses == imageUses - 1,
			"a disposed sprite ends its uses of its sheet and its image");
		var errors = errorsOf(() -> sprite.play("run"));
		check(errors.length == 1 && sprite.clip == "", "a play on a disposed sprite, its clip stopped as it was disposed, is refused and logged");
		frame();
		check(AnimatedSprite2d.animated.length == count - 1, "and the sprite is forgotten at the next advance");
		app.changeScene(new Scene());
		for (_ in 0...4)
			frame();
		check(ResourceTable.isReleased(sheetHandle.toInt()) && ResourceTable.isReleased(image.toInt()),
			"the scene's sheet and its image are released with the scene");
	}

	static function main():Void {
		linking();
		grid();
		playing();
		pausing();
		aseprite();
		trimmed();
		loads();
		sheets();
		disposal();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
