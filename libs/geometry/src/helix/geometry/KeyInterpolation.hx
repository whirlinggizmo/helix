package helix.geometry;

/** Specifies how an animation's track proceeds from one key to the next. */
enum KeyInterpolation {
	/** Retains each key until the next. */
	Step;

	/** Moves straight between keys; a rotation along the shorter arc (slerp). */
	Linear;

	/** Along a cubic curve through the keys, by each key's in and out tangents (glTF's CUBICSPLINE); a rotation normalized after. */
	CubicSpline;
}
