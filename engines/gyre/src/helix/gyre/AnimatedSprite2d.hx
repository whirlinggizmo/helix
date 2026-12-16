package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.GpuImages;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Walk2d;
import helix.log.Log;
import helix.math.Matrix3;

/** Represents a sprite that plays the clips of a sprite sheet (`SpriteSheet`): a character's run, a coin's spin, an explosion.

	While the sprite has a sheet, its `imageHandle` is the sheet's image and its region is the cell of the frame shown, both set by the
	sprite. Before a clip is played, and after `stop`, the cell shown last is drawn, the sheet's first cell at the start. Without a size,
	the sprite is drawn at the cell's size in pixels. A trimmed frame of Aseprite's is drawn at its place in its untrimmed source, the
	source sized by `width` and `height` and placed at the anchor.

	A clip advances once a frame, after the fixed steps and before `update`, by the frame's seconds times `speed`, so `update` reads the
	frame drawn. Each frame is shown for its own time. The sprite follows its `Node2d.processMode`: while the scene is paused, a pausable
	sprite stands still where it is. A sprite advances while it is in one of the current scene's layers, whether or not it is visible.

	The sprite uses its sheet's resource while the sheet is assigned, and the use ends when the sprite is disposed. While the sheet or
	its image loads, the sprite isn't drawn and a clip played waits, starting from its first frame once the sheet is ready. After the
	sheet's load failed, the sprite is drawn solid magenta, 32 by 32 units without a size, as a `Sprite2d` of a failed image is. A sheet
	loaded again after its file changed, or another sheet assigned, continues the clip playing at its frame. A clip the sheet doesn't
	contain stops the sprite, and the clip's name is logged.

	```haxe
	var hero = world.root.add(new AnimatedSprite2d(resources.loadSpriteSheet("hero.json")));
	hero.play("run");
	``` */
class AnimatedSprite2d extends Sprite2d {
	/** Creates a sprite that doesn't play a clip.

		@param sheetHandle  Optional. The sheet's handle, from `Resources.createSpriteSheet` or `Resources.loadSpriteSheet`. Without a sheet,
			the sprite is drawn as a `Sprite2d` is. */
	public function new(?sheetHandle:ResourceHandle<SpriteSheet>) {
		super();
		install();
		animated.push(this);
		if (sheetHandle != null)
			this.sheetHandle = sheetHandle;
	}

	/** Gets or sets the sheet whose clips are played, or `ResourceHandle.none`. The sprite retains it. Assigning another sheet continues
		the clip playing in the new sheet, at its frame. Assigning `ResourceHandle.none` stops the clip, and the sprite retains the image and
		the region it drew. */
	public var sheetHandle(default, set):ResourceHandle<SpriteSheet> = ResourceHandle.none;

	/** Gets or sets how fast the clips play. 1 by default. 2 plays them twice as fast, and at 0 the clip stands still. A negative speed is
		clamped to 0. */
	public var speed(default, set):Float = 1;

	/** Gets the name of the clip playing or finished, or an empty string after `stop` and before the first `play`. */
	public var clip(default, null):String = "";

	/** Gets the frame of the clip shown, from 0 to the clip's frame count less one (`SpriteSheet.getFrameCount`). 0 without a clip. */
	public var frame(default, null):Int = 0;

	/** Gets a value indicating whether the clip, played once, has shown its last frame for that frame's time. The last frame remains
		drawn. False while a clip plays, and false for a clip that loops. */
	public var finished(default, null):Bool = false;

	/** Plays a clip of the sheet from its first frame. A play of the clip playing continues it where it is, so `play` is called each
		frame a state lasts. A play of a finished clip starts it again.

		A clip the sheet doesn't contain is refused and logged, and the sprite is unchanged. While the sheet loads, the clip is played
		from its first frame once the sheet is ready.

		@param clip  The clip's name, as `SpriteSheet.clipNames` lists it.
		@param loop  Optional. Whether the clip starts again after its last frame. True by default. Played once, the clip stops at its last
			frame and `finished` is set. */
	public function play(clip:String, loop:Bool = true):Void {
		if (refused("play"))
			return;
		if (clip == null || clip == "") {
			Log.error('play of a clip without a name is refused', "gyre");
			return;
		}
		if (sheetHandle.toInt() == 0) {
			Log.error('play of the clip $clip on a sprite without a sheet is refused', "gyre");
			return;
		}
		var sheet = sync();
		var found = -1;
		if (sheet != null) {
			found = sheet.findClip(clip);
			if (found < 0) {
				Log.error('play of the clip $clip, which the sprite\'s sheet doesn\'t contain, is refused', "gyre");
				return;
			}
		}
		this.loop = loop;
		if (clip == this.clip && !finished)
			return;
		this.clip = clip;
		clipIndex = found;
		frame = 0;
		elapsed = 0;
		finished = false;
		if (sheet != null)
			showFrame(sheet);
	}

