package helix.raylib;

/** Represents raylib's `Camera2D`: its target, where the target appears on the screen, its rotation and its zoom.

	_Note that a `Camera2D` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Camera2D`._ */
@:structInit
class Camera2D {
	/** Gets or sets where the target appears, in the screen's pixels. */
	public var offset:Vector2;

	/** Gets or sets the camera's target, the point in the world displayed at `offset`. */
	public var target:Vector2;

	/** Gets or sets the rotation, in degrees. */
	public var rotation:Float;

	/** Gets or sets the zoom; at 1 the view isn't scaled. */
	public var zoom:Float;

	/** Creates a 2D camera.

		@param offset  Where the target appears.
		@param target  The point it looks at.
		@param rotation  Its rotation, in degrees.
		@param zoom  Its zoom. */
	public function new(?offset:Vector2, ?target:Vector2, rotation:Float = 0, zoom:Float = 1) {
		this.offset = offset == null ? new Vector2() : offset;
		this.target = target == null ? new Vector2() : target;
		this.rotation = rotation;
		this.zoom = zoom;
	}

	/** Returns a separate copy. Its offset and target are copied too.

		@param out  Optional. The Camera2D to copy into instead of creating one; a new one when omitted.
		@return  The copy: out, when provided. */
	public function copy(?out:Camera2D):Camera2D {
		if (out == null)
			return new Camera2D(offset.copy(), target.copy(), rotation, zoom);
		offset.copy(out.offset);
		target.copy(out.target);
		out.rotation = rotation;
		out.zoom = zoom;
		return out;
	}
}
