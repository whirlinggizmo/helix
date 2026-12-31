package helix.gyre;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.gyre.renderer.EmitterLight;
import helix.gyre.renderer.EmitterPictures;
import helix.gyre.renderer.Emitters;
import helix.math.Matrix4;
import helix.math.Random;
import helix.services.images.ImageData;

/** Represents many small particles moved by the engine: sparks, dust, smoke.

	One emitter is created for a kind of effect and burst wherever the effect happens, so 50 death bursts are one emitter and one
	draw. Particles are moved in the world, not with the emitter. An emitter follows its `Node3d.processMode`: while the scene is
	paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged.

	Each particle is a soft round dot facing the camera, or a picture of `imageHandle`. Its place, its velocity, its lifetime, its color at
	birth and what is drawn at random for it are fixed when it is emitted, and the other values, as `size`, `gravity` and `endColor`, apply to
	every particle alive. The particles of one emitter aren't sorted among
	themselves. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter is visible again. */
class ParticleEmitter3d extends Node3d {
	/** Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward at 1 to 2
		world units a second.

		Each emitter's random numbers are seeded by the count of emitters created before it, so an application emits the same particles
		on every target and in every run.

		@param capacity  The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one
			emitted past the capacity. */
	public function new(capacity:Int) {
		super();
		this.capacity = capacity > 1 ? capacity : 1;
		slots = [for (_ in 0...this.capacity * Emitters.SLOT) 0.];
		recordBytes = Emitters.allocateRecords(this.capacity);
		random = new Random(++Emitters.created);
		Emitters.install();
		drawsEmitter = true;
		Emitters.emitters.push(this);
	}

	/** Gets the maximum count of particles alive at once. */
	public var capacity(default, null):Int;

	/** Gets the count of particles alive. */
	public var particleCount(get, never):Int;

	function get_particleCount():Int {
		if (unsettled)
			Emitters.settle(this);
		return aliveCount;
	}

	// The count of particles alive, and whether a burst was emitted since they were counted. They are counted, and the box they reach
	// computed, at each advance, and once after a burst when particleCount is read, which is read before the box is.
	@:allow(helix.gyre)
	var aliveCount = 0;
	@:allow(helix.gyre)
	var unsettled = false;

	/** Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `particlesPerSecond`. A burst is
		emitted in every state. */
	public var state(default, null):PlayState = Playing;

	/** Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are
		emitted by `burst` alone.

		The particles of a frame are emitted evenly over the frame's time, along the way the emitter moved in it, so a moving emitter
		leaves a trail. */
	public var particlesPerSecond(default, set):Float = 20;

	/** Gets or sets the least a particle lasts, in seconds, 0 or more, clamped. 1 by default. Each particle lasts a time between the least
		and the most, as they are set when it is emitted. */
	public var minLifetime(default, set):Float = 1;

	/** Gets or sets the most a particle lasts, in seconds, 0 or more, clamped. 1 by default. A maximum under `minLifetime` is read as
		`minLifetime`. */
	public var maxLifetime(default, set):Float = 1;

	/** Gets or sets the minimum speed a particle starts at, in world units a second. 1 by default. */
	public var minSpeed:Float = 1;

	/** Gets or sets the maximum speed a particle starts at, in world units a second. 2 by default. A maximum under `minSpeed` is read
		as `minSpeed`. */
	public var maxSpeed:Float = 2;

	/** Gets or sets the width of the cone that particles start in, in radians around the emitter's up direction, from 0 to π,
		clamped. π/4 by default. At π, particles are emitted in every direction. */
	public var spread(default, set):Float = Math.PI / 4;

	/** Gets or sets the acceleration on y, in world units a second squared. 0 by default. At -9.8, particles fall as they would on
		Earth, where a world unit is a meter. */
	public var gravity:Float = 0;

	/** Gets or sets how much the air slows a particle, 0 or more, clamped. 0 by default, so it doesn't slow. After a second at 1, a particle
		has about a third of its speed left, and at 2 about a seventh. */
	public var drag(default, set):Float = 0;

	/** Gets or sets a particle's size, in world units, 0 or more, clamped. 0.1 by default. It is a picture's width, whose height follows its
		proportions. */
	public var size(default, set):Float = .1;

	/** Gets or sets a particle's size at the end of its life, as a share of `size`, 0 or more, clamped. 1 by default, so it doesn't change.
		At 0 it shrinks away. A particle's size changes evenly over its lifetime. */
	public var endScale(default, set):Float = 1;

	/** Gets or sets how much the particles' sizes differ, as a share of `size`, from 0 to 1, clamped. 0 by default. At 0.5, a particle is
		between a half and one and a half times `size`. */
	public var sizeVariation(default, set):Float = 0;

