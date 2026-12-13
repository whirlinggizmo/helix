# Body3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Body3d.hx`](../src/helix/gyre/Body3d.hx), `import helix.gyre.Body3d;`, extends `Collider3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents a collider that moves by its velocity, sliding along what is solid: a player, an enemy, a ball.

It moves in the fixed step, after `Scene.fixedUpdate`, while its scene is entered and not paused (a body that runs `Always` continues), and is drawn between its last two steps. It is stopped by solid colliders at any speed. Bodies pass through each other, and touch (`Collider3d.onEnter`).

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

The shape stays upright, whatever the turn of the node and of those above it: a box's sides along the layer's axes, and a capsule along its y. Its size is scaled as they are. A body placed inside a solid is moved out of it the shortest way, at most to the next solid. The application may place it elsewhere at any time. A body isn't added under another body. A body standing on a moving solid is moved with it, and isn't turned with it.

With `gravity`, a body walks: it stands still on a slope up to `maxSlope`, retains its speed along one, and follows the ground down one instead of leaving it. A steeper slope is a wall that it slides down. A step up to `stepHeight` is climbed. Without gravity it slides along every surface alike, as in space or under water.

```haxe
function new(shape:BodyShape3d)
var velocity(default, null):Vector3
var gravity:Float
var maxFallSpeed:Float
var pushable:Bool
var maxSlope(default, set):Float
var stepHeight(default, set):Float
var grounded(default, null):Bool
var blockedX(default, null):Int
var blockedY(default, null):Int
var blockedZ(default, null):Int
var airTime(get, never):Float
```

- `new`: Creates a body at rest.
  - `shape`: The shape, upright.
- `velocity`: Gets the velocity, in the layer's units a second, set in place (`body.velocity.x = 5`). The part of it against a surface that the body meets is removed from it. One that isn't a number is set to 0.
- `gravity`: Gets or sets how much the velocity grows downward, along -y, in units a second each second. 0 by default, as in space. Below 0 it grows upward.
- `maxFallSpeed`: Gets or sets the most the velocity is downward, in units a second. Unlimited by default.
- `pushable`: Gets or sets a value indicating whether the bodies it overlaps push it aside, as a crowd spreads. False by default: they pass through it. Two such bodies push each other by half, and one that isn't pushable isn't moved. A body with gravity is pushed across only, along x and z.
- `maxSlope`: Gets or sets the steepest ground the body walks on, in radians: π/4, 45 degrees, by default. A surface is ground when it faces up within this angle, a slope exactly this steep included.
  Clamped to 0 to π/2: at 0 only flat ground is ground, and at π/2 a wall is ground too. A value that isn't a number is set to 0.

  Whether a `Collider3d.oneWay` stops the body is the collider's own rule, 45 degrees, whatever this angle.
- `stepHeight`: Gets or sets the highest step the body climbs as it walks, in the layer's units: 0 by default, so it doesn't climb any. A body with gravity that walks into a wall whose top is at most this far above its bottom, with ground on top, is placed on that ground and continues. Walking off ground onto ground at most this far below, it is placed on that ground, grounded, as it follows a slope down. A slope too steep to walk up isn't climbed by steps. Any shape climbs, a sphere and a capsule as a box: their round bottoms climb only a little by themselves. A value below 0 or not a number is set to 0.
- `grounded`: Gets a value indicating whether the body stands on ground, as its last step ended: a surface that faces up within `maxSlope`. It is false while the body moves upward by its own velocity.
- `blockedX`: Gets the side across x on which the last step met a wall: -1 toward -x, 1 toward +x, and 0 without one. A wall turned between x and z counts on both.
- `blockedY`: Gets whether the last step met a ceiling, 1, or ground, -1. 0 without either.
- `blockedZ`: Gets the side across z on which the last step met a wall: -1 toward -z, 1 toward +z, and 0 without one.
- `airTime`: Gets the seconds since the body walked off the ground, 0 while it is grounded: `airTime < 0.1` allows a jump a tenth of a second after walking off a ledge.
  A jump, `velocity.y` set up (above 0), sets it to infinity from that moment until the body is grounded again, whether the body jumped from the ground or after walking off it. So a second jump in the air isn't allowed, past the top of the jump too. Rising on a moving platform, and walking up or down a slope or a step, isn't a jump.

  It is counted in the fixed steps. Infinite until the body is first grounded.
