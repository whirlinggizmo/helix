package helix.render;

import helix.math.Vector3;

/** Represents a point light shining in a cone: full inside its inner cone, fading to zero at its outer, falling off with distance as a
	`PointLight3D` does. */
class SpotLight3D extends Light3D {
	/** Gets its position, in world units: the origin until changed. */
	public final position = new Vector3();

	/** Gets the direction it shines in, its cone's axis; it needn't be of length 1. Straight down until changed. */
	public final direction = new Vector3(0, -1, 0);

	/** Gets or sets its range, in world units, past which it doesn't light anything: 0 when it doesn't have one. 0 until set; below 0
		is clamped to 0. */
	public var range(default, set):Float = 0;

	/** Gets its inner cone, in radians from its axis: full light inside it. 0.3 until set. */
	public var innerCone(default, null):Float = .3;

	/** Gets its outer cone, in radians from its axis: the light doesn't reach past the outer cone. 0.4 until set. */
	public var outerCone(default, null):Float = .4;

	/** Creates a white spot light of intensity π at the origin shining straight down, without a range, and with cones of 0.3 and 0.4
		radians. */
	public function new() {
		super();
	}

	function set_range(value:Float):Float {
		return range = Math.max(0, value);
	}

	/** Sets its cones.

		@param innerCone  The inner cone, in radians from its axis.
		@param outerCone  The outer cone, in radians from its axis.
		@return  False, without changing anything, unless 0 <= innerCone <= outerCone < π / 2. */
	public function setCone(innerCone:Float, outerCone:Float):Bool {
		if (!(innerCone >= 0 && innerCone <= outerCone && outerCone < Math.PI / 2))
			return false;
		this.innerCone = innerCone;
		this.outerCone = outerCone;
		return true;
	}

	function writeLight(out:Array<Float>, at:Int):Void {
		Light3D.writePoint(position.x, position.y, position.z, range, out, at);
		Light3D.writeDirection(direction.x, direction.y, direction.z, 2, out, at + 4);
		Light3D.writeRadiance(color, intensity, out, at + 8);
		Light3D.writePoint(Math.cos(innerCone), Math.cos(outerCone), -1, 0, out, at + 12);
	}
}
