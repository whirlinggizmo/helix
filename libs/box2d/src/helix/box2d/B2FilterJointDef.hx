package helix.box2d;

/** Stops two specific bodies from colliding with each other. */
class B2FilterJointDef {
	/** Base joint definition. Its bodies, frames and thresholds are set here. */
	public var base:B2JointDef;

	/** Creates one containing Box2D's defaults, as `b2DefaultFilterJointDef()` returns. The structs it contains are created with it. */
	public function new() {
		helix.box2d.internal.Init.initB2FilterJointDef(this);
		helix.box2d.internal.Calls.b2DefaultFilterJointDef(this);
	}
}
