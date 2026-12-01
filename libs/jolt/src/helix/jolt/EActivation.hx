package helix.jolt;

/** Specifies whether a call wakes a body. */
enum abstract EActivation(Int) {
	/** Wakes the body. */
	var EActivation_Activate = 0;

	/** Doesn't change whether the body is asleep or awake. */
	var EActivation_DontActivate = 1;
}
