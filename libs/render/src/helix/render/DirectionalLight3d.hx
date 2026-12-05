package helix.render;

import helix.math.Vector3;

/** Represents the sun: light from one direction, reaching everything alike, wherever it is.

	```haxe
	var sun = new DirectionalLight3d();
	sun.direction.set(-1, -2, -1);
	batch.lights.push(sun);
	``` */
class DirectionalLight3d extends Light3d {
	/** Gets the direction it shines in, in world units; it needn't be of length 1. Straight down until changed; a direction of length 0
		is treated as straight down. */
	public final direction = new Vector3(0, -1, 0);

	/** Creates a white directional light of intensity π shining straight down: a surface facing it displays its own color. */
	public function new() {
		super();
	}

	function writeLight(out:Array<Float>, at:Int):Void {
		Light3d.writePoint(0, 0, 0, 0, out, at);
		Light3d.writeDirection(direction.x, direction.y, direction.z, 0, out, at + 4);
		Light3d.writeRadiance(color, intensity, out, at + 8);
		Light3d.writePoint(1, 1, -1, 0, out, at + 12);
	}
}