	/** Gets or sets how far a particle's picture is turned at random, in radians to either side of upright, from 0 to π, clamped. 0 by
		default. Ignored while `stretchSeconds` is more than 0. */
	public var angleVariation(default, set):Float = 0;

	/** Gets or sets how much of its motion a particle is stretched along, in seconds, 0 or more, clamped. 0 by default. At more than 0, a
		picture's top points the way the particle moves on the screen, and it is longer by the way it moves in that time. */
	public var stretchSeconds(default, set):Float = 0;

	/** Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the
		particle's lifetime. A transparent white by default, so particles fade out. */
	public var endColor:Int = 0x00ffffff;

	/** Gets or sets the share of its life a particle fades in over, from 0 to 1, clamped. 0 by default, so it starts at its whole color. Its
		color is blended toward `endColor` over the rest of its life. */
	public var fadeIn(default, set):Float = 0;

	/** Gets or sets the image the particles' pictures are in, or `ResourceHandle.none` for a soft round dot, which is the default. The
		emitter retains it. The particles aren't drawn while it loads, and are magenta squares after its load failed. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how many pictures of one size the image has across, 1 or more, clamped. 1 by default. */
	public var columnCount(default, set):Int = 1;

	/** Gets or sets how many pictures of one size the image has down, 1 or more, clamped. 1 by default. */
	public var rowCount(default, set):Int = 1;

	/** Gets or sets the first of the pictures the particles have, counted from 0 at the top left along each row. 0 by default. Clamped to
		the image's pictures. An image that packs several effects is used by an emitter for each, with a range of its own. */
	public var firstFrame(default, set):Int = 0;

	/** Gets or sets how many pictures the particles have, from `firstFrame` on, 1 or more, clamped to the rest of the image's. Null, the
		default, is all the rest. */
	public var frameCount(default, set):Null<Int> = null;

	/** Gets or sets which of the range's pictures a particle has. `OverLifetime` by default. */
	public var frameOrder:ParticleFrameOrder = OverLifetime;

	/** Gets or sets a value indicating whether the particles are lit by the scene's lights. False by default, so a particle is drawn at its
		own color. When true, its color is multiplied by the light at its middle, as a puff has it: the whole of the hemisphere lights, and half of
		what each other light adds to a surface facing it. It is never brighter than its own color, and shadows don't fall on it. */
	public var lit(default, set):Bool = false;

	/** Gets or sets how particles are combined with what's behind them. `Add` by default, so that crossing particles glow.

		Particles blended by `Alpha` are drawn with the surfaces blended by alpha, back to front by the middle of the emitter's
		particles. `Opaque` particles are squares of their color, drawn before the blended surfaces. */
	public var blend:BlendMode = Add;

	/** Emits particles at once, at a point in the world, in every state. An emitter of bursts alone has a `particlesPerSecond` of 0.

		The particles start in the cone around the emitter's up direction, as those emitted while playing do.

		@param count  The count of particles to emit. A count past `capacity` emits `capacity` particles.
		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param color  Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst. */
	public inline function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void {
		// Inline, so a color provided isn't boxed natively as an optional Int.
		emitBurst(count, x, y, z, color != null ? color : this.color);
	}

	// A burst emitted in a color.
	function emitBurst(count:Int, x:Float, y:Float, z:Float, color:Int):Void {
		if (!refused("burst"))
			Emitters.burst(this, count, x, y, z, color);
	}

	/** Moves the emitter and its particles on at once, as if a time had passed with the emitter where it is: smoke has risen as a scene
		starts. Paused, it isn't moved on.

		@param seconds  The time, in seconds. Ignored when it isn't more than 0. */
	public function advance(seconds:Float):Void {
		if (!refused("advance") && state != Paused && seconds > 0) {
			started = false;
			Emitters.advance(this, seconds, computeWorld());
		}
	}

	/** Starts emitting at `particlesPerSecond`. The particles alive continue. */
	public function play():Void {
		if (!refused("play"))
			state = Playing;
	}

	/** Pauses the particles where they are. */
	public function pause():Void {
		if (!refused("pause") && state == Playing)
			state = Paused;
	}

	/** Continues a paused emitter. */
	public function resume():Void {
		if (!refused("resume") && state == Paused)
			state = Playing;
	}

	/** Stops emitting and removes the particles alive. A burst after it is emitted and moves. */
	public function stop():Void {
		if (refused("stop"))
			return;
		state = Stopped;
		Emitters.clear(this);
	}

	function set_particlesPerSecond(value:Float):Float
		return particlesPerSecond = value > 0 ? value : 0;

	function set_minLifetime(value:Float):Float
		return minLifetime = value > 0 ? value : 0;

	function set_maxLifetime(value:Float):Float
		return maxLifetime = value > 0 ? value : 0;

	function set_endScale(value:Float):Float
		return endScale = value > 0 ? value : 0;

