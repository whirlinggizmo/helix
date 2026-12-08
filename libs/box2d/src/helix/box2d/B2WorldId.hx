package helix.box2d;

/** References a world. An application treats it as an opaque handle: it retains it and passes it back to Box2D. A new one is the null id until Box2D populates it.

	Two world ids are compared by `index1` and `generation` together, as in Box2D's C, never with `==`, which compares references. `B2_ID_EQUALS` accepts the other ids alone, since a world id doesn't have `world0`. The fields are Box2D's own, and an application doesn't set them. */
class B2WorldId {
	/** Box2D's index of the world plus one. Opaque to an application. */
	public var index1:Int;

	/** Box2D's reuse counter that distinguishes objects sharing an index. Opaque to an application. */
	public var generation:Int;

	/** Creates one, its fields zero. */
	public function new() {
		helix.box2d.internal.Init.initB2WorldId(this);
	}
}