	/** Stops the clip. The sprite draws the cell it drew, `clip` is an empty string and `frame` is 0. */
	public function stop():Void {
		if (!refused("stop"))
			stopClip();
	}

	// Whether the clips' advance is installed, and every animated sprite created and not disposed, advanced each frame while in the
	// current scene's layers.
	static var installed = false;
	static final animated:Array<AnimatedSprite2d> = [];

	// The frame's quad in the sprite's units, written by placeCell and placeFailed.
	static var quadLeft = 0.;
	static var quadTop = 0.;
	static var quadRight = 0.;
	static var quadBottom = 0.;

	// Whether the clip loops, and the seconds the frame shown has lasted, times the speed.
	var loop = true;
	var elapsed = 0.;
	// The clip's place in the sheet's clips, or -1 without a clip or while the sheet isn't ready.
	var clipIndex = -1;
	// The sheet the clip, the image and the region were last matched to, or null until the sheet is ready and after another is assigned:
	// a sheet loaded again is another object.
	var readSheet:Null<SpriteSheet> = null;
	// The cell drawn: the frame's while a clip plays, and the last one drawn after it stops.
	var shownCell = 0;

	// Installs the clips' advance after each frame's fixed steps, with the layers' work after the steps it follows.
	static function install():Void {
		if (installed)
			return;
		installed = true;
		SceneLayer.installSteps();
		Application.stepsEnded = endSteps;
	}

	// After a frame's fixed steps: the layers' work, then the clips advanced.
	static function endSteps(scene:Scene):Void {
		SceneLayer.endLayerSteps(scene);
		advanceAll(scene);
	}

	// The animated sprites of the current scene's layers advanced, each by the frame's game seconds, or its real seconds for a sprite
	// running Always. A disposed sprite is forgotten. The seconds are read from the scene, not passed, as a Float passed through a
	// function value is boxed natively.
	static function advanceAll(scene:Scene):Void {
		var application = scene.owner;
		if (application == null)
			return;
		var delta = scene.time.delta,
			realDelta = application.frameTime.realDelta;
		var kept = 0;
		for (i in 0...animated.length) {
			var sprite = animated[i];
			if (sprite.disposed)
				continue;
			animated[kept++] = sprite;
			if (sprite.inScene(scene))
				sprite.advance(sprite.effectiveProcessMode() == Always ? realDelta : delta);
		}
		for (i in kept...animated.length)
			animated[i] = null;
		animated.resize(kept);
	}

	// Whether the sprite is under the root of one of a scene's layers.
	function inScene(scene:Scene):Bool {
		var node:Node2d = this;
		while (node.parent != null)
			node = node.parent;
		var layer = node.rootOf;
		return layer != null && layer.scene == scene;
	}

	// The clip advanced by seconds: each frame passed whose time has lasted, starting again after the last when it loops, or finishing
	// at the last; then the frame's cell shown.
	function advance(seconds:Float):Void {
		var sheet = sync();
		if (sheet == null || clipIndex < 0 || finished)
			return;
		var step = seconds * speed;
		if (!(step > 0))
			return;
		var first = sheet.clipFirsts[clipIndex],
			count = sheet.clipLengths[clipIndex];
		var durations = sheet.frameSeconds;
		elapsed += step;
		while (elapsed >= durations[first + frame]) {
			elapsed -= durations[first + frame];
			if (frame + 1 < count)
				frame++;
			else if (loop) {
				frame = 0;
				// The whole loops left are skipped at once.
				var total = 0.;
				for (i in 0...count)
					total += durations[first + i];
				if (elapsed >= total)
					elapsed -= Math.ffloor(elapsed / total) * total;
			} else {
				finished = true;
				elapsed = 0;
				break;
			}
		}
		showFrame(sheet);
	}

