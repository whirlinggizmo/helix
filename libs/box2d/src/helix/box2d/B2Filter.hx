package helix.box2d;

/** Decides which shapes collide. It applies to shape against shape and to shapes found by a query such as `b2World_CastRay`. */
class B2Filter {
	/** The categories the shape belongs to, usually one bit for each kind of object in the application, such as static, dynamic or player. Defaults to 1. */
	public var categoryBits:haxe.Int64;

	/** The categories the shape collides with. A player might collide with static objects and other players only. Defaults to all bits. */
	public var maskBits:haxe.Int64;

	/** A group of shapes that never collide (negative) or always collide (positive), whatever the mask bits indicate. 0 doesn't have an effect. A ragdoll whose shapes share one unique negative index does not collide with itself. Defaults to 0. */
	public var groupIndex:Int;

	/** Creates one containing Box2D's defaults, as `b2DefaultFilter()` returns. The structs it contains are created with it. */
	public function new() {
		helix.box2d.internal.Init.initB2Filter(this);
		helix.box2d.internal.Calls.b2DefaultFilter(this);
	}
}