	function set_spread(value:Float):Float
		return spread = value > 0 ? (value < Math.PI ? value : Math.PI) : 0;

	function set_size(value:Float):Float
		return size = value > 0 ? value : 0;

	function set_drag(value:Float):Float
		return drag = value > 0 ? value : 0;

	function set_sizeVariation(value:Float):Float
		return sizeVariation = value > 0 ? value < 1 ? value : 1 : 0;

	function set_angleVariation(value:Float):Float
		return angleVariation = value > 0 ? value < Math.PI ? value : Math.PI : 0;

	function set_stretchSeconds(value:Float):Float
		return stretchSeconds = value > 0 ? value : 0;

	function set_fadeIn(value:Float):Float
		return fadeIn = value > 0 ? value < 1 ? value : 1 : 0;

	function set_columnCount(value:Int):Int
		return columnCount = value > 1 ? value : 1;

	function set_rowCount(value:Int):Int
		return rowCount = value > 1 ? value : 1;

	function set_firstFrame(value:Int):Int
		return firstFrame = value > 0 ? value : 0;

	function set_frameCount(value:Null<Int>):Null<Int>
		return frameCount = value == null || value > 1 ? value : 1;

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		EmitterPictures.install();
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		Resources.endObjectUse(old);
		return value;
	}

	function set_lit(value:Bool):Bool {
		if (value)
			EmitterLight.install();
		return lit = value;
	}

	// The first picture of the range and how many it has, within the image's.

	@:allow(helix.gyre)
	function firstOfRange():Int {
		var last = columnCount * rowCount - 1;
		return firstFrame < last ? firstFrame : last;
	}

	@:allow(helix.gyre)
	function countOfRange():Int {
		var rest = columnCount * rowCount - firstOfRange(), count = frameCount;
		return count == null || count > rest ? rest : count;
	}

	// The largest share of size a particle was emitted at since the emitter was last without particles, which its reach is grown by.
	@:allow(helix.gyre)
	var largest = 1.;

	// The particles' slots, Emitters.SLOT floats each, as a ring: the next birth's slot, how many slots from the oldest to the newest
	// are in use, and the births owed to the rate.
	@:allow(helix.gyre)
	final slots:Array<Float>;
	@:allow(helix.gyre)
	var head = 0;
	@:allow(helix.gyre)
	var span = 0;
	@:allow(helix.gyre)
	var owed = 0.;
	// The emitter's clock, in seconds since it was created, and the time the records' birth times count from.
	@:allow(helix.gyre)
	var clock = 0.;
	@:allow(helix.gyre)
	var epoch = 0.;
	// Where the emitter was at its last advance and its up direction there; started is false before the first advance and after a stop.
	@:allow(helix.gyre)
	var started = false;
	@:allow(helix.gyre)
	var lastX = 0.;
	@:allow(helix.gyre)
	var lastY = 0.;
	@:allow(helix.gyre)
	var lastZ = 0.;
	@:allow(helix.gyre)
	var upX = 0.;
	@:allow(helix.gyre)
	var upY = 1.;
	@:allow(helix.gyre)
	var upZ = 0.;
	// The emitter's own random numbers.
	@:allow(helix.gyre)
	final random:Random;
	// The box in the world the particles alive reach, computed as particleCount is; empty without particles.
	@:allow(helix.gyre)
	final reach = new Aabb3d();
	// The records the particles are drawn from, as the GPU's data texture reads them, and whether they changed since they were last
	// uploaded.
	@:allow(helix.gyre)
	final recordBytes:Bytes;
	@:allow(helix.gyre)
	var recordsChanged = true;
	// The records' data texture and the graphics that created it, 0 and null until the first draw and after a lost context.
	@:allow(helix.gyre)
	var records = 0;
	@:allow(helix.gyre)
	var recordsGraphics:Null<helix.platform.IGraphics> = null;

	// The image's use ended and the records' data texture disposed with the emitter. The image isn't set through its setter, which would
	// link EmitterPictures into an application whose particles are dots.
	override function disposeTree():Void {
		super.disposeTree();
		Resources.endObjectUse(imageHandle);
		@:bypassAccessor imageHandle = ResourceHandle.none;
		if (records != 0 && recordsGraphics != null)
			recordsGraphics.disposeTexture(records);
		records = 0;
		recordsGraphics = null;
	}

	// The box the particles alive reach, added to the subtree's.
	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		if (particleCount == 0 || reach.isEmpty)
			return drawn;
		box.expand(reach.minX, reach.minY, reach.minZ);
		box.expand(reach.maxX, reach.maxY, reach.maxZ);
		return true;
	}

	override function needShaders(renderer:helix.gyre.renderer.Renderer, need:helix.gyre.renderer.LayerNeeds):Void
		helix.gyre.renderer.EmitterDraws.needEmitter(renderer, lit, need);
}
