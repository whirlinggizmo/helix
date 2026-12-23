package helix.recast;

/** Specifies the body a navigation mesh is for: how much room it requires, and what it climbs. In a game they are the values of the body
	that follows the paths. */
@:structInit
class NavigationMesh3dOptions {
	/** The body's radius, in world units, above 0. A path stays this far from walls. */
	public final radius:Float;

	/** The body's height, in world units, above 0. A path doesn't lead under anything lower. */
	public final height:Float;

	/** The highest step that is climbed, in world units. 0 by default. The ground is measured in layers a sixth of the radius high, so a
		step higher by less than one of them may be climbed too. */
	public final stepHeight:Float = 0;

	/** The steepest slope that is walked up, in radians, from 0 to π/2: π/4, 45 degrees, by default. */
	public final maxSlope:Float = Math.PI / 4;
}
