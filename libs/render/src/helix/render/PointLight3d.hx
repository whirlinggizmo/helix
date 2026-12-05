package helix.render;

import helix.math.Vector3;

/** Represents a light from a point, in every direction, falling off with the square of the distance and, with a range, to zero at
	it.

	Its intensity is three.js's PointLight's with decay 2 (candela, as glTF's KHR_lights_punctual has it): the light falling on a
	surface facing it at a distance d is its color times intensity / d². A range fades that smoothly to zero at the range, as glTF's
	recommended window does: times (1 - (d / range)⁴)², clamped to 0. */
class PointLight3d extends Light3d {
	/** Gets its position, in world units: the origin until changed. */
	public final position = new Vector3();

	/** Gets or sets its range, in world units, past which it doesn't light anything: 0 when it doesn't have one, so it only falls off.
		0 until set; below 0 is clamped to 0. */
	public var range(default, set):Float = 0;

	/** Creates a white point light of intensity π at the origin, without a range: a white surface facing it 1 unit away appears
		white. */
	public function new() {
		super();
	}

	function set_range(value:Float):Float {
		return range = Math.max(0, value);
	}

	function writeLight(out:Array<Float>, at:Int):Void {
		Light3d.writePoint(position.x, position.y, position.z, range, out, at);
		Light3d.writeDirection(0, -1, 0, 1, out, at + 4);
		Light3d.writeRadiance(color, intensity, out, at + 8);
		Light3d.writePoint(-1, -1, -1, 0, out, at + 12);
	}
}
