package helix.gyre;

/** Represents a text file requested from a `Loader`. */
extern class TextAsset {
	/** Gets the file's text, read as UTF-8. It is empty until the file is loaded. The file is loaded before the scene's `enter` is
		called. */
	var text(default, null):String;
}
