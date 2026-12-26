package helix.gyre;

/** Specifies the shadow a model casts from the lights that cast shadows (`Model3d.castShadowType`). */
enum CastShadowType {
	/** The model doesn't cast a shadow. */
	None;

	/** The model casts the shadow of a ball stretched to its size, whatever its shape and its pose. It is faster than `Mesh` for a crowd
		of characters. */
	Blob;

	/** The model casts the shadow of its meshes, in its pose. */
	Mesh;
}
