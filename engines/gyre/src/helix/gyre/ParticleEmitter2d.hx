package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Emitters2d;
import helix.gyre.renderer.Renderer;
import helix.math.Matrix3;
import helix.math.Random;
import helix.services.images.ImageData;

/** Represents many small particles moved by the engine in a 2D layer: sparks, dust, smoke.

	One emitter is created for a kind of effect and burst wherever the effect happens, so 50 hits' sparks are one emitter. Particles are
	moved in the layer, not with the emitter: a particle emitted before the emitter moves or turns stays on its own path. An emitter
	follows its `Node2d.processMode`: while the scene is paused, a pausable emitter and its particles are stopped where they are, and its
	state is unchanged.

	Each particle is a soft round dot, or the emitter's image, `size` units wide and unturned in the layer. Its place, its velocity, its
	lifetime and its color at birth are fixed when it is emitted, and `size`, `endScale`, `gravity` and `endColor` apply to every particle alive. The
	particles are drawn at the emitter's place in the layer's order, the oldest first, and multiplied by the emitter's opacity and its
	parents'. Particles of an image next to sprites of that image and blend in the draw order are drawn in one draw with them. A particle
	outside the camera's view isn't drawn. The particles of an emitter that isn't visible continue to move, and are drawn once the emitter
	is visible again. `SceneLayer2d.pick` doesn't return an emitter.

	The emitter uses its image's resource while the image is assigned, and the use ends when the emitter is disposed. While its image
	loads, the particles move and aren't drawn. After the image's load failed, each particle is a magenta square. */
class ParticleEmitter2d extends Node2d {
	/** Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward on the
		screen at 50 to 100 units a second.

		Each 2D emitter's random numbers are seeded by the count of 2D emitters created before it, so an application emits the same
		particles on every target and in every run.

		@param capacity  The maximum count of particles alive at once, 1 or more, clamped. The oldest particle is replaced by one
			emitted past the capacity.
		@param imageHandle  Optional. The image each particle draws. Without an image, each particle is a soft round dot. */
	public function new(capacity:Int, ?imageHandle:ResourceHandle<ImageData>) {
		super();
		this.capacity = capacity > 1 ? capacity : 1;
		slots = [for (_ in 0...this.capacity * Emitters2d.SLOT) 0.];
		colors = [for (_ in 0...this.capacity) 0];
		random = new Random(++Emitters2d.created);
		Emitters2d.install();
		drawsQuad = true;
		Emitters2d.emitters.push(this);
		if (imageHandle != null)
			this.imageHandle = imageHandle;
	}

	/** Gets the maximum count of particles alive at once. */
	public var capacity(default, null):Int;

	/** Gets the count of particles alive. */
	public var particleCount(get, never):Int;