	// The clip ended, the cell shown retained.
	function stopClip():Void {
		clip = "";
		clipIndex = -1;
		frame = 0;
		elapsed = 0;
		finished = false;
	}

	// The sheet when it is ready, the sprite's clip, image and region matched to it; null without a sheet, while it loads and after its
	// load failed. A sheet not read before (a first, another, or one loaded again) has the clip located by its name, its frame
	// clamped to the clip's, or the sprite stopped and the clip's name logged when it isn't there.
	function sync():Null<SpriteSheet> {
		if (sheetHandle.toInt() == 0)
			return null;
		var sheet = sheetHandle.resource;
		if (sheet == null)
			return null;
		if (sheet != readSheet) {
			readSheet = sheet;
			if (clip != "") {
				clipIndex = sheet.findClip(clip);
				if (clipIndex < 0) {
					Log.error('the clip $clip isn\'t in the sprite\'s sheet, and the sprite stops', "gyre");
					stopClip();
				} else if (frame >= sheet.clipLengths[clipIndex]) {
					frame = sheet.clipLengths[clipIndex] - 1;
					elapsed = 0;
				}
			}
			if (sheet.cells != null && shownCell >= sheet.cellCount)
				shownCell = 0;
		}
		if (imageHandle.toInt() != sheet.imageHandle.toInt())
			imageHandle = sheet.imageHandle;
		showFrame(sheet);
		return sheet;
	}

	// The cell of the frame shown set as the sprite's region, unless it is already.
	function showFrame(sheet:SpriteSheet):Void {
		var cell = clipIndex >= 0 ? sheet.frameCells[sheet.clipFirsts[clipIndex] + frame] : shownCell;
		shownCell = cell;
		var cells = sheet.cells;
		if (cells == null) {
			if (cellIndex != cell || cellWidth != sheet.cellWidth || cellHeight != sheet.cellHeight)
				setCell(cell, sheet.cellWidth, sheet.cellHeight);
			return;
		}
		var at = cell * SpriteSheet.CELL;
		if (cellIndex >= 0 || regionLeft != cells[at] || regionTop != cells[at + 1] || regionColumns != cells[at + 2] || regionRows != cells[at + 3])
			setRegion(cells[at], cells[at + 1], cells[at + 2], cells[at + 3]);
	}

	// The quad of the cell shown, regionWidth by regionHeight pixels, at its place in its source: the source sized by width and height
	// (the source's pixels when 0) and placed at the anchor, the cell mirrored in it by the flips.
	function placeCell(sheet:SpriteSheet, regionWidth:Float, regionHeight:Float):Void {
		var left = 0., top = 0., sourceWidth = regionWidth, sourceHeight = regionHeight;
		var cells = sheet.cells;
		if (cells != null) {
			var at = shownCell * SpriteSheet.CELL;
			left = cells[at + 4];
			top = cells[at + 5];
			sourceWidth = cells[at + 6];
			sourceHeight = cells[at + 7];
		}
		var w = width > 0 ? width : sourceWidth,
			h = height > 0 ? height : sourceHeight;
		var scaleX = w / sourceWidth, scaleY = h / sourceHeight;
		if (flipX)
			left = sourceWidth - left - regionWidth;
		if (flipY)
			top = sourceHeight - top - regionHeight;
		quadLeft = -anchorX * w + left * scaleX;
		quadTop = -anchorY * h + top * scaleY;
		quadRight = quadLeft + regionWidth * scaleX;
		quadBottom = quadTop + regionHeight * scaleY;
	}

	// The magenta quad of a failed sheet or image: width by height, or Sprite2d's failed size, at the anchor.
	function placeFailed():Void {
		var w = width > 0 ? width : Sprite2d.FAILED_SIZE,
			h = height > 0 ? height : Sprite2d.FAILED_SIZE;
		quadLeft = -anchorX * w;
		quadTop = -anchorY * h;
		quadRight = quadLeft + w;
		quadBottom = quadTop + h;
	}

