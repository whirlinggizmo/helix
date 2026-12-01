package helix.jolt;

/** Specifies a constraint's kind. */
enum abstract EConstraintSubType(Int) {
	/** Created by `FixedConstraintSettings`. */
	var EConstraintSubType_Fixed = 0;

	/** Created by `PointConstraintSettings`. */
	var EConstraintSubType_Point = 1;

	/** Created by `HingeConstraintSettings`. */
	var EConstraintSubType_Hinge = 2;

	/** Created by `SliderConstraintSettings`. */
	var EConstraintSubType_Slider = 3;

	/** Created by `DistanceConstraintSettings`. */
	var EConstraintSubType_Distance = 4;

	/** Created by `ConeConstraintSettings`. */
	var EConstraintSubType_Cone = 5;

	/** A swing twist constraint, for a ragdoll's joints. */
	var EConstraintSubType_SwingTwist = 6;

	/** Created by `SixDOFConstraintSettings`. */
	var EConstraintSubType_SixDOF = 7;
}
