package helix.gyre;

/** The fixed steps' accumulator: a frame's seconds added, the whole steps due counted out, and the fraction of a step left over, by
	which a node is drawn between its last two steps. */
@:noCompletion
@:allow(helix.gyre)
class FixedSteps {
	// A frame's seconds within this much of a whole step count as the step, so a frame as long as the step isn't short by rounding.
	static inline final ROUNDING = 1e-9;

	// The length of a step, in seconds.
	final step:Float;
	// The seconds added that weren't a whole step yet.
	var accumulated = 0.;

	function new(step:Float) {
		if (!(step > 0))
			throw 'fixedStep must be more than 0, not $step';
		this.step = step;
	}

	// The fraction of a step accumulated since the last step, 0 to 1.
	var fraction(get, never):Float;

	function get_fraction():Float {
		var f = accumulated / step;
		return f > 0 ? (f < 1 ? f : 1) : 0;
	}

	// Adds a frame's seconds, and returns the count of steps due.
	function advance(seconds:Float):Int {
		if (seconds > 0)
			accumulated += seconds;
		var count = 0;
		while (accumulated + ROUNDING >= step) {
			accumulated -= step;
			count++;
		}
		if (accumulated < 0)
			accumulated = 0;
		return count;
	}

	// Discards the seconds accumulated, as a scene is entered.
	function reset():Void {
		accumulated = 0;
	}
}
