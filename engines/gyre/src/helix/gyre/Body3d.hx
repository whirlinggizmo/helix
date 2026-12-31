package helix.gyre;

import helix.math.Trig;
import helix.math.Vector3;

/** Represents a collider that moves by its velocity, sliding along what is solid: a player, an enemy, a ball.

	It moves in the fixed step, after `Scene.fixedUpdate`, while its scene is entered and not paused (a body that runs `Always` continues),
	and is drawn between its last two steps. It is stopped by solid colliders at any speed. Bodies pass through each other, and touch
	(`Collider3d.onEnter`).

	An application extends it, and adds what is drawn under it:

	```haxe
	class Player extends Body3d {
		public function new(robot:ResourceHandle<ModelData>) {
			super(new CapsuleShape3d(0.4, 1.8));
			add(new Model3d(robot)).transform.position.y = -0.9;
			gravity = 20;
			stepHeight = 0.3;
		}

		// Called from the scene's update, where a key pressed is read once. A jump is allowed a tenth of a second after
		// walking off a ledge.
		public function control(actions:Actions) {
			velocity.x = actions.getAxis("left", "right") * 5;
			velocity.z = actions.getAxis("forward", "back") * 5;
			if (airTime < .1 && actions.isPressed("jump"))
				velocity.y = 8;
		}
	}
	```

	The shape stays upright, whatever the turn of the node and of those above it: a box's sides along the layer's axes, and a capsule
	along its y. Its size is scaled as they are. A body placed inside a solid is moved out of it the shortest way, at most to the next
	solid. The application may place it elsewhere at any time. A body isn't added under another body. A body standing on a moving
	solid is moved with it, and isn't turned with it.

	With `gravity`, a body walks: it stands still on a slope up to `maxSlope`, retains its speed along one, and follows the ground down
	one instead of leaving it. A steeper slope is a wall that it slides down. A step up to `stepHeight` is climbed. Without gravity it
	slides along every surface alike, as in space or under water. */
@:allow(helix.gyre)
class Body3d extends Collider3d {
	/** Creates a body at rest.

		@param shape  The shape, upright. */
	public function new(shape:BodyShape3d) {
		super(shape);
		isBody = true;
	}

	/** Gets the velocity, in the layer's units a second, set in place (`body.velocity.x = 5`). The part of it against a surface that
		the body meets is removed from it. One that isn't a number is set to 0. */
	public var velocity(default, null):Vector3 = new Vector3();

	/** Gets or sets how much the velocity grows downward, along -y, in units a second each second. 0 by default, as in space. Below 0
		it grows upward. */
	public var gravity:Float = 0;

	/** Gets or sets the most the velocity is downward, in units a second. Unlimited by default. */
	public var maxFallSpeed:Float = Math.POSITIVE_INFINITY;

	/** Gets or sets a value indicating whether the bodies it overlaps push it aside, as a crowd spreads. False by default: they pass
		through it. Two such bodies push each other by half, and one that isn't pushable isn't moved. A body with gravity is pushed
		across only, along x and z. */
	public var pushable:Bool = false;

	/** Gets or sets the steepest ground the body walks on, in radians: π/4, 45 degrees, by default. A surface is ground when it faces up
		within this angle, a slope exactly this steep included.

		Clamped to 0 to π/2: at 0 only flat ground is ground, and at π/2 a wall is ground too. A value that isn't a number is set to 0.

		Whether a `Collider3d.oneWay` stops the body is the collider's own rule, 45 degrees, whatever this angle. */
	public var maxSlope(default, set):Float = Math.PI / 4;

	/** Gets or sets the highest step the body climbs as it walks, in the layer's units: 0 by default, so it doesn't climb any. A body with gravity that
		walks into a wall whose top is at most this far above its bottom, with ground on top, is placed on that ground and continues.
		Walking off ground onto ground at most this far below, it is placed on that ground, grounded, as it follows a slope down. A
		slope too steep to walk up isn't climbed by steps. Any shape climbs, a sphere and a capsule as a box: their round bottoms climb
		only a little by themselves. A value below 0 or not a number is set to 0. */
	public var stepHeight(default, set):Float = 0;

	/** Gets a value indicating whether the body stands on ground, as its last step ended: a surface that faces up within `maxSlope`.
		It is false while the body moves upward by its own velocity. */
	public var grounded(default, null):Bool = false;

	/** Gets the side across x on which the last step met a wall: -1 toward -x, 1 toward +x, and 0 without one. A wall turned between x
		and z counts on both. */
	public var blockedX(default, null):Int = 0;

