package helix.jolt;

import helix.jolt.internal.Hj;

/** Represents another shape with its center of mass moved: a car's, low, so it doesn't roll. */
class OffsetCenterOfMassShape extends Shape {
	/** Creates the shape, referencing the shape it changes.

		@param inShape  The shape.
		@param inOffset  How far the center of mass moves, in meters. */
	public function new(inShape:Shape, inOffset:Vec3) {
		super();
		register(Hj.shapeOffsetCenterOfMass(inShape.handle, inOffset.x, inOffset.y, inOffset.z));
	}
}