	function get_particleCount():Int {
		if (unsettled)
			Emitters2d.settle(this);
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

	/** Gets or sets the minimum speed a particle starts at, in the layer's units a second. 50 by default. Unchanged by the node's scale. */
	public var minSpeed:Float = 50;

	/** Gets or sets the maximum speed a particle starts at, in the layer's units a second. 100 by default. A maximum under `minSpeed` is
		read as `minSpeed`. */
	public var maxSpeed:Float = 100;

	/** Gets or sets the angle particles start within on either side of the emitter's up direction, in radians, from 0 to π, clamped.
		π/4 by default. At π, particles are emitted in every direction.

		The up direction is the node's local -y axis through its world transform: upward on the screen for an unturned emitter, turned
		with the node and its parents, and mirrored by a negative scale on y. */
	public var spread(default, set):Float = Math.PI / 4;

	/** Gets or sets the acceleration on the layer's y, in units a second squared, downward when positive. 0 by default. At 980,
		particles fall as they would on Earth, where 100 units are a meter. */
	public var gravity:Float = 0;

	/** Gets or sets a particle's width, in the layer's units, 0 or more, clamped. 6 by default. Unchanged by the node's scale, and
		multiplied by the camera's zoom as drawn.

		A particle of an image is as high as the image's proportions retain; a soft round dot is as high as it is wide. */
	public var size(default, set):Float = 6;

	/** Gets or sets a particle's size at the end of its life, as a share of `size`, 0 or more, clamped. 1 by default, so it doesn't change.
		At 0 it shrinks away. A particle's size changes evenly over its lifetime. */
	public var endScale(default, set):Float = 1;

	/** Gets or sets a particle's color when emitted, `0xAARRGGBB`, which its image is multiplied by. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the
		particle's lifetime. A transparent white by default, so particles fade out. */
	public var endColor:Int = 0x00ffffff;

	/** Gets or sets how particles are combined with what's drawn before them. `Add` by default, so that crossing particles glow.
		`Opaque` particles are squares of their color, or of their image's colors without its alpha. */
	public var blend:BlendMode = Add;

	/** Gets or sets the image each particle draws, whole, or `ResourceHandle.none` for a soft round dot. The emitter retains it. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Emits particles at once, at a point in the layer, in every state. An emitter of bursts alone has a `particlesPerSecond` of 0.

		The particles start within `spread` of the emitter's up direction as its transform sets it, as those emitted while playing do.

		@param count  The count of particles to emit. A count past `capacity` emits `capacity` particles.
		@param x  The point's x, in the layer's units.
		@param y  The point's y, in the layer's units.
		@param color  Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst. */
	public inline function burst(count:Int, x:Float, y:Float, ?color:Int):Void {
		// Inline, so a color provided isn't boxed natively as an optional Int.
		emitBurst(count, x, y, color != null ? color : this.color);
	}

	// A burst emitted in a color.
	function emitBurst(count:Int, x:Float, y:Float, color:Int):Void {
		if (!refused("burst"))
			Emitters2d.burst(this, count, x, y, color);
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

	/** Stops emitting and removes the particles alive. A burst after the stop is emitted and moves. */
	public function stop():Void {
		if (refused("stop"))
			return;
		state = Stopped;
		Emitters2d.clear(this);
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

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		drawnVersion = -1;
		Resources.endObjectUse(old);
		return value;
	}

	// The particles' slots, Emitters2d.SLOT floats each, and their colors at birth, as a ring: the next birth's slot, how many slots from
	// the oldest to the newest are in use, and the births owed to the rate.
	@:allow(helix.gyre)
	final slots:Array<Float>;
	@:allow(helix.gyre)
	final colors:Array<Int>;
	@:allow(helix.gyre)
	var head = 0;
	@:allow(helix.gyre)
	var span = 0;
	@:allow(helix.gyre)
	var owed = 0.;
	// The emitter's clock, in seconds since it was created.
	@:allow(helix.gyre)
	var clock = 0.;
	// Where the emitter was at its last advance and its up direction there; started is false before the first advance and after a stop.
	@:allow(helix.gyre)
	var started = false;
	@:allow(helix.gyre)
	var lastX = 0.;
	@:allow(helix.gyre)
	var lastY = 0.;
	@:allow(helix.gyre)
	var upX = 0.;
	@:allow(helix.gyre)
	var upY = -1.;
	// The emitter's own random numbers.
	@:allow(helix.gyre)
	final random:Random;
	// The box in the layer around the middles of the particles alive, computed as particleCount is; empty without particles.
	@:allow(helix.gyre)
	final reach = new Aabb2d();
	// The image's texture and its height over its width, retained while the GPU copies' version is drawnVersion: -1 until the first
	// draw, and after the image changes.
	@:allow(helix.gyre)
	var drawnVersion = -1;
	@:allow(helix.gyre)
	var drawnTexture = 0;
	@:allow(helix.gyre)
	var drawnAspect = 1.;

	// The particles' quads written into the quad batch.
	override function drawQuads(renderer:Renderer):Void
		Emitters2d.draw(renderer, this);

	// The box the particles alive reach, added to the subtree's.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		return Emitters2d.addBounds(this, box) || drawn;
	}

	// The emitter's use of its image ended with the emitter.
	override function disposeTree():Void {
		super.disposeTree();
		imageHandle = ResourceHandle.none;
	}
}