	/** Gets whether the last step met a ceiling, 1, or ground, -1. 0 without either. */
	public var blockedY(default, null):Int = 0;

	/** Gets the side across z on which the last step met a wall: -1 toward -z, 1 toward +z, and 0 without one. */
	public var blockedZ(default, null):Int = 0;

	/** Gets the seconds since the body walked off the ground, 0 while it is grounded: `airTime < 0.1` allows a jump a tenth of a second
		after walking off a ledge.

		A jump, `velocity.y` set up (above 0), sets it to infinity from that moment until the body is grounded again, whether the body
		jumped from the ground or after walking off it. So a second jump in the air isn't allowed, past the top of the jump too. Rising on
		a moving platform, and walking up or down a slope or a step, isn't a jump.

		It is counted in the fixed steps. Infinite until the body is first grounded. */
	public var airTime(get, never):Float;

	function set_maxSlope(value:Float):Float {
		maxSlope = value > Math.PI / 2 ? Math.PI / 2 : value > 0 ? value : 0;
		groundY = Trig.cos(maxSlope) - GROUND_ROUNDING;
		return maxSlope;
	}

	function set_stepHeight(value:Float):Float
		return stepHeight = value > 0 && value < Math.POSITIVE_INFINITY ? value : 0;

	function get_airTime():Float
		return velocity.y > 0 ? Math.POSITIVE_INFINITY : airSeconds;

	// How far up a surface's normal points at least, its y, for the surface to be ground: from maxSlope, and a little less so a slope
	// exactly that steep counts despite the rounding of its normal. A mesh's corners are 32-bit numbers, so a normal may be off by about
	// 1e-7.
	var groundY = Trig.cos(Math.PI / 4) - GROUND_ROUNDING;

	static inline final GROUND_ROUNDING = 1e-6;

	// The seconds since the body walked off the ground, or infinite since a jump (airTime).
	var airSeconds = Math.POSITIVE_INFINITY;

	// The body's middle in the layer during the step, and before it moved.
	var px = 0.;
	var py = 0.;
	var pz = 0.;
	var startX = 0.;
	var startY = 0.;
	var startZ = 0.;
	// The step it last moved in.
	var ran = -1;
	// The collider it stands on, or null; and the ground's normal.
	var floor:Null<Collider3d> = null;
	var floorX = 0.;
	var floorY = 1.;
	var floorZ = 0.;
	// The shape among those it gathered that it was last placed on, or null.
	var ground:Null<helix.gyre.collision.WorldShape3d> = null;
	// Whether it rests between two steep slopes.
	var wedged = false;
	// The way it moved by its velocity in the step: the x, y and z of each corner, and their count.
	final path:Array<Float> = [];
	var pathCount = 0;
	// Where it was before the bodies it overlaps pushed it.
	var crowdX = 0.;
	var crowdY = 0.;
	var crowdZ = 0.;
	// The colliders it touches, and the step each was last found touching. A touch of two bodies is the earlier one's.
	final touched:Array<Collider3d> = [];
	final touchedAt:Array<Int> = [];
	// Whether its last step found it outside every solid; the layer's solids then, and where the step left it and how far it reached.
	var wasClear = false;
	// The last step in which it was tested whether it was.
	var checkedAt = -1;
	var clearAt = -1;
	// The steps it has run, by which its turn to be checked is: not those before it was there or while it was paused, so the same play
	// has the same places.
	var ranCount = 0;
	var clearX = 0.;
	var clearY = 0.;
	var clearZ = 0.;
	var clearWide = 0.;
	var clearTall = 0.;
	var clearDeep = 0.;
	// Whether its last step ended standing where it began, with the gravity and the ground's limit then; and the last step in which it was
	// left so (Colliders3d.rest).
	var rests = false;
	var restGravity = 0.;
	var restGroundY = 0.;
	var ranResting = -1;
	// The solids' shapes its moves last gathered, their count, the box they were gathered in, and the layer's solids then (Colliders3d.solidsAt)
	// with the body's group and mask: reused, from one step to the next too, while it stays in the box and those are the same.
	final gatheredShapes:Array<helix.gyre.collision.WorldShape3d> = [];
	final gatheredBounds:Array<Float> = [];
	var gatheredCount = 0;
	var gatheredAt = -1;
	var gatheredGroup = 0;
	var gatheredMask = 0;
	var gatheredLeft = 0.;
	var gatheredBottom = 0.;
	var gatheredBack = 0.;
	var gatheredRight = 0.;
	var gatheredTop = 0.;
	var gatheredFront = 0.;
}
