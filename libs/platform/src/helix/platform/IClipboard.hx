package helix.platform;

import haxe.io.Bytes;

/** Defines the system's clipboard: text, and an image as PNG.

	Each call responds once, never during the call, as a page's clipboard does: natively at the next `IEvents.poll`. A page reads only
	with the player's permission, which the browser may request, and writes only while it has the keyboard, soon after a key press,
	click or tap. */
interface IClipboard {
	/** Requests the clipboard's text.

		One of `read` or `failed` is called once, never during this call.
		@param read  Receives the text; "" when the clipboard doesn't contain any.
		@param failed  Optional. Receives why it couldn't be read, such as a page's permission refused.
		@return  True, because it always requests. */
	function requestText(read:String->Void, ?failed:String->Void):Bool;

	/** Places text on the clipboard.

		One of `done` or `failed` is called once, never during this call.
		@param text  The text.
		@param done  Optional. Called once the text is on the clipboard.
		@param failed  Optional. Receives why it couldn't be, such as a page without the keyboard. */
	function setText(text:String, ?done:Void->Void, ?failed:String->Void):Void;

	/** Requests the clipboard's image, as PNG.

		One of `read` or `failed` is called once, never during this call.
		@param read  Receives the PNG's bytes. A page's browser may return the same picture encoded anew.
		@param failed  Optional. Receives why there isn't one: the clipboard doesn't contain an image, or a page's permission was
			refused.
		@return  True, because it always requests. */
	function requestImage(read:Bytes->Void, ?failed:String->Void):Bool;

	/** Places an image on the clipboard.

		One of `done` or `failed` is called once, never during this call.
		@param png  The image, as a PNG file's bytes.
		@param done  Optional. Called once the image is on the clipboard.
		@param failed  Optional. Receives why it couldn't be. */
	function setImage(png:Bytes, ?done:Void->Void, ?failed:String->Void):Void;

	/** Releases the adapter; the clipboard retains what was placed on it, where the system does. */
	function dispose():Void;
}
