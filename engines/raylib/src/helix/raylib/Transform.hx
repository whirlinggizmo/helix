package helix.raylib;

/** Represents raylib's `Transform`: a translation, a rotation and a scale, as a bone's pose stores them.

	_Note that a `Transform` is assigned by reference. `copy()` copies into `out` when provided, otherwise into a new `Transform`._ */
@:structInit
class Transform {
	/** Gets or sets the translation. */
	public var translation:Vector3;

	/** Gets or sets the rotation, a quaternion. */
	public var rotation:Quaternion;

	/** Gets or sets the scale on each axis. */
	public var scale:Vector3;

	/** Creates a transform, each omitted part zero, as raylib's struct starts.

		@param translation  The translation.
		@param rotation  The rotation, a quaternion.
		@param scale  The scale on each axis. */
	public function new(?translation:Vector3, ?rotation:Quaternion, ?scale:Vector3) {
		this.translation = translation == null ? new Vector3() : translation;
		this.rotation = rotation == null ? new Quaternion() : rotation;
		this.scale = scale == null ? new Vector3() : scale;
	}

	/** Returns a separate copy. Its vectors are copied too.

		@param out  Optional. The Transform to copy into instead of creating one; a new one when omitted.
		@return  The copy: out, when provided. */
	public function copy(?out:Transform):Transform {
		if (out == null)
			return new Transform(translation.copy(), rotation.copy(), scale.copy());
		translation.copy(out.translation);
		rotation.copy(out.rotation);
		scale.copy(out.scale);
		return out;
	}
}
