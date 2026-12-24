package helix.gyre.renderer;

import haxe.io.Bytes;

/** The blended pass, drawn after the models' opaque pass: the opaque particle emitters first, then the surfaces blended by their alpha,
	the sprites and the emitters blended by alpha, back to front by their depth in the view, then the surfaces and the emitters added,
	sorted by their state, as their order doesn't change the sum. Each item is depth tested, and only an opaque emitter writes the
	depth. Consecutive items of one kind and one run's keys (a part's material and mesh, a sprite's image) share a
	draw.

	The back-to-front order is a radix sort of the depths' bits (the earlier C renderer's), stable, so items at one depth retain the order
	they were added in: the parts in the models' tree order, then the sprites and the emitters in the tree's order. An item's depth is its middle's distance along the camera's
	forward direction.

	Installed by the first `Sprite3d` (`SpriteDraws`), the first `ParticleEmitter3d` (`EmitterDraws`), the first `Trail3d` (`Trails`) or the first material whose blend
	is set to `Alpha` or `Add` (`ModelPass`), each of which sets its kind's hooks, so an application without any doesn't link the pass,
	and one with sprites alone doesn't link the models' blended runs. */
@:noCompletion
@:allow(helix.gyre)
class BlendedPass {
	// The kinds of item: an emitter, a sprite, a trail, and a part of the models' pass, PART plus its program's key, so parts drawn by different
	// programs are runs apart.
	static inline final EMITTER = 0;
	static inline final SPRITE = 1;
	static inline final TRAIL = 2;
	static inline final PART = 3;

	// The kinds' hooks, set by their installations: the sprites culled and added before the sort, a run of sprites or of parts drawn
	// by their indices, runLength of them, and the sprites forgotten after the pass. Without initial values, as SceneWalk's hooks. The
	// run's length is passed through runLength, as hxcpp boxes an integer past 255 passed through a function value.
	static var addSprites:Null<(renderer:Renderer, layer:SceneLayer3d) -> Void>;
	static var drawSprites:Null<(renderer:Renderer, sprites:Array<Int>, additive:Bool) -> Void>;
	static var endSprites:Null<Void->Void>;
	static var drawParts:Null<(renderer:Renderer, parts:Array<Int>, additive:Bool) -> Void>;
	// The emitters' hooks, set by the first emitter, as the sprites' are.
	static var addEmitters:Null<(renderer:Renderer, layer:SceneLayer3d) -> Void>;
	static var drawEmitters:Null<(renderer:Renderer, emitters:Array<Int>, additive:Bool) -> Void>;
	static var endEmitters:Null<Void->Void>;
	// The trails' hooks, set by the first trail, as the sprites' are.
	static var addTrails:Null<(renderer:Renderer, layer:SceneLayer3d) -> Void>;
	static var drawTrails:Null<(renderer:Renderer, trails:Array<Int>, additive:Bool) -> Void>;
	static var endTrails:Null<Void->Void>;

	// The frame's items, by their index: each one's kind, its index among its kind's, its run's two keys and, for an item blended by
	// alpha, its depth's sort key.
	static final kinds:Array<Int> = [];
	static final indices:Array<Int> = [];
	static final firstKeys:Array<Int> = [];
	static final secondKeys:Array<Int> = [];
	static final depthKeys:Array<Int> = [];
	static var itemCount = 0;
	// The opaque items, drawn first in the order they were added, the items blended by alpha and the items added, by their indices, and
	// the scratch the radix sort moves them through.
	static final covered:Array<Int> = [];
	static final blended:Array<Int> = [];
	static final added:Array<Int> = [];
	static final scratch:Array<Int> = [];
	// The radix sort's count of each digit.
	static final digits:Array<Int> = [for (_ in 0...256) 0];
	// A run's items' indices among their kind's, passed to the kind's hook, and how many.
	static final run:Array<Int> = [];
	static var runLength = 0;
	// A depth's bits read through.
	static final bits = Bytes.alloc(4);
	// The sort of the added items by their kind and their run's keys, created at its first use.
	static var byState:Null<StateOrder> = null;

	// Installs the pass in the walk, and the walk.
	static function install():Void {
		if (SceneWalk.drawBlended == null) {
			SceneWalk.installPlacing();
			SceneWalk.drawBlended = draw;
		}
	}