	// The frame's quad, placed by placeCell or placeFailed. Returns false while it isn't drawn: the sheet or its image loads, or a cell of
	// equal cells is past the image's last.
	function placeFrame():Bool {
		var sheet = sync();
		if (sheet == null) {
			if (!sheetHandle.failed)
				return false;
			placeFailed();
			return true;
		}
		if (imageHandle.failed) {
			placeFailed();
			return true;
		}
		if (!imageHandle.ready || (sheet.cells == null && shownCell >= sheet.cellCount))
			return false;
		placeCell(sheet, regionWidth, regionHeight);
		return true;
	}

	// The frame's quad written through the camera's view: the cell shown at its place in its source, or a magenta quad after the sheet's
	// or the image's load failed. Without a sheet, the sprite is drawn as a Sprite2d.
	override function drawQuads(renderer:Renderer):Void {
		if (sheetHandle.toInt() == 0) {
			super.drawQuads(renderer);
			return;
		}
		if (!placeFrame())
			return;
		var quads = renderer.useQuads();
		var programIndex = Walk2d.programOf(quads, blend);
		if (sheetHandle.failed || imageHandle.failed) {
			Walk2d.writeQuad(quads, drawnWorld, programIndex, quads.white(), quadLeft, quadTop, quadRight, quadBottom, 0, 0, 1, 1, 0xffff00ff, drawnOpacity);
			return;
		}
		if (drawnVersion != GpuImages.version && !resolve(renderer))
			return;
		var u0 = drawnU0, v0 = drawnV0, u1 = drawnU1, v1 = drawnV1;
		if (flipX) {
			u0 = drawnU1;
			u1 = drawnU0;
		}
		if (flipY) {
			v0 = drawnV1;
			v1 = drawnV0;
		}
		Walk2d.writeQuad(quads, drawnWorld, programIndex, drawnTexture, quadLeft, quadTop, quadRight, quadBottom, u0, v0, u1, v1, tint, drawnOpacity);
	}

	// With a sheet, Sprite2d's own quad isn't added to the bounds: the frame's is, at its place in its source (addBounds).
	override function quadWidth():Float
		return sheetHandle.toInt() != 0 ? 0 : super.quadWidth();

	override function quadHeight():Float
		return sheetHandle.toInt() != 0 ? 0 : super.quadHeight();

	// Whether a place in local units is within the frame's quad, a trimmed frame's own at its place in its source. Without a sheet, the
	// sprite's.
	override function hits(x:Float, y:Float):Bool {
		if (sheetHandle.toInt() == 0)
			return super.hits(x, y);
		return placeFrame() && helix.gyre.renderer.Pick2d.within(x, y, quadLeft, quadTop, quadRight, quadBottom);
	}

	// The frame's quad's four corners through the node's world matrix, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		if (sheetHandle.toInt() == 0 || !placeFrame())
			return drawn;
		var a = world.a, b = world.b, c = world.c, d = world.d, tx = world.tx, ty = world.ty;
		box.expand(a * quadLeft + c * quadTop + tx, b * quadLeft + d * quadTop + ty);
		box.expand(a * quadLeft + c * quadBottom + tx, b * quadLeft + d * quadBottom + ty);
		box.expand(a * quadRight + c * quadBottom + tx, b * quadRight + d * quadBottom + ty);
		box.expand(a * quadRight + c * quadTop + tx, b * quadRight + d * quadTop + ty);
		return true;
	}

	// The sprite's use of its sheet ended with the sprite, after its image's.
	override function disposeTree():Void {
		super.disposeTree();
		sheetHandle = ResourceHandle.none;
	}

	function set_sheetHandle(value:ResourceHandle<SpriteSheet>):ResourceHandle<SpriteSheet> {
		if (refused("sheetHandle") || value.toInt() == sheetHandle.toInt())
			return sheetHandle;
		Resources.beginObjectUse(value);
		var old = sheetHandle;
		sheetHandle = value;
		readSheet = null;
		Resources.endObjectUse(old);
		if (value.toInt() == 0)
			stopClip();
		else
			sync();
		return value;
	}

	function set_speed(value:Float):Float
		return speed = value > 0 ? value : 0;
}
