package helix.gyre;

/** Represents a text resource: the text of a file, requested from `Resources.loadText`. */
extern class TextResource {
	/** Gets the file's text, read as UTF-8. It is empty until the resource is ready. */
	var text(default, null):String;
}
