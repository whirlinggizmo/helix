package helix.jolt;

import helix.jolt.internal.Hj;

/** Represents a convex shape: a box, sphere, capsule, cylinder or hull. Its mass originates from its volume and its density: at the
	default density of 1000 kilograms a cubic meter, a box of 1 meter weighs 1000 kilograms. */
class ConvexShape extends Shape {
	@:allow(helix.jolt) function new() {
		super();
	}

	/** Returns the shape's density.

		@return  The density, in kilograms a cubic meter. */
	public function GetDensity():Float {
		return Hj.shapeGetDensity(handle);
	}

	/** Sets the shape's density, for bodies created from the shape after.

		@param inDensity  The density, in kilograms a cubic meter. Defaults to 1000. */
	public function SetDensity(inDensity:Float):Void {
		Hj.shapeSetDensity(handle, inDensity);
	}
}
