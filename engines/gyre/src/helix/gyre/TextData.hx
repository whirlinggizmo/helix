package helix.gyre;

/** Represents a text resource: the text of a file, requested from `Resources.loadTextData`. */
class TextData {
	/** Gets the file's text, read as UTF-8. */
	public var text(default, null):String;

	@:allow(helix.gyre)
	function new(text:String) {
		this.text = text;
	}
}
