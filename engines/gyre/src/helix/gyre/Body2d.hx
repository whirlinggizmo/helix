package helix.gyre;

import helix.math.Trig;
import helix.math.Vector2;

/** Represents a collider that moves by its velocity, sliding along what is solid: a player, an enemy, a bullet.

	It moves in the fixed step, after `Scene.fixedUpdate`, while its scene is entered and not paused (a body that runs `Always` continues),
	and is drawn between its last two steps. It is stopped by solid colliders and by the tiles of a solid layer (`TileLayer2d.solid`) at
	any speed. Bodies pass through each other, and touch (`Collider2d.onEnter`).

	An application extends it, and adds what is drawn under it:

	```haxe
	class Player extends Body2d {
		public function new(image:ResourceHandle<ImageData>) {
			super(new RectangleShape(12, 20));
			add(new Sprite2d(image));
			gravity = 900;
		}

		// Called from the scene's update, where a key pressed is read once. A jump is allowed a tenth of a second after
		// walking off a ledge.
		public function control(actions:Actions) {
			velocity.x = actions.getAxis("left", "right") * 120;
			if (airTime < .1 && actions.isPressed("jump"))
				velocity.y = -320;
		}
	}
	```

	The shape stays upright, whatever the turn of the node and of those above it. Its size is scaled as they are. A body placed inside a
	solid is moved out of it the shortest way, at most to the next solid. The application may place it elsewhere at any time.
	A body isn't added under another body.

	With `gravity`, a body walks: it stands still on a slope up to `maxSlope`, retains its speed along one, and follows the ground down
	one instead of leaving it. A steeper slope is a wall that it slides down. Without gravity it slides along every surface alike, as for
	a view from above. */
@:allow(helix.gyre)
class Body2d extends Collider2d {
	/** Creates a body at rest.

		@param shape  The shape, upright. */
	public function new(shape:ColliderShape2d) {
		super(shape);
		isBody = true;
	}

	/** Gets the velocity, in the layer's units a second, set in place (`body.velocity.x = 120`). The part of it against a surface that
		the body meets is removed from it. One that isn't a number is set to 0. */
	public var velocity(default, null):Vector2 = new Vector2();

	/** Gets or sets how much the velocity grows downward, in units a second each second. 0 by default, for a view from above. Below 0
		it grows upward. */
	public var gravity:Float = 0;

	/** Gets or sets the most the velocity is downward, in units a second. Unlimited by default. */
	public var maxFallSpeed:Float = Math.POSITIVE_INFINITY;

	/** Gets or sets a value indicating whether the bodies it overlaps push it aside, as a crowd spreads. False by default: they pass
		through it. Two such bodies push each other by half, and one that isn't pushable isn't moved. A body with gravity is pushed
		across only. */
	public var pushable:Bool = false;

	/** Gets or sets the steepest ground the body walks on, in radians: π/4, 45 degrees, by default. A surface is ground when it faces up
		within this angle, a slope exactly this steep included.

		Clamped to 0 to π/2: at 0 only flat ground is ground, and at π/2 a wall is ground too. A value that isn't a number is set to 0.

		Whether a `Collider2d.oneWay` stops the body is the collider's own rule, 45 degrees, whatever this angle. */
	public var maxSlope(default, set):Float = Math.PI / 4;

	/** Gets a value indicating whether the body stands on ground, as its last step ended: a surface that faces up within `maxSlope`.
		It is false while the body moves upward by its own velocity. */
	public var grounded(default, null):Bool = false;

	/** Gets the side on which the last step met a wall: -1 on the left, 1 on the right, and 0 without one. */
	public var blockedX(default, null):Int = 0;

	/** Gets whether the last step met a ceiling, -1, or ground, 1. 0 without either. */
	public var blockedY(default, null):Int = 0;

	/** Gets the seconds since the body walked off the ground, 0 while it is grounded: `airTime < 0.1` allows a jump a tenth of a second
		after walking off a ledge.

		A jump, `velocity.y` set up (below 0), sets it to infinity from that moment until the body is grounded again, whether the body
		jumped from the ground or after walking off it. So a second jump in the air isn't allowed, past the top of the jump too. Rising on
		a moving platform, and walking up or down a slope, isn't a jump.

		It is counted in the fixed steps. Infinite until the body is first grounded. */
	public var airTime(get, never):Float;

	function set_maxSlope(value:Float):Float {
		maxSlope = value > Math.PI / 2 ? Math.PI / 2 : value > 0 ? value : 0;
		groundY = GROUND_ROUNDING - Trig.cos(maxSlope);
		return maxSlope;
	}

	function get_airTime():Float
		return velocity.y < 0 ? Math.POSITIVE_INFINITY : airSeconds;

	// How far up a surface's normal points at least, as a y below 0, for the surface to be ground: from maxSlope, and a little more
	// so a slope exactly that steep counts despite the rounding of its normal.
	var groundY = GROUND_ROUNDING - Trig.cos(Math.PI / 4);

	static inline final GROUND_ROUNDING = 1e-9;

	// The seconds since the body walked off the ground, or infinite since a jump (airTime).
	var airSeconds = Math.POSITIVE_INFINITY;

	// The body's middle in the layer during the step, and before it moved.
	var px = 0.;
	var py = 0.;
	var startX = 0.;
	var startY = 0.;
	// The step it last moved in.
	var ran = -1;
	// The collider it stands on, or null; the solid tile layer and the cell it stands on, or null; and the ground's normal.
	var floor:Null<Collider2d> = null;
	var floorTiles:Null<TileLayer2d> = null;
	var floorColumn = 0;
	var floorRow = 0;
	var floorX = 0.;
	var floorY = -1.;
	// Whether it rests between two steep slopes.
	var wedged = false;
	// The way it moved by its velocity in the step: the x and y of each corner, and their count.
	final path:Array<Float> = [];
	var pathCount = 0;
	// Where it was before the bodies it overlaps pushed it.
	var crowdX = 0.;
	var crowdY = 0.;
	// The colliders it touches, and the step each was last found touching. A touch of two bodies is the earlier one's.
	final touched:Array<Collider2d> = [];
	final touchedAt:Array<Int> = [];
}
