package helix.recast;

import helix.math.Vector3;

/** Represents a path along the ground: the places it turns at, its start first and its end last. A body that walks straight from each to
	the next follows it.

	One path is written again by each search, so searching doesn't allocate. */
@:allow(helix.recast)
class NavigationPath3d {
	/** Creates a path without any corners. */
	public function new() {}

	/** Gets how many corners the path has, its start and its end included. 0 without a path. */
	public var cornerCount(default, null):Int = 0;

	/** Gets a value indicating whether the path leads to the end requested, or to the nearest ground when the end isn't on it. False when
		that can't be reached, and the path leads to the reachable place nearest it. */
	public var reachesEnd(default, null):Bool = false;

	/** Copies a corner's place, in world units. Its height is the ground's to within about a sixth of the body's radius.

		@param cornerIndex  The corner, from 0 to `cornerCount` less one. Another throws.
		@param out  Optional. The place to write; a new one when omitted.
		@return  The place. */
	public function getCorner(cornerIndex:Int, ?out:Vector3):Vector3 {
		if (cornerIndex < 0 || cornerIndex >= cornerCount)
			throw 'navigation path: corner $cornerIndex isn\'t one of its $cornerCount';
		var at = 3 * cornerIndex;
		return (out == null ? new Vector3() : out).set(places[at], places[at + 1], places[at + 2]);
	}

	/** Removes the corners. */
	public function makeEmpty():Void {
		cornerCount = 0;
		reachesEnd = false;
	}

	// The corners' x, y and z, which may be more than the path has now.
	final places:Array<Float> = [];
}