	// Adds an item of a kind: its index among its kind's, its middle in the world, its run's keys, and whether it is added (true) or
	// blended by alpha (false).
	static function add(kind:Int, index:Int, x:Float, y:Float, z:Float, firstKey:Int, secondKey:Int, additive:Bool):Void {
		var item = itemCount++;
		kinds[item] = kind;
		indices[item] = index;
		firstKeys[item] = firstKey;
		secondKeys[item] = secondKey;
		if (additive) {
			added.push(item);
			return;
		}
		blended.push(item);
		// The depth along the camera's forward direction, -z of its drawn world matrix.
		var camera = CameraView.world;
		var depth = -((x - camera.m12) * camera.m8 + (y - camera.m13) * camera.m9 + (z - camera.m14) * camera.m10);
		// The float's bits as an unsigned key that sorts as the floats do (every bit of a negative flipped, the sign of the others), then
		// inverted, so the farthest sorts first.
		bits.setFloat(0, depth);
		var b = bits.getInt32(0);
		depthKeys[item] = ~(b < 0 ? ~b : b | (1 << 31));
	}

	// Adds an opaque item of a kind, drawn before the items blended by alpha: its index among its kind's and its run's key.
	static function addCovering(kind:Int, index:Int, firstKey:Int):Void {
		var item = itemCount++;
		kinds[item] = kind;
		indices[item] = index;
		firstKeys[item] = firstKey;
		secondKeys[item] = 0;
		covered.push(item);
	}

	// A layer's blended items drawn, after the models' opaque pass: the sprites and the emitters added, the items blended by alpha sorted back to front
	// and drawn, then the added items sorted by state and drawn. The opaque items are drawn before them. The items are forgotten after.
	static function draw(renderer:Renderer, layer:SceneLayer3d):Void {
		if (addSprites != null)
			addSprites(renderer, layer);
		if (addEmitters != null)
			addEmitters(renderer, layer);
		if (addTrails != null)
			addTrails(renderer, layer);
		var application = layer.scene.owner;
		if (itemCount > 0 && application != null) {
			var window = application.window;
			var viewportHeight = window.viewportHeight;
			renderer.graphics.applyViewport(window.viewportX, renderer.frameHeight - window.viewportY - viewportHeight, window.viewportWidth, viewportHeight);
			sortByDepth();
			if (added.length > 1) {
				if (byState == null)
					byState = new StateOrder();
				byState.sort(added, 0, added.length);
			}
			drawItems(renderer, covered, false);
			drawItems(renderer, blended, false);
			drawItems(renderer, added, true);
		}
		if (endSprites != null)
			endSprites();
		if (endEmitters != null)
			endEmitters();
		if (endTrails != null)
			endTrails();
		itemCount = 0;
		covered.resize(0);
		blended.resize(0);
		added.resize(0);
	}

	// The items blended by alpha sorted back to front: a stable radix sort of their depths' keys, a byte a pass, least first.
	static function sortByDepth():Void {
		var count = blended.length;
		if (count < 2)
			return;
		scratch.resize(count);
		var from = blended, to = scratch;
		for (pass in 0...4) {
			var shift = pass * 8;
			for (d in 0...256)
				digits[d] = 0;
			for (i in 0...count)
				digits[(depthKeys[from[i]] >>> shift) & 255]++;
			var sum = 0;
			for (d in 0...256) {
				var n = digits[d];
				digits[d] = sum;
				sum += n;
			}
			for (i in 0...count) {
				var item = from[i];
				to[digits[(depthKeys[item] >>> shift) & 255]++] = item;
			}
			var swap = from;
			from = to;
			to = swap;
		}
	}

	// A list's items drawn in order, consecutive items of one kind and one run's keys as one run through their kind's hook.
	static function drawItems(renderer:Renderer, list:Array<Int>, additive:Bool):Void {
		var count = list.length, first = 0;
		while (first < count) {
			var lead = list[first];
			var last = first + 1;
			while (last < count
				&& kinds[list[last]] == kinds[lead]
				&& firstKeys[list[last]] == firstKeys[lead]
				&& secondKeys[list[last]] == secondKeys[lead])
				last++;
			for (i in first...last)
				run[i - first] = indices[list[i]];
			runLength = last - first;
			if (kinds[lead] == SPRITE)
				drawSprites(renderer, run, additive);
			else if (kinds[lead] == EMITTER)
				drawEmitters(renderer, run, additive);
			else if (kinds[lead] == TRAIL)
				drawTrails(renderer, run, additive);
			else
				drawParts(renderer, run, additive);
			first = last;
		}
	}
}

/** The order of the blended pass's added items by their indices: by their kind, then their run's keys. */
@:noCompletion
@:allow(helix.gyre)
class StateOrder extends IndexSort {
	function new()
		super();

	override function before(a:Int, b:Int):Bool {
		var kinds = BlendedPass.kinds;
		if (kinds[a] != kinds[b])
			return kinds[a] < kinds[b];
		var first = BlendedPass.firstKeys;
		if (first[a] != first[b])
			return first[a] < first[b];
		return BlendedPass.secondKeys[a] < BlendedPass.secondKeys[b];
	}
}
