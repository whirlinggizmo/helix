package helix.gyre;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.gyre.renderer.Trails;
import helix.math.Matrix4;
import helix.math.Vector3;

/** Represents a ribbon left behind by a moving edge, which fades out: a sword's swing, a claw's scratch.

	```haxe
	var trail = model.createBoneNode("hand_r").add(new Trail3d(new Vector3(0, .1, .1), new Vector3(0, .24, .7)));
	trail.emitting = false;

	// As a swing starts, and as it ends:
	trail.emitting = true;
	trail.emitting = false;
	```

	The edge is the line between two points that move with the node. The ribbon stays in the world where the edge passed, drawn from both
	sides and without the lights. It curves smoothly between frames, so a fast swing doesn't have corners. It follows its
	`Node3d.processMode`: while the scene is paused, a pausable trail stops as it is. */
class Trail3d extends Node3d {
	/** Creates a trail, emitting.

		@param base  One end of the edge, in the node's space: a blade's end at the hand. It is copied.
		@param tip  The other end: the blade's point. It is copied. */
	public function new(base:Vector3, tip:Vector3) {
		super();
		this.base = new Vector3(base.x, base.y, base.z);
		this.tip = new Vector3(tip.x, tip.y, tip.z);
		drawsTrail = true;
		Trails.install();
		Trails.trails.push(this);
	}

	/** Gets or sets a value indicating whether the edge leaves a ribbon as it moves. True by default. Once false, what it has left still
		fades out. Set to true again, it starts a new ribbon, which isn't joined to the last. */
	public var emitting(default, set):Bool = true;

	/** Gets or sets the seconds each part of the ribbon lasts, 0 or more, clamped. 0.2 by default. */
	public var lifetime(default, set):Float = .2;

	/** Gets or sets the ribbon's color at the edge, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the ribbon's color where it is oldest, `0xAARRGGBB`. The color is blended toward it along the ribbon. A transparent
		white by default, so the ribbon fades out. */
	public var endColor:Int = 0x00ffffff;

	/** Gets or sets how the ribbon is combined with what's behind it. `Add` by default, so that it glows. */
	public var blend:BlendMode = Add;

	/** Removes the ribbon at once, such as when what it follows is moved elsewhere without passing between. */
	public function clear():Void {
		if (refused("clear"))
			return;
		sampleCount = vertexCount = 0;
		joined = false;
		reach.makeEmpty();
	}

	function set_emitting(value:Bool):Bool {
		if (value && !emitting)
			joined = false;
		return emitting = value;
	}

	function set_lifetime(value:Float):Float
		return lifetime = value > 0 ? value : 0;

	@:allow(helix.gyre)
	final base:Vector3;
	@:allow(helix.gyre)
	final tip:Vector3;
	// The trail's clock, in seconds since it was created.
	@:allow(helix.gyre)
	var clock = 0.;
	// Where the edge was, oldest first, Trails.SAMPLE floats each, and how many; and whether the next is joined to the last.
	@:allow(helix.gyre)
	final samples:Array<Float> = [];
	@:allow(helix.gyre)
	var sampleCount = 0;
	@:allow(helix.gyre)
	var joined = false;
	// The ribbon's triangles, as its draw reads them, and the box around them, computed at each advance.
	@:allow(helix.gyre)
	var vertices:Null<Bytes> = null;
	@:allow(helix.gyre)
	var vertexCount = 0;
	@:allow(helix.gyre)
	final reach = new Aabb3d();

	// The ribbon's box, added to the subtree's.
	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		if (vertexCount == 0)
			return drawn;
		box.expand(reach.minX, reach.minY, reach.minZ);
		box.expand(reach.maxX, reach.maxY, reach.maxZ);
		return true;
	}

	override function needShaders(renderer:helix.gyre.renderer.Renderer, need:helix.gyre.renderer.LayerNeeds):Void
		helix.gyre.renderer.Trails.useTrails(renderer);
}
