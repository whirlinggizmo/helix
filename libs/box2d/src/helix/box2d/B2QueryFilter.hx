package helix.box2d;

/** Decides which shapes a query detects, such as a ray cast. A projectile's ray might detect players and the static environment but not debris. */
class B2QueryFilter {
	/** The categories of the query, usually one bit. Defaults to 1. */
	public var categoryBits:haxe.Int64;

	/** The shape categories the query detects. Defaults to all bits. */
	public var maskBits:haxe.Int64;

	/** Creates one containing Box2D's defaults, as `b2DefaultQueryFilter()` returns. The structs it contains are created with it. */
	public function new() {
		helix.box2d.internal.Init.initB2QueryFilter(this);
		helix.box2d.internal.Calls.b2DefaultQueryFilter(this);
	}
}
