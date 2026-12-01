package helix.box2d;

/** References a contact. An application treats it as an opaque handle: it retains it, passes it back to Box2D and compares ids with `B2_ID_EQUALS`, never `==`. Its fields are Box2D's own and an application doesn't read or set them. A new one is the null id until Box2D populates it. */
class B2ContactId {
	/** Box2D's index of the object plus one. Opaque to an application. */
	public var index1:Int;

	/** Box2D's index of the world the object belongs to. Opaque to an application. */
	public var world0:Int;

	/** Box2D's padding field. Opaque to an application. */
	public var padding:Int;

	/** Box2D's reuse counter that distinguishes objects sharing an index. Opaque to an application. */
	public var generation:Int;

	/** Creates one, its fields zero. */
	public function new() {
		helix.box2d.internal.Init.initB2ContactId(this);
	}
}
